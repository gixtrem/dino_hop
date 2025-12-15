defmodule DinoHopWeb.ErrorJSONTest do
  use DinoHopWeb.ConnCase, async: true

  test "renders 404" do
    assert DinoHopWeb.ErrorJSON.render("404.json", %{}) == %{errors: %{detail: "Not Found"}}
  end

  test "renders 500" do
    assert DinoHopWeb.ErrorJSON.render("500.json", %{}) ==
             %{errors: %{detail: "Internal Server Error"}}
  end
end
