TEST_ROUNDS = 9
party.card, party.ready, party.result, party.final = 30, 20, 30, 60
function test_before(f)
  if f % 200 == 0 then game.log("f " .. f .. " pickups " .. game.pickup_count()) end
end
