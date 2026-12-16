defmodule SchoolMs.Scope do
  @moduledoc """
  Who is acting, and in which school. Built from the access token and passed
  as the first argument to every context function that touches school data.
  """

  alias SchoolMs.Policy

  defstruct [:user, :membership, :school_id, :role, permissions: MapSet.new()]

  @type t :: %__MODULE__{}

  def new(user, membership \\ nil) do
    role = membership && membership.role

    %__MODULE__{
      user: user,
      membership: membership,
      school_id: membership && membership.school_id,
      role: role,
      permissions: Policy.permissions(user, role)
    }
  end

  @doc "Repo options that scope a query to this school."
  def opts(%__MODULE__{school_id: school_id}) when is_binary(school_id),
    do: [school_id: school_id]

  def user_id(%__MODULE__{user: user}), do: user && user.id
end
