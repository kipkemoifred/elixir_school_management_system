defmodule SchoolMsWeb.ErrorJSONTest do
  use SchoolMsWeb.ConnCase, async: true

  test "renders 404" do
    assert SchoolMsWeb.ErrorJSON.render("404.json", %{}) == %{errors: %{detail: "Not Found"}}
  end

  test "renders 500" do
    assert SchoolMsWeb.ErrorJSON.render("500.json", %{}) ==
             %{errors: %{detail: "Internal Server Error"}}
  end
end
