
-- Rounds that end without one winner. The option ONLY GAME follows the round.
party.pick, party.card, party.ready, party.result, party.final = 10, 20, 20, 30, 60
local TEST_GAMES = {4, 1, 1, 12, 11, 4}
TEST_OPT = {[0] = 6, [4] = function()
  return TEST_GAMES[round] or 0
end}
function test_before(T)
  -- Round 2, RING BASH: every glove leaves the ring in the same frame.
  if round == 2 and T == 40 then
    for p = 0, 2 do
      game.place(p, CX + 400, GY, CZ + p * 50)
    end
  end
end
