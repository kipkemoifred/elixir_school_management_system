defmodule SchoolMs.Accounts.User do
  use SchoolMs.Schema

  schema "users" do
    field :name, :string
    field :email, :string
    field :phone, :string
    field :password, :string, virtual: true, redact: true
    field :password_hash, :string, redact: true
    field :super_admin, :boolean, default: false

    has_many :memberships, SchoolMs.Accounts.Membership
    timestamps()
  end

  def staff_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :email, :phone, :password])
    |> validate_required([:name, :email, :password])
    |> update_change(:email, &(&1 |> String.trim() |> String.downcase()))
    |> validate_format(:email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/)
    |> validate_length(:password, min: 8, max: 72)
    |> SchoolMs.Phone.validate(:phone)
    |> unique_constraint(:email)
    |> unique_constraint(:phone)
    |> hash_password()
  end

  def parent_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :phone])
    |> validate_required([:name, :phone])
    |> unique_constraint(:phone)
  end

  defp hash_password(%{valid?: true, changes: %{password: password}} = changeset) do
    changeset
    |> put_change(:password_hash, Pbkdf2.hash_pwd_salt(password))
    |> delete_change(:password)
  end

  defp hash_password(changeset), do: changeset

  def valid_password?(%__MODULE__{password_hash: hash}, password)
      when is_binary(hash) and is_binary(password),
      do: Pbkdf2.verify_pass(password, hash)

  def valid_password?(_user, _password) do
    Pbkdf2.no_user_verify()
    false
  end
end
