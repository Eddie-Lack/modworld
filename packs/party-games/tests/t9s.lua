TEST_GAME = 9
local got = 0
function test_before(f)
  if f == 100 then game.log("pickups " .. game.pickup_count()) end
  if got == 0 and string.find(testHud, "[POTION]", 1, true) then
    game.place(0, -800, 13, 1300)
    got = f
    game.log("f " .. f .. " at the potion")
  end
  if got > 0 and f >= got + 20 and f % 15 == 0 then
    for k = 0, 1 do
      local hx, hy, hz = game.hunter_pos(k)
      if hx then game.place(0, hx + 30, 13, hz) break end
    end
  end
end
