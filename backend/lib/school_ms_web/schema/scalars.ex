defmodule SchoolMsWeb.Schema.Scalars do
  @moduledoc false
  use Absinthe.Schema.Notation

  scalar :cents, name: "Cents" do
    description "Money in cents (KES × 100). An integer that may exceed 32 bits."
    serialize & &1

    parse fn
      %Absinthe.Blueprint.Input.Integer{value: value} -> {:ok, value}
      %Absinthe.Blueprint.Input.Null{} -> {:ok, nil}
      _ -> :error
    end
  end
end
