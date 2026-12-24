-- Party Games: a match of short minigames in the canvas, the flat arena of level 38. Every round plays one
-- minigame. Its winners get the prize in points. After the last round, the player with the most points wins the
-- match, and a new match starts.
--
-- A round has five parts: the pick (the names turn like a wheel and stop on one), the card (the minigame's name and
-- its controls), the countdown, the play and the result. A player who goes out in a minigame stands gray where they
-- are until the round ends, and sees the whole court. A player who joins during a round plays from the next round.
-- With one player, each minigame has a goal of its own to win the prize.
--
-- The floor has no objects of its own. The script marks rings, lines and pads with the game's pick-ups, and the
-- hook before_pickup keeps a glove from taking them.
--
-- The minigames:
--   1 RING BASH    Gloves slide and bump each other. A glove outside the ring is out. The last one in wins.
--   2 FLAG CALL    A flag's color shows. Press its button in time. A wrong or late press is out.
--   3 COLOR DASH   A color shows. Stand on the pad of that color before the lava comes.
--   4 LAVA SKIP    Lava sweeps the floor, faster each time. Jump over it. Later, some lava sinks back.
--   5 LAST GARIB   Players take 1 or 2 crystals from a row in turn. Who takes the black potion is out.
--   6 STATUES      Run to the far line. A glove that moves while the light is red is out.
--   7 ICE CHASE    Hunters chase the gloves over ice, inside a ring. A touch is out.
--   8 ECHO         A row of buttons shows, one longer each time. Press them in the same order.
--   9 BIG GLOVE    Take the red potion when it is ready, and grow. A big glove knocks the others out of the ring.
--  10 GIANT TAG    One glove is big and chases the others in the ring. The others win if one of them lasts.
--  11 TUG          Two teams pull a rope with A. The team whose first glove is pulled over the middle line loses.
--  12 LONG SHOT    Press A fast to load the shot. The glove that flies the farthest wins.

-- The calls game.tips, move_pickup, hide_name, effect and sound are newer than the others. An older game lacks them:
-- there, the marks stay where they are and the signs are texts and hops alone.

-- The pause menu has no Checkpoint: it would take a player out of the arena.
game.pause_row("checkpoint", false)

-- The courts: each minigame plays at its own place in the arena. A level holds 128 pick-ups, and a pick-up that a
-- script removes still counts. So the script makes every mark once, at the level's start, and never removes one.
-- The arena's floor has three painted hexagons around 0, 1600. The rings stand clear of their lines: no painted line
-- looks like a ring's edge.
local RING_COURT = {0, 1600}     -- a ring: RING BASH, ICE CHASE and GIANT TAG
local BIG_COURT = {-1180, 1000}  -- a ring with the red potion in its middle: BIG GLOVE
local PAD_COURT = {1180, 1000}   -- five pads of pick-ups, each of one color: COLOR DASH
local ROW_COURT = {0, 2610}      -- a row of crystals that ends in a black potion: LAST GARIB
local RUN_COURT = {0, 500}       -- a start line and a far line: STATUES and LONG SHOT
local STAGE = {-1080, 2350}      -- bare floor: FLAG CALL, LAVA SKIP and ECHO
local TUG_COURT = {1040, 2350}   -- a middle line: TUG
local RADIUS = 240               -- the rings' radius
local RING_MARKS = 28
local CX, CZ = 0, 1300 -- the middle of the round's court
local GY = 13          -- a standing glove's height over the floor
local TAU = 6.2831853
local A, B, Z = 0x8000, 0x4000, 0x2000
local RED, BLUE, YELLOW, GREEN, WHITE, GRAY = 0xFF3030, 0x4070FF, 0xFFE020, 0x40E050, 0xFFFFFF, 0xA0A0A0
-- Pick-up kinds used as marks.
local CRYSTAL, RUBY, BLACK_POTION, BLUE_POTION, YELLOW_POTION, BIG_POTION = 14, 13, 1, 6, 5, 4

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
local hud = {}           -- title, info, cue, cueColor, cueSize; by player, mine: a text and a color, and own: a cue
local hudDrawn = nil
local playAt = 0
local cardFrames = 0
local joinAt = 0         -- the frame the last player came in
local seen = {}          -- by minigame: this match has played it
local fallen = 0         -- how many players went out in this round
local fling = {}         -- by player: a throw, its direction and its last frame
local viewed = {}        -- by player: the script's camera is on
local eyeNow = nil       -- the script's camera: its place and the place it looks at
local rowSize = 1        -- the gloves in the longest row on the stage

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

-- A short burst of the game's own at a glove or a place, and a sound for one player, or for everyone with -1.
local function effect(kind, at)
  if game.effect and at then
    game.effect(kind, at.x, at.y + 12, at.z)
  end
end

local function sound(p, kind)
  if game.sound then
    game.sound(p, kind)
  end
end

local function hide_tag(p, on)
  if game.hide_name then
    game.hide_name(p, on)
  end
end

-- One pick-up as a mark on the floor. Gives its number.
local function mark(kind, x, z)
  game.spawn_pickup(kind, x, 12, z, 120)
  return game.pickup_count() - 1
end

-- Shows a mark, or takes it out of sight.
local function show_mark(k, x, z, on)
  if game.move_pickup and k then
    game.move_pickup(k, x, on and 12 or -3000, z)
  end
end

local function ring(x, z, radius, count, kind)
  for i = 0, count - 1 do
    local a = i * TAU / count
    mark(kind, x + radius * math.cos(a), z + radius * math.sin(a))
  end
end

-- Puts a glove at its place for the round. A glove that slid or rolled when the last round ended goes on after
-- game.place, so the script holds every glove at its place until the play starts.
local spots = {}
local function stand(p, x, z, angle)
  spots[p] = {x, z, angle}
  game.place(p, x, GY, z)
  if angle then
    game.turn(p, angle)
  end
end

local function hold_spots()
  for _, p in ipairs(inp) do
    local at = spots[p]
    if at and game.has_player(p) then
      stand(p, at[1], at[2], at[3])
    end
  end
end

-- The round's players in a circle around the middle.
local function spread(radius)
  for i, p in ipairs(inp) do
    local a = (i - 1) * TAU / #inp
    stand(p, CX + radius * math.cos(a), CZ + radius * math.sin(a))
  end
end

-- Gloves side by side with their faces to the camera, in rows of six at most. first is the number of the first row.
-- Gives the number of the next row.
local function rows_of(list, first)
  local rows = (#list + 5) // 6
  local size = rows > 0 and (#list + rows - 1) // rows or 0
  for i, p in ipairs(list) do
    local row, k = (i - 1) // size, (i - 1) % size
    row = row + first
    -- Every other row stands half a place to the side, so no glove hides one behind it.
    stand(p, CX + (k - (size - 1) / 2) * 50 + row % 2 * 25, CZ - row * 60, 0)
  end
  rowSize = math.max(rowSize, size)
  return first + rows
end

local function line_up()
  rowSize = 1
  rows_of(inp, 0)
end

-- A player who is out stands gray where they are, without a name tag, and the game takes no input from them.
local function bench(p)
  game.set_out(p, true)
  hide_tag(p, true)
  game.legend_show(p, false)
  hud.mine[p] = nil
  fling[p] = nil
end

-- A small hop and a sound: the sign of a right answer.
local function hop(p)
  if P[p].y < GY + 3 then
    game.push(p, 0, 9, 0)
  end
  sound(p, "garib")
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
      effect("stars", P[p])
      sound(p, "good")
    end
  end
  table.sort(winners)
  clear_hunters()
  game.view("no_hud")
  game.set_surface("none")
  -- On dry ground the gloves stop, and the winners stay in the ring.
  game.slippery(false)
  if not mg.keep_mine then
    hud.mine = {}
  end
  for _, p in ipairs(players()) do
    game.legend_show(p, false)
  end
  phase, phaseAt = "result", f
end

-- One player goes out of the round.
local function fall(p)
  alive[p] = false
  bench(p)
  tell(p, "OUT", 60)
  effect("explosion", P[p])
  sound(p, "bad")
end

-- Takes this frame's players out. Ends the round when one player is left, or none. The last players who go out in the
-- same frame share the win. When that is everyone in the round, no one wins. It is the same when a ring's time runs
-- out: the gloves that are left share the win, if any glove went out.
local function settle()
  if mg.own_end then
    -- This minigame ends itself: a player who goes out only stands gray.
    for _, p in ipairs(alive_list()) do
      if pending[p] then
        fall(p)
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
    if fallen > 0 then
      pending = {}
      finish(before)
      return
    end
    for _, p in ipairs(before) do
      fall(p)
    end
    pending = {}
    finish({})
    return
  end
  fallen = fallen + batch
  for _, p in ipairs(before) do
    if pending[p] then
      fall(p)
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

-- Throws a glove in a direction for some frames, at the same speed for every glove, so a throw's strength is its
-- length. The game caps a glove's speed at 14 units a frame, but at 35 from its first cartwheel to the level's end.
-- So a throw adds only the speed that the glove lacks: a fixed push would send some gloves twice as far as others.
local THROW_SPEED = 14
local function throw(p, nx, nz, frames)
  fling[p] = {x = nx, z = nz, last = f + frames - 1}
end

local function run_flings()
  for _, p in ipairs(inp) do
    local t = fling[p]
    if t and V[p] then
      game.push(p, t.x * THROW_SPEED - V[p].x, 0, t.z * THROW_SPEED - V[p].z)
      if f >= t.last then
        fling[p] = nil
      end
    end
  end
end

-- The way from one glove or place to another, and how far it is.
local function way(from, to)
  local dx, dz = to.x - from.x, to.z - from.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 0.01 then
    return 1, 0, 0
  end
  return dx / d, dz / d, d
end

-- Gloves that touch throw each other apart. Each glove flies as far as the other's speed at the touch sends it. With
-- power 0, a touch is only a nudge.
local bumpAt = {}
local function between(a, b)
  return {x = (a.x + b.x) / 2, y = (a.y + b.y) / 2, z = (a.z + b.z) / 2}
end

local function bump(p, nx, nz, power, speed)
  if power > 0 then
    throw(p, nx, nz, math.max(1, math.floor(power * (1 + speed / 3))))
  else
    game.push(p, nx * 4, 0, nz * 4)
  end
end

local function bumps(list, power)
  for i = 1, #list do
    for j = i + 1, #list do
      local a, b = list[i], list[j]
      local pa, pb = P[a], P[b]
      if pa and pb and math.abs(pa.y - pb.y) < 30 and math.abs(pa.x - pb.x) < 38 and math.abs(pa.z - pb.z) < 38 then
        local nx, nz, d = way(pa, pb)
        local key = a * 16 + b
        if d < 38 and (bumpAt[key] or -99) + 8 <= f then
          bumpAt[key] = f
          local fromA = math.max(0, V[a].x * nx + V[a].z * nz)
          local fromB = math.max(0, -V[b].x * nx - V[b].z * nz)
          bump(b, nx, nz, power, fromA)
          bump(a, -nx, -nz, power, fromB)
          if power > 0 then
            effect("stars", between(pa, pb))
          end
        end
      end
    end
  end
end

-- A glove that is out may slide on over the ice. It stops right outside the ring.
local function hold_outside()
  for _, p in ipairs(inp) do
    local d = not alive[p] and game.has_player(p) and dist_mid(p) or 0
    if d > RADIUS + 25 then
      local k = (RADIUS + 25) / d
      game.place(p, CX + (P[p].x - CX) * k, P[p].y, CZ + (P[p].z - CZ) * k)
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

-- A hunter's touch throws a glove away from it.
local shoveAt = {}
local function hunter_shove(count, frames)
  for k = 0, count - 1 do
    local p = game.hunter_touch(k)
    local hx, _, hz = game.hunter_pos(k)
    if p and hx and alive[p] and P[p] and (shoveAt[p] or -99) + 12 <= f then
      shoveAt[p] = f
      local nx, nz = way({x = hx, z = hz}, P[p])
      throw(p, nx, nz, frames)
      effect("stars", P[p])
    end
  end
end

local function seconds_left(limit, t)
  return (limit * 20 - t + 19) // 20
end

-- ---- The minigames. Each has a name, its legend, setup (marks and places, at the card), start (at the end of the
-- countdown) and tick (each frame of play, with the frames since the start). A minigame with frozen = true takes the
-- buttons itself: the gloves stand still. eye gives the camera that shows the whole court: its place and the place it
-- looks at. With own_view = true, the players who are in play with the game's own camera.

local function ring_eye()
  -- To the left of the ring: its edge stands clear of the board's names.
  return CX - 70, 420, CZ + 533, CX - 70, 0, CZ + 5
end

local function stage_eye()
  -- The rows stand a little to the right on the screen, clear of the board.
  local far = math.max(230, (rowSize - 1) * 82 + 45)
  local x = CX - far * 0.15
  return x, 60 + far * 0.35, CZ + far, x, 45, CZ
end

local games = {}
local S = {} -- the running minigame's own state

games[1] = {
  name = "RING BASH",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = RING_COURT,
  ring = true,
  eye = ring_eye,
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
    local limit = solo and 30 or 45
    hud.info = "TIME " .. seconds_left(limit, t)
    -- The throws grow with the time.
    bumps(alive_list(), 1.5 + t / 90)
    if solo then
      hunter_shove(2, 3)
    end
    ring_out(RADIUS)
    if t >= limit * 20 then
      finish((solo or fallen > 0) and alive_list() or {})
    end
  end,
}

games[2] = {
  name = "FLAG CALL",
  legend = {"[A]  RED", "[B]  BLUE"},
  frozen = true,
  court = STAGE,
  eye = stage_eye,
  setup = function()
    line_up()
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
        sound(-1, "tick")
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
          if S.answer[p] then
            hop(p)
          end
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

-- COLOR DASH's pads: a name, the cue's color, the pick-up whose look has that color, and how many stand around the
-- middle one. The lava hides crystals and shows potions, so every pad is of potions. The pads stand on a half
-- circle beyond the gloves, where the game's camera shows them all. A glove runs about 5 units a frame: the two end
-- pads are 240 apart, and the shortest call is 38 frames.
local PADS = {
  {"BLUE", BLUE, BLUE_POTION}, {"YELLOW", 0xC0A000, YELLOW_POTION, 7}, {"RED", RED, BIG_POTION}, {"GREEN", GREEN, 2},
  {"BLACK", 0x202020, BLACK_POTION},
}
local function pad_place(i)
  local a = TAU / 2 + (i - 1) * TAU / 8
  return PAD_COURT[1] + 120 * math.cos(a), PAD_COURT[2] + 120 * math.sin(a)
end

games[3] = {
  name = "COLOR DASH",
  legend = {"STICK  MOVE"},
  court = PAD_COURT,
  eye = function()
    return CX, 300, CZ + 330, CX, 0, CZ - 132
  end,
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
    bumps(alive_list(), 0)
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
        sound(-1, "tick")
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
          else
            hop(p)
          end
        end
        game.set_surface("lava", 2)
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
  eye = stage_eye,
  setup = function()
    line_up()
    S.jumps, S.hit, S.fake = 0, 0, 0
  end,
  start = function()
    S.hit = f + 50
  end,
  tick = function(t)
    local cap = solo and 20 or 25
    hud.info = "JUMPS " .. S.jumps .. "/" .. cap
    -- The stick and other gloves' slaps move no glove out of its row.
    for _, p in ipairs(inp) do
      local at, q = spots[p], P[p]
      if at and q and (q.x - at[1]) ^ 2 + (q.z - at[2]) ^ 2 > 9 then
        game.place(p, at[1], q.y, at[2])
      end
    end
    local d, e = S.hit - f, S.fake - f
    if e > 0 and e <= 10 then
      -- This lava only rises and sinks back.
      game.set_surface("lava", 0.5 + math.min(10 - e, e) * 0.9)
    elseif e == 0 then
      game.set_surface("none")
    elseif d > 0 and d <= 10 then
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
      if S.jumps > 8 and game.random(4) == 1 then
        S.fake = f + period
        period = period + game.random(16, 26)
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

-- LAST GARIB's row: 12 crystals, then the black potion. The camera moves along the row: it stands right before the
-- next crystal and looks along the row to the potion. Crystals that are gone vanish. In an older game they lie behind
-- the camera. The gloves stand on both sides of the row and move along with the camera. The glove whose turn it is
-- stands at the next crystal. A row starts at a random crystal, so its length differs.
local ROW_Z, ROW_COUNT = ROW_COURT[2], 13
local function row_x(i)
  return ROW_COURT[1] + (i - (ROW_COUNT + 1) / 2) * 30
end

local rowMarks = {} -- the row's pick-ups by their places

-- The first row has 5 to 10 crystals, the later ones 3 to 7.
local function new_row(first)
  S.front = first and game.random(3, 8) or game.random(6, 10)
  for i = 1, ROW_COUNT do
    show_mark(rowMarks[i], row_x(i), ROW_Z, i > S.front)
  end
end

-- Takes the row's next pick-up. True when it was the black potion.
local function take_one()
  S.front = S.front + 1
  show_mark(rowMarks[S.front], row_x(S.front), ROW_Z, false)
  effect("sparkles", {x = row_x(S.front), y = 0, z = ROW_Z})
  sound(-1, S.front > ROW_COUNT and "boom" or "garib")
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

-- Moves the camera and the gloves toward their places at the row's next crystal.
local function row_places(atOnce)
  local x = row_x(math.min(S.front, ROW_COUNT))
  S.x = atOnce and x or S.x + (x - S.x) * 0.3
  local list = {}
  for i, p in ipairs(inp) do
    list[i] = p
  end
  if solo then
    list[#list + 1] = RIVAL
  end
  for i, p in ipairs(list) do
    local side, k = i % 2 == 1 and 1 or -1, (i - 1) // 2
    local dx, dz = 60 + k // 2 * 50, side * (48 + k % 2 * 44)
    if p == S.who and alive[p] ~= false then
      dx, dz = 12, side * 26
    end
    local at = S.at[p]
    if atOnce or not at then
      at = {dx, dz}
    else
      at = {at[1] + (dx - at[1]) * 0.3, at[2] + (dz - at[2]) * 0.3}
    end
    S.at[p] = at
    if p == RIVAL then
      game.hunter(0, 6, S.x + at[1], 0, ROW_Z + at[2], 1200)
    elseif game.has_player(p) then
      game.place(p, S.x + at[1], GY, ROW_Z + at[2])
      game.turn(p, -TAU / 4)
    end
  end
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

-- A turn lasts at most 4 seconds. After 5 black potions, every glove that is left wins.
local TURN, TAKE_PAUSE, POTIONS = 80, 14, 5

games[5] = {
  name = "LAST GARIB",
  legend = {"[A]  TAKE 1", "[B]  TAKE 2"},
  frozen = true,
  court = ROW_COURT,
  eye = function()
    return S.x - 146, 150, ROW_Z + 5, S.x + 196, 0, ROW_Z + 5
  end,
  setup = function()
    new_row(true)
    local list = alive_list()
    if solo then
      list[#list + 1] = RIVAL
    end
    S.who, S.until_, S.pause, S.fresh, S.potions = list[game.random(#list)], 0, 0, false, 0
    S.at = {}
    row_places(true)
  end,
  start = function()
    S.until_ = f + TURN
  end,
  tick = function(t)
    -- The players in turn: the round's players who are in, and the rival with one player.
    local list = alive_list()
    if solo then
      list[#list + 1] = RIVAL
    end
    hud.info = "LEFT " .. row_left()
    row_places()
    for _, p in ipairs(list) do
      hud.mine[p] = nil
    end
    if S.pause > f then
      hud.cue = nil
      return
    end
    if S.potions >= POTIONS then
      finish(alive_list())
      return
    end
    if S.fresh then
      new_row()
      S.fresh = false
      S.until_ = f + TURN
    end
    -- A player who left the game on their turn loses the turn.
    local here = false
    for _, p in ipairs(list) do
      here = here or p == S.who
    end
    if not here then
      S.who = turn_after(list, S.who)
      S.until_ = f + TURN
    end
    local p = S.who
    if p == nil then
      return
    end
    hud.cue, hud.cueColor = turn_name(p), p == RIVAL and GRAY or YELLOW
    if p ~= RIVAL then
      hud.mine[p] = {"YOUR TURN", GREEN}
    end
    local take = 0
    if p == RIVAL then
      if f >= S.until_ - 50 then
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
    S.pause = f + TAKE_PAUSE
    S.until_ = S.pause + TURN
    S.who = turn_after(list, p)
    if poisoned then
      if p == RIVAL then
        finish(alive_list())
        return
      end
      out(p)
      S.pause = f + 40
      S.fresh = true
      S.potions = S.potions + 1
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
  own_view = true,
  -- The players who are out see the gloves that run, from behind the last one.
  eye = function()
    local back = nil
    for _, p in ipairs(alive_list()) do
      if P[p] and not S.safe[p] and (not back or P[p].z > back) then
        back = P[p].z
      end
    end
    if phase == "card" or phase == "ready" then
      S.back = RUN_FROM
    else
      -- The result shows the winners at the far line.
      back = phase == "result" and #winners > 0 and RUN_TO or back or S.back
      S.back = S.back + (back - S.back) * 0.1
    end
    return CX, 170, S.back + 260, CX, 0, S.back - 80
  end,
  setup = function()
    for i, p in ipairs(inp) do
      stand(p, CX + (i - (#inp + 1) / 2) * 50, RUN_FROM, TAU / 2)
    end
    S.state, S.until_, S.done, S.safe = "go", 0, {}, {}
  end,
  start = function()
    game.hunter(0, 6, CX, 0, RUN_TO - 80, 1200)
    -- The red light's tint shows the game's own counts again, so they stay for the whole minigame.
    game.view("none")
    S.until_ = f + game.random(30, 70)
  end,
  tick = function(t)
    local limit = solo and 40 or 55
    hud.info = "TIME " .. seconds_left(limit, t)
    if S.state == "go" then
      hud.cue, hud.cueColor = "GO", GREEN
      if f >= S.until_ then
        S.state, S.until_ = "warn", f + 14
        sound(-1, "tick")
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
          effect("sparkles", P[p])
          sound(p, "garib")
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
  ring = true,
  eye = ring_eye,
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
    -- A hunter comes in at the ring's edge, stands there for 3 seconds and then chases.
    if f >= S.next and S.hunters < 4 then
      local a = game.random() * TAU
      game.hunter(S.hunters, 6, CX + 225 * math.cos(a), 0, CZ + 225 * math.sin(a), 60)
      S.hunters = S.hunters + 1
      S.next = f + (S.hunters == 1 and #inp >= 3 and 140 or 240)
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
  eye = stage_eye,
  setup = function()
    line_up()
    S.seq = {game.random(3), game.random(3), game.random(3)}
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
      local i, step = (f - S.at) // 15 + 1, (f - S.at) % 15
      if step == 0 and i <= #S.seq then
        sound(-1, "tick")
      end
      if i > #S.seq then
        S.state, S.at = "input", f + #S.seq * 25 + 20
        S.done, S.failed = {}, {}
        for _, p in ipairs(alive_list()) do
          S.done[p] = 0
        end
      elseif step < 10 then
        hud.cue, hud.cueColor = KEYS[S.seq[i]][1], KEYS[S.seq[i]][3]
      end
    else
      -- Each player's own count of right presses stands in the cue.
      hud.cue, hud.cueColor = "?", GRAY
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
            hop(p)
          elseif count > 0 then
            S.failed[p] = true
          end
          if not S.failed[p] and S.done[p] < #S.seq then
            open = open + 1
          end
        end
        hud.own[p] = S.failed[p] and "OUT" or S.done[p] .. "/" .. #S.seq
      end
      if f >= S.at or open == 0 then
        hud.own = {}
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

-- BIG GLOVE's red potion is in sight only while it is ready. In an older game it always is.
local bigMark = nil
local function show_potion(on)
  show_mark(bigMark, BIG_COURT[1], BIG_COURT[2], on)
end

games[9] = {
  name = "BIG GLOVE",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = BIG_COURT,
  ring = true,
  eye = ring_eye,
  setup = function()
    spread(140)
    S.big, S.potion, S.next, S.hunters, S.left = {}, false, 0, {}, 0
    show_potion(false)
    -- Between two gloves alone, the potion is shorter and hits after a second: it doesn't decide the round at once.
    local two = #inp == 2
    S.long, S.wait = two and 80 or 120, two and 20 or 0
  end,
  start = function()
    S.next = f + 80
    if solo then
      S.left = 6
      S.hunters = {f, f}
    end
  end,

  tick = function(t)
    local limit = solo and 60 or 45
    hud.info = "TIME " .. seconds_left(limit, t)
    local list = alive_list()
    -- The potion in the middle has its power from time to time, and the HUD counts down to it. The glove nearest to
    -- it then is big for some seconds.
    if not S.potion and f >= S.next then
      S.potion = true
      show_potion(true)
      effect("sparkles", {x = CX, y = GY, z = CZ})
      sound(-1, "pickup")
    end
    hud.cue = nil
    if S.potion then
      hud.cue, hud.cueColor, hud.cueSize = "POTION", RED, 2
      local best, near = 32, nil
      for _, p in ipairs(list) do
        local d = dist_mid(p)
        if d < best then
          best, near = d, p
        end
      end
      if near then
        S.potion = false
        show_potion(false)
        effect("flash", P[near])
        sound(near, "life")
        S.big[near] = f + S.long
        S.next = f + S.long + 80
        game.spell(near, "hercules", S.long)
      end
    elseif S.next - f <= 60 then
      hud.info = hud.info .. "  POTION " .. (S.next - f + 19) // 20
    end
    for _, p in ipairs(list) do
      hud.mine[p] = (S.big[p] or 0) > f and {"BIG", RED} or nil
    end
    -- The throws grow with the time.
    bumps(list, 0.6 + t / 200)
    -- A big glove's touch throws a small glove away from it.
    for _, a in ipairs(list) do
      if (S.big[a] or 0) > f and S.big[a] - f <= S.long - S.wait then
        for _, b in ipairs(list) do
          if (S.big[b] or 0) <= f then
            local nx, nz, d = way(P[a], P[b])
            local key = 256 + a * 16 + b
            if d < 55 and (bumpAt[key] or -99) + 20 <= f then
              bumpAt[key] = f
              throw(b, nx, nz, 6 + t // 80)
              effect("burst", between(P[a], P[b]))
            end
          end
        end
      end
    end
    if solo then
      -- With one player, hunters are the rivals, two at a time and six in all: they throw a small glove, and a big
      -- glove's touch beats them.
      local p = list[1]
      for k = 0, 1 do
        local at = S.hunters[k + 1]
        local hx, _, hz = game.hunter_pos(k)
        if at and f >= at then
          local a = game.random() * TAU
          game.hunter(k, 6, CX + 200 * math.cos(a), 0, CZ + 200 * math.sin(a), 40)
          S.hunters[k + 1] = nil
        elseif p and hx and (S.big[p] or 0) > f then
          local dx, dz = P[p].x - hx, P[p].z - hz
          if dx * dx + dz * dz < 60 * 60 then
            game.hunter(k)
            effect("burst", {x = hx, y = GY, z = hz})
            S.left = S.left - 1
            if S.left >= 2 then
              S.hunters[k + 1] = f + 50
            end
          end
        end
      end
      if p and (S.big[p] or 0) <= f then
        hunter_shove(2, 5)
      end
      hud.info = hud.info .. "  LEFT " .. S.left
      if S.left == 0 then
        finish(alive_list())
        return
      end
    end
    ring_out(RADIUS)
    if t >= limit * 20 then
      finish(fallen > 0 and alive_list() or {})
    end
  end,
}

games[10] = {
  name = "GIANT TAG",
  legend = {"STICK  MOVE", "[A]  JUMP"},
  court = RING_COURT,
  ring = true,
  eye = ring_eye,
  own_end = true,
  min = 2,
  setup = function()
    S.giant = inp[game.random(#inp)]
    -- One runner alone has a shorter time to last.
    S.time = #inp == 2 and 14 or 20
    S.runners = {}
    for _, p in ipairs(inp) do
      if p ~= S.giant then
        S.runners[#S.runners + 1] = p
      end
    end
    for i, p in ipairs(S.runners) do
      local a = (i - 1) * TAU / #S.runners
      stand(p, CX + 180 * math.cos(a), CZ + 180 * math.sin(a))
      hud.mine[p] = {"RUN", BLUE}
    end
    stand(S.giant, CX, CZ)
    hud.mine[S.giant] = {"GIANT", RED}
  end,
  start = function()
    game.spell(S.giant, "hercules", S.time * 20)
    game.freeze(S.giant, true)
    -- The spell makes a glove run at 7.8 units a frame, the others at 5. The boost makes the runners a little faster
    -- than the giant, who takes the shorter way through the middle.
    for _, p in ipairs(S.runners) do
      game.boost(p, 62, 0, 0)
    end
  end,
  tick = function(t)
    hud.info = "TIME " .. seconds_left(S.time, t)
    -- The runners have a head start of 2 seconds.
    if t == 40 and alive[S.giant] then
      game.freeze(S.giant, false)
    end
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
        if (dx * dx + dz * dz < 42 * 42 and math.abs(P[p].y - g.y) < 50) or dist_mid(p) > RADIUS + 8 then
          out(p)
        else
          left = left + 1
        end
      end
    end
    if left == 0 then
      S.won = {S.giant}
    elseif t >= S.time * 20 then
      S.won = S.runners
    end
  end,
  after = function()
    if S.won then
      finish(S.won)
    end
  end,
}

-- TUG: the middle of the rope starts over the middle line. RED stands on the side of smaller x and pulls that way.
-- Each team's first glove starts TUG_END from the line. A team loses when its first glove is pulled to the line.
local TUG_END = 100

local function tug_side(list)
  local here = {}
  for _, p in ipairs(list) do
    if game.has_player(p) then
      here[#here + 1] = p
    end
  end
  return here
end

-- Puts both teams along the rope, and draws the rope as lines from glove to glove, each team's part in its color.
local function tug_place()
  local red, blue = tug_side(S.red), tug_side(S.blue)
  local chain = {}
  for i = #red, 1, -1 do
    chain[#chain + 1] = red[i]
  end
  for i, p in ipairs(red) do
    game.place(p, CX + S.off - TUG_END + 40 - 40 * i, GY, CZ)
    game.turn(p, TAU / 4)
  end
  for i, p in ipairs(blue) do
    game.place(p, CX + S.off + TUG_END - 40 + 40 * i, GY, CZ)
    game.turn(p, -TAU / 4)
    chain[#chain + 1] = p
  end
  for k = 0, 14 do
    if chain[k + 2] then
      local a, b = team[chain[k + 1]], team[chain[k + 2]]
      game.line(k, chain[k + 1], chain[k + 2], a ~= b and WHITE or a == 1 and RED or BLUE)
    else
      game.line(k)
    end
  end
  if S.rival then
    game.hunter(0, 1, CX + S.off + (S.rival == 1 and -TUG_END or TUG_END), 0, CZ, 1200)
  end
end

games[11] = {
  name = "TUG",
  legend = {"[A]  PULL"},
  frozen = true,
  court = TUG_COURT,
  own_end = true,
  keep_mine = true,
  eye = function()
    -- Both teams stay in view until the last pull.
    local far = 320 + math.max(#S.red, #S.blue) * 72
    return CX, far * 0.4, CZ + far, CX, 50, CZ
  end,
  setup = function()
    S.off, S.red, S.blue = 0, {}, {}
    -- New teams each round, as even as they can be.
    local mixed = {}
    for i, p in ipairs(inp) do
      table.insert(mixed, game.random(i), p)
    end
    local first = game.random(2)
    for i, p in ipairs(mixed) do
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
    -- A press pulls farther as the time goes on, and much farther in the second half.
    S.off = S.off + (4.7 + t / 45 + math.max(0, t - 300) / 12) * (pull[2] - pull[1])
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
  keep_mine = true,
  -- The camera looks down the lane and follows the gloves half the way.
  eye = function()
    local z = SHOT_FROM - (S.flown or 0) * 0.55
    return CX - 30, 170, z + 290, CX - 30, 20, z - 60
  end,
  -- The board shows each glove's power in place of the points.
  score = function(p)
    return S.n[p] or 0
  end,
  setup = function()
    S.n, S.x, S.state = {}, {}, "load"
    local gap = math.min(50, 400 / #inp)
    for i, p in ipairs(inp) do
      S.n[p] = 0
      S.x[p] = CX + (i - (#inp + 1) / 2) * gap
      stand(p, S.x[p], SHOT_FROM, TAU / 2)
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
        sound(-1, "boom")
      end
    elseif S.state == "fly" then
      hud.info = nil
      local u = (f - S.at) / 40
      for _, p in ipairs(list) do
        local d = S.n[p] * SHOT_STEP
        game.place(p, S.x[p], GY + d * u * (1 - u), SHOT_FROM - d * u)
        S.flown = math.max(S.flown or 0, d * u)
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
  local best, near
  for _, q in ipairs(list) do
    if q ~= p and P[q] then
      local d = (P[q].x - P[p].x) ^ 2 + (P[q].z - P[p].z) ^ 2
      if not best or d < best then
        best, near = d, q
      end
    end
  end
  return near
end

-- True once in n times, by the bot, the round and a count.
local function bot_slip(p, n, count)
  return (p * 7 + round * 5 + count * 3) % n == 0
end

-- Runs in the direction that keeps the glove clear of every threat for longest, inside the ring. pace is a threat's
-- speed as a part of the glove's own.
local botGoal = {}
local function bot_flee(p, threats, pace)
  local goal = botGoal[p]
  if not goal or (f + p) % 3 == 0 then
    local best
    for i = 0, 15 do
      local a = i * TAU / 16
      local dx, dz = math.cos(a), math.sin(a)
      local score = 300
      for long = 40, 160, 60 do
        local x, z = P[p].x + V[p].x * 3 + dx * long, P[p].z + V[p].z * 3 + dz * long
        for _, t in ipairs(threats) do
          score = math.min(score, math.sqrt((t.x - x) ^ 2 + (t.z - z) ^ 2) - pace * long)
        end
        local r = math.sqrt((x - CX) ^ 2 + (z - CZ) ^ 2)
        if r > RADIUS - 40 then
          score = score - (r - RADIUS + 40) * (long < 100 and 4 or 1)
        end
      end
      -- A turn costs speed.
      score = score + (V[p].x * dx + V[p].z * dz) * 4
      if not best or score > best then
        best, goal = score, {dx * 100, dz * 100}
      end
    end
    botGoal[p] = goal
  end
  game.walk(p, P[p].x + goal[1], P[p].z + goal[2])
end

local function bot_hunters(count)
  local list = {}
  for k = 0, count - 1 do
    local hx, _, hz = game.hunter_pos(k)
    if hx then
      list[#list + 1] = {x = hx, z = hz}
    end
  end
  return list
end

-- Runs at a rival from the middle outward. Near the edge the bot turns back to the middle.
local function bot_ram(p, q)
  if not q or dist_mid(p) > RADIUS * 0.7 then
    game.walk(p, CX, CZ)
    return
  end
  local nx, nz, r = way({x = CX, z = CZ}, P[q])
  if dist_mid(p) < r - 5 then
    game.walk(p, P[q].x + V[q].x * 3, P[q].z + V[q].z * 3)
  else
    game.walk(p, P[q].x - nx * 60, P[q].z - nz * 60)
  end
end

-- Presses A at the bot's own speed: 30 to 47 times in 100 frames.
local function bot_mash(p)
  local rate = 30 + (p * 7 + round * 11) % 18
  game.press(p, f * rate // 100 ~= (f - 1) * rate // 100 and A or 0)
end

local bot = {
  [1] = function(p)
    if solo then
      bot_flee(p, bot_hunters(2), 0.55)
    else
      bot_ram(p, bot_nearest(p, alive_list()))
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
    -- Each bot keeps to its own side of the middle and of a pad: gloves that touch shove each other.
    local sx, sz = math.cos(p * 2.4), math.sin(p * 2.4)
    local x, z = CX + 40 * sx, CZ + 40 * sz
    -- A slow start, later with each call for some bots.
    if S.pad > 0 and (S.state == "lava" or (S.state == "call" and S.until_ - f <= 56 - (p % 3) * S.calls)) then
      x, z = pad_place(S.pad)
      x, z = x + 24 * sx, z + 24 * sz
    end
    if (P[p].x - x) ^ 2 + (P[p].z - z) ^ 2 > 12 * 12 then
      game.walk(p, x, z)
    else
      game.press(p)
    end
  end,
  [4] = function(p)
    -- A slow bot jumps too late.
    local d = S.hit - f
    local late = S.jumps > 3 and bot_slip(p, 23, S.jumps) and 5 or 0
    game.press(p, (d <= 7 + p % 2 - late and d >= 3 - late) and A or 0)
  end,
  [5] = function(p)
    local buttons = 0
    if S.who == p and S.pause <= f and S.until_ - f == TURN - 20 - (p * 5 + S.front * 3) % 16 then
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
    bot_flee(p, bot_hunters(S.hunters), 0.55)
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
    local big = {}
    for _, q in ipairs(list) do
      if q ~= p and (S.big[q] or 0) > f then
        big[#big + 1] = P[q]
      end
    end
    if (S.big[p] or 0) > f then
      if solo then
        local h = bot_hunters(2)
        game.walk(p, h[1] and h[1].x or CX, h[1] and h[1].z or CZ)
      else
        bot_ram(p, bot_nearest(p, list))
      end
    elseif #big > 0 then
      bot_flee(p, big, 0.9)
    elseif S.potion or S.next - f < 25 then
      game.walk(p, CX, CZ)
    elseif solo then
      bot_flee(p, bot_hunters(2), 0.55)
    else
      bot_ram(p, bot_nearest(p, list))
    end
  end,
  [10] = function(p)
    if p == S.giant then
      local q = bot_nearest(p, alive_list())
      game.walk(p, q and P[q].x + V[q].x * 4 or CX, q and P[q].z + V[q].z * 4 or CZ)
    elseif botGoal[p] and dist_mid(p) < RADIUS - 50 and bot_slip(p, 7, f // 20) then
      -- One second in seven, a runner doesn't look and runs on.
      game.walk(p, P[p].x + botGoal[p][1], P[p].z + botGoal[p][2])
    elseif P[S.giant] then
      bot_flee(p, {P[S.giant]}, 0.87)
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

-- What the board lists for a player: their points, or the minigame's own count while it is on.
local function board_value(p)
  if mg and mg.score and (phase == "play" or phase == "result") then
    return mg.score(p)
  end
  return points[p] or 0
end

local onBoard = {} -- by player: the board lists them

local function draw_board()
  local list = players()
  local value = {}
  for _, p in ipairs(list) do
    value[p] = board_value(p)
  end
  table.sort(list, function(a, b)
    return value[a] > value[b] or (value[a] == value[b] and a < b)
  end)
  game.board(1, phase == "final" and "FINAL" or "ROUND " .. round .. "/" .. rounds())
  -- The four players with the most points, each with the number that the HUD calls them by. The game draws about 180
  -- characters of text in a frame: a longer board would push other text off the screen.
  onBoard = {}
  for i = 1, 7 do
    local p = i <= 4 and list[i]
    game.board(i + 1, p and (value[p] .. "  P" .. (p + 1) .. " {" .. p .. "}") or "")
    if p then
      onBoard[p] = true
    end
  end
end

-- A place in the level as a place on the screen of the script's camera, in the screen's 320 by 240 points. The game's
-- camera sees 45 degrees from top to bottom. Nothing for a place behind the camera.
local function on_screen(x, y, z)
  local e = eyeNow
  local fx, fy, fz = e[4] - e[1], e[5] - e[2], e[6] - e[3]
  local long, flat = math.sqrt(fx * fx + fy * fy + fz * fz), math.sqrt(fx * fx + fz * fz)
  fx, fy, fz = fx / long, fy / long, fz / long
  local rx, rz = -fz * long / flat, fx * long / flat
  local dx, dy, dz = x - e[1], y - e[2], z - e[3]
  local far = dx * fx + dy * fy + dz * fz
  if far < 20 then
    return
  end
  local right, up = dx * rx + dz * rz, -dx * rz * fy + dy * (rz * fx - rx * fz) + dz * rx * fy
  return 160 + math.floor(right * 289.7 / far + 0.5), 120 - math.floor(up * 289.7 / far + 0.5)
end

-- The screens' items: the game keeps 96 for all screens together, and an older game 32.
local items = 0
local function box(...)
  if items < (game.effect and 96 or 32) then
    items = items + 1
    game.hud_box(...)
  end
end

-- The game draws a bigger text above the place it is given.
local function text(p, x, y, words, color, size)
  if items < (game.effect and 96 or 32) then
    items = items + 1
    game.hud_text(p, x, y + (size == 3 and 8 or size == 2 and 6 or 0), words, color, size)
  end
end

-- With 16 players, the players' own texts have no boxes.
local function draw_hud()
  local mine, own = hud.mine or {}, hud.own or {}
  local all = players()
  local key = (hud.title or "") .. "|" .. (hud.info or "") .. "|" .. (hud.cue or "") .. "|" .. (hud.cueColor or 0)
  for _, p in ipairs(all) do
    key = key .. "|" .. p .. (mine[p] and mine[p][1] or "") .. "|" .. (own[p] or "")
    if not onBoard[p] then
      key = key .. "|" .. board_value(p)
    end
  end
  -- The game shows a player every name tag but their own. Under the script's camera, the script writes the player's
  -- number over their glove.
  local tags = {}
  for _, p in ipairs(all) do
    if eyeNow and viewed[p] then
      local x, y, z = game.pos(p)
      local sx, sy = on_screen(x, y + ((S.giant == p or (S.big and S.big[p] or 0) > f) and 60 or 24), z)
      if sx and sx > 5 and sx < 315 and sy > 40 and sy < 235 then
        tags[p] = {sx, sy}
        key = key .. "|" .. sx .. "," .. sy
      end
    end
  end
  if key == hudDrawn then
    return
  end
  hudDrawn = key
  game.hud_clear()
  items = 0
  if hud.title then
    box(-1, 160, 20, 150, hud.info and 28 or 16, 0x101828, 190)
    text(-1, 160, hud.info and 14 or 20, hud.title, YELLOW)
    if hud.info then
      text(-1, 160, 27, hud.info, WHITE)
    end
  end
  -- The cue stands below the game's own line of messages.
  if hud.cue then
    local size = hud.cueSize or 3
    -- The countdown is short and stands above the ring.
    local y = phase == "ready" and 54 or 80
    local letters = next(own) and 5 or phase == "pick" and 13 or #hud.cue
    box(-1, 160, y, letters * (size == 3 and 16 or 11) + 20, size == 3 and 34 or 26, hud.cueColor or WHITE, 210)
    if next(own) == nil then
      text(-1, 160, y, hud.cue, WHITE, size)
    else
      for _, p in ipairs(all) do
        text(p, 160, 80, own[p] or hud.cue, WHITE, size)
      end
    end
  end
  -- Each player's own line: a team, a role, a turn or a count.
  for _, p in ipairs(all) do
    if mine[p] then
      if #all <= 8 then
        box(p, 160, 214, 110, 18, mine[p][2], 200)
      end
      text(p, 160, 214, mine[p][1], #all <= 8 and WHITE or mine[p][2], 2)
    end
  end
  -- A player whom the board doesn't list sees their own points under it.
  for _, p in ipairs(all) do
    if not onBoard[p] then
      text(p, 32, 127, board_value(p) .. "  P" .. (p + 1), WHITE)
    end
  end
  for _, p in ipairs(all) do
    if tags[p] then
      text(p, tags[p][1], tags[p][2], "P" .. (p + 1), YELLOW)
    end
  end
end

-- The script's camera shows the whole court to every player, or only to those who are not in play in a minigame with
-- own_view.
local function run_cameras()
  local on = phase == "final" or
    mg and mg.eye and (phase == "card" or phase == "ready" or phase == "play" or phase == "result")
  local x, y, z, ax, ay, az
  eyeNow = nil
  if on then
    x, y, z, ax, ay, az = (phase == "final" and stage_eye or mg.eye)()
    eyeNow = {x, y, z, ax, ay, az}
  end
  for p = 0, 15 do
    if game.has_player(p) then
      if on and not (mg.own_view and alive[p] and phase ~= "card" and phase ~= "ready" and phase ~= "final") then
        game.camera(p, x, y, z, ax, ay, az)
        viewed[p] = true
      elseif viewed[p] then
        game.camera(p)
        viewed[p] = nil
      end
    end
  end
end

-- Ends everything a minigame may have set.
local function clean()
  clear_hunters()
  game.slippery(false)
  game.set_surface("none")
  game.view("no_hud")
  for line = 1, 6 do
    game.legend(line, "")
  end
  for k = 0, 15 do
    game.line(k)
  end
  for p = 0, 15 do
    if game.has_player(p) then
      game.set_out(p, false)
      hide_tag(p, false)
      game.freeze(p, false)
      game.legend_show(p, false)
      game.spell(p, "hercules", 0)
      game.boost(p)
      game.camera(p)
    end
  end
  viewed, fling = {}, {}
  team = {}
  hud.mine, hud.own = {}, {}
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
  alive, pending, winners, S, bumpAt, shoveAt, spots = {}, {}, {}, {}, {}, {}, {}
  hud.mine, hud.own, hud.cueSize = {}, {}, nil
  fallen = 0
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
  -- A minigame that this match has played shows its card for 3 seconds at most.
  cardFrames = seen[mgNumber] and math.min(party.card, 60) or party.card
  seen[mgNumber] = true
end

-- The players with the most points, and that number.
local function best_players()
  local best, list = -1, {}
  for _, p in ipairs(players()) do
    local n = points[p] or 0
    if n > best then
      best, list = n, {p}
    elseif n == best then
      list[#list + 1] = p
    end
  end
  return list, best
end

-- The final: the match's winners stand on the stage, and the others in the rows behind them.
local function show_final()
  phase, phaseAt = "final", f
  inp, spots, rowSize = players(), {}, 1
  CX, CZ = STAGE[1], STAGE[2]
  local first, others = best_players(), {}
  local wins = {}
  for _, p in ipairs(first) do
    wins[p] = true
  end
  for _, p in ipairs(inp) do
    game.freeze(p, true)
    if not wins[p] then
      others[#others + 1] = p
    end
  end
  rows_of(others, rows_of(first, 0))
  for _, p in ipairs(first) do
    sound(p, "life")
  end
end

local function next_round()
  clean()
  if #players() == 0 then
    phase, hud = "wait", {}
    return
  end
  round = round + 1
  if round > rounds() then
    show_final()
    return
  end
  mgNumber = pick_game()
  mg = games[mgNumber]
  phase, phaseAt = "pick", f
end

local function new_match()
  round, bag, seen = 0, {}, {}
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
  if game.tips then
    game.tips(false)
  end
  -- The hearts, the lives and the garibs mean nothing here.
  game.view("no_hud")
  ring(RING_COURT[1], RING_COURT[2], RADIUS, RING_MARKS, CRYSTAL)
  ring(BIG_COURT[1], BIG_COURT[2], RADIUS, RING_MARKS, CRYSTAL)
  bigMark = mark(BIG_POTION, BIG_COURT[1], BIG_COURT[2])
  for i, pad in ipairs(PADS) do
    local x, z = pad_place(i)
    ring(x, z, 26, pad[4] or 5, pad[3])
    mark(pad[3], x, z)
  end
  for i = 1, ROW_COUNT do
    rowMarks[i] = mark(i == ROW_COUNT and BLACK_POTION or CRYSTAL, row_x(i), ROW_Z)
  end
  for i = -3, 3 do
    mark(RUBY, RUN_COURT[1] + i * 100, RUN_FROM - 30)
    mark(CRYSTAL, RUN_COURT[1] + i * 100, RUN_TO)
  end
  for i = -2, 2 do
    mark(RUBY, TUG_COURT[1], TUG_COURT[2] + i * 40)
  end
end

function on_join(p)
  points[p] = 0
  joinAt = game.frame()
  game.no_hurt(true)
  if phase ~= "wait" and phase ~= "pick" then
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
    if t == party.pick - 20 then
      sound(-1, "select")
    end
    if t >= party.pick - 20 or #list < 2 then
      hud.cue, hud.cueColor = mg.name, 0x206020
    else
      hud.cue = games[list[(t // 3) % #list + 1]].name
    end
    if #players() == 0 then
      phase, hud = "wait", {}
    elseif t >= party.pick or (#list < 2 and t >= 20) then
      hud.cue = nil
      show_card()
    end
  elseif phase == "card" then
    hud.title, hud.info, hud.cue = mg.name, "ROUND " .. round .. "/" .. rounds(), nil
    hold_spots()
    if #alive_list() == 0 then
      next_round()
    elseif f >= phaseAt + cardFrames then
      phase, phaseAt = "ready", f
    end
  elseif phase == "ready" then
    local left = party.ready - (f - phaseAt)
    hud.cue, hud.cueColor = "" .. (left + 19) // 20, 0x303030
    hold_spots()
    if left > 0 and left % 20 == 0 then
      sound(-1, "tick")
    end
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
      sound(-1, "checkpoint")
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
    run_flings()
    if mg.ring then
      hold_outside()
    end
    if phase == "play" then
      bot_frame()
    end
    if phase == "play" then
      settle()
    end
    if phase == "play" and mg.after then
      mg.after()
    end
    if phase == "result" then
      hud.cue, hud.own = nil, {}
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
    local list, best = best_players()
    local t = f - phaseAt
    if t < 20 then
      hold_spots()
    elseif best > 0 and t % 40 == 20 then
      -- The winners hop.
      for _, p in ipairs(list) do
        if P[p] then
          game.push(p, 0, 9, 0)
          effect("stars", P[p])
        end
      end
    end
    hud.title, hud.cue = "PARTY GAMES", nil
    hud.info = (best > 0 and #list > 0) and "WINNER " .. names(list) or "DRAW"
    if f >= phaseAt + party.final then
      new_match()
    end
  end

  run_cameras()
  draw_hud()
  if f % 10 == 0 then
    draw_board()
  end
  for p = 0, 15 do
    held[p] = now[p]
  end
end
