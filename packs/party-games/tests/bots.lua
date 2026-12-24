-- bots 4 12000
-- The bots' run (tools/bots.sh): the bots play rounds, and rounds have winners.
outN, fails = 1, 1
local bots_rounds, bots_wins, bots_games, bots_was = 0, 0, {}, "wait"
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  if phase == "result" and bots_was ~= "result" then
    bots_rounds = bots_rounds + 1
    bots_games[mgNumber] = true
    if #winners > 0 then bots_wins = bots_wins + 1 end
  end
  bots_was = phase
  local kinds = 0
  for n = 1, 12 do
    if bots_games[n] then kinds = kinds + 1 end
  end
  _ENV.trace = string.format("%s, round %d, game %d, in %d, winners %d", phase, round, mgNumber, #alive_list(), #winners)
  out1 = string.format("rounds %d, with winners %d, minigames %d", bots_rounds, bots_wins, kinds)
  fails = (bots_rounds >= 9 and bots_wins >= 5) and 0 or 1
end
