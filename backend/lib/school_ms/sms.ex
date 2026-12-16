defmodule SchoolMs.SMS do
  @moduledoc """
  Outgoing SMS. Every message is stored first, then sent by an Oban job, so
  the log shows exactly what each parent received and failures retry.
  """

  import Ecto.Query

  alias SchoolMs.{Repo, Scope}
  alias SchoolMs.SMS.{Message, Worker}

  def deliver(school_id, to, body, kind) do
    Repo.transaction(fn ->
      message = Repo.insert!(%Message{school_id: school_id, to: to, body: body, kind: kind})
      Oban.insert!(Worker.new(%{message_id: message.id}))
      message
    end)
  end

  def list_messages(%Scope{} = scope, filters \\ %{}) do
    page = max(filters[:page] || 1, 1)
    page_size = min(filters[:page_size] || 20, 200)

    query =
      from(m in Message, order_by: [desc: m.inserted_at])
      |> then(fn q ->
        case filters[:kind] do
          k when is_binary(k) -> where(q, [m], m.kind == ^k)
          _ -> q
        end
      end)

    %{
      total: Repo.aggregate(query, :count, Scope.opts(scope)),
      entries:
        query
        |> limit(^page_size)
        |> offset(^((page - 1) * page_size))
        |> Repo.all(Scope.opts(scope))
    }
  end
end
