defmodule SchoolMs.Students.Importer do
  @moduledoc """
  Bulk admission from a CSV export (e.g. "Save as CSV" from Excel).

  Columns (header names, any order, case-insensitive):
  admission_no, first_name, last_name, gender, date_of_birth, stream,
  guardian_name, guardian_phone, guardian_relationship, opening_balance

  Every row is validated first. Nothing is saved unless the whole file is
  valid, so a school never ends up half-imported.
  """

  NimbleCSV.define(SchoolMs.Students.Importer.CSV, separator: ",", escape: "\"")

  alias SchoolMs.{Academics, Finance, Phone, Repo, Schools, Scope, Students}
  alias SchoolMs.Students.Importer.CSV
  alias SchoolMs.Students.Student

  @required ~w(admission_no first_name last_name stream)

  def run(%Scope{} = scope, csv_text, opts \\ []) do
    dry_run = Keyword.get(opts, :dry_run, true)

    with {:ok, year} <- current_year(scope),
         {:ok, header, rows} <- parse(csv_text),
         :ok <- check_header(header) do
      checked =
        rows
        |> Enum.with_index(2)
        |> Enum.map(fn {row, line} -> check_row(scope, year, header, row, line) end)
        |> flag_duplicates()

      errors = for {:error, line, messages} <- checked, do: %{line: line, messages: messages}
      valid = for {:ok, attrs} <- checked, do: attrs

      if errors != [] or dry_run,
        do: {:ok, %{rows: length(checked), valid: length(valid), errors: errors, created: 0}},
        else: import_all(scope, valid)
    end
  end

  defp current_year(scope) do
    case Schools.current_year(scope) do
      nil -> {:error, "Set a current academic year (Setup → Years & terms) before importing"}
      year -> {:ok, year}
    end
  end

  defp parse(text) do
    text = String.replace(text, "\r\n", "\n") |> String.trim_leading("﻿")

    case CSV.parse_string(text, skip_headers: false) do
      [header | rows] ->
        header = Enum.map(header, &normalize_header/1)
        rows = Enum.reject(rows, fn row -> Enum.all?(row, &(String.trim(&1) == "")) end)
        {:ok, header, rows}

      [] ->
        {:error, "The file is empty"}
    end
  rescue
    e in NimbleCSV.ParseError -> {:error, "Could not read the CSV: #{Exception.message(e)}"}
  end

  defp normalize_header(h),
    do: h |> String.trim() |> String.downcase() |> String.replace(~r/[\s.]+/, "_")

  defp check_header(header) do
    case @required -- header do
      [] -> :ok
      missing -> {:error, "Missing column(s): #{Enum.join(missing, ", ")}"}
    end
  end

  defp check_row(scope, year, header, row, line) do
    data = header |> Enum.zip(Enum.map(row, &String.trim/1)) |> Map.new()

    stream =
      if data["stream"] not in [nil, ""],
        do: Academics.find_stream_by_name(scope, year.id, data["stream"])

    attrs = %{
      admission_no: data["admission_no"],
      first_name: data["first_name"],
      last_name: data["last_name"],
      gender: gender(data["gender"]),
      date_of_birth: date(data["date_of_birth"]),
      stream_id: stream && stream.id,
      guardian: guardian(data),
      opening_balance_cents: amount(data["opening_balance"])
    }

    messages =
      changeset_messages(scope, attrs) ++
        stream_messages(data["stream"], stream) ++
        guardian_messages(data) ++
        if(attrs.opening_balance_cents == :error,
          do: ["opening_balance must be a number like 12500 or -2000"],
          else: []
        ) ++
        if(data["date_of_birth"] not in [nil, ""] and is_nil(attrs.date_of_birth),
          do: ["date_of_birth must be YYYY-MM-DD or DD/MM/YYYY"],
          else: []
        )

    if messages == [], do: {:ok, attrs}, else: {:error, line, messages}
  end

  defp changeset_messages(scope, attrs) do
    changeset = Student.changeset(%Student{school_id: scope.school_id}, attrs)

    taken =
      changeset.valid? &&
        Students.get_by_admission_no(scope.school_id, attrs.admission_no) != nil

    errors =
      Enum.map(changeset.errors, fn {field, {msg, opts}} ->
        "#{field} #{SchoolMsWeb.ErrorHelpers.interpolate(msg, opts)}"
      end)

    if taken, do: errors ++ ["admission_no #{attrs.admission_no} already exists"], else: errors
  end

  defp stream_messages(name, nil) when name not in [nil, ""],
    do: ["stream \"#{name}\" not found in the current year"]

  defp stream_messages(_name, _stream), do: []

  defp guardian_messages(%{"guardian_phone" => phone} = data) when phone not in [nil, ""] do
    phone_msg =
      if Phone.normalize(phone) == :error, do: ["guardian_phone #{phone} is not valid"], else: []

    name_msg =
      if data["guardian_name"] in [nil, ""],
        do: ["guardian_name is required with a phone"],
        else: []

    phone_msg ++ name_msg
  end

  defp guardian_messages(_data), do: []

  defp flag_duplicates(checked) do
    checked
    |> Enum.with_index(2)
    |> Enum.map_reduce(%{}, fn
      {{:ok, %{admission_no: no} = attrs}, line}, seen ->
        key = Student.normalize_admission_no(no)

        case seen do
          %{^key => first} ->
            {{:error, line, ["admission_no #{no} is repeated (first on line #{first})"]}, seen}

          _ ->
            {{:ok, attrs}, Map.put(seen, key, line)}
        end

      {other, _line}, seen ->
        {other, seen}
    end)
    |> elem(0)
  end

  defp import_all(scope, rows) do
    Repo.transaction(
      fn ->
        Enum.each(rows, fn attrs ->
          case scope |> Students.admit_multi(attrs) |> Repo.transaction() do
            {:ok, %{student: student}} ->
              {:ok, _} =
                Finance.set_opening_balance(scope, student.id, attrs.opening_balance_cents)

            {:error, _step, reason, _} ->
              Repo.rollback({attrs.admission_no, reason})
          end
        end)

        %{rows: length(rows), valid: length(rows), errors: [], created: length(rows)}
      end,
      timeout: :timer.minutes(2)
    )
    |> case do
      {:ok, result} -> {:ok, result}
      {:error, {adm, reason}} -> {:error, "Import stopped at #{adm}: #{inspect(reason)}"}
    end
  end

  defp gender(value) do
    case value && String.downcase(value) do
      v when v in ["m", "male", "boy"] -> "male"
      v when v in ["f", "female", "girl"] -> "female"
      _ -> nil
    end
  end

  defp date(value) when value in [nil, ""], do: nil

  defp date(value) do
    case Date.from_iso8601(value) do
      {:ok, d} ->
        d

      _ ->
        with [d, m, y] <- String.split(value, ~r{[/-]}),
             {:ok, date} <-
               Date.new(String.to_integer(y), String.to_integer(m), String.to_integer(d)) do
          date
        else
          _ -> nil
        end
    end
  rescue
    ArgumentError -> nil
  end

  defp guardian(%{"guardian_name" => name, "guardian_phone" => phone} = data)
       when name not in [nil, ""] and phone not in [nil, ""] do
    %{name: name, phone: phone, relationship: blank_to(data["guardian_relationship"], "parent")}
  end

  defp guardian(_data), do: nil

  defp amount(value) when value in [nil, ""], do: 0

  defp amount(value) do
    case value |> String.replace(~r/[,\s]|KES|Ksh/i, "") |> Decimal.cast() do
      {:ok, d} -> d |> Decimal.mult(100) |> Decimal.round(0) |> Decimal.to_integer()
      :error -> :error
    end
  end

  defp blank_to(value, default) when value in [nil, ""], do: default
  defp blank_to(value, _default), do: String.downcase(value)
end
