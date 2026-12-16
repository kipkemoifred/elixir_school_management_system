defmodule SchoolMs.SMS.Adapter do
  @moduledoc "An SMS provider. Configure with `config :school_ms, :sms_adapter, Module`."

  @callback send_sms(to :: String.t(), body :: String.t(), sender_id :: String.t() | nil) ::
              {:ok, provider_id :: String.t()} | {:error, reason :: String.t()}
end
