defmodule SchoolMs.SMS.AfricasTalking do
  @moduledoc """
  Africa's Talking bulk SMS. Configure in runtime.exs:

      config :school_ms, SchoolMs.SMS.AfricasTalking,
        username: "sandbox" | "your-app-username",
        api_key: "...",
        sandbox: true | false
  """
  @behaviour SchoolMs.SMS.Adapter

  @impl true
  def send_sms(to, body, sender_id) do
    config = Application.fetch_env!(:school_ms, __MODULE__)

    host =
      if config[:sandbox],
        do: "https://api.sandbox.africastalking.com",
        else: "https://api.africastalking.com"

    form =
      [username: config[:username], to: to, message: body]
      |> then(&if sender_id && !config[:sandbox], do: &1 ++ [from: sender_id], else: &1)

    case Req.post(host <> "/version1/messaging",
           form: form,
           headers: [apikey: config[:api_key], accept: "application/json"],
           retry: false
         ) do
      {:ok, %{status: 201, body: %{"SMSMessageData" => %{"Recipients" => [recipient | _]}}}} ->
        if recipient["statusCode"] in [100, 101, 102],
          do: {:ok, recipient["messageId"]},
          else: {:error, recipient["status"] || "rejected"}

      {:ok, %{status: status, body: body}} ->
        {:error, "HTTP #{status}: #{inspect(body) |> String.slice(0, 200)}"}

      {:error, exception} ->
        {:error, Exception.message(exception)}
    end
  end
end
