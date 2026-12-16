defmodule SchoolMsWeb.Resolvers.System do
  @moduledoc false

  def health(_parent, _args, _resolution) do
    {:ok, SchoolMs.System.health()}
  end
end
