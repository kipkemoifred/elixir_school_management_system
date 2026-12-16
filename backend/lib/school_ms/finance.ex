defmodule SchoolMs.Finance do
  @moduledoc """
  Fee structures, invoicing, payments and the student ledger.

  The ledger is the source of truth for balances: invoices and opening
  balances add to it, payments and waivers subtract from it. Rows are never
  edited or deleted; mistakes are corrected with an adjustment.
  """

  import Ecto.Query

  alias Ecto.Multi
  alias SchoolMs.Academics.{GradeLevel, Stream}
  alias SchoolMs.Finance.{FeeItem, FeeStructureLine, Invoice, InvoiceLine, LedgerEntry, Payment}
  alias SchoolMs.{Money, Repo, Schools, Scope, SMS, Students}
  alias SchoolMs.Schools.AcademicYear
  alias SchoolMs.Students.{Enrolment, Student}

  ## Fee items and structures

  def list_fee_items(%Scope{} = scope),
    do: Repo.all(from(i in FeeItem, order_by: i.name), Scope.opts(scope))

  def create_fee_item(%Scope{} = scope, attrs),
    do: %FeeItem{school_id: scope.school_id} |> FeeItem.changeset(attrs) |> Repo.insert()

  def fee_structure(%Scope{} = scope, term_id) do
    Repo.all(
      from(l in FeeStructureLine,
        join: g in assoc(l, :grade_level),
        join: i in assoc(l, :fee_item),
        where: l.term_id == ^term_id,
        order_by: [g.rank, i.name],
        preload: [grade_level: g, fee_item: i]
      ),
      Scope.opts(scope)
    )
  end

  @doc "Sets the amount for one fee item in one grade for a term. 0 removes it."
  def set_fee_line(%Scope{} = scope, %{term_id: t, grade_level_id: g, fee_item_id: i} = attrs) do
    opts = Scope.opts(scope)
    amount = attrs[:amount_cents] || 0

    with %{} <- Schools.get_term(scope, t),
         %GradeLevel{} <- Repo.get(GradeLevel, g, opts),
         %FeeItem{} <- Repo.get(FeeItem, i, opts) do
      cond do
        amount < 0 ->
          {:error, "Amount cannot be negative"}

        amount == 0 ->
          Repo.delete_all(
            from(l in FeeStructureLine,
              where: l.term_id == ^t and l.grade_level_id == ^g and l.fee_item_id == ^i
            ),
            opts
          )

          {:ok, nil}

        true ->
          Repo.insert(
            %FeeStructureLine{
              school_id: scope.school_id,
              term_id: t,
              grade_level_id: g,
              fee_item_id: i,
              amount_cents: amount
            },
            on_conflict: {:replace, [:amount_cents, :updated_at]},
            conflict_target: [:term_id, :grade_level_id, :fee_item_id],
            returning: true
          )
      end
    else
      nil -> {:error, :not_found}
    end
  end

  ## Invoicing

  @doc """
  Bills every active student enrolled for the term's academic year according
  to their grade's fee structure. Safe to re-run: students already invoiced
  for the term are skipped. Returns counts and the total billed.
  """
  def generate_invoices(%Scope{} = scope, term_id) do
    opts = Scope.opts(scope)

    case Schools.get_term(scope, term_id) do
      nil ->
        {:error, :not_found}

      term ->
        lines_by_grade =
          scope |> fee_structure(term.id) |> Enum.group_by(& &1.grade_level_id)

        students =
          Repo.all(
            from(s in Student,
              join: e in Enrolment,
              on: e.student_id == s.id,
              join: st in Stream,
              on: st.id == e.stream_id,
              left_join: inv in Invoice,
              on: inv.student_id == s.id and inv.term_id == ^term.id,
              where:
                e.academic_year_id == ^term.academic_year_id and s.status == "active" and
                  is_nil(inv.id),
              select: {s, st.grade_level_id}
            ),
            opts
          )

        now = now()
        label = "Term #{term.number} #{term.academic_year.name}"

        results =
          for {student, grade_id} <- students,
              lines = Map.get(lines_by_grade, grade_id, []),
              lines != [] do
            {:ok, invoice} = create_invoice(scope, student, term, label, lines, now)
            invoice.total_cents
          end

        {:ok,
         %{
           created: length(results),
           skipped: length(students) - length(results),
           total_cents: Enum.sum(results)
         }}
    end
  end

  defp create_invoice(scope, student, term, label, lines, now) do
    total = lines |> Enum.map(& &1.amount_cents) |> Enum.sum()

    Multi.new()
    |> Multi.insert(:invoice, %Invoice{
      school_id: scope.school_id,
      student_id: student.id,
      term_id: term.id,
      number: "INV-#{term.academic_year.name}-T#{term.number}-#{student.admission_no}",
      total_cents: total,
      issued_on: Date.utc_today()
    })
    |> Multi.run(:lines, fn repo, %{invoice: invoice} ->
      rows =
        Enum.map(lines, fn l ->
          %{
            id: Ecto.UUID.generate(),
            school_id: scope.school_id,
            invoice_id: invoice.id,
            description: l.fee_item.name,
            amount_cents: l.amount_cents
          }
        end)

      {:ok, repo.insert_all(InvoiceLine, rows)}
    end)
    |> Multi.run(:ledger, fn repo, %{invoice: invoice} ->
      repo.insert(%LedgerEntry{
        school_id: scope.school_id,
        student_id: student.id,
        kind: "invoice",
        amount_cents: total,
        description: "Fees for #{label} (#{invoice.number})",
        occurred_at: now,
        invoice_id: invoice.id,
        recorded_by_id: Scope.user_id(scope)
      })
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{invoice: invoice}} -> {:ok, invoice}
      {:error, _, reason, _} -> {:error, reason}
    end
  end

  def list_invoices(%Scope{} = scope, student_id) do
    Repo.all(
      from(i in Invoice,
        where: i.student_id == ^student_id,
        order_by: [desc: i.issued_on],
        preload: [:lines, term: :academic_year]
      ),
      Scope.opts(scope)
    )
  end

  ## Payments

  @doc """
  Records a payment against a student, posts the ledger credit and texts a
  receipt to the primary guardian. Used for manual entries and by M-Pesa.
  """
  def record_payment(%Scope{} = scope, attrs) do
    case Students.get_student(scope, attrs[:student_id]) do
      nil ->
        {:error, "Student not found"}

      student ->
        attrs = Map.put_new(attrs, :paid_at, now())

        scope.school_id
        |> payment_multi(student, attrs, Scope.user_id(scope))
        |> Repo.transaction()
        |> after_payment(scope.school_id, student)
    end
  end

  @doc false
  # Shared with SchoolMs.Mpesa so both paths post identical ledger rows.
  def payment_multi(school_id, student, attrs, recorded_by_id) do
    Multi.new()
    |> Multi.insert(
      :payment,
      %Payment{school_id: school_id, recorded_by_id: recorded_by_id}
      |> Payment.changeset(Map.put(attrs, :student_id, student.id))
    )
    |> Multi.run(:ledger, fn repo, %{payment: p} ->
      repo.insert(%LedgerEntry{
        school_id: school_id,
        student_id: student.id,
        kind: "payment",
        amount_cents: -p.amount_cents,
        description: "Payment #{String.upcase(p.method)} #{p.reference}",
        occurred_at: p.paid_at,
        payment_id: p.id,
        recorded_by_id: recorded_by_id
      })
    end)
  end

  @doc false
  def after_payment({:ok, %{payment: payment}}, school_id, student) do
    send_receipt(school_id, student, payment)
    {:ok, payment}
  end

  def after_payment({:error, _step, reason, _}, _school_id, _student), do: {:error, reason}

  @doc false
  def send_receipt(school_id, student, payment) do
    with %{phone: phone} <- Students.primary_contact(school_id, student.id) do
      school = Repo.get!(SchoolMs.Schools.School, school_id)
      balance = balance(school_id, student.id)

      SMS.deliver(
        school_id,
        phone,
        "#{school.name}: Received #{Money.format(payment.amount_cents)} for " <>
          "#{Student.full_name(student)} (#{student.admission_no}). Ref #{payment.reference}. " <>
          "#{balance_text(balance)}",
        "receipt"
      )
    end
  end

  defp balance_text(balance) when balance > 0, do: "Balance: #{Money.format(balance)}."
  defp balance_text(0), do: "Fees fully paid. Thank you."
  defp balance_text(balance), do: "Credit: #{Money.format(-balance)}."

  def list_payments(%Scope{} = scope, filters \\ %{}) do
    page = max(filters[:page] || 1, 1)
    page_size = min(filters[:page_size] || 20, 200)

    query =
      from(p in Payment, join: s in assoc(p, :student), order_by: [desc: p.paid_at])
      |> then(fn q ->
        case filters[:search] do
          term when is_binary(term) and term != "" ->
            like = "%#{String.replace(term, ~r/[%_\\]/, "")}%"

            where(
              q,
              [p, s],
              ilike(p.reference, ^like) or ilike(s.admission_no, ^like) or
                ilike(s.first_name, ^like) or ilike(s.last_name, ^like)
            )

          _ ->
            q
        end
      end)
      |> then(fn q ->
        case filters[:method] do
          m when is_binary(m) -> where(q, [p], p.method == ^m)
          _ -> q
        end
      end)

    total = Repo.aggregate(query, :count, Scope.opts(scope))

    entries =
      query
      |> limit(^page_size)
      |> offset(^((page - 1) * page_size))
      |> preload([_p, s], student: s)
      |> Repo.all(Scope.opts(scope))

    %{entries: entries, total: total}
  end

  @doc "Totals collected on a date (East Africa Time), by method."
  def collections_on(%Scope{} = scope, %Date{} = date) do
    {from_utc, to_utc} = eat_day_bounds(date)

    Repo.all(
      from(p in Payment,
        where: p.paid_at >= ^from_utc and p.paid_at < ^to_utc,
        group_by: p.method,
        select: {p.method, sum(p.amount_cents), count(p.id)}
      ),
      Scope.opts(scope)
    )
    |> Enum.map(fn {method, total, count} ->
      %{method: method, total_cents: to_integer(total), count: count}
    end)
  end

  # Kenya is UTC+3 all year.
  defp eat_day_bounds(date) do
    from_utc = DateTime.new!(date, ~T[00:00:00], "Etc/UTC") |> DateTime.add(-3, :hour)
    {from_utc, DateTime.add(from_utc, 1, :day)}
  end

  ## Adjustments and opening balances

  @doc """
  Discount, waiver or bursary (negative amount) or an extra charge (positive).
  A description is required so the statement explains itself.
  """
  def add_adjustment(%Scope{} = scope, %{student_id: student_id} = attrs) do
    amount = attrs[:amount_cents] || 0
    description = attrs[:description] |> to_string() |> String.trim()

    cond do
      amount == 0 -> {:error, "Amount cannot be zero"}
      description == "" -> {:error, "Give a reason, e.g. \"Bursary – CDF\""}
      is_nil(Students.get_student(scope, student_id)) -> {:error, "Student not found"}
      true -> post_entry(scope, student_id, "adjustment", amount, description)
    end
  end

  def set_opening_balance(%Scope{} = scope, student_id, amount_cents) when amount_cents != 0 do
    post_entry(scope, student_id, "opening_balance", amount_cents, "Balance brought forward")
  end

  def set_opening_balance(_scope, _student_id, _zero), do: {:ok, nil}

  defp post_entry(scope, student_id, kind, amount, description) do
    Repo.insert(%LedgerEntry{
      school_id: scope.school_id,
      student_id: student_id,
      kind: kind,
      amount_cents: amount,
      description: description,
      occurred_at: now(),
      recorded_by_id: Scope.user_id(scope)
    })
  end

  ## Balances and statements

  def balance(school_id, student_id) do
    Repo.one(
      from(l in LedgerEntry,
        where: l.student_id == ^student_id,
        select: coalesce(sum(l.amount_cents), 0)
      ),
      school_id: school_id
    )
    |> to_integer()
  end

  def balances(%Scope{} = scope, student_ids) do
    Repo.all(
      from(l in LedgerEntry,
        where: l.student_id in ^student_ids,
        group_by: l.student_id,
        select: {l.student_id, sum(l.amount_cents)}
      ),
      Scope.opts(scope)
    )
    |> Map.new(fn {id, sum} -> {id, to_integer(sum)} end)
  end

  @doc "Ledger rows oldest first, each with the running balance after it."
  def statement(%Scope{} = scope, student_id) do
    Repo.all(
      from(l in LedgerEntry,
        where: l.student_id == ^student_id,
        order_by: [asc: l.occurred_at, asc: l.inserted_at]
      ),
      Scope.opts(scope)
    )
    |> Enum.map_reduce(0, fn entry, running ->
      running = running + entry.amount_cents
      {Map.put(entry, :balance_cents, running), running}
    end)
    |> elem(0)
  end

  @doc """
  Students owing at least `min_balance_cents` (default: anything owed), with
  their stream and primary contact. Optional `stream_id`.
  """
  def arrears(%Scope{} = scope, filters \\ %{}) do
    min = max(filters[:min_balance_cents] || 1, 1)

    query =
      from(l in LedgerEntry,
        join: s in assoc(l, :student),
        left_join: y in AcademicYear,
        on: y.school_id == s.school_id and y.current,
        left_join: e in Enrolment,
        on: e.student_id == s.id and e.academic_year_id == y.id,
        left_join: st in Stream,
        on: st.id == e.stream_id,
        group_by: [s.id, st.id],
        having: sum(l.amount_cents) >= ^min,
        order_by: [desc: sum(l.amount_cents)],
        select: %{student: s, stream: st, balance_cents: sum(l.amount_cents)}
      )

    query =
      case filters[:stream_id] do
        id when is_binary(id) -> where(query, [_l, _s, _y, _e, st], st.id == ^id)
        _ -> query
      end

    query
    |> Repo.all(Scope.opts(scope))
    |> Enum.map(fn row ->
      row
      |> Map.update!(:balance_cents, &to_integer/1)
      |> Map.put(:contact, Students.primary_contact(scope.school_id, row.student.id))
    end)
  end

  @doc "Texts each guardian in the arrears list their child's balance and how to pay."
  def send_fee_reminders(%Scope{} = scope, filters \\ %{}) do
    school = Schools.get_school(scope)

    pay_hint =
      if school.paybill,
        do: " Pay via M-Pesa Paybill #{school.paybill}, Account ",
        else: " Quote admission no. "

    sent =
      for %{contact: %{phone: phone}, student: s, balance_cents: bal} <- arrears(scope, filters) do
        SMS.deliver(
          scope.school_id,
          phone,
          "#{school.name}: Dear parent, #{Student.full_name(s)}'s fee balance is " <>
            "#{Money.format(bal)}.#{pay_hint}#{s.admission_no}. Thank you.",
          "fee_reminder"
        )
      end

    {:ok, length(sent)}
  end

  defp to_integer(%Decimal{} = d), do: Decimal.to_integer(d)
  defp to_integer(nil), do: 0
  defp to_integer(n) when is_integer(n), do: n

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
