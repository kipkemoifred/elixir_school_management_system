defmodule SchoolMs.Students.Enrolment do
  use SchoolMs.Schema

  # One row per student per academic year; never overwritten, so history stays correct.
  schema "enrolments" do
    field :school_id, :binary_id

    belongs_to :student, SchoolMs.Students.Student
    belongs_to :stream, SchoolMs.Academics.Stream
    belongs_to :academic_year, SchoolMs.Schools.AcademicYear
    timestamps()
  end
end
