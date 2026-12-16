defmodule SchoolMs.Accounts.RefreshToken do
  use SchoolMs.Schema

  schema "refresh_tokens" do
    field :token_hash, :binary
    field :expires_at, :utc_datetime
    field :revoked_at, :utc_datetime

    belongs_to :user, SchoolMs.Accounts.User
    belongs_to :membership, SchoolMs.Accounts.Membership
    timestamps(updated_at: false)
  end
end
