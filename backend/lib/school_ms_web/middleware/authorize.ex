defmodule SchoolMsWeb.Middleware.Authorize do
  @moduledoc """
  `middleware Authorize` — any logged-in user.
  `middleware Authorize, :finance_manage` — needs that permission.
  `middleware Authorize, [:a, :b]` — needs any of them.
  """
  @behaviour Absinthe.Middleware

  alias SchoolMs.Policy

  @impl true
  def call(%{context: %{scope: scope}} = resolution, permission) do
    allowed =
      case permission do
        p when p in [nil, []] -> true
        list when is_list(list) -> Enum.any?(list, &Policy.can?(scope, &1))
        p -> Policy.can?(scope, p)
      end

    cond do
      not allowed ->
        error(resolution, "You do not have permission to do this", "FORBIDDEN")

      permission not in [nil, [], :platform_manage] and is_nil(scope.school_id) ->
        error(resolution, "Choose a school first", "NO_SCHOOL")

      true ->
        resolution
    end
  end

  def call(resolution, _permission),
    do: error(resolution, "Please log in", "UNAUTHENTICATED")

  defp error(resolution, message, code) do
    Absinthe.Resolution.put_result(
      resolution,
      {:error, %{message: message, extensions: %{code: code}}}
    )
  end
end
