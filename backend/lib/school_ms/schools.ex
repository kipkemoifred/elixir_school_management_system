defmodule SchoolMs.Schools do
  @moduledoc "Schools (platform onboarding and settings), academic years and terms."

  import Ecto.Query

  alias Ecto.Multi
  alias SchoolMs.Accounts.{Membership, User}
  alias SchoolMs.Assessments.GradingBand
  alias SchoolMs.Finance.FeeItem
  alias SchoolMs.{Repo, Scope}
  alias SchoolMs.Schools.{AcademicYear, School, Term}

  # Starting points only; each school edits these in Settings.
  @default_bands [
    {80, "EE", 4, "Exceeding expectations"},
    {50, "ME", 3, "Meeting expectations"},
    {30, "AE", 2, "Approaching expectations"},
    {0, "BE", 1, "Below expectations"}
  ]
  @default_fee_items ["Tuition", "Lunch", "Transport", "Activity"]

  ## Platform (super admin)

  def list_schools do
    Repo.all(from(s in School, order_by: s.name))
  end

  @doc """
  Creates a school with its first School Admin, default grading bands and
  fee items. `attrs` has the school fields plus `admin: %{name, email, password}`.
  """
  def create_school(attrs) do
    admin_attrs = Map.get(attrs, :admin, %{})

    Multi.new()
    |> Multi.insert(:school, School.create_changeset(%School{}, attrs))
    |> Multi.run(:admin, fn repo, _ ->
      email = admin_attrs |> Map.get(:email, "") |> String.trim() |> String.downcase()

      case repo.get_by(User, email: email) do
        nil -> repo.insert(User.staff_changeset(%User{}, admin_attrs))
        user -> {:ok, user}
      end
    end)
    |> Multi.run(:membership, fn repo, %{school: school, admin: admin} ->
      repo.insert(%Membership{user_id: admin.id, school_id: school.id, role: "school_admin"})
    end)
    |> Multi.run(:defaults, fn repo, %{school: school} ->
      ts = DateTime.utc_now() |> DateTime.truncate(:second)

      bands =
        for {min, grade, points, remark} <- @default_bands,
            do: %{
              id: Ecto.UUID.generate(),
              school_id: school.id,
              min_score: min,
              grade: grade,
              points: points,
              remark: remark,
              inserted_at: ts,
              updated_at: ts
            }

      items =
        for name <- @default_fee_items,
            do: %{
              id: Ecto.UUID.generate(),
              school_id: school.id,
              name: name,
              inserted_at: ts,
              updated_at: ts
            }

      repo.insert_all(GradingBand, bands)
      repo.insert_all(FeeItem, items)
      {:ok, :inserted}
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{school: school}} -> {:ok, school}
      {:error, _step, changeset, _} -> {:error, changeset}
    end
  end

  ## Current school

  def get_school(%Scope{school_id: id}), do: Repo.get!(School, id)

  def update_settings(%Scope{} = scope, attrs) do
    scope |> get_school() |> School.settings_changeset(attrs) |> Repo.update()
  end

  def get_by_callback_token(token) when is_binary(token),
    do: Repo.get_by(School, mpesa_callback_token: token)

  ## Academic years and terms

  def list_years(%Scope{} = scope) do
    Repo.all(
      from(y in AcademicYear, order_by: [desc: y.starts_on], preload: :terms),
      Scope.opts(scope)
    )
  end

  def current_year(%Scope{} = scope) do
    Repo.one(from(y in AcademicYear, where: y.current, limit: 1), Scope.opts(scope))
  end

  def create_year(%Scope{} = scope, attrs) do
    result =
      %AcademicYear{school_id: scope.school_id}
      |> AcademicYear.changeset(attrs)
      |> Repo.insert()

    with {:ok, year} <- result do
      if year.current, do: set_current_year(scope, year.id), else: {:ok, year}
    end
  end

  def set_current_year(%Scope{} = scope, year_id) do
    Repo.transaction(fn ->
      year = Repo.get(AcademicYear, year_id, Scope.opts(scope)) || Repo.rollback(:not_found)
      Repo.update_all(AcademicYear, [set: [current: false]], Scope.opts(scope))

      from(y in AcademicYear, where: y.id == ^year.id)
      |> Repo.update_all([set: [current: true]], Scope.opts(scope))

      %{year | current: true}
    end)
  end

  def create_term(%Scope{} = scope, attrs) do
    year_id = attrs[:academic_year_id]

    if Repo.get(AcademicYear, year_id, Scope.opts(scope)) do
      %Term{school_id: scope.school_id} |> Term.changeset(attrs) |> Repo.insert()
    else
      {:error, :not_found}
    end
  end

  def list_terms(%Scope{} = scope) do
    Repo.all(
      from(t in Term,
        join: y in assoc(t, :academic_year),
        order_by: [desc: y.starts_on, asc: t.number],
        preload: [academic_year: y]
      ),
      Scope.opts(scope)
    )
  end

  def get_term(%Scope{} = scope, id) do
    Repo.one(
      from(t in Term, where: t.id == ^id, preload: :academic_year),
      Scope.opts(scope)
    )
  end

  @doc "The term whose dates contain today, else the latest one that has started."
  def current_term(%Scope{} = scope) do
    today = Date.utc_today()

    Repo.one(
      from(t in Term,
        where: t.starts_on <= ^today,
        order_by: [desc: t.starts_on],
        limit: 1,
        preload: :academic_year
      ),
      Scope.opts(scope)
    )
  end
end
