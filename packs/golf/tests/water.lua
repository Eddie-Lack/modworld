-- Hole 5, the island green, alone. The first shot has half its power and falls in the sea: one stroke more, and the
-- next shot is from the tee again. The ball stays at the water's top while the text shows.
BOT_OPTIONS = {["FIRST HOLE"] = 5, HOLES = 1}
BOT_POWER = 0.5
local seen, lieAfter, strokesAfter, low = false, 0, 0, 99

function test_frame()
  if golf_phase == 6 and golf_strokes == 2 and phaseTime > 1 and strokesAfter == 0 then
    local x, y = game.ball_pos(0)
    low = min(low, y)
  end
  if golf_phase == 2 and golf_strokes > 0 and strokesAfter == 0 then
    lieAfter, strokesAfter = golf_lie, golf_strokes
  end
  if golf_phase == 8 and not seen then
    seen = true
    local wet = SHOWN["WATER  +1"] or 0
    TEST_TEXT = "the sea on hole 5: the water text came " .. wet .. " time, the next shot was shot " ..
      (strokesAfter + 1) .. " from lie " .. lieAfter .. ", and the hole took " .. golf_total(0) .. " strokes, the ball's lowest place in the water " .. low // 1
    TEST_OK = (wet == 1 and low > 0 and low < 10 and strokesAfter == 2 and lieAfter == 1 and golf_total(0) >= 4 and golf_played == 1) and 1 or 0
  end
end
