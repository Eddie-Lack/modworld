-- Ring shot, hole 1 alone. The hole's two rings stand over the fairway and the other holes' rings are out of sight.
-- A drive that meets the ball at its top flies low, through the first ring.
BOT_OPTIONS = {FORMAT = 3, HOLES = 1}
BOT_SPIN = true
local up, away, seen = 0, 0, false

function test_frame()
  if golf_phase == 2 and golf_strokes == 0 and up == 0 then
    for k = 0, game.platform_count() - 1 do
      local x, y, z, tag = game.platform(k)
      if tag and tag >= 150 and tag < 200 then
        if y > 0 then up = up + 1 else away = away + 1 end
      end
    end
  end
  if golf_phase == 8 and not seen then
    seen = true
    TEST_TEXT = "ring shot on hole 1: " .. up .. " rings stand, " .. away .. " are out of sight, the ball went through " ..
      RING_TEXTS .. ", and the hole took " .. golf_total(0) .. " strokes"
    TEST_OK = (up == 2 and away == 15 and RING_TEXTS >= 1 and golf_played == 1) and 1 or 0
  end
end
