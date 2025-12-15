defmodule DinoHopWeb.PageController do
  use DinoHopWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
