-- The shot clock at 30 seconds, hole 2 alone, 2 players. Nobody presses on the first shot. The clock plays it.
BOT_OPTIONS = {["SHOT TIME"] = 1, ["FIRST HOLE"] = 2, HOLES = 1}
BOT_IDLE = true
local aimFrom, shotAt, seen = 0, 0, false

function test_frame()
  if golf_phase == 2 and golf_strokes == 0 and aimFrom == 0 then aimFrom = game.frame() end
  if golf_strokes >= 1 and shotAt == 0 then shotAt = game.frame() end
  if golf_phase == 8 and not seen then
    seen = true
    TEST_TEXT = "the shot clock: the first shot went " .. (shotAt - aimFrom) .. " frames after the turn began, with no press"
    TEST_OK = (shotAt - aimFrom == 600 and golf_played == 1) and 1 or 0
  end
end
