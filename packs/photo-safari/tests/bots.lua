-- bots 4 6000
-- The bots' run (tools/bots.sh): the bots ride and fill the album.
outN, fails = 1, 1
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  local total, kinds = albumTotals()
  local left = 0
  for p = 0, 3 do left = left + (players[p] and players[p].film or 0) end
  _ENV.trace = string.format("level %d, %s, album %d of %d kinds, film %d", game.level(), mode, total, kinds, left)
  out1 = string.format("level %d, album %d of %d kinds", game.level(), total, kinds)
  fails = kinds >= 2 and 0 or 1
end
