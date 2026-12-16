defmodule SchoolMsWeb.Schema.AuthorizationTest do
  use SchoolMsWeb.ConnCase, async: true

  import SchoolMs.Fixtures

  defp gql(conn, query, variables \\ %{}) do
    conn |> post("/api/graphql", %{query: query, variables: variables}) |> json_response(200)
  end

  defp as(user) do
    %{access_token: token} = SchoolMs.Accounts.issue_tokens(user)
    build_conn() |> put_req_header("authorization", "Bearer " <> token)
  end

  test "logging in returns tokens; bad passwords do not", %{conn: conn} do
    %{admin: admin} = school_fixture()

    q =
      "mutation($e:String!,$p:String!){ login(email:$e,password:$p){ accessToken refreshToken } }"

    assert %{"data" => %{"login" => %{"accessToken" => _}}} =
             gql(conn, q, %{e: admin.email, p: "password123"})

    assert %{"errors" => [%{"message" => "Invalid email or password"}]} =
             gql(build_conn(), q, %{e: admin.email, p: "nope"})
  end

  test "anonymous and under-privileged requests are refused" do
    ctx = school_fixture()
    teacher = staff_fixture(ctx.admin_scope, "teacher")

    assert %{"errors" => [%{"extensions" => %{"code" => "UNAUTHENTICATED"}}]} =
             gql(build_conn(), "{ students { total } }")

    assert %{"errors" => [%{"extensions" => %{"code" => "FORBIDDEN"}}]} =
             gql(as(teacher.user), "{ payments { total } }")

    assert %{"data" => %{"me" => %{"role" => "school_admin", "permissions" => perms}}} =
             gql(as(ctx.admin), "{ me { role permissions } }")

    assert "finance_manage" in perms
  end

  test "validation errors name the field" do
    ctx = school_fixture()

    assert %{"errors" => [%{"message" => "Ends on must be after the start date"}]} =
             gql(
               as(ctx.admin),
               ~s|mutation { createAcademicYear(input:{name:"X", startsOn:"2027-01-10", endsOn:"2027-01-01"}){ id } }|
             )
  end
end
