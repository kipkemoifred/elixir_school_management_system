defmodule SchoolMs.Students.Student do
  use SchoolMs.Schema

  @statuses ~w(active transferred graduated suspended)

  schema "students" do
    field :school_id, :binary_id
    field :admission_no, :string
    field :first_name, :string
    field :last_name, :string
    field :gender, :string
    field :date_of_birth, :date
    field :upi, :string
    field :status, :string, default: "active"
    field :admitted_on, :date

    has_many :enrolments, SchoolMs.Students.Enrolment
    has_many :student_guardians, SchoolMs.Students.StudentGuardian
    timestamps()
  end

  def changeset(student, attrs) do
    student
    |> cast(attrs, [
      :admission_no,
      :first_name,
      :last_name,
      :gender,
      :date_of_birth,
      :upi,
      :status,
      :admitted_on
    ])
    |> validate_required([:admission_no, :first_name, :last_name])
    |> update_change(:admission_no, &normalize_admission_no/1)
    |> update_change(:first_name, &String.trim/1)
    |> update_change(:last_name, &String.trim/1)
    |> validate_inclusion(:gender, ~w(male female))
    |> validate_inclusion(:status, @statuses)
    |> unique_constraint([:school_id, :admission_no],
      message: "is already used by another student"
    )
  end

  @doc "Admission numbers double as the M-Pesa account number, so compare them case- and space-insensitively."
  def normalize_admission_no(value),
    do: value |> to_string() |> String.replace(~r/\s+/, "") |> String.upcase()

  def full_name(%__MODULE__{first_name: f, last_name: l}), do: "#{f} #{l}"
end
