defmodule SchoolMs.TenancyTest do
  use SchoolMs.DataCase, async: true

  import SchoolMs.Fixtures

  alias SchoolMs.{Finance, Repo, Students}
  alias SchoolMs.Students.Student

  test "querying a school-owned table without school_id raises" do
    assert_raise ArgumentError, ~r/needs school_id/, fn -> Repo.all(Student) end
  end

  test "one school cannot read another school's students or balances" do
    a = school_fixture()
    b = school_fixture()
    setup_a = setup_school(a.admin_scope)
    _setup_b = setup_school(b.admin_scope)
    student = student_fixture(a.admin_scope, setup_a.stream)

    assert Students.get_student(a.admin_scope, student.id)
    assert is_nil(Students.get_student(b.admin_scope, student.id))
    assert Students.list_students(b.admin_scope).total == 0

    assert {:error, _} =
             Finance.record_payment(b.admin_scope, %{
               student_id: student.id,
               amount_cents: 100,
               method: "cash"
             })
  end
end
