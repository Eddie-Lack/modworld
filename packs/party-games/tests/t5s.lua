TEST_GAME = 5
function test_before(f)
  testButtons = f % 12 == 0 and 0x8000 or 0
end