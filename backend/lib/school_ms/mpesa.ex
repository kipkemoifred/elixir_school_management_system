defmodule SchoolMs.Mpesa do
  @moduledoc """
  M-Pesa Paybill (Daraja C2B). Parents pay with Account = admission number.

  Safaricom posts a confirmation for every payment and may retry it, so the
  transaction ID is unique: a repeated callback is acknowledged and ignored.
  Payments whose account number matches no student wait in the unmatched
  queue until the bursar assigns them.
  """

  import Ecto.Query

  alias SchoolMs.{Finance, Repo, Schools, Scope, Students}
  alias SchoolMs.Mpesa.Transaction
  alias SchoolMs.Schools.School

  ## Daraja callbacks

  @doc """
  Validation callback (only called if Safaricom enabled validation on the
  shortcode). We accept everything: rejecting a typo'd account number would
  bounce the parent's money, while the unmatched queue lets the bursar fix it.
  """
  def validate(token) do
    case Schools.get_by_callback_token(token) do
      %School{} -> :accept
      nil -> :unknown_school
    end
  end

  @doc "Confirmation callback. Returns {:ok, :matched | :unmatched | :duplicate}."
  def confirm(token, params) do
    with %School{} = school <- Schools.get_by_callback_token(token),
         {:ok, attrs} <- parse(params) do
      record(school, attrs, params)
    else
      nil -> {:error, :unknown_school}
      {:error, _} = error -> error
    end
  end

  defp record(school, attrs, raw) do
    student = Students.get_by_admission_no(school.id, attrs.bill_ref || "")
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    result =
      Repo.transaction(fn ->
        {inserted, [row]} =
          case Repo.insert_all(
                 Transaction,
                 [
                   Map.merge(attrs, %{
                     id: Ecto.UUID.generate(),
                     school_id: school.id,
                     status: if(student, do: "matched", else: "unmatched"),
                     raw: raw,
                     inserted_at: now,
                     updated_at: now
                   })
                 ],
                 on_conflict: :nothing,
                 conflict_target: :trans_id,
                 returning: [:id]
               ) do
            {0, []} -> {0, [nil]}
            other -> other
          end

        cond do
          inserted == 0 -> :duplicate
          is_nil(student) -> :unmatched
          true -> allocate(school.id, row.id, student, attrs, nil)
        end
      end)

    case result do
      {:ok, {:matched, payment}} ->
        Finance.send_receipt(school.id, student, payment)
        {:ok, :matched}

      {:ok, status} ->
        {:ok, status}

      {:error, reason} ->
        {:error, reason}
    end
  end

  # Runs inside a transaction.
  defp allocate(school_id, txn_id, student, attrs, recorded_by_id) do
    payment_attrs = %{
      amount_cents: attrs.amount_cents,
      method: "mpesa",
      source: "c2b",
      reference: attrs.trans_id,
      paid_at: attrs.trans_time || DateTime.utc_now() |> DateTime.truncate(:second),
      payer_name: attrs.payer_name,
      payer_phone: attrs.msisdn
    }

    case school_id
         |> Finance.payment_multi(student, payment_attrs, recorded_by_id)
         |> Repo.transaction() do
      {:ok, %{payment: payment}} ->
        from(t in Transaction, where: t.id == ^txn_id)
        |> Repo.update_all([set: [payment_id: payment.id]], school_id: school_id)

        {:matched, payment}

      {:error, _step, reason, _} ->
        Repo.rollback(reason)
    end
  end

  defp parse(params) do
    with trans_id when is_binary(trans_id) and trans_id != "" <- params["TransID"],
         {:ok, amount_cents} <- parse_amount(params["TransAmount"]) do
      name =
        [params["FirstName"], params["MiddleName"], params["LastName"]]
        |> Enum.reject(&(&1 in [nil, ""]))
        |> Enum.join(" ")

      {:ok,
       %{
         trans_id: String.upcase(trans_id),
         amount_cents: amount_cents,
         bill_ref: params["BillRefNumber"] && String.trim(params["BillRefNumber"]),
         msisdn: params["MSISDN"],
         payer_name: if(name == "", do: nil, else: name),
         trans_time: parse_time(params["TransTime"])
       }}
    else
      _ -> {:error, :invalid_payload}
    end
  end

  defp parse_amount(value) when is_binary(value) or is_number(value) do
    case Decimal.cast(value) do
      {:ok, d} ->
        cents = d |> Decimal.mult(100) |> Decimal.round(0) |> Decimal.to_integer()
        if cents > 0, do: {:ok, cents}, else: :error

      :error ->
        :error
    end
  end

  defp parse_amount(_), do: :error

  # Daraja sends "YYYYMMDDHHmmss" in East Africa Time (UTC+3).
  defp parse_time(
         <<y::binary-4, mo::binary-2, d::binary-2, h::binary-2, mi::binary-2, s::binary-2>>
       ) do
    with {:ok, date} <- Date.from_iso8601("#{y}-#{mo}-#{d}"),
         {:ok, time} <- Time.from_iso8601("#{h}:#{mi}:#{s}") do
      date |> DateTime.new!(time, "Etc/UTC") |> DateTime.add(-3, :hour)
    else
      _ -> nil
    end
  end

  defp parse_time(_), do: nil

  ## Bursar tools

  def list_transactions(%Scope{} = scope, status \\ nil) do
    query = from(t in Transaction, order_by: [desc: t.inserted_at], limit: 200)
    query = if status, do: where(query, [t], t.status == ^status), else: query
    Repo.all(query, Scope.opts(scope))
  end

  @doc "Assigns an unmatched M-Pesa payment to a student."
  def resolve(%Scope{} = scope, txn_id, student_id) do
    with %Transaction{status: "unmatched"} = txn <-
           Repo.get(Transaction, txn_id, Scope.opts(scope)),
         %{} = student <- Students.get_student(scope, student_id) do
      attrs = Map.take(txn, [:trans_id, :amount_cents, :msisdn, :payer_name, :trans_time])

      Repo.transaction(fn ->
        {:matched, payment} =
          allocate(scope.school_id, txn.id, student, attrs, Scope.user_id(scope))

        Repo.update!(Ecto.Changeset.change(txn, status: "resolved", payment_id: payment.id))
        payment
      end)
      |> tap(fn
        {:ok, payment} -> Finance.send_receipt(scope.school_id, student, payment)
        _ -> :ok
      end)
    else
      %Transaction{} -> {:error, "This payment has already been allocated"}
      nil -> {:error, :not_found}
    end
  end

  @doc """
  Development/pilot helper: pushes a fake confirmation through exactly the
  same code path as Safaricom. Disabled unless `:mpesa_simulator` is true.
  """
  def simulate(%Scope{} = scope, %{account: account, amount_cents: amount} = attrs) do
    if Application.get_env(:school_ms, :mpesa_simulator, false) do
      school = Schools.get_school(scope)
      eat_now = DateTime.utc_now() |> DateTime.add(3, :hour)

      trans_id =
        "SIM" <>
          (:crypto.strong_rand_bytes(5) |> Base.encode32(padding: false) |> binary_part(0, 7))

      params = %{
        "TransactionType" => "Pay Bill",
        "TransID" => trans_id,
        "TransTime" => Calendar.strftime(eat_now, "%Y%m%d%H%M%S"),
        "TransAmount" => :erlang.float_to_binary(amount / 100, decimals: 2),
        "BusinessShortCode" => school.paybill || "600000",
        "BillRefNumber" => account,
        "MSISDN" => attrs[:phone] || "2547XXXXX123",
        "FirstName" => attrs[:payer_name] || "TEST",
        "LastName" => "PAYER"
      }

      with {:ok, status} <- confirm(school.mpesa_callback_token, params),
           do: {:ok, %{trans_id: trans_id, status: status}}
    else
      {:error, "The M-Pesa simulator is disabled in this environment"}
    end
  end
end
