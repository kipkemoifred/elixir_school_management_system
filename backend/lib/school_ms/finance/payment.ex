defmodule SchoolMs.Finance.Payment do
  use SchoolMs.Schema

  @methods ~w(mpesa bank cash cheque)

  schema "payments" do
    field :school_id, :binary_id
    field :amount_cents, :integer
    field :method, :string
    field :source, :string, default: "manual"
    field :reference, :string
    field :paid_at, :utc_datetime
    field :payer_name, :string
    field :payer_phone, :string

    belongs_to :student, SchoolMs.Students.Student
    belongs_to :recorded_by, SchoolMs.Accounts.User
    timestamps()
  end

  def changeset(payment, attrs) do
    payment
    |> cast(attrs, [
      :student_id,
      :amount_cents,
      :method,
      :source,
      :reference,
      :paid_at,
      :payer_name,
      :payer_phone
    ])
    |> put_default_reference()
    |> validate_required([:student_id, :amount_cents, :method, :reference, :paid_at])
    |> update_change(:reference, &(&1 |> String.trim() |> String.upcase()))
    |> validate_number(:amount_cents, greater_than: 0)
    |> validate_inclusion(:method, @methods)
    |> unique_constraint([:school_id, :reference],
      message: "has already been recorded — this payment may be a duplicate"
    )
  end

  # Cash has no external reference, so generate a receipt number.
  defp put_default_reference(changeset) do
    if get_field(changeset, :method) == "cash" and blank?(get_field(changeset, :reference)) do
      suffix = :crypto.strong_rand_bytes(4) |> Base.encode32(padding: false)
      put_change(changeset, :reference, "CASH-" <> suffix)
    else
      changeset
    end
  end

  defp blank?(value), do: value in [nil, ""]
end
