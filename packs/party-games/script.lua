-- Party Games: a match of short minigames in the canvas, the flat arena of level 38. Every round plays one
-- minigame. Its winners get the prize in points. After the last round, the player with the most points wins the
-- match, and a new match starts.
--
-- A round has five parts: the pick (the names turn like a wheel and stop on one), the card (the minigame's name and
-- its controls), the countdown, the play and the result. A player who goes out in a minigame stands gray where they
-- are until the round ends. A player who joins during a round plays from the next round. With one player, each
-- minigame has a goal of its own to win the prize.
--
-- The floor has no objects of its own. The script marks rings, lines and pads with the game's pick-ups, and the
-- hook before_pickup keeps a glove from taking them.
--
-- The minigames:
--   1 RING BASH    Gloves slide and bump each other. A glove outside the ring is out. The last one in wins.
--   2 FLAG CALL    A flag's color shows. Press its button in time. A wrong or late press is out.
--   3 COLOR DASH   A color shows. Stand on the pad of that color before the lava comes.
--   4 LAVA SKIP    Lava sweeps the floor, faster each time. Jump over it.
--   5 LAST GARIB   Players take 1 or 2 crystals from a row in turn. Who takes the black potion is out.
--   6 STATUES      Run to the far line. A glove that moves while the light is red goes back to the start.
--   7 ICE CHASE    Hunters chase the gloves over ice, inside a ring. A touch is out.
--   8 ECHO         A row of buttons shows, one longer each time. Press them in the same order.
--   9 BIG GLOVE    Take the red potion to grow. A big glove knocks the others out of the ring.
--  10 GIANT TAG    One glove is big and chases the others in the ring. The others win if one of them lasts.
--  11 TUG          Two teams pull a rope with A. The team that is pulled over the line loses.
--  12 LONG SHOT    Press A fast to load the shot. The glove that flies the farthest wins.

-- The pause menu has no Checkpoint: it would take a player out of the arena.
game.pause_row("checkpoint", false)

-- The courts: each minigame plays at its own place in the arena. A level holds 128 pick-ups, and a pick-up that a
-- script removes still counts. So the script makes every mark once, at the level's start, and never removes one.
local RING_COURT = {0, 1300}   -- a ring: RING BASH and ICE CHASE
local BIG_COURT = {-800, 1300} -- a ring with the red potion in its middle: BIG GLOVE
local PAD_COURT = {800, 1300}  -- five pads of pick-ups, each of one color: COLOR DASH
local ROW_COURT = {0, 2010}    -- a row of crystals that ends in a black potion: LAST GARIB
local RUN_COURT = {0, 500}     -- a start line and a far line: STATUES
local STAGE = {-800, 2200}     -- bare floor: FLAG CALL, LAVA SKIP and ECHO
local TUG_COURT = {800, 2200}  -- a middle line and two end lines: TUG
local RADIUS = 260             -- the rings' radius
local CX, CZ = 0, 1300 -- the middle of the round's court
local GY = 13          -- a standing glove's height over the floor
local TAU = 6.2831853
local A, B, Z = 0x8000, 0x4000, 0x2000
local RED, BLUE, YELLOW, GREEN, WHITE, GRAY = 0xFF3030, 0x4070FF, 0xFFE020, 0x40E050, 0xFFFFFF, 0xA0A0A0
-- Pick-up kinds used as marks.
local CRYSTAL, RUBY, BLACK_POTION, BIG_POTION = 14, 13, 1, 4

-- The parts' lengths in frames, 20 a second. A test may change them.
party = {pick = 50, card = 120, ready = 60, result = 100, final = 300}

local function rounds()
  return game.option(0, "ROUNDS", 9, 3, 18, 3)
end
local function game_set()
  return game.option(1, "GAMES", 0, 0, 3, 1, "ALL|SET 1|SET 2|SET 3")
end
local function order()
  return game.option(2, "ORDER", 0, 0, 1, 1, "MIXED|IN TURN")
end
local function prize()
  return game.option(3, "PRIZE", 10, 5, 50, 5)
end
local function only_game()
  return game.option(4, "ONLY GAME", 0, 0, 12, 1)
end

local f = 0              -- this frame
local phase = "wait"     -- wait, pick, card, ready, play, result, final
local phaseAt = 0        -- the frame the phase began
local round = 0
local mg = nil           -- the round's minigame
local mgNumber = 0
local bag = {}           -- the minigames still to play before any repeats
local inp = {}           -- the round's players, in order
local alive = {}         -- by player: still in the round
local solo = false       -- the round has one player
local pending = {}       -- by player: goes out at the end of this frame
local winners = {}       -- the round's winners
local team = {}          -- by player: 1 (RED) or 2 (BLUE) in a minigame with teams
local points = {}        -- by player
local P, V, last = {}, {}, {} -- by player: place, speed, and the place a frame ago
local held = {}          -- by player: the buttons a frame ago
local now = {}           -- by player: the buttons this frame
local hud = {}           -- title, info, cue, cueColor, cueSize, and mine: by player, a text and a color
local hudDrawn = nil
local playAt = 0
local joinAt = 0         -- the frame the last player came in
local watching = {}      -- by player: the player whose view they see while they are out

-- ---- Helpers

local function players()
  local list = {}
  for p = 0, 15 do
    if game.has_player(p) then
      list[#list + 1] = p
    end
  end
  return list
end

local function alive_list()
  local list = {}
  for _, p in ipairs(inp) do
    if alive[p] and game.has_player(p) then
      list[#list + 1] = p
    end
  end
  return list
end

local function tell(p, text, frames)
  game.show(p, text, frames or 40)
end

local function pressed(p, mask)
  return (now[p] or 0) & mask ~= 0 and (held[p] or 0) & mask == 0
end

-- One pick-up as a mark on the floor.
local function mark(kind, x, z)
  game.spawn_pickup(kind, x, 12, z, 120)
end

local function ring(x, z, radius, count, kind)
  for i = 0, count - 1 do
    local a = i * TAU / count
    mark(kind, x + radius * math.cos(a), z + radius * math.sin(a))
  end
end

-- The round's players in a circle around the middle.
local function spread(radius)
  for i, p in ipairs(inp) do
    local a = (i - 1) * TAU / #inp
    game.place(p, CX + radius * math.cos(a), GY, CZ + radius * math.sin(a))
  end
end

-- The round's players side by side on a line across x.
local function line_up(z)
  for i, p in ipairs(inp) do
    game.place(p, CX + (i - (#inp + 1) / 2) * 50, GY, z)
  end
end

-- A player who is out stands gray where they are, and the game takes no input from them.
local function bench(p)
  game.set_out(p, true)
end

local function dist_mid(p)
  local q = P[p]
  if not q then
    return 0
  end
  local dx, dz = q.x - CX, q.z - CZ
  return math.sqrt(dx * dx + dz * dz)
end

local function out(p)
  if alive[p] then
    pending[p] = true
  end
end

local function clear_hunters()
  for k = 0, 3 do
    game.hunter(k)
  end
end

-- Ends the round. Only players who are still in the level win.
local function finish(list)
  winners = {}
  for _, p in ipairs(list) do
    if game.has_player(p) then
      winners[#winners + 1] = p
      points[p] = (points[p] or 0) + prize()
    end
  end
  clear_hunters()
  game.view("none")
  game.set_surface("none")
  phase, phaseAt = "result", f
end

-- Takes this frame's players out. Ends the round when one player is left, or none. Players who all go out in the
-- same frame draw: no one wins.
local function settle()
  if mg.own_end then
    -- This minigame ends itself: a player who goes out only stands gray.
    for _, p in ipairs(alive_list()) do
      if pending[p] then
        alive[p] = false
        bench(p)
        tell(p, "OUT", 60)
      end
    end
    pending = {}
    return
  end
  local before = alive_list()
  local batch = 0
  for _, p in ipairs(before) do
    if pending[p] then
      batch = batch + 1
    end
  end
  if batch > 0 and batch == #before and #before > 1 then
    for _, p in ipairs(before) do
      alive[p] = false
      bench(p)
    end
    pending = {}
    finish({})
    return
  end
  for _, p in ipairs(before) do
    if pending[p] then
      alive[p] = false
      bench(p)
      tell(p, "OUT", 60)
    end
  end
  pending = {}
  local left = alive_list()
  if #left == 0 then
    finish({})
  elseif #left == 1 and not solo then
    finish(left)
  end
end

-- Gloves that touch push each other apart, harder the faster they met.
local bumpAt = {}
local function bumps(list, power)
  for i = 1, #list do
    for j = i + 1, #list do
      local a, b = list[i], list[j]
      local pa, pb = P[a], P[b]
      if pa and pb and math.abs(pa.y - pb.y) < 30 then
        local dx, dz = pb.x - pa.x, pb.z - pa.z
        local d2 = dx * dx + dz * dz
        local key = a * 16 + b
        if d2 < 38 * 38 and (bumpAt[key] or -99) + 5 <= f then
          bumpAt[key] = f
          local d = math.sqrt(d2)
          if d < 0.01 then
            dx, dz, d = 1, 0, 1
          end
          local nx, nz = dx / d, dz / d
          local closing = (V[a].x - V[b].x) * nx + (V[a].z - V[b].z) * nz
          if closing < 0 then
            closing = 0
          end
          local push = power * (3 + closing)
          game.push(b, nx * push, 0, nz * push)
          game.push(a, -nx * push, 0, -nz * push)
        end
      end
    end
  end
end

-- A glove outside the ring is out.
local function ring_out(radius)
  for _, p in ipairs(alive_list()) do
    if dist_mid(p) > radius + 8 then
      out(p)
    end
  end
end

-- A hunter's touch pushes a glove away from it.
local shoveAt = {}
local function hunter_shove(count, power)
  for k = 0, count - 1 do
    local p = game.hunter_touch(k)
    local hx, _, hz = game.hunter_pos(k)
    if p and hx and alive[p] and P[p] and (shoveAt[p] or -99) + 12 <= f then
      shoveAt[p] = f
      local dx, dz = P[p].x - hx, P[p].z - hz
      local d = math.sqrt(dx * dx + dz * dz)
      if d < 0.01 then
        dx, dz, d = 1, 0, 1
      end
      game.push(p, dx / d * power, 0, dz / d * power)
    end
  end
end

local function seconds_left(limit, t)
  return (limit * 20 - t + 19) // 20
end

-- ---- The minigames. Each has a name, its legend, setup (marks and places, at the card), start (at the end of the
-- countdown) and tick (each frame of play, with the frames since the start). A minigame with frozen = true takes the
-- buttons itself: the gloves stand still.

local games = {}
local S = {} -- the running minigame's own state

games[1] = {
  name = "RING BASH",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = RING_COURT,
  setup = function()
    spread(120)
  end,
  start = function()
    game.slippery(true)
    if solo then
      game.hunter(0, 6, CX, 0, CZ + 210, 20)
      game.hunter(1, 6, CX, 0, CZ - 210, 20)
    end
  end,
  tick = function(t)
    local limit = solo and 40 or 60
    hud.info = "TIME " .. seconds_left(limit, t)
    bumps(alive_list(), 1.0)
    if solo then
      hunter_shove(2, 16)
    end
    ring_out(RADIUS)
    if t >= limit * 20 then
      finish(solo and alive_list() or {})
    end
  end,
}

games[2] = {
  name = "FLAG CALL",
  legend = {"[A]  RED", "[B]  BLUE"},
  frozen = true,
  court = STAGE,
  setup = function()
    line_up(CZ - 40)
    S.calls, S.state, S.until_ = 0, "gap", 0
  end,
  start = function()
    S.until_ = f + 40
  end,
  tick = function(t)
    local cap = solo and 15 or 30
    hud.info = "CALL " .. S.calls .. "/" .. cap
    if S.state == "gap" then
      hud.cue = nil
      if f >= S.until_ then
        S.calls = S.calls + 1
        S.want = game.random(2)
        S.state = "call"
        -- The shortest call is 14 frames: an online player's press comes a few frames late.
        S.until_ = f + math.max(14, 30 - S.calls)
        S.answer = {}
      end
      return
    end
    hud.cue = S.want == 1 and "RED" or "BLUE"
    hud.cueColor = S.want == 1 and RED or BLUE
    local list = alive_list()
    local open = 0
    for _, p in ipairs(list) do
      if S.answer[p] == nil then
        local a, b = pressed(p, A), pressed(p, B)
        if a or b then
          S.answer[p] = (a and not b and S.want == 1) or (b and not a and S.want == 2)
        else
          open = open + 1
        end
      end
    end
    if f >= S.until_ or open == 0 then
      for _, p in ipairs(list) do
        if not S.answer[p] then
          out(p)
        end
      end
      S.state = "gap"
      S.until_ = f + game.random(math.max(12, 40 - S.calls), math.max(24, 70 - 2 * S.calls))
      S.last = S.calls >= cap
    end
  end,
  after = function()
    if S.last and S.state == "gap" then
      finish(alive_list())
    end
  end,
}

-- COLOR DASH's pads: a name, the cue's color and the pick-up whose look has that color. The pads stand on a half
-- circle beyond the gloves, where the game's camera shows them all. A glove runs about 5 units a frame: the two end
-- pads are 240 apart, and the shortest call is 38 frames.
local PADS = {
  {"WHITE", GRAY, 0}, {"YELLOW", YELLOW, 5}, {"RED", RED, 4}, {"GREEN", GREEN, 2}, {"BLACK", 0x202020, 1},
}
local function pad_place(i)
  local a = TAU / 2 + (i - 1) * TAU / 8
  return PAD_COURT[1] + 120 * math.cos(a), PAD_COURT[2] + 120 * math.sin(a)
end

games[3] = {
  name = "COLOR DASH",
  legend = {"STICK  MOVE"},
  court = PAD_COURT,
  setup = function()
    spread(40)
    S.calls, S.state, S.until_, S.pad = 0, "rest", 0, 0
  end,
  start = function()
    S.until_ = f + 30
  end,
  tick = function(t)
    local cap = solo and 8 or 12
    hud.info = "CALL " .. S.calls .. "/" .. cap
    bumps(alive_list(), 0.5)
    if S.state == "rest" then
      hud.cue = nil
      if f >= S.until_ then
        local pad = game.random(#PADS - 1)
        if pad >= S.pad then
          pad = pad + 1
        end
        if S.pad == 0 then
          pad = game.random(#PADS)
        end
        S.pad = pad
        S.calls = S.calls + 1
        S.state = "call"
        S.until_ = f + math.max(38, 86 - 5 * S.calls)
      end
    elseif S.state == "call" then
      hud.cue, hud.cueColor = PADS[S.pad][1], PADS[S.pad][2]
      if f >= S.until_ then
        local x, z = pad_place(S.pad)
        for _, p in ipairs(alive_list()) do
          local dx, dz = P[p].x - x, P[p].z - z
          if dx * dx + dz * dz > 45 * 45 then
            out(p)
          end
        end
        game.set_surface("lava", 4)
        S.state = "lava"
        S.until_ = f + 20
      end
    elseif f >= S.until_ then
      game.set_surface("none")
      S.state = "rest"
      S.until_ = f + 30
      S.last = S.calls >= cap
    end
  end,
  after = function()
    if S.last and S.state == "rest" then
      finish(alive_list())
    end
  end,
}

games[4] = {
  name = "LAVA SKIP",
  legend = {"[A]  JUMP"},
  court = STAGE,
  setup = function()
    line_up(CZ - 40)
    S.jumps, S.hit = 0, 0
  end,
  start = function()
    S.hit = f + 50
  end,
  tick = function(t)
    local cap = solo and 20 or 50
    hud.info = "JUMPS " .. S.jumps .. "/" .. cap
    local d = S.hit - f
    if d > 0 and d <= 10 then
      -- The lava rises for half a second before it sweeps.
      game.set_surface("lava", 0.5 + (10 - d) * 0.9)
    elseif d == 0 then
      game.set_surface("lava", 9)
      for _, p in ipairs(alive_list()) do
        if P[p].y < GY + 7 then
          out(p)
        end
      end
      S.jumps = S.jumps + 1
    elseif d == -2 then
      game.set_surface("none")
      local period = math.max(21, 46 - 2 * S.jumps)
      if S.jumps > 6 then
        period = period + game.random(0, 8)
      end
      S.hit = f + period
      S.last = S.jumps >= cap
    end
  end,
  after = function()
    if S.last then
      finish(alive_list())
    end
  end,
}

-- LAST GARIB's row: 12 crystals, then the black potion. The marks stay. A hunter stands behind the next one to
-- take, and steps along the row. A row starts at a random crystal, so its length differs. The game's camera looks
-- toward smaller z: the row lies beyond the gloves, where every player sees it.
local ROW_Z, ROW_COUNT = ROW_COURT[2] - 90, 13
local function row_x(i)
  return ROW_COURT[1] + (i - (ROW_COUNT + 1) / 2) * 30
end

local function point_at_row()
  if S.front <= ROW_COUNT then
    game.hunter(0, 6, row_x(S.front), 0, ROW_Z - 40, 1200)
  end
end

local function new_row()
  S.front = game.random(1, 6)
  point_at_row()
end

-- Takes the row's next pick-up. True when it was the black potion.
local function take_one()
  S.front = S.front + 1
  point_at_row()
  return S.front > ROW_COUNT
end

local function row_left()
  return math.max(0, ROW_COUNT - S.front) -- the crystals before the black potion
end
local RIVAL = -1
local function turn_name(p)
  return p == RIVAL and "RIVAL" or "P" .. (p + 1)
end

-- The turns go by the players' numbers, and the rival comes last.
local function turn_key(p)
  return p == RIVAL and 99 or p
end

-- The one of the list whose turn comes after who's.
local function turn_after(list, who)
  local nxt, first = nil, nil
  for _, p in ipairs(list) do
    if not first or turn_key(p) < turn_key(first) then
      first = p
    end
    if turn_key(p) > turn_key(who) and (not nxt or turn_key(p) < turn_key(nxt)) then
      nxt = p
    end
  end
  return nxt or first
end

games[5] = {
  name = "LAST GARIB",
  legend = {"[A]  TAKE 1", "[B]  TAKE 2"},
  frozen = true,
  court = ROW_COURT,
  setup = function()
    line_up(CZ)
    new_row()
    local list = alive_list()
    if solo then
      list[#list + 1] = RIVAL
    end
    S.who, S.until_, S.pause, S.fresh = list[game.random(#list)], 0, 0, false
  end,
  start = function()
    S.until_ = f + 100
  end,
  tick = function(t)
    -- The players in turn: the round's players who are in, and the rival with one player.
    local list = alive_list()
    if solo then
      list[#list + 1] = RIVAL
    end
    hud.info = "LEFT " .. row_left()
    if S.pause > f then
      hud.cue = nil
      return
    end
    if S.fresh then
      new_row()
      S.fresh = false
      S.until_ = f + 100
    end
    -- A player who left the game on their turn loses the turn.
    local here = false
    for _, p in ipairs(list) do
      here = here or p == S.who
    end
    if not here then
      S.who = turn_after(list, S.who)
      S.until_ = f + 100
    end
    local p = S.who
    if p == nil then
      return
    end
    hud.cue, hud.cueColor = turn_name(p), p == RIVAL and GRAY or YELLOW
    local take = 0
    if p == RIVAL then
      if f >= S.until_ - 70 then
        take = row_left() % 3
        if take == 0 or game.random(4) == 1 then
          take = game.random(2)
        end
      end
    elseif pressed(p, B) then
      take = 2
    elseif pressed(p, A) or f >= S.until_ then
      take = 1
    end
    if take == 0 then
      return
    end
    local poisoned = take_one()
    if take == 2 and not poisoned then
      poisoned = take_one()
    end
    S.pause = f + 25
    S.until_ = S.pause + 100
    S.who = turn_after(list, p)
    if poisoned then
      if p == RIVAL then
        finish(alive_list())
        return
      end
      out(p)
      S.fresh = true
    end
  end,
}

-- The gloves run toward smaller z, away from the game's camera: the far line is ahead of them on the screen.
local RUN_FROM, RUN_TO = RUN_COURT[2] + 420, RUN_COURT[2] - 420

games[6] = {
  name = "STATUES",
  legend = {"STICK  MOVE"},
  court = RUN_COURT,
  own_end = true,
  setup = function()
    line_up(RUN_FROM)
    S.state, S.until_, S.done, S.safe = "go", 0, {}, {}
  end,
  start = function()
    game.hunter(0, 6, CX, 0, RUN_TO - 80, 1200)
    S.until_ = f + game.random(30, 70)
  end,
  tick = function(t)
    local limit = solo and 40 or 55
    hud.info = "TIME " .. seconds_left(limit, t)
    if S.state == "go" then
      hud.cue, hud.cueColor = "GO", GREEN
      if f >= S.until_ then
        S.state, S.until_ = "warn", f + 14
      end
    elseif S.state == "warn" then
      hud.cue, hud.cueColor = "STOP", YELLOW
      if f >= S.until_ then
        S.state, S.until_ = "watch", f + game.random(30, 60)
        game.view("tint", RED)
      end
    else
      hud.cue, hud.cueColor = "STOP", RED
      -- A glove that moves while the light is red is out.
      for _, p in ipairs(alive_list()) do
        if not S.safe[p] and V[p].x * V[p].x + V[p].z * V[p].z > 1.0 then
          out(p)
        end
      end
      if f >= S.until_ then
        S.state, S.until_ = "go", f + game.random(30, 70)
        game.view("none")
      end
    end
    -- Every glove that reaches the far line wins.
    local running = 0
    for _, p in ipairs(alive_list()) do
      if not S.safe[p] and not pending[p] then
        if P[p].z <= RUN_TO then
          S.safe[p] = true
          S.done[#S.done + 1] = p
          game.freeze(p, true)
        else
          running = running + 1
        end
      end
    end
    if running == 0 or t >= limit * 20 then
      finish(S.done)
    end
  end,
}

games[7] = {
  name = "ICE CHASE",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = RING_COURT,
  setup = function()
    spread(100)
    S.hunters = 0
  end,
  start = function()
    game.slippery(true)
    S.next = f
  end,
  tick = function(t)
    hud.info = "TIME " .. seconds_left(45, t)
    if f >= S.next and S.hunters < 4 then
      local a = game.random() * TAU
      game.hunter(S.hunters, 6, CX + 240 * math.cos(a), 0, CZ + 240 * math.sin(a), 30)
      S.hunters = S.hunters + 1
      S.next = f + ((S.hunters == 1 and #inp >= 3) and 0 or 300)
    end
    for k = 0, S.hunters - 1 do
      local p = game.hunter_touch(k)
      if p then
        out(p)
      end
    end
    ring_out(RADIUS)
    if t >= 45 * 20 then
      finish(alive_list())
    end
  end,
}

local KEYS = {{"A", A, RED}, {"B", B, BLUE}, {"Z", Z, YELLOW}}

games[8] = {
  name = "ECHO",
  legend = {"[A]  RED", "[B]  BLUE", "[Z]  YELLOW"},
  frozen = true,
  court = STAGE,
  setup = function()
    line_up(CZ - 40)
    S.seq = {game.random(3), game.random(3)}
    S.state, S.at = "gap", 0
  end,
  start = function()
    S.at = f + 20
  end,
  tick = function(t)
    local cap = solo and 7 or 10
    hud.info = "LENGTH " .. #S.seq .. "/" .. cap
    hud.cue = nil
    if S.state == "gap" then
      if f >= S.at then
        S.seq[#S.seq + 1] = game.random(3)
        S.state, S.at = "show", f
      end
    elseif S.state == "show" then
      local i, step = (f - S.at) // 18 + 1, (f - S.at) % 18
      if i > #S.seq then
        S.state, S.at = "input", f + #S.seq * 25 + 20
        S.done, S.failed = {}, {}
        for _, p in ipairs(alive_list()) do
          S.done[p] = 0
        end
      elseif step < 12 then
        hud.cue, hud.cueColor = KEYS[S.seq[i]][1], KEYS[S.seq[i]][3]
      end
    else
      hud.cue, hud.cueColor = "?", WHITE
      local open = 0
      for _, p in ipairs(alive_list()) do
        if not S.failed[p] and S.done[p] < #S.seq then
          local hit, count = 0, 0
          for k = 1, 3 do
            if pressed(p, KEYS[k][2]) then
              hit, count = k, count + 1
            end
          end
          if count == 1 and hit == S.seq[S.done[p] + 1] then
            S.done[p] = S.done[p] + 1
            tell(p, S.done[p] .. "/" .. #S.seq, 30)
          elseif count > 0 then
            S.failed[p] = true
          end
          if not S.failed[p] and S.done[p] < #S.seq then
            open = open + 1
          end
        end
      end
      if f >= S.at or open == 0 then
        for _, p in ipairs(alive_list()) do
          if S.failed[p] or S.done[p] < #S.seq then
            out(p)
          end
        end
        S.state, S.at = "gap", f + 30
        S.last = #S.seq >= cap
      end
    end
  end,
  after = function()
    if S.last and S.state == "gap" then
      finish(alive_list())
    end
  end,
}

games[9] = {
  name = "BIG GLOVE",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = BIG_COURT,
  setup = function()
    spread(140)
    S.big, S.potion, S.next, S.hunters = {}, false, 0, {}
  end,
  start = function()
    S.next = f + 60
    if solo then
      game.hunter(0, 6, CX + 200, 0, CZ, 40)
      game.hunter(1, 6, CX - 200, 0, CZ, 40)
      S.hunters = {true, true}
    end
  end,

  tick = function(t)
    hud.info = "TIME " .. seconds_left(60, t)
    local list = alive_list()
    -- The potion in the middle has its power from time to time. The first glove to touch it then is big for 6
    -- seconds.
    if not S.potion and f >= S.next then
      S.potion = true
    end
    if S.potion then
      hud.cue, hud.cueColor = "POTION", RED
      for _, p in ipairs(list) do
        if S.potion and dist_mid(p) < 32 then
          S.potion = false
          S.big[p] = f + 120
          S.next = f + 220
          game.spell(p, "hercules", 120)
        end
      end
    else
      hud.cue = nil
    end
    bumps(list, 0.6)
    -- A big glove's touch throws a small glove away from it.
    for _, a in ipairs(list) do
      if (S.big[a] or 0) > f then
        for _, b in ipairs(list) do
          if (S.big[b] or 0) <= f then
            local dx, dz = P[b].x - P[a].x, P[b].z - P[a].z
            local d = math.sqrt(dx * dx + dz * dz)
            local key = 256 + a * 16 + b
            if d < 55 and (bumpAt[key] or -99) + 15 <= f then
              bumpAt[key] = f
              if d < 0.01 then
                dx, dz, d = 1, 0, 1
              end
              game.push(b, dx / d * 34, 6, dz / d * 34)
            end
          end
        end
      end
    end
    if solo then
      -- With one player, two hunters are the rivals: they push a small glove, and a big glove's touch beats them.
      local p = list[1]
      local left = 0
      for k = 0, 1 do
        if S.hunters[k + 1] then
          left = left + 1
          local hx, _, hz = game.hunter_pos(k)
          if p and hx and (S.big[p] or 0) > f then
            local dx, dz = P[p].x - hx, P[p].z - hz
            if dx * dx + dz * dz < 60 * 60 then
              game.hunter(k)
              S.hunters[k + 1] = false
              left = left - 1
            end
          end
        end
      end
      if p and (S.big[p] or 0) <= f then
        hunter_shove(2, 18)
      end
      hud.info = "TIME " .. seconds_left(60, t) .. "  LEFT " .. left
      if left == 0 then
        finish(alive_list())
        return
      end
    end
    ring_out(RADIUS)
    if t >= 60 * 20 then
      finish({})
    end
  end,
}

games[10] = {
  name = "GIANT TAG",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = RING_COURT,
  own_end = true,
  min = 2,
  setup = function()
    S.giant = inp[game.random(#inp)]
    S.runners = {}
    for _, p in ipairs(inp) do
      if p ~= S.giant then
        S.runners[#S.runners + 1] = p
      end
    end
    for i, p in ipairs(S.runners) do
      local a = (i - 1) * TAU / #S.runners
      game.place(p, CX + 200 * math.cos(a), GY, CZ + 200 * math.sin(a))
      hud.mine[p] = {"RUN", BLUE}
    end
    game.place(S.giant, CX, GY, CZ)
    hud.mine[S.giant] = {"GIANT", RED}
  end,
  start = function()
    game.spell(S.giant, "hercules", 30 * 20)
    game.boost(S.giant, 20, 0, 0)
  end,
  tick = function(t)
    hud.info = "TIME " .. seconds_left(30, t)
    -- The giant left the game or the ring: the others win.
    if not game.has_player(S.giant) or dist_mid(S.giant) > RADIUS + 40 then
      finish(S.runners)
      return
    end
    local g = P[S.giant]
    local left = 0
    for _, p in ipairs(S.runners) do
      if alive[p] and game.has_player(p) then
        local dx, dz = P[p].x - g.x, P[p].z - g.z
        if (dx * dx + dz * dz < 48 * 48 and math.abs(P[p].y - g.y) < 50) or dist_mid(p) > RADIUS + 8 then
          out(p)
        else
          left = left + 1
        end
      end
    end
    if left == 0 then
      finish({S.giant})
    elseif t >= 30 * 20 then
      finish(S.runners)
    end
  end,
}

-- TUG: the rope's knot starts over the middle line. RED stands on the side of smaller x and pulls that way. A team
-- loses when the knot is pulled TUG_END past the middle to the other team's side.
local TUG_END = 150

local function tug_side(list)
  local here = {}
  for _, p in ipairs(list) do
    if game.has_player(p) then
      here[#here + 1] = p
    end
  end
  return here
end

-- Puts both teams along the rope, and draws the rope as lines from glove to glove.
local function tug_place()
  local red, blue = tug_side(S.red), tug_side(S.blue)
  local chain = {}
  for i = #red, 1, -1 do
    chain[#chain + 1] = red[i]
  end
  for i, p in ipairs(red) do
    game.place(p, CX + S.off - 20 - 40 * i, GY, CZ)
  end
  for i, p in ipairs(blue) do
    game.place(p, CX + S.off + 20 + 40 * i, GY, CZ)
    chain[#chain + 1] = p
  end
  for k = 0, 14 do
    if chain[k + 2] then
      game.line(k, chain[k + 1], chain[k + 2], WHITE)
    else
      game.line(k)
    end
  end
  if S.rival then
    game.hunter(0, 1, CX + S.off + (S.rival == 1 and -70 or 70), 0, CZ, 1200)
  end
end

games[11] = {
  name = "TUG",
  legend = {"[A]  PULL"},
  frozen = true,
  court = TUG_COURT,
  own_end = true,
  setup = function()
    S.off, S.red, S.blue = 0, {}, {}
    local first = game.random(2)
    for i, p in ipairs(inp) do
      team[p] = (i + first) % 2 + 1
      local list = team[p] == 1 and S.red or S.blue
      list[#list + 1] = p
      hud.mine[p] = team[p] == 1 and {"RED", RED} or {"BLUE", BLUE}
    end
    -- With one player, a rival pulls for the other team.
    if solo then
      S.rival = 3 - team[inp[1]]
    end
    tug_place()
  end,
  start = function()
  end,
  tick = function(t)
    hud.info = "TIME " .. seconds_left(30, t)
    local red, blue = tug_side(S.red), tug_side(S.blue)
    local pull = {0, 0}
    for side, list in ipairs({red, blue}) do
      for _, p in ipairs(list) do
        if pressed(p, A) then
          pull[side] = pull[side] + 1 / #list
        end
      end
    end
    if S.rival and game.random(100) <= 27 then
      pull[S.rival] = 1
    end
    -- A team whose players have all left the game loses.
    if #red == 0 and S.rival ~= 1 then
      finish(S.blue)
      return
    elseif #blue == 0 and S.rival ~= 2 then
      finish(S.red)
      return
    end
    S.off = S.off + 7 * (pull[2] - pull[1])
    tug_place()
    if S.off >= TUG_END then
      finish(S.blue)
    elseif S.off <= -TUG_END then
      finish(S.red)
    elseif t >= 30 * 20 then
      finish(S.off > 0 and S.blue or (S.off < 0 and S.red or {}))
    end
  end,
}

-- LONG SHOT: 6 seconds to load the shot, then every glove flies 12 units for each press.
local SHOT_FROM, SHOT_STEP, SHOT_GOAL = RUN_FROM - 60, 12, 40

games[12] = {
  name = "LONG SHOT",
  legend = {"[A]  POWER"},
  frozen = true,
  court = RUN_COURT,
  own_end = true,
  setup = function()
    S.n, S.x, S.state = {}, {}, "load"
    for i, p in ipairs(inp) do
      S.n[p] = 0
      S.x[p] = CX + (i - (#inp + 1) / 2) * 50
      game.place(p, S.x[p], GY, SHOT_FROM)
    end
  end,
  start = function()
  end,
  tick = function(t)
    local list = alive_list()
    if S.state == "load" then
      hud.info = "TIME " .. seconds_left(6, t)
      for _, p in ipairs(list) do
        if pressed(p, A) then
          S.n[p] = S.n[p] + 1
        end
        hud.mine[p] = {"POWER " .. S.n[p], YELLOW}
      end
      if t >= 6 * 20 then
        S.state, S.at = "fly", f
      end
    elseif S.state == "fly" then
      hud.info = nil
      local u = (f - S.at) / 40
      for _, p in ipairs(list) do
        local d = S.n[p] * SHOT_STEP
        game.place(p, S.x[p], GY + d * u * (1 - u), SHOT_FROM - d * u)
      end
      if f - S.at >= 40 then
        S.state, S.at = "land", f
      end
    elseif f >= S.at + 40 then
      -- The farthest glove wins. Gloves that flew the same share the win.
      local best, won = solo and SHOT_GOAL or 1, {}
      for _, p in ipairs(list) do
        if S.n[p] > best then
          best, won = S.n[p], {p}
        elseif S.n[p] == best then
          won[#won + 1] = p
        end
      end
      finish(won)
    end
  end,
}

-- ---- The computer's players (the Debug menu's Bots): what a bot does in each minigame. A bot makes a mistake now
-- and then, by its number and the round.

local function bot_nearest(p, list)
  local best, bx, bz
  for _, q in ipairs(list) do
    if q ~= p and P[q] then
      local d = (P[q].x - P[p].x) ^ 2 + (P[q].z - P[p].z) ^ 2
      if not best or d < best then
        best, bx, bz = d, P[q].x, P[q].z
      end
    end
  end
  return bx, bz, best
end

-- Away from a place, and back toward the ring's middle the farther out the glove is.
local function bot_flee(p, x, z)
  if not x then
    game.walk(p, CX, CZ)
    return
  end
  local dx, dz = P[p].x - x, P[p].z - z
  local d = math.sqrt(dx * dx + dz * dz) + 0.01
  local pull = 2.2 * dist_mid(p) / RADIUS
  dx, dz = dx / d + (CX - P[p].x) / RADIUS * pull, dz / d + (CZ - P[p].z) / RADIUS * pull
  game.walk(p, P[p].x + dx * 100, P[p].z + dz * 100)
end

local function bot_hunter(p, count)
  local best, bx, bz
  for k = 0, count - 1 do
    local hx, _, hz = game.hunter_pos(k)
    if hx then
      local d = (hx - P[p].x) ^ 2 + (hz - P[p].z) ^ 2
      if not best or d < best then
        best, bx, bz = d, hx, hz
      end
    end
  end
  return bx, bz
end

local function bot_mash(p)
  game.press(p, (f + p) % (2 + p % 2) == 0 and A or 0)
end

local bot = {
  [1] = function(p)
    local x, z = bot_nearest(p, alive_list())
    if x and dist_mid(p) < 170 then
      game.walk(p, x, z)
    else
      game.walk(p, CX, CZ)
    end
  end,
  [2] = function(p)
    local buttons = 0
    if S.state == "call" and S.answer[p] == nil and (f + p) % 4 == 0 then
      local wrong = (S.calls * 7 + p * 5 + round) % 13 == 0
      buttons = ((S.want == 1) ~= wrong) and A or B
    end
    game.press(p, buttons)
  end,
  [3] = function(p)
    local x, z = CX, CZ
    if S.state ~= "rest" and S.pad > 0 then
      x, z = pad_place(S.pad)
      -- A slow start, later with each call for some bots.
      if S.state == "call" and S.until_ - f > 50 - (p % 3) * S.calls then
        x, z = CX, CZ
      end
    end
    if (P[p].x - x) ^ 2 + (P[p].z - z) ^ 2 > 15 * 15 then
      game.walk(p, x, z)
    else
      game.press(p)
    end
  end,
  [4] = function(p)
    local d = S.hit - f
    game.press(p, (d <= 7 + p % 2 and d >= 3) and A or 0)
  end,
  [5] = function(p)
    local buttons = 0
    if S.who == p and S.pause <= f and S.until_ - f == 70 - p * 3 then
      buttons = row_left() % 3 == 2 and B or A
    end
    game.press(p, buttons)
  end,
  [6] = function(p)
    local late = S.state == "warn" and (p + round) % 5 == 0 and S.until_ - f > 2
    if not S.safe[p] and (S.state == "go" or late) then
      game.walk(p, P[p].x, RUN_TO - 60)
    else
      game.press(p)
    end
  end,
  [7] = function(p)
    bot_flee(p, bot_hunter(p, S.hunters))
  end,
  [8] = function(p)
    local buttons = 0
    if S.state == "input" and not S.failed[p] and S.done[p] and S.done[p] < #S.seq and (f + p) % 6 == 0 then
      local key = S.seq[S.done[p] + 1]
      if #S.seq > 5 + (p + round) % 5 then
        key = key % 3 + 1
      end
      buttons = KEYS[key][2]
    end
    game.press(p, buttons)
  end,
  [9] = function(p)
    local list = alive_list()
    if (S.big[p] or 0) > f then
      local x, z = bot_nearest(p, list)
      game.walk(p, x or CX, z or CZ)
      return
    end
    for _, q in ipairs(list) do
      if (S.big[q] or 0) > f then
        bot_flee(p, P[q].x, P[q].z)
        return
      end
    end
    if dist_mid(p) > 20 then
      game.walk(p, CX, CZ)
    else
      game.press(p)
    end
  end,
  [10] = function(p)
    if p == S.giant then
      local x, z = bot_nearest(p, alive_list())
      game.walk(p, x or CX, z or CZ)
    elseif P[S.giant] then
      bot_flee(p, P[S.giant].x, P[S.giant].z)
    end
  end,
  [11] = bot_mash,
  [12] = function(p)
    if S.state == "load" then
      bot_mash(p)
    else
      game.press(p)
    end
  end,
}

local function bot_frame()
  for _, p in ipairs(alive_list()) do
    if game.bot(p) and P[p] and not pending[p] then
      bot[mgNumber](p)
    end
  end
end

-- The sets: all, then one for each of the three party games that the minigames' ideas come from.
local SETS = {{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12}, {1, 2, 3, 11}, {4, 5, 6, 12}, {7, 8, 9, 10}}

-- ---- The match

local function draw_board()
  local list = players()
  table.sort(list, function(a, b)
    local pa, pb = points[a] or 0, points[b] or 0
    return pa > pb or (pa == pb and a < b)
  end)
  game.board(1, phase == "final" and "FINAL" or "ROUND " .. round .. "/" .. rounds())
  -- The four players with the most points, each with the number that the HUD calls them by. The game draws about 180
  -- characters of text in a frame: a longer board would push other text off the screen.
  for i = 1, 7 do
    local p = i <= 4 and list[i]
    game.board(i + 1, p and ("P" .. (p + 1) .. " {" .. p .. "} " .. (points[p] or 0)) or "")
  end
end

local function draw_hud()
  local key = (hud.title or "") .. "|" .. (hud.info or "") .. "|" .. (hud.cue or "") .. "|" .. (hud.cueColor or 0)
  for p = 0, 15 do
    local mine = hud.mine and hud.mine[p]
    if mine and game.has_player(p) then
      key = key .. "|" .. p .. mine[1]
    end
  end
  if key == hudDrawn then
    return
  end
  hudDrawn = key
  game.hud_clear()
  if hud.title then
    game.hud_box(-1, 160, 20, 150, hud.info and 28 or 16, 0x101828, 190)
    game.hud_text(-1, 160, hud.info and 14 or 20, hud.title, YELLOW)
    if hud.info then
      game.hud_text(-1, 160, 27, hud.info, WHITE)
    end
  end
  if hud.cue then
    local size = hud.cueSize or 3
    game.hud_box(-1, 160, 66, size == 3 and 120 or 200, 34, hud.cueColor or WHITE, 210)
    game.hud_text(-1, 160, 66, hud.cue, WHITE, size)
  end
  -- Each player's own line: a team or a count.
  for p = 0, 15 do
    local mine = hud.mine and hud.mine[p]
    if mine and game.has_player(p) then
      game.hud_box(p, 160, 214, 110, 18, mine[2], 200)
      game.hud_text(p, 160, 214, mine[1], WHITE, 2)
    end
  end
end

-- A player who is out of the round, or who joined during it, sees the view of a player who is still in.
local function spectate()
  local list = alive_list()
  for p = 0, 15 do
    if game.has_player(p) then
      local q = nil
      if not alive[p] and #list > 0 then
        q = watching[p]
        if not (q and alive[q] and game.has_player(q)) then
          q = list[1]
        end
      end
      if q ~= watching[p] then
        if q then
          game.watch(p, q)
        else
          game.watch(p)
        end
        watching[p] = q
      end
    else
      watching[p] = nil
    end
  end
end

-- Ends everything a minigame may have set.
local function clean()
  clear_hunters()
  game.slippery(false)
  game.set_surface("none")
  game.view("none")
  for line = 1, 6 do
    game.legend(line, "")
  end
  for k = 0, 15 do
    game.line(k)
  end
  for p = 0, 15 do
    if game.has_player(p) then
      game.set_out(p, false)
      game.freeze(p, false)
      game.legend_show(p, false)
      game.spell(p, "hercules", 0)
      game.boost(p)
      game.watch(p)
    end
  end
  watching = {}
  team = {}
  hud.mine = {}
  hud.cueSize = nil
end

-- True when the minigame can be played by that many players.
local function fits(n, count)
  return count >= (games[n].min or 1)
end

-- The minigames that this round's wheel shows: the chosen set's, for the players who are here.
local function wheel()
  local list = {}
  if only_game() > 0 and fits(only_game(), #players()) then
    return {only_game()}
  end
  for _, n in ipairs(SETS[game_set() + 1]) do
    if fits(n, #players()) then
      list[#list + 1] = n
    end
  end
  return list
end

local function pick_game()
  local list = wheel()
  if #list == 1 then
    return list[1]
  end
  if order() == 1 then
    -- In turn: the next of the set's minigames that these players can play.
    return list[(round - 1) % #list + 1]
  end
  -- Mixed: every minigame of the bag once before any repeats.
  if #bag == 0 then
    for i, n in ipairs(SETS[game_set() + 1]) do
      bag[i] = n
    end
  end
  local can = {}
  for i, n in ipairs(bag) do
    if fits(n, #players()) then
      can[#can + 1] = i
    end
  end
  if #can == 0 then
    return list[game.random(#list)]
  end
  return table.remove(bag, can[game.random(#can)])
end

-- The pick is over: the round's players go to the minigame's court and see its card.
local function show_card()
  inp = players()
  if #inp == 0 then
    phase, hud = "wait", {}
    return
  end
  if not fits(mgNumber, #inp) then
    mgNumber = pick_game()
  end
  mg = games[mgNumber]
  CX, CZ = mg.court[1], mg.court[2]
  solo = #inp == 1
  alive, pending, winners, S, bumpAt, shoveAt = {}, {}, {}, {}, {}, {}
  hud.mine, hud.cueSize = {}, nil
  for _, p in ipairs(inp) do
    alive[p] = true
    game.freeze(p, true)
    game.legend_show(p, true)
  end
  for i, text in ipairs(mg.legend) do
    game.legend(i, text)
  end
  mg.setup()
  phase, phaseAt = "card", f
end

local function next_round()
  clean()
  if #players() == 0 then
    phase, hud = "wait", {}
    return
  end
  round = round + 1
  if round > rounds() then
    phase, phaseAt = "final", f
    return
  end
  mgNumber = pick_game()
  mg = games[mgNumber]
  phase, phaseAt = "pick", f
end

local function new_match()
  round, bag = 0, {}
  for p = 0, 15 do
    points[p] = 0
  end
  next_round()
end

-- The players' numbers as a text, the first six of them.
local function names(list)
  local text = ""
  for i, p in ipairs(list) do
    if i > 6 then
      return text .. " +" .. (#list - 6)
    end
    text = text .. (i > 1 and " " or "") .. "P" .. (p + 1)
  end
  return text
end

-- The pick-ups are marks: no glove takes one.
function before_pickup(p, kind)
  return false
end

-- Every mark, once.
function on_start()
  if game.level() ~= 38 then
    return
  end
  ring(RING_COURT[1], RING_COURT[2], RADIUS, 20, CRYSTAL)
  ring(BIG_COURT[1], BIG_COURT[2], RADIUS, 20, CRYSTAL)
  mark(BIG_POTION, BIG_COURT[1], BIG_COURT[2])
  for i, pad in ipairs(PADS) do
    local x, z = pad_place(i)
    ring(x, z, 26, 5, pad[3])
    mark(pad[3], x, z)
  end
  for i = 1, ROW_COUNT do
    mark(i == ROW_COUNT and BLACK_POTION or CRYSTAL, row_x(i), ROW_Z)
  end
  for i = -3, 3 do
    mark(RUBY, RUN_COURT[1] + i * 100, RUN_FROM - 30)
    mark(CRYSTAL, RUN_COURT[1] + i * 100, RUN_TO)
  end
  for i = -1, 1 do
    mark(RUBY, TUG_COURT[1], TUG_COURT[2] + i * 60)
    mark(CRYSTAL, TUG_COURT[1] - TUG_END, TUG_COURT[2] + i * 60)
    mark(CRYSTAL, TUG_COURT[1] + TUG_END, TUG_COURT[2] + i * 60)
  end
end

function on_join(p)
  points[p] = 0
  joinAt = game.frame()
  game.no_hurt(true)
  if phase ~= "wait" and phase ~= "pick" and phase ~= "final" then
    -- A player who joins during a round stands at the side until the next round.
    bench(p)
    game.place(p, CX - 300 + p * 40, GY, CZ - 320)
  end
end

function on_leave(p)
  alive[p] = false
  pending[p] = nil
  points[p] = 0
  team[p] = nil
end

function on_frame()
  f = game.frame()
  if game.level() ~= 38 then
    return
  end
  -- Each player's place, speed and buttons. A glove outside the arena, at the level's start, comes in.
  for p = 0, 15 do
    if game.has_player(p) then
      local x, y, z = game.pos(p)
      if z < -80 and not game.dying(p) then
        x, y, z = CX - 300 + p * 40, GY, CZ - 320
        game.place(p, x, y, z)
        last[p] = nil
      end
      local q = last[p] or {x = x, y = y, z = z}
      P[p] = {x = x, y = y, z = z}
      V[p] = {x = x - q.x, z = z - q.z}
      -- A place set by the script is no speed.
      if V[p].x * V[p].x + V[p].z * V[p].z > 60 * 60 then
        V[p] = {x = 0, z = 0}
      end
      last[p] = P[p]
      now[p] = game.buttons(p) or 0
    else
      P[p], V[p], last[p], now[p] = nil, nil, nil, 0
    end
  end

  if phase == "wait" then
    -- The players who start the level together come in during its first 3 seconds. The match waits for them.
    if #players() > 0 and f >= 100 and f >= joinAt + 40 then
      new_match()
    end
  elseif phase == "pick" then
    -- The wheel: the names turn, slower each time, and stop on the round's minigame.
    local list, t = wheel(), f - phaseAt
    hud.title, hud.info = "PARTY GAMES", "ROUND " .. round .. "/" .. rounds()
    hud.cueSize, hud.cueColor = 2, 0x303030
    if t >= party.pick - 20 or #list < 2 then
      hud.cue, hud.cueColor = mg.name, 0x206020
    else
      hud.cue = games[list[(t // 3) % #list + 1]].name
    end
    if #players() == 0 then
      phase, hud = "wait", {}
    elseif t >= party.pick then
      hud.cue = nil
      show_card()
    end
  elseif phase == "card" then
    hud.title, hud.info, hud.cue = mg.name, "ROUND " .. round .. "/" .. rounds(), nil
    if #alive_list() == 0 then
      next_round()
    elseif f >= phaseAt + party.card then
      phase, phaseAt = "ready", f
    end
  elseif phase == "ready" then
    local left = party.ready - (f - phaseAt)
    hud.cue, hud.cueColor = "" .. (left + 19) // 20, 0x303030
    if #alive_list() == 0 then
      next_round()
    elseif left <= 0 then
      phase, phaseAt, playAt = "play", f, f
      hud.cue = nil
      for _, p in ipairs(inp) do
        if not mg.frozen then
          game.freeze(p, false)
        end
        tell(p, "START", 20)
      end
      mg.start()
    end
  elseif phase == "play" then
    -- A glove that dies in a fall is out.
    for _, p in ipairs(alive_list()) do
      if game.dying(p) then
        out(p)
      end
    end
    mg.tick(f - playAt)
    if phase == "play" then
      bot_frame()
    end
    if phase == "play" then
      settle()
    end
    if phase == "play" and mg.after then
      mg.after()
    end
    if phase == "play" then
      spectate()
    end
    if phase == "result" then
      hud.cue = nil
      for _, p in ipairs(players()) do
        game.freeze(p, true)
        tell(p, "FINISH", 30)
      end
    end
  elseif phase == "result" then
    hud.info = #winners > 0 and "WINNER " .. names(winners) or (solo and "MISS" or "DRAW")
    hud.cue = nil
    if f == phaseAt + 30 then
      for _, w in ipairs(winners) do
        tell(w, "+" .. prize(), 60)
      end
    end
    if f >= phaseAt + party.result then
      next_round()
    end
  elseif phase == "final" then
    local best, list = -1, {}
    for _, p in ipairs(players()) do
      local n = points[p] or 0
      if n > best then
        best, list = n, {p}
      elseif n == best then
        list[#list + 1] = p
      end
    end
    hud.title, hud.cue = "PARTY GAMES", nil
    hud.info = (best > 0 and #list > 0) and "WINNER " .. names(list) or "DRAW"
    if f >= phaseAt + party.final then
      new_match()
    end
  end

  draw_hud()
  if f % 10 == 0 then
    draw_board()
  end
  for p = 0, 15 do
    held[p] = now[p]
  end
end
