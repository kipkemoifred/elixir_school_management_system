defmodule SchoolMs.Repo.Migrations.CreateReleaseOne do
  use Ecto.Migration

  # Every school-owned table carries school_id; SchoolMs.Repo refuses to
  # query them without it. Money is stored as integer cents (KES).

  def change do
    # ── Accounts and schools ───────────────────────────────────────────
    create table(:schools) do
      add :name, :string, null: false
      add :code, :string, null: false
      add :county, :string
      add :phone, :string
      add :email, :string
      add :paybill, :string
      add :sms_sender_id, :string
      add :mpesa_callback_token, :string, null: false
      add :withhold_results_over_cents, :bigint
      timestamps()
    end

    create unique_index(:schools, [:code])
    create unique_index(:schools, [:mpesa_callback_token])

    create table(:users) do
      add :name, :string, null: false
      add :email, :string
      add :phone, :string
      add :password_hash, :string
      add :super_admin, :boolean, null: false, default: false
      timestamps()
    end

    create unique_index(:users, [:email], where: "email IS NOT NULL")
    create unique_index(:users, [:phone], where: "phone IS NOT NULL")

    create table(:memberships) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :role, :string, null: false
      add :active, :boolean, null: false, default: true
      timestamps()
    end

    create unique_index(:memberships, [:user_id, :school_id, :role])
    create index(:memberships, [:school_id])

    create table(:refresh_tokens) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :membership_id, references(:memberships, on_delete: :delete_all)
      add :token_hash, :binary, null: false
      add :expires_at, :utc_datetime, null: false
      add :revoked_at, :utc_datetime
      timestamps(updated_at: false)
    end

    create unique_index(:refresh_tokens, [:token_hash])

    create table(:otp_codes) do
      add :phone, :string, null: false
      add :code_hash, :binary, null: false
      add :expires_at, :utc_datetime, null: false
      add :attempts, :integer, null: false, default: 0
      add :used_at, :utc_datetime
      timestamps(updated_at: false)
    end

    create index(:otp_codes, [:phone, :inserted_at])

    # ── School setup ───────────────────────────────────────────────────
    create table(:academic_years) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :starts_on, :date, null: false
      add :ends_on, :date, null: false
      add :current, :boolean, null: false, default: false
      timestamps()
    end

    create unique_index(:academic_years, [:school_id, :name])

    create table(:terms) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :academic_year_id, references(:academic_years, on_delete: :delete_all), null: false
      add :number, :integer, null: false
      add :starts_on, :date, null: false
      add :ends_on, :date, null: false
      timestamps()
    end

    create unique_index(:terms, [:academic_year_id, :number])
    create index(:terms, [:school_id])

    create table(:grade_levels) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :curriculum, :string, null: false, default: "cbc"
      add :rank, :integer, null: false
      timestamps()
    end

    create unique_index(:grade_levels, [:school_id, :name])

    create table(:streams) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :grade_level_id, references(:grade_levels, on_delete: :delete_all), null: false
      add :academic_year_id, references(:academic_years, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :class_teacher_id, references(:users, on_delete: :nilify_all)
      timestamps()
    end

    create unique_index(:streams, [:academic_year_id, :name])
    create index(:streams, [:school_id])

    create table(:subjects) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :code, :string, null: false
      add :name, :string, null: false
      timestamps()
    end

    create unique_index(:subjects, [:school_id, :code])

    create table(:grade_level_subjects, primary_key: false) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :grade_level_id, references(:grade_levels, on_delete: :delete_all), primary_key: true
      add :subject_id, references(:subjects, on_delete: :delete_all), primary_key: true
    end

    create table(:teaching_assignments) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :stream_id, references(:streams, on_delete: :delete_all), null: false
      add :subject_id, references(:subjects, on_delete: :delete_all), null: false
      timestamps()
    end

    create unique_index(:teaching_assignments, [:stream_id, :subject_id])
    create index(:teaching_assignments, [:school_id, :user_id])

    # ── Students and guardians ─────────────────────────────────────────
    create table(:students) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :admission_no, :string, null: false
      add :first_name, :string, null: false
      add :last_name, :string, null: false
      add :gender, :string
      add :date_of_birth, :date
      add :upi, :string
      add :status, :string, null: false, default: "active"
      add :admitted_on, :date
      timestamps()
    end

    create unique_index(:students, [:school_id, :admission_no])

    create table(:enrolments) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :delete_all), null: false
      add :stream_id, references(:streams, on_delete: :restrict), null: false
      add :academic_year_id, references(:academic_years, on_delete: :restrict), null: false
      timestamps()
    end

    create unique_index(:enrolments, [:student_id, :academic_year_id])
    create index(:enrolments, [:stream_id])

    create table(:guardians) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :nilify_all)
      add :name, :string, null: false
      add :phone, :string, null: false
      add :email, :string
      timestamps()
    end

    create unique_index(:guardians, [:school_id, :phone])
    create index(:guardians, [:phone])

    create table(:student_guardians) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :delete_all), null: false
      add :guardian_id, references(:guardians, on_delete: :delete_all), null: false
      add :relationship, :string, null: false, default: "parent"
      add :primary, :boolean, null: false, default: false
      timestamps()
    end

    create unique_index(:student_guardians, [:student_id, :guardian_id])
    create index(:student_guardians, [:guardian_id])

    # ── Finance ────────────────────────────────────────────────────────
    create table(:fee_items) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :name, :string, null: false
      timestamps()
    end

    create unique_index(:fee_items, [:school_id, :name])

    create table(:fee_structure_lines) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :term_id, references(:terms, on_delete: :delete_all), null: false
      add :grade_level_id, references(:grade_levels, on_delete: :delete_all), null: false
      add :fee_item_id, references(:fee_items, on_delete: :restrict), null: false
      add :amount_cents, :bigint, null: false
      timestamps()
    end

    create unique_index(:fee_structure_lines, [:term_id, :grade_level_id, :fee_item_id])

    create table(:invoices) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :restrict), null: false
      add :term_id, references(:terms, on_delete: :restrict), null: false
      add :number, :string, null: false
      add :total_cents, :bigint, null: false
      add :issued_on, :date, null: false
      timestamps()
    end

    create unique_index(:invoices, [:student_id, :term_id])
    create unique_index(:invoices, [:school_id, :number])

    create table(:invoice_lines) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :invoice_id, references(:invoices, on_delete: :delete_all), null: false
      add :description, :string, null: false
      add :amount_cents, :bigint, null: false
    end

    create index(:invoice_lines, [:invoice_id])

    create table(:payments) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :restrict), null: false
      add :amount_cents, :bigint, null: false
      add :method, :string, null: false
      add :source, :string, null: false, default: "manual"
      add :reference, :string, null: false
      add :paid_at, :utc_datetime, null: false
      add :payer_name, :string
      add :payer_phone, :string
      add :recorded_by_id, references(:users, on_delete: :nilify_all)
      timestamps()
    end

    create unique_index(:payments, [:school_id, :reference])
    create index(:payments, [:school_id, :paid_at])
    create index(:payments, [:student_id])

    # Append-only. Positive = the student owes more; negative = credit.
    create table(:ledger_entries) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :restrict), null: false
      add :kind, :string, null: false
      add :amount_cents, :bigint, null: false
      add :description, :string, null: false
      add :occurred_at, :utc_datetime, null: false
      add :invoice_id, references(:invoices, on_delete: :restrict)
      add :payment_id, references(:payments, on_delete: :restrict)
      add :recorded_by_id, references(:users, on_delete: :nilify_all)
      timestamps(updated_at: false)
    end

    create index(:ledger_entries, [:school_id, :student_id, :occurred_at])

    create table(:mpesa_transactions) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :trans_id, :string, null: false
      add :bill_ref, :string
      add :amount_cents, :bigint, null: false
      add :msisdn, :string
      add :payer_name, :string
      add :trans_time, :utc_datetime
      add :status, :string, null: false
      add :payment_id, references(:payments, on_delete: :nilify_all)
      add :raw, :map, null: false
      timestamps()
    end

    create unique_index(:mpesa_transactions, [:trans_id])
    create index(:mpesa_transactions, [:school_id, :status])

    # ── Communications ─────────────────────────────────────────────────
    create table(:sms_messages) do
      add :school_id, references(:schools, on_delete: :delete_all)
      add :to, :string, null: false
      add :body, :text, null: false
      add :kind, :string, null: false
      add :status, :string, null: false, default: "queued"
      add :provider_id, :string
      add :error, :string
      add :sent_at, :utc_datetime
      timestamps()
    end

    create index(:sms_messages, [:school_id, :inserted_at])

    # ── Assessments ────────────────────────────────────────────────────
    create table(:grading_bands) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :min_score, :integer, null: false
      add :grade, :string, null: false
      add :points, :integer, null: false
      add :remark, :string
      timestamps()
    end

    create unique_index(:grading_bands, [:school_id, :min_score])

    create table(:exams) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :term_id, references(:terms, on_delete: :restrict), null: false
      add :name, :string, null: false
      add :status, :string, null: false, default: "draft"
      add :published_at, :utc_datetime
      timestamps()
    end

    create unique_index(:exams, [:term_id, :name])
    create index(:exams, [:school_id])

    create table(:marks) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :exam_id, references(:exams, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :delete_all), null: false
      add :subject_id, references(:subjects, on_delete: :delete_all), null: false
      add :score, :integer, null: false
      add :entered_by_id, references(:users, on_delete: :nilify_all)
      timestamps()
    end

    create unique_index(:marks, [:exam_id, :student_id, :subject_id])

    create table(:report_cards) do
      add :school_id, references(:schools, on_delete: :delete_all), null: false
      add :exam_id, references(:exams, on_delete: :delete_all), null: false
      add :student_id, references(:students, on_delete: :delete_all), null: false
      add :stream_id, references(:streams, on_delete: :restrict), null: false
      add :total, :integer, null: false
      add :mean, :float, null: false
      add :mean_grade, :string, null: false
      add :position, :integer, null: false
      add :out_of, :integer, null: false
      add :subjects, {:array, :map}, null: false, default: []
      add :class_teacher_remark, :text
      add :head_teacher_remark, :text
      timestamps()
    end

    create unique_index(:report_cards, [:exam_id, :student_id])
    create index(:report_cards, [:school_id, :student_id])
  end
end
