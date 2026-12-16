defmodule SchoolMs.Fixtures do
  @moduledoc "Builds a small school for tests: year, term, grade, stream, staff, students."

  alias SchoolMs.{Academics, Accounts, Finance, Repo, Schools, Scope, Students}

  def unique, do: System.unique_integer([:positive])

  def school_fixture(attrs \\ %{}) do
    n = unique()

    {:ok, school} =
      Schools.create_school(
        Map.merge(
          %{
            name: "School #{n}",
            code: "SCH#{n}",
            paybill: "123456",
            admin: %{name: "Admin #{n}", email: "admin#{n}@example.test", password: "password123"}
          },
          attrs
        )
      )

    admin = Repo.get_by!(Accounts.User, email: "admin#{n}@example.test")
    %{school: school, admin: admin, admin_scope: scope_for(admin, school.id)}
  end

  def scope_for(user, school_id) do
    membership =
      user
      |> Accounts.list_memberships()
      |> Enum.find(&(&1.school_id == school_id))

    Scope.new(user, membership)
  end

  def staff_fixture(admin_scope, role) do
    n = unique()

    {:ok, m} =
      Accounts.create_staff(admin_scope, %{
        name: "#{role} #{n}",
        email: "#{role}#{n}@example.test",
        password: "password123",
        role: role
      })

    scope_for(m.user, admin_scope.school_id)
  end

  @doc "Current year, term 1 (containing today), Grade 7 with Maths and English, stream 7 East."
  def setup_school(admin_scope) do
    today = Date.utc_today()

    {:ok, year} =
      Schools.create_year(admin_scope, %{
        name: "#{today.year}",
        starts_on: Date.add(today, -30),
        ends_on: Date.add(today, 300),
        current: true
      })

    {:ok, term} =
      Schools.create_term(admin_scope, %{
        academic_year_id: year.id,
        number: 1,
        starts_on: Date.add(today, -30),
        ends_on: Date.add(today, 60)
      })

    {:ok, grade} =
      Academics.create_grade_level(admin_scope, %{name: "Grade 7", curriculum: "cbc", rank: 7})

    {:ok, maths} = Academics.create_subject(admin_scope, %{code: "MAT", name: "Mathematics"})
    {:ok, english} = Academics.create_subject(admin_scope, %{code: "ENG", name: "English"})
    {:ok, _} = Academics.set_grade_level_subjects(admin_scope, grade.id, [maths.id, english.id])

    {:ok, stream} =
      Academics.create_stream(admin_scope, %{
        name: "7 East",
        grade_level_id: grade.id,
        academic_year_id: year.id
      })

    %{year: year, term: term, grade: grade, stream: stream, maths: maths, english: english}
  end

  def student_fixture(admin_scope, stream, attrs \\ %{}) do
    n = unique()

    {:ok, student} =
      Students.admit_student(
        admin_scope,
        Map.merge(
          %{
            admission_no: "ADM#{n}",
            first_name: "Pupil",
            last_name: "#{n}",
            stream_id: stream.id,
            guardian: %{name: "Parent #{n}", phone: phone(n), relationship: "mother"}
          },
          attrs
        )
      )

    student
  end

  def phone(n), do: "07" <> String.pad_leading(Integer.to_string(rem(n, 100_000_000)), 8, "0")

  def tuition_fixture(admin_scope, %{term: term, grade: grade}, amount_cents) do
    [item | _] = Finance.list_fee_items(admin_scope)

    {:ok, _} =
      Finance.set_fee_line(admin_scope, %{
        term_id: term.id,
        grade_level_id: grade.id,
        fee_item_id: item.id,
        amount_cents: amount_cents
      })

    item
  end
end
