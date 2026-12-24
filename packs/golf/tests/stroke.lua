-- Stroke play, 3 holes, 2 players. Player 2's third press is 3 frames late. The rings stay out of sight. Before each
-- scorecard, the board counts the hole that both players have just finished.
BOT_OPTIONS = {HOLES = 3}
BOT_LATE = {[1] = 3}
local ringsUp, seen, final = 0, false, 0
local shown, right, holes = {}, 0, 0

local realBoard = game.board
game.board = function(line, text)
  if golf_phase < 7 and string.sub(text, 1, 1) == "{" then
    shown[tonumber(string.sub(text, 2, 2))] = tonumber(string.sub(text, 6)) or 0
  end
  realBoard(line, text)
end

function test_frame()
  if golf_phase == 2 then
    for k = 0, game.platform_count() - 1 do
      local x, y, z, tag = game.platform(k)
      if tag and tag >= 150 and tag < 200 and y > -100 then ringsUp = ringsUp + 1 end
    end
  end
  if golf_phase == 7 and golf_played > holes then
    holes = golf_played
    local par = 0
    for i = 1, holes do par = par + HOLES[i].par end
    for p = 0, 1 do
      if shown[p] == golf_total(p) - par then right = right + 1 end
    end
  end
  -- The result's text comes a frame after the round ends.
  if golf_phase == 8 then final = final + 1 end
  if final == 3 and not seen then
    seen = true
    local a, b = golf_total(0), golf_total(1)
    local won = false
    for text, n in pairs(SHOWN) do
      if a < b and string.find(text, "P1 WINS", 1, true) then won = true end
      if b < a and string.find(text, "P2 WINS", 1, true) then won = true end
      if a == b and string.find(text, "TIE", 1, true) then won = true end
    end
    TEST_TEXT = "stroke play over 3 holes: player 1 took " .. a .. " strokes and player 2 " .. b ..
      ", the right result was shown: " .. (won and "yes" or "no") .. ", rings in sight: " .. ringsUp ..
      ", right counts on the board: " .. right .. " of 6"
    TEST_OK = (golf_played == 3 and a >= 3 and a <= 39 and b >= 3 and b <= 39 and won and ringsUp == 0 and right == 6) and 1 or 0
  end
end
