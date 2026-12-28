-- Flick Fight: a first-person match of gloves against gloves. A glove flicks at the others, slaps them and
-- throws its ball at them. A knocked out glove comes back at a spawn point. The host picks a scenario:
--
--   SCRAP         every glove for itself; a KO is a point, and a fall takes one away
--   COUNTED OUT   each glove has a few lives; the last glove in play wins
--   GARIB KEEPER  one lucky garib lies in the arena; the glove that carries it longest wins, and can't attack
--   CRYSTAL SHOT  one crystal flick lies in the arena; its shot knocks out at once
--   GLASS GLOVES  every hit knocks out at once
--
-- Flicks and armor lie on pads. A pad gives its item again after a while. A new glove has only its slap.

-- ---- The host's options. The menu reads these calls from the text: each is written with plain values. ----

local function opt_scenario()
  return game.option(0, "SCENARIO", 0, 0, 4, 1, "SCRAP|COUNTED OUT|GARIB KEEPER|CRYSTAL SHOT|GLASS GLOVES")
end
local function opt_flicks()
  return game.option(1, "FLICKS", 6, 0, 6, 1, "SLAPS ONLY|PEAS|RAPIDS|THUNDER|BEAMS|MINES|MIXED")
end
local function opt_length()
  return game.option(2, "LENGTH", 1, 0, 6, 1, "5 MIN|10 MIN|20 MIN|5 KOS|10 KOS|20 KOS|NO LIMIT")
end
local function opt_lives()
  return game.option(3, "LIVES", 2, 1, 5, 1)
end
local function opt_health()
  return game.option(4, "HEALTH", 1, 0, 2, 1, "HALF|NORMAL|DOUBLE")
end
local function opt_teams()
  return game.option(5, "TEAMS", 0, 0, 1, 1, "OFF|ON")
end
local function opt_radar()
  return game.option(6, "RADAR", 1, 0, 1, 1, "OFF|ON")
end
local function opt_view()
  return game.option(7, "VIEW", 0, 0, 1, 1, "FIRST PERSON|GLOVE CAM")
end
local function opt_aim()
  return game.option(8, "AIM HELP", 1, 0, 2, 1, "LOW|MEDIUM|HIGH")
end

-- ---- Numbers. Times are in frames, 20 a second. Lengths are in the game's units: a glove walks 7 a frame. ----

local SCRAP, COUNTED, KEEPER, CRYSTAL, GLASS = 0, 1, 2, 3, 4
local SCENARIO_NAME = { [0] = "SCRAP", "COUNTED OUT", "GARIB KEEPER", "CRYSTAL SHOT", "GLASS GLOVES" }

local COUNT_FRAMES = 3 * 20       -- the least count before a match
local COUNT_MOST = 15 * 20        -- the most
local END_FRAMES = 8 * 20         -- the results before the next match
local END_LEAST = 5 * 20          -- after a short match they show for a quarter of its time, but at least this long
local RESPAWN_FRAMES = 30         -- the least time a glove stays away after the game's own death
local OUT_FRAMES = 40             -- a glove without lives watches the others this long after its last knockout
local DOWN_FRAMES = 16            -- a knocked out glove stays down this long, then the script flies it to its spawn
local FLY_STEP = 50               -- how far it flies in a frame
local FLY_HIGH = 220              -- how high above the higher of the two places
local FLY_MOST = 60               -- a flight that takes longer has met a wall
local OPENING_FRAMES = 60         -- the level's opening holds a new glove at the start for about this long
local SAFE_FRAMES = 50            -- a glove that came back can't be hit for this long, or until it attacks
local CREDIT_FRAMES = 100         -- a fall after a hit is the hitter's KO for this long
local BAD_SPAWN_FRAMES = 60       -- a glove that dies by itself this soon after it came back had a bad spawn point
local ARMOR_MAX = 100
local KEEPER_POINT = 12 * 20      -- GARIB KEEPER: a point of the option LENGTH is this long with the garib
local TOKEN_REST = 30 * 20        -- a garib or crystal left on the ground goes home after this long
local PAD_REACH = 28              -- how near a glove takes a pad's item
local SLAP_REACH = 62
local SLAP_HURT = 22
local BALL = {
  reach = 30,
  speed = 6,                      -- a ball slower than this doesn't hurt
  hurt = 45,
  jump = 60,
}
local MINES = {
  arm = 30,
  trip = 48,
  blast = 150,
  hurt = 135,                     -- with the 10 of blast more than 100 for a glove that trips it
  each = 4,                       -- a glove's mines in the arena at once
  sunk = 15,                      -- an armed mine sits this deep in the ground: no pad's item does
}
local SPARE_SPAWNS = 6            -- pick-up objects kept back for the garib and the crystal
local HURT_FRAMES = 20            -- the screen's edge shows where a hit came from for this long
local SHOT_FRAMES = 3             -- a shot shows on the shooter's screen for this long

-- The flicks. hurt: points a hit takes. reach: how far it carries. wait: frames between two shots.
-- hold: Z held keeps shooting. clip: shots before a reload (0: no ammo). load: frames of a reload.
-- pad: shots a pad gives. most: shots a glove can carry. sure: the chance of a hit at no distance, dead ahead.
-- mark: the flick's letter on the screen of a glove that carries more than one.
local PEA, RAPID, THUNDER, BEAM, MINE, SHARD = 1, 2, 3, 4, 5, 6
local FLICK = {
  { name = "PEA", mark = "P", hurt = 25, reach = 900, wait = 6, hold = false, clip = 7, load = 30, pad = 21,
    most = 70, sure = 0.95, color = 0xFFE060 },
  { name = "RAPID", mark = "R", hurt = 11, reach = 700, wait = 2, hold = true, clip = 30, load = 36, pad = 60,
    most = 180, sure = 0.80, color = 0xFF9040 },
  { name = "THUNDER", mark = "T", hurt = 70, reach = 450, wait = 20, hold = false, clip = 5, load = 44, pad = 10,
    most = 30, sure = 0.98, color = 0xC0C0FF, near = 120, far_hurt = 18 },
  { name = "BEAM", mark = "B", hurt = 16, reach = 1200, wait = 5, hold = true, clip = 0, load = 0, pad = 0,
    most = 0, sure = 0.90, color = 0xFF4040 },
  { name = "MINE", mark = "M", hurt = 0, reach = 0, wait = 15, hold = false, clip = 0, load = 0, pad = 3,
    most = 6, sure = 0, color = 0xFFFFFF },
  { name = "CRYSTAL", mark = "C", hurt = 1000, reach = 1000, wait = 24, hold = false, clip = 1, load = 30, pad = 3,
    most = 9, sure = 0.97, color = 0x80FFFF },
}
local FLICK_LABEL = { "PEA FLICK", "RAPID FLICK", "THUNDER FLICK", "BEAM FLICK", "MINES", "CRYSTAL FLICK" }

-- The flicks that the pads hold, by the option FLICKS.
local PAD_SETS = {
  [0] = {},
  { PEA }, { RAPID }, { THUNDER }, { BEAM }, { MINE },
  { PEA, RAPID, THUNDER, BEAM, MINE },
}

-- How long a pad is empty after a glove took its item.
local PAD_WAIT = { flick = 10 * 20, ammo = 15 * 20, armor = 30 * 20 }

-- The pick-up objects a level may have, in the order tried, for each thing the mode shows. A level's banks hold
-- only some of them. Each flick has its own look.
local LOOKS = {
  [PEA] = { 13, 6, 3, 0, 1, 14, 5, 2, 4 },
  [RAPID] = { 6, 13, 3, 0, 1, 14, 5, 2, 4 },
  [THUNDER] = { 3, 13, 6, 0, 1, 14, 5, 2, 4 },
  [BEAM] = { 0, 13, 6, 3, 1, 14, 5, 2, 4 },
  [MINE] = { 1, 13, 6, 3, 0, 14, 5, 2, 4 },
  ammo = { 5, 6, 0, 13, 3, 2, 14, 4, 1 },
  armor = { 4, 14, 3, 0, 6, 5, 13, 2, 1 },
  garib = { 2, 3, 0, 6, 5, 13, 14, 4, 1 },
  crystal = { 14, 6, 0, 3, 5, 13, 2, 4, 1 },
  mine = { 1, 3, 2, 0, 6, 5, 13, 14, 4 },
}

-- The aim's half angle in degrees by the option AIM HELP, without a call that reads where a glove looks.
local AIM_CONE = { [0] = 20, 35, 55 }
local AIM_REST_MORE = 30          -- a glove at rest gets up to this much more
local AIM_REST_FRAMES = 40
local LOOK_CONE = { [0] = 6, 10, 16 }  -- the half angle with a call that reads the look

-- The arena's scan: a grid of ground heights around the first glove.
local CELL = 45
local HALF = 20                   -- cells each way from the middle
local STEP_MAX = 14               -- two cells this far apart in height are not joined
local FLAT_MAX = 10
local POINTS = 24                 -- spawn points and pads together
local SHARED_POINTS = 16          -- the spawns and the pads take these in turn, and the rest are spawns

local SIGHTS = 30                 -- looks through the arena (game.sees) in a frame, for all gloves together
local CARRY_HIGH = 50             -- the garib or the crystal hangs this high above its carrier
local HIDDEN_Y = -20000           -- an object that is not in use waits here

local sqrt, floor, sin, cos = math.sqrt, math.floor, math.sin, math.cos
local PI = 3.14159265

-- ---- State ----

local here = {}                   -- the players in this level
local S = {}                      -- each player's state
local phase = "scan"              -- "scan", "wait", "count", "play" or "end"
local phaseFrom = 0
local rules = nil                 -- the options as the match took them
local lastJoin = 0                 -- the frame the newest player came in
local winners = {}                -- by player, after a match
local endLeft = 0                 -- the time that was left when the match ended
local endFrames = END_FRAMES      -- how long the results show
local sights = 0                  -- looks left in this frame
local feed, feedUntil = "", 0
local boardShown = {}
local legendOn = {}
local lineUntil = {}

-- The scan.
local scan = { row = -HALF, done = false }
local ground = {}                 -- heights by cell
local joined = {}                 -- cells a glove can walk to from the middle
local originX, originY, originZ
local spawns = {}                 -- { x, y, z }
local pads = {}                   -- { x, y, z, kind = "flick"|"ammo"|"armor", flick, look, readyAt, k }
local home = nil                  -- where the garib or the crystal starts
local padsMade = false
local madeFor = -1                -- the option FLICKS the pads were set for

-- Pick-up objects. A level takes 128 in all, and a removed one still counts.
local token = nil                 -- { what, state = "home"|"held"|"ground", x, y, z, k, holder, since }
local mines = {}                  -- { x, y, z, owner, armAt, k }

local function int(x)
  return floor(x + 0.5)
end

local function clock(frames)
  local s = frames // 20
  return (s // 60) .. ":" .. string.format("%02d", s % 60)
end

local function count_here()
  local n = 0
  for p = 0, 15 do
    if here[p] then n = n + 1 end
  end
  return n
end

local function team_of(p)
  local s = S[p]
  return s and s.team or p % 2
end

local function foes(p, q)
  if p == q then return false end
  if rules and rules.teams and team_of(p) == team_of(q) then return false end
  return true
end

local function new_state()
  return { state = "alive", hp = 100, ar = 0, flick = 0, has = {}, clip = {}, spare = {}, nextShot = 0,
           loadUntil = 0, safeUntil = 0, score = 0, kos = 0, lives = 0, held = 0, hx = 0, hz = 1, still = 1000,
           lx = nil, ly = nil, lz = nil, bx = nil, by = nil, bz = nil, hitBy = nil, hitAt = -1000,
           flashUntil = 0, hurtUntil = 0, shotUntil = 0, markUntil = 0, deadAt = 0, pending = false, flying = false,
           tickAt = 0, prev = 0, outAt = 0, ballHit = {} }
end

local function max_hp()
  local h = rules and rules.health or 1
  return h == 0 and 50 or h == 2 and 200 or 100
end

-- A glove's own kit: nothing but its slap.
local function strip(s)
  s.flick = 0
  s.has = {}
  s.clip = {}
  s.spare = {}
  s.loadUntil = 0
  s.ar = 0
  s.hp = max_hp()
  s.kit = nil
end

local function say(p, text, frames)
  if here[p] then game.show(p, text, frames or 40) end
end

local function set_feed(text)
  feed = text
  feedUntil = game.frame() + 80
end

-- A sound of the game's own for player p, or for everyone with -1, and a burst at a place. An older game has neither.
local function sound(p, kind)
  if game.sound then game.sound(p, kind) end
end

local function effect(kind, x, y, z)
  if game.effect then game.effect(kind, x, y, z) end
end

-- ---- Pick-up objects ----

-- With game.move_pickup an object that is taken away only moves out of sight, and the next one of its look is that
-- object again. resting: the numbers of those objects, by look. lookOf: each object's look.
local resting, lookOf = {}, {}

-- Puts an object of the first kind the level has, and gives its number, or nil with none left.
local function put(look, x, y, z, keep)
  local rest = resting[look]
  if rest and #rest > 0 then
    local k = table.remove(rest)
    if game.move_pickup(k, x, y + 8, z) then return k end
  end
  if not keep and 128 - game.pickup_count() <= SPARE_SPAWNS then return nil end
  local kinds = LOOKS[look]
  for i = 1, #kinds do
    if game.spawn_pickup(kinds[i], x, y + 8, z, 0) then
      local k = game.pickup_count() - 1
      lookOf[k] = look
      return k
    end
  end
  return nil
end

local function take_away(k)
  if not k then return end
  if game.move_pickup and lookOf[k] and game.move_pickup(k, originX, HIDDEN_Y, originZ) then
    local look = lookOf[k]
    resting[look] = resting[look] or {}
    table.insert(resting[look], k)
  else
    game.remove_pickup(k)
  end
end

-- No glove takes a pick-up by the game's own rules: the script gives each pad's item itself.
function before_pickup(p, kind)
  return false
end

-- ---- The arena ----

local function cell_key(i, j)
  return (i + HALF) * 100 + (j + HALF)
end

local function scan_rows()
  local last = scan.row + 5
  if last > HALF then last = HALF end
  for i = scan.row, last do
    for j = -HALF, HALF do
      local g = game.ground(originX + i * CELL, originY + 60, originZ + j * CELL)
      if g then ground[cell_key(i, j)] = g end
    end
  end
  scan.row = last + 1
  return scan.row > HALF
end

local function near_height(a, b, most)
  return a and b and a - b <= most and b - a <= most
end

-- The cells a glove can walk to from the middle, then the points: each new point is the flat cell farthest from
-- the points before it. The work is spread over frames: a frame's call may only run so long.
local pick = { stage = 0 }

-- Stage 0: the cells joined to the middle.
local function pick_joined()
  local queue, head = { { 0, 0 } }, 1
  joined[cell_key(0, 0)] = true
  if not ground[cell_key(0, 0)] then ground[cell_key(0, 0)] = originY end
  while head <= #queue do
    local i, j = queue[head][1], queue[head][2]
    head = head + 1
    local g = ground[cell_key(i, j)]
    for d = 1, 4 do
      local ni = i + (d == 1 and 1 or d == 2 and -1 or 0)
      local nj = j + (d == 3 and 1 or d == 4 and -1 or 0)
      if ni >= -HALF and ni <= HALF and nj >= -HALF and nj <= HALF then
        local key = cell_key(ni, nj)
        if not joined[key] and near_height(ground[key], g, STEP_MAX) then
          joined[key] = true
          queue[#queue + 1] = { ni, nj }
        end
      end
    end
  end
  pick.queue, pick.flat, pick.at = queue, {}, 1
end

-- Stage 1: the flat cells, 400 cells a frame. A cell with all its eight neighbors joined and level with it is
-- flat.
local function pick_flat()
  local queue, flat = pick.queue, pick.flat
  local last = pick.at + 399
  if last > #queue then last = #queue end
  for n = pick.at, last do
    local i, j = queue[n][1], queue[n][2]
    local g = ground[cell_key(i, j)]
    local ok = i > -HALF and i < HALF and j > -HALF and j < HALF
    if ok then
      for di = -1, 1 do
        for dj = -1, 1 do
          local key = cell_key(i + di, j + dj)
          if not joined[key] or not near_height(ground[key], g, FLAT_MAX) then ok = false end
        end
      end
    end
    if ok then flat[#flat + 1] = { originX + i * CELL, g, originZ + j * CELL } end
  end
  pick.at = last + 1
  if pick.at <= #queue then return false end
  if #flat < SHARED_POINTS then
    for n = 1, #queue do
      local i, j = queue[n][1], queue[n][2]
      flat[#flat + 1] = { originX + i * CELL, ground[cell_key(i, j)], originZ + j * CELL }
    end
  end
  pick.points, pick.far = { { originX, ground[cell_key(0, 0)], originZ } }, {}
  for n = 1, #flat do pick.far[n] = 1e12 end
  return true
end

-- Stage 2: one point a frame. True when there are no more.
local function pick_point()
  local flat, points, far = pick.flat, pick.points, pick.far
  if #points >= POINTS then return true end
  local newest = points[#points]
  local best, bestFar = nil, -1
  for n = 1, #flat do
    local dx, dz = flat[n][1] - newest[1], flat[n][3] - newest[3]
    local d = dx * dx + dz * dz
    if d < far[n] then far[n] = d end
    if far[n] > bestFar then best, bestFar = n, far[n] end
  end
  if not best or bestFar < CELL * CELL then return true end
  points[#points + 1] = flat[best]
  return false
end

-- Stage 3: the points go to the spawns and the pads in turn. The last ones are spawns for a match of many gloves.
local function pick_done()
  local points = pick.points
  for n = 1, #points do
    if n % 2 == 1 or #points < 4 or n > SHARED_POINTS then
      spawns[#spawns + 1] = points[n]
    else
      pads[#pads + 1] = { x = points[n][1], y = points[n][2], z = points[n][3], readyAt = 0 }
    end
  end
  if #pads > 0 then
    home = pads[#pads]
    pads[#pads] = nil
  else
    home = { x = originX, y = ground[cell_key(0, 0)], z = originZ }
  end
  game.log("flick-fight: level " .. game.level() .. ", " .. #pick.queue .. " cells, " .. #spawns .. " spawns, " ..
           #pads .. " pads")
  pick, ground, joined = nil, {}, {}
end

-- One frame of the work. True when the points are set.
local function pick_points()
  if pick.stage == 0 then
    pick_joined()
    pick.stage = 1
  elseif pick.stage == 1 then
    if pick_flat() then pick.stage = 2 end
  elseif pick_point() then
    pick_done()
    return true
  end
  return false
end

-- What each pad holds. The second pad has armor, the fourth and the sixth ammo, the others flicks in turn. The sixth
-- has a flick when the other pads are too few for every flick of the set.
local function set_pads(flicks)
  local set = PAD_SETS[flicks]
  local turn = 0
  local few = #pads - 3 < #set
  for n = 1, #pads do
    local pad = pads[n]
    local kind = "flick"
    if n == 2 then
      kind = "armor"
    elseif (n == 4 or (n == 6 and not few)) and #set > 0 then
      kind = "ammo"
    elseif #set == 0 then
      kind = "armor"
    end
    if kind == "flick" then
      turn = turn + 1
      pad.flick = set[(turn - 1) % #set + 1]
    else
      pad.flick = nil
    end
    local look = pad.flick or kind
    if pad.look ~= look then
      take_away(pad.k)
      pad.k = nil
    end
    pad.kind, pad.look = kind, look
    pad.readyAt = 0
  end
  padsMade = true
  madeFor = flicks
end

-- An empty pad shows nothing. Without game.move_pickup each return of an item costs one of the level's pick-up objects.
-- With few left, the objects then stay on their pads.
local function empty_pad(pad)
  pad.readyAt = game.frame() + PAD_WAIT[pad.kind]
  if game.move_pickup or 128 - game.pickup_count() > #pads + SPARE_SPAWNS * (token and 4 or 2) then
    take_away(pad.k)
    pad.k = nil
  end
end

local function fill_pads()
  local f = game.frame()
  for n = 1, #pads do
    local pad = pads[n]
    if not pad.k and f >= pad.readyAt then pad.k = put(pad.look, pad.x, pad.y, pad.z, true) end
  end
end

-- ---- Aiming ----

-- The way player p aims: a unit vector in x and z, and the cosine of the half angle a target may be off it.
-- With a game that has game.look, the aim is where the player looks. An older game has no such call
--, and a player in the GLOVE CAM view has no look: the aim is then the way the glove last
-- traveled, and the angle is wider.
local function aim_of(p)
  local s = S[p]
  if game.look then
    local yaw = game.look(p)
    if yaw then return sin(yaw), cos(yaw), cos(LOOK_CONE[rules and rules.aim or 1] * PI / 180) end
  end
  local cone = AIM_CONE[rules and rules.aim or 1]
  local rest = s.still
  if rest > AIM_REST_FRAMES then rest = AIM_REST_FRAMES end
  cone = cone + AIM_REST_MORE * rest / AIM_REST_FRAMES
  return s.hx, s.hz, cos(cone * PI / 180)
end

-- True when nothing of the level stands between two places. An older game shows only the ground, not the walls.
local function clear_way(ax, ay, az, bx, by, bz)
  if game.sees and sights > 0 then
    sights = sights - 1
    return game.sees(ax, ay + 5, az, bx, by + 5, bz)
  end
  local dx, dy, dz = bx - ax, by - ay, bz - az
  local d = sqrt(dx * dx + dz * dz)
  local n = floor(d / 40)
  for i = 1, n - 1 do
    local t = i / n
    local y = ay + dy * t
    local g = game.ground(ax + dx * t, y + 45, az + dz * t)
    if g and g > y + 8 then return false end
  end
  return true
end

local function can_be_hit(q)
  local s = S[q]
  return here[q] and s and s.state == "alive" and not s.pending and
         game.frame() >= s.safeUntil and not game.dying(q)
end

-- The foe that player p's aim is nearest to, within reach, with the cosine of the angle and the distance.
local function target_of(p, reach, minCos, hx, hz, sight)
  local px, py, pz = game.pos(p)
  if not px then return nil end
  local best, bestCos, bestDist
  for q = 0, 15 do
    if here[q] and foes(p, q) and can_be_hit(q) then
      local qx, qy, qz = game.pos(q)
      local dx, dy, dz = qx - px, qy - py, qz - pz
      local d = sqrt(dx * dx + dz * dz)
      if d <= reach and dy < d * 0.9 + 70 and dy > -d * 0.9 - 70 then
        local c = d > 1 and (dx * hx + dz * hz) / d or 1
        if c >= minCos and (not best or c > bestCos) and
           (not sight or clear_way(px, py + 10, pz, qx, qy + 10, qz)) then
          best, bestCos, bestDist = q, c, d
        end
      end
    end
  end
  return best, bestCos, bestDist
end

-- ---- Hits, knockouts and scores ----

local next_flick

-- Player p lets go of the garib or the crystal. It lies where p is. With atHome the garib goes home, and the crystal goes
-- to the spawn point farthest from p.
local function drop_token(p, atHome)
  if not token or token.holder ~= p then return end
  token.holder = nil
  token.since = game.frame()
  local x, y, z = game.pos(p)
  local g = x and not atHome and game.ground(x, y + 20, z)
  if g then
    token.state = "ground"
    token.x, token.y, token.z = x, g, z
  else
    token.state = "home"
    token.x, token.y, token.z = home.x, home.y, home.z
    local far = -1
    for n = 1, x and token.what == "crystal" and #spawns or 0 do
      local at = spawns[n]
      local d = (at[1] - x) ^ 2 + (at[3] - z) ^ 2
      if d > far and not at.bad then
        token.x, token.y, token.z, far = at[1], at[2], at[3], d
      end
    end
  end
  take_away(token.k)
  token.k = put(token.what, token.x, token.y, token.z, true)
  game.tint_ball(p)
  local s = S[p]
  if token.what == "crystal" and s then
    s.has[SHARD], s.clip[SHARD], s.spare[SHARD] = nil, nil, nil
    if s.flick == SHARD then
      s.flick = 0
      next_flick(s)
    end
  end
end

-- The game's own hit, for its look: the glove reels and lets go of its ball. game.place can't move a glove that holds
-- its ball away from it.
local function reel(p)
  game.set_health(p, 3)
  game.no_hurt(false)
  game.hurt(p)
  game.no_hurt(true)
end

local clear_mines

local function knocked_out(q, by, natural)
  local s = S[q]
  if s.state ~= "alive" then return end
  local f = game.frame()
  drop_token(q, natural)
  local x, y, z = game.pos(q)
  if x and not natural then effect("stars", x, y + 15, z) end
  s.state = "dead"
  s.deadAt = f
  if not natural then
    if rules.scenario == COUNTED and s.lives <= 1 then
      s.pending = true
    else
      s.flying = true
      game.freeze(q, true)
      reel(q)
      game.push(q, 0, 14, 0)
    end
  end
  if by and here[by] and foes(by, q) then
    S[by].score = S[by].score + 1
    S[by].kos = S[by].kos + 1
    set_feed("{" .. by .. "} KO {" .. q .. "}")
    say(by, "KO", 30)
    sound(by, "good")
  else
    s.score = s.score - 1
    set_feed("KO {" .. q .. "}")
  end
  sound(q, "bad")
  if rules.scenario == COUNTED then
    s.lives = s.lives - 1
    if s.lives <= 0 then
      s.outAt = f
      clear_mines(q)
    end
  end
  strip(s)
  s.hp = 0
end

-- Takes points from player q. by is the player who did it, or nil.
local function hurt(q, points, by)
  local s = S[q]
  if not can_be_hit(q) then return false end
  local f = game.frame()
  if rules.scenario == GLASS then points = 1000 end
  if by ~= q then
    s.hitBy, s.hitAt = by, f
    s.hurtUntil = f + HURT_FRAMES
  end
  s.flashUntil = f + 4
  if s.ar > 0 and points < 1000 then
    local soak = points
    if soak > s.ar then soak = s.ar end
    s.ar = s.ar - soak
    points = points - soak
  end
  s.hp = s.hp - points
  if s.hp <= 0 then
    knocked_out(q, by, false)
  end
  return true
end

local function tracer(p, q, color)
  game.line(p, p, q, color)
  lineUntil[p] = game.frame() + 3
end

-- Player p's flick shoots once.
local function shoot(p, n)
  local s, w = S[p], FLICK[n]
  local f = game.frame()
  s.nextShot = f + w.wait
  s.safeUntil = 0
  s.shotUntil = f + SHOT_FRAMES
  if w.clip > 0 then
    s.clip[n] = s.clip[n] - 1
  end
  local hx, hz, minCos = aim_of(p)
  local q, c, d = target_of(p, w.reach, minCos, hx, hz, true)
  if not q then return end
  -- The chance falls with the distance and with the angle off the aim. A glove in the air is harder to hit.
  local off = minCos < 1 and (1 - c) / (1 - minCos) or 0
  local far = d / w.reach
  local chance = w.sure * (1 - 0.45 * far) * (1 - 0.4 * off)
  if not game.on_ground(q) then chance = chance * 0.8 end
  if game.random() >= chance then return end
  local points = w.hurt
  if w.near and d > w.near then
    points = w.hurt - (w.hurt - w.far_hurt) * (d - w.near) / (w.reach - w.near)
  end
  tracer(p, q, w.color)
  s.markUntil = f + SHOT_FRAMES + 2
  if f >= s.tickAt then
    s.tickAt = f + 4
    sound(p, "tick")
  end
  hurt(q, points, p)
end

local function blast(m)
  for q = 0, 15 do
    if here[q] and S[q].state == "alive" then
      local x, y, z = game.pos(q)
      local dx, dy, dz = x - m.x, y - m.y, z - m.z
      local d = sqrt(dx * dx + dy * dy + dz * dz)
      if d < MINES.blast and (q == m.owner or not here[m.owner] or foes(m.owner, q)) then
        local push = 12 / (d + 10)
        game.push(q, dx * push, 14, dz * push)
        hurt(q, MINES.hurt * (1 - d / MINES.blast) + 10, here[m.owner] and m.owner or nil)
        say(q, "BOOM", 20)
      end
    end
  end
  take_away(m.k)
  effect("explosion", m.x, m.y + 15, m.z)
end

local function lay_mine(p)
  local s = S[p]
  local f = game.frame()
  local x, y, z = game.pos(p)
  local g = game.ground(x, y + 20, z)
  if not g then return end
  s.nextShot = f + FLICK[MINE].wait
  s.spare[MINE] = s.spare[MINE] - 1
  local own, first = 0, nil
  for i = 1, #mines do
    if mines[i].owner == p then
      own = own + 1
      first = first or i
    end
  end
  if own >= MINES.each then
    take_away(mines[first].k)
    table.remove(mines, first)
  end
  -- The mine stands on the ground until it is armed. Without game.move_pickup it sits in the ground from the start.
  local k = put("mine", x, game.move_pickup and g or g - MINES.sunk, z, false)
  mines[#mines + 1] = { x = x, y = g, z = z, owner = p, armAt = f + MINES.arm, k = k }
end

local function run_mines()
  local f = game.frame()
  local i = 1
  while i <= #mines do
    local m = mines[i]
    local trip = false
    if f == m.armAt and m.k and game.move_pickup then game.move_pickup(m.k, m.x, m.y + 8 - MINES.sunk, m.z) end
    if f >= m.armAt then
      for q = 0, 15 do
        if here[q] and S[q].state == "alive" and can_be_hit(q) then
          local x, y, z = game.pos(q)
          local dx, dy, dz = x - m.x, y - m.y, z - m.z
          if dx * dx + dy * dy + dz * dz < MINES.trip * MINES.trip then trip = true end
        end
      end
    end
    if trip then
      table.remove(mines, i)
      blast(m)
    else
      i = i + 1
    end
  end
end

-- Takes player p's mines out of the arena, or every mine without p.
function clear_mines(p)
  for i = #mines, 1, -1 do
    if not p or mines[i].owner == p then
      take_away(mines[i].k)
      table.remove(mines, i)
    end
  end
end

-- A glove's slap hits the foe in front of it. A glove with the garib can't attack. The script reads B itself: the
-- game tells of a slap only when the glove slaps its ball.
local SLAP_WAIT = 12
local function slap(p)
  if token and token.what == "garib" and token.holder == p then return end
  local hx, hz = aim_of(p)
  local q = target_of(p, SLAP_REACH, 0.2, hx, hz, false)
  S[p].safeUntil = 0
  S[p].nextSlap = game.frame() + SLAP_WAIT
  if q then
    local px, py, pz = game.pos(p)
    local qx, qy, qz = game.pos(q)
    local dx, dz = qx - px, qz - pz
    local d = sqrt(dx * dx + dz * dz) + 1
    game.push(q, dx / d * 8, 4, dz / d * 8)
    hurt(q, SLAP_HURT, p)
  end
end

-- A death that the game made itself: a fall, or ground that kills.
function on_death(p)
  if not here[p] or not S[p] or phase ~= "play" then return end
  local s = S[p]
  if s.state ~= "alive" then return end
  local by = nil
  if s.hitBy and game.frame() - s.hitAt <= CREDIT_FRAMES then by = s.hitBy end
  -- A glove that dies by itself right after it came back stood on ground that kills.
  if not by and s.cameAt and s.cameFrom and game.frame() - s.cameAt <= BAD_SPAWN_FRAMES then s.cameFrom.bad = true end
  knocked_out(p, by, true)
end

-- ---- Coming back ----

-- The spawn point farthest from the other gloves, and from the points where others come back now. used counts the
-- gloves that got each point in this frame: a point gets its second glove when no other is left.
local function spawn_for(p, used)
  local best, bestFar = 1, -1
  local least = used and 1e9 or 0
  for n = 1, used and #spawns or 0 do
    if (used[n] or 0) < least then least = used[n] or 0 end
  end
  -- A point where a glove died as it came back is bad. It is used only when no other is left.
  local good = 0
  for n = 1, #spawns do
    if not spawns[n].bad then good = good + 1 end
  end
  for n = 1, #spawns do
    if (not used or (used[n] or 0) <= least) and (good < 2 or not spawns[n].bad) then
      local far = 1e12
      for q = 0, 15 do
        if here[q] and q ~= p and S[q] and (S[q].state == "alive" or S[q].goal) then
          local x, _, z = game.pos(q)
          local goal = S[q].goal
          if goal then x, z = goal[1], goal[3] end
          local dx, dz = x - spawns[n][1], z - spawns[n][3]
          local d = dx * dx + dz * dz
          if d < far then far = d end
        end
      end
      if far > bestFar then best, bestFar = n, far end
    end
  end
  if used then used[best] = (used[best] or 0) + 1 end
  return spawns[best]
end

-- game.place moves a glove in a straight line, and a wall on the way stops it. So the script flies a
-- glove to its new spawn point: up, over the arena and down. The game's own death has no such limit, but it takes 7
-- seconds. It is for a fall, and for a flight that a wall stops: the script then holds the glove at its new spawn
-- point from MOVE_AFTER frames into the death until the game gives it back.
local MOVE_AFTER = 20

-- One frame of player p's flight. Gives true at its end, and false when walls are in the way. Its legs: 1 up, 2 over
-- the arena, 3 down.
local function fly(p)
  local s = S[p]
  local goal = s.goal
  local x, y, z = game.pos(p)
  if not s.leg then
    s.leg, s.flown, s.stuck = 1, 0, 0
    s.top = (y > goal[2] and y or goal[2]) + FLY_HIGH
    s.nx = nil
  end
  -- The glove is not where the last step put it: something stopped it.
  local stopped = s.nx and (x - s.nx) ^ 2 + (y - s.ny) ^ 2 + (z - s.nz) ^ 2 > 25 * 25
  -- A glove in the air falls up to 15 between two steps.
  if s.leg == 1 and (y >= s.top - 25 or stopped) then
    s.leg, s.top, stopped = 2, y, false
  end
  local far = (goal[1] - x) ^ 2 + (goal[3] - z) ^ 2
  if s.leg == 2 and far < (stopped and 60 * 60 or 15 * 15) then s.leg, stopped = 3, false end
  if stopped then s.stuck = s.stuck + 1 end
  if s.leg == 3 and y < goal[2] + 30 and far < 60 * 60 then return true end
  s.flown = s.flown + 1
  if s.stuck > 3 or s.flown > FLY_MOST then return false end
  if game.has_ball(p) then
    reel(p)
    return nil
  end
  local tx, ty, tz = x, s.top, z
  if s.leg == 2 then
    tx, tz = goal[1], goal[3]
  elseif s.leg == 3 then
    tx, ty, tz = goal[1], goal[2] + 12, goal[3]
  end
  local dx, dy, dz = tx - x, ty - y, tz - z
  local d = sqrt(dx * dx + dy * dy + dz * dz)
  if d > FLY_STEP then dx, dy, dz = dx * FLY_STEP / d, dy * FLY_STEP / d, dz * FLY_STEP / d end
  s.nx, s.ny, s.nz = x + dx, y + dy, z + dz
  game.place(p, s.nx, s.ny, s.nz)
  return nil
end

-- Player p goes to a new place: at a match's start, or after a late join.
local function send_away(p, used)
  local s = S[p]
  s.state = "dead"
  s.pending = false
  s.flying = true
  s.leg = nil
  s.deadAt = game.frame() - DOWN_FRAMES
  s.goal = spawn_for(p, used)
  s.hp = 0
end

local function bring_back(p)
  local s = S[p]
  s.state = "alive"
  s.pending, s.flying, s.leg = false, false, nil
  if phase == "play" then game.freeze(p, false) end
  s.cameFrom, s.cameAt = s.goal, game.frame()
  s.goal = nil
  s.hp = max_hp()
  s.safeUntil = game.frame() + SAFE_FRAMES
  s.lx = nil
  s.still = 1000
  s.hitBy = nil
end

local function set_out(p, on)
  game.set_out(p, on)
  if game.hide_name then game.hide_name(p, on) end
  if not on then
    game.camera(p)
    S[p].eye = nil
  end
end

-- ---- A match ----

local function read_rules()
  local length = opt_length()
  rules = {
    scenario = opt_scenario(), flicks = opt_flicks(), lives = opt_lives(), health = opt_health(),
    teams = opt_teams() == 1, radar = opt_radar() == 1, aim = opt_aim(),
    time = length == 0 and 5 * 1200 or length == 1 and 10 * 1200 or length == 2 and 20 * 1200 or nil,
    kos = length == 3 and 5 or length == 4 and 10 or length == 5 and 20 or nil,
  }
end

local function clear_token()
  if token then
    if token.holder then game.tint_ball(token.holder) end
    take_away(token.k)
  end
  token = nil
end

local function start_count()
  read_rules()
  phase = "count"
  phaseFrom = game.frame()
  winners = {}
  clear_mines()
  clear_token()
  if not padsMade or madeFor ~= rules.flicks then set_pads(rules.flicks) end
  for n = 1, #pads do pads[n].readyAt = 0 end
  fill_pads()
  local used = {}
  local turn = 0
  for p = 0, 15 do
    if here[p] then
      local s = S[p]
      s.team, turn = turn % 2, turn + 1
      set_out(p, false)
      s.score, s.kos, s.held = 0, 0, 0
      s.lives = rules.scenario == COUNTED and rules.lives or 0
      strip(s)
      send_away(p, used)
      game.freeze(p, true)
    end
  end
  if rules.scenario == KEEPER or rules.scenario == CRYSTAL then
    local what = rules.scenario == KEEPER and "garib" or "crystal"
    token = { what = what, state = "home", x = home.x, y = home.y, z = home.z, since = game.frame() }
    token.k = put(what, home.x, home.y, home.z, true)
  end
end

local function start_play()
  phase = "play"
  phaseFrom = game.frame()
  for p = 0, 15 do
    if here[p] then
      game.freeze(p, false)
      say(p, "GO", 20)
    end
  end
  sound(-1, "checkpoint")
end

-- A side's points: a team's, or a player's. In GARIB KEEPER they are the frames with the garib.
local function points_of(p)
  if rules.scenario == KEEPER then return S[p].held end
  return S[p].score
end

local function side_points(side)
  if not rules.teams then return here[side] and points_of(side) or nil end
  local sum, any = 0, false
  for p = 0, 15 do
    if here[p] and team_of(p) == side then
      sum = sum + points_of(p)
      any = true
    end
  end
  return any and sum or nil
end

local function side_of(p)
  return rules.teams and team_of(p) or p
end

local function sides()
  return rules.teams and 1 or 15
end

-- The sides that still have a glove in play, in COUNTED OUT.
local function sides_in_play()
  local n, last = 0, nil
  for side = 0, sides() do
    local alive = false
    for p = 0, 15 do
      if here[p] and side_of(p) == side and S[p].lives > 0 then alive = true end
    end
    if alive then n, last = n + 1, side end
  end
  return n, last
end

local function end_match(winSide)
  local played = game.frame() - phaseFrom
  endLeft = rules.time and rules.time - played or 0
  endFrames = played // 4
  if endFrames < END_LEAST then endFrames = END_LEAST elseif endFrames > END_FRAMES then endFrames = END_FRAMES end
  phase = "end"
  phaseFrom = game.frame()
  if not winSide then
    local best = nil
    for side = 0, sides() do
      local pts = side_points(side)
      if pts and (not best or pts > best) then best = pts end
    end
    for p = 0, 15 do
      if here[p] and side_points(side_of(p)) == best then winners[p] = true end
    end
  else
    for p = 0, 15 do
      if here[p] and side_of(p) == winSide then winners[p] = true end
    end
  end
  local n = 0
  for p = 0, 15 do
    if winners[p] then n = n + 1 end
  end
  local draw = not rules.teams and n > 1
  for p = 0, 15 do
    if here[p] then
      game.freeze(p, true)
      say(p, draw and winners[p] and "DRAW" or winners[p] and "YOU WIN" or "YOU LOSE", endFrames)
      sound(p, winners[p] and "life" or "bad")
    end
  end
  clear_mines()
end

local function check_end()
  local f = game.frame()
  if rules.scenario == COUNTED then
    local n, last = sides_in_play()
    if n <= 1 then
      end_match(last)
      return
    end
  end
  if rules.time and f - phaseFrom >= rules.time then
    end_match(nil)
    return
  end
  if rules.kos then
    local need = rules.scenario == KEEPER and rules.kos * KEEPER_POINT or rules.kos
    for side = 0, sides() do
      local pts = side_points(side)
      if pts and pts >= need then
        end_match(side)
        return
      end
    end
  end
end

-- ---- Pads, the garib and the crystal ----

-- True when the flick in hand has no shot left.
local function is_dry(s)
  local n = s.flick
  if n == 0 then return true end
  if n == MINE then return s.spare[n] == 0 end
  return FLICK[n].clip > 0 and s.clip[n] + s.spare[n] == 0
end

local function give_flick(s, n)
  local w = FLICK[n]
  if not s.has[n] then
    s.has[n] = true
    s.clip[n] = w.clip
    s.spare[n] = n == MINE and w.pad or w.pad - w.clip
    if s.spare[n] < 0 then s.spare[n] = 0 end
    if n == SHARD or is_dry(s) then
      s.flick = n
      s.loadUntil = 0
    end
  else
    s.spare[n] = s.spare[n] + w.pad
  end
  if w.most > 0 and s.spare[n] > w.most then s.spare[n] = w.most end
end

local function run_pads(p, x, y, z)
  local s = S[p]
  local f = game.frame()
  for n = 1, #pads do
    local pad = pads[n]
    local dx, dy, dz = x - pad.x, y - pad.y, z - pad.z
    if dx * dx + dz * dz < PAD_REACH * PAD_REACH and dy > -30 and dy < 50 then
      if f < pad.readyAt then
        -- A glove on an empty pad sees the time until the item is back.
        if f % 5 == 0 and pad.readyAt - f < PAD_WAIT[pad.kind] - 30 then say(p, clock(pad.readyAt - f + 19), 10) end
      else
        local took = false
        if pad.kind == "flick" then
          local w = FLICK[pad.flick]
          if not s.has[pad.flick] or w.most == 0 or s.spare[pad.flick] < w.most then
            if not (s.has[pad.flick] and w.most == 0) then
              give_flick(s, pad.flick)
              say(p, FLICK_LABEL[pad.flick], 30)
              took = true
            end
          end
        elseif pad.kind == "ammo" then
          for k = 1, #FLICK do
            local w = FLICK[k]
            if s.has[k] and w.most > 0 and s.spare[k] < w.most then
              give_flick(s, k)
              took = true
            end
          end
          if took then say(p, "AMMO", 30) end
        elseif s.ar < ARMOR_MAX then
          s.ar = ARMOR_MAX
          say(p, "ARMOR", 30)
          took = true
        end
        if took then
          sound(p, "pickup")
          empty_pad(pad)
        end
      end
    end
  end
end

local function run_token()
  if not token then return end
  local f = game.frame()
  if token.holder then
    if token.what == "garib" then S[token.holder].held = S[token.holder].held + 1 end
    if token.k then
      local x, y, z = game.pos(token.holder)
      game.move_pickup(token.k, x, y + CARRY_HIGH, z)
    end
    return
  end
  if token.state == "ground" and f - token.since >= TOKEN_REST then
    take_away(token.k)
    token.state = "home"
    token.x, token.y, token.z = home.x, home.y, home.z
    token.k = put(token.what, home.x, home.y, home.z, true)
    token.since = f
  end
  if f - token.since < 20 then return end
  for p = 0, 15 do
    if here[p] and S[p].state == "alive" and not S[p].pending then
      local x, y, z = game.pos(p)
      local dx, dy, dz = x - token.x, y - token.y, z - token.z
      if dx * dx + dz * dz < PAD_REACH * PAD_REACH and dy > -30 and dy < 50 then
        -- It hangs above its carrier. Without game.move_pickup the carrier's ball glows in its place.
        if not game.move_pickup then
          take_away(token.k)
          token.k = nil
          game.tint_ball(p, 0xFFE000)
        end
        token.holder = p
        token.state = "held"
        S[p].run = nil
        sound(p, "pickup")
        if token.what == "garib" then
          say(p, "LUCKY GARIB", 30)
        else
          give_flick(S[p], SHARD)
          say(p, FLICK_LABEL[SHARD], 30)
        end
        set_feed("{" .. p .. "} " .. (token.what == "garib" and "LUCKY GARIB" or "CRYSTAL"))
        return
      end
    end
  end
end

-- ---- A player's frame ----

function next_flick(s)
  for step = 1, #FLICK do
    local n = (s.flick + step - 1) % #FLICK + 1
    if s.has[n] then
      if n ~= s.flick then s.loadUntil = 0 end
      s.flick = n
      return
    end
  end
end

local function run_player(p)
  local s = S[p]
  local f = game.frame()
  local x, y, z = game.pos(p)
  -- The way the glove travels.
  if s.lx then
    local dx, dz = x - s.lx, z - s.lz
    local d2 = dx * dx + dz * dz
    if d2 > 2.25 and d2 < 3600 then
      local d = sqrt(d2)
      local hx, hz = s.hx * 0.35 + dx / d * 0.65, s.hz * 0.35 + dz / d * 0.65
      local h = sqrt(hx * hx + hz * hz)
      if h > 0.01 then s.hx, s.hz = hx / h, hz / h end
      s.still = 0
    else
      s.still = s.still + 1
    end
  end
  s.lx, s.ly, s.lz = x, y, z
  local held = game.buttons(p) or 0
  local pressed = held & ~s.prev
  s.prev = held
  legendOn[p] = held & 0x0020 ~= 0
  if phase ~= "play" or s.state ~= "alive" or s.pending then return end
  -- A level too small for pads: a glove has the pads' flicks when it comes into play.
  if #pads == 0 and not s.kit then
    s.kit = true
    local set = PAD_SETS[rules.flicks]
    for i = 1, #set do give_flick(s, set[i]) end
    if set[1] then s.flick = set[1] end
  end
  run_pads(p, x, y, z)
  -- In GLOVE CAM the radar shows the foe that a shot would go to.
  if opt_view() == 0 then
    s.aimed = nil
  elseif (f + p) % 3 == 0 then
    local hx, hz, minCos = aim_of(p)
    s.aimed = s.flick > 0 and target_of(p, FLICK[s.flick].reach, minCos, hx, hz, true) or nil
  end
  -- R picks the next flick.
  if pressed & 0x0010 ~= 0 then next_flick(s) end
  -- B slaps, unless the glove holds its ball: B then throws it.
  if pressed & 0x4000 ~= 0 and f >= (s.nextSlap or 0) and not game.has_ball(p) then slap(p) end
  local n = s.flick
  local keeper = token and token.what == "garib" and token.holder == p
  if n > 0 and not keeper then
    local w = FLICK[n]
    -- A reload ends, or an empty clip starts one.
    if w.clip > 0 then
      if s.loadUntil > 0 and f >= s.loadUntil then
        local take = w.clip - s.clip[n]
        if take > s.spare[n] then take = s.spare[n] end
        s.clip[n] = s.clip[n] + take
        s.spare[n] = s.spare[n] - take
        s.loadUntil = 0
      elseif s.loadUntil == 0 and s.clip[n] == 0 and s.spare[n] > 0 then
        s.loadUntil = f + w.load
      end
    end
    -- Z shoots. By the game's own rules it also lets go of a ball that the glove holds.
    local pull = w.hold and held & 0x2000 ~= 0 or pressed & 0x2000 ~= 0
    if pull and f >= s.nextShot and s.loadUntil == 0 then
      if n == MINE then
        if s.spare[MINE] > 0 then lay_mine(p) end
      elseif w.clip == 0 or s.clip[n] > 0 then
        shoot(p, n)
        -- The crystal leaves with its last shot.
        if n == SHARD and s.has[SHARD] and is_dry(s) then drop_token(p, true) end
      end
    end
  end
  -- A thrown or slapped ball hurts the foe it hits.
  local bx, by, bz = game.ball_pos(p)
  if bx and s.bx and not game.has_ball(p) and f >= s.safeUntil then
    local vx, vy, vz = bx - s.bx, by - s.by, bz - s.bz
    local v2 = vx * vx + vy * vy + vz * vz
    -- A step of more than BALL.jump is the game putting the ball somewhere, not a flight.
    if v2 >= BALL.speed * BALL.speed and v2 < BALL.jump * BALL.jump then
      for q = 0, 15 do
        if here[q] and foes(p, q) and can_be_hit(q) and (s.ballHit[q] or 0) <= f then
          local qx, qy, qz = game.pos(q)
          local dx, dy, dz = qx - bx, qy + 8 - by, qz - bz
          if dx * dx + dy * dy + dz * dz < BALL.reach * BALL.reach then
            s.ballHit[q] = f + 30
            game.push(q, vx * 0.8, 5, vz * 0.8)
            hurt(q, BALL.hurt, p)
          end
        end
      end
    end
  end
  s.bx, s.by, s.bz = bx, by, bz
end

-- A knocked out player: the flight or the game's death, then the way back at a spawn point, or out of the match.
local function run_dead(p)
  local s = S[p]
  local f = game.frame()
  if f < s.deadAt then return end
  local dying = game.dying(p)
  local last = phase == "play" and rules.scenario == COUNTED and s.lives <= 0
  if last and not s.pending and f - s.deadAt >= OUT_FRAMES then
    s.state = "out"
    set_out(p, true)
    say(p, "OUT", 60)
    return
  end
  if s.flying then
    if dying then
      -- The game's own death came first, or the level's opening still holds a new glove.
      s.flying = false
    else
      if f - s.deadAt < DOWN_FRAMES then return end
      s.goal = s.goal or spawn_for(p, nil)
      local done = s.goal and fly(p)
      if done then
        bring_back(p)
      elseif done == false then
        s.flying, s.leg = false, nil
        s.pending = true
        s.deadAt = f
      end
      return
    end
  end
  if s.pending then
    if dying then
      s.pending = false
    elseif not game.kill(p) and f - s.deadAt > 100 then
      s.pending = false
      bring_back(p)
    end
    return
  end
  if dying then
    if f - s.deadAt >= MOVE_AFTER then
      if last then return end
      s.goal = s.goal or spawn_for(p, nil)
      if s.goal then game.place(p, s.goal[1], s.goal[2] + 12, s.goal[3]) end
    end
    return
  end
  if f - s.deadAt < RESPAWN_FRAMES then return end
  bring_back(p)
end

-- An out player's camera stands behind a player in play, and behind another one every 10 seconds. It comes nearer when
-- a wall is in the way.
local WATCH_FAR = { 150, 90, 45 }

local function run_out(p)
  local s = S[p]
  local cut = false
  if not (s.eye and here[s.eye] and S[s.eye].state ~= "out" and game.frame() < s.eyeUntil) then
    local eye = nil
    for step = 1, 16 do
      local q = ((s.eye or p) + step) % 16
      if not eye and q ~= p and here[q] and S[q].state == "alive" then eye = q end
    end
    if not eye then return end
    s.eye, s.eyeUntil, cut = eye, game.frame() + 200, true
  end
  local x, y, z = game.pos(s.eye)
  local yaw = game.look and game.look(s.eye)
  local hx, hz = S[s.eye].hx, S[s.eye].hz
  if yaw then hx, hz = sin(yaw), cos(yaw) end
  -- The way of the camera turns slowly.
  if cut then s.camx, s.camz = hx, hz end
  s.camx, s.camz = s.camx + (hx - s.camx) * 0.15, s.camz + (hz - s.camz) * 0.15
  local far
  for i = 1, #WATCH_FAR do
    far = WATCH_FAR[i]
    if not game.sees or sights < 1 then break end
    sights = sights - 1
    if game.sees(x, y + 20, z, x - s.camx * (far + 10), y + 25 + far * 0.45, z - s.camz * (far + 10)) then break end
  end
  s.camfar = cut and far or s.camfar + (far - s.camfar) * (far < s.camfar and 0.6 or 0.1)
  far = s.camfar
  game.camera(p, x - s.camx * far, y + 25 + far * 0.4, z - s.camz * far, x + s.camx * 40, y + 20, z + s.camz * 40)
end

-- ---- The screen ----

local FULL_BOARD = 4              -- a match of more players has a short board in play

local function board_line(n, text)
  if boardShown[n] ~= text then
    boardShown[n] = text
    game.board(n, text)
  end
end

local function draw_board()
  local f = game.frame()
  if phase == "scan" or phase == "wait" or not rules then
    board_line(1, "FLICK FIGHT")
    for n = 2, 8 do board_line(n, "") end
    return
  end
  local head = SCENARIO_NAME[rules.scenario]
  if rules.time then
    local left = phase == "play" and rules.time - (f - phaseFrom) or phase == "count" and rules.time or endLeft
    if left < 0 then left = 0 end
    head = head .. "  " .. clock(left)
  elseif rules.kos then
    head = head .. "  TO " .. (rules.scenario == KEEPER and clock(rules.kos * KEEPER_POINT) or rules.kos)
  end
  board_line(1, head)
  local list = {}
  for p = 0, 15 do
    if here[p] then list[#list + 1] = p end
  end
  table.sort(list, function(a, b)
    local pa, pb = points_of(a), points_of(b)
    if rules.scenario == COUNTED and S[a].lives ~= S[b].lives then return S[a].lives > S[b].lives end
    if pa ~= pb then return pa > pb end
    return a < b
  end)
  local row = 2
  if rules.teams then
    local red, blue = side_points(0) or 0, side_points(1) or 0
    if rules.scenario == KEEPER then
      board_line(2, "RED " .. clock(red) .. "  BLUE " .. clock(blue))
    else
      board_line(2, "RED " .. red .. "  BLUE " .. blue)
    end
    row = 3
  end
  -- In play a big match shows the first three. Each player's own points are above the radar then (draw_hud).
  local most = phase == "play" and #list > FULL_BOARD and 3 or 8 - row
  for i = 1, 8 - row do
    local p = i <= most and list[i]
    local text = ""
    if p then
      local s = S[p]
      local mark = phase == "end" and winners[p] and "* " or token and token.holder == p and "+ " or "  "
      if rules.teams then mark = (team_of(p) == 0 and "R" or "B") .. mark end
      if rules.scenario == KEEPER then
        text = mark .. "{" .. p .. "} " .. clock(s.held)
      elseif rules.scenario == COUNTED then
        text = mark .. "{" .. p .. "} " .. (s.lives > 0 and "*" .. s.lives or "OUT") .. "  " .. s.kos
      else
        text = mark .. "{" .. p .. "} " .. s.score
      end
    end
    board_line(row + i - 1, text)
  end
  board_line(8, f < feedUntil and feed or "")
end

-- A big match has a short board, and then the line starts with the player's own points.
local function status_of(p, big)
  local s = S[p]
  local gap = big and " " or "  "
  local text = big and "YOU " .. (rules.scenario == KEEPER and clock(s.held) or s.score) .. "  " or ""
  if s.state ~= "alive" then return s.state == "dead" and phase == "play" and text .. "KO" or "" end
  -- Rounded up: a glove in play never shows HP 0.
  text = text .. "HP " .. math.ceil(s.hp) .. gap .. "AR " .. int(s.ar) .. gap
  if token and token.what == "garib" and token.holder == p then
    return text .. "LUCKY GARIB"
  end
  local n = s.flick
  if n == 0 then return text .. "SLAP" end
  local w = FLICK[n]
  if n == MINE then
    text = text .. "MINE " .. s.spare[n]
  elseif w.clip == 0 then
    text = text .. w.name
  else
    text = text .. w.name .. " " .. (s.loadUntil > 0 and "-" or s.clip[n]) .. "/" .. s.spare[n]
  end
  -- The letters of every flick that the glove carries.
  local marks, many = "", 0
  for k = 1, #FLICK do
    if s.has[k] then marks, many = marks .. FLICK[k].mark, many + 1 end
  end
  return many > 1 and text .. gap .. marks or text
end

local HUD_ITEMS = game.effect and 96 or 32  -- for all screens together: a game with game.effect takes 96
local RADAR_X, RADAR_Y, RADAR_HALF, RADAR_REACH = 286, 122, 24, 800

-- The way player p looks, as x and z. Without a look it is the level's north.
local function view_of(p)
  local yaw = game.look and game.look(p)
  if yaw then return sin(yaw), cos(yaw), true end
  return 0, -1, false
end

-- A dot for the place dx, dz away from player p. fx, fz is the way that is up on the radar.
local function radar_dot(p, dx, dz, fx, fz, color, size)
  local right = (dz * fx - dx * fz) * RADAR_HALF / RADAR_REACH
  local up = (dx * fx + dz * fz) * RADAR_HALF / RADAR_REACH
  if right > RADAR_HALF then right = RADAR_HALF elseif right < -RADAR_HALF then right = -RADAR_HALF end
  if up > RADAR_HALF then up = RADAR_HALF elseif up < -RADAR_HALF then up = -RADAR_HALF end
  -- A box at a place that is not a whole number stops the game.
  game.hud_box(p, RADAR_X + int(right), RADAR_Y - int(up), size or 3, size or 3, color, 255)
end

-- Player p's radar: the garib or the crystal, or the glove that has it, then the nearest gloves, most dots in all. The
-- foe that hit p last is white for a moment. Gives the number of dots.
local function draw_radar(p, most)
  local f = game.frame()
  local px, _, pz = game.pos(p)
  local fx, fz = view_of(p)
  local list, drawn = {}, 0
  if token and not token.holder then
    radar_dot(p, token.x - px, token.z - pz, fx, fz, 0xFFE000)
    most, drawn = most - 1, 1
  end
  for q = 0, 15 do
    if q ~= p and here[q] and S[q].state == "alive" then
      local x, _, z = game.pos(q)
      local dx, dz = x - px, z - pz
      local d = token and token.holder == q and -1 or dx * dx + dz * dz
      local at = #list + 1
      while at > 1 and list[at - 1][1] > d do at = at - 1 end
      if at <= most then table.insert(list, at, { d, q, dx, dz }) end
    end
  end
  for i = 1, #list < most and #list or most do
    local d, q, dx, dz = list[i][1], list[i][2], list[i][3], list[i][4]
    local color = d < 0 and 0xFFE000 or foes(p, q) and 0xFF3030 or 0x40FF40
    if f < S[p].hurtUntil and S[p].hitBy == q then color = 0xFFFFFF end
    radar_dot(p, dx, dz, fx, fz, color, S[p].aimed == q and 5 or 3)
    drawn = drawn + 1
  end
  return drawn
end

-- The red bar on the side of player p's screen that faces the foe q.
local function draw_hurt(p, q)
  local fx, fz, looks = view_of(p)
  if not looks then return 0 end
  local px, _, pz = game.pos(p)
  local x, _, z = game.pos(q)
  local dx, dz = x - px, z - pz
  local right, up = dz * fx - dx * fz, dx * fx + dz * fz
  local side, ahead = right < 0 and -right or right, up < 0 and -up or up
  if side > ahead then
    game.hud_box(p, right > 0 and 315 or 5, 120, 10, 240, 0xFF0000, 190)
  else
    game.hud_box(p, 160, up > 0 and 5 or 235, 320, 10, 0xFF0000, 190)
  end
  return 1
end

-- What a hit or a shot shows on player p's screen for a moment. Gives the items it used, 4 at most.
local function draw_moment(p)
  local s = S[p]
  local f = game.frame()
  local n = 0
  if s.state ~= "alive" then return n end
  if f < s.flashUntil then
    game.hud_box(p, 160, 120, 320, 240, 0xFF0000, 70)
    n = 1
  elseif f < s.safeUntil then
    game.hud_box(p, 160, 120, 320, 240, 0xFFFFFF, 40)
    n = 1
  end
  if f < s.hurtUntil and s.hitBy and here[s.hitBy] then n = n + draw_hurt(p, s.hitBy) end
  if f < s.shotUntil and s.flick > 0 and opt_view() == 0 then
    game.hud_box(p, 160, 171, 4, 86, FLICK[s.flick].color, 230)
    n = n + 1
  end
  if f < s.markUntil and opt_view() == 0 then
    game.hud_text(p, 160, 120, "+", 0xFF2020, 2)
    n = n + 1
  end
  return n
end

-- The most needed items come first.
local function draw_hud()
  local f = game.frame()
  local first = opt_view() == 0
  local n = count_here()
  game.hud_clear()
  local left = HUD_ITEMS
  local big = phase == "play" and n > FULL_BOARD
  local living = {}
  for p = 0, 15 do
    if here[p] and S[p].state ~= "out" then
      game.hud_text(p, 144, 231, status_of(p, big), 0xFFFFFF, 1)
      left = left - 1
      if S[p].state == "alive" then
        living[#living + 1] = p
      elseif phase == "play" and left > 0 then
        game.hud_box(p, 160, 120, 320, 240, 0x200000, 120)
        left = left - 1
      end
    end
  end
  if phase ~= "play" or #living == 0 then return end
  -- What every glove in play has on its screen is one item for all, unless a knocked out glove must not see it.
  local each = (n <= FULL_BOARD or HUD_ITEMS > 32) and #living < n and living or { -1 }
  -- In GLOVE CAM the middle of the screen isn't the aim. The radar's dot of the foe in the aim is larger there.
  if first then
    for i = 1, #each do game.hud_text(each[i], 160, 120, "+", 0xFFFFFF, 1) end
    left = left - #each
  end
  -- The radar: up is the way the player looks. Each player has the same number of dots, and some items stay free for
  -- the moments.
  local spare = left - 2 * #each - 4
  local dots = spare // #living
  if dots > 2 and HUD_ITEMS > 32 then dots = (spare - 2 * #living) // #living end
  if dots > n then dots = n end
  if dots >= 1 and (rules.radar or token and not token.holder) then
    for i = 1, #each do
      game.hud_box(each[i], RADAR_X, RADAR_Y, RADAR_HALF * 2 + 4, RADAR_HALF * 2 + 4, 0x000000, 110)
      game.hud_box(each[i], RADAR_X, RADAR_Y, 2, 2, 0xFFFFFF, 255)
    end
    left = left - 2 * #each
    for i = 1, #living do left = left - draw_radar(living[i], rules.radar and dots or 1) end
  end
  -- The first player to draw for changes with each frame: with few items left, everyone misses the same.
  for i = 0, 15 do
    local p = (i + f) % 16
    if here[p] and left >= 4 then left = left - draw_moment(p) end
  end
end

local function draw_legend()
  for p = 0, 15 do
    if here[p] then game.legend_show(p, phase == "count" or phase == "wait" or legendOn[p] == true) end
  end
end

-- The game's own hearts follow the script's points: three hearts are full health.
local function set_hearts(p)
  local s = S[p]
  if s.state == "out" or s.pending or game.dying(p) then return end
  local hearts = s.state == "alive" and floor(s.hp * 3 / max_hp() + 0.999) or phase == "play" and 1 or 3
  if hearts < 1 then hearts = 1 elseif hearts > 3 then hearts = 3 end
  if game.health(p) ~= hearts then game.set_health(p, hearts) end
end

-- The game's own counter of lives follows the script's in COUNTED OUT. Otherwise it is as it was when the player came.
local function set_lives(p)
  local want = rules and rules.scenario == COUNTED and phase ~= "wait" and S[p].lives or S[p].ownLives
  local have = game.lives(p)
  if not have or not want then return end
  if have > want then game.take_life(p) elseif have < want then game.add_life(p) end
end

-- ---- The game's calls ----

game.pause_row("checkpoint", false)
game.checkpoints(false)
game.lock_exit(true)
game.no_hurt(true)
if game.tips then game.tips(false) end
game.legend(1, "[Z] FLICK")
game.legend(2, "[B] SLAP")
game.legend(3, "[R] NEXT FLICK")
game.legend(4, "[A] JUMP")

-- ---- The computer's players (the Debug menu's Bots). A bot looks at the nearest foe, or at the one with the garib or
-- the crystal. It walks to a loose garib or crystal first. Without a shot left it walks to a pad. With one it walks up
-- to the foe, shoots with Z and slaps with B from near. With the garib it runs to the place farthest from its foes.

-- The yaw toward a way, to about a quarter of a degree. The script's Lua has no arctangent.
local function yaw_of(dx, dz)
  local ax, az = dx < 0 and -dx or dx, dz < 0 and -dz or dz
  if ax + az < 0.001 then return 0 end
  local t = ax < az and ax / az or az / ax
  local a = t * (0.7853981634 + 0.273 * (1 - t))
  if ax > az then a = PI / 2 - a end
  if dz < 0 then a = PI - a end
  if dx < 0 then a = -a end
  if a > 3.14 then a = 3.14 elseif a < -3.14 then a = -3.14 end
  return a
end

local BOT = {
  stuck = 10,                     -- a bot that stood this long though it walks has met something
  round = 14,                     -- it then jumps and goes to a side for this long
  turn = 0.3,                     -- the most a bot's view turns in a frame, in radians
  rest = 60,                      -- a bot with the garib stands still this near its goal
  flee = 260,                     -- and picks another goal when a foe is this near
}

-- Where bot p runs with the garib: a spawn point far from the others. It stays its goal until it is reached or a foe
-- comes near.
local function bot_run(p, x, z, qd)
  local s = S[p]
  local f = game.frame()
  local near = qd and qd < BOT.flee
  if s.run and near and f >= s.runUntil or not s.run then
    local used = {}
    for n = 1, #spawns do
      if (spawns[n][1] - x) ^ 2 + (spawns[n][3] - z) ^ 2 < (2 * BOT.rest) ^ 2 then used[n] = 1 end
    end
    s.run, s.runUntil = spawn_for(p, used), f + 40
  end
  if (s.run[1] - x) ^ 2 + (s.run[3] - z) ^ 2 < BOT.rest ^ 2 then
    s.runUntil = 0
    return nil
  end
  return s.run[1], s.run[3]
end

-- True when a mine lies near a place. Bots go to other pads.
local function mined(x, z)
  for i = 1, #mines do
    if (mines[i].x - x) ^ 2 + (mines[i].z - z) ^ 2 < (MINES.trip + PAD_REACH) ^ 2 then return true end
  end
  return false
end

-- Where bot p walks: x and z, or nothing. q is the foe it looks at, at qx, qz, qd away.
local function bot_goal(p, x, z, armed, q, qx, qz, qd)
  local s = S[p]
  local f = game.frame()
  if token and token.what == "garib" and token.holder == p then
    return bot_run(p, x, z, qd)
  end
  if token and not token.holder then return token.x, token.z end
  if not armed or not q then
    local best, tx, tz
    for i = 1, #pads do
      local pad = pads[i]
      if f >= pad.readyAt and (pad.kind == "flick" or pad.kind == "ammo" and s.flick > 0 or
                               pad.kind == "armor" and s.ar < ARMOR_MAX) and not mined(pad.x, pad.z) then
        local d = (pad.x - x) ^ 2 + (pad.z - z) ^ 2
        if not best or d < best then tx, tz, best = pad.x, pad.z, d end
      end
    end
    if tx then return tx, tz end
  end
  return qx, qz
end

local function bot_frame()
  local f = game.frame()
  if phase ~= "play" then return end
  for p = 0, 15 do
    local s = S[p]
    if here[p] and s and game.bot(p) and s.state == "alive" and not s.pending and not game.dying(p) then
      local x, y, z = game.pos(p)
      local q, qd, qx, qz
      for o = 0, 15 do
        if here[o] and foes(p, o) and can_be_hit(o) then
          local ox, _, oz = game.pos(o)
          local d = sqrt((ox - x) ^ 2 + (oz - z) ^ 2)
          if not qd or d < qd or token and token.holder == o then q, qd, qx, qz = o, d, ox, oz end
          if token and token.holder == o then break end
        end
      end
      local n = s.flick
      local armed = n > 0 and n ~= MINE and not is_dry(s)
      local keeper = token and token.what == "garib" and token.holder == p
      local tx, tz = bot_goal(p, x, z, armed, q, qx, qz, qd)
      local buttons = 0
      local tap = (f + p) % 4 < 2
      -- The view turns toward the foe, or with the garib toward the goal. A bot shoots at a foe that it looks at and
      -- sees.
      local want
      if q and not (keeper and tx) then
        want = yaw_of(qx - x, qz - z)
      elseif tx then
        want = yaw_of(tx - x, tz - z)
      end
      local off = 0
      if want then
        off = want - (s.yaw or want)
        if off > PI then off = off - 2 * PI elseif off < -PI then off = off + 2 * PI end
        local yaw = want
        if off > BOT.turn then yaw = s.yaw + BOT.turn elseif off < -BOT.turn then yaw = s.yaw - BOT.turn end
        if yaw > PI then yaw = yaw - 2 * PI elseif yaw < -PI then yaw = yaw + 2 * PI end
        s.yaw = yaw
        game.aim(p, yaw, 0)
      end
      if q and ((f + p) % 6 == 0 or s.eyed ~= q) then
        local _, qy = game.pos(q)
        s.eyed, s.sees = q, clear_way(x, y + 10, z, qx, qy + 10, qz)
      end
      local aims = armed and s.sees and off < 0.6 and off > -0.6
      if keeper then
        buttons = 0
      elseif q and qd < SLAP_REACH - 12 and tap then
        buttons = 0x4000
      elseif q and aims and qd < FLICK[n].reach * 0.6 and (FLICK[n].hold or tap) then
        buttons = 0x2000
      elseif q and n == MINE and s.spare[n] > 0 and qd < 250 and (f + p) % 50 < 2 then
        buttons = 0x2000
      elseif n > 0 and not armed and (f + p) % 20 == 0 then
        buttons = 0x0010
      end
      if tx then
        if tx == qx and tz == qz and armed and qd < 150 and qd >= SLAP_REACH - 12 then
          -- Near the foe the bot walks around it.
          tx, tz = x - (qz - z), z + (qx - x)
        end
        if s.still > BOT.stuck and s.still < 1000 and f >= (s.roundUntil or 0) and
           (tx - x) ^ 2 + (tz - z) ^ 2 > 30 * 30 then
          s.roundUntil = f + BOT.round
          s.roundSide = game.random(2) * 2 - 3
        end
        if f < (s.roundUntil or 0) then
          local dx, dz = (tx - x) * 0.3, (tz - z) * 0.3
          local side = s.roundSide
          tx, tz = x + dx - dz * 3 * side, z + dz + dx * 3 * side
          if s.roundUntil - f > BOT.round - 3 then buttons = buttons | 0x8000 end
        end
        game.walk(p, tx, tz, buttons)
      elseif buttons ~= 0 then
        game.press(p, buttons)
      end
    end
  end
end

function on_join(p)
  here[p] = true
  local red, blue = 0, 0
  for q = 0, 15 do
    if here[q] and q ~= p then
      if team_of(q) == 0 then red = red + 1 else blue = blue + 1 end
    end
  end
  S[p] = new_state()
  lastJoin = game.frame()
  local s = S[p]
  s.team = blue < red and 1 or 0
  s.ownLives = game.lives(p)
  set_out(p, false)
  if phase == "play" or phase == "count" or phase == "end" then
    strip(s)
    if rules.scenario == COUNTED then
      -- A glove that comes into a match late plays from the next one.
      s.lives = 0
      s.state = "out"
      set_out(p, true)
    else
      -- The level's opening holds the glove first. Then it comes in as a knocked out glove does.
      send_away(p, nil)
      s.deadAt = game.frame() + OPENING_FRAMES
    end
    if phase ~= "play" then game.freeze(p, true) end
  end
end

function on_leave(p)
  if token and token.holder == p then
    token.holder = nil
    token.state = "home"
    token.x, token.y, token.z = home.x, home.y, home.z
    take_away(token.k)
    token.k = put(token.what, home.x, home.y, home.z, true)
    token.since = game.frame()
  end
  clear_mines(p)
  here[p] = nil
  S[p] = nil
  legendOn[p] = nil
  game.line(p)
  lineUntil[p] = nil
end

-- Z is the mode's own button. A game that has the input kind "no_z" keeps Z from the glove, which would
-- cartwheel with every shot.
local ownZ = pcall(game.input, "no_z")

function on_frame()
  local f = game.frame()
  sights = SIGHTS
  game.first_person(opt_view() == 1 and "off" or "steady")
  bot_frame()
  if ownZ then game.input("no_z") end
  if phase == "scan" then
    if not originX then
      for p = 0, 15 do
        if here[p] and not originX and (game.on_ground(p) or f > 60) then
          originX, originY, originZ = game.pos(p)
        end
      end
    elseif not scan.done then
      scan.done = scan_rows()
    elseif pick_points() then
      phase = "wait"
      phaseFrom = f
    end
    draw_board()
    return
  end
  local n = count_here()
  if phase == "wait" then
    if n >= 2 and f - phaseFrom >= 20 and f - lastJoin >= OPENING_FRAMES then
      start_count()
    elseif n < 2 and f % 40 == 0 then
      for p = 0, 15 do say(p, "2 PLAYERS", 50) end
    end
  elseif phase == "count" then
    -- The count lasts until every glove is at its spawn point.
    local t = f - phaseFrom
    local ready = true
    for p = 0, 15 do
      if here[p] and S[p].state == "dead" then ready = false end
    end
    if t % 20 == 0 then
      for p = 0, 15 do say(p, SCENARIO_NAME[rules.scenario] .. "\nREADY", 25) end
      sound(-1, "tick")
    end
    if (ready and t >= COUNT_FRAMES) or t >= COUNT_MOST then start_play() end
  elseif phase == "end" then
    if f - phaseFrom >= endFrames then
      if n >= 2 then
        start_count()
      else
        phase = "wait"
        phaseFrom = f
        for p = 0, 15 do
          if here[p] then
            game.freeze(p, false)
            set_out(p, false)
            S[p].state = "alive"
          end
        end
      end
    end
  end
  if phase == "play" and n < 2 then
    -- The others left: the match stops.
    phase = "wait"
    phaseFrom = f
    clear_mines()
    clear_token()
    for p = 0, 15 do
      if here[p] then
        set_out(p, false)
        if S[p].state ~= "alive" then bring_back(p) end
        game.freeze(p, false)
      end
    end
  end
  if phase == "play" and rules.teams then
    local red, blue = false, false
    for p = 0, 15 do
      if here[p] then
        if team_of(p) == 0 then red = true else blue = true end
      end
    end
    if red ~= blue then end_match(red and 0 or 1) end
  end
  for p = 0, 15 do
    if here[p] then
      local s = S[p]
      if s.state == "alive" then
        run_player(p)
      elseif s.state == "dead" and (phase == "play" or phase == "count" or phase == "end" and s.flying) then
        run_dead(p)
      elseif s.state == "out" and phase == "play" then
        run_out(p)
      end
    end
  end
  for p = 0, 15 do
    if lineUntil[p] and f >= lineUntil[p] then
      game.line(p)
      lineUntil[p] = nil
    end
  end
  if phase == "play" then
    fill_pads()
    run_mines()
    run_token()
    check_end()
  end
  for p = 0, 15 do
    if here[p] then
      set_hearts(p)
      set_lives(p)
    end
  end
  draw_board()
  draw_hud()
  draw_legend()
end
