-- Probe: what a level holds for a tower defense. The level's enemies and kinds, the kinds spawn_enemy takes, the
-- pick-up kinds spawn_pickup takes, the props, and the first player's place.
tdFail = 0
tdOut1, tdOut2, tdOut3, tdOut4, tdOut5 = "", "", "", "", ""
function on_frame()
  if game.frame() ~= 100 or not game.has_player(0) then
    return
  end
  local x, y, z = game.pos(0)
  local own = game.enemy_count()
  local kinds, seen = "", {}
  for k = 0, own - 1 do
    local _, _, _, kind, alive = game.enemy(k)
    if kind and not seen[kind] then
      seen[kind] = true
      kinds = kinds .. kind .. (alive and "" or "z") .. " "
    end
  end
  tdOut1 = "level " .. game.level() .. " own " .. own .. " kinds " .. kinds
  local took = ""
  for kind = 0, 58 do
    local k = game.spawn_enemy(kind, x + 60, y + 20, z + 60)
    if k then
      took = took .. kind .. " "
      game.remove_enemy(k)
    end
  end
  tdOut2 = "spawn kinds " .. took .. " count now " .. game.enemy_count()
  local picks = ""
  local before = game.pickup_count()
  for kind = 0, 14 do
    if game.spawn_pickup(kind, x - 60, y + 10, z - 60) then
      picks = picks .. kind .. " "
    end
  end
  tdOut3 = "pickups own " .. before .. " kinds " .. picks .. " props " .. game.props()
  local names = ""
  for k = 0, game.props() - 1 do
    names = names .. (game.prop_name(k) or "?") .. " "
  end
  tdOut4 = string.sub(names, 1, 120)
  local g = game.ground(x, y + 50, z)
  tdOut5 = "pos " .. x // 1 .. " " .. y // 1 .. " " .. z // 1 .. " ground " .. (g and g // 1 or "none") .. " platforms " .. game.platform_count() .. " garibs " .. game.garib_count()
end
