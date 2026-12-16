defmodule SchoolMs.AssessmentsTest do
  use SchoolMs.DataCase, async: true

  import SchoolMs.Fixtures

  alias SchoolMs.{Academics, Accounts, Assessments, Finance, Portal, Schools, Students}

  setup do
    ctx = school_fixture()
    setup = setup_school(ctx.admin_scope)
    teacher = staff_fixture(ctx.admin_scope, "teacher")

    {:ok, _} =
      Academics.assign_teacher(ctx.admin_scope, %{
        stream_id: setup.stream.id,
        subject_id: setup.maths.id,
        user_id: teacher.user.id
      })

    {:ok, exam} =
      Assessments.create_exam(ctx.admin_scope, %{term_id: setup.term.id, name: "Mid-Term"})

    students = for _ <- 1..3, do: student_fixture(ctx.admin_scope, setup.stream)

    ctx
    |> Map.merge(setup)
    |> Map.merge(%{teacher: teacher, exam: exam, students: students})
  end

  defp enter(scope, ctx, subject, scores) do
    Assessments.enter_marks(scope, %{
      exam_id: ctx.exam.id,
      stream_id: ctx.stream.id,
      subject_id: subject.id,
      scores: Enum.zip_with(ctx.students, scores, &%{student_id: &1.id, score: &2})
    })
  end

  test "teachers enter marks only for their own subject", ctx do
    assert {:ok, _} = enter(ctx.teacher, ctx, ctx.maths, [80, 60, 60])
    assert {:error, :forbidden} = enter(ctx.teacher, ctx, ctx.english, [1, 2, 3])
    assert {:error, "Scores must be" <> _} = enter(ctx.teacher, ctx, ctx.maths, [101, 1, 1])
  end

  test "results rank by mean with shared positions; publishing locks marks", ctx do
    [a, b, c] = ctx.students
    {:ok, _} = enter(ctx.admin_scope, ctx, ctx.maths, [80, 60, 60])
    {:ok, _} = enter(ctx.admin_scope, ctx, ctx.english, [90, 40, 40])

    {:ok, rows} = Assessments.stream_results(ctx.admin_scope, ctx.exam.id, ctx.stream.id)
    by_id = Map.new(rows, &{&1.student.id, &1})
    assert %{mean: 85.0, mean_grade: "EE", position: 1, out_of: 3} = by_id[a.id]
    assert %{mean: 50.0, mean_grade: "ME", position: 2} = by_id[b.id]
    assert %{position: 2} = by_id[c.id]

    assert {:ok, %{report_cards: 3}} = Assessments.publish_exam(ctx.admin_scope, ctx.exam.id)

    assert {:error, "Results are published" <> _} =
             enter(ctx.admin_scope, ctx, ctx.maths, [1, 1, 1])

    assert [%{mean: 85.0}] = Assessments.student_history(ctx.admin_scope, a.id)
  end

  test "parents see only their child's published results, and withholding works", ctx do
    [a, b | _] = ctx.students
    {:ok, _} = enter(ctx.admin_scope, ctx, ctx.maths, [70, 50, 30])

    [%{guardian: g}] = Students.list_guardian_links(ctx.admin_scope, a.id)
    :ok = Accounts.request_otp(g.phone)

    [sms] =
      SchoolMs.Repo.all(
        from(m in SchoolMs.SMS.Message, where: m.to == ^g.phone and m.kind == "otp"),
        school_id: ctx.school.id
      )

    {:ok, tokens} = Accounts.verify_otp(g.phone, Regex.run(~r/\d{6}/, sms.body) |> hd())
    {:ok, parent} = Accounts.verify_access_token(tokens.access_token)

    assert [%{id: id}] = Portal.children(parent)
    assert id == a.id
    assert {:error, :not_found} = Portal.child(parent, b.id)

    assert {:ok, %{report_cards: []}} = Portal.child(parent, a.id), "drafts are hidden"
    {:ok, _} = Assessments.publish_exam(ctx.admin_scope, ctx.exam.id)
    assert {:ok, %{report_cards: [card], results_withheld: false}} = Portal.child(parent, a.id)
    assert {:ok, _} = Portal.report_card(parent, card.id)

    {:ok, _} = Schools.update_settings(ctx.admin_scope, %{withhold_results_over_cents: 100_000})
    tuition_fixture(ctx.admin_scope, ctx, 500_000)
    {:ok, _} = Finance.generate_invoices(ctx.admin_scope, ctx.term.id)

    assert {:ok, %{report_cards: [], results_withheld: true, balance_cents: 500_000}} =
             Portal.child(parent, a.id)

    assert {:error, :not_found} = Portal.report_card(parent, card.id)
  end
end
