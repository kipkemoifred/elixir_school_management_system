defmodule SchoolMsWeb.Resolvers.Finance do
  @moduledoc false

  import SchoolMsWeb.Schema.Helpers, only: [scope: 1]

  alias SchoolMs.{Finance, Mpesa, SMS}

  def fee_items(_, _, res), do: {:ok, Finance.list_fee_items(scope(res))}

  def create_fee_item(_, %{name: name}, res),
    do: Finance.create_fee_item(scope(res), %{name: name})

  def fee_structure(_, %{term_id: id}, res), do: {:ok, Finance.fee_structure(scope(res), id)}

  def set_fee_line(_, %{input: input}, res) do
    with {:ok, _} <- Finance.set_fee_line(scope(res), input),
         do: {:ok, Finance.fee_structure(scope(res), input.term_id)}
  end

  def generate_invoices(_, %{term_id: id}, res), do: Finance.generate_invoices(scope(res), id)

  def invoices(_, %{student_id: id}, res), do: {:ok, Finance.list_invoices(scope(res), id)}

  def statement(_, %{student_id: id}, res), do: {:ok, Finance.statement(scope(res), id)}

  def payments(_, args, res), do: {:ok, Finance.list_payments(scope(res), args)}

  def record_payment(_, %{input: input}, res), do: Finance.record_payment(scope(res), input)

  def add_adjustment(_, %{input: input}, res) do
    with {:ok, _} <- Finance.add_adjustment(scope(res), input), do: {:ok, true}
  end

  def arrears(_, args, res), do: {:ok, Finance.arrears(scope(res), args)}

  def send_reminders(_, args, res), do: Finance.send_fee_reminders(scope(res), args)

  def collections(_, args, res) do
    date = args[:date] || DateTime.utc_now() |> DateTime.add(3, :hour) |> DateTime.to_date()
    {:ok, Finance.collections_on(scope(res), date)}
  end

  def mpesa_transactions(_, args, res),
    do: {:ok, Mpesa.list_transactions(scope(res), args[:status])}

  def resolve_mpesa(_, %{id: id, student_id: student_id}, res),
    do: Mpesa.resolve(scope(res), id, student_id)

  def simulate_mpesa(_, %{input: input}, res), do: Mpesa.simulate(scope(res), input)

  def sms_messages(_, args, res), do: {:ok, SMS.list_messages(scope(res), args)}

  def term_of_invoice(invoice, _, _) do
    {:ok, SchoolMs.Repo.preload(invoice, term: :academic_year).term}
  end
end
