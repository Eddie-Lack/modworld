-- bots 4 6000
-- The bots' run (tools/bots.sh): the bots build towers, and the towers beat waves.
outN, fails = 1, 0
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  if G.phase == "wait" then return end
  local gold = 0
  for p = 0, 3 do gold = gold + (players[p] and players[p].gold or 0) end
  trace = string.format("%s, wave %d, lives %d, towers %d, gold %d, builds %d", G.phase, G.wave, G.lives, #towers, gold,
    G.builds)
  out1 = string.format("wave %d, towers %d", G.wave, #towers)
  fails = (G.wave >= 5 and #towers >= 8) and 0 or 1
end
