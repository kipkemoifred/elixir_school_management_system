defmodule SchoolMsWeb.Resolvers.Accounts do
  @moduledoc false

  import SchoolMsWeb.Schema.Helpers, only: [scope: 1]

  alias SchoolMs.Accounts

  def me(_, _, res) do
    case res.context do
      %{scope: scope} ->
        {:ok,
         %{
           user: scope.user,
           role: scope.role,
           school: scope.membership && SchoolMs.Schools.get_school(scope),
           permissions: scope.permissions |> Enum.map(&to_string/1) |> Enum.sort(),
           memberships: Accounts.list_memberships(scope.user)
         }}

      _ ->
        {:ok, nil}
    end
  end

  def login(_, %{email: email, password: password}, _) do
    with {:ok, user} <- Accounts.authenticate(email, password) do
      {:ok, Accounts.issue_tokens(user)}
    end
  end

  def refresh(_, %{refresh_token: token}, _), do: Accounts.refresh(token)

  def logout(_, %{refresh_token: token}, _), do: {:ok, Accounts.revoke(token) == :ok}

  def switch_school(_, %{membership_id: id}, res), do: Accounts.switch_school(scope(res), id)

  def request_otp(_, %{phone: phone}, _) do
    with :ok <- Accounts.request_otp(phone), do: {:ok, true}
  end

  def verify_otp(_, %{phone: phone, code: code}, _), do: Accounts.verify_otp(phone, code)

  def staff(_, _, res), do: {:ok, Accounts.list_staff(scope(res))}

  def create_staff(_, %{input: input}, res), do: Accounts.create_staff(scope(res), input)

  def deactivate_staff(_, %{id: id}, res), do: Accounts.deactivate_staff(scope(res), id)
end
