-- bots 4 6000
-- The bots' run (tools/bots.sh): the bots find flicks and knock each other out.
outN, fails = 1, 1
local bots_kos, bots_flicks = 0, 0
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  local kos, flicks = 0, 0
  for p = 0, 15 do
    if here[p] and S[p] then
      kos = kos + S[p].kos
      if S[p].flick > 0 then flicks = flicks + 1 end
    end
  end
  if kos > bots_kos then bots_kos = kos end
  if flicks > bots_flicks then bots_flicks = flicks end
  _ENV.trace = string.format("%s, kos %d, with a flick %d, pads %d", phase, kos, flicks, #pads)
  out1 = string.format("kos %d, with a flick %d", bots_kos, bots_flicks)
  fails = (bots_kos >= 3 and bots_flicks >= 2) and 0 or 1
end
