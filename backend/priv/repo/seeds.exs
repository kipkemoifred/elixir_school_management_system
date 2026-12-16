# Demo data for local development and testing:
#
#     mix run priv/repo/seeds.exs
#
# Creates a platform owner and one school ("Sunrise Academy") with staff,
# two academic years, students and parents, fees, payments and exams.
# Safe to re-run: it stops if the demo school already exists.
#
# DEV-ONLY logins (never use these anywhere real):
#
#   Platform owner  owner@schoolms.test    Password123!
#   School admin    admin@sunrise.test     Password123!
#   Bursar          bursar@sunrise.test    Password123!
#   Teacher         teacher@sunrise.test   Password123!
#   Parent          phone 0711000001 (two children) — the OTP code appears in
#                   the backend log and on the admin's SMS log page.

import Ecto.Query

alias SchoolMs.{Academics, Accounts, Assessments, Finance, Mpesa, Repo, Schools, Scope, Students}
alias SchoolMs.Accounts.User

password = "Password123!"

if Repo.get_by(Schools.School, code: "SUNRISE") do
  IO.puts("Demo school already exists — nothing to do. Run `mix ecto.reset` to start over.")
else
  :rand.seed(:exsss, {2026, 12, 16})

  owner =
    Repo.get_by(User, email: "owner@schoolms.test") ||
      Repo.insert!(
        User.staff_changeset(%User{super_admin: true}, %{
          name: "Platform Owner",
          email: "owner@schoolms.test",
          password: password
        })
      )

  Repo.update!(Ecto.Changeset.change(owner, super_admin: true))

  {:ok, school} =
    Schools.create_school(%{
      name: "Sunrise Academy",
      code: "SUNRISE",
      county: "Nakuru",
      phone: "0720000000",
      paybill: "600123",
      sms_sender_id: "SUNRISE",
      admin: %{name: "Mary Wambui", email: "admin@sunrise.test", password: password}
    })

  admin = Repo.get_by!(User, email: "admin@sunrise.test")
  scope = Scope.new(admin, hd(Accounts.list_memberships(admin)))

  {:ok, bursar} =
    Accounts.create_staff(scope, %{
      name: "John Kiprono",
      email: "bursar@sunrise.test",
      password: password,
      role: "bursar"
    })

  {:ok, teacher} =
    Accounts.create_staff(scope, %{
      name: "Esther Achieng",
      email: "teacher@sunrise.test",
      password: password,
      role: "teacher"
    })

  ## Years and terms (Kenyan calendar, three terms)

  make_year = fn name, current ->
    y = String.to_integer(name)

    {:ok, year} =
      Schools.create_year(scope, %{
        name: name,
        starts_on: Date.new!(y, 1, 5),
        ends_on: Date.new!(y, 11, 20),
        current: current
      })

    terms =
      for {n, from, to} <- [{1, {1, 5}, {4, 2}}, {2, {4, 27}, {8, 1}}, {3, {8, 25}, {10, 30}}] do
        {:ok, term} =
          Schools.create_term(scope, %{
            academic_year_id: year.id,
            number: n,
            starts_on: Date.new!(y, elem(from, 0), elem(from, 1)),
            ends_on: Date.new!(y, elem(to, 0), elem(to, 1))
          })

        term
      end

    {year, terms}
  end

  {y2025, [_, _, t3_2025]} = make_year.("2025", false)
  {y2026, [_, _, t3_2026]} = make_year.("2026", true)

  ## Grades, subjects, streams

  subjects =
    for {code, name} <- [
          {"MAT", "Mathematics"},
          {"ENG", "English"},
          {"KIS", "Kiswahili"},
          {"ISC", "Integrated Science"},
          {"SST", "Social Studies"}
        ] do
      {:ok, s} = Academics.create_subject(scope, %{code: code, name: name})
      s
    end

  [g6, g7, g8] =
    for {name, rank} <- [{"Grade 6", 6}, {"Grade 7", 7}, {"Grade 8", 8}] do
      {:ok, g} = Academics.create_grade_level(scope, %{name: name, curriculum: "cbc", rank: rank})
      {:ok, _} = Academics.set_grade_level_subjects(scope, g.id, Enum.map(subjects, & &1.id))
      g
    end

  stream = fn name, grade, year ->
    {:ok, s} =
      Academics.create_stream(scope, %{
        name: name,
        grade_level_id: grade.id,
        academic_year_id: year.id
      })

    s
  end

  s6e = stream.("6 East", g6, y2025)
  s6w = stream.("6 West", g6, y2025)
  s7e = stream.("7 East", g7, y2026)
  s7w = stream.("7 West", g7, y2026)
  s8e = stream.("8 East", g8, y2026)

  {:ok, _} = Academics.set_class_teacher(scope, s7e.id, teacher.user.id)
  maths = Enum.find(subjects, &(&1.code == "MAT"))

  for s <- [s7e, s7w] do
    {:ok, _} =
      Academics.assign_teacher(scope, %{
        stream_id: s.id,
        subject_id: maths.id,
        user_id: teacher.user.id
      })
  end

  ## Students and parents

  first =
    ~w(Amani Wanjiru Kiprotich Achieng Baraka Njeri Otieno Chebet Mwangi Akinyi Kamau Wairimu
             Mutua Nekesa Omondi Jepkosgei Kibet Atieno Njoroge Moraa Juma Wambui Kariuki Awino
             Kipchumba Nyambura Odhiambo Jeruto Waweru Adhiambo Rotich Muthoni Ouma Chelangat
             Gitau Anyango Langat Wangari Ochieng Cherono)

  last = ~w(Otieno Kamau Kiprono Odhiambo Mwangi Wanjiku Mutua Chebet Njoroge Owino)

  plan =
    Enum.map(0..39, fn i ->
      cond do
        i < 20 -> {s7e, s6e}
        i < 35 -> {s7w, s6w}
        true -> {s8e, nil}
      end
    end)

  students =
    for {{now_stream, past_stream}, i} <- Enum.with_index(plan) do
      n = i + 1
      surname = Enum.at(last, rem(i, length(last)))

      # Students 1 and 2 are siblings, so parent 0711000001 has two children.
      phone =
        "07110000" <> String.pad_leading(Integer.to_string(if(n == 2, do: 1, else: n)), 2, "0")

      {:ok, student} =
        Students.admit_student(scope, %{
          admission_no: "SR" <> String.pad_leading(Integer.to_string(n), 3, "0"),
          first_name: Enum.at(first, i),
          last_name: if(n == 2, do: "Otieno", else: surname),
          gender: if(rem(i, 2) == 0, do: "male", else: "female"),
          date_of_birth: Date.new!(2013, rem(i, 12) + 1, rem(i, 27) + 1),
          admitted_on: ~D[2022-01-10],
          stream_id: now_stream.id,
          guardian: %{
            name:
              "#{if rem(i, 3) == 0, do: "Mr.", else: "Mrs."} #{if(n == 2, do: "Otieno", else: surname)}",
            phone: phone,
            relationship: if(rem(i, 3) == 0, do: "father", else: "mother")
          }
        })

      if past_stream, do: {:ok, _} = Students.change_stream(scope, student.id, past_stream.id)
      student
    end

  ## Exams: 2025 end-of-year (published history) and 2026 Term 3 (draft)

  enter_all = fn exam, stream_struct, base ->
    roster = Students.students_in_stream(scope, stream_struct.id)

    for subj <- subjects do
      {:ok, _} =
        Assessments.enter_marks(scope, %{
          exam_id: exam.id,
          stream_id: stream_struct.id,
          subject_id: subj.id,
          scores:
            Enum.map(roster, fn st ->
              %{student_id: st.id, score: min(100, max(5, base + :rand.uniform(45) - 10))}
            end)
        })
    end
  end

  {:ok, eoy_2025} = Assessments.create_exam(scope, %{term_id: t3_2025.id, name: "End of Year"})
  enter_all.(eoy_2025, s6e, 45)
  enter_all.(eoy_2025, s6w, 40)
  {:ok, _} = Assessments.publish_exam(scope, eoy_2025.id)

  {:ok, end_term} = Assessments.create_exam(scope, %{term_id: t3_2026.id, name: "End Term"})
  enter_all.(end_term, s7e, 50)
  enter_all.(end_term, s7w, 45)

  ## Fees for Term 3 2026

  items = Map.new(Finance.list_fee_items(scope), &{&1.name, &1})

  for {grade, tuition} <- [{g7, 18_000}, {g8, 20_000}],
      {item, amount} <- [{"Tuition", tuition}, {"Lunch", 6_500}, {"Activity", 1_500}] do
    {:ok, _} =
      Finance.set_fee_line(scope, %{
        term_id: t3_2026.id,
        grade_level_id: grade.id,
        fee_item_id: items[item].id,
        amount_cents: amount * 100
      })
  end

  # A few students carry arrears from last year.
  for {student, amount} <-
        Enum.zip(Enum.take_every(students, 7), [4_500, 12_000, 2_000, 8_750, 15_000, 3_200]) do
    {:ok, _} = Finance.set_opening_balance(scope, student.id, amount * 100)
  end

  {:ok, _} = Finance.generate_invoices(scope, t3_2026.id)

  bursar_scope = Scope.new(bursar.user, bursar)

  {:ok, _} =
    Finance.add_adjustment(bursar_scope, %{
      student_id: Enum.at(students, 4).id,
      amount_cents: -500_000,
      description: "Bursary – Nakuru County"
    })

  # Payments: full, partial, cash, bank and Paybill.
  for {student, i} <- Enum.with_index(students), rem(i, 3) != 2 do
    amount = if rem(i, 4) == 0, do: 26_000, else: 5_000 + :rand.uniform(15) * 1_000

    if rem(i, 2) == 0 do
      {:ok, _} =
        Mpesa.simulate(bursar_scope, %{
          account: student.admission_no,
          amount_cents: amount * 100,
          payer_name: "PARENT"
        })
    else
      {:ok, _} =
        Finance.record_payment(bursar_scope, %{
          student_id: student.id,
          amount_cents: amount * 100,
          method: if(rem(i, 5) == 1, do: "cash", else: "bank"),
          reference: if(rem(i, 5) == 1, do: nil, else: "EQ#{100_000 + i}")
        })
    end
  end

  # A parent typed the wrong account number: it waits in the unmatched queue.
  {:ok, _} =
    Mpesa.simulate(bursar_scope, %{
      account: "SR10",
      amount_cents: 1_000_000,
      payer_name: "WRONG ACCOUNT"
    })

  IO.puts("""

  Demo data ready: Sunrise Academy (#{length(students)} students, 2025 history, Term 3 2026 fees).
  Logins are listed at the top of priv/repo/seeds.exs.
  Parent login: phone 0711000001 → the OTP appears in the backend log and Admin → SMS log.
  """)

  _ = from(u in User, select: count(u.id)) |> Repo.one()
end
