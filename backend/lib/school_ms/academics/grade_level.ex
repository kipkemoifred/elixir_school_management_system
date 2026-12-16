defmodule SchoolMs.Academics.GradeLevel do
  use SchoolMs.Schema

  schema "grade_levels" do
    field :school_id, :binary_id
    field :name, :string
    field :curriculum, :string, default: "cbc"
    field :rank, :integer

    many_to_many :subjects, SchoolMs.Academics.Subject,
      join_through: SchoolMs.Academics.GradeLevelSubject,
      preload_order: [asc: :name]

    timestamps()
  end

  def changeset(level, attrs) do
    level
    |> cast(attrs, [:name, :curriculum, :rank])
    |> validate_required([:name, :curriculum, :rank])
    |> validate_inclusion(:curriculum, ~w(cbc 844))
    |> unique_constraint([:school_id, :name])
  end
end
