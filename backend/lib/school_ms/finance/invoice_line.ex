defmodule SchoolMs.Finance.InvoiceLine do
  use SchoolMs.Schema

  schema "invoice_lines" do
    field :school_id, :binary_id
    field :description, :string
    field :amount_cents, :integer

    belongs_to :invoice, SchoolMs.Finance.Invoice
  end
end
