-- bots 4 6000
-- The bots' run (tools/bots.sh): rounds are played to their end, one arena after another.
outN, fails = 1, 0
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  local rounds, total = game.session(0), 0
  for p = 0, 3 do total = total + wins(p) end
  trace = string.format("level %d, %s, rounds %d, wins %d, blasts %d, outs %d, throws %d, kicks %d, items %d", level,
    sf_phase, rounds, total, sf_blasts, sf_outs, sf_throws, sf_kicks, sf_items)
  out1 = string.format("arenas played %d", game.session(5))
  fails = game.session(5) >= 3 and 0 or 1
end
