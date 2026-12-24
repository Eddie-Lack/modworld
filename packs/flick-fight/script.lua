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
-- docs/design.md says how each part works and which numbers it uses. docs/gaps.md lists what the game's calls
-- could not do.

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
local RESPAWN_FRAMES = 30         -- the least time a knocked out glove stays away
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
local BALL_REACH = 30
local BALL_SPEED = 6              -- a ball slower than this doesn't hurt
local BALL_HURT = 45
local BALL_JUMP = 60
local MINE_ARM = 30
local MINE_TRIP = 48
local MINE_BLAST = 150
local MINE_HURT = 130
local MINES_EACH = 4              -- a glove's mines in the arena at once
local SPARE_SPAWNS = 6            -- pick-up objects kept back for the garib and the crystal

-- The flicks. hurt: points a hit takes. reach: how far it carries. wait: frames between two shots.
-- hold: Z held keeps shooting. clip: shots before a reload (0: no ammo). load: frames of a reload.
-- pad: shots a pad gives. most: shots a glove can carry. sure: the chance of a hit at no distance, dead ahead.
local PEA, RAPID, THUNDER, BEAM, MINE, SHARD = 1, 2, 3, 4, 5, 6
local FLICK = {
  { name = "PEA", hurt = 25, reach = 900, wait = 6, hold = false, clip = 7, load = 30, pad = 21, most = 70,
    sure = 0.95, color = 0xFFE060 },
  { name = "RAPID", hurt = 11, reach = 700, wait = 2, hold = true, clip = 30, load = 36, pad = 60, most = 180,
    sure = 0.80, color = 0xFF9040 },
  { name = "THUNDER", hurt = 70, reach = 450, wait = 20, hold = false, clip = 5, load = 44, pad = 10, most = 30,
    sure = 0.98, color = 0xC0C0FF, near = 120, far_hurt = 18 },
  { name = "BEAM", hurt = 16, reach = 1200, wait = 5, hold = true, clip = 0, load = 0, pad = 0, most = 0,
    sure = 0.90, color = 0xFF4040 },
  { name = "MINE", hurt = 0, reach = 0, wait = 15, hold = false, clip = 0, load = 0, pad = 3, most = 6,
    sure = 0, color = 0xFFFFFF },
  { name = "CRYSTAL", hurt = 1000, reach = 1000, wait = 24, hold = false, clip = 1, load = 30, pad = 3, most = 9,
    sure = 0.97, color = 0x80FFFF },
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
-- only some of them.
local LOOKS = {
  flick = { 13, 5, 6, 0, 3, 2, 14, 4, 1 },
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
local POINTS = 16                 -- spawn points and pads together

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
local pads = {}                   -- { x, y, z, kind = "flick"|"ammo"|"armor", flick, readyAt, k }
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
  return p % 2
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
           flashUntil = 0, deadAt = 0, pending = false, prev = 0, outAt = 0, ballHit = {} }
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

-- ---- Pick-up objects ----

-- Puts an object of the first kind the level has, and gives its number, or nil with none left.
local function put(look, x, y, z, keep)
  if not keep and 128 - game.pickup_count() <= SPARE_SPAWNS then return nil end
  local kinds = LOOKS[look]
  for i = 1, #kinds do
    if game.spawn_pickup(kinds[i], x, y + 8, z, 0) then
      return game.pickup_count() - 1
    end
  end
  return nil
end

local function take_away(k)
  if k then game.remove_pickup(k) end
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
  if #flat < POINTS then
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

-- Stage 3: the points go to the spawns and the pads in turn, so that both are spread over the arena.
local function pick_done()
  local points = pick.points
  for n = 1, #points do
    if n % 2 == 1 or #points < 4 then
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

-- What each pad holds. The second pad has armor, the fourth and the sixth ammo, the others flicks in turn.
local function set_pads(flicks)
  local set = PAD_SETS[flicks]
  local turn = 0
  for n = 1, #pads do
    local pad = pads[n]
    local kind = "flick"
    if n == 2 then
      kind = "armor"
    elseif (n == 4 or n == 6) and #set > 0 then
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
    if pad.kind ~= kind then
      take_away(pad.k)
      pad.k = put(kind, pad.x, pad.y, pad.z, true)
    end
    pad.kind = kind
    pad.readyAt = 0
  end
  padsMade = true
  madeFor = flicks
end

-- ---- Aiming ----

-- The way player p aims: a unit vector in x and z, and the cosine of the half angle a target may be off it.
-- With a game that has game.look, the aim is where the player looks. An older game has no such call
-- (docs/gaps.md), and a player in the GLOVE CAM view has no look: the aim is then the way the glove last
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

-- True when nothing of the level's ground stands between two places.
local function clear_way(ax, ay, az, bx, by, bz)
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

local function drop_token(p, natural)
  if not token or token.holder ~= p then return end
  token.holder = nil
  token.since = game.frame()
  local x, y, z = game.pos(p)
  local g = x and not natural and game.ground(x, y + 20, z)
  if g then
    token.state = "ground"
    token.x, token.y, token.z = x, g, z
  else
    token.state = "home"
    token.x, token.y, token.z = home.x, home.y, home.z
  end
  token.k = put(token.what, token.x, token.y, token.z, true)
  if token.what == "garib" then game.spell(p, "hercules", 0) end
  if token.what == "crystal" and S[p] then
    S[p].has[SHARD] = nil
    S[p].clip[SHARD] = nil
    S[p].spare[SHARD] = nil
  end
end

local function knocked_out(q, by, natural)
  local s = S[q]
  if s.state ~= "alive" then return end
  local f = game.frame()
  drop_token(q, natural)
  s.state = "dead"
  s.deadAt = f
  s.pending = not natural
  if by and here[by] and foes(by, q) then
    S[by].score = S[by].score + 1
    S[by].kos = S[by].kos + 1
    set_feed("{" .. by .. "} KO {" .. q .. "}")
    say(by, "KO", 30)
  else
    s.score = s.score - 1
    set_feed("{" .. q .. "} OUT")
  end
  if rules.scenario == COUNTED then
    s.lives = s.lives - 1
    if s.lives <= 0 then s.outAt = f end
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
  hurt(q, points, p)
end

local function blast(m)
  for q = 0, 15 do
    if here[q] and S[q].state == "alive" then
      local x, y, z = game.pos(q)
      local dx, dy, dz = x - m.x, y - m.y, z - m.z
      local d = sqrt(dx * dx + dy * dy + dz * dz)
      if d < MINE_BLAST and (q == m.owner or not here[m.owner] or foes(m.owner, q)) then
        local push = 12 / (d + 10)
        game.push(q, dx * push, 14, dz * push)
        hurt(q, MINE_HURT * (1 - d / MINE_BLAST) + 10, here[m.owner] and m.owner or nil)
        say(q, "BOOM", 20)
      end
    end
  end
  take_away(m.k)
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
  if own >= MINES_EACH then
    take_away(mines[first].k)
    table.remove(mines, first)
  end
  mines[#mines + 1] = { x = x, y = g, z = z, owner = p, armAt = f + MINE_ARM, k = put("mine", x, g, z, false) }
end

local function run_mines()
  local f = game.frame()
  local i = 1
  while i <= #mines do
    local m = mines[i]
    local trip = false
    if f >= m.armAt then
      for q = 0, 15 do
        if here[q] and S[q].state == "alive" and can_be_hit(q) then
          local x, y, z = game.pos(q)
          local dx, dy, dz = x - m.x, y - m.y, z - m.z
          if dx * dx + dy * dy + dz * dz < MINE_TRIP * MINE_TRIP then trip = true end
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

local function clear_mines()
  for i = 1, #mines do take_away(mines[i].k) end
  mines = {}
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

-- The spawn point farthest from player p's foes. used marks the points taken in this frame.
local function spawn_for(p, used)
  local best, bestFar = 1, -1
  -- A point where a glove died as it came back is bad. It is used only when no other is left.
  local good = 0
  for n = 1, #spawns do
    if not spawns[n].bad then good = good + 1 end
  end
  for n = 1, #spawns do
    if not (used and used[n]) and (good < 2 or not spawns[n].bad) then
      local far = 1e12
      for q = 0, 15 do
        if here[q] and q ~= p and S[q] and S[q].state == "alive" then
          local x, y, z = game.pos(q)
          local dx, dz = x - spawns[n][1], z - spawns[n][3]
          local d = dx * dx + dz * dz
          if d < far then far = d end
        end
      end
      if far > bestFar then best, bestFar = n, far end
    end
  end
  if used then used[best] = true end
  return spawns[best]
end

-- game.place moves a glove in a straight line, and a wall on the way stops it (docs/gaps.md). The game's own death
-- has no such limit. So a glove changes its place only while it is dying: the script holds it at its new spawn
-- point from MOVE_AFTER frames into the death until the game gives it back.
local MOVE_AFTER = 20

-- Player p is knocked out by the script, for a new place: at a match's start, or after a late join.
local function send_away(p, used)
  local s = S[p]
  s.state = "dead"
  s.pending = true
  s.deadAt = game.frame()
  s.goal = spawn_for(p, used)
  s.hp = 0
end

local function bring_back(p)
  local s = S[p]
  s.state = "alive"
  s.pending = false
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
  if not on then game.watch(p) end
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
    if token.holder and token.what == "garib" then game.spell(token.holder, "hercules", 0) end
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
  local used = {}
  for p = 0, 15 do
    if here[p] then
      local s = S[p]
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
      say(p, draw and winners[p] and "DRAW" or winners[p] and "YOU WIN" or "YOU LOSE", END_FRAMES)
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

local function give_flick(s, n)
  local w = FLICK[n]
  if not s.has[n] then
    s.has[n] = true
    s.clip[n] = w.clip
    s.spare[n] = n == MINE and w.pad or w.pad - w.clip
    if s.spare[n] < 0 then s.spare[n] = 0 end
    if s.flick == 0 or n == SHARD then s.flick = n end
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
    if f >= pad.readyAt then
      local dx, dy, dz = x - pad.x, y - pad.y, z - pad.z
      if dx * dx + dz * dz < PAD_REACH * PAD_REACH and dy > -30 and dy < 50 then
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
        if took then pad.readyAt = f + PAD_WAIT[pad.kind] end
      end
    end
  end
end

local function run_token()
  if not token then return end
  local f = game.frame()
  if token.holder then
    local s = S[token.holder]
    if token.what == "garib" then
      s.held = s.held + 1
      if f % 20 == 0 then game.spell(token.holder, "hercules", 40) end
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
        take_away(token.k)
        token.k = nil
        token.holder = p
        token.state = "held"
        if token.what == "garib" then
          say(p, "LUCKY GARIB", 30)
          game.spell(p, "hercules", 40)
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

local function next_flick(s)
  for step = 1, #FLICK do
    local n = (s.flick + step - 1) % #FLICK + 1
    if s.has[n] then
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
      end
    end
  end
  -- A thrown or slapped ball hurts the foe it hits.
  local bx, by, bz = game.ball_pos(p)
  if bx and s.bx and not game.has_ball(p) and f >= s.safeUntil then
    local vx, vy, vz = bx - s.bx, by - s.by, bz - s.bz
    local v2 = vx * vx + vy * vy + vz * vz
    -- A step of more than BALL_JUMP is the game putting the ball somewhere, not a flight.
    if v2 >= BALL_SPEED * BALL_SPEED and v2 < BALL_JUMP * BALL_JUMP then
      for q = 0, 15 do
        if here[q] and foes(p, q) and can_be_hit(q) and (s.ballHit[q] or 0) <= f then
          local qx, qy, qz = game.pos(q)
          local dx, dy, dz = qx - bx, qy + 8 - by, qz - bz
          if dx * dx + dy * dy + dz * dz < BALL_REACH * BALL_REACH then
            s.ballHit[q] = f + 30
            game.push(q, vx * 0.8, 5, vz * 0.8)
            hurt(q, BALL_HURT, p)
          end
        end
      end
    end
  end
  s.bx, s.by, s.bz = bx, by, bz
end

-- A knocked out player: the game's death first, then the way back at a spawn point, or out of the match.
local function run_dead(p)
  local s = S[p]
  local f = game.frame()
  if f < s.deadAt then return end
  local dying = game.dying(p)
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
      if phase == "play" and rules.scenario == COUNTED and s.lives <= 0 then return end
      s.goal = s.goal or spawn_for(p, nil)
      if s.goal then game.place(p, s.goal[1], s.goal[2] + 12, s.goal[3]) end
    end
    return
  end
  if f - s.deadAt < RESPAWN_FRAMES then return end
  if phase == "play" and rules.scenario == COUNTED and s.lives <= 0 then
    s.state = "out"
    set_out(p, true)
    say(p, "OUT", 60)
    return
  end
  bring_back(p)
end

-- An out player watches the next player in play.
local function run_out(p)
  if game.frame() % 100 ~= 0 then return end
  for step = 1, 15 do
    local q = (p + step + game.frame() // 100) % 16
    if here[q] and S[q].state == "alive" then
      game.watch(p, q)
      return
    end
  end
end

-- ---- The screen ----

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
    local left = phase == "play" and rules.time - (f - phaseFrom) or phase == "count" and rules.time or 0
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
  for i = 1, 8 - row do
    local p = list[i]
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

local function status_of(p)
  local s = S[p]
  if s.state ~= "alive" then return "" end
  local text = "HP " .. int(s.hp) .. "  AR " .. int(s.ar) .. "  "
  if token and token.what == "garib" and token.holder == p then
    return text .. "LUCKY GARIB"
  end
  local n = s.flick
  if n == 0 then return text .. "SLAP" end
  local w = FLICK[n]
  if n == MINE then return text .. "MINE " .. s.spare[n] end
  if w.clip == 0 then return text .. w.name end
  if s.loadUntil > 0 then return text .. w.name .. " -/" .. s.spare[n] end
  return text .. w.name .. " " .. s.clip[n] .. "/" .. s.spare[n]
end

local RADAR_X, RADAR_Y, RADAR_HALF, RADAR_REACH = 286, 122, 24, 800

local function radar_dot(p, px, pz, x, z, color)
  local dx, dz = (x - px) * RADAR_HALF / RADAR_REACH, (z - pz) * RADAR_HALF / RADAR_REACH
  if dx > RADAR_HALF then dx = RADAR_HALF elseif dx < -RADAR_HALF then dx = -RADAR_HALF end
  if dz > RADAR_HALF then dz = RADAR_HALF elseif dz < -RADAR_HALF then dz = -RADAR_HALF end
  -- A box at a place that is not a whole number stops the game (docs/gaps.md).
  return game.hud_box(p, RADAR_X + int(dx), RADAR_Y + int(dz), 3, 3, color, 255)
end

-- The HUD holds 32 items for all screens together. The most needed come first.
local function draw_hud()
  local f = game.frame()
  local n = count_here()
  game.hud_clear()
  local left = 32
  for p = 0, 15 do
    if here[p] and S[p].state ~= "out" then
      game.hud_text(p, 160, 224, status_of(p), 0xFFFFFF, 1)
      left = left - 1
    end
  end
  if phase == "play" then
    game.hud_text(-1, 160, 120, "+", 0xFFFFFF, 1)
    left = left - 1
  end
  for p = 0, 15 do
    if here[p] and left > 0 then
      local s = S[p]
      if f < s.flashUntil then
        game.hud_box(p, 160, 120, 320, 240, 0xFF0000, 70)
        left = left - 1
      elseif phase == "play" and s.state == "alive" and f < s.safeUntil then
        game.hud_box(p, 160, 120, 320, 240, 0xFFFFFF, 40)
        left = left - 1
      end
    end
  end
  if phase ~= "play" then return end
  -- The radar: north is up. It shows the garib or the crystal first, then the foes and the friends.
  local showToken = token and not token.holder
  local need = 1 + n * (n - 1) + (showToken and n or 0)
  local radar = rules.radar and need <= left
  if not radar and not (showToken and not token.k and n + 1 <= left) then return end
  game.hud_box(-1, RADAR_X, RADAR_Y, RADAR_HALF * 2 + 4, RADAR_HALF * 2 + 4, 0x000000, 110)
  for p = 0, 15 do
    if here[p] and S[p].state == "alive" then
      local px, py, pz = game.pos(p)
      if showToken then radar_dot(p, px, pz, token.x, token.z, 0xFFE000) end
      if radar then
        for q = 0, 15 do
          if q ~= p and here[q] and S[q].state == "alive" then
            local qx, qy, qz = game.pos(q)
            local color = foes(p, q) and 0xFF3030 or 0x40FF40
            if token and token.holder == q then color = 0xFFE000 end
            radar_dot(p, px, pz, qx, qz, color)
          end
        end
      end
    end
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
  if s.state ~= "alive" or s.pending or game.dying(p) then return end
  local hearts = floor(s.hp * 3 / max_hp() + 0.999)
  if hearts < 1 then hearts = 1 elseif hearts > 3 then hearts = 3 end
  if game.health(p) ~= hearts then game.set_health(p, hearts) end
end

-- ---- The game's calls ----

game.pause_row("checkpoint", false)
game.checkpoints(false)
game.lock_exit(true)
game.no_hurt(true)
game.legend(1, "[Z] FLICK")
game.legend(2, "[B] SLAP")
game.legend(3, "[R] NEXT FLICK")
game.legend(4, "[A] JUMP")

-- ---- The computer's players (the Debug menu's Bots). A bot looks at the nearest foe. Without a flick it walks to
-- a pad that holds one. With a flick it walks up to the foe, shoots with Z and slaps with B from near.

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
          if not qd or d < qd then q, qd, qx, qz = o, d, ox, oz end
        end
      end
      if q then game.aim(p, yaw_of(qx - x, qz - z), 0) end
      local n = s.flick
      local armed = n > 0 and n ~= MINE and (FLICK[n].clip == 0 or s.clip[n] + s.spare[n] > 0)
      local tx, tz
      if not armed or not q then
        local best
        for i = 1, #pads do
          local pad = pads[i]
          if f >= pad.readyAt and (pad.kind ~= "armor" or s.ar < ARMOR_MAX) then
            local d = (pad.x - x) ^ 2 + (pad.z - z) ^ 2
            if not best or d < best then tx, tz, best = pad.x, pad.z, d end
          end
        end
      end
      if not tx and q then tx, tz = qx, qz end
      local buttons = 0
      local tap = (f + p) % 4 < 2
      if q and qd < SLAP_REACH - 12 and tap then
        buttons = 0x4000
      elseif q and armed and qd < FLICK[n].reach * 0.6 and (FLICK[n].hold or tap) then
        buttons = 0x2000
      elseif n > 0 and not armed and (f + p) % 40 == 0 then
        buttons = 0x0010
      end
      if tx then
        if armed and q and qd < 150 and qd >= SLAP_REACH - 12 then
          -- Near the foe the bot walks around it.
          tx, tz = x - (qz - z), z + (qx - x)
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
  S[p] = new_state()
  lastJoin = game.frame()
  local s = S[p]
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
    token.k = put(token.what, home.x, home.y, home.z, true)
    token.since = game.frame()
  end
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
    elseif f % 40 == 0 then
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
    end
    if (ready and t >= COUNT_FRAMES) or t >= COUNT_MOST then start_play() end
  elseif phase == "end" then
    if f - phaseFrom >= END_FRAMES then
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
      end
    end
  end
  for p = 0, 15 do
    if here[p] then
      local s = S[p]
      if s.state == "alive" then
        run_player(p)
      elseif s.state == "dead" and (phase == "play" or phase == "count") then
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
    run_mines()
    run_token()
    check_end()
  end
  for p = 0, 15 do
    if here[p] then set_hearts(p) end
  end
  draw_board()
  draw_hud()
  draw_legend()
end
