-- Probe: what does this level let a script show?
outN = 0
local function out(t)
  outN = outN + 1
  _G["out" .. outN] = t
end

local spawned = {}
local hurts = 0
local deaths = 0

function before_hurt(p, n)
  hurts = hurts + 1
  return false
end

function on_enemy_death(k, p)
  deaths = deaths + 1
  out("enemy death " .. k .. " by " .. (p or -1) .. " at " .. game.frame())
end

function on_start()
  out("level " .. game.level() .. " enemies " .. game.enemy_count() .. " platforms " .. game.platform_count() ..
      " pickups " .. game.pickup_count() .. " garibs " .. game.garib_count())
  local kinds = ""
  for k = 0, game.enemy_count() - 1 do
    local x, y, z, kind, alive = game.enemy(k)
    kinds = kinds .. " " .. (kind or -1)
  end
  out("enemy kinds:" .. kinds)
  game.enemy_speed("frozen")
end

local a = 0
function on_frame()
  local f = game.frame()
  if f == 120 and game.has_player(0) then
    local x, y, z = game.pos(0)
    out(string.format("p0 at %.1f %.1f %.1f ground %s", x, y, z, game.ground(x, y + 20, z) or -9999))
    local bx, by, bz = game.ball_pos(0)
    out(string.format("ball0 at %.1f %.1f %.1f", bx, by, bz))
    local s = ""
    for kind = 7, 58 do
      local k = game.spawn_enemy(kind, x + 300, y + 30, z + (kind - 30) * 20)
      if k then
        s = s .. " " .. kind .. "=" .. k
        spawned[#spawned + 1] = k
      end
    end
    out("spawnable enemies:" .. s)
    s = ""
    for kind = 0, 14 do
      if kind ~= 7 and kind ~= 9 and game.spawn_pickup(kind, x - 200, y + 20, z + kind * 20) then
        s = s .. " " .. kind
      end
    end
    out("spawnable pickups:" .. s .. " count " .. game.pickup_count())
    -- the level's extent: ground heights on a grid
    for dz = -600, 600, 200 do
      local row = ""
      for dx = -600, 600, 200 do
        local g = game.ground(x + dx, y + 200, z + dx * 0 + dz)
        row = row .. (g and string.format("%6.0f", g) or "   ---")
      end
      out("ground z" .. dz .. ":" .. row)
    end
  end
  -- From frame 200: move the first spawned enemy in a circle round player 0, and put player 1 on it at 300.
  if f >= 200 and spawned[1] and game.has_player(0) then
    local x, y, z = game.pos(0)
    a = a + 0.1
    local ok = game.move_enemy(spawned[1], x + 100 * math.cos(a), y + 10, z + 100 * math.sin(a))
    if f == 200 or f == 260 then
      local ex, ey, ez, kind, alive = game.enemy(spawned[1])
      out(string.format("f%d moved %s enemy at %.1f %.1f %.1f alive %s", f, ok and "y" or "n", ex or 0, ey or 0, ez or 0,
          alive and "y" or "n"))
    end
    if f >= 300 and f < 340 and game.has_player(1) then
      local ex, ey, ez = game.enemy(spawned[1])
      if ex then game.place(1, ex, ey, ez) end
    end
    if f == 340 then
      out("hurts stopped " .. hurts .. " deaths " .. deaths .. " health1 " .. (game.health(1) or -1))
    end
  end
  -- The ball's recall by a one-frame disguise.
  if f == 400 and game.has_player(0) then
    local x, y, z = game.pos(0)
    game.place(0, x + 150, y, z)
  end
  if f == 420 then
    local bx, by, bz = game.ball_pos(0)
    local x, y, z = game.pos(0)
    out(string.format("before recall: glove %.0f %.0f %.0f ball %.0f %.0f %.0f", x, y, z, bx, by, bz))
    out("disguise " .. (game.disguise(0, 0) and "y" or "n") .. " props " .. game.props())
  end
  if f == 421 then
    game.disguise(0)
  end
  if f == 425 or f == 440 then
    local bx, by, bz = game.ball_pos(0)
    local x, y, z = game.pos(0)
    out(string.format("f%d after recall: glove %.0f %.0f %.0f ball %.0f %.0f %.0f has %s", f, x, y, z, bx, by, bz,
        game.has_ball(0) and "y" or "n"))
  end
end
