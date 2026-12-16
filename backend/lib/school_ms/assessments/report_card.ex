defmodule SchoolMs.Assessments.ReportCard do
  use SchoolMs.Schema

  # A snapshot: once generated, later changes to grading bands, subjects or
  # class membership do not rewrite it. `subjects` holds per-subject rows.
  schema "report_cards" do
    field :school_id, :binary_id
    field :total, :integer
    field :mean, :float
    field :mean_grade, :string
    field :position, :integer
    field :out_of, :integer
    field :subjects, {:array, :map}, default: []
    field :class_teacher_remark, :string
    field :head_teacher_remark, :string

    belongs_to :exam, SchoolMs.Assessments.Exam
    belongs_to :student, SchoolMs.Students.Student
    belongs_to :stream, SchoolMs.Academics.Stream
    timestamps()
  end
end
