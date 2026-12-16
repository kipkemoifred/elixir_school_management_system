defmodule SchoolMs.Release do
  @moduledoc """
  Used for executing DB release tasks when run in production without Mix
  installed.
  """
  @app :school_ms

  def migrate do
    load_app()

    for repo <- repos() do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end

    bootstrap()
  end

  @doc """
  Runs after migrations on every deploy. Both steps are idempotent and opt-in:

    * OWNER_EMAIL + OWNER_PASSWORD (+ OWNER_NAME) create the platform owner
      (super admin) if no user has that email yet.
    * DEMO_SEED=true loads the Sunrise Academy demo data once. Never set it on
      a deployment that holds real schools: the demo logins are in the repo.
  """
  def bootstrap do
    owner_email = System.get_env("OWNER_EMAIL")
    owner_password = System.get_env("OWNER_PASSWORD")
    demo? = System.get_env("DEMO_SEED") in ~w(true 1)

    if (owner_email && owner_password) || demo? do
      {:ok, _} = Application.ensure_all_started(@app)
      if owner_email && owner_password, do: create_owner(owner_email, owner_password)
      if demo?, do: Code.eval_file(Application.app_dir(@app, "priv/repo/seeds.exs"))
    end

    :ok
  end

  defp create_owner(email, password) do
    alias SchoolMs.Accounts.User

    if SchoolMs.Repo.get_by(User, email: String.downcase(email)) do
      IO.puts("Owner #{email} already exists")
    else
      %User{super_admin: true}
      |> User.staff_changeset(%{
        name: System.get_env("OWNER_NAME", "Platform Owner"),
        email: email,
        password: password
      })
      |> SchoolMs.Repo.insert!()

      IO.puts("Created platform owner #{email}")
    end
  end

  def rollback(repo, version) do
    load_app()
    {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :down, to: version))
  end

  defp repos do
    Application.fetch_env!(@app, :ecto_repos)
  end

  defp load_app do
    # Many platforms require SSL when connecting to the database
    Application.ensure_all_started(:ssl)
    Application.ensure_loaded(@app)
  end
end
