defmodule SchoolMs.ImporterTest do
  use SchoolMs.DataCase, async: true

  import SchoolMs.Fixtures

  alias SchoolMs.{Finance, Students}
  alias SchoolMs.Students.Importer

  setup do
    ctx = school_fixture()
    Map.merge(ctx, setup_school(ctx.admin_scope))
  end

  @good """
  Admission No,First Name,Last Name,Gender,Date of Birth,Stream,Guardian Name,Guardian Phone,Guardian Relationship,Opening Balance
  A100,Amani,Otieno,M,12/03/2013,7 East,Grace Otieno,0712 345 678,Mother,"12,500"
  A101,Wanjiru,Kamau,F,2013-07-01,7 east,Peter Kamau,254722000111,Father,
  """

  test "a valid file is checked, then imported with guardians and opening balances", %{
    admin_scope: scope
  } do
    assert {:ok, %{rows: 2, valid: 2, errors: [], created: 0}} = Importer.run(scope, @good)
    assert Students.list_students(scope).total == 0

    assert {:ok, %{created: 2}} = Importer.run(scope, @good, dry_run: false)
    %{entries: [amani, _]} = Students.list_students(scope)
    assert amani.admission_no == "A100"
    assert amani.current_stream.name == "7 East"
    assert Finance.balance(scope.school_id, amani.id) == 1_250_000

    [%{guardian: g, primary: true}] = Students.list_guardian_links(scope, amani.id)
    assert g.phone == "+254712345678"
  end

  test "errors are reported per line and nothing is saved", %{admin_scope: scope} do
    csv = """
    admission_no,first_name,last_name,stream,guardian_name,guardian_phone,opening_balance
    B1,Ok,Row,7 East,Mum,0712000000,0
    B1,Dup,Row,7 East,,,
    B2,Bad,Stream,9 West,,,
    B3,Bad,Phone,7 East,Dad,12345,abc
    """

    assert {:ok, %{created: 0, errors: errors}} = Importer.run(scope, csv, dry_run: false)
    lines = Map.new(errors, &{&1.line, Enum.join(&1.messages, "; ")})
    assert lines[3] =~ "repeated"
    assert lines[4] =~ "9 West"
    assert lines[5] =~ "guardian_phone"
    assert lines[5] =~ "opening_balance"
    assert Students.list_students(scope).total == 0
  end

  test "missing columns are rejected up front", %{admin_scope: scope} do
    assert {:error, "Missing column(s): stream"} =
             Importer.run(scope, "admission_no,first_name,last_name\nX,Y,Z\n")
  end
end
