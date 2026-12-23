TEST_GAME, TEST_FAKES = 3, 1
local names = {"BLUE", "YELLOW", "RED", "GREEN", "BLACK"}
function test_before(f)
  for i, n in ipairs(names) do
    if string.find(testHud, "[" .. n .. "]", 1, true) then
      local a = (i - 1) * 6.2831853 / 5
      game.place(0, 800 + 150 * math.cos(a), 13, 1300 + 150 * math.sin(a))
    end
  end
end