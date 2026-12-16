defmodule SchoolMs.Repo.Migrations.AddObanJobsTable do
  use Ecto.Migration

  def up, do: Oban.Migration.up()

  # Drops the Oban tables entirely; jobs in flight are lost.
  def down, do: Oban.Migration.down(version: 1)
end
