defmodule SchoolMs.Academics.GradeLevelSubject do
  use Ecto.Schema

  @primary_key false
  @foreign_key_type :binary_id
  schema "grade_level_subjects" do
    field :school_id, :binary_id
    belongs_to :grade_level, SchoolMs.Academics.GradeLevel, primary_key: true
    belongs_to :subject, SchoolMs.Academics.Subject, primary_key: true
  end
end
