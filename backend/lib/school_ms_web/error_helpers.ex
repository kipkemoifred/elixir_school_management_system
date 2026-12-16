defmodule SchoolMsWeb.ErrorHelpers do
  @moduledoc "Turns changeset errors into plain messages for the API."

  def interpolate(msg, opts) do
    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end

  def messages(%Ecto.Changeset{} = changeset) do
    changeset
    |> Ecto.Changeset.traverse_errors(fn {msg, opts} -> interpolate(msg, opts) end)
    |> flatten()
  end

  defp flatten(errors, prefix \\ nil) do
    Enum.flat_map(errors, fn
      {field, msgs} when is_list(msgs) ->
        Enum.flat_map(msgs, fn
          msg when is_binary(msg) -> [%{field: label(prefix, field), message: msg}]
          nested when is_map(nested) -> flatten(nested, label(prefix, field))
        end)

      {field, nested} when is_map(nested) ->
        flatten(nested, label(prefix, field))
    end)
  end

  defp label(nil, field), do: to_string(field)
  defp label(prefix, field), do: "#{prefix}.#{field}"
end
