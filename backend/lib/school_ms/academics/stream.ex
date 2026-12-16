defmodule SchoolMs.Academics.Stream do
  use SchoolMs.Schema

  schema "streams" do
    field :school_id, :binary_id
    field :name, :string

    belongs_to :grade_level, SchoolMs.Academics.GradeLevel
    belongs_to :academic_year, SchoolMs.Schools.AcademicYear
    belongs_to :class_teacher, SchoolMs.Accounts.User
    timestamps()
  end

  def changeset(stream, attrs) do
    stream
    |> cast(attrs, [:name, :grade_level_id, :academic_year_id, :class_teacher_id])
    |> validate_required([:name, :grade_level_id, :academic_year_id])
    |> unique_constraint([:academic_year_id, :name], message: "already exists this year")
  end
end
