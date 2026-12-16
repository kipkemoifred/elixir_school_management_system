defmodule SchoolMs.Mpesa.Transaction do
  use SchoolMs.Schema

  # status: matched (auto-allocated), unmatched (needs the bursar), resolved (allocated by hand)
  schema "mpesa_transactions" do
    field :school_id, :binary_id
    field :trans_id, :string
    field :bill_ref, :string
    field :amount_cents, :integer
    field :msisdn, :string
    field :payer_name, :string
    field :trans_time, :utc_datetime
    field :status, :string
    field :raw, :map

    belongs_to :payment, SchoolMs.Finance.Payment
    timestamps()
  end
end
