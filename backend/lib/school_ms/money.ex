defmodule SchoolMs.Money do
  @moduledoc "KES formatting for SMS text. Amounts are integer cents everywhere else."

  def format(cents) when is_integer(cents) do
    shillings = div(abs(cents), 100)

    whole =
      shillings
      |> Integer.to_string()
      |> String.reverse()
      |> String.replace(~r/(\d{3})(?=\d)/, "\\1,")
      |> String.reverse()

    sign = if cents < 0, do: "-", else: ""
    "KES #{sign}#{whole}"
  end
end
