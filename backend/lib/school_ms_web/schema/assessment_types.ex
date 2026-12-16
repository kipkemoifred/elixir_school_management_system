defmodule SchoolMsWeb.Schema.AssessmentTypes do
  @moduledoc "Grading, exams, marks, report cards and the parent portal."
  use Absinthe.Schema.Notation

  import SchoolMsWeb.Schema.Helpers, only: [assoc: 1, key: 1]

  alias SchoolMsWeb.Middleware.Authorize
  alias SchoolMsWeb.Resolvers.Assessments, as: R

  object :grading_band do
    field :id, non_null(:id)
    field :min_score, non_null(:integer)
    field :grade, non_null(:string)
    field :points, non_null(:integer)
    field :remark, :string
  end

  input_object :grading_band_input do
    field :min_score, non_null(:integer)
    field :grade, non_null(:string)
    field :points, non_null(:integer)
    field :remark, :string
  end

  object :exam do
    field :id, non_null(:id)
    field :name, non_null(:string)
    @desc "draft or published"
    field :status, non_null(:string)
    field :published_at, :datetime
    field :term, non_null(:term), resolve: assoc(:term)
  end

  input_object :exam_input do
    field :term_id, non_null(:id)
    field :name, non_null(:string)
  end

  object :marks_row do
    field :student, non_null(:student)
    field :score, :integer
  end

  object :marks_sheet do
    field :locked, non_null(:boolean)
    field :subject_id, non_null(:id)
    field :stream, non_null(:stream)
    field :rows, non_null(list_of(non_null(:marks_row)))
  end

  input_object :score_input do
    field :student_id, non_null(:id)
    @desc "0–100, or null to clear"
    field :score, :integer
  end

  input_object :enter_marks_input do
    field :exam_id, non_null(:id)
    field :stream_id, non_null(:id)
    field :subject_id, non_null(:id)
    field :scores, non_null(list_of(non_null(:score_input)))
  end

  object :subject_result do
    field :subject_id, non_null(:id), resolve: key("subject_id")
    field :code, non_null(:string), resolve: key("code")
    field :name, non_null(:string), resolve: key("name")
    field :score, :integer, resolve: key("score")
    field :grade, :string, resolve: key("grade")
    field :points, :integer, resolve: key("points")
  end

  object :result_row do
    field :student, non_null(:student)
    field :subjects, non_null(list_of(non_null(:subject_result)))
    field :total, non_null(:integer)
    field :mean, non_null(:float)
    field :mean_grade, non_null(:string)
    field :position, non_null(:integer)
    field :out_of, non_null(:integer)
  end

  object :report_card do
    field :id, non_null(:id)
    field :total, non_null(:integer)
    field :mean, non_null(:float)
    field :mean_grade, non_null(:string)
    field :position, non_null(:integer)
    field :out_of, non_null(:integer)
    field :subjects, non_null(list_of(non_null(:subject_result)))
    field :class_teacher_remark, :string
    field :head_teacher_remark, :string
    field :student, non_null(:student), resolve: &R.card_student/3
    field :stream, non_null(:stream), resolve: assoc(:stream)
    field :exam, non_null(:exam), resolve: assoc(:exam)
    field :school_name, non_null(:string), resolve: &R.school_name/3
  end

  input_object :remarks_input do
    field :class_teacher_remark, :string
    field :head_teacher_remark, :string
  end

  object :child_overview do
    field :student, non_null(:student)
    field :balance_cents, non_null(:cents)
    field :statement, non_null(list_of(non_null(:ledger_entry)))
    @desc "True when the school withholds results because of the fee balance"
    field :results_withheld, non_null(:boolean)
    field :report_cards, non_null(list_of(non_null(:report_card)))
    field :school, non_null(:school)
  end

  object :assessment_queries do
    field :grading_bands, non_null(list_of(non_null(:grading_band))) do
      middleware Authorize, [:exams_read, :settings_manage]
      resolve &R.bands/3
    end

    field :exams, non_null(list_of(non_null(:exam))) do
      middleware Authorize, :exams_read
      resolve &R.exams/3
    end

    field :exam, non_null(:exam) do
      arg :id, non_null(:id)
      middleware Authorize, :exams_read
      resolve &R.exam/3
    end

    field :marks_sheet, non_null(:marks_sheet) do
      arg :exam_id, non_null(:id)
      arg :stream_id, non_null(:id)
      arg :subject_id, non_null(:id)
      middleware Authorize, :marks_enter
      resolve &R.marks_sheet/3
    end

    @desc "Live (unsaved) results for a stream, ranked"
    field :stream_results, non_null(list_of(non_null(:result_row))) do
      arg :exam_id, non_null(:id)
      arg :stream_id, non_null(:id)
      middleware Authorize, :results_read
      resolve &R.stream_results/3
    end

    field :report_cards, non_null(list_of(non_null(:report_card))) do
      arg :exam_id, non_null(:id)
      arg :stream_id, :id
      middleware Authorize, :results_read
      resolve &R.report_cards/3
    end

    field :report_card, non_null(:report_card) do
      arg :id, non_null(:id)
      middleware Authorize, :results_read
      resolve &R.report_card/3
    end

    @desc "Every report card the student has had, oldest first"
    field :student_history, non_null(list_of(non_null(:report_card))) do
      arg :student_id, non_null(:id)
      middleware Authorize, :results_read
      resolve &R.history/3
    end

    field :my_children, non_null(list_of(non_null(:student))) do
      middleware Authorize, :portal_read
      resolve &R.my_children/3
    end

    field :child_overview, non_null(:child_overview) do
      arg :student_id, non_null(:id)
      middleware Authorize, :portal_read
      resolve &R.child/3
    end

    field :portal_report_card, non_null(:report_card) do
      arg :id, non_null(:id)
      middleware Authorize, :portal_read
      resolve &R.portal_report_card/3
    end
  end

  object :assessment_mutations do
    field :replace_grading_bands, non_null(list_of(non_null(:grading_band))) do
      arg :bands, non_null(list_of(non_null(:grading_band_input)))
      middleware Authorize, :settings_manage
      resolve &R.replace_bands/3
    end

    field :create_exam, non_null(:exam) do
      arg :input, non_null(:exam_input)
      middleware Authorize, :exams_manage
      resolve &R.create_exam/3
    end

    field :enter_marks, non_null(:marks_sheet) do
      arg :input, non_null(:enter_marks_input)
      middleware Authorize, :marks_enter
      resolve &R.enter_marks/3
    end

    @desc "Creates/refreshes report cards for all streams. Returns how many."
    field :generate_report_cards, non_null(:integer) do
      arg :exam_id, non_null(:id)
      middleware Authorize, :exams_manage
      resolve &R.generate/3
    end

    @desc "Locks marks, makes results visible to parents and texts them"
    field :publish_exam, non_null(:exam) do
      arg :exam_id, non_null(:id)
      middleware Authorize, :exams_manage
      resolve &R.publish/3
    end

    field :update_remarks, non_null(:report_card) do
      arg :id, non_null(:id)
      arg :input, non_null(:remarks_input)
      middleware Authorize, [:remarks_class, :remarks_head]
      resolve &R.update_remarks/3
    end
  end
end
