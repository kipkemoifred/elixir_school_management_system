defmodule SchoolMs.Assessments.Exam do
  use SchoolMs.Schema

  schema "exams" do
    field :school_id, :binary_id
    field :name, :string
    field :status, :string, default: "draft"
    field :published_at, :utc_datetime

    belongs_to :term, SchoolMs.Schools.Term
    timestamps()
  end

  def changeset(exam, attrs) do
    exam
    |> cast(attrs, [:name, :term_id])
    |> validate_required([:name, :term_id])
    |> unique_constraint([:term_id, :name], message: "already exists for this term")
  end
end
