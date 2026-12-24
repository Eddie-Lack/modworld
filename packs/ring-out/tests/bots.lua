-- bots 4 6000
-- The bots' run (tools/bots.sh): the bots hit each other out of the ring.
outN, fails = 1, 1
local bots_kos, bots_on_frame = 0, on_frame
function on_frame()
  bots_on_frame()
  local kos, falls = 0, 0
  for p = 0, 3 do
    local f = S.fighters[p]
    if f then kos, falls = kos + f.kos, falls + f.falls end
  end
  if kos > bots_kos then bots_kos = kos end
  if bots_kos > game.session(15) then game.add_session(15, bots_kos - game.session(15)) end
  _ENV.trace = string.format("level %d, %s, kos %d, falls %d", game.level(), S.phase, kos, falls)
  out1 = string.format("kos in a match: %s", game.session(15) >= 3 and "3 or more" or "fewer than 3")
  fails = game.session(15) >= 3 and 0 or 1
end
