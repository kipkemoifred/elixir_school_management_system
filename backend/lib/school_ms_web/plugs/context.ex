defmodule SchoolMsWeb.Plugs.Context do
  @moduledoc "Turns the Bearer access token into a `%SchoolMs.Scope{}` for GraphQL resolvers."
  @behaviour Plug

  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    context =
      with ["Bearer " <> token] <- get_req_header(conn, "authorization"),
           {:ok, scope} <- SchoolMs.Accounts.verify_access_token(token) do
        %{scope: scope}
      else
        _ -> %{}
      end

    Absinthe.Plug.put_options(conn, context: context)
  end
end
