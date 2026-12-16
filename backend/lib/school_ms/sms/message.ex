defmodule SchoolMs.SMS.Message do
  use SchoolMs.Schema

  schema "sms_messages" do
    # nil only for platform messages that belong to no school.
    field :school_id, :binary_id
    field :to, :string
    field :body, :string
    field :kind, :string
    field :status, :string, default: "queued"
    field :provider_id, :string
    field :error, :string
    field :sent_at, :utc_datetime
    timestamps()
  end
end
