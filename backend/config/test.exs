import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :school_ms, SchoolMs.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "school_ms_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :school_ms, Oban, testing: :manual

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :school_ms, SchoolMsWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "LMROWc7Nqri1YksbTdhRF51g6WpR3AaZjZMQv2Bchn70ARr0n3ffXNAN6DyLC5xQ",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

config :school_ms, sms_adapter: SchoolMs.SMS.LogAdapter, mpesa_simulator: true
