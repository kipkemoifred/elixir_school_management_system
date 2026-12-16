defmodule SchoolMs.Assessments.Mark do
  use SchoolMs.Schema

  schema "marks" do
    field :school_id, :binary_id
    field :score, :integer

    belongs_to :exam, SchoolMs.Assessments.Exam
    belongs_to :student, SchoolMs.Students.Student
    belongs_to :subject, SchoolMs.Academics.Subject
    belongs_to :entered_by, SchoolMs.Accounts.User
    timestamps()
  end
end
