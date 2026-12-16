defmodule SchoolMs.AccountsTest do
  use SchoolMs.DataCase, async: true

  import SchoolMs.Fixtures

  alias SchoolMs.{Accounts, Repo}
  alias SchoolMs.SMS.Message

  setup do
    ctx = school_fixture()
    Map.merge(ctx, setup_school(ctx.admin_scope))
  end

  test "staff login, token verification and refresh rotation", %{admin: admin, school: school} do
    assert {:error, _} = Accounts.authenticate(admin.email, "wrong-password")
    assert {:ok, user} = Accounts.authenticate(String.upcase(admin.email), "password123")

    tokens = Accounts.issue_tokens(user)
    assert {:ok, scope} = Accounts.verify_access_token(tokens.access_token)
    assert scope.school_id == school.id
    assert scope.role == "school_admin"

    assert {:ok, new_tokens} = Accounts.refresh(tokens.refresh_token)

    assert {:error, _} = Accounts.refresh(tokens.refresh_token),
           "old refresh token must be single-use"

    assert {:ok, _} = Accounts.refresh(new_tokens.refresh_token)
  end

  test "parent logs in with an OTP and sees only a parent membership", ctx do
    student = student_fixture(ctx.admin_scope, ctx.stream)
    [%{guardian: guardian}] = SchoolMs.Students.list_guardian_links(ctx.admin_scope, student.id)

    assert :ok = Accounts.request_otp(guardian.phone)
    [sms] = Repo.all(from(m in Message, where: m.kind == "otp"), school_id: ctx.school.id)
    [code] = Regex.run(~r/\d{6}/, sms.body)

    wrong = if code == "000000", do: "111111", else: "000000"
    assert {:error, _} = Accounts.verify_otp(guardian.phone, wrong)
    assert {:ok, tokens} = Accounts.verify_otp(guardian.phone, code)
    assert {:ok, scope} = Accounts.verify_access_token(tokens.access_token)
    assert scope.role == "parent"
    assert SchoolMs.Students.parent_of?(scope, student.id)

    assert {:error, _} = Accounts.verify_otp(guardian.phone, code), "a code works only once"
  end

  test "unknown phones get the same answer and no SMS", %{school: school} do
    assert :ok = Accounts.request_otp("0799000111")
    assert Repo.all(Message, school_id: school.id) |> Enum.filter(&(&1.kind == "otp")) == []
  end

  test "OTP requests are rate limited", ctx do
    student = student_fixture(ctx.admin_scope, ctx.stream)
    [%{guardian: g}] = SchoolMs.Students.list_guardian_links(ctx.admin_scope, student.id)

    for _ <- 1..3, do: assert(:ok = Accounts.request_otp(g.phone))
    assert {:error, "Too many" <> _} = Accounts.request_otp(g.phone)
  end
end
