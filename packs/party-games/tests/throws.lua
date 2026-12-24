
-- RING BASH with two players. Player 1 does a cartwheel before the round. Then the script throws both gloves alike.
party.pick, party.card, party.ready, party.result, party.final = 60, 20, 20, 30, 60
TEST_OPT = {[0] = 3, [4] = 1}
tCart, tTop0, tTop1 = 0, 0, 0
function on_action(p, name)
  if name == "cartwheel" then
    tCart = tCart | 1 << p
  end
end
function test_before(T)
  if T == 10 then
    game.place(0, CX - 40, GY, CZ)
    game.place(1, CX + 40, GY, CZ)
  elseif T == 20 then
    throw(0, -1, 0, 4)
    throw(1, 1, 0, 4)
  end
end
function test_after()
  if tT > 20 and tT <= 40 then
    tTop0 = math.max(tTop0, math.abs(V[0].x))
    tTop1 = math.max(tTop1, math.abs(V[1].x))
  end
end
