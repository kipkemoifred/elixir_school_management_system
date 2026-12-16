defmodule SchoolMs.Schools.AcademicYear do
  use SchoolMs.Schema

  schema "academic_years" do
    field :school_id, :binary_id
    field :name, :string
    field :starts_on, :date
    field :ends_on, :date
    field :current, :boolean, default: false

    has_many :terms, SchoolMs.Schools.Term, preload_order: [asc: :number]
    timestamps()
  end

  def changeset(year, attrs) do
    year
    |> cast(attrs, [:name, :starts_on, :ends_on, :current])
    |> validate_required([:name, :starts_on, :ends_on])
    |> validate_dates()
    |> unique_constraint([:school_id, :name])
  end

  def validate_dates(changeset) do
    starts_on = get_field(changeset, :starts_on)
    ends_on = get_field(changeset, :ends_on)

    if starts_on && ends_on && Date.compare(ends_on, starts_on) != :gt,
      do: add_error(changeset, :ends_on, "must be after the start date"),
      else: changeset
  end
end
