defmodule SchoolMs.Assessments.GradingBand do
  use SchoolMs.Schema

  schema "grading_bands" do
    field :school_id, :binary_id
    field :min_score, :integer
    field :grade, :string
    field :points, :integer
    field :remark, :string
    timestamps()
  end
end
