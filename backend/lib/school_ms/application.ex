defmodule SchoolMs.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      SchoolMsWeb.Telemetry,
      SchoolMs.Repo,
      {DNSCluster, query: Application.get_env(:school_ms, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: SchoolMs.PubSub},
      {Oban, Application.fetch_env!(:school_ms, Oban)},
      # Start a worker by calling: SchoolMs.Worker.start_link(arg)
      # {SchoolMs.Worker, arg},
      # Start to serve requests, typically the last entry
      SchoolMsWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: SchoolMs.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    SchoolMsWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
