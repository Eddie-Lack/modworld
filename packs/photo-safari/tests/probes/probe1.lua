local home = nil
local lx, ly, lz
function on_start()
  game.first_person("steady")
  game.no_hurt(true)
  game.log("LEVEL " .. game.level() .. " enemies " .. game.enemy_count() .. " garibs " .. game.garib_count() .. " platforms " .. game.platform_count() .. " pickups " .. game.pickup_count())
  for k = 0, game.enemy_count() - 1 do
    local x, y, z, kind, alive = game.enemy(k)
    if x then game.log(string.format("ENEMY %d %.0f %.0f %.0f kind %d %s", k, x, y, z, kind, alive and "alive" or "no")) end
  end
  for k = 0, game.garib_count() - 1 do
    local x, y, z, can = game.garib(k)
    if x then game.log(string.format("GARIB %d %.0f %.0f %.0f", k, x, y, z)) end
  end
  local ex, ey, ez = game.exit_pos()
  if ex then game.log(string.format("EXIT %.0f %.0f %.0f", ex, ey, ez)) end
end
function on_frame()
  local f = game.frame()
  if not game.has_player(0) then return end
  local x, y, z = game.pos(0)
  if f == 150 then
    home = {x, y, z}
    game.log(string.format("HOME %.1f %.1f %.1f ground %s", x, y, z, game.ground(x, y + 50, z) or -9999))
  end
  if home and f > 150 then
    local dx, dy, dz = x - home[1], y - home[2], z - home[3]
    if f % 5 == 0 or dx * dx + dz * dz > 0.01 then
      game.log(string.format("F %d d %.2f %.2f %.2f btn %x onground %s", f, dx, dy, dz, game.buttons(0) or 0, game.on_ground(0) and 1 or 0))
    end
    game.place(0, home[1], home[2], home[3])
  end
end
