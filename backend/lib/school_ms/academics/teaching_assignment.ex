defmodule SchoolMs.Academics.TeachingAssignment do
  use SchoolMs.Schema

  schema "teaching_assignments" do
    field :school_id, :binary_id

    belongs_to :user, SchoolMs.Accounts.User
    belongs_to :stream, SchoolMs.Academics.Stream
    belongs_to :subject, SchoolMs.Academics.Subject
    timestamps()
  end
end
