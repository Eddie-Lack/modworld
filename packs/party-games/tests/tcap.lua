TEST_GAME = 2
function test_after(f)
  if f >= 60 and f < 180 and f % 10 == 0 then
    local ok, n = 0, 0
    for i = 1, 40 do
      n = n + 1
      if game.spawn_pickup(14, -400 + i * 20, 12, 1500, 120) then ok = ok + 1 end
    end
    local count = game.pickup_count()
    for k = count - 1, 0, -1 do game.remove_pickup(k) end
    game.log("f " .. f .. " spawned " .. ok .. "/" .. n .. " count " .. count)
  end
end