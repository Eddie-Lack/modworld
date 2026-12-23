TEST_GAME, TEST_FAKES = 5, 2
local lastTurn = ""
function test_before(f)
  testButtons, fake[1].b, fake[2].b = 0, 0, 0
  if f % 12 == 0 then
    testButtons, fake[1].b, fake[2].b = 0x8000, 0x4000, 0x8000
  end
end