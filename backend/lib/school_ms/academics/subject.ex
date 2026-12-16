defmodule SchoolMs.Academics.Subject do
  use SchoolMs.Schema

  schema "subjects" do
    field :school_id, :binary_id
    field :code, :string
    field :name, :string
    timestamps()
  end

  def changeset(subject, attrs) do
    subject
    |> cast(attrs, [:code, :name])
    |> validate_required([:code, :name])
    |> update_change(:code, &(&1 |> String.trim() |> String.upcase()))
    |> unique_constraint([:school_id, :code])
  end
end
