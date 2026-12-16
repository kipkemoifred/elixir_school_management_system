defmodule SchoolMs.Students.Guardian do
  use SchoolMs.Schema

  schema "guardians" do
    field :school_id, :binary_id
    field :name, :string
    field :phone, :string
    field :email, :string

    belongs_to :user, SchoolMs.Accounts.User
    timestamps()
  end

  def changeset(guardian, attrs) do
    guardian
    |> cast(attrs, [:name, :phone, :email])
    |> validate_required([:name, :phone])
    |> SchoolMs.Phone.validate(:phone)
    |> unique_constraint([:school_id, :phone])
  end
end
