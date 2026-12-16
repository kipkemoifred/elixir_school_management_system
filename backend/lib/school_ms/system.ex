defmodule SchoolMs.System do
  @moduledoc """
  Platform-level checks that are not tied to any school.
  """

  alias SchoolMs.Repo

  @doc """
  Reports whether the app and its database are reachable.
  """
  def health do
    %{
      status: :ok,
      version: Application.spec(:school_ms, :vsn) |> to_string(),
      database: database_up?(),
      server_time: DateTime.utc_now()
    }
  end

  defp database_up? do
    match?({:ok, _}, Repo.query("SELECT 1"))
  rescue
    _ -> false
  end
end
