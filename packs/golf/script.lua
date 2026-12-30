-- Made by course/make_course.py. Do not change these rows by hand.
local WATER, CUP_RADIUS, CUP_DEPTH, POND_EDGE = 0, 9, 12, 1.25
local LONG, WIDE, TEE_HALF, RING_RADIUS = 3, 2, 45, 60
local MARK, MARK_OFF = 90, {0, 30, 0}
local HOLES = {
  {par = 4, half = 124,
   tee = {0, 35, 0}, cup = {0, 34, 2400},
   line = {{0, 270}, {60, 1260}, {0, 2100}},
   green = {0, 2400, 156, 132},
   bunkers = {{-171, 1298, 68, 92}, {213, 1554, 60, 80}, {172, 2400, 48, 68}},
   ponds = {},
   rings = {{30, 148.343, 780, 150}, {30, 153.649, 1680, 151}}},
  {par = 3, half = 92,
   tee = {1260, 43, 2520}, cup = {1280, 41.4, 3760},
   line = {{1260, 2700}, {1260, 2880}},
   green = {1260, 3780, 144, 120},
   bunkers = {{1260, 3948, 100, 44}, {1100, 3720, 44, 68}},
   ponds = {{1260, 3255, 300, 195}},
   rings = {{1260, 157, 3240, 152}}},
  {par = 5, half = 128,
   tee = {2400, 39, 3720}, cup = {4000, 37.88, 1520},
   line = {{2400, 3480}, {2370, 2700}, {2580, 2040}, {3120, 1620}, {3660, 1500}},
   green = {4020, 1500, 140, 152},
   bunkers = {{2211, 2435, 60, 100}, {2904, 1934, 88, 60}, {4020, 1700, 80, 44}},
   ponds = {{2978, 2272, 250, 210}},
   rings = {{2384, 185.436, 3000, 153}, {2704, 153.701, 1926, 154}, {3541, 173.002, 1519, 155}}},
  {par = 4, half = 116,
   tee = {4920, 47, 1260}, cup = {3920, 45.7, -960},
   line = {{4920, 1020}, {4980, 180}, {4680, -450}, {4200, -780}},
   green = {3900, -960, 132, 120},
   bunkers = {{5116, -70, 68, 120}, {4639, -128, 56, 80}, {3940, -756, 88, 40}},
   ponds = {},
   rings = {{4964, 170.67, 450, 156}, {4438, 173.058, -627, 157}}},
  {par = 3, half = 0,
   tee = {3120, 37, -1260}, cup = {2160, 36, -1680},
   line = {},
   green = {2160, -1680, 148, 128},
   bunkers = {{2000, -1760, 48, 60}},
   ponds = {},
   rings = {{2640, 180, -1470, 158}}},
  {par = 4, half = 132,
   tee = {1320, 33, -1860}, cup = {-800, 32, -1560},
   line = {{1080, -1860}, {420, -1800}, {-420, -1680}},
   green = {-780, -1560, 140, 128},
   bunkers = {{-692, -1776, 80, 44}, {-485, -1425, 52, 60}},
   ponds = {{360, -1799, 175, 375}},
   rings = {{750, 158.162, -1830, 159}, {-180, 169.616, -1722, 160}}},
  {par = 5, half = 120,
   tee = {-1560, 41, -1200}, cup = {-1760, 40.24, 1560},
   line = {{-1560, -960}, {-1680, -240}, {-1290, 480}, {-1620, 1200}},
   green = {-1740, 1560, 136, 144},
   bunkers = {{-1876, -343, 60, 112}, {-1110, 400, 60, 100}, {-1811, 1040, 60, 88}, {-1557, 1591, 44, 80}},
   ponds = {},
   rings = {{-1630, 174.157, -599, 161}, {-1413, 163.558, 241, 162}, {-1495, 160.113, 902, 163}}},
  {par = 3, half = 80,
   tee = {-1860, 51, 2280}, cup = {-1360, 50.6, 3240},
   line = {{-1800, 2460}, {-1740, 2580}},
   green = {-1380, 3240, 128, 116},
   bunkers = {{-1589, 3147, 44, 80}, {-1340, 3408, 92, 40}, {-1200, 3220, 40, 76}},
   ponds = {},
   rings = {{-1621, 201.982, 2791, 164}}},
  {par = 4, half = 124,
   tee = {-1080, 39, 3900}, cup = {880, 37.72, 4920},
   line = {{-900, 4050}, {-240, 4560}, {480, 4800}},
   green = {900, 4920, 148, 124},
   bunkers = {{-236, 4332, 80, 60}, {394, 4998, 92, 48}, {1080, 4860, 44, 72}},
   ponds = {{900, 5220, 225, 125}},
   rings = {{-568, 166.829, 4317, 165}, {181, 162.477, 4707, 166}}},
}
-- Golf with Glover's ball, on the pack's own course of nine holes.
--
-- The players take turns. A shot has three presses of A on a bar: the first starts the cursor, the second sets the
-- power, and the third, near the line, sets how true the shot is. The script moves the ball itself from the club
-- to its rest: the club sets how far and how high it flies, the wind pushes it, and the place the club meets the ball
-- bends it. The ball bounces off the ground it lands on, then rolls on with the slope until the ground has slowed
-- it to a stop. The cup is a real pit in the green.
--
-- The rows of the course above this text come from course/make_course.py. course/build.sh joins the two parts
-- into script.lua.

local LEVEL = 10
-- The script's own gravity for a ball in flight, in units a frame each frame. The game's is 1.2.
local GRAVITY = 0.3
-- A ball's middle is this far above the ground it lies on: the radius of the game's ball bearing.
local BALL = 6
-- Six units are one yard on the screen.
local YARD = 6

-- The clubs: the name, the carry on a full shot from a good lie, the height of a full shot, and the class that
-- sets what a bad lie costs. The putter rolls the ball: PUTT_REACHES sets how far.
local CLUBS = {
  {name = "1W", carry = 1500, apex = 190, class = 1},
  {name = "3W", carry = 1320, apex = 184, class = 1},
  {name = "3I", carry = 1170, apex = 196, class = 2},
  {name = "5I", carry = 1020, apex = 212, class = 2},
  {name = "7I", carry = 870, apex = 228, class = 2},
  {name = "9I", carry = 720, apex = 240, class = 2},
  {name = "PW", carry = 540, apex = 244, class = 3},
  {name = "SW", carry = 360, apex = 208, class = 4},
  {name = "PT", carry = 0, apex = 0, class = 5},
}
local PUTTER = #CLUBS
-- How far a full putt rolls: the first of these that is half as far again as the way to the cup.
local PUTT_REACHES = {60, 120, 240, 420}

-- The kinds of ground.
local TEE, FAIRWAY, ROUGH, SAND, GREEN = 1, 2, 3, 4, 5
local LIE_NAMES = {"TEE", "FAIRWAY", "ROUGH", "BUNKER", "GREEN"}
-- What part of a club's carry a lie leaves, by the club's class: woods, irons, the pitching wedge, the sand wedge.
local LIE_CARRY = {
  {1.0, 1.0, 1.0, 1.0},
  {0.92, 1.0, 1.0, 1.0},
  {0.78, 0.88, 0.92, 0.95},
  {0.5, 0.7, 0.82, 0.96},
  {0.92, 1.0, 1.0, 1.0},
}
-- How much wider a mistimed shot goes from each lie.
local LIE_ERROR = {1.0, 1.0, 1.5, 1.9, 1.0}
-- When the ball lands: the part of its speed along the ground that it keeps, and the part of its speed into the
-- ground that it bounces back with.
local GRIP = {0.45, 0.45, 0.3, 0.12, 0.45}
local BOUNCE = {0.3, 0.3, 0.16, 0.04, 0.28}
-- A ball that would bounce back slower than this rolls.
local LEAST_BOUNCE = 1.0
-- The speed a rolling ball loses each frame, by the kind of ground.
local FRICTION = {0.05, 0.05, 0.13, 0.35, 0.03}
-- The speed a rolling ball gains each frame on a slope of one in one.
local SLOPE = 0.4
-- The part of its carry that a full shot from the fairway runs on after it lands, by the club's class.
local RUN = {0.14, 0.1, 0.07, 0.05}

-- The bar: the cursor takes this many frames from the line to full power.
local RISE = 26
-- Past the line by this many frames, the swing is a miss.
local MISS = 5

-- Buttons.
local A, B, Z, L, R = 0x8000, 0x4000, 0x2000, 0x0020, 0x0010
local DU, DD, DL, DR = 0x0800, 0x0400, 0x0200, 0x0100
local CU, CL, CR = 0x0008, 0x0002, 0x0001

-- Each player's color: their ball, their square on the board and their ball on the map. The ball's own picture is red
-- and yellow and the color dims it, so a ball can't be blue, pink or white.
local COLORS = {[0] = 0xFFFF40, 0xFF3010, 0x40FF40, 0x404040, 0xFF9010, 0x905010, 0xB0FF20, 0x108010}

-- Formats.
local STROKE, MATCH, SKINS, RINGS = 0, 1, 2, 3
local FORMAT_NAMES = {[0] = "STROKE PLAY", "MATCH PLAY", "SKINS", "RING SHOT"}

-- Phases of the round.
local WAIT, INTRO, AIM, SWING, FLY, ROLL, RESULT, CARD, FINAL = 0, 1, 2, 3, 4, 5, 6, 7, 8

-- ---- The round's state

local phase, phaseTime = WAIT, 0
local format, holesN, windMax, shotTime, firstHole = 0, 9, 1, 0, 1
local hole, played = 1, 0      -- the hole's number on the course, and how many holes of the round are done
local order = {}               -- the players of the round, in the order they came
local inRound = {}             -- by player: true while they play this round
local card = {}                -- by player: the strokes of each hole played, by the round's hole count
local points = {}              -- by player: holes won in match play, skins in skins, holes cleared in ring shot
local strokes = {}             -- by player: strokes on this hole
local rest = {}                -- by player: where their ball lies, {x, y, z}
local done = {}                -- by player: true once they are finished with this hole
local ringsHit = {}            -- by player: the hole's rings their ball has gone through
local teeOrder = {}            -- the order from the tee on this hole
local pot = 1                  -- skins: what the hole is worth
local turn = -1                -- the player whose shot it is
local aim, club, spinX, spinY = 0, 1, 0, 0
local aimDist = 0             -- how far the place is that the turn's first aim points at
local shotFrom = nil           -- where the ball lay before this shot
local meter, power, meterTime = 0, 0, 0
local fly = nil                -- the ball on its way: x, y, z, vx, vy, vz, the side push, and air while it is off the ground
local barStop = 0              -- where the bar's cursor was at the third press
local windA, windS = 0, 0      -- the wind: where it blows to, as an angle, and its strength
local resultText = ""
local prevButtons = {}
local holdTime = 0
local cardRead = {}            -- by player: true once they have pressed A on the scorecard
local stickHeld = false
local clock = 0                -- frames left on the shot clock
local plat = {}                -- the level's platforms by tag
local puttReach = 40           -- how far a full putt of this turn rolls
local putting = false          -- true when the turn starts with the putter in hand
local wet = nil                -- where the ball lies in the water, {x, z}, until the next turn
local wetCam = nil             -- where the camera sees it from
local rows = {}                -- the players on the board, from the top
local botShot = nil            -- the plan of the computer's player whose turn it is
local cam = {0, 100, -100, 0, 0, 0}
-- The view from above shows at most this much of the course.
local VIEW_FAR = 2400
local matchOver = false

-- For the tests: the round's state as plain numbers.
golf_phase, golf_hole, golf_turn, golf_strokes, golf_played, golf_total0, golf_lie = 0, 0, -1, 0, 0, 0, 0
-- The bar's state (0 to 2), where its cursor is (0 to 1), and the power that would reach the cup.
golf_meter, golf_bar, golf_need = 0, 0, 0

-- ---- Small helpers

local sin, cos, floor, abs, sqrt, min, max = math.sin, math.cos, math.floor, math.abs, math.sqrt, math.min, math.max

local function int(v)
  return floor(v + 0.5)
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

local function dist2(ax, az, bx, bz)
  local dx, dz = ax - bx, az - bz
  return sqrt(dx * dx + dz * dz)
end

local function seg_dist(px, pz, ax, az, bx, bz)
  local dx, dz = bx - ax, bz - az
  local n = dx * dx + dz * dz
  local t = 0
  if n > 0 then t = clamp(((px - ax) * dx + (pz - az) * dz) / n, 0, 1) end
  return dist2(px, pz, ax + t * dx, az + t * dz)
end

local function oval(x, z, e)
  local dx, dz = (x - e[1]) / e[3], (z - e[2]) / e[4]
  return sqrt(dx * dx + dz * dz)
end

-- The kind of ground at a place. The game can't tell a script, so the script works it out from the course's rows,
-- as the course's maker did for the picture.
local function ground_kind(x, z)
  local kind = ROUGH
  for k = 1, #HOLES do
    local h = HOLES[k]
    if abs(x - h.cup[1]) < 900 * LONG and abs(z - h.cup[3]) < 1500 * LONG then
      for i = 1, #h.bunkers do
        if oval(x, z, h.bunkers[i]) < 1 then return SAND end
      end
      if oval(x, z, h.green) < 1 then
        kind = GREEN
      elseif kind ~= GREEN then
        if abs(x - h.tee[1]) < TEE_HALF and abs(z - h.tee[3]) < TEE_HALF then
          kind = TEE
        elseif kind ~= TEE then
          for i = 1, #h.line - 1 do
            local a, b = h.line[i], h.line[i + 1]
            if seg_dist(x, z, a[1], a[2], b[1], b[2]) < h.half then kind = FAIRWAY end
          end
          -- Rough lines a pond.
          for i = 1, #h.ponds do
            if kind == FAIRWAY and oval(x, z, h.ponds[i]) < POND_EDGE then kind = ROUGH end
          end
        end
      end
    end
  end
  return kind
end

-- The ground's height under a place, or nothing over the sea.
local function ground_at(x, y, z)
  local g = game.ground(x, y, z)
  if not g then return nil end
  if g > WATER + 0.5 then return g end
  -- The cup's floor may lie lower.
  local h = HOLES[hole]
  if dist2(x, z, h.cup[1], h.cup[3]) < CUP_RADIUS + 4 then return g end
  return nil
end

local function each_player(f)
  for i = 1, #order do
    local p = order[i]
    if inRound[p] and game.has_player(p) then f(p) end
  end
end

-- The sparks and sounds came with version 4 of the script's calls. An older game plays without them.
local function effect(kind, x, y, z)
  if game.effect then game.effect(kind, x, y, z) end
end

local function sound(kind)
  if game.sound then game.sound(-1, kind) end
end

local function show_all(text, frames)
  for p = 0, 15 do
    if game.has_player(p) then game.show(p, text, frames) end
  end
end

local function hole_length(h)
  local x, z, len = h.tee[1], h.tee[3], 0
  for i = 1, #h.line do
    len = len + dist2(x, z, h.line[i][1], h.line[i][2])
    x, z = h.line[i][1], h.line[i][2]
  end
  return len + dist2(x, z, h.cup[1], h.cup[3])
end

local function total(p)
  local sum, par = 0, 0
  local c = card[p]
  if not c then return 0, 0 end
  for i = 1, played do
    if c[i] then
      sum = sum + c[i]
      par = par + HOLES[(firstHole - 1 + i - 1) % #HOLES + 1].par
    end
  end
  return sum, par
end

-- The strokes to par. In stroke play, a hole in play counts as soon as the player is finished with it.
local function to_par(p)
  local sum, par = total(p)
  if format == STROKE and phase < CARD and done[p] and strokes[p] then
    sum, par = sum + strokes[p], par + HOLES[hole].par
  end
  return sum - par
end

local function rel_text(n)
  if n == 0 then return "E" end
  if n > 0 then return "+" .. n end
  return "" .. n
end

local function score_name(n, par)
  local names = {[-3] = "ALBATROSS", [-2] = "EAGLE", [-1] = "BIRDIE", [0] = "PAR", [1] = "BOGEY",
                 [2] = "DOUBLE BOGEY", [3] = "TRIPLE BOGEY"}
  if n == 1 then return "HOLE IN ONE" end
  local d = n - par
  if d < -3 then d = -3 end
  return names[d] or ("+" .. d)
end

-- ---- The level's platforms

local function find_platforms()
  plat = {}
  for k = 0, game.platform_count() - 1 do
    local x, y, z, tag = game.platform(k)
    if x and tag and tag ~= 0 then plat[tag] = k end
  end
end

local function move_tag(tag, x, y, z)
  local k = plat[tag]
  if k then game.move_platform(k, x, y, z) end
end

-- Where a platform out of play waits: too deep under the sea to see.
local AWAY = -20000

-- The rings show only in the ring format, and only those of the hole in play that the turn's player still needs.
local function place_rings()
  local hit = ringsHit[turn] or {}
  for k = 1, #HOLES do
    local h = HOLES[k]
    for i = 1, #h.rings do
      local r = h.rings[i]
      local up = format == RINGS and phase ~= WAIT and k == hole and not hit[i] and not wet
      move_tag(r[4], r[1], up and r[2] or AWAY, r[3])
    end
  end
end

local function hide_mark()
  move_tag(MARK, 0, AWAY, 0)
end

-- ---- The round

local function read_options()
  format = game.option(0, "FORMAT", 0, 0, 3, 1, "STROKE|MATCH|SKINS|RINGS")
  holesN = game.option(1, "HOLES", 9, 3, 9, 3)
  windMax = game.option(2, "WIND", 1, 0, 3, 1, "CALM|BREEZE|GUSTY|GALE")
  shotTime = game.option(3, "SHOT TIME", 2, 0, 3, 1, "OFF|30 S|60 S|90 S") * 600
  firstHole = game.option(4, "FIRST HOLE", 1, 1, 9, 1)
end

-- With two players or more, each ball has its player's color.
local function tint_balls()
  local n = 0
  for p = 0, 15 do
    if inRound[p] and game.has_player(p) then n = n + 1 end
  end
  for p = 0, 15 do
    if game.has_player(p) then
      if n > 1 then game.tint_ball(p, COLORS[p % 8]) else game.tint_ball(p) end
      game.ball_size(p, BALL)
    end
  end
end

local function set_phase(p)
  phase, phaseTime = p, 0
end

local function add_player(p)
  if inRound[p] then return end
  inRound[p] = true
  local found = false
  for i = 1, #order do
    if order[i] == p then found = true end
  end
  if not found then order[#order + 1] = p end
  card[p] = card[p] or {}
  points[p] = points[p] or 0
  -- A player who comes late gets two over par for each hole they missed.
  for i = 1, played do
    if not card[p][i] then card[p][i] = HOLES[(firstHole - 1 + i - 1) % #HOLES + 1].par + 2 end
  end
end

local function start_hole()
  local h = HOLES[hole]
  strokes, rest, done, ringsHit = {}, {}, {}, {}
  each_player(function(p)
    strokes[p] = 0
    ringsHit[p] = {}
  end)
  -- The best score on the hole before goes first.
  teeOrder = {}
  each_player(function(p) teeOrder[#teeOrder + 1] = p end)
  if played > 0 then
    table.sort(teeOrder, function(a, b)
      local sa, sb = card[a][played] or 99, card[b][played] or 99
      if sa ~= sb then return sa < sb end
      return a < b
    end)
  end
  if windMax == 0 then
    windA, windS = 0, 0
  else
    windA = game.random() * 6.2832
    windS = game.random(0, windMax * 5)
  end
  turn, wet = -1, nil
  set_phase(INTRO)
  place_rings()
  hide_mark()
end

local function start_round()
  read_options()
  order, inRound, card, points = {}, {}, {}, {}
  played, pot, matchOver = 0, 1, false
  for p = 0, 15 do
    if game.has_player(p) then add_player(p) end
  end
  hole = (firstHole - 1) % #HOLES + 1
  find_platforms()
  game.ball_forms(1)
  game.pause_row("checkpoint", false)
  tint_balls()
  show_all("", 1)
  start_hole()
end

-- ---- Whose shot it is

local function lie_of(p)
  local r = rest[p]
  if not r then return TEE end
  return ground_kind(r[1], r[3])
end

local function ball_place_of(p)
  local h = HOLES[hole]
  local r = rest[p]
  if r then return r[1], r[2], r[3] end
  return h.tee[1], h.tee[2] + BALL, h.tee[3]
end

-- The club that reaches the cup with the least to spare.
local function pick_club(p)
  local h = HOLES[hole]
  local x, y, z = ball_place_of(p)
  local d = dist2(x, z, h.cup[1], h.cup[3])
  local lie = lie_of(p)
  if lie == GREEN or (d < 150 and lie ~= SAND and lie ~= ROUGH) then return PUTTER end
  local best = 1
  if lie ~= TEE then best = 2 end
  for c = best, PUTTER - 1 do
    if CLUBS[c].carry * LIE_CARRY[lie][CLUBS[c].class] >= d then best = c end
  end
  return best
end

-- The angle of a way, without an arc tangent: a first guess turns until it points there.
local function angle_to(dx, dz)
  local n = sqrt(dx * dx + dz * dz)
  dx, dz = dx / n, dz / n
  local a = 0
  if dz < 0 then a = 3.14159265 end
  for i = 1, 24 do
    -- sin(a), cos(a) is where a points. The cross product says which way to turn.
    local cross = sin(a) * dz - cos(a) * dx
    local dot = sin(a) * dx + cos(a) * dz
    local step = -cross
    if dot < 0 then step = (cross < 0) and 1 or -1 end
    a = a + step
  end
  return a
end

-- Where a shot is aimed when the turn starts: at the cup, or along the fairway when the cup is out of reach.
local function pick_aim(p)
  local h = HOLES[hole]
  local x, y, z = ball_place_of(p)
  local tx, tz = h.cup[1], h.cup[3]
  local reach = CLUBS[club].carry * LIE_CARRY[lie_of(p)][min(CLUBS[club].class, 4)] * 1.04
  if club == PUTTER then reach = 1e9 end
  if dist2(x, z, tx, tz) > reach then
    -- The farthest dry place along the hole's line that is within reach and nearer the cup than the ball.
    local mine = dist2(x, z, h.cup[1], h.cup[3])
    local ax, az = h.tee[1], h.tee[3]
    local found = false
    for i = 1, #h.line + 1 do
      local q = h.line[i] or {h.cup[1], h.cup[3]}
      local steps = max(1, floor(dist2(ax, az, q[1], q[2]) / 40))
      for k = 1, steps do
        local qx, qz = ax + (q[1] - ax) * k / steps, az + (q[2] - az) * k / steps
        if dist2(x, z, qx, qz) <= reach and dist2(qx, qz, h.cup[1], h.cup[3]) < mine - 100
          and ground_at(qx, 300, qz) and ground_at(qx + 50, 300, qz) and ground_at(qx - 50, 300, qz)
          and ground_at(qx, 300, qz + 50) and ground_at(qx, 300, qz - 50)
          and ground_kind(qx, qz) ~= SAND then
          tx, tz, found = qx, qz, true
        end
      end
      ax, az = q[1], q[2]
    end
    if not found then tx, tz = h.cup[1], h.cup[3] end
  end
  local dx, dz = tx - x, tz - z
  aimDist = sqrt(dx * dx + dz * dz)
  if aimDist < 1 then return aim end
  return angle_to(dx, dz)
end

local function start_turn(p)
  turn = p
  wet = nil
  shotFrom = {ball_place_of(p)}
  local cup = HOLES[hole].cup
  local way = dist2(shotFrom[1], shotFrom[3], cup[1], cup[3])
  puttReach = PUTT_REACHES[#PUTT_REACHES]
  for i = #PUTT_REACHES, 1, -1 do
    if PUTT_REACHES[i] >= way * 1.5 then puttReach = PUTT_REACHES[i] end
  end
  club = pick_club(p)
  putting = club == PUTTER
  aim = pick_aim(p)
  spinX, spinY = 0, 0
  clock = shotTime
  holdTime = 0
  prevButtons[p] = 0xFFFF
  botShot = nil
  set_phase(AIM)
  place_rings()
end

local function next_turn()
  -- From the tee in the hole's order, then the ball farthest from the cup.
  local h = HOLES[hole]
  for i = 1, #teeOrder do
    local p = teeOrder[i]
    if inRound[p] and game.has_player(p) and not done[p] and strokes[p] == 0 and not rest[p] then
      start_turn(p)
      return true
    end
  end
  local best, bestD = -1, -1
  each_player(function(p)
    if not done[p] and strokes[p] ~= nil then
      local x, y, z = ball_place_of(p)
      local d = dist2(x, z, h.cup[1], h.cup[3])
      if d > bestD then best, bestD = p, d end
    end
  end)
  if best >= 0 then
    start_turn(best)
    return true
  end
  return false
end

-- ---- The end of a hole and of the round

local function finish_hole()
  local h = HOLES[hole]
  played = played + 1
  local low, lowCount = 999, 0
  each_player(function(p)
    -- A player who joined during the hole gets two over par for it.
    local s = strokes[p] or (h.par + 2)
    card[p][played] = s
    if s < low then
      low, lowCount = s, 1
    elseif s == low then
      lowCount = lowCount + 1
    end
  end)
  if format == MATCH or format == SKINS then
    if lowCount == 1 then
      each_player(function(p)
        if card[p][played] == low then points[p] = points[p] + ((format == SKINS) and pot or 1) end
      end)
      pot = 1
    elseif format == SKINS then
      pot = pot + 1
    end
  elseif format == RINGS then
    each_player(function(p)
      local all = true
      for i = 1, #h.rings do
        if not ringsHit[p][i] then all = false end
      end
      if all and done[p] == 1 and card[p][played] <= h.par then points[p] = points[p] + 1 end
    end)
  end
  -- Match play with two players ends once the lead is more than the holes left.
  if format == MATCH and #order == 2 then
    local lead = abs((points[order[1]] or 0) - (points[order[2]] or 0))
    if lead > holesN - played then matchOver = true end
  end
  set_phase(CARD)
end

-- The players from first to last by the format's count.
local function ranking()
  local list = {}
  for i = 1, #order do
    if inRound[order[i]] then list[#list + 1] = order[i] end
  end
  table.sort(list, function(a, b)
    if format ~= STROKE and points[a] ~= points[b] then return points[a] > points[b] end
    local ta, tb = total(a), total(b)
    if format == STROKE then ta, tb = to_par(a), to_par(b) end
    if ta ~= tb then return ta < tb end
    return a < b
  end)
  return list
end

-- ---- The board

-- A player's count in the formats that have one. In ring shot it stands beside the holes played.
local function count_text(p)
  local n = points[p]
  if format == RINGS then return n .. "/" .. played .. " HOLES" end
  return n .. ((format == SKINS) and " SKIN" or " HOLE") .. ((n == 1) and "" or "S")
end

-- The game draws about 180 characters of text in a frame and drops the rest. So the board shows four players
-- while a hole is played and five on the scorecard, and the scorecard writes each hole's strokes as one character.
-- A player has one number while a hole is played: the format's count, or the strokes to par. In match play and skins
-- their strokes on the hole follow.
local function board_play()
  local h = HOLES[hole]
  -- The hole's banner lies over the first line.
  game.board(1, (phase == INTRO) and "" or "HOLE " .. (played + 1) .. "/" .. holesN .. " PAR " .. h.par .. " " ..
    int(hole_length(h) / YARD) .. "Y" .. ((format == SKINS) and ("  SKINS " .. pot) or ""))
  local list = ranking()
  -- The player whose shot it is always has a row.
  for i = 5, #list do
    if list[i] == turn then list[4] = turn end
  end
  rows = {}
  for i = 1, 7 do
    local p = list[i]
    if p and i <= 4 then
      rows[i] = p
      local text = "{" .. p .. "}  " .. ((format == STROKE) and rel_text(to_par(p)) or points[p])
      if (format == MATCH or format == SKINS) and (strokes[p] or 0) > 0 then text = text .. "  SHOTS " .. strokes[p] end
      game.board(i + 1, text)
    else
      game.board(i + 1, "")
    end
  end
end

local function board_card()
  local pars, sumPar = "", 0
  for i = 1, holesN do
    local par = HOLES[(firstHole - 1 + i - 1) % #HOLES + 1].par
    pars = pars .. par
    sumPar = sumPar + par
  end
  -- The round's result lies over the first line.
  game.board(1, (phase == FINAL) and "" or "PAR " .. pars .. " " .. sumPar)
  local list = ranking()
  rows = {}
  for i = 1, 7 do
    local p = list[i]
    if p and i <= 5 then
      rows[i] = p
      local row = ""
      for k = 1, holesN do
        local s = card[p][k]
        if s then row = row .. string.sub("123456789ABCDEF", min(s, 15), min(s, 15)) else row = row .. "-" end
      end
      local sum, par = total(p)
      if format == STROKE then row = row .. " " .. sum end
      row = row .. " " .. rel_text(sum - par) .. " {" .. p .. "}"
      if format ~= STROKE then row = row .. "  " .. count_text(p) end
      game.board(i + 1, row)
    else
      game.board(i + 1, "")
    end
  end
end

-- ---- The camera

local function set_camera(x, y, z, ax, ay, az, ease)
  local k = ease or 1
  cam[1] = cam[1] + (x - cam[1]) * k
  cam[2] = cam[2] + (y - cam[2]) * k
  cam[3] = cam[3] + (z - cam[3]) * k
  cam[4] = cam[4] + (ax - cam[4]) * k
  cam[5] = cam[5] + (ay - cam[5]) * k
  cam[6] = cam[6] + (az - cam[6]) * k
  -- The camera stays above the ground and the sea.
  local g = game.ground(cam[1], cam[2] + 30, cam[3]) or WATER
  if g < WATER then g = WATER end
  if cam[2] < g + 12 then cam[2] = g + 12 end
  for p = 0, 15 do
    if game.has_player(p) then game.camera(p, cam[1], cam[2], cam[3], cam[4], cam[5], cam[6]) end
  end
end

local function camera_behind(x, y, z, a, back, up, ahead, ease)
  set_camera(x - sin(a) * back, y + up, z - cos(a) * back, x + sin(a) * ahead, y, z + cos(a) * ahead, ease)
end

-- ---- The gloves and the balls at rest

local function glove_height(x, z, y)
  return (game.ground(x, y + 60, z) or y) + 13
end

local park_players
do

-- Puts a waiting glove in one of the files on each side of a hole's tee.
local function stand_at_tee(p, n, h)
  local ux, uz = h.cup[1] - h.tee[1], h.cup[3] - h.tee[3]
  local len = sqrt(ux * ux + uz * uz)
  ux, uz = ux / len, uz / len
  local side = 36 + floor(n / 2) % 2 * 18
  local back = 50 - floor(n / 4) * 20
  if n % 2 == 1 then side = -side end
  local x, z = h.tee[1] + uz * side - ux * back, h.tee[3] - ux * side - uz * back
  local gx, gy, gz = game.pos(p)
  if gx and dist2(gx, gz, x, z) > 6 then game.place(p, x, glove_height(x, z, h.tee[2]), z) end
end

-- The hole whose tee is farthest from the hole in play.
local function far_hole()
  local h = HOLES[hole]
  local best, bestD = h, 0
  for k = 1, #HOLES do
    local t = HOLES[k].tee
    local d = min(dist2(t[1], t[3], h.tee[1], h.tee[3]), dist2(t[1], t[3], h.cup[1], h.cup[3]))
    if d > bestD then best, bestD = HOLES[k], d end
  end
  return best
end

function park_players()
  local h = HOLES[hole]
  -- During a shot the players who wait stand far away, out of the picture.
  local wait = h
  if phase ~= INTRO and phase ~= CARD and phase ~= FINAL then wait = far_hole() end
  -- The ball in play, or the place where it was hit from.
  local at = (phase == RESULT and rest[turn]) or shotFrom
  if phase == ROLL then at = {game.ball_pos(turn)} end
  local n = 0
  local lying = {}
  each_player(function(p)
    game.freeze(p, true)
    if p ~= turn or wait == h then
      stand_at_tee(p, n, wait)
      n = n + 1
    end
    if p == turn and wet then
      -- The ball bobs at the water's top until the next turn.
      game.ball_place(p, wet[1], WATER + 4 + sin(phaseTime * 0.25) * 1.5, wet[2])
      return
    end
    if p == turn and (phase == FLY or phase == ROLL) then return end
    -- A ball that isn't in play stays where it lies. It waits under the tee while its player hasn't teed off or is
    -- finished, and while another ball in the same place shows. During a putt, no other ball lies on the green.
    local x, y, z = ball_place_of(p)
    local show = not done[p]
    if p ~= turn then
      show = show and rest[p] and not (turn >= 0 and at[1] and dist2(x, z, at[1], at[3]) < 2 * BALL)
        and not (putting and turn >= 0 and ground_kind(x, z) == GREEN)
      for i = 1, #lying do
        if show and dist2(x, z, lying[i][1], lying[i][3]) < BALL then show = false end
      end
      if show then lying[#lying + 1] = rest[p] end
    end
    if show then
      game.ball_place(p, x, y, z)
    else
      game.ball_place(p, h.tee[1], -300, h.tee[3])
    end
  end)
end

end

-- The glove of the player whose shot it is stands beside the ball and faces the way of the shot.
local function address_glove()
  local x, y, z = shotFrom[1], shotFrom[2], shotFrom[3]
  local gx, gz = x - cos(aim) * 20, z + sin(aim) * 20
  game.place(turn, gx, glove_height(gx, gz, y), gz)
  game.turn(turn, aim)
end

-- ---- The screen

-- The parts of the screen's code are in a block: Lua allows 200 local names at the top of a script.
local draw_hud
do

-- A box and a text on every player's screen. The game takes whole numbers.
-- A game without the calls of version 4 takes 32 of them, so what matters most is drawn first.
local ITEMS = game.effect and 96 or 32
local items = 0

local function box(x, y, w, h, color, alpha)
  items = items + 1
  if items > ITEMS then return end
  game.hud_box(-1, int(x), int(y), max(1, int(w)), max(1, int(h)), color, alpha)
end

local function text(x, y, words, color, size)
  items = items + 1
  if items > ITEMS then return end
  game.hud_text(-1, int(x), int(y), words, color, size)
end

local BAR_X, BAR_Y, BAR_W = 96, 228, 124
-- The line, where the cursor starts and where the third press belongs, and the way from it to full power.
local LINE, REACH = BAR_X + 26, BAR_W - 32

-- The bar. The cursor leaves the line, a fill grows behind it, and a mark stays where the second press set the
-- power. The cursor comes back to the line, where the zone for the third press flashes. Three dots at the bar's end
-- count the presses. stop is where the cursor was at the third press, for a shot on its way.
local function draw_bar(stop)
  local swing = phase == SWING
  local zone = REACH * MISS / RISE
  local c = 0
  if stop then
    c = stop
  elseif swing then
    c = (meter == 1) and meterTime / RISE or power - meterTime / RISE
  end
  local set = (stop or (swing and meter == 2)) and power or nil
  box(BAR_X + BAR_W / 2, BAR_Y, BAR_W, 12, 0x000000, 170)
  box(LINE + REACH / 2, BAR_Y, REACH, 6, 0x303030, 220)
  -- The zone around the line: a press in it counts, and the nearer the line, the truer the shot.
  box(LINE, BAR_Y, zone * 2, 10, 0x806018, 230)
  local fill = set or (swing and c) or 0
  if fill > 0 then
    box(LINE + REACH * fill / 2, BAR_Y, REACH * fill, 4, (fill > 0.85) and 0xE03020 or 0xE0A020, 255)
  end
  for i = 1, 3 do
    box(LINE + REACH * i / 4, BAR_Y, 1, (i == 2) and 10 or 6, 0xC0C0C0, 255)
  end
  box(LINE + REACH, BAR_Y, 2, 12, 0xFF4020, 255)
  local flash = swing and meter == 2 and phaseTime % 4 < 2
  box(LINE, BAR_Y, 5, 14, flash and 0xFFFFFF or 0xFFE020, 255)
  if set then box(LINE + REACH * set, BAR_Y, 2, 14, 0xFFFFFF, 255) end
  box(LINE + REACH * c, BAR_Y, 3, 16, stop and 0x40FF60 or 0xFFFFFF, 255)
  -- A dot for each press: blue once it is made, and the next one flashes.
  local made = stop and 3 or (swing and meter or 0)
  for i = 1, 3 do
    local color = 0x282828
    if i <= made then
      color = 0x3070FF
    elseif i == made + 1 and phaseTime % 8 < 4 then
      color = 0xFFFFFF
    end
    box(BAR_X + BAR_W + 2 + i * 8, BAR_Y, 5, 5, color, 255)
  end
end

-- Each row of the board has a square in its player's color. A white frame around it marks the player whose shot it is.
local function draw_rows()
  if #order < 2 then return end
  for i = 1, #rows do
    local y = 67.5 + 11.2 * i
    if rows[i] == turn then box(7, y, 11, 11, 0xFFFFFF, 255) end
    box(7, y, 6, 6, COLORS[rows[i] % 8], 255)
  end
end

local function draw_map(bx, bz, tx, tz)
  local MAP_X, MAP_Y, MAP_W, MAP_H = 292, 98, 44, 84
  local h = HOLES[hole]
  local ux, uz = h.cup[1] - h.tee[1], h.cup[3] - h.tee[3]
  local len = sqrt(ux * ux + uz * uz)
  ux, uz = ux / len, uz / len
  local scale = (MAP_H - 16) / len
  local function dot(x, z, color, size, flag)
    local along = (x - h.tee[1]) * ux + (z - h.tee[3]) * uz
    local across = (x - h.tee[1]) * uz - (z - h.tee[3]) * ux
    local sx = clamp(MAP_X - across * scale, MAP_X - MAP_W / 2 + 2, MAP_X + MAP_W / 2 - 2)
    local sy = clamp(MAP_Y + MAP_H / 2 - 8 - along * scale, MAP_Y - MAP_H / 2 + 2, MAP_Y + MAP_H / 2 - 2)
    if flag then box(sx - 2, sy - 3, 1, 9, 0xFFFFFF, 255) end
    box(sx, flag and sy - 5 or sy, size, size, color, 255)
  end
  local function line_dots()
    for i = 1, #h.line do
      dot(h.line[i][1], h.line[i][2], 0x50C040, 5)
    end
  end
  box(MAP_X, MAP_Y, MAP_W, MAP_H, 0x103818, 150)
  if ITEMS > 32 then
    line_dots()
    -- The balls that wait for their next shot.
    each_player(function(p)
      if p ~= turn and rest[p] and not done[p] then dot(rest[p][1], rest[p][3], COLORS[p % 8], 4) end
    end)
  end
  dot(h.tee[1], h.tee[3], 0x4060FF, 4)
  dot(h.cup[1], h.cup[3], 0xFF3030, 5, true)
  if tx then dot(tx, tz, 0xFFE020, 3) end
  dot(bx, bz, 0xFFFFFF, 6)
  dot(bx, bz, (#order > 1) and COLORS[turn % 8] or 0xFFFFFF, 4)
  if format == RINGS then
    -- A box for each ring of the hole above the map: orange once the turn's player has been through it.
    for i = 1, #h.rings do
      box(MAP_X + (i - (#h.rings + 1) / 2) * 12, MAP_Y - MAP_H / 2 - 8, 8, 8,
        ringsHit[turn][i] and 0xFF9820 or 0x202020, 230)
    end
  end
  if ITEMS <= 32 then line_dots() end
end

local function draw_wind(x, y)
  text(x, y + 14, "WIND " .. windS, 0xFFFFFF, 1)
  if windS == 0 then return end
  -- An arrow in the picture's own turn: up the screen is the way the camera looks.
  local fx, fz = cam[4] - cam[1], cam[6] - cam[3]
  local n = sqrt(fx * fx + fz * fz)
  if n < 1 then return end
  fx, fz = fx / n, fz / n
  local wx, wz = sin(windA), cos(windA)
  local up = wx * fx + wz * fz
  local right = wx * fz - wz * fx
  for i = -1, 2 do
    local size = (i == 2) and 5 or 3
    box(x + right * i * 4, y - up * i * 4, size, size, (i == 2) and 0xFF4020 or 0xFFFFFF, 255)
  end
end

function draw_hud()
  game.hud_clear()
  items = 0
  if phase == WAIT then return end
  draw_rows()
  if phase ~= AIM and phase ~= SWING and phase ~= FLY and phase ~= ROLL then return end
  -- On the frame a turn begins, the camera and the ball aren't at the new place yet.
  if phase == AIM and phaseTime == 0 then return end
  local h = HOLES[hole]
  local bx, by, bz = game.ball_pos(turn)
  if not bx then return end
  local toCup = dist2(bx, bz, h.cup[1], h.cup[3])
  local lie = lie_of(turn)
  if phase == FLY or phase == ROLL then
    text(160, 206, int(dist2(bx, bz, shotFrom[1], shotFrom[3]) / YARD) .. "Y", 0xFFFFFF, 2)
    -- The bar stays for a moment, with the cursor where the third press caught it.
    if fly and fly.time < 24 then
      draw_bar(barStop)
    else
      text(160, 222, "PIN " .. int(toCup / YARD) .. "Y", 0xFFE020, 1)
    end
    draw_map(bx, bz, nil, nil)
    draw_wind(34, 163)
    return
  end
  local c = CLUBS[club]
  local reach = c.carry * LIE_CARRY[lie][min(c.class, 4)]
  if club == PUTTER then reach = puttReach end
  draw_bar()
  text(BAR_X + 22, BAR_Y - 16, c.name .. " " .. int(reach / YARD) .. "Y", 0xFFFFFF, 1)
  text(BAR_X + 92, BAR_Y - 16, "PIN " .. int(toCup / YARD) .. "Y", 0xFFE020, 1)
  text(34, 132, "SHOT " .. strokes[turn] + 1, 0xFFFFFF, 1)
  text(34, 143, LIE_NAMES[lie], 0x90F090, 1)
  draw_wind(34, 163)
  -- Where the club meets the ball.
  box(34, 197, 17, 17, 0xF0F0F0, 230)
  box(34 + spinX * 6, 197 - spinY * 6, 4, 4, 0xE02020, 255)
  if clock > 0 and clock <= 400 and #teeOrder > 1 then
    text(160, 40, "" .. floor(clock / 20), (clock < 200) and 0xFF4020 or 0xFFFFFF, 2)
  end
  local tx, tz = bx + sin(aim) * reach, bz + cos(aim) * reach
  draw_map(bx, bz, tx, tz)
end

end

local function legend_for(p)
  game.legend(1, "[A] SWING")
  game.legend(2, "STICK  AIM")
  game.legend(3, "STICK  CLUB")
  game.legend(4, "[Z] SPIN")
  game.legend(5, "[R] AIM SLOWLY")
  game.legend(6, "[B] RESET")
  -- The legend shows while the player whose shot it is holds C-up or L, with the view from above.
  for q = 0, 15 do
    if game.has_player(q) then
      game.legend_show(q, q == p and phase == AIM and ((game.buttons(q) or 0) & (CU | L)) ~= 0)
    end
  end
end

-- ---- A shot

local power_needed, launch, ball_step
do

local cupDrop = 0              -- frames since the ball began to drop into the cup, or 0

local function finish_shot(text)
  resultText = text
  fly = nil
  set_phase(RESULT)
end

-- The ball is in the cup.
local function hole_out()
  local h = HOLES[hole]
  done[turn] = 1
  rest[turn] = nil
  effect((strokes[turn] < h.par) and "stars" or "sparkles", h.cup[1], h.cup[2] + 10, h.cup[3])
  sound("good")
  finish_shot(score_name(strokes[turn], h.par))
end

-- A place for the camera from which no bank hides the ball at x, z in the water. It keeps to the side the camera is
-- on where it can.
local function water_view(x, z)
  local dx, dz = cam[1] - x, cam[3] - z
  local n = max(1, sqrt(dx * dx + dz * dz))
  dx, dz = dx / n, dz / n
  local best, low = nil, 1e9
  for i = 0, 7 do
    local a = floor((i + 1) / 2) * 0.785 * ((i % 2 == 0) and 1 or -1)
    local ux, uz = dx * cos(a) - dz * sin(a), dx * sin(a) + dz * cos(a)
    local up = 60
    for k = 1, 8 do
      -- How high the camera must be to see over the ground at this part of the way.
      local g = game.ground(x + ux * 20 * k, 300, z + uz * 20 * k) or WATER
      up = max(up, (g + 8 - WATER) * 8 / k)
    end
    if up < low - 40 then best, low = {x + ux * 160, WATER + up, z + uz * 160}, up end
  end
  return best
end

-- The ball is in the sea or a pond at x, z: one stroke more, from where the shot was played.
local function in_water(x, z)
  game.ball_place(turn, x, WATER + BALL, z)
  strokes[turn] = strokes[turn] + 1
  rest[turn] = {shotFrom[1], shotFrom[2], shotFrom[3]}
  if not shotFrom[4] then rest[turn] = nil end
  wet = {x, z}
  -- No ring and no marker stands between the camera and the ball in the water.
  place_rings()
  hide_mark()
  wetCam = water_view(x, z)
  effect("splash", x, WATER, z)
  finish_shot("WATER  +1")
end

local function check_rings(ax, ay, az, bx, by, bz)
  if format ~= RINGS then return end
  local h = HOLES[hole]
  for i = 1, #h.rings do
    local r = h.rings[i]
    if not ringsHit[turn][i] then
      -- The nearest the ball came to the ring's middle on this step.
      local dx, dy, dz = bx - ax, by - ay, bz - az
      local n = dx * dx + dy * dy + dz * dz
      local t = 0
      if n > 0 then t = clamp(((r[1] - ax) * dx + (r[2] - ay) * dy + (r[3] - az) * dz) / n, 0, 1) end
      local ex, ey, ez = ax + t * dx - r[1], ay + t * dy - r[2], az + t * dz - r[3]
      if ex * ex + ey * ey + ez * ez < RING_RADIUS * RING_RADIUS then
        ringsHit[turn][i] = true
        place_rings()
        game.ball_text(turn, "RING", 30)
        effect("sparkles", r[1], r[2], r[3])
        sound("garib")
      end
    end
  end
end

-- The ground under the ball on its way, looked for from the height y down. The cup's rim holds a ball up until it
-- drops. Nothing over water.
local function floor_at(x, y, z)
  local h = HOLES[hole]
  if dist2(x, z, h.cup[1], h.cup[3]) < CUP_RADIUS + 3 then return h.cup[2] end
  if format == RINGS then
    -- A ring is ground to the game. The ball flies through it, so the script looks for the ground under the ring.
    for i = 1, #h.rings do
      local r = h.rings[i]
      local low = r[2] - RING_RADIUS - 14
      if abs(x - r[1]) < RING_RADIUS + 14 and abs(z - r[3]) < RING_RADIUS + 14 and y > low then y = low end
    end
  end
  return ground_at(x, y, z)
end

-- How steep the ground is at a place, along x and along z. Past the shore it falls to the water.
local function slope_at(x, y, z)
  local d = 5
  local function at(px, pz)
    return floor_at(px, y + 10, pz) or (WATER - 6)
  end
  return (at(x + d, z) - at(x - d, z)) / (2 * d), (at(x, z + d) - at(x, z - d)) / (2 * d)
end

-- The speed that rolls the ball a way along level ground: each part of the way takes what its kind of ground takes.
local function putt_speed(x, z, a, way)
  local n = max(1, int(way / 10))
  local step = way / n
  local sum = 0
  for i = 1, n do
    local d = (i - 0.5) * step
    sum = sum + 2 * step * FRICTION[ground_kind(x + sin(a) * d, z + cos(a) * d)]
  end
  return sqrt(sum)
end

-- The power that takes the ball to the place the turn's first aim points at. A putt goes a little farther. A shot
-- lands short by the part of its way that it runs on after the landing.
function power_needed()
  if club == PUTTER then return (aimDist + clamp(aimDist * 0.1, 4, 14)) / puttReach end
  local c = CLUBS[club]
  return aimDist / (c.carry * LIE_CARRY[lie_of(turn)][c.class] * (1 + RUN[c.class]))
end

function launch(pw, late)
  local lie = lie_of(turn)
  local c = CLUBS[club]
  strokes[turn] = strokes[turn] + 1
  local wide = LIE_ERROR[lie]
  local off = abs(late)
  -- A mistimed shot starts off line and loses a little. A late one goes left, an early one right.
  local a = aim - late * 0.03 * wide
  local x, y, z = shotFrom[1], shotFrom[2], shotFrom[3]
  shotFrom[4] = rest[turn] and 1 or nil
  sound("tick")
  hide_mark()
  cupDrop = 0
  if club == PUTTER then
    a = aim - late * 0.035
    local v = putt_speed(x, z, a, puttReach * pw) * (1 - 0.03 * off)
    fly = {x = x, y = y, z = z, vx = sin(a) * v, vy = 0, vz = cos(a) * v, air = false, time = 0, still = 0}
    set_phase(ROLL)
    return
  end
  local carry = c.carry * LIE_CARRY[lie][c.class] * pw * (1 - 0.05 * off)
  -- Low on the ball lifts the shot and holds it back on landing. High on the ball does the reverse.
  local apex = c.apex * (0.5 + 0.5 * pw) * (1 - 0.25 * spinY)
  if apex < 24 then apex = 24 end
  local t = sqrt(8 * apex / GRAVITY)
  local vh = carry / t
  fly = {x = x, y = y, z = z, vx = sin(a) * vh, vy = GRAVITY * t / 2, vz = cos(a) * vh, air = true, first = true,
         -- The side push: from where the club met the ball, and from the timing.
         side = (spinX * 0.042 + late * 0.0115 * wide) * pw, sx = cos(a), sz = -sin(a),
         keep = 1 + 0.5 * spinY, time = 0, still = 0}
  set_phase(FLY)
end

-- The ball in the air: the wind and the side push bend its way, and the ground it comes down on sends it up again or
-- lets it roll.
local function air_step(f)
  local ax, ay, az = f.x, f.y, f.z
  -- The wind pushes more the higher the ball is.
  local under = game.ground(f.x, f.y + 20, f.z) or WATER
  local high = clamp((f.y - under) / 120, 0.2, 1.4)
  f.vx = f.vx + sin(windA) * windS * 0.0035 * high
  f.vz = f.vz + cos(windA) * windS * 0.0035 * high
  if f.first then
    f.vx = f.vx + f.sx * f.side
    f.vz = f.vz + f.sz * f.side
  end
  f.vy = f.vy - GRAVITY
  local x, y, z = f.x + f.vx, f.y + f.vy, f.z + f.vz
  check_rings(ax, ay, az, x, y, z)
  local ground = floor_at(x, ay + 10, z)
  if ground and y - BALL <= ground then
    local kind = ground_kind(x, z)
    local gx, gz = slope_at(x, ground, z)
    local n = sqrt(gx * gx + 1 + gz * gz)
    local ux, uy, uz = -gx / n, 1 / n, -gz / n
    -- The speed into the ground.
    local into = f.vx * ux + f.vy * uy + f.vz * uz
    f.x, f.y, f.z = x, ground + BALL, z
    if into < 0 then
      local tx, ty, tz = f.vx - into * ux, f.vy - into * uy, f.vz - into * uz
      local grip = GRIP[kind]
      if f.first then
        grip = grip * f.keep
        f.first = nil
        set_phase(ROLL)
      end
      local up = -into * BOUNCE[kind]
      if up < LEAST_BOUNCE then
        f.air = false
        f.vx, f.vy, f.vz = tx * grip, 0, tz * grip
      else
        f.vx, f.vy, f.vz = tx * grip + ux * up, ty * grip + uy * up, tz * grip + uz * up
      end
    end
    return
  end
  if y < WATER - 4 or f.time > 900 then
    in_water(x, z)
    return
  end
  f.x, f.y, f.z = x, y, z
end

-- The ball on the ground: the slope pulls it, the ground slows it, and the cup takes it when it is slow enough for
-- how near the cup's middle it passes.
local function roll_step(f)
  local h = HOLES[hole]
  local kind = ground_kind(f.x, f.z)
  local gx, gz = slope_at(f.x, f.y, f.z)
  local ax, az = -SLOPE * gx, -SLOPE * gz
  local drag = FRICTION[kind]
  local speed = sqrt(f.vx * f.vx + f.vz * f.vz)
  if speed < 0.02 and ax * ax + az * az <= drag * drag then
    -- The ground holds it.
    f.vx, f.vz = 0, 0
    f.still = f.still + 1
  else
    f.still = 0
    f.vx, f.vz = f.vx + ax, f.vz + az
    speed = sqrt(f.vx * f.vx + f.vz * f.vz)
    local left = max(0, speed - drag)
    if speed > 0 then f.vx, f.vz = f.vx * left / speed, f.vz * left / speed end
    speed = left
  end
  local x, z = f.x + f.vx, f.z + f.vz
  local toCup = dist2(x, z, h.cup[1], h.cup[3])
  local near = seg_dist(h.cup[1], h.cup[3], f.x, f.z, x, z)
  if near < CUP_RADIUS and not f.over then
    -- The faster the ball is, the nearer to the cup's middle its way must pass for it to drop.
    local off = near
    if speed > 0 then off = abs((h.cup[1] - f.x) * f.vz - (h.cup[3] - f.z) * f.vx) / speed end
    local part = off / (CUP_RADIUS - 1)
    local most = 0.4 + 1.2 * sqrt(max(0, 1 - part * part))
    if speed <= most then
      cupDrop = 1
      f.x, f.z = x, z
      return
    end
    -- Too fast: the rim takes some of its speed and turns it away from the cup.
    f.over = true
    local side = ((h.cup[1] - f.x) * f.vz - (h.cup[3] - f.z) * f.vx > 0) and 1 or -1
    local turnBy = 0.3 * (1 - part) * side
    local c, s = cos(turnBy), sin(turnBy)
    f.vx, f.vz = (f.vx * c + f.vz * s) * 0.8, (f.vz * c - f.vx * s) * 0.8
  elseif f.over and toCup > CUP_RADIUS + BALL then
    f.over = nil
  end
  local ground = floor_at(x, f.y + 10, z)
  if not ground then
    in_water(x, z)
    return
  end
  check_rings(f.x, f.y, f.z, x, ground + BALL, z)
  if ground + BALL < f.y - 4 then
    -- The ground falls away under the ball.
    f.air = true
    f.x, f.z, f.vy = x, z, 0
    return
  end
  f.x, f.y, f.z = x, ground + BALL, z
  if f.still >= 6 or f.time > 1200 then
    rest[turn] = {f.x, f.y, f.z}
    local text = LIE_NAMES[kind]
    if kind == GREEN or toCup < 600 then text = text .. "  " .. int(toCup / YARD) .. "Y" end
    finish_shot(text)
  end
end

function ball_step()
  local f = fly
  local h = HOLES[hole]
  f.time = f.time + 1
  if cupDrop > 0 then
    -- The ball drops to the cup's floor.
    cupDrop = cupDrop + 1
    f.x, f.z = f.x + (h.cup[1] - f.x) * 0.4, f.z + (h.cup[3] - f.z) * 0.4
    f.y = max(h.cup[2] - CUP_DEPTH + BALL, f.y - 0.5 * cupDrop)
    game.ball_place(turn, f.x, f.y, f.z)
    if cupDrop > 10 then hole_out() end
    return
  end
  if f.air then air_step(f) else roll_step(f) end
  if fly ~= f then return end
  game.ball_place(turn, f.x, f.y, f.z)
  -- The game turns a ball that has a speed, so a ball that rolls gets its speed along the ground.
  if not f.air and cupDrop == 0 then game.ball_push(turn, f.vx, 0, f.vz) end
end

end

-- ---- The phases

local function pressed(p, mask)
  local b = game.buttons(p) or 0
  return (b & mask) ~= 0 and ((prevButtons[p] or 0) & mask) == 0
end

-- True on the frame when a player presses A.
local function any_press()
  for p = 0, 15 do
    if game.has_player(p) and pressed(p, A) then return true end
  end
  return false
end

local function phase_intro()
  local h = HOLES[hole]
  -- The camera flies from the green back to the tee.
  local t = clamp(phaseTime / 100, 0, 1)
  t = t * t * (3 - 2 * t)
  local x = h.cup[1] + (h.tee[1] - h.cup[1]) * t
  local z = h.cup[3] + (h.tee[3] - h.cup[3]) * t
  local ux, uz = h.cup[1] - h.tee[1], h.cup[3] - h.tee[3]
  local n = sqrt(ux * ux + uz * uz)
  ux, uz = ux / n, uz / n
  set_camera(x - ux * 220, h.tee[2] + 220 - 120 * t, z - uz * 220, x + ux * 120, h.tee[2], z + uz * 120,
    (phaseTime < 2) and 1 or 0.5)
  if phaseTime == 1 then
    show_all("HOLE " .. (played + 1) .. "  PAR " .. h.par .. "\n" .. FORMAT_NAMES[format] ..
      ((format == SKINS) and (" " .. pot) or ""), 80)
  end
  if phaseTime > 120 then
    if not next_turn() then set_phase(WAIT) end
  end
end

local function phase_aim()
  local p = turn
  local b = game.buttons(p) or 0
  local sx, sy = game.stick(p)
  sx, sy = sx or 0, sy or 0
  local h = HOLES[hole]
  if (b & Z) ~= 0 then
    -- Where the club meets the ball.
    if abs(sx) > 12 or abs(sy) > 12 then
      spinX, spinY = clamp(sx / 70, -1, 1), clamp(sy / 70, -1, 1)
    end
    if pressed(p, DL) then spinX = clamp(spinX - 0.5, -1, 1) end
    if pressed(p, DR) then spinX = clamp(spinX + 0.5, -1, 1) end
    if pressed(p, DU) then spinY = clamp(spinY + 0.5, -1, 1) end
    if pressed(p, DD) then spinY = clamp(spinY - 0.5, -1, 1) end
  else
    -- In the window program the D-pad comes as the stick, so the stick does everything the D-pad does.
    local side = 0
    if abs(sx) > 12 then side = sx / 80 end
    if (b & (DL | CL)) ~= 0 then side = -1 end
    if (b & (DR | CR)) ~= 0 then side = 1 end
    if side ~= 0 then
      holdTime = holdTime + 1
      -- A short push turns a little. A long one turns faster. R held turns slowly.
      local step = 0.004
      if holdTime > 30 then step = 0.03 elseif holdTime > 10 then step = 0.012 end
      if (b & R) ~= 0 then step = 0.0015 end
      aim = aim + side * step
    else
      holdTime = 0
    end
    local up = sy > 50 or (b & DU) ~= 0
    local down = sy < -50 or (b & DD) ~= 0
    if up and not stickHeld then club = max(1, club - 1) end
    if down and not stickHeld then club = min(PUTTER, club + 1) end
    stickHeld = up or down
    if pressed(p, B) then
      club = pick_club(p)
      aim = pick_aim(p)
      spinX, spinY = 0, 0
    end
  end
  -- The driver is for the tee.
  if club == 1 and lie_of(p) ~= TEE then club = 2 end
  address_glove()
  local x, y, z = shotFrom[1], shotFrom[2], shotFrom[3]
  local c = CLUBS[club]
  local lie = lie_of(p)
  local ease = (phaseTime < 2) and 1 or 0.35
  if (b & (CU | L)) ~= 0 then
    -- From above: the ball over the bar and the place the shot is aimed at near the top.
    local reach = (club == PUTTER) and puttReach or c.carry * LIE_CARRY[lie][c.class]
    local far = clamp(min(reach, dist2(x, z, h.cup[1], h.cup[3]) + 60), 300, VIEW_FAR)
    camera_behind(x, y, z, aim, far * 0.38, far * 0.8, far * 0.29, ease)
  elseif club == PUTTER then
    camera_behind(x, y, z, aim, 80, 44, 110, ease)
  else
    camera_behind(x, y, z, aim, 150, 74, 200, ease)
  end
  -- The marker shows where a full shot lands.
  if club == PUTTER then
    hide_mark()
  else
    local reach = c.carry * LIE_CARRY[lie][c.class]
    local tx, tz = x + sin(aim) * reach, z + cos(aim) * reach
    -- The marker is ground itself, so it steps away while the script asks for the ground's height.
    hide_mark()
    local g = game.ground(tx, y + 300, tz) or WATER
    if g < WATER then g = WATER end
    move_tag(MARK, tx + MARK_OFF[1], g + MARK_OFF[2], tz + MARK_OFF[3])
  end
  -- The clock runs only while somebody waits.
  local here = 0
  each_player(function() here = here + 1 end)
  if clock > 0 and here > 1 then
    clock = clock - 1
    if clock <= 0 then
      -- Out of time: the shot goes as it is aimed, at most of its power.
      power, barStop = 0.8, 0
      launch(0.8, game.random(-2, 2))
      return
    end
  end
  if pressed(p, A) then
    meter, meterTime, power = 1, 0, 0
    set_phase(SWING)
  end
end

local function phase_swing()
  local p = turn
  address_glove()
  local x, y, z = shotFrom[1], shotFrom[2], shotFrom[3]
  if club == PUTTER then
    camera_behind(x, y, z, aim, 80, 44, 110, 0.35)
  else
    camera_behind(x, y, z, aim, 150, 74, 200, 0.35)
  end
  meterTime = meterTime + 1
  if meter == 1 then
    if pressed(p, B) then
      set_phase(AIM)
      return
    end
    if pressed(p, A) or meterTime >= RISE then
      power = clamp(meterTime / RISE, 0.04, 1)
      meter, meterTime = 2, 0
    end
  else
    -- The cursor comes back. At the line, the frames left are 0.
    local left = power * RISE - meterTime
    if pressed(p, A) then
      game.push(p, 0, 5, 0)
      barStop = clamp(left, -MISS, MISS) / RISE
      launch(power, clamp(-left, -MISS, MISS))
    elseif left < -MISS then
      -- No third press: a poor shot.
      barStop = -MISS / RISE
      launch(power * 0.6, MISS * ((game.random(2) == 1) and 1 or -1))
    end
  end
end

local function follow_camera()
  local x, y, z = game.ball_pos(turn)
  if not x then return end
  if phase == FLY and fly and fly.time < 14 then
    -- From behind the player, the camera watches the ball leave.
    set_camera(cam[1], cam[2], cam[3], x, y, z, 0.5)
    return
  end
  -- Then it follows the ball from behind and above.
  local dx, dz = x - cam[1], z - cam[3]
  local n = sqrt(dx * dx + dz * dz)
  if n < 1 then dx, dz, n = sin(aim), cos(aim), 1 end
  dx, dz = dx / n, dz / n
  local back = (phase == FLY) and 170 or 150
  local g = game.ground(x, y + 20, z) or WATER
  local up = (phase == FLY) and 45 or 60
  local cx, cz = x - dx * back, z - dz * back
  local ease = 0.18
  cam[1] = cam[1] + (cx - cam[1]) * ease
  cam[3] = cam[3] + (cz - cam[3]) * ease
  cam[2] = cam[2] + (max(y, g) + up - cam[2]) * 0.12
  set_camera(cam[1], cam[2], cam[3], x, y, z, 1)
end

local function phase_result()
  local h = HOLES[hole]
  if phaseTime == 1 then
    show_all(resultText, 50)
    hide_mark()
  end
  local x, y, z = game.ball_pos(turn)
  if done[turn] == 1 then
    -- The camera looks at the cup.
    set_camera(h.cup[1] + 70, h.cup[2] + 60, h.cup[3] - 70, h.cup[1], h.cup[2], h.cup[3], 0.1)
  elseif wet then
    set_camera(wetCam[1], wetCam[2], wetCam[3], wet[1], WATER + 4, wet[2], 0.2)
  elseif x then
    set_camera(cam[1], cam[2], cam[3], x, y, z, 1)
  end
  -- A press of A by any player ends the wait.
  if phaseTime < 50 and not (phaseTime > 10 and any_press()) then return end
  -- The stroke limit: three times par.
  if not done[turn] and strokes[turn] >= h.par * 3 then
    strokes[turn] = h.par * 3
    done[turn] = 2
  end
  -- In match play and skins, a player who can't tie the best ball in the cup picks up.
  if format == MATCH or format == SKINS then
    local best = 999
    each_player(function(p)
      if done[p] == 1 and strokes[p] < best then best = strokes[p] end
    end)
    each_player(function(p)
      if not done[p] and strokes[p] >= best then
        strokes[p] = best + 1
        done[p] = 2
      end
    end)
  end
  turn = -1
  if not next_turn() then finish_hole() end
end

-- True once every player has pressed A since the phase began. The computer's players don't count.
local function all_read()
  if phaseTime == 1 then cardRead = {} end
  local all = false
  each_player(function(p)
    if pressed(p, A) then cardRead[p], all = true, true end
  end)
  each_player(function(p)
    if not cardRead[p] and not game.bot(p) then all = false end
  end)
  return all
end

local function phase_card()
  local h = HOLES[hole]
  set_camera(h.cup[1] + 90, h.cup[2] + 90, h.cup[3] - 90, h.cup[1], h.cup[2], h.cup[3], 0.1)
  board_card()
  if not all_read() and phaseTime < 140 then return end
  if played >= holesN or matchOver then
    set_phase(FINAL)
  else
    hole = hole % #HOLES + 1
    start_hole()
  end
end

local function phase_final()
  local h = HOLES[hole]
  local a = phaseTime * 0.01
  set_camera(h.cup[1] + sin(a) * 140, h.cup[2] + 90, h.cup[3] + cos(a) * 140, h.cup[1], h.cup[2], h.cup[3], 1)
  board_card()
  if phaseTime == 1 then
    local list = ranking()
    if list[1] then
      local sum, par = total(list[1])
      local text = "P" .. (list[1] + 1) .. " WINS"
      if #list > 1 then
        local a2, b2 = list[1], list[2]
        local tied = (format == STROKE and total(a2) == total(b2)) or
          (format ~= STROKE and points[a2] == points[b2] and total(a2) == total(b2))
        if tied then text = "TIE" end
      else
        text = "ROUND OVER"
      end
      show_all(text .. "  " .. ((format == STROKE) and rel_text(sum - par) or count_text(list[1])), 300)
      sound("checkpoint")
    end
  end
  if all_read() or phaseTime > 300 then start_round() end
end

-- ---- The computer's players

local bot_frame
do

-- For ring shot: the club and the power whose arc goes through the ring and comes down nearest the cup on dry ground.
local function ring_shot(p, r)
  local h = HOLES[hole]
  local x, y, z = shotFrom[1], shotFrom[2], shotFrom[3]
  local d = dist2(x, z, r[1], r[3])
  local sx, sz = (r[1] - x) / d, (r[3] - z) / d
  local lie = lie_of(p)
  local best, bestD = nil, 1e9
  for c = (lie == TEE) and 1 or 2, PUTTER - 1 do
    for k = 6, 20 do
      local pw = k / 20
      local carry = CLUBS[c].carry * LIE_CARRY[lie][CLUBS[c].class] * pw
      if carry > d then
        local up = 4 * CLUBS[c].apex * (0.5 + 0.5 * pw) * (d / carry) * (1 - d / carry)
        local lx, lz = x + sx * carry, z + sz * carry
        local left = dist2(lx, lz, h.cup[1], h.cup[3])
        if abs(y + up - r[2]) < 30 and left < bestD and ground_at(lx, 300, lz) then best, bestD = {c, pw}, left end
      end
    end
  end
  return best
end

-- How far the wind carries a shot with the club in hand.
local function wind_drift(power)
  local apex = CLUBS[club].apex * (0.5 + 0.5 * power)
  local y, vy = 0, sqrt(2 * GRAVITY * apex)
  local v, way = 0, 0
  while y >= 0 do
    v = v + windS * 0.0035 * clamp(y / 120, 0.2, 1.4)
    way = way + v
    vy = vy - GRAVITY
    y = y + vy
  end
  return sin(windA) * way, cos(windA) * way
end

-- The plan of the computer's player for its turn: the club and the line that the turn starts with, or a ring that it
-- still needs. Its power and its timing are a little off, by chance.
local function bot_plan(p)
  local need = nil
  local tx, tz = shotFrom[1] + sin(aim) * aimDist, shotFrom[3] + cos(aim) * aimDist
  local part = 1
  if format == RINGS and club ~= PUTTER then
    local h = HOLES[hole]
    for i = 1, #h.rings do
      if not need and not ringsHit[p][i] then
        local shot = ring_shot(p, h.rings[i])
        if shot then
          club, need = shot[1], shot[2]
          tx, tz = h.rings[i][1], h.rings[i][3]
          part = dist2(tx, tz, shotFrom[1], shotFrom[3]) / (CLUBS[club].carry * LIE_CARRY[lie_of(p)][CLUBS[club].class] * need)
        end
      end
    end
  end
  need = need or power_needed()
  if club ~= PUTTER then
    -- It aims against the wind by three quarters of what the wind does up to the ring or the landing place.
    local x, z = shotFrom[1], shotFrom[3]
    local way = max(1, dist2(tx, tz, x, z))
    local wx, wz = wind_drift(min(need, 1))
    tx, tz = tx - wx * 0.75 * part * part, tz - wz * 0.75 * part * part
    aim = angle_to(tx - x, tz - z)
    need = need * dist2(tx, tz, x, z) / way
  end
  local miss = (club == PUTTER) and 0.12 or 0.1
  botShot = {need = need * (1 + (game.random() * 2 - 1) * miss), late = game.random(-3, 3)}
end

-- The computer's players (the Debug menu's Bots). A bot stops the meter at its plan's power, and again at the line.
function bot_frame()
  for p = 0, 15 do
    if game.has_player(p) and game.bot(p) then
      local buttons = 0
      if p == turn and phase == AIM then
        if not botShot then bot_plan(p) end
        if phaseTime >= 20 then buttons = A end
      elseif p == turn and phase == SWING and botShot then
        if meter == 1 then
          if (meterTime + 1) / RISE >= botShot.need then buttons = A end
        elseif power * RISE - meterTime - 1 < 1 - botShot.late and (prevButtons[p] or 0) & A == 0 then
          buttons = A
        end
      end
      game.press(p, buttons)
    end
  end
end

end

-- For the tests: a player's strokes over the round so far, and their count in the format.
function golf_total(p)
  return (total(p))
end

function golf_points(p)
  return points[p] or 0
end

-- ---- The game's calls

function on_join(p)
  if game.level() ~= LEVEL then return end
  if phase ~= WAIT then
    add_player(p)
    strokes[p] = nil
    -- They play from the next hole.
    done[p] = 2
    ringsHit[p] = {}
    tint_balls()
  end
end

function on_leave(p)
  inRound[p] = nil
  tint_balls()
  if p == turn and phase >= AIM and phase <= RESULT then
    fly = nil
    turn = -1
    if not next_turn() then finish_hole() end
  end
end

function on_frame()
  if game.level() ~= LEVEL then
    -- The course is one level. From any other, every player is sent there.
    if game.to_level then
      if game.frame() % 60 == 41 then game.to_level(LEVEL) end
    elseif game.frame() > 40 then
      game.pod_next(LEVEL)
    end
    return
  end
  local f = game.frame()
  if f == 2 then
    game.set_surface("water", WATER)
    -- The game's own counts (hearts, lives, garibs) have no part in golf.
    game.view("no_hud")
    game.hide_names(true)
  end
  phaseTime = phaseTime + 1
  if phase == WAIT then
    -- The level's file has the rings and the marker in the picture.
    find_platforms()
    place_rings()
    hide_mark()
    if f > 70 then
      for p = 0, 15 do
        if game.has_player(p) then
          start_round()
          break
        end
      end
    end
  end
  if phase ~= WAIT then
    -- A player's strokes on a hole they joined in the middle of stay empty: they are done with it.
    park_players()
    if phase == INTRO then
      phase_intro()
    elseif phase == AIM then
      phase_aim()
    elseif phase == SWING then
      phase_swing()
    elseif phase == FLY or phase == ROLL then
      ball_step()
      if phase == FLY or phase == ROLL then follow_camera() end
    elseif phase == RESULT then
      phase_result()
    elseif phase == CARD then
      phase_card()
    elseif phase == FINAL then
      phase_final()
    end
    if phase ~= CARD and phase ~= FINAL and phase ~= WAIT then board_play() end
    draw_hud()
    legend_for(turn)
  end
  for p = 0, 15 do
    if game.has_player(p) then prevButtons[p] = game.buttons(p) or 0 end
  end
  bot_frame()
  golf_phase, golf_hole, golf_turn, golf_played = phase, hole, turn, played
  golf_strokes = (turn >= 0 and strokes[turn]) or 0
  golf_total0 = total(0)
  golf_lie = (turn >= 0 and phase ~= WAIT) and lie_of(turn) or 0
  golf_meter, golf_bar, golf_need = 0, 0, 0
  if turn >= 0 and (phase == AIM or phase == SWING) then
    golf_need = power_needed()
    if phase == SWING then
      golf_meter = meter
      golf_bar = (meter == 1) and meterTime / RISE or power - meterTime / RISE
    end
  end
end
