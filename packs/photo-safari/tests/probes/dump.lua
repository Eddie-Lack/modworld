function on_frame()
  if game.frame() ~= 100 or not game.has_player(0) then return end
  local x, y, z = game.pos(0)
  game.log(string.format("D LEVEL %d start %.0f %.0f %.0f garibs %d platforms %d", game.level(), x, y, z, game.garib_count(), game.platform_count()))
  for k = 0, game.enemy_count() - 1 do
    local ex, ey, ez, kind, alive = game.enemy(k)
    if ex then game.log(string.format("D E %d %.0f %.0f %.0f kind %d %s", k, ex, ey, ez, kind, alive and "alive" or "no")) end
  end
  for k = 0, game.garib_count() - 1 do
    local gx, gy, gz = game.garib(k)
    if gx then game.log(string.format("D G %d %.0f %.0f %.0f", k, gx, gy, gz)) end
  end
  local ex, ey, ez = game.exit_pos()
  if ex then game.log(string.format("D X %.0f %.0f %.0f", ex, ey, ez)) end
end
