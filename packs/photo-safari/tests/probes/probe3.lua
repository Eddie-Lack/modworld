local home, last, fish
function on_frame()
  local f = game.frame()
  if not game.has_player(0) then return end
  local x, y, z = game.pos(0)
  if f == 1 then game.first_person("steady") game.no_hurt(true) end
  if f == 150 then
    home = {x, y, z}
    last = {x, y + 80, z}
    fish = game.spawn_enemy(47, x + 90, y + 10, z)
    game.log("FISH " .. (fish or -1))
  end
  if not home then return end
  local dx, dy, dz = x - last[1], y - last[2], z - last[3]
  if (f >= 198 and f <= 215) or (f >= 298 and f <= 312) or f % 25 == 0 or (f >= 343 and f <= 352) then
    game.log(string.format("F %d d %.2f %.2f %.2f btn %x ground %s", f, dx, dy, dz, game.buttons(0) or 0, game.on_ground(0) and 1 or 0))
  end
  if f < 260 then
    last = {home[1], home[2] + 80, home[3]}
  else
    last = {home[1], home[2], home[3] - (f - 260) * 2}
  end
  game.place(0, last[1], last[2], last[3])
  if fish then
    local a = f * 0.05
    game.move_enemy(fish, home[1] + 90 * math.cos(a), home[2] + 10, home[3] + 90 * math.sin(a))
    if f % 25 == 0 then
      local ex, ey, ez = game.enemy(fish)
      game.log(string.format("FISHPOS %.0f %.0f %.0f want %.0f %.0f", ex or 0, ey or 0, ez or 0, home[1] + 90 * math.cos(a), home[3] + 90 * math.sin(a)))
    end
  end
end
