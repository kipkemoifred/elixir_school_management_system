defmodule SchoolMs.Accounts.OtpCode do
  use SchoolMs.Schema

  schema "otp_codes" do
    field :phone, :string
    field :code_hash, :binary
    field :expires_at, :utc_datetime
    field :attempts, :integer, default: 0
    field :used_at, :utc_datetime
    timestamps(updated_at: false)
  end
end
