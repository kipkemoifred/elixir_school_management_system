defmodule SchoolMs.SMS.LogAdapter do
  @moduledoc "Development adapter: writes the SMS to the server log instead of sending it."
  @behaviour SchoolMs.SMS.Adapter

  require Logger

  @impl true
  def send_sms(to, body, sender_id) do
    Logger.info("[SMS → #{to} from #{sender_id || "default"}] #{body}")
    {:ok, "dev-log"}
  end
end
