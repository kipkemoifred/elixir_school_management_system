defmodule SchoolMsWeb.Schema.SystemTypes do
  @moduledoc "Platform-level types: health and, later, version/feature flags."

  use Absinthe.Schema.Notation

  alias SchoolMsWeb.Resolvers

  enum :health_status do
    value :ok
  end

  object :health do
    field :status, non_null(:health_status)
    field :version, non_null(:string)
    field :database, non_null(:boolean), description: "True when PostgreSQL answers a query"
    field :server_time, non_null(:datetime)
  end

  object :system_queries do
    @desc "Liveness check used by the frontend, load balancers and CI"
    field :health, non_null(:health) do
      resolve &Resolvers.System.health/3
    end
  end
end
