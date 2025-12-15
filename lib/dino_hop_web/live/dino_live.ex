defmodule DinoHopWeb.DinoLive do
  use DinoHopWeb, :live_view

  @tick_ms 60

  @lane_width 900
  @lane_height 220
  @ground_y 18

  @dino_x 80
  @dino_w 40
  @dino_h 40

  @obs_w 28
  @obs_h 32

  @gravity 1.2
  @jump_vy 14.0

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      :timer.send_interval(@tick_ms, self(), :tick)
    end

    {:ok,
     socket
     |> assign(:lane_width, @lane_width)
     |> assign(:lane_height, @lane_height)
     |> assign(:ground_y, @ground_y)
     |> assign(:dino_x, @dino_x)
     |> assign(:dino_w, @dino_w)
     |> assign(:dino_h, @dino_h)
     |> assign(:obs_w, @obs_w)
     |> assign(:obs_h, @obs_h)
     |> assign(:game, new_game())}
  end

  defp new_game do
    %{
      mode: :running,      # :running | :paused | :game_over
      score: 0,
      speed: 6.0,
      dino_y: 0.0,
      dino_vy: 0.0,
      obstacles: []        # [%{x: float()}]
    }
  end

  @impl true
  def handle_info(:tick, %{assigns: %{game: %{mode: :running} = game}} = socket) do
    game =
      game
      |> step_obstacles()
      |> maybe_spawn()
      |> step_jump()
      |> step_score_and_speed()
      |> check_collision()

    {:noreply, assign(socket, :game, game)}
  end

  def handle_info(:tick, socket), do: {:noreply, socket}

  @impl true
  def handle_event("keydown", params, socket) do
    key =
      params
      |> Map.get("key", "")
      |> to_string()
      |> String.downcase()

    game = socket.assigns.game

    game =
      cond do
        key in [" ", "space", "spacebar"] -> jump(game)
        key == "p" -> toggle_pause(game)
        key == "r" -> new_game()
        true -> game
      end

    {:noreply, assign(socket, :game, game)}
  end

  defp toggle_pause(%{mode: :running} = g), do: %{g | mode: :paused}
  defp toggle_pause(%{mode: :paused} = g), do: %{g | mode: :running}
  defp toggle_pause(g), do: g

  defp jump(%{mode: :running, dino_y: y} = g) when y <= 0.0 do
    %{g | dino_vy: @jump_vy}
  end

  defp jump(g), do: g

  defp step_obstacles(g) do
    moved =
      g.obstacles
      |> Enum.map(fn o -> %{o | x: o.x - g.speed} end)
      |> Enum.filter(fn o -> o.x > -@obs_w end)

    %{g | obstacles: moved}
  end

  defp maybe_spawn(g) do
    spawn_chance = min(0.10 + (g.speed / 200.0), 0.22)
    roll = :rand.uniform()

    if roll < spawn_chance and spawn_gap_ok?(g) do
      obs = %{x: @lane_width}
      %{g | obstacles: g.obstacles ++ [obs]}
    else
      g
    end
  end

  defp spawn_gap_ok?(g) do
    case List.last(g.obstacles) do
      nil -> true
      %{x: x} -> x < @lane_width - 180
    end
  end

  defp step_jump(g) do
    y = g.dino_y
    vy = g.dino_vy

    if y > 0.0 or vy > 0.0 do
      vy2 = vy - @gravity
      y2 = max(0.0, y + vy2)
      vy2 = if y2 <= 0.0, do: 0.0, else: vy2
      %{g | dino_y: y2, dino_vy: vy2}
    else
      g
    end
  end

  defp step_score_and_speed(g) do
    score2 = g.score + 1
    speed2 = min(12.0, 6.0 + score2 / 600.0)
    %{g | score: score2, speed: speed2}
  end

  defp check_collision(g) do
    dino_left = @dino_x
    dino_right = @dino_x + @dino_w
    on_ground = g.dino_y <= 0.0

    hit =
      on_ground and
        Enum.any?(g.obstacles, fn o ->
          obs_left = o.x
          obs_right = o.x + @obs_w
          overlap?(dino_left, dino_right, obs_left, obs_right)
        end)

    if hit, do: %{g | mode: :game_over}, else: g
  end

  defp overlap?(a1, a2, b1, b2), do: a1 < b2 and b1 < a2

  @impl true
  def render(assigns) do
    ~H"""
    <div id="game"
         tabindex="0"
         phx-hook="FocusGame"
         phx-window-keydown="keydown"
         class="dino-wrap">

      <div class="hud">
        <div>Score: <%= @game.score %></div>
        <div>Speed: <%= Float.round(@game.speed, 2) %></div>
        <div>Mode: <%= @game.mode %></div>
      </div>

      <div class="lane" style={"width: #{@lane_width}px; height: #{@lane_height}px;"}>
        <div class="ground"></div>

        <div class={"dino #{if @game.mode == :game_over, do: "dead", else: ""}"}
             style={"left: #{@dino_x}px; bottom: #{@ground_y + 2 + @game.dino_y}px; width: #{@dino_w}px; height: #{@dino_h}px;"}>
        </div>

        <%= for o <- @game.obstacles do %>
          <div class="obs"
               style={"left: #{o.x}px; bottom: #{@ground_y + 2}px; width: #{@obs_w}px; height: #{@obs_h}px;"}>
          </div>
        <% end %>

        <%= if @game.mode == :paused do %>
          <div class="overlay">Paused (press P)</div>
        <% end %>

        <%= if @game.mode == :game_over do %>
          <div class="overlay">Game Over (press R)</div>
        <% end %>
      </div>

      <div class="help">
        Space: jump | P: pause | R: restart
      </div>
    </div>
    """
  end
end
