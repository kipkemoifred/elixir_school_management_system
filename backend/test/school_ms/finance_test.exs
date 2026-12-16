defmodule SchoolMs.FinanceTest do
  use SchoolMs.DataCase, async: true

  import SchoolMs.Fixtures

  alias SchoolMs.Finance

  setup do
    ctx = school_fixture()
    setup = setup_school(ctx.admin_scope)
    tuition_fixture(ctx.admin_scope, setup, 2_500_000)
    student = student_fixture(ctx.admin_scope, setup.stream)
    ctx |> Map.merge(setup) |> Map.put(:student, student)
  end

  test "invoicing bills enrolled students once per term", %{
    admin_scope: scope,
    term: term,
    student: s
  } do
    assert {:ok, %{created: 1, total_cents: 2_500_000}} =
             Finance.generate_invoices(scope, term.id)

    assert {:ok, %{created: 0}} = Finance.generate_invoices(scope, term.id)
    assert Finance.balance(scope.school_id, s.id) == 2_500_000
  end

  test "payments, adjustments and the statement agree", %{
    admin_scope: scope,
    term: term,
    student: s
  } do
    {:ok, _} = Finance.generate_invoices(scope, term.id)
    {:ok, _} = Finance.set_opening_balance(scope, s.id, 300_000)

    assert {:ok, p} =
             Finance.record_payment(scope, %{
               student_id: s.id,
               amount_cents: 1_000_000,
               method: "bank",
               reference: "slip-001"
             })

    assert p.reference == "SLIP-001"

    assert {:error, %Ecto.Changeset{}} =
             Finance.record_payment(scope, %{
               student_id: s.id,
               amount_cents: 5,
               method: "bank",
               reference: "SLIP-001"
             })

    assert {:error, _} =
             Finance.add_adjustment(scope, %{
               student_id: s.id,
               amount_cents: -100,
               description: ""
             })

    {:ok, _} =
      Finance.add_adjustment(scope, %{
        student_id: s.id,
        amount_cents: -200_000,
        description: "Sibling discount"
      })

    expected = 2_500_000 + 300_000 - 1_000_000 - 200_000
    assert Finance.balance(scope.school_id, s.id) == expected

    statement = Finance.statement(scope, s.id)
    assert length(statement) == 4
    assert List.last(statement).balance_cents == expected
  end

  test "cash gets a generated receipt number and a receipt SMS is queued", %{
    admin_scope: scope,
    student: s
  } do
    {:ok, p} =
      Finance.record_payment(scope, %{student_id: s.id, amount_cents: 50_000, method: "cash"})

    assert p.reference =~ ~r/^CASH-/

    [sms] = SchoolMs.Repo.all(SchoolMs.SMS.Message, school_id: scope.school_id)
    assert sms.kind == "receipt"
    assert sms.body =~ "KES 500"
    assert sms.body =~ "Credit: KES 500"
  end

  test "arrears and reminders", %{admin_scope: scope, term: term, stream: stream, student: s} do
    other = student_fixture(scope, stream)
    {:ok, _} = Finance.generate_invoices(scope, term.id)

    {:ok, _} =
      Finance.record_payment(scope, %{
        student_id: other.id,
        amount_cents: 2_500_000,
        method: "cash"
      })

    assert [%{student: %{id: id}, balance_cents: 2_500_000, contact: %{phone: "+254" <> _}}] =
             Finance.arrears(scope)

    assert id == s.id
    assert [] = Finance.arrears(scope, %{min_balance_cents: 3_000_000})
    assert {:ok, 1} = Finance.send_fee_reminders(scope)
  end

  test "collections are summed per method as integers", %{admin_scope: scope, student: s} do
    {:ok, _} =
      Finance.record_payment(scope, %{student_id: s.id, amount_cents: 150_000, method: "cash"})

    {:ok, _} =
      Finance.record_payment(scope, %{student_id: s.id, amount_cents: 50_000, method: "cash"})

    today = DateTime.utc_now() |> DateTime.add(3, :hour) |> DateTime.to_date()

    assert [%{method: "cash", total_cents: 200_000, count: 2}] =
             Finance.collections_on(scope, today)
  end
end
