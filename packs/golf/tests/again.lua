-- A round of one hole, then the next round. The new round's card starts empty.
BOT_OPTIONS = {HOLES = 1}
local first, seen = 0, false

function test_frame()
  if golf_phase == 7 and first == 0 then first = golf_total(0) end
  if golf_phase == 2 and first > 0 and not seen then
    seen = true
    local full = 0
    for p, row in pairs(card) do
      full = full + #row
    end
    TEST_TEXT = "a second round: the first took " .. first .. " strokes, holes on the new card: " .. full
    TEST_OK = (golf_played == 0 and full == 0) and 1 or 0
  end
end
