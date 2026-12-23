-- Probe: what a level holds, and what the glove's moves and a push do.
local logged = false
local last = {}
function on_action(p, name)
  local x, y, z = game.pos(p)
  game.log("F" .. game.frame() .. " ACTION p" .. p .. " " .. name .. " at " .. x // 1 .. " " .. y // 1 .. " " .. z // 1)
end
function on_death(p) game.log("F" .. game.frame() .. " DEATH p" .. p) end
function on_frame()
  local f = game.frame()
  if f == 60 and not logged then
    logged = true
    local x, y, z = game.pos(0)
    game.log("LEVEL " .. game.level() .. " start " .. x // 1 .. " " .. y // 1 .. " " .. z // 1)
    local bx, by, bz = game.ball_pos(0)
    game.log("ball " .. bx // 1 .. " " .. by // 1 .. " " .. bz // 1 .. " enemies " .. game.enemy_count() .. " plats " ..
      game.platform_count() .. " pickups " .. game.pickup_count() .. " garibs " .. game.garib_count())
    local ex, ey, ez = game.exit_pos()
    if ex then game.log("exit " .. ex // 1 .. " " .. ey // 1 .. " " .. ez // 1) end
    for k = 0, game.platform_count() - 1 do
      local px, py, pz, tag = game.platform(k)
      if px then game.log("plat " .. k .. ": " .. px // 1 .. " " .. py // 1 .. " " .. pz // 1 .. " tag " .. tag) end
    end
    local kinds = ""
    for _, k in ipairs({0, 1, 2, 3, 4, 5, 6, 8, 10, 13, 14}) do
      if game.spawn_pickup(k, x, y + 4000, z) then kinds = kinds .. k .. " " end
    end
    game.log("pickup kinds: " .. kinds)
    -- The ground on a grid round the start, 60 apart: a row of heights for each z.
    for gz = -10, 10 do
      local row = ""
      for gx = -10, 10 do
        local g = game.ground(x + gx * 60, y + 300, z + gz * 60)
        row = row .. (g and string.format("%5d", g // 1) or "    .")
      end
      game.log("G" .. string.format("%3d", gz) .. row)
    end
  end
  if PUSHAT and f >= PUSHAT and f < PUSHAT + 40 then
    if f == PUSHAT then game.push(0, PX, PY, PZ) end
    local x, y, z = game.pos(0)
    game.log("F" .. f .. " pos " .. string.format("%.1f %.1f %.1f", x, y, z) .. " ground " .. (game.on_ground(0) and 1 or 0))
  end
end
