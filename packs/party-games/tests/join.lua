
-- Players who join late and players who leave. The option ONLY GAME follows the round.
party.pick, party.card, party.ready, party.result, party.final = 10, 20, 20, 30, 60
local TEST_GAMES = {5, 11, 10, 12, 10, 1}
TEST_OPT = {[0] = 6, [4] = function()
  return TEST_GAMES[round] or 0
end}
