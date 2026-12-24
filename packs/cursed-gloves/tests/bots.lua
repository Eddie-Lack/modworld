-- bots 4 12000
-- The bots' run (tools/bots.sh): the bots play rounds to their end, and gloves go out by slaps.
outN, fails = 1, 1
local bots_rounds, bots_outs, bots_was = 0, 0, "wait"
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  if phase == "end" and bots_was ~= "end" then
    bots_rounds = bots_rounds + 1
    for p = 0, 15 do
      if role[p] and not alive[p] and doer[p] then bots_outs = bots_outs + 1 end
    end
  end
  bots_was = phase
  _ENV.trace = string.format("%s, round %d, cursed %d, true %d", phase, round, count_alive(1), count_alive(2))
  out1 = string.format("rounds %d, outs %d", bots_rounds, bots_outs)
  fails = (bots_rounds >= 2 and bots_outs >= 1) and 0 or 1
end
