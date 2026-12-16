defmodule SchoolMsWeb.Middleware.HandleErrors do
  @moduledoc "Maps context errors (changesets, :not_found, strings) to GraphQL errors."
  @behaviour Absinthe.Middleware

  alias SchoolMsWeb.ErrorHelpers

  @impl true
  def call(%{errors: errors} = resolution, _config) do
    %{resolution | errors: Enum.flat_map(errors, &format/1)}
  end

  defp format(%Ecto.Changeset{} = changeset) do
    for %{field: field, message: message} <- ErrorHelpers.messages(changeset) do
      %{message: "#{humanize(field)} #{message}", extensions: %{code: "INVALID", field: field}}
    end
  end

  defp format(:not_found), do: [%{message: "Not found", extensions: %{code: "NOT_FOUND"}}]

  defp format(:forbidden),
    do: [%{message: "You do not have permission to do this", extensions: %{code: "FORBIDDEN"}}]

  defp format(message) when is_binary(message), do: [message]
  defp format(%{message: _} = error), do: [error]
  defp format(other), do: [inspect(other)]

  defp humanize(field), do: field |> String.replace("_", " ") |> String.capitalize()
end
