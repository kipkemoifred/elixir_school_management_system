defmodule SchoolMs.Finance.FeeStructureLine do
  use SchoolMs.Schema

  schema "fee_structure_lines" do
    field :school_id, :binary_id
    field :amount_cents, :integer

    belongs_to :term, SchoolMs.Schools.Term
    belongs_to :grade_level, SchoolMs.Academics.GradeLevel
    belongs_to :fee_item, SchoolMs.Finance.FeeItem
    timestamps()
  end
end
