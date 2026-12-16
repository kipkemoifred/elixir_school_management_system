defmodule SchoolMs.Finance.Invoice do
  use SchoolMs.Schema

  schema "invoices" do
    field :school_id, :binary_id
    field :number, :string
    field :total_cents, :integer
    field :issued_on, :date

    belongs_to :student, SchoolMs.Students.Student
    belongs_to :term, SchoolMs.Schools.Term
    has_many :lines, SchoolMs.Finance.InvoiceLine
    timestamps()
  end
end
