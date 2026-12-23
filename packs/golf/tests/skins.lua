-- Skins, 3 holes, 3 players with different timing. A tied hole's skin goes on to the next hole.
BOT_OPTIONS = {FORMAT = 2, HOLES = 3}
BOT_LATE = {[1] = 2, [2] = -4}
local seen = false

function test_frame()
  read_card(3)
  if golf_phase == 8 and not seen then
    seen = true
    local want, pot = {[0] = 0, 0, 0}, 1
    for i = 1, #HOLE_STROKES do
      local h = HOLE_STROKES[i]
      local low, who, n = 999, -1, 0
      for p = 0, 2 do
        if h[p] < low then low, who, n = h[p], p, 1 elseif h[p] == low then n = n + 1 end
      end
      if n == 1 then
        want[who] = want[who] + pot
        pot = 1
      else
        pot = pot + 1
      end
    end
    TEST_TEXT = "skins: " .. #HOLE_STROKES .. " holes played, skins " .. golf_points(0) .. ", " .. golf_points(1) ..
      " and " .. golf_points(2) .. ", by the strokes " .. want[0] .. ", " .. want[1] .. " and " .. want[2]
    TEST_OK = (#HOLE_STROKES == 3 and golf_points(0) == want[0] and golf_points(1) == want[1] and
      golf_points(2) == want[2]) and 1 or 0
  end
end
