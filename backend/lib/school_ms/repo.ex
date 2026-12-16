defmodule SchoolMs.Repo do
  @moduledoc false

  use Ecto.Repo,
    otp_app: :school_ms,
    adapter: Ecto.Adapters.Postgres

  require Ecto.Query

  @doc """
  Tenant guard. Any query whose source schema has a `school_id` field must
  pass `school_id: id` (it is added as a filter) or `skip_school_id: true`.
  A query on a school-owned table without either raises, so one school can
  never read another school's rows by accident.
  """
  @impl true
  def prepare_query(_operation, query, opts) do
    cond do
      opts[:skip_school_id] || opts[:ecto_query] in [:schema_migration, :preload] ->
        {query, opts}

      not tenant_query?(query) ->
        {query, opts}

      school_id = opts[:school_id] ->
        {Ecto.Query.where(query, [q], q.school_id == ^school_id), opts}

      true ->
        raise ArgumentError,
              "query on #{inspect(source_schema(query))} needs school_id or skip_school_id"
    end
  end

  defp tenant_query?(query) do
    case source_schema(query) do
      nil -> false
      schema -> :school_id in schema.__schema__(:fields)
    end
  end

  defp source_schema(%Ecto.Query{from: %{source: {_table, schema}}}) when is_atom(schema),
    do: schema

  defp source_schema(_query), do: nil
end
