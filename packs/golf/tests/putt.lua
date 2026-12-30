-- Hole 1, from a place on the green, 55 units from the cup. A full putt is far too hard: the ball rolls over the cup
-- and on, close to the ground, a little less far than the bar says (65 units past the cup), for the rim slows it. The
-- next putts have the right power and drop.
BOT_OPTIONS = {HOLES = 1}
BOT_POWER = 1
local cup = HOLES[1].cup
local top, past, strokesAfter, seen = 0, 0, 0, false

function test_frame()
  if golf_phase == 1 and golf_strokes == 0 then rest[0] = {cup[1], cup[2] + BALL, cup[3] + 55} end
  local x, y, z = game.ball_pos(0)
  if golf_phase == 5 and golf_strokes == 1 then top = max(top, y - cup[2] - BALL) end
  if golf_phase == 6 and golf_strokes == 1 and strokesAfter == 0 then
    past, strokesAfter = cup[3] - z, 1
  end
  if golf_phase == 8 and not seen then
    seen = true
    TEST_TEXT = string.format("putts: a hard one stopped %d units past the cup and rose %d, and the hole took %d strokes",
      past // 1, top // 1, golf_total(0))
    TEST_OK = (past > 10 and past < 65 and top < 5 and golf_total(0) >= 2 and golf_total(0) <= 4) and 1 or 0
  end
end
