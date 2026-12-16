defmodule SchoolMs.Academics do
  @moduledoc "Grade levels, streams (classes), subjects and teacher assignments."

  import Ecto.Query

  alias SchoolMs.Academics.{GradeLevel, GradeLevelSubject, Stream, Subject, TeachingAssignment}
  alias SchoolMs.Accounts.Membership
  alias SchoolMs.{Repo, Scope}

  ## Grade levels

  def list_grade_levels(%Scope{} = scope) do
    Repo.all(from(g in GradeLevel, order_by: g.rank, preload: :subjects), Scope.opts(scope))
  end

  def create_grade_level(%Scope{} = scope, attrs) do
    %GradeLevel{school_id: scope.school_id} |> GradeLevel.changeset(attrs) |> Repo.insert()
  end

  @doc "Replaces the subjects taught in a grade level."
  def set_grade_level_subjects(%Scope{} = scope, grade_level_id, subject_ids) do
    opts = Scope.opts(scope)

    case Repo.get(GradeLevel, grade_level_id, opts) do
      nil ->
        {:error, :not_found}

      level ->
        replace_grade_level_subjects(scope, level, subject_ids)
    end
  end

  defp replace_grade_level_subjects(scope, level, subject_ids) do
    opts = Scope.opts(scope)

    subject_ids =
      Repo.all(from(s in Subject, where: s.id in ^subject_ids, select: s.id), opts)

    Repo.transaction(fn ->
      Repo.delete_all(
        from(gs in GradeLevelSubject, where: gs.grade_level_id == ^level.id),
        opts
      )

      Repo.insert_all(
        GradeLevelSubject,
        Enum.map(
          subject_ids,
          &%{school_id: scope.school_id, grade_level_id: level.id, subject_id: &1}
        )
      )

      Repo.preload(level, :subjects, force: true)
    end)
  end

  def subjects_for_grade_level(%Scope{} = scope, grade_level_id) do
    Repo.all(
      from(s in Subject,
        join: gs in GradeLevelSubject,
        on: gs.subject_id == s.id,
        where: gs.grade_level_id == ^grade_level_id,
        order_by: s.name
      ),
      Scope.opts(scope)
    )
  end

  ## Subjects

  def list_subjects(%Scope{} = scope) do
    Repo.all(from(s in Subject, order_by: s.name), Scope.opts(scope))
  end

  def create_subject(%Scope{} = scope, attrs) do
    %Subject{school_id: scope.school_id} |> Subject.changeset(attrs) |> Repo.insert()
  end

  ## Streams

  def list_streams(%Scope{} = scope, academic_year_id \\ nil) do
    query =
      from(s in Stream,
        join: g in assoc(s, :grade_level),
        join: y in assoc(s, :academic_year),
        order_by: [desc: y.starts_on, asc: g.rank, asc: s.name],
        preload: [grade_level: g, academic_year: y, class_teacher: []]
      )

    query =
      case academic_year_id do
        nil -> where(query, [s, _g, y], y.current)
        id -> where(query, [s], s.academic_year_id == ^id)
      end

    Repo.all(query, Scope.opts(scope))
  end

  def get_stream(%Scope{} = scope, id) do
    Repo.one(
      from(s in Stream, where: s.id == ^id, preload: [:grade_level, :academic_year]),
      Scope.opts(scope)
    )
  end

  def find_stream_by_name(%Scope{} = scope, academic_year_id, name) do
    name = name |> to_string() |> String.trim() |> String.downcase()

    Repo.one(
      from(s in Stream,
        where: s.academic_year_id == ^academic_year_id and fragment("lower(?)", s.name) == ^name
      ),
      Scope.opts(scope)
    )
  end

  def create_stream(%Scope{} = scope, attrs) do
    with :ok <- check_staff(scope, attrs[:class_teacher_id]) do
      %Stream{school_id: scope.school_id} |> Stream.changeset(attrs) |> Repo.insert()
    end
  end

  def set_class_teacher(%Scope{} = scope, stream_id, user_id) do
    with %Stream{} = stream <- Repo.get(Stream, stream_id, Scope.opts(scope)),
         :ok <- check_staff(scope, user_id) do
      stream |> Ecto.Changeset.change(class_teacher_id: user_id) |> Repo.update()
    else
      nil -> {:error, :not_found}
      error -> error
    end
  end

  ## Teaching assignments

  def list_assignments(%Scope{} = scope, filters \\ %{}) do
    query =
      from(a in TeachingAssignment,
        join: st in assoc(a, :stream),
        join: y in assoc(st, :academic_year),
        where: y.current,
        preload: [:user, :subject, stream: :grade_level]
      )

    query =
      case filters[:user_id] do
        nil -> query
        id -> where(query, [a], a.user_id == ^id)
      end

    Repo.all(query, Scope.opts(scope))
  end

  @doc "Assigns (or reassigns) the teacher of a subject in a stream."
  def assign_teacher(%Scope{} = scope, %{
        stream_id: stream_id,
        subject_id: subject_id,
        user_id: user_id
      }) do
    opts = Scope.opts(scope)

    with %Stream{} <- Repo.get(Stream, stream_id, opts),
         %Subject{} <- Repo.get(Subject, subject_id, opts),
         :ok <- check_staff(scope, user_id) do
      Repo.insert(
        %TeachingAssignment{
          school_id: scope.school_id,
          stream_id: stream_id,
          subject_id: subject_id,
          user_id: user_id
        },
        on_conflict: {:replace, [:user_id, :updated_at]},
        conflict_target: [:stream_id, :subject_id],
        returning: true
      )
    else
      nil -> {:error, :not_found}
      error -> error
    end
  end

  def teaches?(%Scope{} = scope, stream_id, subject_id) do
    Repo.exists?(
      from(a in TeachingAssignment,
        where:
          a.stream_id == ^stream_id and a.subject_id == ^subject_id and
            a.user_id == ^Scope.user_id(scope)
      ),
      Scope.opts(scope)
    )
  end

  defp check_staff(_scope, nil), do: :ok

  defp check_staff(%Scope{} = scope, user_id) do
    staff? =
      Repo.exists?(
        from(m in Membership,
          where: m.user_id == ^user_id and m.active and m.role in ["teacher", "school_admin"]
        ),
        Scope.opts(scope)
      )

    if staff?, do: :ok, else: {:error, "Teacher not found in this school"}
  end
end
