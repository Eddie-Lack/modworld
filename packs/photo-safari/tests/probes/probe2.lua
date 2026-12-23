local home
local spawned = {}
function on_frame()
  local f = game.frame()
  if not game.has_player(0) then return end
  local x, y, z = game.pos(0)
  if f == 1 then game.first_person("steady") game.no_hurt(true) end
  if f == 150 then
    home = {x, y, z}
    local kinds = {10, 11, 12, 47, 10, 11, 12, 47}
    for i = 1, 8 do
      local a = (i - 1) * 6.2831853 / 8
      local ex, ez = x + 110 * math.sin(a), z + 110 * math.cos(a)
      local g = game.ground(ex, y + 60, ez)
      local k = game.spawn_enemy(kinds[i], ex, (g or y) + 5, ez)
      game.log(string.format("SPAWN kind %d at angle %d ground %s -> %s", kinds[i], i - 1, g or -999, k or -1))
      spawned[i] = k
    end
    for kind = 0, 14 do
      local a = kind * 6.2831853 / 15
      local ok = game.spawn_pickup(kind, x + 60 * math.sin(a), y + 10, z + 60 * math.cos(a))
      game.log("PICKUP kind " .. kind .. " " .. (ok and "yes" or "no") .. " count " .. game.pickup_count())
    end
    game.hud_box(-1, 160, 120, 100, 70, 0x000000, 60)
    game.hud_text(-1, 160, 120, "+", 0xFFFFFF, 1)
    game.hud_text(-1, 160, 80, "FILM 24", 0xFFD040, 1)
    game.hunter(0, 1, x + 200, y, z, 1200)
  end
  if home then
    if f % 20 == 0 then
      for i = 1, 8 do
        if spawned[i] then
          local ex, ey, ez, kind, alive = game.enemy(spawned[i])
          if ex then game.log(string.format("E%d %.0f %.0f %.0f %s", i, ex, ey, ez, alive and "alive" or "no")) end
        end
      end
    end
    if f == 300 then
      game.log("REMOVE " .. (game.remove_pickup(game.pickup_count() - 1) and "yes" or "no") .. " count " .. game.pickup_count())
      game.log("SPAWN AGAIN " .. (game.spawn_pickup(8, home[1], home[2] + 30, home[3] + 40) and "yes" or "no") .. " count " .. game.pickup_count())
    end
    game.place(0, home[1], home[2], home[3])
  end
end
