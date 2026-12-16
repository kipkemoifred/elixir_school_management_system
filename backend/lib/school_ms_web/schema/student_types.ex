defmodule SchoolMsWeb.Schema.StudentTypes do
  @moduledoc "Students, guardians, enrolments and CSV import."
  use Absinthe.Schema.Notation

  import SchoolMsWeb.Schema.Helpers, only: [assoc: 1]

  alias SchoolMsWeb.Middleware.Authorize
  alias SchoolMsWeb.Resolvers.Students, as: R

  object :student do
    field :id, non_null(:id)
    @desc "Also the M-Pesa Paybill account number"
    field :admission_no, non_null(:string)
    field :first_name, non_null(:string)
    field :last_name, non_null(:string)
    field :full_name, non_null(:string), resolve: &R.full_name/3
    field :gender, :string
    field :date_of_birth, :date
    field :upi, :string
    field :status, non_null(:string)
    field :admitted_on, :date
    field :current_stream, :stream, resolve: &R.current_stream/3
    field :guardians, non_null(list_of(non_null(:guardian_link))), resolve: &R.guardians/3
    field :enrolments, non_null(list_of(non_null(:enrolment))), resolve: &R.enrolments/3
    @desc "Positive = owes the school; negative = credit. Null if you may not see fees."
    field :balance_cents, :cents, resolve: &R.balance/3
  end

  object :guardian do
    field :id, non_null(:id)
    field :name, non_null(:string)
    field :phone, non_null(:string)
    field :email, :string
  end

  object :guardian_link do
    field :id, non_null(:id)
    field :relationship, non_null(:string)
    field :primary, non_null(:boolean)
    field :guardian, non_null(:guardian), resolve: assoc(:guardian)
  end

  object :enrolment do
    field :id, non_null(:id)
    field :stream, non_null(:stream), resolve: assoc(:stream)
    field :academic_year, non_null(:academic_year), resolve: assoc(:academic_year)
  end

  object :student_page do
    field :entries, non_null(list_of(non_null(:student)))
    field :total, non_null(:integer)
  end

  object :import_error do
    field :line, non_null(:integer)
    field :messages, non_null(list_of(non_null(:string)))
  end

  object :import_result do
    field :rows, non_null(:integer)
    field :valid, non_null(:integer)
    field :created, non_null(:integer)
    field :errors, non_null(list_of(non_null(:import_error)))
  end

  input_object :guardian_input do
    field :name, non_null(:string)
    field :phone, non_null(:string)
    field :email, :string
    field :relationship, :string
  end

  input_object :admit_student_input do
    field :admission_no, non_null(:string)
    field :first_name, non_null(:string)
    field :last_name, non_null(:string)
    field :gender, :string
    field :date_of_birth, :date
    field :upi, :string
    field :admitted_on, :date
    field :stream_id, non_null(:id)
    field :guardian, :guardian_input
  end

  input_object :update_student_input do
    field :admission_no, :string
    field :first_name, :string
    field :last_name, :string
    field :gender, :string
    field :date_of_birth, :date
    field :upi, :string
    field :status, :string
  end

  object :student_queries do
    field :students, non_null(:student_page) do
      arg :search, :string
      arg :stream_id, :id
      arg :status, :string
      arg :page, :integer
      arg :page_size, :integer
      middleware Authorize, :students_read
      resolve &R.students/3
    end

    field :student, non_null(:student) do
      arg :id, non_null(:id)
      middleware Authorize, :students_read
      resolve &R.student/3
    end
  end

  object :student_mutations do
    field :admit_student, non_null(:student) do
      arg :input, non_null(:admit_student_input)
      middleware Authorize, :students_manage
      resolve &R.admit/3
    end

    field :update_student, non_null(:student) do
      arg :id, non_null(:id)
      arg :input, non_null(:update_student_input)
      middleware Authorize, :students_manage
      resolve &R.update/3
    end

    field :change_stream, non_null(:student) do
      arg :student_id, non_null(:id)
      arg :stream_id, non_null(:id)
      middleware Authorize, :students_manage
      resolve &R.change_stream/3
    end

    field :link_guardian, non_null(:student) do
      arg :student_id, non_null(:id)
      arg :input, non_null(:guardian_input)
      middleware Authorize, :students_manage
      resolve &R.link_guardian/3
    end

    field :unlink_guardian, non_null(:student) do
      arg :student_id, non_null(:id)
      arg :guardian_id, non_null(:id)
      middleware Authorize, :students_manage
      resolve &R.unlink_guardian/3
    end

    @desc "Validates a CSV of students. With dryRun false and no errors, imports all rows."
    field :import_students, non_null(:import_result) do
      arg :csv, non_null(:string)
      arg :dry_run, :boolean, default_value: true
      middleware Authorize, :students_manage
      resolve &R.import/3
    end
  end
end
