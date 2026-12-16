defmodule SchoolMs.Policy do
  @moduledoc """
  Role → permission map. The frontend receives the same list via `me.permissions`.
  Row-level rules (a teacher's own streams, a parent's own children) live in the contexts.
  """

  @roles ~w(school_admin bursar teacher parent)

  @teacher ~w(students_read exams_read marks_enter results_read remarks_class)a
  @bursar ~w(students_read finance_read finance_manage mpesa_manage sms_read sms_send)a

  @admin Enum.uniq(
           @teacher ++
             @bursar ++
             ~w(setup_manage staff_manage students_manage exams_manage remarks_head settings_manage)a
         )

  @by_role %{
    "school_admin" => @admin,
    "bursar" => @bursar,
    "teacher" => @teacher,
    "parent" => ~w(portal_read)a
  }

  def roles, do: @roles
  def staff_roles, do: @roles -- ["parent"]

  def permissions(user, role) do
    platform = if user && user.super_admin, do: [:platform_manage], else: []
    MapSet.new(platform ++ Map.get(@by_role, role, []))
  end

  def can?(%{permissions: permissions}, permission), do: MapSet.member?(permissions, permission)
  def can?(_scope, _permission), do: false
end
