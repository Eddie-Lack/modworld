TEST_GAME, TEST_FAKES = 1, 2
function test_before(f)
  if f == 260 then fake[2].x, fake[2].z = 400, 1300 end
  if f == 300 then
    local x, y, z = game.pos(0)
    fake[1].x, fake[1].z = x + 20, z
  end
  if f == 303 then game.log("pushes real " .. (testPushes or 0) .. " fake " .. fake[1].pushes) end
  if f == 340 then fake[1].x, fake[1].z = -400, 1300 end
end