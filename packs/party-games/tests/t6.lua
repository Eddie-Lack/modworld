TEST_GAME, TEST_FAKES = 6, 1
function test_before(f)
  if f < 222 then return end
  if string.find(testHud, "[GO]", 1, true) then fake[1].z = fake[1].z + 5 end
  local x, y, z = game.pos(0)
  if f % 2 == 0 then game.place(0, x, y, z + 6) end
end