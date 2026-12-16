defmodule SchoolMs.Schools.Term do
  use SchoolMs.Schema

  alias SchoolMs.Schools.AcademicYear

  schema "terms" do
    field :school_id, :binary_id
    field :number, :integer
    field :starts_on, :date
    field :ends_on, :date

    belongs_to :academic_year, AcademicYear
    timestamps()
  end

  def changeset(term, attrs) do
    term
    |> cast(attrs, [:number, :starts_on, :ends_on, :academic_year_id])
    |> validate_required([:number, :starts_on, :ends_on, :academic_year_id])
    |> validate_inclusion(:number, 1..3)
    |> AcademicYear.validate_dates()
    |> unique_constraint([:academic_year_id, :number], message: "already exists for this year")
  end

  def label(%__MODULE__{number: n, academic_year: %{name: year}}), do: "Term #{n} #{year}"
  def label(%__MODULE__{number: n}), do: "Term #{n}"
end
