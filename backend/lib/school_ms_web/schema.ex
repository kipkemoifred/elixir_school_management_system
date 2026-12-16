defmodule SchoolMsWeb.Schema do
  @moduledoc """
  Root GraphQL schema. Each context contributes its own type module under
  `SchoolMsWeb.Schema.*`, imported here.
  """

  use Absinthe.Schema

  import_types Absinthe.Type.Custom
  import_types SchoolMsWeb.Schema.Scalars
  import_types SchoolMsWeb.Schema.SystemTypes
  import_types SchoolMsWeb.Schema.AccountTypes
  import_types SchoolMsWeb.Schema.SchoolTypes
  import_types SchoolMsWeb.Schema.StudentTypes
  import_types SchoolMsWeb.Schema.FinanceTypes
  import_types SchoolMsWeb.Schema.AssessmentTypes

  query do
    import_fields :system_queries
    import_fields :account_queries
    import_fields :school_queries
    import_fields :student_queries
    import_fields :finance_queries
    import_fields :assessment_queries
  end

  mutation do
    import_fields :account_mutations
    import_fields :school_mutations
    import_fields :student_mutations
    import_fields :finance_mutations
    import_fields :assessment_mutations
  end

  # Dataloader sources are added per context as they are built
  # (Students, Academics, Finance, ...).
  def context(ctx) do
    loader = Dataloader.new()

    Map.put(ctx, :loader, loader)
  end

  def plugins do
    [Absinthe.Middleware.Dataloader] ++ Absinthe.Plugin.defaults()
  end

  def middleware(middleware, _field, %{identifier: identifier})
      when identifier in [:query, :mutation] do
    middleware ++ [SchoolMsWeb.Middleware.HandleErrors]
  end

  def middleware(middleware, _field, _object), do: middleware
end
