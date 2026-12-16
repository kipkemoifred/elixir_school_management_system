defmodule SchoolMsWeb.Schema.AccountTypes do
  @moduledoc "Users, login, roles and staff."
  use Absinthe.Schema.Notation

  import SchoolMsWeb.Schema.Helpers, only: [assoc: 1]

  alias SchoolMsWeb.Middleware.Authorize
  alias SchoolMsWeb.Resolvers.Accounts, as: R

  object :user do
    field :id, non_null(:id)
    field :name, non_null(:string)
    field :email, :string
    field :phone, :string
    field :super_admin, non_null(:boolean)
  end

  object :membership do
    field :id, non_null(:id)
    field :role, non_null(:string)
    field :active, non_null(:boolean)
    field :school, non_null(:school), resolve: assoc(:school)
    field :user, non_null(:user), resolve: assoc(:user)
  end

  object :me do
    field :user, non_null(:user)
    @desc "Role in the current school; null for a super admin with no school selected"
    field :role, :string
    field :school, :school
    field :permissions, non_null(list_of(non_null(:string)))
    field :memberships, non_null(list_of(non_null(:membership)))
  end

  object :auth_payload do
    field :access_token, non_null(:string)
    field :refresh_token, non_null(:string)
    field :expires_in, non_null(:integer)
  end

  input_object :staff_input do
    field :name, non_null(:string)
    field :email, non_null(:string)
    field :phone, :string
    field :password, non_null(:string)
    field :role, non_null(:string)
  end

  object :account_queries do
    field :me, :me do
      resolve &R.me/3
    end

    field :staff, non_null(list_of(non_null(:membership))) do
      middleware Authorize, [:staff_manage, :setup_manage]
      resolve &R.staff/3
    end
  end

  object :account_mutations do
    field :login, non_null(:auth_payload) do
      arg :email, non_null(:string)
      arg :password, non_null(:string)
      resolve &R.login/3
    end

    field :refresh_token, non_null(:auth_payload) do
      arg :refresh_token, non_null(:string)
      resolve &R.refresh/3
    end

    field :logout, non_null(:boolean) do
      arg :refresh_token, non_null(:string)
      resolve &R.logout/3
    end

    field :switch_school, non_null(:auth_payload) do
      arg :membership_id, non_null(:id)
      middleware Authorize
      resolve &R.switch_school/3
    end

    @desc "Parent login step 1: texts a 6-digit code if the phone belongs to a guardian"
    field :request_otp, non_null(:boolean) do
      arg :phone, non_null(:string)
      resolve &R.request_otp/3
    end

    field :verify_otp, non_null(:auth_payload) do
      arg :phone, non_null(:string)
      arg :code, non_null(:string)
      resolve &R.verify_otp/3
    end

    field :create_staff, non_null(:membership) do
      arg :input, non_null(:staff_input)
      middleware Authorize, :staff_manage
      resolve &R.create_staff/3
    end

    field :deactivate_staff, non_null(:membership) do
      arg :id, non_null(:id)
      middleware Authorize, :staff_manage
      resolve &R.deactivate_staff/3
    end
  end
end
