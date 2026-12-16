defmodule SchoolMsWeb.Resolvers.Students do
  @moduledoc false

  import SchoolMsWeb.Schema.Helpers, only: [scope: 1]

  alias SchoolMs.{Finance, Policy, Students}
  alias SchoolMs.Students.{Importer, Student}

  def students(_, args, res) do
    scope = scope(res)
    page = Students.list_students(scope, args)

    if Policy.can?(scope, :finance_read) do
      balances = Finance.balances(scope, Enum.map(page.entries, & &1.id))

      {:ok,
       %{
         page
         | entries:
             Enum.map(page.entries, &Map.put(&1, :balance_cents, Map.get(balances, &1.id, 0)))
       }}
    else
      {:ok, page}
    end
  end

  def student(_, %{id: id}, res) do
    case Students.get_student(scope(res), id) do
      nil -> {:error, :not_found}
      student -> {:ok, student}
    end
  end

  def full_name(student, _, _), do: {:ok, Student.full_name(student)}

  def current_stream(student, _, _), do: {:ok, Map.get(student, :current_stream)}

  def guardians(student, _, res), do: {:ok, Students.list_guardian_links(scope(res), student.id)}

  def enrolments(student, _, res), do: {:ok, Students.enrolment_history(scope(res), student.id)}

  @doc "Visible to finance staff and to the student's own parent."
  def balance(student, _, res) do
    scope = scope(res)

    cond do
      Map.has_key?(student, :balance_cents) ->
        {:ok, student.balance_cents}

      Policy.can?(scope, :finance_read) ->
        {:ok, Finance.balance(scope.school_id, student.id)}

      Policy.can?(scope, :portal_read) and Students.parent_of?(scope, student.id) ->
        {:ok, Finance.balance(scope.school_id, student.id)}

      true ->
        {:ok, nil}
    end
  end

  def admit(_, %{input: input}, res), do: Students.admit_student(scope(res), input)

  def update(_, %{id: id, input: input}, res) do
    with {:ok, student} <- Students.update_student(scope(res), id, input),
         do: {:ok, Students.get_student(scope(res), student.id)}
  end

  def change_stream(_, %{student_id: id, stream_id: stream_id}, res) do
    with {:ok, _} <- Students.change_stream(scope(res), id, stream_id),
         do: {:ok, Students.get_student(scope(res), id)}
  end

  def link_guardian(_, %{student_id: id, input: input}, res) do
    with {:ok, _} <- Students.link_guardian(scope(res), id, input),
         do: {:ok, Students.get_student(scope(res), id)}
  end

  def unlink_guardian(_, %{student_id: id, guardian_id: gid}, res) do
    with :ok <- Students.unlink_guardian(scope(res), id, gid),
         do: {:ok, Students.get_student(scope(res), id)}
  end

  def import(_, %{csv: csv} = args, res),
    do: Importer.run(scope(res), csv, dry_run: Map.get(args, :dry_run, true))
end
