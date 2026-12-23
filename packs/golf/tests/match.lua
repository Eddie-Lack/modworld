-- Match play, 3 holes, 2 players. Player 2's third press is 4 frames late. A hole goes to the lower score alone.
BOT_OPTIONS = {FORMAT = 1, HOLES = 3}
BOT_LATE = {[1] = 4}
local seen = false

function test_frame()
  read_card(2)
  if golf_phase == 8 and not seen then
    seen = true
    local want = {[0] = 0, 0}
    for i = 1, #HOLE_STROKES do
      local h = HOLE_STROKES[i]
      if h[0] < h[1] then want[0] = want[0] + 1 end
      if h[1] < h[0] then want[1] = want[1] + 1 end
    end
    TEST_TEXT = "match play: " .. #HOLE_STROKES .. " holes played, holes won " .. golf_points(0) .. " and " ..
      golf_points(1) .. ", by the strokes " .. want[0] .. " and " .. want[1]
    TEST_OK = (#HOLE_STROKES >= 2 and #HOLE_STROKES <= 3 and golf_points(0) == want[0] and
      golf_points(1) == want[1]) and 1 or 0
  end
end
