defmodule SchoolMsWeb.Schema.SchoolTypes do
  @moduledoc "Schools, academic years, terms, grade levels, streams, subjects."
  use Absinthe.Schema.Notation

  import SchoolMsWeb.Schema.Helpers, only: [assoc: 1]

  alias SchoolMsWeb.Middleware.Authorize
  alias SchoolMsWeb.Resolvers.Schools, as: R

  object :school do
    field :id, non_null(:id)
    field :name, non_null(:string)
    field :code, non_null(:string)
    field :county, :string
    field :phone, :string
    field :email, :string
    field :paybill, :string
    field :sms_sender_id, :string
    @desc "Withhold results from the parent portal when the balance is above this. Null = never."
    field :withhold_results_over_cents, :cents

    @desc "Base for Daraja Register URL (admins only): append /confirmation and /validation"
    field :c2b_callback_base_url, :string, resolve: &R.callback_url/3
  end

  input_object :admin_input do
    field :name, non_null(:string)
    field :email, non_null(:string)
    field :password, non_null(:string)
  end

  input_object :create_school_input do
    field :name, non_null(:string)
    field :code, non_null(:string)
    field :county, :string
    field :phone, :string
    field :paybill, :string
    field :admin, non_null(:admin_input)
  end

  input_object :school_settings_input do
    field :name, :string
    field :county, :string
    field :phone, :string
    field :email, :string
    field :paybill, :string
    field :sms_sender_id, :string
    field :withhold_results_over_cents, :cents
  end

  object :academic_year do
    field :id, non_null(:id)
    field :name, non_null(:string)
    field :starts_on, non_null(:date)
    field :ends_on, non_null(:date)
    field :current, non_null(:boolean)
    field :terms, non_null(list_of(non_null(:term))), resolve: assoc(:terms)
  end

  object :term do
    field :id, non_null(:id)
    field :number, non_null(:integer)
    field :starts_on, non_null(:date)
    field :ends_on, non_null(:date)
    field :label, non_null(:string), resolve: &R.term_label/3
    field :academic_year, non_null(:academic_year), resolve: assoc(:academic_year)
  end

  input_object :academic_year_input do
    field :name, non_null(:string)
    field :starts_on, non_null(:date)
    field :ends_on, non_null(:date)
    field :current, :boolean
  end

  input_object :term_input do
    field :academic_year_id, non_null(:id)
    field :number, non_null(:integer)
    field :starts_on, non_null(:date)
    field :ends_on, non_null(:date)
  end

  object :grade_level do
    field :id, non_null(:id)
    field :name, non_null(:string)
    @desc "cbc or 844"
    field :curriculum, non_null(:string)
    field :rank, non_null(:integer)
    field :subjects, non_null(list_of(non_null(:subject))), resolve: assoc(:subjects)
  end

  input_object :grade_level_input do
    field :name, non_null(:string)
    field :curriculum, non_null(:string)
    field :rank, non_null(:integer)
  end

  object :subject do
    field :id, non_null(:id)
    field :code, non_null(:string)
    field :name, non_null(:string)
  end

  input_object :subject_input do
    field :code, non_null(:string)
    field :name, non_null(:string)
  end

  object :stream do
    field :id, non_null(:id)
    field :name, non_null(:string)
    field :grade_level, non_null(:grade_level), resolve: assoc(:grade_level)
    field :academic_year, non_null(:academic_year), resolve: assoc(:academic_year)
    field :class_teacher, :user, resolve: assoc(:class_teacher)
  end

  input_object :stream_input do
    field :name, non_null(:string)
    field :grade_level_id, non_null(:id)
    field :academic_year_id, non_null(:id)
    field :class_teacher_id, :id
  end

  object :teaching_assignment do
    field :id, non_null(:id)
    field :user, non_null(:user), resolve: assoc(:user)
    field :stream, non_null(:stream), resolve: assoc(:stream)
    field :subject, non_null(:subject), resolve: assoc(:subject)
  end

  input_object :assign_teacher_input do
    field :stream_id, non_null(:id)
    field :subject_id, non_null(:id)
    field :user_id, non_null(:id)
  end

  object :school_queries do
    field :schools, non_null(list_of(non_null(:school))) do
      middleware Authorize, :platform_manage
      resolve &R.schools/3
    end

    field :my_school, non_null(:school) do
      middleware Authorize, [:students_read, :portal_read]
      resolve &R.my_school/3
    end

    field :academic_years, non_null(list_of(non_null(:academic_year))) do
      middleware Authorize, [:students_read, :setup_manage]
      resolve &R.years/3
    end

    field :terms, non_null(list_of(non_null(:term))) do
      middleware Authorize, [:students_read, :finance_read, :exams_read]
      resolve &R.terms/3
    end

    field :current_term, :term do
      middleware Authorize, [:students_read, :finance_read]
      resolve &R.current_term/3
    end

    field :grade_levels, non_null(list_of(non_null(:grade_level))) do
      middleware Authorize, [:students_read, :setup_manage]
      resolve &R.grade_levels/3
    end

    field :subjects, non_null(list_of(non_null(:subject))) do
      middleware Authorize, [:students_read, :setup_manage]
      resolve &R.subjects/3
    end

    @desc "Streams of the given year, or the current year when omitted"
    field :streams, non_null(list_of(non_null(:stream))) do
      arg :academic_year_id, :id
      middleware Authorize, [:students_read, :setup_manage]
      resolve &R.streams/3
    end

    field :teaching_assignments, non_null(list_of(non_null(:teaching_assignment))) do
      arg :mine, :boolean
      middleware Authorize, [:marks_enter, :setup_manage]
      resolve &R.assignments/3
    end
  end

  object :school_mutations do
    field :create_school, non_null(:school) do
      arg :input, non_null(:create_school_input)
      middleware Authorize, :platform_manage
      resolve &R.create_school/3
    end

    field :update_school_settings, non_null(:school) do
      arg :input, non_null(:school_settings_input)
      middleware Authorize, :settings_manage
      resolve &R.update_settings/3
    end

    field :create_academic_year, non_null(:academic_year) do
      arg :input, non_null(:academic_year_input)
      middleware Authorize, :setup_manage
      resolve &R.create_year/3
    end

    field :set_current_year, non_null(:academic_year) do
      arg :id, non_null(:id)
      middleware Authorize, :setup_manage
      resolve &R.set_current_year/3
    end

    field :create_term, non_null(:term) do
      arg :input, non_null(:term_input)
      middleware Authorize, :setup_manage
      resolve &R.create_term/3
    end

    field :create_grade_level, non_null(:grade_level) do
      arg :input, non_null(:grade_level_input)
      middleware Authorize, :setup_manage
      resolve &R.create_grade_level/3
    end

    field :create_subject, non_null(:subject) do
      arg :input, non_null(:subject_input)
      middleware Authorize, :setup_manage
      resolve &R.create_subject/3
    end

    field :set_grade_level_subjects, non_null(:grade_level) do
      arg :grade_level_id, non_null(:id)
      arg :subject_ids, non_null(list_of(non_null(:id)))
      middleware Authorize, :setup_manage
      resolve &R.set_grade_level_subjects/3
    end

    field :create_stream, non_null(:stream) do
      arg :input, non_null(:stream_input)
      middleware Authorize, :setup_manage
      resolve &R.create_stream/3
    end

    field :set_class_teacher, non_null(:stream) do
      arg :stream_id, non_null(:id)
      arg :user_id, :id
      middleware Authorize, :setup_manage
      resolve &R.set_class_teacher/3
    end

    field :assign_teacher, non_null(:teaching_assignment) do
      arg :input, non_null(:assign_teacher_input)
      middleware Authorize, :setup_manage
      resolve &R.assign_teacher/3
    end
  end
end
