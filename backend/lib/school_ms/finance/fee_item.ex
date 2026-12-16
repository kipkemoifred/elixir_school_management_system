defmodule SchoolMs.Finance.FeeItem do
  use SchoolMs.Schema

  schema "fee_items" do
    field :school_id, :binary_id
    field :name, :string
    timestamps()
  end

  def changeset(item, attrs) do
    item
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> unique_constraint([:school_id, :name])
  end
end
