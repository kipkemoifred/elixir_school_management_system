defmodule SchoolMs.Students do
  @moduledoc "Students, their yearly enrolments and guardians."

  import Ecto.Query

  alias Ecto.Multi
  alias SchoolMs.Academics.Stream
  alias SchoolMs.{Repo, Scope}
  alias SchoolMs.Schools.AcademicYear
  alias SchoolMs.Students.{Enrolment, Guardian, Student, StudentGuardian}

  ## Queries

  @doc """
  Pages through students. Filters: `search` (name or admission no),
  `stream_id`, `status`. Each student comes with `current_stream`.
  """
  def list_students(%Scope{} = scope, filters \\ %{}) do
    page = max(filters[:page] || 1, 1)
    page_size = min(filters[:page_size] || 20, 200)

    query =
      from(s in Student,
        left_join: y in AcademicYear,
        on: y.school_id == s.school_id and y.current,
        left_join: e in Enrolment,
        on: e.student_id == s.id and e.academic_year_id == y.id,
        left_join: st in Stream,
        on: st.id == e.stream_id,
        order_by: s.admission_no
      )
      |> filter_students(filters)

    total = Repo.aggregate(query, :count, Scope.opts(scope))

    students =
      query
      |> limit(^page_size)
      |> offset(^((page - 1) * page_size))
      |> select([s, _y, _e, st], {s, st})
      |> Repo.all(Scope.opts(scope))
      |> Enum.map(fn {student, stream} -> Map.put(student, :current_stream, stream) end)

    %{entries: students, total: total}
  end

  defp filter_students(query, filters) do
    Enum.reduce(filters, query, fn
      {:search, term}, q when is_binary(term) and term != "" ->
        like = "%#{String.replace(term, ~r/[%_\\]/, "")}%"

        where(
          q,
          [s],
          ilike(s.admission_no, ^like) or ilike(s.first_name, ^like) or ilike(s.last_name, ^like) or
            ilike(fragment("? || ' ' || ?", s.first_name, s.last_name), ^like)
        )

      {:stream_id, id}, q when is_binary(id) ->
        where(q, [_s, _y, e], e.stream_id == ^id)

      {:status, status}, q when is_binary(status) ->
        where(q, [s], s.status == ^status)

      _, q ->
        q
    end)
  end

  def get_student(%Scope{} = scope, id) do
    with {:ok, _} <- Ecto.UUID.cast(id),
         %Student{} = student <- Repo.get(Student, id, Scope.opts(scope)) do
      Map.put(student, :current_stream, current_stream(scope, student.id))
    else
      _ -> nil
    end
  end

  def get_by_admission_no(school_id, admission_no) do
    Repo.get_by(Student, [admission_no: Student.normalize_admission_no(admission_no)],
      school_id: school_id
    )
  end

  def current_stream(%Scope{} = scope, student_id) do
    Repo.one(
      from(st in Stream,
        join: e in Enrolment,
        on: e.stream_id == st.id,
        join: y in assoc(st, :academic_year),
        where: e.student_id == ^student_id and y.current,
        preload: :grade_level
      ),
      Scope.opts(scope)
    )
  end

  def enrolment_history(%Scope{} = scope, student_id) do
    Repo.all(
      from(e in Enrolment,
        join: y in assoc(e, :academic_year),
        where: e.student_id == ^student_id,
        order_by: [desc: y.starts_on],
        preload: [academic_year: y, stream: :grade_level]
      ),
      Scope.opts(scope)
    )
  end

  def students_in_stream(%Scope{} = scope, stream_id) do
    Repo.all(
      from(s in Student,
        join: e in Enrolment,
        on: e.student_id == s.id,
        where: e.stream_id == ^stream_id and s.status == "active",
        order_by: [s.first_name, s.last_name]
      ),
      Scope.opts(scope)
    )
  end

  def list_guardian_links(%Scope{} = scope, student_id) do
    Repo.all(
      from(sg in StudentGuardian,
        where: sg.student_id == ^student_id,
        order_by: [desc: sg.primary, asc: sg.inserted_at],
        preload: :guardian
      ),
      Scope.opts(scope)
    )
  end

  @doc "Phone of the primary guardian (or the first one) — where receipts and reminders go."
  def primary_contact(school_id, student_id) do
    Repo.one(
      from(sg in StudentGuardian,
        join: g in assoc(sg, :guardian),
        where: sg.student_id == ^student_id,
        order_by: [desc: sg.primary, asc: sg.inserted_at],
        limit: 1,
        select: g
      ),
      school_id: school_id
    )
  end

  ## Commands

  @doc """
  Admits a student into a stream (current academic year) and links a guardian.
  attrs: student fields, `stream_id`, and `guardian: %{name, phone, relationship}`.
  """
  def admit_student(%Scope{} = scope, attrs) do
    scope
    |> admit_multi(attrs)
    |> Repo.transaction()
    |> case do
      {:ok, %{student: student}} -> {:ok, get_student(scope, student.id)}
      {:error, _step, %Ecto.Changeset{} = cs, _} -> {:error, cs}
      {:error, _step, reason, _} -> {:error, reason}
    end
  end

  def admit_multi(%Scope{} = scope, attrs) do
    attrs = Map.put_new(attrs, :admitted_on, Date.utc_today())

    Multi.new()
    |> Multi.run(:stream, fn repo, _ ->
      case attrs[:stream_id] && repo.get(Stream, attrs[:stream_id], Scope.opts(scope)) do
        %Stream{} = stream -> {:ok, stream}
        _ -> {:error, "Choose a valid class/stream"}
      end
    end)
    |> Multi.insert(
      :student,
      Student.changeset(%Student{school_id: scope.school_id}, attrs)
    )
    |> Multi.run(:enrolment, fn repo, %{student: student, stream: stream} ->
      repo.insert(%Enrolment{
        school_id: scope.school_id,
        student_id: student.id,
        stream_id: stream.id,
        academic_year_id: stream.academic_year_id
      })
    end)
    |> Multi.run(:guardian, fn _repo, %{student: student} ->
      case attrs[:guardian] do
        %{name: name, phone: phone} = g
        when is_binary(name) and is_binary(phone) and name != "" ->
          link_guardian(scope, student.id, g)

        _ ->
          {:ok, nil}
      end
    end)
  end

  def update_student(%Scope{} = scope, id, attrs) do
    case Repo.get(Student, id, Scope.opts(scope)) do
      nil -> {:error, :not_found}
      student -> student |> Student.changeset(attrs) |> Repo.update()
    end
  end

  @doc "Moves a student to another stream in the same academic year."
  def change_stream(%Scope{} = scope, student_id, stream_id) do
    opts = Scope.opts(scope)

    with %Student{} <- Repo.get(Student, student_id, opts),
         %Stream{} = stream <- Repo.get(Stream, stream_id, opts) do
      Repo.insert(
        %Enrolment{
          school_id: scope.school_id,
          student_id: student_id,
          stream_id: stream.id,
          academic_year_id: stream.academic_year_id
        },
        on_conflict: {:replace, [:stream_id, :updated_at]},
        conflict_target: [:student_id, :academic_year_id]
      )
    else
      nil -> {:error, :not_found}
    end
  end

  @doc """
  Links a guardian (matched by phone within the school, created if new) to a
  student. The first guardian linked becomes the primary contact.
  """
  def link_guardian(%Scope{} = scope, student_id, attrs) do
    opts = Scope.opts(scope)

    Repo.transaction(fn ->
      changeset = Guardian.changeset(%Guardian{school_id: scope.school_id}, attrs)

      guardian =
        with true <- changeset.valid?,
             phone = Ecto.Changeset.get_field(changeset, :phone),
             %Guardian{} = existing <- Repo.get_by(Guardian, [phone: phone], opts) do
          existing
        else
          false -> Repo.rollback(changeset)
          nil -> Repo.insert!(changeset)
        end

      has_primary? =
        Repo.exists?(
          from(sg in StudentGuardian, where: sg.student_id == ^student_id and sg.primary),
          opts
        )

      Repo.insert!(
        %StudentGuardian{
          school_id: scope.school_id,
          student_id: student_id,
          guardian_id: guardian.id,
          relationship: attrs[:relationship] || "parent",
          primary: not has_primary?
        },
        on_conflict: :nothing,
        conflict_target: [:student_id, :guardian_id]
      )

      guardian
    end)
  end

  def unlink_guardian(%Scope{} = scope, student_id, guardian_id) do
    {count, _} =
      Repo.delete_all(
        from(sg in StudentGuardian,
          where: sg.student_id == ^student_id and sg.guardian_id == ^guardian_id
        ),
        Scope.opts(scope)
      )

    if count > 0, do: :ok, else: {:error, :not_found}
  end

  ## Parent portal

  @doc "Students linked to the logged-in parent in the current school."
  def children_of(%Scope{} = scope) do
    Repo.all(
      from(s in Student,
        join: sg in StudentGuardian,
        on: sg.student_id == s.id,
        join: g in Guardian,
        on: g.id == sg.guardian_id,
        where: g.user_id == ^Scope.user_id(scope),
        distinct: true,
        order_by: s.first_name
      ),
      Scope.opts(scope)
    )
    |> Enum.map(&Map.put(&1, :current_stream, current_stream(scope, &1.id)))
  end

  def parent_of?(%Scope{} = scope, student_id) do
    Repo.exists?(
      from(sg in StudentGuardian,
        join: g in Guardian,
        on: g.id == sg.guardian_id,
        where: sg.student_id == ^student_id and g.user_id == ^Scope.user_id(scope)
      ),
      Scope.opts(scope)
    )
  end
end
