defmodule SchoolMsWeb.Schema.SystemTypesTest do
  use SchoolMsWeb.ConnCase, async: true

  @query """
  query { health { status version database serverTime } }
  """

  test "health reports the app and database as up", %{conn: conn} do
    conn = post(conn, "/api/graphql", %{query: @query})

    assert %{"data" => %{"health" => health}} = json_response(conn, 200)
    assert health["status"] == "OK"
    assert health["database"] == true
    assert is_binary(health["version"])
  end
end
