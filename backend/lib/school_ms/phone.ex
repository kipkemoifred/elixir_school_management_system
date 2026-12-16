defmodule SchoolMs.Phone do
  @moduledoc "Normalises Kenyan phone numbers to E.164 (+2547XXXXXXXX / +2541XXXXXXXX)."

  @doc """
      iex> SchoolMs.Phone.normalize("0712 345 678")
      {:ok, "+254712345678"}
      iex> SchoolMs.Phone.normalize("254112345678")
      {:ok, "+254112345678"}
      iex> SchoolMs.Phone.normalize("12345")
      :error
  """
  def normalize(nil), do: :error

  def normalize(phone) when is_binary(phone) do
    case String.replace(phone, ~r/[^\d]/, "") do
      "0" <> <<first, _::binary-size(8)>> = digits when first in [?7, ?1] ->
        {:ok, "+254" <> String.slice(digits, 1..-1//1)}

      "254" <> <<first, _::binary-size(8)>> = digits when first in [?7, ?1] ->
        {:ok, "+" <> digits}

      <<first, _::binary-size(8)>> = digits when first in [?7, ?1] ->
        {:ok, "+254" <> digits}

      _ ->
        :error
    end
  end

  @doc "Changeset helper: normalises `field` or adds an error."
  def validate(changeset, field) do
    case Ecto.Changeset.get_change(changeset, field) do
      nil ->
        changeset

      value ->
        case normalize(value) do
          {:ok, phone} ->
            Ecto.Changeset.put_change(changeset, field, phone)

          :error ->
            Ecto.Changeset.add_error(changeset, field, "is not a valid Kenyan phone number")
        end
    end
  end
end
