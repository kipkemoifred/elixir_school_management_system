defmodule SchoolMs.Accounts do
  @moduledoc """
  Users, memberships (user × school × role), tokens and parent OTP login.

  Access tokens are signed Phoenix tokens (1 hour). Refresh tokens are random,
  stored hashed, valid 30 days and rotated on every use.
  """

  import Ecto.Query

  alias Ecto.Multi
  alias SchoolMs.Accounts.{Membership, OtpCode, RefreshToken, User}
  alias SchoolMs.{Phone, Policy, Repo, Scope, SMS}
  alias SchoolMs.Students.Guardian

  @access_salt "access token"
  @access_ttl 3600
  @refresh_ttl_days 30
  @otp_ttl_seconds 300
  @otp_max_attempts 5
  @otp_max_requests 3
  @otp_window_minutes 15

  ## Staff login

  def authenticate(email, password) do
    email = email |> to_string() |> String.trim() |> String.downcase()
    user = Repo.get_by(User, email: email)

    if User.valid_password?(user, password),
      do: {:ok, user},
      else: {:error, "Invalid email or password"}
  end

  def get_user(id), do: Repo.get(User, id)

  def list_memberships(%User{id: user_id}) do
    Repo.all(
      from(m in Membership,
        where: m.user_id == ^user_id and m.active,
        preload: :school,
        order_by: m.inserted_at
      ),
      skip_school_id: true
    )
  end

  def get_membership(user_id, membership_id) do
    Repo.one(
      from(m in Membership,
        where: m.id == ^membership_id and m.user_id == ^user_id and m.active
      ),
      skip_school_id: true
    )
  end

  ## Tokens

  @doc """
  Issues an access/refresh pair. With no membership given, the user's first
  active membership is used (super admins may have none).
  """
  def issue_tokens(%User{} = user, membership \\ :default) do
    membership =
      case membership do
        :default -> List.first(list_memberships(user))
        other -> other
      end

    raw = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)

    Repo.insert!(%RefreshToken{
      user_id: user.id,
      membership_id: membership && membership.id,
      token_hash: hash(raw),
      expires_at: DateTime.add(now(), @refresh_ttl_days, :day)
    })

    %{
      access_token: sign_access(user, membership),
      refresh_token: raw,
      expires_in: @access_ttl
    }
  end

  defp sign_access(user, membership) do
    Phoenix.Token.sign(SchoolMsWeb.Endpoint, @access_salt, %{
      "u" => user.id,
      "m" => membership && membership.id
    })
  end

  def verify_access_token(token) do
    with {:ok, %{"u" => user_id, "m" => membership_id}} <-
           Phoenix.Token.verify(SchoolMsWeb.Endpoint, @access_salt, token, max_age: @access_ttl),
         %User{} = user <- get_user(user_id) do
      membership = membership_id && get_membership(user_id, membership_id)

      if membership_id && is_nil(membership),
        do: {:error, :invalid},
        else: {:ok, Scope.new(user, membership)}
    else
      _ -> {:error, :invalid}
    end
  end

  def refresh(raw) when is_binary(raw) do
    Repo.transaction(fn ->
      token =
        Repo.one(
          from(t in RefreshToken,
            where: t.token_hash == ^hash(raw) and is_nil(t.revoked_at) and t.expires_at > ^now(),
            lock: "FOR UPDATE"
          )
        )

      with %RefreshToken{} <- token,
           %User{} = user <- get_user(token.user_id) do
        Repo.update!(Ecto.Changeset.change(token, revoked_at: now()))
        membership = token.membership_id && get_membership(user.id, token.membership_id)
        issue_tokens(user, membership)
      else
        _ -> Repo.rollback("Session expired, please log in again")
      end
    end)
  end

  def revoke(raw) when is_binary(raw) do
    from(t in RefreshToken, where: t.token_hash == ^hash(raw) and is_nil(t.revoked_at))
    |> Repo.update_all(set: [revoked_at: now()])

    :ok
  end

  def switch_school(%Scope{user: user}, membership_id) do
    case get_membership(user.id, membership_id) do
      nil -> {:error, :not_found}
      membership -> {:ok, issue_tokens(user, membership)}
    end
  end

  ## Staff management

  def list_staff(%Scope{} = scope) do
    Repo.all(
      from(m in Membership,
        where: m.role in ^Policy.staff_roles(),
        join: u in assoc(m, :user),
        preload: [user: u],
        order_by: u.name
      ),
      Scope.opts(scope)
    )
  end

  @doc "Creates a staff user (or reuses one with the same email) and gives them a role here."
  def create_staff(%Scope{} = scope, attrs) do
    role = attrs[:role] || attrs["role"]

    Multi.new()
    |> Multi.run(:user, fn repo, _ ->
      email = attrs |> Map.get(:email, "") |> String.trim() |> String.downcase()

      case repo.get_by(User, email: email) do
        nil -> repo.insert(User.staff_changeset(%User{}, attrs))
        user -> {:ok, user}
      end
    end)
    |> Multi.run(:membership, fn repo, %{user: user} ->
      %Membership{}
      |> Membership.changeset(%{user_id: user.id, school_id: scope.school_id, role: role})
      |> validate_staff_role()
      |> repo.insert()
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{membership: m, user: u}} -> {:ok, %{m | user: u}}
      {:error, _step, changeset, _} -> {:error, changeset}
    end
  end

  defp validate_staff_role(changeset),
    do: Ecto.Changeset.validate_inclusion(changeset, :role, Policy.staff_roles())

  def deactivate_staff(%Scope{} = scope, membership_id) do
    case Repo.get(Membership, membership_id, Scope.opts(scope)) do
      nil -> {:error, :not_found}
      %{user_id: id} when id == scope.user.id -> {:error, "You cannot deactivate yourself"}
      m -> m |> Ecto.Changeset.change(active: false) |> Repo.update()
    end
  end

  ## Parent OTP login

  @doc """
  Sends a 6-digit code if the phone belongs to a guardian at any school.
  Always answers :ok so the endpoint cannot be used to discover numbers.
  """
  def request_otp(phone) do
    with {:ok, phone} <- Phone.normalize(phone),
         :ok <- check_otp_rate(phone),
         [guardian | _] <- guardians_for_phone(phone) do
      code = :rand.uniform(1_000_000) - 1
      code = code |> Integer.to_string() |> String.pad_leading(6, "0")

      Repo.insert!(%OtpCode{
        phone: phone,
        code_hash: hash(phone <> ":" <> code),
        expires_at: DateTime.add(now(), @otp_ttl_seconds, :second)
      })

      SMS.deliver(
        guardian.school_id,
        phone,
        "Your login code is #{code}. It expires in 5 minutes. Do not share it.",
        "otp"
      )

      :ok
    else
      :error -> {:error, "Enter a valid phone number, e.g. 0712345678"}
      {:error, _} = error -> error
      [] -> :ok
    end
  end

  defp check_otp_rate(phone) do
    since = DateTime.add(now(), -@otp_window_minutes, :minute)

    count =
      Repo.aggregate(
        from(o in OtpCode, where: o.phone == ^phone and o.inserted_at > ^since),
        :count
      )

    if count >= @otp_max_requests,
      do: {:error, "Too many codes requested. Try again in #{@otp_window_minutes} minutes."},
      else: :ok
  end

  def verify_otp(phone, code) do
    with {:ok, phone} <- Phone.normalize(phone),
         %OtpCode{} = otp <- latest_otp(phone),
         :ok <- check_otp(otp, phone, code) do
      Repo.transaction(fn ->
        Repo.update!(Ecto.Changeset.change(otp, used_at: now()))
        user = upsert_parent(phone)
        {user, membership} = {user, link_parent(user, phone)}
        issue_tokens(user, membership)
      end)
    else
      :error -> {:error, "Enter a valid phone number"}
      nil -> {:error, "Code is invalid or has expired"}
      {:error, _} = error -> error
    end
  end

  defp latest_otp(phone) do
    Repo.one(
      from(o in OtpCode,
        where: o.phone == ^phone and is_nil(o.used_at) and o.expires_at > ^now(),
        order_by: [desc: o.inserted_at],
        limit: 1
      )
    )
  end

  defp check_otp(otp, phone, code) do
    cond do
      otp.attempts >= @otp_max_attempts ->
        {:error, "Too many wrong attempts. Request a new code."}

      Plug.Crypto.secure_compare(otp.code_hash, hash(phone <> ":" <> to_string(code))) ->
        :ok

      true ->
        Repo.update!(Ecto.Changeset.change(otp, attempts: otp.attempts + 1))
        {:error, "Code is invalid or has expired"}
    end
  end

  defp guardians_for_phone(phone) do
    Repo.all(from(g in Guardian, where: g.phone == ^phone), skip_school_id: true)
  end

  defp upsert_parent(phone) do
    case Repo.get_by(User, phone: phone) do
      nil ->
        name = guardians_for_phone(phone) |> List.first() |> Map.get(:name)
        Repo.insert!(User.parent_changeset(%User{}, %{name: name, phone: phone}))

      user ->
        user
    end
  end

  # Links every guardian record with this phone to the user and makes sure the
  # user has a parent membership in each of those schools. Returns the first.
  defp link_parent(user, phone) do
    guardians = guardians_for_phone(phone)

    from(g in Guardian, where: g.phone == ^phone and is_nil(g.user_id))
    |> Repo.update_all([set: [user_id: user.id]], skip_school_id: true)

    guardians
    |> Enum.map(& &1.school_id)
    |> Enum.uniq()
    |> Enum.map(fn school_id ->
      Repo.insert!(
        %Membership{user_id: user.id, school_id: school_id, role: "parent"},
        on_conflict: [set: [active: true]],
        conflict_target: [:user_id, :school_id, :role],
        returning: true
      )
    end)
    |> List.first()
  end

  ## Helpers

  defp hash(value) do
    secret = Application.fetch_env!(:school_ms, SchoolMsWeb.Endpoint)[:secret_key_base]
    :crypto.mac(:hmac, :sha256, secret, value)
  end

  defp now, do: DateTime.utc_now() |> DateTime.truncate(:second)
end
