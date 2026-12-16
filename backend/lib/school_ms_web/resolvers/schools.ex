defmodule SchoolMsWeb.Resolvers.Schools do
  @moduledoc false

  import SchoolMsWeb.Schema.Helpers, only: [scope: 1]

  alias SchoolMs.{Academics, Schools}
  alias SchoolMs.Schools.Term

  def schools(_, _, _), do: {:ok, Schools.list_schools()}

  def create_school(_, %{input: input}, _), do: Schools.create_school(input)

  def my_school(_, _, res), do: {:ok, Schools.get_school(scope(res))}

  def update_settings(_, %{input: input}, res), do: Schools.update_settings(scope(res), input)

  def callback_url(school, _, res) do
    if SchoolMs.Policy.can?(scope(res), :settings_manage),
      do: {:ok, SchoolMsWeb.Endpoint.url() <> "/api/payments/c2b/#{school.mpesa_callback_token}"},
      else: {:ok, nil}
  end

  def years(_, _, res), do: {:ok, Schools.list_years(scope(res))}
  def terms(_, _, res), do: {:ok, Schools.list_terms(scope(res))}
  def current_term(_, _, res), do: {:ok, Schools.current_term(scope(res))}

  def create_year(_, %{input: input}, res) do
    with {:ok, year} <- Schools.create_year(scope(res), input),
         do: {:ok, SchoolMs.Repo.preload(year, :terms)}
  end

  def set_current_year(_, %{id: id}, res) do
    with {:ok, year} <- Schools.set_current_year(scope(res), id),
         do: {:ok, SchoolMs.Repo.preload(year, :terms)}
  end

  def create_term(_, %{input: input}, res), do: Schools.create_term(scope(res), input)

  def term_label(term, _, _) do
    term = SchoolMs.Repo.preload(term, :academic_year)
    {:ok, Term.label(term)}
  end

  ## Academics

  def grade_levels(_, _, res), do: {:ok, Academics.list_grade_levels(scope(res))}
  def subjects(_, _, res), do: {:ok, Academics.list_subjects(scope(res))}

  def streams(_, args, res),
    do: {:ok, Academics.list_streams(scope(res), args[:academic_year_id])}

  def assignments(_, args, res) do
    scope = scope(res)
    filters = if args[:mine], do: %{user_id: scope.user.id}, else: %{}
    {:ok, Academics.list_assignments(scope, filters)}
  end

  def create_grade_level(_, %{input: input}, res),
    do: Academics.create_grade_level(scope(res), input)

  def create_subject(_, %{input: input}, res), do: Academics.create_subject(scope(res), input)

  def set_grade_level_subjects(_, %{grade_level_id: id, subject_ids: ids}, res),
    do: Academics.set_grade_level_subjects(scope(res), id, ids)

  def create_stream(_, %{input: input}, res) do
    with {:ok, stream} <- Academics.create_stream(scope(res), input),
         do: {:ok, Academics.get_stream(scope(res), stream.id)}
  end

  def set_class_teacher(_, %{stream_id: stream_id} = args, res) do
    with {:ok, stream} <- Academics.set_class_teacher(scope(res), stream_id, args[:user_id]),
         do: {:ok, Academics.get_stream(scope(res), stream.id)}
  end

  def assign_teacher(_, %{input: input}, res), do: Academics.assign_teacher(scope(res), input)
end
