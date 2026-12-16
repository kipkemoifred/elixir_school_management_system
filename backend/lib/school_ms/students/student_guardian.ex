defmodule SchoolMs.Students.StudentGuardian do
  use SchoolMs.Schema

  schema "student_guardians" do
    field :school_id, :binary_id
    field :relationship, :string, default: "parent"
    field :primary, :boolean, default: false

    belongs_to :student, SchoolMs.Students.Student
    belongs_to :guardian, SchoolMs.Students.Guardian
    timestamps()
  end
end
