-- bots 4 6000
-- The bots' run (tools/bots.sh): the bots do tricks, and combos are paid.
outN, fails = 1, 1
local bots_best, bots_runs, bots_was = 0, 0, "wait"
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  local sum = 0
  for p = 0, 3 do
    if P[p] then sum = sum + P[p].score end
  end
  if sum > bots_best then bots_best = sum end
  if L.phase == "results" and bots_was ~= "results" then bots_runs = bots_runs + 1 end
  bots_was = L.phase
  _ENV.trace = string.format("%s, scores %d", L.phase, sum)
  out1 = string.format("runs %d, tricks paid: %s", bots_runs, bots_best >= 1000 and "yes" or "no")
  fails = (bots_runs >= 1 and bots_best >= 1000) and 0 or 1
end
