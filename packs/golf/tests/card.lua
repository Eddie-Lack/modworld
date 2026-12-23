-- Shared by the match and skins tests: the strokes of each hole, read when its scorecard comes up.
local before, cardSeen = {}, -1
HOLE_STROKES = {}
local function read_card(n)
  if golf_phase == 7 and cardSeen ~= golf_played then
    cardSeen = golf_played
    local row = {}
    for p = 0, n - 1 do
      row[p] = golf_total(p) - (before[p] or 0)
      before[p] = golf_total(p)
    end
    HOLE_STROKES[#HOLE_STROKES + 1] = row
  end
end
