defmodule SchoolMsWeb.Schema.Helpers do
  @moduledoc "Small resolver helpers shared by the type modules."

  @doc "Resolves an Ecto association, loading it if the parent didn't preload it."
  def assoc(name) do
    fn parent, _args, _res ->
      case Map.get(parent, name) do
        %Ecto.Association.NotLoaded{} ->
          {:ok, parent |> SchoolMs.Repo.preload(name) |> Map.get(name)}

        value ->
          {:ok, value}
      end
    end
  end

  @doc "Resolves a string key (for JSON snapshot maps)."
  def key(name) when is_binary(name),
    do: fn parent, _args, _res -> {:ok, Map.get(parent, name)} end

  def scope(%{context: %{scope: scope}}), do: scope
end
