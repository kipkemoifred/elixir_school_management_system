defmodule SchoolMs.Portal do
  @moduledoc "What a parent sees: only their own children, only published results."

  alias SchoolMs.{Assessments, Finance, Schools, Scope, Students}

  def children(%Scope{} = scope) do
    balances = Finance.balances(scope, scope |> Students.children_of() |> Enum.map(& &1.id))

    scope
    |> Students.children_of()
    |> Enum.map(&Map.put(&1, :balance_cents, Map.get(balances, &1.id, 0)))
  end

  def child(%Scope{} = scope, student_id) do
    if Students.parent_of?(scope, student_id) do
      school = Schools.get_school(scope)
      student = Students.get_student(scope, student_id)
      balance = Finance.balance(scope.school_id, student_id)
      withheld = Assessments.withheld?(school, student_id)

      {:ok,
       %{
         student: student,
         school: school,
         balance_cents: balance,
         statement: Finance.statement(scope, student_id),
         results_withheld: withheld,
         report_cards:
           if(withheld,
             do: [],
             else: Assessments.student_history(scope, student_id, published_only: true)
           )
       }}
    else
      {:error, :not_found}
    end
  end

  def report_card(%Scope{} = scope, id) do
    with %{} = card <- Assessments.get_report_card(scope, id),
         true <- Students.parent_of?(scope, card.student_id),
         "published" <- card.exam.status,
         false <- Assessments.withheld?(Schools.get_school(scope), card.student_id) do
      {:ok, card}
    else
      _ -> {:error, :not_found}
    end
  end
end
