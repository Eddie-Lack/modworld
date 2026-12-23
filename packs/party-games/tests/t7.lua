TEST_GAME, TEST_FAKES = 7, 1
function test_before(f)
  if f == 250 then fake[1].x, fake[1].z = 400, 1300 end
end