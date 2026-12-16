defmodule SchoolMsWeb.Resolvers.Assessments do
  @moduledoc false

  import SchoolMsWeb.Schema.Helpers, only: [scope: 1]

  alias SchoolMs.{Assessments, Portal, Students}

  def bands(_, _, res), do: {:ok, Assessments.list_bands(scope(res))}
  def replace_bands(_, %{bands: bands}, res), do: Assessments.replace_bands(scope(res), bands)

  def exams(_, _, res), do: {:ok, Assessments.list_exams(scope(res))}

  def exam(_, %{id: id}, res) do
    case Assessments.get_exam(scope(res), id) do
      nil -> {:error, :not_found}
      exam -> {:ok, exam}
    end
  end

  def create_exam(_, %{input: input}, res), do: Assessments.create_exam(scope(res), input)

  def marks_sheet(_, %{exam_id: e, stream_id: st, subject_id: su}, res),
    do: Assessments.marks_sheet(scope(res), e, st, su)

  def enter_marks(_, %{input: input}, res), do: Assessments.enter_marks(scope(res), input)

  def stream_results(_, %{exam_id: e, stream_id: st}, res),
    do: Assessments.stream_results(scope(res), e, st)

  def generate(_, %{exam_id: id}, res), do: Assessments.generate_report_cards(scope(res), id)

  def publish(_, %{exam_id: id}, res) do
    with {:ok, %{exam: exam}} <- Assessments.publish_exam(scope(res), id), do: {:ok, exam}
  end

  def report_cards(_, %{exam_id: id} = args, res),
    do: {:ok, Assessments.list_report_cards(scope(res), id, args[:stream_id])}

  def report_card(_, %{id: id}, res) do
    case Assessments.get_report_card(scope(res), id) do
      nil -> {:error, :not_found}
      card -> {:ok, card}
    end
  end

  def update_remarks(_, %{id: id, input: input}, res),
    do: Assessments.update_remarks(scope(res), id, input)

  def history(_, %{student_id: id}, res), do: {:ok, Assessments.student_history(scope(res), id)}

  ## Parent portal

  def my_children(_, _, res), do: {:ok, Portal.children(scope(res))}
  def child(_, %{student_id: id}, res), do: Portal.child(scope(res), id)
  def portal_report_card(_, %{id: id}, res), do: Portal.report_card(scope(res), id)

  def school_name(_card, _, res), do: {:ok, SchoolMs.Schools.get_school(scope(res)).name}

  def card_student(card, _, res) do
    {:ok,
     Map.put(card.student, :current_stream, Students.current_stream(scope(res), card.student_id))}
  end
end
