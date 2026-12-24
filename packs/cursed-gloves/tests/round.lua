
-- The test's lines. tests/round.c puts them after script.lua, so they see the script's own variables. Every machine
-- runs them. They shorten the times, find places where gloves can stand, and play three rounds step by step. A step
-- moves gloves, asks the test program for a button (tPressP and tPressB), or copies the script's state into global
-- variables that the test program reads. tMark counts the moments at which the test program looks at the screens.

-- A function of its own: Lua allows 200 local names in one.
(function()
local T = {spots = {}, steps = {}, ready = 330, round = 4800, share = 4}
tStep, tStepAt, tFail, tPressP, tPressB, tJoin, tSpots, tMark, tDone = 1, 0, 0, -1, 0, 0, 0, 0, 0
tHeldZ, tLate = 0, 0
tReadyDefault, tRoundDefault, tOutDefault = ready_frames(), round_frames(), out_frames()
tShareDefault, tSeerDefault = share(), seer_from()
ready_frames = function() return T.ready end
round_frames = function() return T.round end
share = function() return T.share end
END_FRAMES = 60
SAFE_FRAMES, LINGER = 0, 0
HEX_FUSE, HEX_WARN = 80, 60

local B_, L_, A_, Z_, R_, DR_ = 0x4000, 0x0020, 0x8000, 0x2000, 0x0010, 0x0100
local SPARE_ = 0x0040
local CAUSES = {SLAP = 1, SLAM = 2, BALL = 3, VENOM = 4, HEX = 5, FALL = 6, HAZARD = 7}

local function num(v) return v and 1 or 0 end
local function home(p) local c = T.spots[p + 1]; game.place(p, c[1], c[2], c[3]) end
local function onto(a, b) local x, y, z = game.pos(b); game.place(a, x, y, z) end
-- Two places that no player has as their own: the ones farthest from the players' places.
local function away(p, k) local c = T.far[k]; game.place(p, c[1], c[2], c[3]) end
local function pick_far()
  local best = {}
  for k = 8, #T.spots do
    local near = 1e9
    for h = 1, 7 do
      near = math.min(near, dist(T.spots[k][1], 0, T.spots[k][3], T.spots[h][1], 0, T.spots[h][3]))
    end
    best[#best + 1] = {near, T.spots[k]}
  end
  table.sort(best, function(x, y) return x[1] > y[1] end)
  T.far = {best[1][2], best[2][2]}
  tFarClear = math.floor(best[2][1])
end

-- In the first ready time, the gloves try places on a grid around the start. A place counts when a glove still
-- stands on it 6 frames later.
local function probe(t)
  if t < 80 or T.probed then return end
  if not T.cand then
    local x, y, z = game.pos(0)
    T.cand, T.ci = {}, 0
    for i = -6, 6 do
      for j = -6, 6 do
        local cx, cz = x + 70 * i, z + 70 * j
        local h = game.ground(cx, y + 30, cz)
        if h and math.abs(h + 13 - y) < 20 then T.cand[#T.cand + 1] = {cx, h + 14, cz} end
      end
    end
  end
  if t % 6 ~= 0 then return end
  for p = 0, 5 do
    local c = T.ci > 0 and T.cand[T.ci - 5 + p]
    if c then
      local x, _, z = game.pos(p)
      if math.abs(x - c[1]) < 3 and math.abs(z - c[3]) < 3 and game.on_ground(p) and not game.dying(p) then
        T.spots[#T.spots + 1] = c
      end
    end
  end
  if #T.spots >= 14 or T.ci >= #T.cand then
    T.probed = true
    tSpots = #T.spots
    if tSpots >= 9 then pick_far() end
    for p = 0, 5 do home(p) end
    return
  end
  for p = 0, 5 do
    T.ci = T.ci + 1
    local c = T.cand[T.ci]
    if c then game.place(p, c[1], c[2], c[3]) end
  end
end

local function S(fn) T.steps[#T.steps + 1] = fn end
local function W(n) S(function(f) return f - tStepAt >= n end) end
local function D(fn) S(function() fn(); return true end) end
local function mark() D(function() tMark = tMark + 1 end) end
-- The player that who() names presses a button for 3 frames, or for n.
local function P(who, b, n)
  D(function() tPressP, tPressB, T.pressEnd = who(), b, game.frame() + (n or 3) end)
  W((n or 3) + 5)
end
-- Waits for a condition. A wait that takes too long fails the test at this step.
local function U(cond, limit)
  S(function(f)
    if cond() then return true end
    if f - tStepAt > (limit or 400) then
      if tFail == 0 then tFail = tStep end
      return true
    end
  end)
end
-- A glove slaps another every 20 frames until that one is out.
local function slaps(who, victim)
  S(function(f)
    if not victim() or not alive[victim()] then return true end
    if (f - tStepAt) % 20 == 0 then
      onto(who(), victim())
      tPressP, tPressB, T.pressEnd = who(), B_, f + 3
    end
    if f - tStepAt > 400 then
      if tFail == 0 then tFail = tStep end
      return true
    end
  end)
  W(8)
end
local function play_of(n)
  U(function() return phase == "play" and round == n and T.homeAt and game.frame() - T.homeAt >= 5 end, 1200)
end

local function c() return T.c end
local function c2() return T.c2 end
local function s() return T.s end
local function t(k) return function() return T.t[k] end end
local function a() return T.a end
local function v() return T.v end
local function cause_of(p) return CAUSES[cause[p] or ""] or 0 end

---- Round 1: six players. One is cursed, one is the seer.
play_of(1)
D(function()
  tC, tS, tT1, tT2, tT3, tT4 = T.c, T.s, T.t[1], T.t[2], T.t[3], T.t[4]
  tCursed1, tTrue1, tSeer1 = T.cursed, #T.t, num(seer ~= nil)
  tCharmsC, tCharmsS, tCharmsT = charms[T.c], charms[T.s], charms[T.t[1]]
end)
mark() -- 1: each player's own role
-- A slap.
D(function() onto(T.c, T.t[1]) end)
W(3)
P(c, B_)
D(function() tSlapPoints, tSlapHealth, tSlapLost = points[T.t[1]], game.health(T.t[1]), trustLost[T.c] end)
-- The pouch: VENOM.
P(c, L_)
D(function() tPouch = pouch[T.c] or 0 end)
mark() -- 2: the pouch's row
P(c, A_)
D(function() tVenom, tVenomCharms = num(venom[T.c]), charms[T.c] end)
P(c, B_)
D(function() tPouchClosed = num(pouch[T.c] == nil) end)
W(12)
D(function() onto(T.c, T.t[1]) end)
W(3)
P(c, B_)
W(4)
D(function()
  local p = T.t[1]
  tOutAlive, tOutCause, tOutBody, tOutIsOut = num(alive[p]), cause_of(p), body[p] or 0, num(game.out(p))
  tExtraHidden = extraTold
  tOutWatch, tExtra, tVenomLeft, tOutDoer = watched[p] or -1, extra, num(venom[T.c]), doer[p] or -1
  local x, y, z = game.clone_pos(p)
  local gx, gy, gz = game.pos(p)
  tCloneFar = x and dist(x, y, z, gx, gy, gz) or -1
end)
mark() -- 3: the out player's screen
P(t(1), A_)
D(function() tOutWatch2 = watched[T.t[1]] or -1 end)
-- The seer searches the body. Then a true glove does.
D(function() home(T.c); onto(T.s, T.t[1]) end)
W(3)
P(s, L_)
D(function()
  tFound, tFoundList, tExtraTold = num(found[T.t[1]]), #foundList, extraTold
  tTrace = trace[T.s] and trace[T.s][1] or -1
  tCard = cards[T.s] and #cards[T.s][1] or 0
  home(T.s)
  onto(T.t[2], T.t[1])
end)
mark() -- 4: the board names the body
W(3)
P(t(2), L_)
D(function()
  tCard2, tFoundList2 = cards[T.t[2]] and #cards[T.t[2]][1] or 0, #foundList
  tTrace2 = trace[T.t[2]] and 1 or 0
  home(T.t[2])
end)
-- A fall. The body lies at the glove's last place on the ground.
W(25)
D(function()
  T.fallAt = {game.pos(T.t[2])}
  tKill = num(game.kill(T.t[2]))
end)
U(function() return body[T.t[2]] == 3 end, 600)
W(3)
D(function()
  local p = T.t[2]
  local x, y, z = game.pos(p)
  tFallCause, tFallAlive, tFallFar = cause_of(p), num(alive[p]), dist(x, y, z, T.fallAt[1], T.fallAt[2], T.fallAt[3])
  tExtra2, tFallCharms = extra, charms[T.c]
end)
-- The pouch: HEX. It bursts under the third true glove.
D(function() away(T.c, 1) end)
W(3)
P(c, L_)
P(c, DR_)
P(c, A_)
P(c, B_)
D(function()
  tHexes, tHexCharms = #hexes, charms[T.c]
  home(T.c)
  away(T.t[3], 1)
end)
W(30)
mark() -- 5: the hex's count
U(function() return not alive[T.t[3]] end, 200)
D(function() tHexCause, tHexDoer, tHexes2 = cause_of(T.t[3]), doer[T.t[3]] or -1, #hexes end)
-- A player who joins during the round.
D(function() tJoin = 1 end)
U(function() return here[6] end, 900)
W(5)
D(function() tJoinRole, tJoinOut, tJoinWatch = num(role[6] ~= nil), num(game.out(6)), watched[6] or -1 end)
mark() -- 6: the late joiner's screen
-- The host takes a player's input in time only after it has missed some from that player. The late joiner holds a
-- bit that is no button until its input comes in time, then presses it for 3 frames.
P(function() return 6 end, SPARE_, 40)
D(function() T.late, tLate = true, 0 end)
P(function() return 6 end, SPARE_)
D(function() T.late = nil end)
-- The seer's WELL gives a slapped glove its points back.
D(function() home(T.c); onto(T.c, T.t[4]) end)
W(3)
P(c, B_)
D(function()
  tWellBefore = points[T.t[4]]
  home(T.c)
  away(T.s, 2)
end)
W(3)
P(s, L_)
P(s, A_)
P(s, B_)
D(function() tWells, tWellCharms = #wells, charms[T.s]; onto(T.t[4], T.s) end)
U(function() return points[T.t[4]] == 100 end, 300)
D(function() tWellAfter, tWellLeft = points[T.t[4]], wells[1] and wells[1][4] or -1 end)
-- A slam's landing hits every glove near. The three gloves stand away from the well.
D(function() away(T.s, 1); away(T.t[4], 1); away(T.c, 1) end)
W(3)
P(c, A_)
P(c, Z_)
U(function() return points[T.s] < 100 end, 200)
D(function() tSlamS, tSlamT, tSlamCause = points[T.s], points[T.t[4]], lastHit[T.s] and CAUSES[lastHit[T.s][3]] or 0 end)
-- The cursed glove slaps the seer and the last true glove out. It gets points back for each: KILL_POINTS for the seer,
-- as in a round with more cursed gloves, and all for the true glove.
D(function() T.charmsWas, points[T.c], tLone, lone = charms[T.c], 50, num(lone), false end)
slaps(c, s)
D(function() tSeerCharm, tKillPoints = charms[T.c] - T.charmsWas, points[T.c]; points[T.c], lone = 50, true end)
slaps(c, t(4))
U(function() return phase == "end" end, 100)
D(function()
  tLonePoints = points[T.c]
  tWinner1 = winner == "cursed" and 1 or winner == "true" and 2 or 0
  tTrustMin = 1000
  for p = 0, 5 do tTrustMin = math.min(tTrustMin, trust[p]) end
  T.round = 500
end)
mark() -- 7: the board names the roles

---- Round 2: seven players. A true glove harms a true glove. The time runs out.
play_of(2)
D(function()
  tPlayers2, tCursed2, tSeer2 = T.cursed + #T.t + num(seer ~= nil), T.cursed, num(seer ~= nil)
  tC, tS = T.c, T.s
  T.a, T.v = T.t[1], T.t[2]
  tA = T.a
  onto(T.a, T.v)
end)
W(3)
P(a, B_)
W(12)
D(function() onto(T.a, T.v) end)
W(3)
P(a, B_)
D(function() tFriendPoints, tFriendLost = points[T.v], trustLost[T.a]; home(T.a) end)
-- The pouch of the cursed: VANISH, then FROG on the nearest glove.
D(function() onto(T.t[3], T.c) end)
P(c, Z_, 14)
D(function() tHeldZ = pouch[T.c] or 0 end)
P(c, R_)
P(c, R_)
P(c, A_)
W(2)
D(function() tVanishCharms, tVanishOn = charms[T.c], num(vanished[T.c] and game.prop_pos(T.c) ~= nil) end)
P(c, R_)
P(c, A_)
D(function() tFrogCharms = charms[T.c] end)
P(c, B_)
-- The seer's pouch: RADAR.
P(s, L_)
P(s, DR_)
P(s, DR_)
P(s, A_)
P(s, B_)
D(function()
  tRadar, tRadarShown, tRadarCharms = num(radar[T.s]), radarShown[T.s] or -1, charms[T.s]
  tRadarWant = meters(apart(T.s, T.c))
end)
mark() -- 8: the radar's row
U(function() return phase == "end" end, 700)
D(function()
  tWinner2 = winner == "cursed" and 1 or winner == "true" and 2 or 0
  tTrustA, tTrustV = trust[T.a], trust[T.v]
  tVanishOff = num(not vanished[T.c] and game.prop_pos(T.c) == nil)
  T.round, T.share = 4800, 3
  HEX_FUSE = 400
end)
W(40)
D(function() tSession = (game.session(T.a // 4) >> (8 * (T.a % 4))) & 0xFF end)

---- Round 3: two cursed gloves. Less trust is less harm. ARMOR and UNHEX. The true gloves win.
play_of(3)
D(function()
  tC, tC2, tS = T.c, T.c2 or -1, T.s
  tCursed3 = T.cursed
  -- The glove with less trust slaps another glove that is not the seer.
  for p = 0, 6 do
    if p ~= T.a and p ~= T.s and alive[p] and not T.w then T.w = p end
  end
  tPercentA = percent[T.a]
  onto(T.a, T.w)
  -- A slap in the safe time.
  SAFE_FRAMES = 100000
end)
W(3)
P(a, B_)
D(function() tSafePoints, SAFE_FRAMES = points[T.w], 0 end)
W(12)
D(function() onto(T.a, T.w) end)
mark() -- 9: the cursed see each other
W(3)
P(a, B_)
D(function() tWeakPoints = points[T.w]; home(T.a); charms[T.s], charms[T.c] = 3, 3 end)
-- The seer's ARMOR.
P(s, L_)
P(s, DR_)
P(s, DR_)
P(s, DR_)
P(s, A_)
P(s, B_)
D(function() tArmor, tPercentC = num(armor[T.s]), percent[T.c]; onto(T.c, T.s) end)
W(3)
P(c, B_)
D(function() tArmorPoints = points[T.s]; home(T.c) end)
-- A HEX of the cursed, and the seer's UNHEX.
W(12)
P(c, L_)
P(c, DR_)
P(c, A_)
P(c, B_)
D(function() tHexes3 = #hexes; onto(T.s, T.c) end)
W(3)
P(s, L_)
P(s, DR_)
P(s, A_)
P(s, B_)
D(function() tUnhex, tUnhexCharms = #hexes, charms[T.s]; home(T.s); T.seerCharms = charms[T.s] end)
-- A true glove with full trust slaps both cursed gloves out.
D(function()
  for k = 1, #T.t do
    if T.t[k] ~= T.a and alive[T.t[k]] and not T.h then T.h = T.t[k] end
  end
end)
slaps(function() return T.h end, c)
D(function() tSeerCharm3, tPhaseMid = charms[T.s] - T.seerCharms, num(phase == "play") end)
slaps(function() return T.h end, c2)
U(function() return phase == "end" end, 100)
D(function()
  tWinner3 = winner == "cursed" and 1 or winner == "true" and 2 or 0
  tDone = 1
end)
mark() -- 10

local testFrame = on_frame
function on_frame()
  local was = phase
  if phase == "ready" and round == 1 then probe(game.frame() - phaseFrom) end
  testFrame()
  local f = game.frame()
  tPhase = phase == "wait" and 0 or phase == "ready" and 1 or phase == "play" and 2 or 3
  tRound = round
  if phase == "end" and was == "play" then tPlayFrames = f - T.homeAt end
  if phase == "play" and was ~= "play" then
    -- The roles are dealt: every glove goes to its own place.
    T.c, T.c2, T.s, T.t, T.cursed, T.homeAt = nil, nil, seer, {}, 0, f
    for p = 0, 15 do
      if role[p] then home(p) end
      if role[p] == "cursed" then
        T.cursed = T.cursed + 1
        if not T.c then T.c = p elseif not T.c2 then T.c2 = p end
      elseif role[p] == "true" then
        T.t[#T.t + 1] = p
      end
    end
  end
  if T.late then tLate = tLate | (game.buttons(6) or 0) end
  if T.pressEnd and f >= T.pressEnd then tPressP, tPressB, T.pressEnd = -1, 0, nil end
  local step = T.steps[tStep]
  if step and step(f) then
    tStep, tStepAt = tStep + 1, f
  end
end
end)()
