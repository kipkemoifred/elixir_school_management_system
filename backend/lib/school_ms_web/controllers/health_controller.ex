defmodule SchoolMsWeb.HealthController do
  @moduledoc "Plain GET health check for load balancers (Railway)."
  use SchoolMsWeb, :controller

  def show(conn, _params) do
    health = SchoolMs.System.health()
    status = if health.database, do: 200, else: 503
    conn |> put_status(status) |> json(health)
  end
end
