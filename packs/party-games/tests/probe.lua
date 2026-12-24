
-- The tests' shared lines. They come after the script's text, so they see its local variables. They copy what the
-- test reads into global variables, and let a test answer for an option.
local TEST_PHASES = {wait = 0, pick = 1, card = 2, ready = 3, play = 4, result = 5, final = 6}
local function test_mask(list)
  local m = 0
  for _, p in ipairs(list) do
    if p >= 0 then
      m = m | (1 << p)
    end
  end
  return m
end
local testOption = game.option
game.option = function(n, ...)
  local v = TEST_OPT and TEST_OPT[n]
  if type(v) == "function" then
    return v()
  end
  return v or testOption(n, ...)
end
tBig, tMaxIn, tNoGround, tRounds, tMatches = 0, 0, 0, 0, 0
local testFrame, testWas = on_frame, "wait"
function on_frame()
  if test_before then
    test_before(phase == "play" and game.frame() - playAt or -1)
  end
  testFrame()
  tPhase, tGame, tRound, tSolo = TEST_PHASES[phase], mgNumber, round, solo and 1 or 0
  tAlive, tWin, tIn = test_mask(alive_list()), test_mask(winners), test_mask(inp)
  tT = phase == "play" and f - playAt or -1
  tCue, tInfo, tTitle = hud.cue or "", hud.info or "", hud.title or ""
  local text, outs = "", 0
  for p = 0, 7 do
    text = text .. (points[p] or 0) .. (p < 7 and "," or "")
  end
  tPts = text
  for p = 0, 15 do
    if game.has_player(p) then
      if game.out(p) then
        outs = outs | (1 << p)
      end
      local x, y, z = game.pos(p)
      if phase == "card" and game.ground(x, y + 20, z) == nil then
        tNoGround = tNoGround + 1
      end
    end
  end
  tOut = outs
  -- The own lines on the screens, and the players in the front row of the stage.
  tOwn, tFront = 0, 0
  for p = 0, 15 do
    if hud.mine and hud.mine[p] then
      tOwn = tOwn + 1
    end
    if spots[p] and spots[p][2] == STAGE[2] and phase == "final" then
      tFront = tFront | (1 << p)
    end
  end
  tHas5 = game.has_player(5) and 1 or 0
  if phase ~= testWas then
    if phase == "result" then
      tRounds = tRounds + 1
    elseif phase == "final" then
      tMatches = tMatches + 1
    end
    testWas = phase
  end
  if #inp > tMaxIn then
    tMaxIn = #inp
  end
  tWant, tHit, tTurn, tEcho, tNext0, tNext1, tNext2, tNext3 = 0, 99, -2, 0, 0, 0, 0, 0
  if phase == "play" then
    if mgNumber == 2 and S.state == "call" then
      tWant, tCalls = S.want, S.calls
    elseif mgNumber == 4 then
      tHit, tJumps = S.hit - f, S.jumps
    elseif mgNumber == 5 then
      tTurn, tRow = S.who or -2, row_left()
    elseif mgNumber == 8 then
      tLen = #S.seq
      if S.state == "input" then
        local function want(p)
          return (S.done[p] and not S.failed[p] and S.seq[S.done[p] + 1]) or 0
        end
        tEcho, tNext0, tNext1, tNext2, tNext3 = 1, want(0), want(1), want(2), want(3)
      end
    elseif mgNumber == 9 then
      if (S.big[0] or 0) > f then
        tBig = 1
      end
    elseif mgNumber == 10 then
      tGiant = S.giant
    elseif mgNumber == 11 then
      tRed, tBlue, tOff = test_mask(S.red), test_mask(S.blue), S.off
    elseif mgNumber == 12 then
      tN0, tN1, tN2, tN3 = S.n[0] or -1, S.n[1] or -1, S.n[2] or -1, S.n[3] or -1
    end
  end
  if test_after then
    test_after()
  end
end
tLog = ""
local testJoin, testLeave = on_join, on_leave
function on_join(p)
  tLog = tLog .. "j" .. p .. "@" .. game.frame() .. phase .. round .. " "
  testJoin(p)
end
function on_leave(p)
  tLog = tLog .. "l" .. p .. "@" .. game.frame() .. phase .. round .. " "
  testLeave(p)
end
