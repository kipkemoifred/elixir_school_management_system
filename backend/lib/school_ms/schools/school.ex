defmodule SchoolMs.Schools.School do
  use SchoolMs.Schema

  schema "schools" do
    field :name, :string
    field :code, :string
    field :county, :string
    field :phone, :string
    field :email, :string
    field :paybill, :string
    field :sms_sender_id, :string
    field :mpesa_callback_token, :string, redact: true
    field :withhold_results_over_cents, :integer
    timestamps()
  end

  def create_changeset(school, attrs) do
    school
    |> settings_changeset(attrs)
    |> cast(attrs, [:code])
    |> validate_required([:code])
    |> update_change(:code, &(&1 |> String.trim() |> String.upcase()))
    |> validate_format(:code, ~r/^[A-Z0-9-]{2,20}$/, message: "use 2–20 letters, digits or -")
    |> unique_constraint(:code)
    |> put_change(
      :mpesa_callback_token,
      :crypto.strong_rand_bytes(18) |> Base.url_encode64(padding: false)
    )
  end

  def settings_changeset(school, attrs) do
    school
    |> cast(attrs, [
      :name,
      :county,
      :phone,
      :email,
      :paybill,
      :sms_sender_id,
      :withhold_results_over_cents
    ])
    |> validate_required([:name])
    |> SchoolMs.Phone.validate(:phone)
    |> validate_number(:withhold_results_over_cents, greater_than_or_equal_to: 0)
  end
end
