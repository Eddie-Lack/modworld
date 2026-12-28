-- Ring Out: a platform brawl.
--
-- Each hit adds damage, shown as a number. More damage makes each hit launch a glove further. A glove that leaves
-- the ring is out and comes back at the middle. A match runs on a timer or on stocks (lives).
--
-- A fighter is a player's glove (numbers 0 to 15) or a shadow (numbers 16 to 18). A shadow is the game's hunter with
-- rules of this script: it has damage, it is launched, and it can be out.
--
-- Times are in frames, 20 to a second. Every number here is this mod's own.

game.pause_row("checkpoint", false)

---------------------------------------------------------------------------------------------------------------------
-- Options

local function opt_mode() return game.option(0, "MODE", 0, 0, 1, 1, "TIME|STOCK") end
local function opt_time() return game.option(1, "TIME", 3, 1, 10, 1, "MIN") * 1200 end
local function opt_stocks() return game.option(2, "STOCKS", 3, 1, 9, 1) end
local function opt_items() return game.option(3, "ITEMS", 2, 0, 3, 1, "OFF|LOW|MEDIUM|HIGH") end
local function opt_launch() return game.option(4, "LAUNCH", 100, 50, 200, 10) / 100 end
local function opt_shadows() return game.option(5, "SHADOWS", 1, 0, 3, 1) end
local function opt_shadow_level() return game.option(6, "SHADOW LEVEL", 3, 1, 6, 1) end
local function opt_next() return game.option(7, "NEXT STAGE", 0, 0, 2, 1, "SAME|NEXT|RANDOM") end

---------------------------------------------------------------------------------------------------------------------
-- Stages
--
-- cx, cz: the middle. floor: the ground's height at the middle. spawn: how far from the middle the fighters start.
-- bottom, top, far: a fighter below, above or farther out than these is out. ring: with it, a fighter who stands on
-- the ground farther out than this is out. marks: this many pick-ups show the ring's edge. back: how high above the
-- floor a fighter comes back. edge: how far out the ground goes: the items fall inside it, and a shadow that walks
-- stays inside it. eye: from the middle to the camera of the players who are out of the match. rim: from this far out
-- a player's camera looks from the middle, because the stage's walls hide the game's own. wall: a fighter who is
-- launched into the wall, this far out, or has no ground there, is out. home: how far from the middle a fighter
-- comes back, along z. stand: how far out the gloves who are out of the match stand.
-- front: the way the camera looks when a fighter comes back, where something hides the other ways.

local STAGES = {
  [13] = {cx = 0, cz = 0, floor = -10, spawn = 250, bottom = -150, top = 270, far = 650, back = 110, edge = 460, ring = 505,
    marks = 36, eye = {0, 290, 430}, stand = 575},
  [18] = {cx = 0, cz = 0, floor = 25, spawn = 170, bottom = -20, top = 305, far = 650, back = 110, edge = 255,
    eye = {0, 230, 290}, rim = 120, wall = 295, home = 80, stand = 275},
  [23] = {cx = 90, cz = 200, floor = -32, spawn = 140, bottom = -45, top = 250, far = 750, back = 110, edge = 230,
    eye = {0, 220, 330}, rim = 165, stand = 225, front = {0, -1}},
  [33] = {cx = 0, cz = 0, floor = -408, spawn = 110, bottom = -450, top = -130, far = 520, back = 100, edge = 170,
    eye = {0, 210, 130}, rim = 150, wall = 215, stand = 190},
  [38] = {cx = 0, cz = 250, floor = 0, spawn = 200, bottom = -200, top = 280, far = 520, back = 110, ring = 340, edge = 320,
    marks = 30, eye = {0, 240, 360}, stand = 410},
}
local STAGE_ORDER = {38, 18, 13, 33, 23}

---------------------------------------------------------------------------------------------------------------------
-- Moves
--
-- dmg: the damage a hit adds. base, growth: the launch is base + growth * the victim's damage / 100. flat: the part
-- of the launch that goes along the ground. lift: the part that goes up. reach: how near the victim must be. arc:
-- the move hits only in front of the glove. light: the move doesn't stop a charge.

local MOVES = {
  jab = {dmg = 3, base = 1.5, growth = 4, flat = 1, lift = 0.4, reach = 52, arc = true, light = true},
  air = {dmg = 5, base = 3, growth = 7, flat = 0.9, lift = 1.2, reach = 50, arc = true},
  smash = {dmg = 10, base = 8, growth = 16, flat = 1, lift = 0.5, reach = 64, arc = true},
  spin = {dmg = 7, base = 5, growth = 9, flat = 1, lift = 0.5, reach = 44},
  rise = {dmg = 2, base = 2, growth = 3, flat = 0.3, lift = 3, reach = 40, light = true},
  spike = {dmg = 8, base = 4, growth = 6, flat = 0.6, lift = -6, reach = 38},
  shock = {dmg = 9, base = 5, growth = 10, flat = 0.7, lift = 1.0, reach = 95},
  ball = {dmg = 6, base = 4, growth = 10, flat = 1, lift = 0.6, reach = 34},
  shadow = {dmg = 6, base = 4, growth = 11, flat = 1, lift = 0.6, reach = 34},
  mine = {dmg = 25, base = 8, growth = 12, flat = 0.5, lift = 1.5, reach = 0},
  hazard = {dmg = 8, base = 0, growth = 0, flat = 0, lift = 0, reach = 0},
}

local B, Z, R, L = 0x4000, 0x2000, 0x0010, 0x0020

local JAB_FRAMES = 8          -- B let go sooner than this is a jab; held longer, it charges
local CHARGE_FRAMES = 24      -- frames from the start of the charge to a full charge
local CHARGE_HOLD = 44        -- a charge held this long goes off by itself
local CARRY = 6               -- a push carries a glove this many times its speed
local EDGE_ROOM = 12          -- an attack's push ends this far inside the edge
local SHADOW_GAP = 38         -- a shadow steps back this far from the glove that it hit
local SLIDE_KEEP = 0.88       -- the part of a launch's speed that each frame keeps
local WALL_BLOCKS = 70        -- the blocks at a stage's wall stand this near it
local WALL_SPEED = 8          -- a launch into such a block is a ring-out from this speed on
local SAFE_FRAMES = 60        -- a fighter who came back cannot be hit for this long
local CREDIT_FRAMES = 200     -- a ring-out counts for the last fighter who hit within this time
local GUARD_FULL = 60
local GUARD_BREAK = 50        -- frames a fighter with a broken guard stands still
local SHADOW_STAGGER = 16
local COUNT_FRAMES = 60
local BALL_REACH = 48         -- a glove this near its ball can take it with B
local END_FRAMES = 150
local WINNER_AT = 40          -- frames from the match's end until every screen shows the winner
local OUT_FRAMES = 24         -- a fighter who is out stays in sight this long before it comes back
local SUDDEN_DAMAGE = 300
local SUDDEN_LAUNCH = 1.8     -- a launch in a sudden death goes further by this
local SUDDEN_FRAMES = 1200    -- a sudden death that nobody wins in this time is a draw

-- Pick-ups, by the game's kinds. MARK shows the ring's edge and is never taken.
local MARK, HEAL, MINE, GIANT, SPEED, VANISH, ROTOR = 6, 3, 1, 4, 5, 14, 0
local ITEM_KINDS = {HEAL, HEAL, MINE, GIANT, SPEED, VANISH, ROTOR}
local ITEM_EVERY = {0, 600, 360, 200}
local ITEM_LIFE = 400
local ITEM_MAX = 3
local GIANT_FRAMES = 300
local ROOM_LEFT = 90           -- with more pick-ups than this in the level, the next match is elsewhere

---------------------------------------------------------------------------------------------------------------------
-- State

local S = {
  phase = "wait",   -- "wait", "count", "fight", "end"
  from = 0,         -- the frame the phase began
  stage = nil,
  fighters = {},    -- by number, 0 to 18
  here = {},        -- the players in this level
  sudden = false,
  stock = false,    -- the match counts stocks
  length = 0,       -- the match's frames, in a match on time
  winner = nil,     -- the winner's number, or -1 for a draw
  items = {},       -- {index, kind, born}
  marks = 0,        -- the pick-ups below this index are the ring's marks
  marked = false,
  nextItem = 0,
  matches = 0,
  frozen = {}, grey = {}, hidden = {}, legend = {}, prev = {},
  input = "none",   -- what the game lets through of the controllers: "none" is everything
  eye = nil,        -- the middle of the picture for the players who are out of the match: {x, z, near}
  hurt = {},        -- from before_hurt: hits by the level, by player
  took = {},        -- from before_pickup: the kind a player touched, by player
  gone = false,     -- the next stage was asked for
  camera = {},      -- the last frame of the script's camera, by player
  suddenAt = 0,     -- the frame the sudden death began
  most = 0,         -- the most fighters this match has had
}

local function now() return game.frame() end

-- The mod fights in the game's levels, not in the hub or the other rooms. From those it sends the players to the
-- first stage.
local function is_room()
  local level = game.level()
  return level < 10 or level > 41
end

local function is_shadow(id) return id >= 16 end

local function sqrt(v) return v ^ 0.5 end

-- Where a fighter is: three numbers, or nothing.
local function where(f)
  if is_shadow(f.id) then
    if f.launch then return f.x, f.y, f.z end
    return game.hunter_pos(f.id - 16)
  end
  return game.pos(f.id)
end

local function set_freeze(p, on)
  if S.frozen[p] ~= on then
    S.frozen[p] = on
    game.freeze(p, on)
  end
end

local function set_grey(p, on)
  if S.grey[p] ~= on then
    S.grey[p] = on
    game.set_out(p, on)
  end
end

-- The game's version 4 has these calls. An older game plays without them.
local function hide_name(p, on)
  if game.hide_name and (S.hidden[p] or false) ~= on then
    S.hidden[p] = on
    game.hide_name(p, on)
  end
end

local function effect(kind, x, y, z)
  if game.effect then game.effect(kind, x, y, z) end
end

local function sound(p, kind)
  if game.sound and p < 16 then game.sound(p, kind) end
end

-- The script's camera. It looks along ux, uz at a place, from one of the VIEWS: how far back and how high it is.
local VIEWS = {{190, 90}, {140, 110}, {100, 130}, {50, 160}}

-- The view is clear when no ground stands in it. With over, the camera is this much higher above the ground under it.
local function view_is_clear(x, y, z, ux, uz, view, over)
  for k = 1, 3 do
    local back = view[1] * k / 3
    local g = game.ground(x - ux * back, S.stage.floor + 190, z - uz * back)
    if g and g > y + (view[2] - (over or 0)) * k / 3 - 10 then return false end
  end
  return true
end

-- Holds player p's camera until the frame last, and gives its place.
local function look(p, x, y, z, ux, uz, last, over)
  local view = VIEWS[#VIEWS]
  for n = 1, #VIEWS do
    if view_is_clear(x, y, z, ux, uz, VIEWS[n], over) then
      view = VIEWS[n]
      break
    end
  end
  local eye = {x - ux * view[1], y + view[2], z - uz * view[1]}
  game.camera(p, eye[1], eye[2], eye[3], x, y + 15, z)
  S.camera[p] = last
  return eye
end

local function drop_camera(p)
  if S.camera[p] then
    S.camera[p] = nil
    game.camera(p)
  end
end

local function each_fighter(fn)
  for id = 0, 18 do
    local f = S.fighters[id]
    if f then fn(f) end
  end
end

-- A fighter with no stock left stays in the match only for its last OUT_FRAMES.
local function has_stock(f) return f.inMatch and (not S.stock or f.stocks > 0) end

local function count_in()
  local n = 0
  each_fighter(function(f) if has_stock(f) then n = n + 1 end end)
  return n
end

local function count_players()
  local n = 0
  for p = 0, 15 do
    if S.here[p] then n = n + 1 end
  end
  return n
end

-- The stage of this level. A level that the table lacks gets a ring round the first player's place.
local function find_stage()
  local st = STAGES[game.level()]
  if st then return st end
  for p = 0, 15 do
    if S.here[p] then
      local x, y, z = game.pos(p)
      local g = game.ground(x, y + 50, z) or y
      return {cx = x, cz = z, floor = g, spawn = 180, bottom = g - 200, top = g + 280, far = 520, back = 110,
              ring = 340, edge = 320, marks = 30, eye = {0, 240, 360}, stand = 410}
    end
  end
  return nil
end

---------------------------------------------------------------------------------------------------------------------
-- Fighters

local function new_fighter(id)
  return {
    id = id, dmg = 0, stocks = 0, kos = 0, falls = 0, inMatch = true,
    fx = 0, fz = 1,              -- the way the fighter faces: the way it last moved
    lx = nil, ly = nil, lz = nil, -- its place in the frame before
    safeUntil = 0, stunUntil = 0, coolUntil = 0,
    lastBy = nil, lastAt = -1000,
    launch = nil,                -- {vx, vz}: the speed of a launch along the ground
    guard = GUARD_FULL, guarding = false,
    bDown = nil, charging = false,
    botHold = 0,                 -- how long a bot holds B
    attack = nil,                -- {move, until, hit = {}, power}
    slamUntil = 0,
    giantUntil = 0,
    msg = nil, msgUntil = 0,
    letGo = nil,                 -- see let_go
    pendingPut = nil,            -- a placement that waits until the glove has let go of its ball
    pending = nil,               -- a launch that waits until the glove has let go of its ball
    wasDying = false,
    backAt = nil,                -- out of the ring: the frame it comes back
    struck = false,              -- launched into the wall in this frame
    inside = false,              -- the glove has been inside the stage's rim
    eye = nil,                   -- where the script's camera stays while it follows the glove
  }
end

-- The place where fighter number n of count starts, on a circle round the middle.
local function start_place(st, n, count)
  local a = 6.2831853 * n / math.max(count, 1)
  return st.cx + st.spawn * math.sin(a), st.cz + st.spawn * math.cos(a)
end

local function shadow_level() return opt_shadow_level() end

local function put_shadow(f, x, y, z, wait)
  f.x, f.y, f.z = x, y, z
  game.hunter(f.id - 16, shadow_level(), x, y, z, wait)
end

-- Puts a player's glove at a place now.
local function place_glove(f, x, z, height)
  local y = (game.ground(x, S.stage.floor + 150, z) or S.stage.floor) + 13 + height
  game.place(f.id, x, y, z)
  -- settle puts the glove there again if something pulls it back in the next frames.
  f.settle = {x = x, y = y, z = z, last = now() + 8}
end

-- Puts a fighter at a place above the ground, at rest. A glove that holds its ball is pulled back to the ball, so
-- it lets go of the ball first (let_go), and comes to the place 3 frames later.
local function put(f, x, z, height)
  local st = S.stage
  f.launch = nil
  f.pending = nil
  f.attack = nil
  f.charging = false
  f.bDown = nil
  f.slamUntil = 0
  f.lx, f.ly, f.lz = nil, nil, nil
  if is_shadow(f.id) then
    f.vy = 0
    put_shadow(f, x, (game.ground(x, st.floor + 200, z) or st.floor), z, 30)
  elseif game.has_ball(f.id) or f.letGo then
    f.pendingPut = {x, z, height}
    f.letGo = f.letGo or 0
  else
    place_glove(f, x, z, height)
  end
end

local function settle(f)
  local s = f.settle
  local x, y, z = game.pos(f.id)
  if now() > s.last then
    f.settle = nil
  elseif (x - s.x) * (x - s.x) + (z - s.z) * (z - s.z) > 900 then
    game.place(f.id, s.x, s.y, s.z)
  end
end

local function say(f, text, frames)
  f.msg = text
  f.msgUntil = now() + frames
end

---------------------------------------------------------------------------------------------------------------------
-- Hits and launches

local STRONG = 20             -- a launch from this strength on shows as a burst

-- A fighter who came back is safe until it attacks.
local function end_safe(f)
  if f.safeUntil > now() then
    f.safeUntil = now()
    if not is_shadow(f.id) then game.spell(f.id, "speed", 0) end
  end
end

-- Fighter att (or nil) hits fighter vic with a move, along dx, dz. power scales the damage and the launch.
local function hit(att, vic, mv, dx, dz, power)
  local t = now()
  if not vic.inMatch or vic.backAt or vic.safeUntil > t or S.phase ~= "fight" then return false end
  if att and att.safeUntil > t then return false end
  power = power or 1
  if att and att.giantUntil > t then power = power * 1.3 end
  local len = sqrt(dx * dx + dz * dz)
  if len < 0.01 then
    dx, dz = (att and att.fx or 0), (att and att.fz or 1)
  else
    dx, dz = dx / len, dz / len
  end
  if att then
    vic.lastBy = att.id
    vic.lastAt = t
  end
  local x, y, z = where(vic)
  if is_shadow(vic.id) then y = y + 13 end
  if vic.guarding then
    effect("flash", x, y + 10, z)
    -- A guard takes a quarter of the damage and no launch. Each hit wears it down.
    vic.dmg = math.min(vic.dmg + mv.dmg * power * 0.25, 999)
    vic.guard = vic.guard - mv.dmg * power * 3
    if vic.guard <= 0 then
      vic.guard = 0
      vic.guarding = false
      vic.stunUntil = t + GUARD_BREAK
      vic.coolUntil = t + GUARD_BREAK
    end
    return true
  end
  vic.dmg = math.min(vic.dmg + mv.dmg * power, 999)
  local k = (mv.base + mv.growth * vic.dmg / 100) * power * opt_launch()
  if S.sudden then k = k * SUDDEN_LAUNCH end
  if vic.giantUntil > t then k = k * 0.6 end
  effect(k >= STRONG and "burst" or "stars", x, y + 10, z)
  -- A jab or a jump doesn't stop a glove that charges.
  if k <= 0 or vic.charging and mv.light then return true end
  local up = k * mv.lift
  local launch = {vx = dx * k * mv.flat, vz = dz * k * mv.flat, up = up}
  vic.stunUntil = t + math.floor(math.min(4 + k * 0.8, 40))
  vic.attack = nil
  vic.charging = false
  vic.bDown = nil
  vic.slamUntil = 0
  vic.settle = nil
  vic.pendingPut = nil
  if is_shadow(vic.id) then
    vic.x, vic.y, vic.z = x, y - 13, z
    vic.vy = math.max(up * 0.35, 2)
    vic.launch = launch
    -- A shadow that is hit can't hit back at once.
    vic.coolUntil = math.max(vic.coolUntil, t + SHADOW_STAGGER)
  elseif game.has_ball(vic.id) or vic.letGo then
    -- A glove that holds its ball lets go of it first. The launch starts when it has.
    vic.pending = launch
    vic.stunUntil = vic.stunUntil + 3
    if not vic.letGo then vic.letGo = 0 end
  else
    vic.launch = launch
    game.push(vic.id, 0, math.max(math.min(up, 200), -200), 0)
  end
  return true
end

-- A glove lets go of its ball. The game has no call for it. A glove that looked like an object gets its ball back
-- beside it, so the glove looks like one for two frames. letGo counts them. A launch that waited starts after.
local function let_go(f)
  local p = f.id
  if f.letGo == 0 then
    game.disguise(p, 0)
    f.letGo = 1
  elseif f.letGo == 1 then
    f.letGo = 2
  else
    game.disguise(p)
    f.letGo = nil
    if f.pendingPut then
      local to = f.pendingPut
      f.pendingPut = nil
      f.pending = nil
      place_glove(f, to[1], to[2], to[3])
    elseif f.pending then
      f.launch = f.pending
      f.pending = nil
      game.push(p, 0, math.max(math.min(f.launch.up, 200), -200), 0)
      -- The ball rolls the other way.
      local l = f.launch
      local len = sqrt(l.vx * l.vx + l.vz * l.vz)
      if len > 0 then game.ball_push(p, -5 * l.vx / len, 3, -5 * l.vz / len) end
    end
  end
end

-- Moves a launched player along the ground. The game moves the glove up and down.
local function slide_player(f)
  local l = f.launch
  local x, y, z = game.pos(f.id)
  local nx, nz = x + l.vx, z + l.vz
  local g = game.ground(nx, y + 60, nz)
  local st = S.stage
  if st.wall and (nx - st.cx) ^ 2 + (nz - st.cz) ^ 2 > (st.wall - WALL_BLOCKS) ^ 2 then
    -- A block at the wall counts as the wall. A slow launch only ends there.
    local top = game.ground(nx, st.floor + 190, nz)
    if top and top > y + 30 then
      f.struck = l.vx * l.vx + l.vz * l.vz > WALL_SPEED * WALL_SPEED
      f.launch = nil
      return
    end
  end
  if g and g > y + 30 then
    -- Something high is in the way. The launch ends here.
    f.launch = nil
    return
  end
  game.place(f.id, nx, y, nz)
  l.vx, l.vz = l.vx * SLIDE_KEEP, l.vz * SLIDE_KEEP
  if l.vx * l.vx + l.vz * l.vz < 2 then f.launch = nil end
end

-- Moves a launched shadow. The script moves it up and down too.
local function slide_shadow(f)
  local l = f.launch
  f.x, f.z = f.x + l.vx, f.z + l.vz
  f.vy = f.vy - 2.2
  f.y = f.y + f.vy
  l.vx, l.vz = l.vx * SLIDE_KEEP, l.vz * SLIDE_KEEP
  local g = game.ground(f.x, f.y + 60, f.z)
  local landed = false
  if g and f.y <= g and f.vy <= 0 then
    f.y = g
    f.vy = 0
    landed = true
  end
  if landed and l.vx * l.vx + l.vz * l.vz < 2 then
    f.launch = nil
    put_shadow(f, f.x, f.y, f.z, math.max(f.stunUntil - now(), 6))
  else
    game.hunter(f.id - 16, shadow_level(), f.x, f.y, f.z, 4)
  end
end

---------------------------------------------------------------------------------------------------------------------
-- Ring-outs

local function leave_match(f)
  local st = S.stage
  f.inMatch = false
  f.guarding = false
  f.launch = nil
  if is_shadow(f.id) then
    game.hunter(f.id - 16)
  else
    set_grey(f.id, true)
    hide_name(f.id, true)
    -- The glove stands outside the ring, or at the wall.
    local a = 6.2831853 * f.id / 16
    local x, z = st.cx + st.stand * math.sin(a), st.cz + st.stand * math.cos(a)
    local g = game.ground(x, st.floor + 150, z)
    if g and g > st.floor - 30 then put(f, x, z, 0) end
  end
end

-- The players who are out of the match see the fighters who are still in it: the nearer these are, the nearer the
-- camera.
local function watch_fight()
  local st = S.stage
  local n, x, z = 0, 0, 0
  each_fighter(function(f)
    if not f.inMatch then return end
    local fx, _, fz = where(f)
    if fx then n, x, z = n + 1, x + fx, z + fz end
  end)
  if n == 0 then return end
  x, z = x / n, z / n
  -- Near a wall the picture stays closer to the stage's middle, and higher.
  if st.wall then x, z = (x + st.cx) / 2, (z + st.cz) / 2 end
  local wide = 0
  each_fighter(function(f)
    if not f.inMatch then return end
    local fx, _, fz = where(f)
    if fx then wide = math.max(wide, sqrt((fx - x) ^ 2 + (fz - z) ^ 2)) end
  end)
  local near = math.min(math.max(wide / 280, st.wall and 0.85 or 0.4), 1)
  local e = S.eye
  if e then
    e[1], e[2], e[3] = e[1] + (x - e[1]) * 0.15, e[2] + (z - e[2]) * 0.15, e[3] + (near - e[3]) * 0.1
  else
    e = {x, z, near}
    S.eye = e
  end
  each_fighter(function(f)
    if f.inMatch or is_shadow(f.id) then return end
    game.camera(f.id, e[1] + st.eye[1] * e[3], st.floor + st.eye[2] * e[3], e[2] + st.eye[3] * e[3],
      e[1], st.floor + 10, e[2])
    S.camera[f.id] = math.huge
  end)
end

-- Puts a fighter back in the ring, at the middle or at x, z.
local function come_back(f, x, z)
  local st = S.stage
  x, z = x or st.cx, z or st.cz + (st.home or 0)
  f.dmg = S.sudden and SUDDEN_DAMAGE or 0
  f.stunUntil = 0
  f.guard = GUARD_FULL
  f.guarding = false
  f.lastBy = nil
  f.giantUntil = 0
  f.backAt = nil
  -- A shadow is safe only while it waits.
  f.safeUntil = now() + (is_shadow(f.id) and 30 or SAFE_FRAMES)
  if not is_shadow(f.id) then
    game.spell(f.id, "speed", SAFE_FRAMES)
    local front = st.front or {f.outX or 0, f.outZ or 1}
    look(f.id, x, st.floor + 40, z, front[1], front[2], now() + 8, 40)
  end
  put(f, x, z, st.back)
end

-- Fighter f is out of the ring. It stays in sight for a moment: its spell's flash and bottle show the others that it
-- is out, and then that it is safe.
local function ring_out(f)
  local t = now()
  local st = S.stage
  local by = f.lastBy and (t - f.lastAt) <= CREDIT_FRAMES and S.fighters[f.lastBy] or nil
  if by == f then by = nil end
  f.falls = f.falls + 1
  if by then
    by.kos = by.kos + 1
    say(by, "KO", 30)
  end
  say(f, "OUT", 40)
  if by then sound(by.id, "good") end
  if S.stock then f.stocks = f.stocks - 1 end
  f.backAt = t + OUT_FRAMES
  f.attack, f.charging, f.guarding, f.bDown, f.slamUntil = nil, false, false, nil, 0
  f.stunUntil = f.backAt + 10
  local x, y, z = where(f)
  effect("explosion", x, math.max(y, st.floor) + 15, z)
  if is_shadow(f.id) then
    if not f.launch then put_shadow(f, x, y, z, OUT_FRAMES + 10) end
    return
  end
  game.spell(f.id, "speed", OUT_FRAMES + SAFE_FRAMES)
  local l = f.launch
  if l then
    -- The glove slows down, so its player still sees it.
    local m = math.min(10 / math.max(sqrt(l.vx * l.vx + l.vz * l.vz), 1), 1)
    l.vx, l.vz = l.vx * m, l.vz * m
  end
  local dx, dz = x - st.cx, z - st.cz
  local len = sqrt(dx * dx + dz * dz)
  if len < 1 then dx, dz, len = 0, 1, 1 end
  f.outX, f.outZ = dx / len, dz / len
  local far = math.min(len, st.ring and st.far + 100 or st.edge + 150)
  f.eye = look(f.id, st.cx + f.outX * far, math.max(y, st.floor), st.cz + f.outZ * far, f.outX, f.outZ, f.backAt + 1)
  f.outY = f.ly or y
end

-- A fighter who is out, until it comes back or leaves the match.
local function run_out(f)
  local shadow = is_shadow(f.id)
  if f.launch then
    if shadow then slide_shadow(f) else slide_player(f) end
  end
  if not shadow and f.eye then
    local x, y, z = game.pos(f.id)
    -- Under the stage it sinks slowly, and at a wall it stays. A long fall would end in the game's own death.
    local wall = S.stage.wall and not f.launch
    if (wall or y < S.stage.floor - 30) and not game.on_ground(f.id) then
      game.push(f.id, 0, math.max(math.min(f.outY - y, 200), -200), 0)
      y = f.outY - (wall and 0 or 3)
      game.place(f.id, x, y, z)
    end
    f.outY = y
    game.camera(f.id, f.eye[1], f.eye[2], f.eye[3], x, y + 15, z)
  end
  if now() < f.backAt then return end
  f.eye, f.outY = nil, nil
  if has_stock(f) then
    come_back(f)
  else
    f.backAt = nil
    leave_match(f)
  end
end

local function check_ring(f)
  local st = S.stage
  local x, y, z = where(f)
  if not x then return end
  local shadow = is_shadow(f.id)
  local foot = shadow and y or y - 13
  local dx, dz = x - st.cx, z - st.cz
  local d2 = dx * dx + dz * dz
  local out = foot < st.bottom or foot > st.top or d2 > st.far * st.far
  if st.wall and d2 > st.wall * st.wall and (f.launch or not game.ground(x, y, z)) then
    out = true
    f.launch = nil
  end
  if f.struck then out, f.struck = true, false end
  if not out and st.ring and d2 > st.ring * st.ring then
    if shadow then
      out = not f.launch
    else
      out = game.on_ground(f.id)
    end
  end
  if out then ring_out(f) end
end

---------------------------------------------------------------------------------------------------------------------
-- The players' moves

-- How far above its foe's feet a glove can be and still be hit. A glove that bounces its ball is on top of it.
local function reach_up(v)
  return not is_shadow(v.id) and game.has_ball(v.id) and 100 or 60
end

local function can_act(f, t)
  return S.phase == "fight" and f.inMatch and t >= f.stunUntil and t >= f.coolUntil and not f.launch and
    not f.letGo and not game.dying(f.id)
end

local function start_attack(f, mv, frames, power)
  end_safe(f)
  f.attack = {move = mv, last = now() + frames, hit = {}, power = power or 1}
end

-- An attack pushes its glove the way it faces. The push gets weaker near the edge, so it doesn't carry the glove over
-- it, and in front of a foe in reach, so the glove doesn't end inside the foe.
local function lunge(f, speed)
  local st = S.stage
  local x, y, z = game.pos(f.id)
  local cx, cz = x - st.cx, z - st.cz
  local r = (st.ring or st.edge) - EDGE_ROOM
  local along = cx * f.fx + cz * f.fz
  local c = cx * cx + cz * cz - r * r
  -- The way from here to the edge.
  local room = c < 0 and sqrt(along * along - c) - along or along < 0 and 1000 or 0
  local run = f.lx and (x - f.lx) * f.fx + (z - f.lz) * f.fz or 0
  speed = math.min(speed, room / CARRY - math.max(run, 0))
  each_fighter(function(v)
    if v == f or not v.inMatch or v.backAt then return end
    local vx, _, vz = where(v)
    if not vx then return end
    local dx, dz = vx - x, vz - z
    local d = sqrt(dx * dx + dz * dz)
    if d < MOVES.jab.reach and dx * f.fx + dz * f.fz > 0.5 * d then speed = math.min(speed, (d - 24) / CARRY) end
  end)
  speed = math.max(speed, 0)
  game.push(f.id, f.fx * speed, 0, f.fz * speed)
end

-- The hits of fighter f's attack in this frame.
local function run_attack(f)
  local a = f.attack
  local t = now()
  if t > a.last then
    f.attack = nil
    return
  end
  local x, y, z = where(f)
  if not x then return end
  local mv = a.move
  each_fighter(function(v)
    if v == f or a.hit[v.id] or not v.inMatch then return end
    local vx, vy, vz = where(v)
    if not vx then return end
    if is_shadow(v.id) then vy = vy + 13 end
    local dx, dy, dz = vx - x, vy - y, vz - z
    if dy > reach_up(v) or dy < -60 then return end
    local d2 = dx * dx + dz * dz
    if d2 > mv.reach * mv.reach then return end
    if mv.arc and d2 > 400 and dx * f.fx + dz * f.fz < -0.2 * sqrt(d2) then return end
    if hit(f, v, mv, dx, dz, a.power) then a.hit[v.id] = true end
  end)
end

-- A slam: gloves under it are sent down, and its landing sends gloves near it up.
local function run_slam(f)
  local t = now()
  local p = f.id
  local x, y, z = game.pos(p)
  local landed = game.on_ground(p)
  each_fighter(function(v)
    if v == f or not v.inMatch then return end
    local vx, vy, vz = where(v)
    if not vx then return end
    if is_shadow(v.id) then vy = vy + 13 end
    local dx, dy, dz = vx - x, vy - y, vz - z
    local d2 = dx * dx + dz * dz
    if landed then
      if d2 < MOVES.shock.reach * MOVES.shock.reach and dy > -40 and dy < 40 then hit(f, v, MOVES.shock, dx, dz) end
    elseif not f.slamHit[v.id] and d2 < MOVES.spike.reach * MOVES.spike.reach and dy < 0 and dy > -70 then
      if hit(f, v, MOVES.spike, dx, dz) then f.slamHit[v.id] = true end
    end
  end)
  if landed or t > f.slamUntil then
    f.slamUntil = 0
    f.coolUntil = t + 8
  end
end

local function player_input(f)
  local p = f.id
  local t = now()
  local b = game.buttons(p) or 0
  local was = S.prev[p] or 0
  S.prev[p] = b
  local act = can_act(f, t)
  local ball = game.has_ball(p)
  local ground = game.on_ground(p)

  -- The guard: R held on the ground.
  if f.guarding then
    f.guard = f.guard - 1
    if b & R == 0 or not act then
      f.guarding = false
      f.coolUntil = math.max(f.coolUntil, t + 6)
    elseif f.guard <= 0 then
      f.guard = 0
      f.guarding = false
      f.stunUntil = t + GUARD_BREAK
      f.coolUntil = t + GUARD_BREAK
    end
  else
    if f.guard < GUARD_FULL then f.guard = math.min(f.guard + 0.5, GUARD_FULL) end
    if act and b & R ~= 0 and ground and not ball and not f.charging and f.guard >= 10 then
      f.guarding = true
      f.bDown = nil
    end
  end
  if f.guarding then return end

  -- B: a jab, an air hit, or a charged smash.
  if not act or ball then
    if f.charging then f.charging = false end
    f.bDown = nil
    return
  end
  if b & B ~= 0 and was & B == 0 then
    if ground then
      f.bDown = t
    else
      start_attack(f, MOVES.air, 3)
      lunge(f, 15)
      f.coolUntil = t + 10
    end
    return
  end
  if not f.bDown then return end
  local held = t - f.bDown
  if b & B ~= 0 then
    if held >= JAB_FRAMES then
      f.charging = true
      end_safe(f)
      if held % 8 == 0 then
        local x, y, z = game.pos(p)
        effect("sparkles", x, y + 10, z)
      end
    end
    if held < CHARGE_HOLD then return end
  end
  -- B is let go, or the charge is at its end.
  if f.charging then
    local c = math.min((held - JAB_FRAMES) / CHARGE_FRAMES, 1)
    start_attack(f, MOVES.smash, 4, 1 + 0.5 * c)
    lunge(f, 28)
    f.coolUntil = t + 16
  else
    start_attack(f, MOVES.jab, 3)
    lunge(f, 14)
    f.coolUntil = t + 7
  end
  f.charging = false
  f.bDown = nil
end

function on_action(p, name)
  local f = S.fighters[p]
  if not f or not f.inMatch or S.phase ~= "fight" or now() < f.stunUntil then return end
  if name == "cartwheel" then
    start_attack(f, MOVES.spin, 10)
  elseif name == "double_jump" then
    -- A safe glove may jump and stay safe. Its jump hits no one.
    if f.safeUntil <= now() then start_attack(f, MOVES.rise, 5) end
  elseif name == "slam" then
    end_safe(f)
    f.slamUntil = now() + 40
    f.slamHit = {}
    f.attack = nil
  end
end

-- A ball that flies fast hits the fighters in its way. The hit counts for the ball's owner.
local function run_ball(f)
  local p = f.id
  local bx, by, bz = game.ball_pos(p)
  if not bx then return end
  local o = f.ball
  f.ball = {bx, by, bz}
  if not o or game.has_ball(p) then
    f.ballHit = nil
    return
  end
  -- Only the speed along the ground counts: a ball that falls or bounces on the spot hits no one.
  local vx, vz = bx - o[1], bz - o[3]
  local speed = sqrt(vx * vx + vz * vz)
  if speed < 6 or speed > 80 then
    if speed < 3 then f.ballHit = nil end
    return
  end
  f.ballHit = f.ballHit or {}
  each_fighter(function(v)
    if v == f or f.ballHit[v.id] or not v.inMatch then return end
    local x, y, z = where(v)
    if not x then return end
    if is_shadow(v.id) then y = y + 13 end
    local dx, dy, dz = x - bx, y - by, z - bz
    if dx * dx + dz * dz < MOVES.ball.reach * MOVES.ball.reach and dy > -70 and dy < 50 then
      if hit(f, v, MOVES.ball, vx, vz, math.min(0.5 + speed / 15, 2)) then f.ballHit[v.id] = true end
    end
  end)
end

---------------------------------------------------------------------------------------------------------------------
-- Shadows

-- The player whom shadow k touches. The game's own test misses a glove on top of its ball.
local function touched(k)
  local p = game.hunter_touch(k)
  local x, y, z = game.hunter_pos(k)
  if p or not x then return p end
  for q = 0, 15 do
    local v = S.fighters[q]
    if v and v.inMatch and game.has_ball(q) then
      local vx, vy, vz = game.pos(q)
      local dx, dy, dz = vx - x, vy - y, vz - z
      if dx * dx + dz * dz < 900 and dy > 0 and dy < 113 then return q end
    end
  end
  return nil
end

-- Shadow f waits a step away from player v. Two gloves on one spot look like one.
local function step_back(f, v, wait)
  local st = S.stage
  local x, y, z = game.hunter_pos(f.id - 16)
  local vx, _, vz = game.pos(v.id)
  local dx, dz = x - vx, z - vz
  local d = sqrt(dx * dx + dz * dz)
  if d < 1 then dx, dz, d = -f.fx, -f.fz, 1 end
  if d < SHADOW_GAP then
    local nx, nz = vx + dx * SHADOW_GAP / d, vz + dz * SHADOW_GAP / d
    local g = game.ground(nx, y + 10, nz)
    if g and math.abs(g - y) < 30 and (nx - st.cx) ^ 2 + (nz - st.cz) ^ 2 < (st.edge - 12) ^ 2 then x, y, z = nx, g, nz end
  end
  put_shadow(f, x, y, z, wait)
end

local function run_shadow(f)
  local t = now()
  local k = f.id - 16
  if f.launch then
    slide_shadow(f)
    return
  end
  if t < f.stunUntil then return end
  -- A shadow that walks follows the gloves and knows no edge. The script keeps it inside the stage's edge.
  local st = S.stage
  local sx, sy, sz = game.hunter_pos(k)
  if sx then
    local dx, dz = sx - st.cx, sz - st.cz
    local d2 = dx * dx + dz * dz
    if d2 > st.edge * st.edge then
      local m = (st.edge - 12) / sqrt(d2)
      local x, z = st.cx + dx * m, st.cz + dz * m
      put_shadow(f, x, game.ground(x, st.floor + 150, z) or st.floor, z, 8)
      return
    end
  end
  local p = t >= f.coolUntil and touched(k)
  if p then
    local v = S.fighters[p]
    local x, y, z = game.hunter_pos(k)
    if v and v.inMatch and x then
      local vx, vy, vz = game.pos(p)
      if hit(f, v, MOVES.shadow, vx - x, vz - z, 0.5 + shadow_level() * 0.1) then
        f.coolUntil = t + 48 - shadow_level() * 4
        -- The shadow stands still until it can almost hit again.
        step_back(f, v, 42 - shadow_level() * 4)
      elseif v.safeUntil > t then
        step_back(f, v, math.max(math.min(v.safeUntil - t, 20), 6))
      end
    end
  end
end

---------------------------------------------------------------------------------------------------------------------
-- Items

local function spawn_item()
  local st = S.stage
  local a = game.random() * 6.2831853
  local r = st.edge * (0.15 + 0.75 * game.random())
  local x, z = st.cx + r * math.sin(a), st.cz + r * math.cos(a)
  local g = game.ground(x, st.floor + 150, z)
  if not g or g < st.bottom + 20 or g > st.floor + 120 then return end
  local kind = ITEM_KINDS[game.random(#ITEM_KINDS)]
  local index = game.pickup_count()
  local ok
  if kind == GIANT then
    ok = game.spawn_pickup(kind, x, g + 14, z, GIANT_FRAMES)
  else
    ok = game.spawn_pickup(kind, x, g + 14, z, 200)
  end
  if ok then S.items[#S.items + 1] = {index = index, kind = kind, born = now()} end
end

local function clear_items()
  for i = 1, #S.items do game.remove_pickup(S.items[i].index) end
  S.items = {}
end

-- Takes item i for fighter f: the items with a meaning of this mod's own.
local function take_item(i, f)
  local it = S.items[i]
  game.remove_pickup(it.index)
  table.remove(S.items, i)
  if it.kind == HEAL then
    f.dmg = math.max(f.dmg - 40, 0)
    say(f, "-40", 30)
  elseif it.kind == MINE then
    local by = f.lastBy and S.fighters[f.lastBy] or nil
    hit(nil, f, MOVES.mine, game.random() - 0.5, game.random() - 0.5)
    if by then f.lastBy = by.id end
  end
end

local function run_items()
  local t = now()
  local level = opt_items()
  -- What the players touched in the frame before.
  for p = 0, 15 do
    local kind = S.took[p]
    local f = S.fighters[p]
    if kind and f and f.inMatch then
      local x, y, z = game.pos(p)
      for i = #S.items, 1, -1 do
        local it = S.items[i]
        if it.kind == kind then
          local ix, iy, iz, _, there = game.pickup(it.index)
          if ix and (ix - x) * (ix - x) + (iz - z) * (iz - z) < 80 * 80 then
            if kind == HEAL or kind == MINE then
              take_item(i, f)
            else
              if kind == GIANT then f.giantUntil = t + GIANT_FRAMES end
              table.remove(S.items, i)
            end
            break
          end
        end
      end
    end
    S.took[p] = nil
  end
  for i = #S.items, 1, -1 do
    if t - S.items[i].born > ITEM_LIFE then
      game.remove_pickup(S.items[i].index)
      table.remove(S.items, i)
    end
  end
  if level > 0 and t >= S.nextItem then
    S.nextItem = t + ITEM_EVERY[level + 1]
    if #S.items < ITEM_MAX then spawn_item() end
  end
end

-- A hook: it may only set the script's own variables.
function before_pickup(p, kind)
  if kind == MARK then return false end
  if S.stage == nil then return true end
  if S.phase ~= "fight" then return false end
  S.took[p] = kind
  if kind == HEAL or kind == MINE then return false end
  return true
end

-- A hook: a hit by the level adds damage in place of a health point.
function before_hurt(p, points)
  if S.phase == "wait" then return true end
  S.hurt[p] = (S.hurt[p] or 0) + 1
  return false
end

-- The marks of the ring's edge: pick-ups that no glove can take. A stage without them ends at a drop or at water.
local function make_marks()
  local st = S.stage
  if S.marked or not st.marks then return end
  S.marked = true
  for n = 1, st.marks do
    local a = 6.2831853 * n / st.marks
    local x, z = st.cx + st.ring * math.sin(a), st.cz + st.ring * math.cos(a)
    game.spawn_pickup(MARK, x, (game.ground(x, st.floor + 150, z) or st.floor) + 14, z)
  end
  S.marks = game.pickup_count()
end

---------------------------------------------------------------------------------------------------------------------
-- The match

local function start_match()
  local st = find_stage()
  if not st then return end
  S.stage = st
  S.matches = S.matches + 1
  S.stock = opt_mode() == 1
  S.length = opt_time()
  S.sudden = false
  S.winner = nil
  S.eye = nil
  S.fighters = {}
  clear_items()
  make_marks()
  local list = {}
  for p = 0, 15 do
    if S.here[p] then list[#list + 1] = p end
  end
  local shadows = opt_shadows()
  for k = 0, 2 do
    if k < shadows then list[#list + 1] = 16 + k else game.hunter(k) end
  end
  for n = 1, #list do
    local f = new_fighter(list[n])
    f.stocks = opt_stocks()
    S.fighters[f.id] = f
    local x, z = start_place(st, n - 1, #list)
    f.fx, f.fz = st.cx - x, st.cz - z
    local len = sqrt(f.fx * f.fx + f.fz * f.fz)
    if len > 0 then f.fx, f.fz = f.fx / len, f.fz / len end
    if is_shadow(f.id) then
      f.vy = 0
      put_shadow(f, x, game.ground(x, st.floor + 200, z) or st.floor, z, COUNT_FRAMES + 10)
    else
      set_grey(f.id, false)
      hide_name(f.id, false)
      -- A glove comes in from a little above the ground: one that is put into a ball pushes it through the floor.
      put(f, x, z, 30)
      -- The glove and its camera look at the middle.
      game.turn(f.id, 6.2831853 * (n - 1) / #list + 3.1415927)
      look(f.id, x, st.floor + 10, z, f.fx, f.fz, now() + COUNT_FRAMES)
    end
  end
  S.most = #list
  S.phase = "count"
  S.from = now()
  S.nextItem = now() + COUNT_FRAMES + 200
end

-- A player who comes during a match fights from now on.
local function join_match(p)
  local f = new_fighter(p)
  local least = opt_stocks()
  each_fighter(function(o) if o.inMatch and o.stocks < least then least = o.stocks end end)
  f.stocks = math.max(least, 1)
  S.fighters[p] = f
  local n = 0
  each_fighter(function() n = n + 1 end)
  S.most = math.max(S.most, n)
  if S.sudden then
    leave_match(f)
  else
    come_back(f)
  end
end

local function score(f) return f.kos - f.falls end

local function end_match(winner)
  S.winner = winner
  S.phase = "end"
  S.from = now()
  clear_items()
  each_fighter(function(f)
    f.attack = nil
    f.guarding = false
    f.charging = false
    if not f.backAt then f.launch = nil end
    if is_shadow(f.id) then
      if f.id == winner then
        local x, y, z = where(f)
        if x then put_shadow(f, x, game.ground(x, y + 30, z) or y, z, END_FRAMES + 20) end
      else
        game.hunter(f.id - 16)
      end
    end
  end)
end

local function off_stage(f)
  local st = S.stage
  local x, y, z = where(f)
  if not x then return false end
  local dx, dz = x - st.cx, z - st.cz
  local far = st.ring or st.edge
  return y < st.floor - 60 or dx * dx + dz * dz > far * far
end

-- Every screen shows the winner.
local function show_winner()
  local w = S.fighters[S.winner]
  if w then sound(-1, "life") end
  local x, y, z
  if w then x, y, z = where(w) end
  if not x then
    for p = 0, 15 do drop_camera(p) end
    return
  end
  local ux, uz, turn = 0, 1, 0
  -- Of the 8 ways with a clear view, the camera looks the way that points most from the stage's middle to the winner.
  local best
  for n = 0, 7 do
    local a = 6.2831853 * n / 8
    local sx, sz = math.sin(a), math.cos(a)
    local d = (x - S.stage.cx) * sx + (z - S.stage.cz) * sz
    if (not best or d > best) and view_is_clear(x, y, z, sx, sz, {105, 95}, 40) then
      best, ux, uz, turn = d, sx, sz, a
    end
  end
  if not is_shadow(w.id) then game.turn(w.id, turn + 3.1415927) end
  for p = 0, 15 do
    if S.here[p] then
      game.camera(p, x - ux * 105, y + 95, z - uz * 105, x, y + 15, z)
      S.camera[p] = S.from + END_FRAMES + 80
    end
  end
end

-- After the match no glove falls: one that is off the stage is put back on it. A glove that was knocked out at the end
-- is seen first.
local function run_end()
  local t = now()
  local n = 0
  each_fighter(function(f)
    n = n + 1
    if is_shadow(f.id) or not S.here[f.id] then return end
    if f.settle then settle(f) end
    if f.letGo then
      let_go(f)
      f.launch = nil
      return
    end
    if game.dying(f.id) then return end
    if f.backAt and t - S.from < WINNER_AT - 10 then
      f.backAt = t + 1
      run_out(f)
    elseif off_stage(f) then
      f.backAt = nil
      local x, z = start_place(S.stage, n, 19)
      put(f, x, z, 0)
    end
  end)
  if t - S.from == WINNER_AT then show_winner() end
end

-- The time is up: the best score wins. A tie goes on as a sudden death between the tied fighters.
local function time_up()
  local best, tied = nil, 0
  each_fighter(function(f)
    if not f.inMatch then return end
    if not best or score(f) > score(best) then
      best, tied = f, 1
    elseif score(f) == score(best) then
      tied = tied + 1
    end
  end)
  if not best then
    end_match(-1)
  elseif tied == 1 then
    end_match(best.id)
  else
    local top = score(best)
    S.sudden = true
    S.suddenAt = now()
    S.stock = true
    local n = 0
    each_fighter(function(f)
      if not f.inMatch then return end
      if score(f) == top then
        f.stocks = 1
        local x, z = start_place(S.stage, n, tied)
        n = n + 1
        local len = sqrt((S.stage.cx - x) ^ 2 + (S.stage.cz - z) ^ 2)
        f.outX, f.outZ = (S.stage.cx - x) / len, (S.stage.cz - z) / len
        come_back(f, x, z)
      else
        f.backAt = nil
        f.stocks = 0
        leave_match(f)
      end
    end)
  end
end

local function next_stage()
  local kind = opt_next()
  -- A level takes 128 pick-ups while it runs, and a removed one keeps its place. The host does not start a level
  -- again for the script. So with little room left, the next match is in the next stage.
  if kind == 0 and game.pickup_count() > ROOM_LEFT then kind = 1 end
  if kind == 0 then return nil end
  local at = 1
  for i = 1, #STAGE_ORDER do
    if STAGE_ORDER[i] == game.level() then at = i end
  end
  if kind == 1 then return STAGE_ORDER[at % #STAGE_ORDER + 1] end
  local pick = game.random(#STAGE_ORDER - 1)
  if pick >= at then pick = pick + 1 end
  return STAGE_ORDER[pick]
end

local function run_fight()
  local t = now()
  -- Hits by the level.
  for p = 0, 15 do
    if S.hurt[p] then
      local f = S.fighters[p]
      if f and f.inMatch then hit(nil, f, MOVES.hazard, 0, 0) end
      S.hurt[p] = nil
    end
  end
  each_fighter(function(f)
    if not f.inMatch then
      if not is_shadow(f.id) and not game.dying(f.id) then
        if f.settle then settle(f) end
        if f.letGo then let_go(f) end
      end
      return
    end
    if is_shadow(f.id) then
      if f.backAt then run_out(f) else run_shadow(f) end
    else
      local p = f.id
      if game.dying(p) then
        f.wasDying = true
        return
      end
      if f.wasDying then
        -- The game brought the glove back at the level's start. The ring-out was counted at the death.
        f.wasDying = false
        f.backAt, f.launch = t, nil
        run_out(f)
        return
      end
      if f.settle then settle(f) end
      if f.letGo then
        let_go(f)
        return
      end
      if f.backAt then
        run_out(f)
        return
      end
      if f.launch then slide_player(f) end
      player_input(f)
      if f.slamUntil > 0 then run_slam(f) end
      run_ball(f)
      -- The way the glove faces is the way it last moved by itself.
      local x, y, z = game.pos(p)
      if f.lx and not f.launch and t >= f.stunUntil then
        local dx, dz = x - f.lx, z - f.lz
        local d2 = dx * dx + dz * dz
        if d2 > 2.25 and d2 < 900 then
          local len = sqrt(d2)
          f.fx, f.fz = dx / len, dz / len
        end
      end
      f.lx, f.ly, f.lz = x, y, z
      -- The camera at the stage's rim.
      local st = S.stage
      if st.rim then
        local dx, dz = x - st.cx, z - st.cz
        local d = sqrt(dx * dx + dz * dz)
        -- At the match's start the glove looks at the middle until it has moved there.
        if d < st.rim or t - S.from > 100 then f.inside = true end
        if d > st.rim and f.inside then
          local e = look(p, x, math.max(y, st.floor), z, dx / d, dz / d, t + 1)
          if f.eye then
            for n = 1, 3 do e[n] = f.eye[n] + (e[n] - f.eye[n]) * 0.12 end
          end
          f.eye = e
          game.camera(p, f.eye[1], f.eye[2], f.eye[3], x, y + 15, z)
          S.camera[p] = t + 1
        elseif d > st.rim - 45 and f.eye then
          game.camera(p, f.eye[1], f.eye[2], f.eye[3], x, y + 15, z)
          S.camera[p] = t + 1
        else
          f.eye = nil
        end
      end
    end
    if f.attack then run_attack(f) end
  end)
  each_fighter(function(f)
    if f.inMatch and not f.backAt and not f.letGo and (is_shadow(f.id) or not game.dying(f.id)) then check_ring(f) end
  end)
  run_items()
  watch_fight()
  -- The end of the match.
  local left = count_in()
  if S.sudden and t - S.suddenAt >= SUDDEN_FRAMES then
    end_match(-1)
  elseif S.stock then
    -- A fighter alone from the start plays on. One whose opponents went out or left the game has won.
    if left <= 1 and (S.most > 1 or left == 0) then
      local w = -1
      each_fighter(function(f) if has_stock(f) then w = f.id end end)
      end_match(w)
    end
  elseif t - S.from >= S.length then
    time_up()
  end
end

function on_death(p)
  local f = S.fighters[p]
  if f and f.inMatch and S.phase == "fight" then
    -- The game killed the glove: a fall that the script did not see, or deep water.
    f.wasDying = true
    f.launch = nil
    if not f.backAt then ring_out(f) end
  end
end

function on_join(p)
  S.here[p] = true
  S.prev[p] = 0
  S.camera[p] = nil
  if S.phase == "count" or S.phase == "fight" then join_match(p) end
end

function on_leave(p)
  S.here[p] = nil
  S.fighters[p] = nil
  drop_camera(p)
  S.frozen[p], S.grey[p], S.hidden[p], S.legend[p] = nil, nil, nil, nil
  each_fighter(function(f)
    if f.lastBy == p then f.lastBy = nil end
  end)
end

function on_start()
  if is_room() then return end
  game.lock_exit(true)
  game.checkpoints(false)
  game.ball_forms(1)
  -- The hearts, the lives and the garibs mean nothing here.
  game.view("no_hud")
  if game.tips then game.tips(false) end
  for k = game.enemy_count() - 1, 0, -1 do game.remove_enemy(k) end
end

---------------------------------------------------------------------------------------------------------------------
-- The screen

local function clock(frames)
  local s = (frames + 19) // 20
  return (s // 60) .. ":" .. string.format("%02d", s % 60)
end

-- White at 0, yellow at 60, red at 150 and over.
local function damage_color(d)
  if d < 60 then
    local b = 255 - math.floor(d * 255 / 60)
    return 0xFFFF00 + b
  end
  local g = 255 - math.floor(math.min(d - 60, 90) * 215 / 90)
  return 0xFF0000 + g * 256
end

-- A fighter's stocks or score.
local function standing(f)
  if S.stock then return f.inMatch and ("*" .. f.stocks) or "-" end
  local sc = score(f)
  return (sc > 0 and "+" or "") .. sc
end

local function fighter_line(f)
  local name = is_shadow(f.id) and ("SHADOW " .. (f.id - 15)) or ("{" .. f.id .. "}")
  return name .. " " .. math.floor(f.dmg) .. " " .. standing(f)
end

-- The fighters from the first to the last: by stocks, then by score, then by number.
local function standings()
  local list = {}
  each_fighter(function(f)
    local at = #list + 1
    while at > 1 do
      local o = list[at - 1]
      local fs, os = S.stock and has_stock(f) and f.stocks or 0, S.stock and has_stock(o) and o.stocks or 0
      if fs < os or (fs == os and score(f) <= score(o)) then break end
      list[at] = o
      at = at - 1
    end
    list[at] = f
  end)
  return list
end

local function draw()
  local t = now()
  game.hud_clear()
  local head = ""
  if S.phase == "fight" or S.phase == "count" then
    if S.sudden then
      head = "SUDDEN DEATH"
    elseif S.stock then
      head = "STOCK"
    else
      head = "TIME " .. clock(S.phase == "fight" and math.max(S.length - (t - S.from), 0) or S.length)
    end
  elseif S.phase == "end" then
    if S.winner and S.winner >= 16 then
      head = "WINNER SHADOW " .. (S.winner - 15)
    elseif S.winner and S.winner >= 0 then
      head = "WINNER {" .. S.winner .. "}"
    else
      head = "DRAW"
    end
  end
  game.board(1, head)
  -- With more than 7 fighters the board has the first 3 during the match, and all of them, two on a line, after it.
  local list = S.phase ~= "wait" and standings() or {}
  local crowd = #list > 7
  local over = S.phase == "end"
  local rows = crowd and over and 2 or 1
  for n = 1, 7 do
    local f, g = list[(n - 1) * rows + 1], rows == 2 and list[n * 2]
    if crowd and not over and n > 3 then f = nil end
    game.board(n + 1, (f and fighter_line(f) or "") .. (g and "   " .. fighter_line(g) or ""))
  end

  -- The middle of the screen: the countdown and the match's end.
  local big
  if S.phase == "count" then
    big = "" .. (3 - (t - S.from) // 20)
  elseif S.phase == "fight" and t - S.from < 20 then
    big = "GO!"
  elseif S.phase == "fight" and S.sudden and t - S.suddenAt < 30 then
    big = "SUDDEN DEATH"
  elseif S.phase == "end" and t - S.from < WINNER_AT then
    big = "FINISH!"
  elseif S.phase == "end" then
    big = S.winner >= 0 and "WINNER" or "DRAW"
  end
  local top = S.phase == "end" or S.sudden
  if big then game.hud_text(-1, 160, top and 60 or 96, big, 0xFFFFFF, big == "SUDDEN DEATH" and 2 or 3) end

  -- Each player's own place and score, for those whom the short board leaves out.
  if crowd and not over and game.effect then
    for n = 4, #list do
      local f = list[n]
      if f.id < 16 and S.here[f.id] then
        game.hud_text(f.id, 160, 192, n .. "/" .. #list .. "  " .. standing(f), 0xFFFFFF, 1)
      end
    end
  end

  for p = 0, 15 do
    local f = S.fighters[p]
    if f and S.here[p] and S.phase ~= "wait" then
      if f.inMatch and (S.phase ~= "end" or t - S.from < WINNER_AT) then
        game.hud_text(p, 160, 212, "" .. math.floor(f.dmg), damage_color(f.dmg), 3)
        if f.charging then
          local c = math.min((t - f.bDown - JAB_FRAMES) / CHARGE_FRAMES, 1)
          game.hud_box(p, 160, 229, 8 + math.floor(c * 56), 4, c >= 1 and 0xFF3030 or 0xFFD040, 230)
        elseif f.guard < GUARD_FULL then
          game.hud_box(p, 160, 229, math.max(math.floor(f.guard * 64 / GUARD_FULL), 1), 4, 0x60A0FF, 230)
        end
      end
      if f.msg and t < f.msgUntil then
        game.hud_text(p, 160, 172, f.msg, 0xFFFFFF, 2)
      elseif f.inMatch and not f.backAt and t < f.safeUntil and S.phase == "fight" then
        game.hud_text(p, 160, 172, "SAFE", 0x80FF80, 1)
      end
    end
  end
end

local function controls()
  game.legend(1, "[B] HIT")
  game.legend(2, "HOLD [B] SMASH")
  game.legend(3, "[Z] SPIN")
  game.legend(4, "[A] [Z] SLAM")
  game.legend(5, "[R] GUARD")
  game.legend(6, "BALL  [B] [A]")
end
controls()

-- What the game is told about each player in this frame: who stands still, who is gray, who sees the legend.
local function apply_states()
  local t = now()
  for p = 0, 15 do
    if S.here[p] then
      local f = S.fighters[p]
      local still = S.phase == "count" or S.phase == "end"
      local grey = false
      if f and S.phase == "fight" then
        if f.inMatch then
          still = t < f.stunUntil or f.backAt ~= nil or f.launch ~= nil or f.pending ~= nil or f.charging or f.guarding
          grey = f.guarding
        else
          grey = true
        end
      end
      if S.camera[p] and t > S.camera[p] then drop_camera(p) end
      set_grey(p, grey)
      -- A gray glove takes no input by the game's own rule.
      set_freeze(p, still and not grey)
      local show = S.phase == "count" or (game.buttons(p) or 0) & L ~= 0
      if S.legend[p] ~= show then
        S.legend[p] = show
        game.legend_show(p, show)
      end
    end
  end
end

-- With B and no ball in reach the game's glove lies down and points at its ball. The script reads B itself, so the game
-- gets B only while some glove has its ball, or is about to take it. The game has one such switch for all players.
local function filter_input()
  local kind = "none"
  if S.phase == "fight" then
    kind = "no_b"
    for p = 0, 15 do
      local f = S.fighters[p]
      if f and S.here[p] and f.inMatch and not f.backAt then
        if game.has_ball(p) then
          kind = "none"
        elseif (game.buttons(p) or 0) & B ~= 0 then
          local bx, by, bz = game.ball_pos(p)
          local x, y, z = game.pos(p)
          if bx and (bx - x) ^ 2 + (by - y) ^ 2 + (bz - z) ^ 2 < BALL_REACH * BALL_REACH then kind = "none" end
        end
      end
    end
  end
  if S.input ~= kind then
    S.input = kind
    game.input(kind)
  end
end

---------------------------------------------------------------------------------------------------------------------
-- The computer's players (the Debug menu's Bots). A bot walks to the nearest fighter whom it can hit, and hits with B:
-- jabs, and a smash now and then and on a foe with much damage: from a little way off, or while the foe can't hit back.
-- A bot that is safe waits with its attack. It guards with R against a hit that is on its way,
-- jumps now and then, throws its ball at its foe, and walks back to the middle from the stage's edge.

local function run_bots()
  local t = now()
  local st = S.stage
  for p = 0, 15 do
    local f = S.fighters[p]
    if f and S.here[p] and game.bot(p) and f.inMatch and not game.dying(p) then
      local x, _, z = game.pos(p)
      local out = sqrt((x - st.cx) ^ 2 + (z - st.cz) ^ 2)
      local best, bx, bz, foe
      each_fighter(function(v)
        if v == f or not v.inMatch or v.backAt or v.safeUntil > t + 10 then return end
        local vx, _, vz = where(v)
        if not vx then return end
        local d = (vx - x) ^ 2 + (vz - z) ^ 2
        if not best or d < best then best, bx, bz, foe = d, vx, vz, v end
      end)
      local buttons = 0
      local plan = (t // 60 + p) % 4
      if game.has_ball(p) then
        -- B bounces the ball and A slaps it away.
        local c = (t + p * 7) % 24
        buttons = c < 2 and B or c >= 6 and c < 8 and 0x8000 or 0
      elseif f.bDown then
        local held = t - f.bDown
        if f.botHold > 2 and held >= 12 and best and best < 70 * 70 then f.botHold = 0 end
        buttons = held < f.botHold and B or 0
      elseif f.safeUntil > t + 5 then
        buttons = 0
      elseif best and best < 125 * 125 then
        local near = best < 48 * 48
        local calm = foe.stunUntil > t + 10 or is_shadow(foe.id) and foe.coolUntil > t + 18
        if near and foe.attack and plan == 1 then
          buttons = R
        elseif (plan == 0 or foe.dmg >= 90 and plan ~= 3) and (S.prev[p] or 0) & B == 0 and
            (near and (calm or not is_shadow(foe.id)) or best > 70 * 70) then
          f.botHold = 34
          buttons = B
        elseif near and (t + p) % 6 < 2 then
          f.botHold = 2
          buttons = B
        end
      elseif (t + p * 13) % 90 == 0 then
        buttons = 0x8000
      end
      if out > (st.ring or st.edge) - 60 or not best then
        game.walk(p, st.cx, st.cz, buttons)
      elseif foe and is_shadow(foe.id) and best < 30 * 30 then
        -- Not into the shadow: the bot steps away from it.
        game.walk(p, 2 * x - bx, 2 * z - bz, buttons)
      else
        game.walk(p, bx, bz, buttons)
      end
    end
  end
end

-- Asks the host for the next level. An older game takes the request only while a pod race is on, so the script turns
-- one on. The players move before the race's grid. The host takes the request once: ask in each frame.
local function go_to(level, first)
  if game.to_level then
    game.to_level(level)
  else
    if first then game.pod(true, 1, 0, 1) end
    game.pod_next(level)
  end
end

function on_frame()
  local t = now()
  if is_room() then
    if t >= 60 and count_players() > 0 then
      go_to(STAGE_ORDER[1], not S.gone)
      S.gone = true
    end
    return
  end
  if S.phase == "wait" then
    if t >= 80 and count_players() > 0 and not S.gone then start_match() end
  elseif S.phase == "count" then
    if (t - S.from) % 20 == 1 then sound(-1, "tick") end
    for p = 0, 15 do
      local f = S.fighters[p]
      if f and S.here[p] then
        if f.settle then settle(f) end
        if f.letGo then let_go(f) end
      end
    end
    if t - S.from >= COUNT_FRAMES then
      S.phase = "fight"
      S.from = t
      sound(-1, "checkpoint")
    end
  elseif S.phase == "fight" then
    run_fight()
    if S.phase == "fight" then run_bots() end
  elseif S.phase == "end" then
    run_end()
    if S.gone then
      -- The players move a few frames after the request. If they are still here after 3 seconds, play on here.
      if t - S.goneAt > 60 then
        if not game.to_level then game.pod(false) end
        S.gone = false
        S.phase = "wait"
      else
        go_to(S.goneTo, false)
      end
    elseif t - S.from >= END_FRAMES then
      local level = next_stage()
      if level then
        S.gone, S.goneAt, S.goneTo = true, t, level
        go_to(level, true)
      else
        S.phase = "wait"
      end
    end
  end
  apply_states()
  filter_input()
  draw()
end
