defmodule SchoolMs.MpesaTest do
  use SchoolMsWeb.ConnCase, async: true

  import SchoolMs.Fixtures

  alias SchoolMs.{Finance, Mpesa}

  setup do
    ctx = school_fixture()
    setup = setup_school(ctx.admin_scope)
    student = student_fixture(ctx.admin_scope, setup.stream, %{admission_no: "ADM-#{unique()}"})
    ctx |> Map.merge(setup) |> Map.put(:student, student)
  end

  defp callback(student_ref, trans_id, amount \\ "1500.00") do
    %{
      "TransactionType" => "Pay Bill",
      "TransID" => trans_id,
      "TransTime" => "20261216143000",
      "TransAmount" => amount,
      "BusinessShortCode" => "123456",
      "BillRefNumber" => student_ref,
      "MSISDN" => "2547 ***** 126",
      "FirstName" => "JANE"
    }
  end

  test "a paybill payment is matched by admission number, case-insensitively, once", ctx do
    token = ctx.school.mpesa_callback_token
    ref = " " <> String.downcase(ctx.student.admission_no)

    assert {:ok, :matched} = Mpesa.confirm(token, callback(ref, "TST001AAA"))
    assert {:ok, :duplicate} = Mpesa.confirm(token, callback(ref, "TST001AAA"))
    assert Finance.balance(ctx.school.id, ctx.student.id) == -150_000

    [payment] = Finance.list_payments(ctx.admin_scope).entries
    assert payment.reference == "TST001AAA"
    assert payment.paid_at == ~U[2026-12-16 11:30:00Z]
  end

  test "unknown account numbers wait in the unmatched queue until resolved", ctx do
    token = ctx.school.mpesa_callback_token
    assert {:ok, :unmatched} = Mpesa.confirm(token, callback("WRONG", "TST002BBB", "2000"))
    assert [txn] = Mpesa.list_transactions(ctx.admin_scope, "unmatched")
    assert Finance.balance(ctx.school.id, ctx.student.id) == 0

    assert {:ok, _payment} = Mpesa.resolve(ctx.admin_scope, txn.id, ctx.student.id)
    assert Finance.balance(ctx.school.id, ctx.student.id) == -200_000
    assert {:error, _} = Mpesa.resolve(ctx.admin_scope, txn.id, ctx.student.id)
  end

  test "Daraja HTTP endpoints", %{conn: conn} = ctx do
    base = "/api/payments/c2b/#{ctx.school.mpesa_callback_token}"

    assert %{"ResultCode" => "0"} = conn |> post(base <> "/validation", %{}) |> json_response(200)

    assert %{"ResultCode" => 0} =
             build_conn()
             |> post(base <> "/confirmation", callback(ctx.student.admission_no, "TST003CCC"))
             |> json_response(200)

    assert build_conn() |> post("/api/payments/c2b/nope/confirmation", %{}) |> json_response(404)
    assert Finance.balance(ctx.school.id, ctx.student.id) == -150_000
  end

  test "the simulator uses the same path", ctx do
    assert {:ok, %{status: :matched}} =
             Mpesa.simulate(ctx.admin_scope, %{
               account: ctx.student.admission_no,
               amount_cents: 99_900
             })

    assert Finance.balance(ctx.school.id, ctx.student.id) == -99_900
  end
end
