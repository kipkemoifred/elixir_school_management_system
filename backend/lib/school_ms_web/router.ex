defmodule SchoolMsWeb.Router do
  @moduledoc false

  use SchoolMsWeb, :router

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :graphql do
    plug :accepts, ["json"]
    plug SchoolMsWeb.Plugs.Context
  end

  scope "/api" do
    pipe_through :graphql

    forward "/graphql", Absinthe.Plug, schema: SchoolMsWeb.Schema
  end

  scope "/api", SchoolMsWeb do
    pipe_through :api

    get "/health", HealthController, :show
  end

  scope "/api/payments/c2b/:token", SchoolMsWeb do
    pipe_through :api

    post "/validation", C2BController, :validation
    post "/confirmation", C2BController, :confirmation
  end

  if Application.compile_env(:school_ms, :dev_routes) do
    scope "/api" do
      pipe_through :graphql

      forward "/graphiql", Absinthe.Plug.GraphiQL,
        schema: SchoolMsWeb.Schema,
        interface: :playground
    end
  end
end
