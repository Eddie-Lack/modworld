TEST_GAME, TEST_FAKES = 4, 1
function test_before(f)
  fake[1].y = 13
  if f >= 500 then fake[1].y = 13 else fake[1].y = 40 end
end