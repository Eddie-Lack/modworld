-- The players of the tests. run.sh puts a test's lines, then these lines, after the pack's script. Every player
-- presses A by the bar alone: the second press where the power reaches the place the shot is aimed at, the third on
-- the line. A test may set:
--   BOT_OPTIONS  the host's options by name
--   BOT_LATE     by player: how many frames late the third press comes
--   BOT_POWER    the power of a player's shots while their strokes on the hole are under BOT_POWER_SHOTS
--   BOT_SPIN     true: every shot meets the ball at its top
--   BOT_IDLE     true: nobody presses on a hole's first shot
--   test_frame   a function that runs after each frame
-- SHOWN counts the texts player 0 saw, and RING_TEXTS the rings a ball went through.
BOT_OPTIONS = BOT_OPTIONS or {}
BOT_LATE = BOT_LATE or {}
SHOWN, RING_TEXTS = {}, 0
TEST_OK, TEST_TEXT = 0, "the test did not finish"
local held, stickY = {}, {}
local wait = 0
local lastPhase = -1

local realOption = game.option
game.option = function(k, name, first, ...)
  realOption(k, name, first, ...)
  if BOT_OPTIONS[name] ~= nil then return BOT_OPTIONS[name] end
  return first
end

local realShow = game.show
game.show = function(p, text, frames)
  if p == 0 and text ~= "" then SHOWN[text] = (SHOWN[text] or 0) + 1 end
  realShow(p, text, frames)
end

local realBallText = game.ball_text
game.ball_text = function(p, text, frames)
  if text == "RING" then RING_TEXTS = RING_TEXTS + 1 end
  realBallText(p, text, frames)
end

game.buttons = function(p)
  return held[p] or 0
end

game.stick = function(p)
  return 0, stickY[p] or 0
end

local frame = on_frame
function on_frame()
  for p = 0, 15 do held[p], stickY[p] = 0, 0 end
  if golf_phase ~= lastPhase then
    lastPhase, wait = golf_phase, 0
  end
  wait = wait + 1
  local p = golf_turn
  if p >= 0 and not (BOT_IDLE and golf_strokes == 0) then
    if golf_phase == 2 and BOT_SPIN and wait >= 2 and wait <= 4 then
      -- Z and the stick up: the club meets the ball at its top.
      held[p], stickY[p] = 0x2000, 80
    elseif golf_phase == 2 and wait == 8 then
      held[p] = 0x8000
    elseif golf_phase == 3 then
      local need = golf_need
      if BOT_POWER and golf_strokes < (BOT_POWER_SHOTS or 1) then need = BOT_POWER end
      if need > 1 then need = 1 end
      if golf_meter == 1 and golf_bar + 1 / 26 >= need then
        held[p] = 0x8000
      elseif golf_meter == 2 and golf_bar * 26 <= 1.5 - (BOT_LATE[p] or 0) then
        held[p] = 0x8000
      end
    end
  end
  frame()
  if test_frame then test_frame() end
end
