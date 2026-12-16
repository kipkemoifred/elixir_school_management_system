defmodule SchoolMs.Finance.LedgerEntry do
  use SchoolMs.Schema

  # Append-only. Positive amounts increase what the student owes; negative
  # amounts (payments, waivers) reduce it. Balance = sum of amount_cents.
  @kinds ~w(opening_balance invoice payment adjustment)

  schema "ledger_entries" do
    field :school_id, :binary_id
    field :kind, :string
    field :amount_cents, :integer
    field :description, :string
    field :occurred_at, :utc_datetime

    belongs_to :student, SchoolMs.Students.Student
    belongs_to :invoice, SchoolMs.Finance.Invoice
    belongs_to :payment, SchoolMs.Finance.Payment
    belongs_to :recorded_by, SchoolMs.Accounts.User
    timestamps(updated_at: false)
  end

  def kinds, do: @kinds
end
