defmodule SchoolMs.Accounts.Membership do
  use SchoolMs.Schema

  schema "memberships" do
    field :role, :string
    field :active, :boolean, default: true

    belongs_to :user, SchoolMs.Accounts.User
    belongs_to :school, SchoolMs.Schools.School
    timestamps()
  end

  def changeset(membership, attrs) do
    membership
    |> cast(attrs, [:role, :active, :user_id, :school_id])
    |> validate_required([:role, :user_id, :school_id])
    |> validate_inclusion(:role, SchoolMs.Policy.roles())
    |> unique_constraint([:user_id, :school_id, :role])
  end
end
