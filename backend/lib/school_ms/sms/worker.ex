defmodule SchoolMs.SMS.Worker do
  @moduledoc false
  use Oban.Worker, queue: :sms, max_attempts: 5

  alias SchoolMs.Repo
  alias SchoolMs.Schools.School
  alias SchoolMs.SMS.Message

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"message_id" => id}, attempt: attempt, max_attempts: max}) do
    message = Repo.get!(Message, id, skip_school_id: true)
    sender_id = message.school_id && Repo.get!(School, message.school_id).sms_sender_id
    adapter = Application.get_env(:school_ms, :sms_adapter, SchoolMs.SMS.LogAdapter)

    case adapter.send_sms(message.to, message.body, sender_id) do
      {:ok, provider_id} ->
        update(message,
          status: "sent",
          provider_id: provider_id,
          error: nil,
          sent_at: DateTime.utc_now() |> DateTime.truncate(:second)
        )

        :ok

      {:error, reason} ->
        update(message, status: if(attempt >= max, do: "failed", else: "retrying"), error: reason)
        {:error, reason}
    end
  end

  defp update(message, changes), do: message |> Ecto.Changeset.change(changes) |> Repo.update!()
end
