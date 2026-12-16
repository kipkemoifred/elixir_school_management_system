# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :school_ms, SchoolMs.Repo,
  migration_primary_key: [type: :binary_id],
  migration_foreign_key: [type: :binary_id],
  migration_timestamps: [type: :utc_datetime]

config :school_ms,
  ecto_repos: [SchoolMs.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

# Configure the endpoint
config :school_ms, SchoolMsWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: SchoolMsWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: SchoolMs.PubSub,
  live_view: [signing_salt: "IlvENjy9"]

# Background jobs. Queues map to the integrations in docs/IMPLEMENTATION_PLAN.md.
config :school_ms, Oban,
  engine: Oban.Engines.Basic,
  repo: SchoolMs.Repo,
  queues: [default: 10, sms: 5, payments: 5, pdf: 2],
  plugins: [Oban.Plugins.Pruner]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
