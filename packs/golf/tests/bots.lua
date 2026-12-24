-- bots 4 9000
-- The bots' run (tools/bots.sh): the bots play holes to the cup.
outN, fails = 1, 1
local bots_cups, bots_done = 0, {}
local bots_on_frame = on_frame
function on_frame()
  bots_on_frame()
  if game.level() ~= LEVEL then return end
  for p = 0, 3 do
    if done[p] == 1 and bots_done[p] ~= 1 then bots_cups = bots_cups + 1 end
    bots_done[p] = done[p]
  end
  _ENV.trace = string.format("phase %d, hole %d, turn %d, strokes %d, cups %d", phase, played + 1, turn,
    turn >= 0 and strokes[turn] or 0, bots_cups)
  out1 = string.format("holes %d, cups %d", played, bots_cups)
  fails = (played >= 1 and bots_cups >= 2) and 0 or 1
end
