TEST_GAME, TEST_FAKES = 2, 2
local seen, calls = false, 0
function test_before(f)
  testButtons, fake[1].b = 0, 0
  local red, blue = string.find(testHud, "[RED]", 1, true), string.find(testHud, "[BLUE]", 1, true)
  if red or blue then
    if not seen then
      seen, calls = true, calls + 1
      testButtons = red and 0x8000 or 0x4000
      fake[1].b = calls < 4 and testButtons or (red and 0x4000 or 0x8000)
    end
  else
    seen = false
  end
end