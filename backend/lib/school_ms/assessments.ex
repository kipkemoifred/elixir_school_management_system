defmodule SchoolMs.Assessments do
  @moduledoc """
  Exams, marks entry, grading and report cards.

  Flow: create exam → teachers enter marks for their stream/subject →
  admin generates report cards (snapshots, remarks can be added) → publish
  (marks lock, parents can see results, results SMS goes out).
  """

  import Ecto.Query

  alias SchoolMs.{Academics, Policy, Repo, Schools, Scope, SMS, Students}
  alias SchoolMs.Academics.Stream
  alias SchoolMs.Assessments.{Exam, GradingBand, Mark, ReportCard}
  alias SchoolMs.Students.Student

  ## Grading bands

  def list_bands(%Scope{} = scope) do
    Repo.all(from(b in GradingBand, order_by: [desc: b.min_score]), Scope.opts(scope))
  end

  @doc "Replaces the school's bands. Each band: min_score (0–100), grade, points, remark."
  def replace_bands(%Scope{} = scope, bands) do
    cond do
      bands == [] ->
        {:error, "Add at least one band"}

      not Enum.any?(bands, &(&1.min_score == 0)) ->
        {:error, "One band must start at 0 so every score gets a grade"}

      Enum.any?(bands, &(&1.min_score < 0 or &1.min_score > 100)) ->
        {:error, "min_score must be between 0 and 100"}

      length(Enum.uniq_by(bands, & &1.min_score)) != length(bands) ->
        {:error, "Two bands have the same min_score"}

      true ->
        ts = DateTime.utc_now() |> DateTime.truncate(:second)

        Repo.transaction(fn ->
          Repo.delete_all(GradingBand, Scope.opts(scope))

          Repo.insert_all(
            GradingBand,
            Enum.map(bands, fn b ->
              %{
                id: Ecto.UUID.generate(),
                school_id: scope.school_id,
                min_score: b.min_score,
                grade: String.trim(b.grade),
                points: b.points,
                remark: b[:remark],
                inserted_at: ts,
                updated_at: ts
              }
            end)
          )

          list_bands(scope)
        end)
    end
  end

  def band_for(bands, score) do
    Enum.find(bands, List.last(bands), &(score >= &1.min_score))
  end

  ## Exams

  def list_exams(%Scope{} = scope) do
    Repo.all(
      from(e in Exam,
        join: t in assoc(e, :term),
        join: y in assoc(t, :academic_year),
        order_by: [desc: y.starts_on, desc: t.number, desc: e.inserted_at],
        preload: [term: {t, academic_year: y}]
      ),
      Scope.opts(scope)
    )
  end

  def get_exam(%Scope{} = scope, id) do
    case Ecto.UUID.cast(id) do
      {:ok, _} ->
        Repo.one(
          from(e in Exam, where: e.id == ^id, preload: [term: :academic_year]),
          Scope.opts(scope)
        )

      :error ->
        nil
    end
  end

  def create_exam(%Scope{} = scope, attrs) do
    if Schools.get_term(scope, attrs[:term_id]) do
      %Exam{school_id: scope.school_id} |> Exam.changeset(attrs) |> Repo.insert()
    else
      {:error, "Choose a term"}
    end
  end

  ## Marks entry

  @doc "Admins can enter any marks; teachers only for streams/subjects assigned to them."
  def can_enter_marks?(%Scope{} = scope, stream_id, subject_id) do
    Policy.can?(scope, :exams_manage) or
      (Policy.can?(scope, :marks_enter) and Academics.teaches?(scope, stream_id, subject_id))
  end

  def marks_sheet(%Scope{} = scope, exam_id, stream_id, subject_id) do
    with %Exam{} = exam <- get_exam(scope, exam_id),
         %Stream{} = stream <- Academics.get_stream(scope, stream_id),
         true <- can_enter_marks?(scope, stream_id, subject_id) || {:error, :forbidden} do
      students = Students.students_in_stream(scope, stream_id)

      scores =
        Repo.all(
          from(m in Mark,
            where: m.exam_id == ^exam.id and m.subject_id == ^subject_id,
            select: {m.student_id, m.score}
          ),
          Scope.opts(scope)
        )
        |> Map.new()

      {:ok,
       %{
         exam: exam,
         stream: stream,
         subject_id: subject_id,
         locked: exam.status == "published",
         rows: Enum.map(students, &%{student: &1, score: Map.get(scores, &1.id)})
       }}
    else
      nil -> {:error, :not_found}
      {:error, _} = error -> error
    end
  end

  @doc "Saves a column of marks. A nil score clears that student's mark."
  def enter_marks(%Scope{} = scope, %{
        exam_id: exam_id,
        stream_id: stream_id,
        subject_id: subject_id,
        scores: scores
      }) do
    with {:ok, sheet} <- marks_sheet(scope, exam_id, stream_id, subject_id),
         :ok <-
           if(sheet.locked, do: {:error, "Results are published; marks are locked"}, else: :ok),
         :ok <- validate_scores(scores, sheet) do
      ts = DateTime.utc_now() |> DateTime.truncate(:second)
      {clear, save} = Enum.split_with(scores, &is_nil(&1.score))

      Repo.transaction(fn ->
        clear_ids = Enum.map(clear, & &1.student_id)

        Repo.delete_all(
          from(m in Mark,
            where:
              m.exam_id == ^exam_id and m.subject_id == ^subject_id and
                m.student_id in ^clear_ids
          ),
          Scope.opts(scope)
        )

        Repo.insert_all(
          Mark,
          Enum.map(save, fn s ->
            %{
              id: Ecto.UUID.generate(),
              school_id: scope.school_id,
              exam_id: exam_id,
              subject_id: subject_id,
              student_id: s.student_id,
              score: s.score,
              entered_by_id: Scope.user_id(scope),
              inserted_at: ts,
              updated_at: ts
            }
          end),
          on_conflict: {:replace, [:score, :entered_by_id, :updated_at]},
          conflict_target: [:exam_id, :student_id, :subject_id]
        )
      end)

      marks_sheet(scope, exam_id, stream_id, subject_id)
    end
  end

  defp validate_scores(scores, sheet) do
    allowed = MapSet.new(sheet.rows, & &1.student.id)

    cond do
      Enum.any?(scores, &(not MapSet.member?(allowed, &1.student_id))) ->
        {:error, "A student in the list is not in this stream"}

      Enum.any?(scores, &(&1.score && (&1.score < 0 or &1.score > 100))) ->
        {:error, "Scores must be between 0 and 100"}

      true ->
        :ok
    end
  end

  ## Results

  @doc """
  Computes results for a stream: per-subject score and grade, total, mean,
  mean grade and position (ties share a position: 1, 2, 2, 4).
  Students with no marks are left out.
  """
  def stream_results(%Scope{} = scope, exam_id, stream_id) do
    with %Exam{} = exam <- get_exam(scope, exam_id),
         %Stream{} = stream <- Academics.get_stream(scope, stream_id) do
      {:ok, compute(scope, exam, stream)}
    else
      nil -> {:error, :not_found}
    end
  end

  defp compute(scope, exam, stream) do
    bands = list_bands(scope)
    students = Students.students_in_stream(scope, stream.id)
    student_ids = Enum.map(students, & &1.id)

    marks =
      Repo.all(
        from(m in Mark,
          where: m.exam_id == ^exam.id and m.student_id in ^student_ids,
          preload: :subject
        ),
        Scope.opts(scope)
      )

    subjects =
      case Academics.subjects_for_grade_level(scope, stream.grade_level_id) do
        [] -> marks |> Enum.map(& &1.subject) |> Enum.uniq_by(& &1.id) |> Enum.sort_by(& &1.name)
        list -> list
      end

    by_student = Enum.group_by(marks, & &1.student_id)

    students
    |> Enum.flat_map(fn student ->
      scores = Map.new(by_student[student.id] || [], &{&1.subject_id, &1.score})

      rows =
        Enum.map(subjects, fn subj ->
          score = scores[subj.id]
          band = score && band_for(bands, score)

          %{
            "subject_id" => subj.id,
            "code" => subj.code,
            "name" => subj.name,
            "score" => score,
            "grade" => band && band.grade,
            "points" => band && band.points
          }
        end)

      scored = Enum.reject(rows, &is_nil(&1["score"]))

      if scored == [] do
        []
      else
        total = scored |> Enum.map(& &1["score"]) |> Enum.sum()
        mean = Float.round(total / length(scored), 1)

        [
          %{
            student: student,
            subjects: rows,
            total: total,
            mean: mean,
            mean_grade: band_for(bands, mean).grade
          }
        ]
      end
    end)
    |> rank()
  end

  defp rank(results) do
    sorted = Enum.sort_by(results, & &1.mean, :desc)
    out_of = length(sorted)

    {ranked, _} =
      sorted
      |> Enum.with_index(1)
      |> Enum.map_reduce({nil, 0}, fn {r, index}, {prev_mean, prev_pos} ->
        pos = if r.mean == prev_mean, do: prev_pos, else: index
        {Map.merge(r, %{position: pos, out_of: out_of}), {r.mean, pos}}
      end)

    ranked
  end

  ## Report cards

  @doc """
  Writes report-card snapshots for every stream in the exam's academic year.
  Re-running refreshes scores but keeps remarks already written.
  """
  def generate_report_cards(%Scope{} = scope, exam_id) do
    with %Exam{} = exam <- get_exam(scope, exam_id),
         :ok <-
           if(exam.status == "published",
             do: {:error, "Results are already published"},
             else: :ok
           ) do
      {:ok, write_report_cards(scope, exam)}
    else
      nil -> {:error, :not_found}
      error -> error
    end
  end

  defp write_report_cards(scope, exam) do
    ts = DateTime.utc_now() |> DateTime.truncate(:second)

    streams = Academics.list_streams(scope, exam.term.academic_year_id)

    rows =
      for stream <- streams,
          r <- compute(scope, exam, stream) do
        %{
          id: Ecto.UUID.generate(),
          school_id: scope.school_id,
          exam_id: exam.id,
          student_id: r.student.id,
          stream_id: stream.id,
          total: r.total,
          mean: r.mean,
          mean_grade: r.mean_grade,
          position: r.position,
          out_of: r.out_of,
          subjects: r.subjects,
          inserted_at: ts,
          updated_at: ts
        }
      end

    rows
    |> Enum.chunk_every(500)
    |> Enum.each(fn chunk ->
      Repo.insert_all(ReportCard, chunk,
        on_conflict:
          {:replace,
           [:stream_id, :total, :mean, :mean_grade, :position, :out_of, :subjects, :updated_at]},
        conflict_target: [:exam_id, :student_id]
      )
    end)

    length(rows)
  end

  @doc "Publishes an exam: refreshes report cards, locks marks and texts parents."
  def publish_exam(%Scope{} = scope, exam_id) do
    with {:ok, count} <- generate_report_cards(scope, exam_id) do
      exam = get_exam(scope, exam_id)
      now = DateTime.utc_now() |> DateTime.truncate(:second)

      {:ok, exam} =
        exam |> Ecto.Changeset.change(status: "published", published_at: now) |> Repo.update()

      notify_results(scope, exam)
      {:ok, %{exam: exam, report_cards: count}}
    end
  end

  defp notify_results(scope, exam) do
    school = Schools.get_school(scope)

    for card <- list_report_cards(scope, exam.id, nil),
        %{phone: phone} <- [Students.primary_contact(scope.school_id, card.student_id)] do
      student = card.student

      body =
        if withheld?(school, card.student_id) do
          "#{school.name}: #{exam.name} results for #{Student.full_name(student)} are out. " <>
            "Please clear the fee balance to view them in the parent portal."
        else
          "#{school.name}: #{exam.name} results for #{Student.full_name(student)}: " <>
            "mean #{card.mean}% (#{card.mean_grade}), position #{card.position}/#{card.out_of}. " <>
            "Full report card in the parent portal."
        end

      SMS.deliver(scope.school_id, phone, body, "results")
    end
  end

  def withheld?(school, student_id) do
    case school.withhold_results_over_cents do
      nil -> false
      limit -> SchoolMs.Finance.balance(school.id, student_id) > limit
    end
  end

  def list_report_cards(%Scope{} = scope, exam_id, stream_id) do
    query =
      from(r in ReportCard,
        where: r.exam_id == ^exam_id,
        order_by: [r.position],
        preload: [:student, :stream]
      )

    query = if stream_id, do: where(query, [r], r.stream_id == ^stream_id), else: query
    Repo.all(query, Scope.opts(scope))
  end

  def get_report_card(%Scope{} = scope, id) do
    case Ecto.UUID.cast(id) do
      {:ok, _} ->
        Repo.one(
          from(r in ReportCard,
            where: r.id == ^id,
            preload: [:student, stream: :grade_level, exam: [term: :academic_year]]
          ),
          Scope.opts(scope)
        )

      :error ->
        nil
    end
  end

  @doc "Class teacher writes the class remark; admins write either remark."
  def update_remarks(%Scope{} = scope, id, attrs) do
    case get_report_card(scope, id) do
      nil -> {:error, :not_found}
      card -> apply_remarks(scope, card, attrs)
    end
  end

  defp apply_remarks(scope, card, attrs) do
    admin? = Policy.can?(scope, :remarks_head)
    stream = Repo.get(Stream, card.stream_id, Scope.opts(scope))
    class_teacher? = stream.class_teacher_id == Scope.user_id(scope)

    changes =
      [
        {admin? or class_teacher?, :class_teacher_remark},
        {admin?, :head_teacher_remark}
      ]
      |> Enum.filter(fn {allowed, key} -> allowed and Map.has_key?(attrs, key) end)
      |> Map.new(fn {_, key} -> {key, Map.get(attrs, key)} end)

    if changes == %{},
      do: {:error, :forbidden},
      else: card |> Ecto.Changeset.change(changes) |> Repo.update()
  end

  @doc "Every report card a student has, oldest first — the multi-year history."
  def student_history(%Scope{} = scope, student_id, opts \\ []) do
    query =
      from(r in ReportCard,
        join: e in assoc(r, :exam),
        join: t in assoc(e, :term),
        join: y in assoc(t, :academic_year),
        where: r.student_id == ^student_id,
        order_by: [asc: y.starts_on, asc: t.number, asc: e.inserted_at],
        preload: [stream: [], exam: {e, term: {t, academic_year: y}}]
      )

    query =
      if Keyword.get(opts, :published_only, false),
        do: where(query, [_r, e], e.status == "published"),
        else: query

    Repo.all(query, Scope.opts(scope))
  end
end
