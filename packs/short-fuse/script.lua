-- Short Fuse: arena battles with timed bombs. The last glove standing wins a round, and a match is several rounds.
-- docs/design.md has the rules and the reasons. Times are in frames, 20 to a second.
--
-- The session starts in the lobby (the canvas, level 38). Each round plays in an arena, and the next arena follows
-- it. The players come back to the lobby when the match is over. They also pass through it when the next arena is the
-- same one, because the game sends nobody to the level they are in. The wins are kept in the session's values, which
-- last from level to level.

local LOBBY = 38
-- The arenas: a boss arena without its boss, the middle of its play circle and the circle's radius. The starts, the
-- items and the falling bombs are in the circle. The floor goes on past it, and so do the gloves and their bombs:
-- far is the radius that holds all of the floor. With sea, a glove that stays where the ground is that far under the
-- floor is out.
local ARENAS = {
  {level = 18, x = 0, z = 0, r = 215, far = 340},    -- RING: Carnival's arena, with walls
  {level = 23, x = 100, z = 235, r = 180, far = 700, sea = 40}, -- ISLAND: Pirates' beach, with the sea round it
  {level = 13, x = 0, z = 0, r = 330, far = 620},    -- TEMPLE: Atlantis's arena, the largest
}

-- The buttons, as game.buttons gives them.
local B, L, R = 0x4000, 0x0020, 0x0010

-- The enemy kinds that every arena can show, by what they look like there: a small black ball with a fuse (the
-- bomb), a black block with red dots (a big bomb) and a yellow dart (a blast's shard).
local SMALL, BIG, SHARD = 44, 49, 47
local SMALLS, BIGS, SHARDS = 13, 3, 14 -- a level holds 30 enemies

-- A bomb's states.
local FREE, REST, HELD, FLYING, SLIDING, FALLING = 0, 1, 2, 3, 4, 5

-- The items: the game's pick-up that shows each, its label, and how often it comes (a share of 18).
local BOMB_UP, FIRE_UP, SPEED_UP, REMOTE, POWER, HEART, CURSE = 1, 2, 3, 4, 5, 6, 7
local ITEMS = {
  {pickup = 6, label = "BOMB", share = 5},    -- the blue bottle
  {pickup = 4, label = "FIRE", share = 5},    -- the red bottle
  {pickup = 5, label = "SPEED", share = 3},   -- the yellow bottle
  {pickup = 13, label = "REMOTE", share = 1}, -- the red star
  {pickup = 3, label = "POWER", share = 1},   -- the orange bottle
  {pickup = 2, label = "HEART", share = 1},   -- the green bottle
  {pickup = 1, label = "CURSE", share = 2},   -- the black bottle
}
local CURSES = {"LEAK", "JAM", "SHORT"}

local PLACE = 84        -- the frame from which the gloves are put at their starts: the level's opening is over
local GO = 110          -- the frame a round starts
local BLAST_TIME = 6    -- how long a blast burns
local GROW = 3          -- the frames in which it grows to its radius
local MARK = 10         -- the last frames of a fuse, in which shards mark the blast's radius
local MARKS = 4         -- the shards of a mark
local LIT = 15          -- the frames that a remote bomb burns once its button is pressed
local BASE_BLAST = 60   -- a first bomb's blast radius
local FIRE_STEP = 14    -- what each FIRE adds to it
local REACH = 34        -- how near a bomb must be to lift it
local TOUCH = 21        -- how near a glove kicks a bomb or takes an item
local SLIDE = 12        -- a kicked bomb's speed
local GRAVITY = 1.6
local SAFE = 40         -- frames after a hit that a heart took
local STUN = 40
local GONE = 20         -- how long a glove that is out stays in sight
local SEA_TIME = 40     -- how long a glove can stay in the sea
local DEATH_TIME = 1200 -- how long sudden death goes on before the round is a draw
local NOTES = 300       -- the frame at which the game's notes of who went to which level are gone
local NEAR = 48         -- a computer glove that is nearer to its target jumps back
local CURSE_TIME = 240
local HAUNT_WAIT = 120

-- The host's options. The menu reads them from this text: each call's arguments are plain numbers and texts.
local function optWins() return game.option(0, "WINS", 3, 1, 5) end
local function optTime() return game.option(1, "ROUND TIME", 2, 1, 5, 1, "MIN") * 1200 end
local function optFuse() return 30 + 20 * game.option(2, "FUSE", 1, 0, 2, 1, "SHORT|NORMAL|LONG") end
local function optTeams() return game.option(3, "TEAMS", 0, 0, 1, 1, "OFF|ON") == 1 end
local function optItems() return game.option(4, "ITEMS", 2, 0, 3, 1, "OFF|FEW|NORMAL|MANY") end
local function optArena() return game.option(5, "ARENA", 0, 0, 3, 1, "ALL|RING|ISLAND|TEMPLE") end
local function optHearts() return game.option(6, "HEARTS", 0, 0, 2) end
local function optCpu() return game.option(7, "CPU", 0, 0, 3) end

-- A round is won by a slot: a player's number, a team (0 or 1), or 16 for the computer gloves, who are one side.
-- The session's values: 0 the rounds played, 1 to 4 the wins (a byte for each player or team), 5 the arenas
-- played, 6 the last round's winner plus 1 (100 for a draw), 7 the computer gloves' wins.
local CPU = 16
local function winKey(slot)
  if slot >= CPU then return 7, 0 end
  return 1 + slot // 4, 8 * (slot % 4)
end
local function wins(slot)
  local k, shift = winKey(slot)
  return (game.session(k) >> shift) & 0xFF
end

local level = game.level()
local arena = nil
for _, a in ipairs(ARENAS) do
  if a.level == level then arena = a end
end

local P = {}            -- the players of this round, by number

-- The teams are dealt when a round starts, in turn to the players who are there, so that two players are never on
-- one team alone. A player who comes later joins the smaller team.
local function slotOf(p)
  if optTeams() then return P[p] and P[p].team or p % 2 end
  return p
end

-- The computer gloves play only without teams. A player who is alone gets one, so that a match starts.
local function cpuCount()
  if optTeams() then return 0 end
  local n = 0
  for p = 0, 15 do
    if game.has_player(p) then n = n + 1 end
  end
  return math.max(optCpu(), n == 1 and 1 or 0)
end

local function sqrt(v) return v ^ 0.5 end

-- The game's effects and sounds. An older game has none.
local function effect(kind, x, y, z)
  if game.effect then game.effect(kind, x, y, z) end
end
local function sound(p, kind)
  if game.sound then game.sound(p, kind) end
end

-- ---- Leaving a level. An older game has no game.to_level and moves the players only while a race runs
-- (game.pod_next). There the script starts a race for the few frames that the move takes, with every screen black.
local leaving = nil
local leaveFrames = 0
local function leave(to)
  if leaving == nil then
    leaving = to
    leaveFrames = 0
  end
end
local function leaveStep()
  leaveFrames = leaveFrames + 1
  if game.to_level then
    game.to_level(leaving)
    -- When the move doesn't come, the level goes on and asks again later.
    if leaveFrames > 100 then leaving = nil end
  elseif leaveFrames <= 60 then
    for p = 0, 15 do
      if game.has_player(p) then game.blind(p, true) end
    end
    game.pod(true, 1, 0)
    game.pod_next(leaving)
  else
    -- The move did not come. Give the screens back and try again later.
    game.pod(false)
    for p = 0, 15 do
      if game.has_player(p) then game.blind(p, false) end
    end
    if leaveFrames > 100 then leaving = nil end
  end
end

-- Asks for the level of the next round.
local function nextArena()
  local pick = optArena()
  local a = pick > 0 and ARENAS[pick] or ARENAS[game.session(5) % #ARENAS + 1]
  if a.level == level then
    leave(LOBBY)
  else
    game.add_session(5, 1)
    leave(a.level)
  end
end

-- ---- The board's standings: a line for each player or team with wins, two or three to a line when there are many.
local function standings(first)
  local parts = {}
  if optTeams() then
    parts[1] = "RED " .. wins(0)
    parts[2] = "BLUE " .. wins(1)
  else
    for p = 0, 15 do
      if game.has_player(p) then parts[#parts + 1] = "{" .. p .. "} " .. wins(p) end
    end
    if cpuCount() > 0 then parts[#parts + 1] = "CPU " .. wins(CPU) end
  end
  local line = first
  local per = #parts > 8 and 3 or #parts > 4 and 2 or 1
  for i = 1, #parts, per do
    local text = parts[i]
    for j = i + 1, math.min(i + per - 1, #parts) do text = text .. "  " .. parts[j] end
    if line <= 8 then game.board(line, text) end
    line = line + 1
  end
  for k = line, 8 do game.board(k, "") end
end

local function champion()
  local n = optTeams() and 1 or CPU
  for s = 0, n do
    if wins(s) >= optWins() then return s end
  end
  return nil
end

local function slotName(s)
  if optTeams() then return s == 0 and "RED" or "BLUE" end
  if s >= CPU then return "CPU" end
  return "{" .. s .. "}"
end

-- ================================================================ The lobby
local lobbyWait = 0
local lobbyReset = false
local lobbyAsked = false

local function lobbyFrame()
  local n = 0
  for p = 0, 15 do
    if game.has_player(p) then n = n + 1 end
  end
  if game.frame() % 5 ~= 0 then return end
  for p = 0, 15 do
    if game.has_player(p) then game.legend_show(p, n <= 8 and game.session(0) == 0) end
  end
  local champ = champion()
  game.board(1, "SHORT FUSE")
  if champ then
    game.board(2, "CHAMPION " .. slotName(champ))
  elseif game.session(6) == 100 then
    game.board(2, "DRAW")
  elseif game.session(6) > 0 then
    game.board(2, "ROUND " .. game.session(0) .. " " .. slotName(game.session(6) - 1))
  else
    game.board(2, "FIRST TO " .. optWins())
  end
  -- The champion stands at the top, too, where the game can show a name there. The board has no room for the standings
  -- of many players beside the game's notes.
  game.hud_clear()
  if champ and (game.effect or optTeams() or champ >= CPU) then
    game.hud_text(-1, 160, 24, "CHAMPION " .. slotName(champ), 0xFFFFC8, 2)
    game.board(2, "")
  end
  -- The players arrive one after another. The count shows when one is alone for a second.
  if not champ and n + cpuCount() < 2 and lobbyWait >= 20 then
    game.board(3, "PLAYERS " .. n .. "/2")
    for k = 4, 8 do game.board(k, "") end
  elseif champ and n > 4 and game.frame() < NOTES then
    for k = 3, 8 do game.board(k, "") end
  else
    standings(3)
  end
  lobbyWait = lobbyWait + 5
  if champ then
    -- The match is over. Show the champion, then take the wins back to 0 for the next match.
    if lobbyWait >= 200 and not lobbyReset then
      lobbyReset = true
      game.add_session(0, -game.session(0))
      for _, k in ipairs({1, 2, 3, 4, 7}) do
        if game.session(k) ~= 0 then game.add_session(k, -game.session(k)) end
      end
      game.add_session(6, -game.session(6))
    end
    return
  end
  lobbyReset = false
  -- The move to the arena did not come: the lobby asks again.
  if lobbyAsked and not leaving then lobbyAsked, lobbyWait = false, 0 end
  if n + cpuCount() < 2 then
    if lobbyWait > 60 then lobbyWait = 60 end
  end
  if n + cpuCount() >= 2 and lobbyWait >= (game.session(0) > 0 and 40 or 100) and not lobbyAsked then
    lobbyAsked = true
    nextArena()
  end
end

-- ================================================================ The arena
local C = {}            -- the computer gloves of this round, by hunter number: 0 to 2
local bombs = {}        -- every bomb that is out
local blasts = {}
local items = {}        -- the items on the floor
local freeSmall, freeBig, freeShard = {}, {}, {}
local poolKind = {}     -- by enemy number: SMALL, BIG or SHARD
local floorY = 0
local phase = "intro"   -- intro, play, over
local overAt = 0
local nextItem = 0
local nextRain = 0
local shaking = false
local flashing = false
local lines = false     -- the lines between the players of a team are to be drawn again
local roundWinner = nil
local roundNumber = 1
local sides = 0         -- the players, teams and computer side that began this round
local inArena = arena ~= nil

-- The test's counts (tests/drive.lua reads them). Nothing in the game reads them.
sf_blasts, sf_chains, sf_kicks, sf_throws, sf_stuns, sf_items, sf_outs = 0, 0, 0, 0, 0, 0, 0
sf_phase = "intro"

local function ground(x, y, z)
  return game.ground(x, y + 40, z)
end

-- An enemy that isn't in use waits under the floor. Much deeper, TEMPLE would go on showing it at its old place.
local PARK = 600
local function parkY(id) return floorY - PARK - id * 12 end

local function addEnemy(kind, list)
  local id = game.spawn_enemy(kind, arena.x, floorY - PARK, arena.z)
  if id then
    game.move_enemy(id, arena.x, parkY(id), arena.z)
    poolKind[id] = kind
    list[#list + 1] = id
  end
  return id
end

local function listFor(kind)
  if kind == SMALL then return freeSmall end
  if kind == BIG then return freeBig end
  return freeShard
end

local function release(id)
  if id == nil or poolKind[id] == nil then return end
  game.move_enemy(id, arena.x, parkY(id), arena.z)
  local list = listFor(poolKind[id])
  list[#list + 1] = id
end

local function take(list)
  local id = list[#list]
  list[#list] = nil
  return id
end

-- The place where player p starts a round: on a circle, with the first players far from each other.
local ORDER = {0, 4, 2, 6, 1, 5, 3, 7}
local function startPlace(p)
  local a = ORDER[p % 8 + 1] * 0.7853982
  local r = arena.r * (p < 8 and 0.72 or 0.4)
  local x, z = arena.x + r * math.cos(a), arena.z + r * math.sin(a)
  return x, (ground(x, floorY + 60, z) or floorY) + 10, z
end

-- The floor's height at a place, or nothing where a bomb at height y can't go: off the floor or in a wall.
local function open(x, y, z)
  if (x - arena.x) ^ 2 + (z - arena.z) ^ 2 > arena.far ^ 2 then return nil end
  local g = game.ground(x, floorY + 140, z)
  if g == nil or g > y + 3 then return nil end
  return g
end

local function newPlayer(p, alive)
  local x, _, z = game.pos(p)
  local reds, blues = 0, 0
  for q, other in pairs(P) do
    if q ~= p and other.team == 0 then reds = reds + 1 elseif q ~= p then blues = blues + 1 end
  end
  P[p] = {
    team = blues < reds and 1 or 0,
    alive = alive, cap = 1, fire = 0, speed = 0, remote = false, power = false, hearts = optHearts(),
    held = nil, safe = 0, stun = 0, curse = nil, curseT = 0, fx = 0, fz = 0, lx = x, lz = z, vx = 0, vz = 0,
    btn = 0xFFFF, watch = nil, haunt = 0, kills = 0, flash = 0, gone = 0, sea = 0, star = nil,
    beat = 0,
  }
  return P[p]
end

local function out(pl, n)
  local c = 0
  for _, b in ipairs(bombs) do
    if b.owner == n and b.state ~= FREE and not b.rain then c = c + 1 end
  end
  return c
end

local function blastRadius(b)
  local r = BASE_BLAST + FIRE_STEP * b.fire
  if b.power then r = r * 1.5 end
  return r * (1 + 0.3 * b.pumps)
end

-- Shards. They are a blast's edge in an older game, the marks of a bomb that is about to go off, and the sign of a
-- stunned glove. When none is free, a mark or a stunned glove gives its own to a blast.
local function unmark(b)
  if b.marks then
    for _, id in ipairs(b.marks) do release(id) end
    b.marks = nil
  end
end
local function unstar(pl)
  if pl.star then
    release(pl.star)
    pl.star = nil
  end
end
local function blastShards(b)
  unmark(b)
  if game.effect then return {} end
  for _, o in ipairs(bombs) do
    if #freeShard < 6 then unmark(o) end
  end
  for p = 0, 15 do
    if #freeShard < 6 and P[p] then unstar(P[p]) end
  end
  local list = {}
  for _ = 1, 6 do
    if #freeShard > 0 then list[#list + 1] = take(freeShard) end
  end
  return list
end

-- Gives the bomb the model that fits it: the block for a big bomb, the ball for the others.
local function fitModel(b)
  local big = b.power or b.pumps > 0
  if b.id and (poolKind[b.id] == BIG) == big then return end
  local list = big and freeBig or freeSmall
  if #list == 0 then
    if b.id then return end
    list = big and freeSmall or freeBig
    if #list == 0 then return end
  end
  if b.id then release(b.id) end
  b.id = take(list)
end

local function newBomb(owner, x, y, z, state)
  local pl = P[owner]
  local b = {
    owner = owner, x = x, y = y, z = z, vx = 0, vy = 0, vz = 0, state = state, fuse = optFuse(),
    fire = pl and pl.fire or 0, power = pl ~= nil and pl.power, pumps = 0, remote = pl ~= nil and pl.remote,
    inside = {}, age = 0, id = nil,
  }
  if pl and pl.curse == 3 then b.fuse = b.fuse * 2 // 5 end
  fitModel(b)
  if b.id == nil then return nil end
  bombs[#bombs + 1] = b
  return b
end

local function dropItem(kind, x, z)
  if game.pickup_count() >= 120 then return end
  local g = ground(x, floorY + 60, z)
  if g == nil or g > floorY + 30 or g < floorY - 30 then return end
  local k = game.pickup_count()
  if game.spawn_pickup(ITEMS[kind].pickup, x, g + 12, z, 1) then
    items[#items + 1] = {k = k, kind = kind, x = x, y = g + 12, z = z, born = game.frame()}
  end
end

local function randomItem()
  local n = game.random(18)
  for kind, it in ipairs(ITEMS) do
    n = n - it.share
    if n <= 0 then return kind end
  end
  return BOMB_UP
end

local function randomPlace(share)
  local a = game.random() * 6.2831853
  local r = arena.r * share * sqrt(game.random())
  return arena.x + r * math.cos(a), arena.z + r * math.sin(a)
end

local function endStun(p, pl)
  pl.stun = 0
  unstar(pl)
  game.freeze(p, false)
end

local function eliminate(p, by)
  local pl = P[p]
  if pl == nil or not pl.alive then return end
  pl.alive = false
  sf_outs = sf_outs + 1
  if pl.stun > 0 then endStun(p, pl) end
  if pl.held then
    pl.held.state = REST
    pl.held.fuse = 2
    pl.held = nil
  end
  game.set_out(p, true)
  game.boost(p)
  pl.gone = GONE
  pl.by = by
  sound(p, "bad")
  lines = true
  if by and by ~= p and P[by] then P[by].kills = P[by].kills + 1 end
  -- The items the glove had fall round it, three at most.
  -- A glove that left the game has no place any more: then it's the last known one.
  local x, _, z = game.pos(p)
  if not x then x, z = pl.lx, pl.lz end
  local had = {}
  for _ = 2, pl.cap do had[#had + 1] = BOMB_UP end
  for _ = 1, pl.fire do had[#had + 1] = FIRE_UP end
  for _ = 1, pl.speed do had[#had + 1] = SPEED_UP end
  if pl.remote then had[#had + 1] = REMOTE end
  if pl.power then had[#had + 1] = POWER end
  for i = 1, math.min(3, #had) do
    local pick = game.random(#had)
    local a = game.random() * 6.2831853
    dropItem(had[pick], x + 45 * math.cos(a), z + 45 * math.sin(a))
    table.remove(had, pick)
  end
  pl.watch = by ~= p and by and by < CPU and by or nil
end

local function hit(p, by, x, z)
  local pl = P[p]
  if pl == nil or not pl.alive or pl.safe > 0 or phase ~= "play" then return end
  local px, _, pz = game.pos(p)
  local dx, dz = px - x, pz - z
  local d = sqrt(dx * dx + dz * dz)
  if d < 1 then dx, dz, d = 1, 0, 1 end
  if pl.hearts > 0 then
    pl.hearts = pl.hearts - 1
    pl.safe = SAFE
    game.push(p, dx / d * 25, 12, dz / d * 25)
    return
  end
  eliminate(p, by)
  -- The glove flies up and away from the blast.
  game.push(p, dx / d * 14, 24, dz / d * 14)
end

local function explode(b, chained)
  if b.state == FREE then return end
  if b.state == HELD and P[b.holder] then P[b.holder].held = nil end
  b.state = FREE
  local blast = {x = b.x, y = b.y, z = b.z, r = blastRadius(b), t = 0, owner = b.owner, by = b.mover or b.owner,
    shards = blastShards(b)}
  blasts[#blasts + 1] = blast
  effect("explosion", b.x, b.y + 6, b.z)
  for p, pl in pairs(P) do
    local x, _, z = game.pos(p)
    if x and (x - b.x) ^ 2 + (z - b.z) ^ 2 < (blast.r * 2.5) ^ 2 then pl.flash = 2 end
  end
  release(b.id)
  b.id = nil
  sf_blasts = sf_blasts + 1
  if chained then sf_chains = sf_chains + 1 end
end

local function stun(p)
  local pl = P[p]
  if pl == nil or not pl.alive or pl.stun > 0 then return end
  pl.stun = STUN
  pl.star = take(freeShard)
  sf_stuns = sf_stuns + 1
  game.freeze(p, true)
  local x, y, z = game.pos(p)
  effect("stars", x, y + 20, z)
  if pl.held then
    pl.held.state = REST
    pl.held = nil
  end
end

-- The button of a remote bomb starts the last frames of its fuse.
local function light(b)
  b.remote = false
  b.fuse = LIT
  b.lit = true
end

-- Keeps a place inside the arena's circle. Gives the new place and true when it was outside.
local function inside(x, z, margin)
  local dx, dz = x - arena.x, z - arena.z
  local d = sqrt(dx * dx + dz * dz)
  local r = arena.r - margin
  if d <= r then return x, z, false end
  return arena.x + dx / d * r, arena.z + dz / d * r, true
end

local function giveItem(p, pl, kind)
  sf_items = sf_items + 1
  game.show(p, ITEMS[kind].label, 30)
  sound(p, kind == CURSE and "bad" or "pickup")
  if kind == BOMB_UP then
    pl.cap = math.min(pl.cap + 1, 4)
  elseif kind == FIRE_UP then
    pl.fire = math.min(pl.fire + 1, 4)
  elseif kind == SPEED_UP then
    pl.speed = math.min(pl.speed + 1, 3)
    game.boost(p, pl.speed * 20, 0, 0)
  elseif kind == REMOTE then
    pl.remote = true
  elseif kind == POWER then
    pl.power = true
  elseif kind == HEART then
    pl.hearts = math.min(pl.hearts + 1, 2)
  else
    pl.curse = game.random(#CURSES)
    pl.curseT = CURSE_TIME
  end
end

-- ---- One player's frame: the buttons, the bomb in hand, the curse and the items.
local function playerFrame(p, pl)
  local x, y, z = game.pos(p)
  pl.vx, pl.vz = x - pl.lx, z - pl.lz
  pl.lx, pl.lz = x, z
  local speed = sqrt(pl.vx * pl.vx + pl.vz * pl.vz)
  if speed > 1.5 and speed < 40 then
    pl.fx, pl.fz = pl.vx / speed, pl.vz / speed
  elseif pl.fx == 0 and pl.fz == 0 then
    -- A glove that has not moved yet faces the arena's middle.
    local dx, dz = arena.x - x, arena.z - z
    local d = sqrt(dx * dx + dz * dz)
    if d > 1 then pl.fx, pl.fz = dx / d, dz / d else pl.fx = 1 end
  end
  local now = game.buttons(p)
  local pressed = now & ~pl.btn
  pl.btn = now
  if pl.safe > 0 then pl.safe = pl.safe - 1 end

  if pl.stun > 0 then
    -- Each new press takes time off the stun.
    pl.stun = pl.stun - 1
    if pressed ~= 0 then pl.stun = pl.stun - 3 end
    if pl.stun <= 0 then endStun(p, pl) end
    -- A shard turns round the head of a stunned glove.
    if pl.star then
      local a = game.frame() * 0.9
      game.move_enemy(pl.star, x + 14 * math.cos(a), y + 26, z + 14 * math.sin(a))
    end
    return
  end

  if phase ~= "play" then return end
  if arena.sea then
    local g = ground(x, y, z)
    if g and g < floorY - arena.sea then
      pl.sea = pl.sea + 1
      if pl.sea >= SEA_TIME then
        eliminate(p, nil)
        return
      end
    else
      pl.sea = 0
    end
  end

  if pl.curse then
    pl.curseT = pl.curseT - 1
    if pl.curseT <= 0 then
      pl.curse = nil
    else
      -- A curse passes to a glove that the cursed glove touches.
      for q, other in pairs(P) do
        if q ~= p and other.alive and other.curse == nil and other.safe == 0 then
          local ox, oy, oz = game.pos(q)
          if (ox - x) ^ 2 + (oz - z) ^ 2 < 18 * 18 and math.abs(oy - y) < 30 then
            other.curse, other.curseT = pl.curse, pl.curseT
            other.safe = 10
            pl.curse = nil
            pl.safe = 10
            break
          end
        end
      end
    end
  end

  local remote = false
  local held = pl.held
  if held then
    held.x, held.y, held.z = x, y + 24 + 3 * held.pumps, z
    if pressed & R ~= 0 and held.pumps < 3 then
      held.pumps = held.pumps + 1
      fitModel(held)
    end
    if pressed & B ~= 0 then
      -- The throw: forward and up. A pumped bomb is heavier and lands nearer.
      local v = 11 - 1.5 * held.pumps
      held.state = FLYING
      held.vx, held.vy, held.vz = pl.fx * v + pl.vx * 0.5, 9, pl.fz * v + pl.vz * 0.5
      held.thrower, held.mover = p, p
      held.struck = false
      held.bounced = false
      if held.fuse < 16 then held.fuse = 16 end
      pl.held = nil
      sf_throws = sf_throws + 1
    end
  else
    local wantsBomb = pressed & B ~= 0
    if pl.curse == 1 and game.frame() % 12 == 0 then wantsBomb = true end
    if pl.curse == 2 then wantsBomb = false end
    if wantsBomb and game.on_ground(p) and out(pl, p) < pl.cap then
      local g = ground(x, y, z)
      if g then
        local b = newBomb(p, x, g + 9, z, REST)
        if b then b.inside[p] = true end
      end
    elseif pressed & R ~= 0 then
      -- Lift the nearest bomb in reach.
      local best, bestD = nil, REACH * REACH
      for _, b in ipairs(bombs) do
        if b.state == REST or b.state == SLIDING then
          local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
          if d < bestD and math.abs(b.y - y) < 40 then best, bestD = b, d end
        end
      end
      if best then
        best.state = HELD
        best.holder = p
        best.inside = {}
        pl.held = best
      else
        remote = true
      end
    end
  end

  if remote or pressed & L ~= 0 then
    for _, b in ipairs(bombs) do
      if b.owner == p and b.remote and b.state == REST then light(b) end
    end
  end

  for i = #items, 1, -1 do
    local it = items[i]
    if (it.x - x) ^ 2 + (it.z - z) ^ 2 < TOUCH * TOUCH and math.abs(it.y - y) < 35 then
      game.remove_pickup(it.k)
      table.remove(items, i)
      giveItem(p, pl, it.kind)
    end
  end
end

-- ---- A player who is out: they watch a player who is in, L and R change the player, and B shoves that player.
-- The D-pad can't be used: the window program turns it into the stick, which a script can't read.
local function ghostFrame(p, pl)
  if pl.gone > 0 then
    -- The view stays where the glove was hit for a moment.
    pl.gone = pl.gone - 1
    pl.btn = game.buttons(p)
    return
  end
  local now = game.buttons(p)
  local pressed = now & ~pl.btn
  pl.btn = now
  if pl.haunt > 0 then pl.haunt = pl.haunt - 1 end
  local target = pl.watch
  local seen = target and P[target]
  -- When the watched glove goes out, the view stays on it for a moment, and longer when nobody is left to watch.
  local stay = seen and not seen.alive and (seen.gone > 0 or phase == "over" and not roundWinner)
  if pressed & (L | R) ~= 0 and phase == "play" or not stay and (seen == nil or not seen.alive) then
    local step = pressed & L ~= 0 and -1 or 1
    local q = target or p
    target = nil
    for _ = 1, 16 do
      q = (q + step) % 16
      if P[q] and P[q].alive then
        target = q
        break
      end
    end
    pl.watch = target
  end
  if pl.watching ~= target then
    if target then game.watch(p, target) else game.watch(p) end
    if game.hide_name then game.hide_name(p, target ~= nil) end
    pl.watching = target
  end
  -- The game doesn't draw the glove of a player who watches, but it draws their name and their shadow. With the name
  -- hidden, the glove goes along with the one it watches: a line between two gloves (teamLines) ends in the picture
  -- where the watcher's own glove is. An older game can't hide one name. There the glove is high over the arena, out
  -- of every picture.
  if target then
    if game.hide_name then
      game.place(p, game.pos(target))
    else
      game.place(p, arena.x, floorY + 1500, arena.z)
    end
  end
  if target and pressed & B ~= 0 and pl.haunt == 0 and phase == "play" then
    if not optTeams() or slotOf(target) ~= slotOf(p) then
      local a = game.random() * 6.2831853
      game.push(target, 30 * math.cos(a), 6, 30 * math.sin(a))
      pl.haunt = HAUNT_WAIT
    end
  end
end

-- ---- A computer glove: one of the game's hunters. It chases the nearest player by itself. The script lays its
-- bombs: one when a player is near, then it stands for a moment. A computer glove that is too near its target jumps
-- back. No computer glove's blast hurts a computer glove.
local function cpuFrame(k, c)
  local x, y, z = game.hunter_pos(k)
  if x == nil then return end
  if c.cool > 0 then c.cool = c.cool - 1 end
  if c.shove > 0 then c.shove = c.shove - 1 end
  if c.stand > 0 then c.stand = c.stand - 1 end
  if c.hop > 0 then
    -- The jump back: 8 frames in an arc.
    c.hop = c.hop - 1
    local nx, nz = x + c.hx, z + c.hz
    if not open(nx, floorY + 30, nz) then nx, nz = x, z end
    local g = ground(nx, y, nz) or floorY
    game.hunter(k, 3, nx, g + c.hop * (8 - c.hop) * 0.9, nz, c.hop > 0 and 1 or 10)
    return
  end
  local touched = game.hunter_touch(k)
  if touched and P[touched] and P[touched].alive and c.shove == 0 then
    local px, _, pz = game.pos(touched)
    local dx, dz = px - x, pz - z
    local d = sqrt(dx * dx + dz * dz)
    if d < 1 then dx, dz, d = 1, 0, 1 end
    game.push(touched, dx / d * 25, 8, dz / d * 25)
    c.shove = 30
  end
  local target = game.hunter_target(k)
  if target == nil or P[target] == nil or not P[target].alive then return end
  local px, _, pz = game.pos(target)
  local d2 = (px - x) ^ 2 + (pz - z) ^ 2
  if c.cool == 0 and d2 < 75 * 75 and out(nil, CPU + k) < 1 then
    local g = ground(x, y, z)
    if g and newBomb(CPU + k, x, g + 9, z, REST) then
      c.cool = 100
      c.stand = 30
      game.hunter(k, 3, x, y, z, 30)
    end
  end
  -- The game's hunter would run on into its target.
  if d2 < NEAR * NEAR and c.stand == 0 then
    c.stand = 14
    local d = math.max(1, sqrt(d2))
    c.hop, c.hx, c.hz = 8, (x - px) / d * 6, (z - pz) / d * 6
    -- Two computer gloves jump apart.
    for j, o in pairs(C) do
      local ox, _, oz = game.hunter_pos(j)
      if j ~= k and o.alive and ox and (ox - x) ^ 2 + (oz - z) ^ 2 < 40 * 40 then
        local side = j < k and 1 or -1
        c.hx, c.hz = c.hx - c.hz * side, c.hz + c.hx * side
        break
      end
    end
  end
end

-- ---- One bomb's frame.
local function bombFrame(b)
  b.age = b.age + 1
  if b.state == HELD then
    -- A bomb in hand does not burn.
  elseif b.state == REST then
    if not b.remote or b.rain then b.fuse = b.fuse - 1 elseif b.age > 400 then light(b) end
    for p, pl in pairs(P) do
      if pl.alive then
        local x, y, z = game.pos(p)
        local dx, dz = b.x - x, b.z - z
        local d2 = dx * dx + dz * dz
        if b.inside[p] then
          -- The glove that laid the bomb stands in it and can't kick it until it has stepped off.
          if d2 > 26 * 26 then b.inside[p] = nil end
        elseif d2 < TOUCH * TOUCH and math.abs(b.y - y) < 30 and pl.stun == 0 then
          local speed = sqrt(pl.vx * pl.vx + pl.vz * pl.vz)
          if speed > 1.5 and pl.vx * dx + pl.vz * dz > 0 then
            b.state = SLIDING
            b.vx, b.vz = pl.vx / speed * SLIDE, pl.vz / speed * SLIDE
            b.kicker, b.mover = p, p
            sf_kicks = sf_kicks + 1
          end
        end
      end
    end
  elseif b.state == SLIDING then
    b.fuse = b.remote and b.fuse or b.fuse - 1
    local nx, nz = b.x + b.vx, b.z + b.vz
    local stop = false
    local g = open(nx, b.y, nz)
    if g == nil or g < b.y - 40 then
      stop = true
      nx, nz = b.x, b.z
    end
    for _, o in ipairs(bombs) do
      if o ~= b and o.state == REST and (o.x - nx) ^ 2 + (o.z - nz) ^ 2 < 22 * 22 then
        stop = true
        nx, nz = b.x, b.z
      end
    end
    for p, pl in pairs(P) do
      if pl.alive and p ~= b.kicker then
        local x, y, z = game.pos(p)
        if (x - nx) ^ 2 + (z - nz) ^ 2 < 18 * 18 and math.abs(b.y - y) < 30 then
          stop = true
          b.inside[p] = true
        end
      end
    end
    b.x, b.z = nx, nz
    if g and not stop then b.y = g + 9 end
    if stop then b.state = REST end
  elseif b.state == FLYING or b.state == FALLING then
    b.vy = b.vy - GRAVITY
    local nx, ny, nz = b.x + b.vx, b.y + b.vy, b.z + b.vz
    if b.state == FLYING and not open(nx, math.max(ny, b.y), nz) then
      -- A wall or the end of the floor sends a bomb back.
      nx, nz = b.x, b.z
      b.vx, b.vz = -b.vx * 0.4, -b.vz * 0.4
    end
    if b.state == FLYING and not b.struck then
      for p, pl in pairs(P) do
        if pl.alive and p ~= b.thrower and not b.struck then
          local x, y, z = game.pos(p)
          if (x - nx) ^ 2 + (z - nz) ^ 2 < 20 * 20 and math.abs(ny - y - 10) < 28 then
            stun(p)
            -- One throw stuns one glove, and the bomb drops there.
            b.vx, b.vz = 0, 0
            b.struck = true
          end
        end
      end
    end
    local g = ground(nx, math.max(ny, b.y), nz) or floorY
    if ny <= g + 9 then
      ny = g + 9
      if b.state == FALLING then
        b.state = REST
        b.fuse = 12
      elseif not b.bounced and b.vy < -3 then
        b.bounced = true
        b.vy, b.vx, b.vz = 4.5, b.vx * 0.45, b.vz * 0.45
      else
        b.state = REST
        b.vx, b.vy, b.vz = 0, 0, 0
        -- A bomb that lands on a glove's place can't be kicked by that glove until it steps off.
        for p, pl in pairs(P) do
          if pl.alive then
            local x, _, z = game.pos(p)
            if (x - nx) ^ 2 + (z - nz) ^ 2 < 26 * 26 then b.inside[p] = true end
          end
        end
      end
    end
    b.x, b.y, b.z = nx, ny, nz
  end
  if b.state ~= FREE and b.state ~= HELD and b.fuse <= 0 then explode(b, b.chained) end
end

local function blastFrame(blast)
  blast.t = blast.t + 1
  -- The shards fly out from the middle and turn round it. The blast reaches as far as they are.
  local n = #blast.shards
  local reach = blast.r * math.min(1, blast.t / GROW)
  local r2 = reach * reach
  for i, id in ipairs(blast.shards) do
    local a = i * 6.2831853 / n + blast.t * 0.5
    game.move_enemy(id, blast.x + reach * math.cos(a), blast.y + 6, blast.z + reach * math.sin(a))
  end
  -- In a newer game a burst in each of the first frames goes round the edge.
  if blast.t <= 4 then
    local a = blast.t * 1.5707963
    effect("burst", blast.x + blast.r * 0.75 * math.cos(a), blast.y + 6, blast.z + blast.r * 0.75 * math.sin(a))
  end
  for p, pl in pairs(P) do
    if pl.alive then
      local x, y, z = game.pos(p)
      if (x - blast.x) ^ 2 + (y + 8 - blast.y) ^ 2 + (z - blast.z) ^ 2 < r2 then
        if not (optTeams() and P[blast.owner] and blast.owner ~= p and slotOf(blast.owner) == slotOf(p)) then
          hit(p, blast.by, blast.x, blast.z)
        end
      end
    end
  end
  for k, c in pairs(C) do
    if c.alive and blast.owner < CPU then
      local x, y, z = game.hunter_pos(k)
      if x and (x - blast.x) ^ 2 + (y + 8 - blast.y) ^ 2 + (z - blast.z) ^ 2 < r2 then
        c.alive = false
        game.hunter(k)
        sf_outs = sf_outs + 1
        if P[blast.by] then P[blast.by].kills = P[blast.by].kills + 1 end
      end
    end
  end
  for _, b in ipairs(bombs) do
    if b.state ~= FREE and b.fuse > 2 and (b.x - blast.x) ^ 2 + (b.y - blast.y) ^ 2 + (b.z - blast.z) ^ 2 < r2 then
      -- A bomb in a blast goes off two frames later: a chain.
      b.fuse = 2
      b.chained = true
      if b.state == HELD then
        b.state = REST
        if P[b.holder] then P[b.holder].held = nil end
      end
    end
  end
  for i = #items, 1, -1 do
    local it = items[i]
    if game.frame() - it.born > 20 and (it.x - blast.x) ^ 2 + (it.z - blast.z) ^ 2 < r2 then
      game.remove_pickup(it.k)
      table.remove(items, i)
    end
  end
end

-- In the last frames of a bomb's fuse, shards on the ground turn round it at its blast's radius. A bomb gets fewer
-- when they run short.
local function markFrame(b)
  if b.state ~= REST and b.state ~= SLIDING or b.fuse > (b.lit and LIT or MARK) or b.remote and not b.rain then
    unmark(b)
    return
  end
  if b.marks == nil then
    -- An old blast gives its shards back first.
    for _, blast in ipairs(blasts) do
      while #freeShard < MARKS and blast.t >= GROW and #blast.shards > 0 do release(table.remove(blast.shards)) end
    end
    if #freeShard < 2 then return end
    b.marks = {}
    for i = 1, #freeShard < MARKS and 2 or MARKS do b.marks[i] = take(freeShard) end
    -- The gloves that the blast would reach hear it.
    for p, pl in pairs(P) do
      local x, _, z = game.pos(p)
      if pl.alive and x and (x - b.x) ^ 2 + (z - b.z) ^ 2 < blastRadius(b) ^ 2 then sound(p, "tick") end
    end
  end
  local r = blastRadius(b)
  for i, id in ipairs(b.marks) do
    local a = i * 6.2831853 / #b.marks + b.age * 0.3
    game.move_enemy(id, b.x + r * math.cos(a), b.y, b.z + r * math.sin(a))
    if b.fuse % 4 == 0 then effect("flash", b.x + r * math.cos(a), b.y, b.z + r * math.sin(a)) end
  end
end

local function draw()
  local f = game.frame()
  local left = optTime() - (f - GO)
  local clock, size = nil, 1
  local title = "ROUND " .. roundNumber
  if phase == "intro" then
    roundNumber = game.session(0) + 1
    title = "ROUND " .. roundNumber
    clock = "READY " .. ((GO - f) // 20 + 1)
  elseif phase == "over" then
    local result = roundWinner and "WINNER " .. slotName(roundWinner) or "DRAW"
    -- An older game shows a player's name on the board only.
    if game.effect or not roundWinner or optTeams() or roundWinner >= CPU then
      clock, size = result, 2
    else
      title = title .. "  " .. result
    end
  elseif left > 0 then
    clock = "TIME " .. (left // 1200) .. ":" .. string.format("%02d", left // 20 % 60)
  else
    clock, size = "SUDDEN DEATH", 2
  end
  game.board(1, title)
  local n = 0
  for p = 0, 15 do
    if P[p] then n = n + 1 end
  end
  -- The game draws about 180 characters of text in a frame and drops the board's lines first. The standings wait
  -- until the game's notes are gone.
  if n <= 8 and (f >= NOTES or phase == "over") then
    standings(2)
  else
    for k = 2, 8 do game.board(k, "") end
  end
  -- The screens hold 32 items. The ones that everyone needs come first.
  game.hud_clear()
  if clock then game.hud_text(-1, 160, 12 + 6 * size, clock, 0xFFFFC8, size) end
  if phase == "intro" then
    -- With more players, or after the notes of an earlier round, there is no room for the legend. The lobby shows it
    -- too.
    for p = 0, 15 do
      if P[p] then game.legend_show(p, n <= 5 and roundNumber == 1) end
    end
    return
  end
  game.hud_box(-1, 160, 222, 126, 13, 0x101828, 170)
  for p = 0, 15 do
    local pl = P[p]
    if pl and game.has_player(p) then
      if pl.alive then
        game.hud_text(p, 160, 222, "BOMB " .. pl.cap .. "  FIRE " .. (pl.fire + 1), 0xFFD040)
      else
        -- The one whose blast it was, where the game can show a name here.
        local by = pl.by
        local text = "OUT"
        if game.effect and by and by >= 0 then text = "OUT BY " .. (by >= CPU and "CPU" or "{" .. by .. "}") end
        game.hud_text(p, 160, 222, text, 0xB0B0B0)
      end
    end
  end
  for p = 0, 15 do
    local pl = P[p]
    if pl and game.has_player(p) then
      if pl.flash > 0 then
        game.hud_box(p, 160, 120, 320, 240, 0xFFF0C0, (game.effect and 25 or 60) * pl.flash)
        pl.flash = pl.flash - 1
      end
      if pl.alive then
        local extra, tint = "", 0x60FF60
        if pl.remote then extra = "REMOTE " end
        if pl.power then extra = extra .. "POWER " end
        if pl.curse then extra, tint = extra .. "CURSE " .. CURSES[pl.curse], 0xC060FF end
        if pl.stun > 0 then
          extra, tint = "STUN", 0xFFFF60
        elseif pl.sea > 0 then
          extra, tint = "SEA " .. ((SEA_TIME - pl.sea) // 20 + 1), 0x60C0FF
        end
        if extra ~= "" then game.hud_text(p, 160, 208, extra, tint) end
      end
    end
  end
end

-- The game's own hearts show the hits that a glove can take: one, and one more for each heart it has. Its count of
-- lives shows the round's one life, or 0 for a glove that is out.
local function showHearts(p, pl)
  if pl.alive and game.health(p) ~= pl.hearts + 1 then game.set_health(p, pl.hearts + 1) end
  local lives, want = game.lives(p) or 1, pl.alive and 1 or 0
  if lives > want then game.take_life(p) elseif lives < want then game.add_life(p) end
end

local function teamLines()
  local last = {}
  -- In an older game a watched glove's line would end at the watcher's raised glove: there the lines go with the first
  -- glove that is out.
  local on = optTeams()
  if not game.hide_name then
    for p = 0, 15 do
      if P[p] and not P[p].alive then on = false end
    end
  end
  local k = 0
  for p = 0, 15 do
    local pl = P[p]
    if pl and pl.alive and on then
      local s = slotOf(p)
      if last[s] and k < 16 then
        game.line(k, last[s], p, s == 0 and 0xFF4040 or 0x4080FF)
        k = k + 1
      end
      last[s] = p
    end
  end
  for i = k, 15 do game.line(i) end
end

local function arenaStart()
  floorY = ground(arena.x, 300, arena.z) or 0
  local x, z = arena.x + arena.r * 0.72, arena.z
  floorY = ground(x, floorY + 100, z) or floorY
  game.enemy_speed("frozen")
  game.no_hurt(true)
  game.input("no_b")
  game.lock_exit(true)
  game.checkpoints(false)
  if game.tips then game.tips(false) end
  game.pause_row("checkpoint", false)
  game.pause_row("hub", false)
  for _ = 1, SMALLS do addEnemy(SMALL, freeSmall) end
  for _ = 1, BIGS do addEnemy(BIG, freeBig) end
  for _ = 1, SHARDS do addEnemy(SHARD, freeShard) end
  game.legend(1, "[B] BOMB")
  game.legend(2, "[R] LIFT")
  game.legend(3, "[R] PUMP")
  game.legend(4, "[B] THROW")
  game.legend(5, "[R] REMOTE")
  nextItem = GO + 100
end

-- The best of eight places round x, z that a bot can run to: on the floor, in the circle and out of the reach of every
-- bomb. extra is a bomb that isn't there yet: its place is x, z and its blast's radius is extra. Gives the place, and
-- true when no blast reaches it.
local function wayOut(p, x, z, extra)
  local bx, bz, best = nil, nil, nil
  for i = 0, 7 do
    local a = (i + p * 0.37) * 0.7853982
    local tx, tz = x + 110 * math.cos(a), z + 110 * math.sin(a)
    local cost = extra and math.max(0, extra - 110) or 0
    -- A bot that runs already keeps its direction when others are as good.
    local pl = P[p]
    if not extra and pl.fleeT then cost = cost + 0.2 * sqrt((pl.fleeX - tx) ^ 2 + (pl.fleeZ - tz) ^ 2) end
    local _, _, cut = inside(tx, tz, 15)
    if cut or not open(tx, floorY + 30, tz) or not open((x + tx) / 2, floorY + 30, (z + tz) / 2) then
      cost = cost + 200
    end
    for _, b in ipairs(bombs) do
      if b.state ~= FREE and b.state ~= HELD then
        local r = blastRadius(b) + 15
        cost = cost + math.max(0, r - sqrt((b.x - tx) ^ 2 + (b.z - tz) ^ 2))
        -- A way past a bomb is worse than a way from it.
        local hx, hz = b.x - (x + tx) / 2, b.z - (z + tz) / 2
        cost = cost + math.max(0, 45 - sqrt(hx * hx + hz * hz))
      end
    end
    if best == nil or cost < best then bx, bz, best = tx, tz, cost end
  end
  return bx, bz, best < 1
end

-- True when it's time for a bot to set its remote bombs off: they would hit a glove of another side and not its own.
local function remoteHits(p, x, z)
  local hits = false
  for _, b in ipairs(bombs) do
    if b.owner == p and b.remote and b.state == REST then
      local r = blastRadius(b)
      if (b.x - x) ^ 2 + (b.z - z) ^ 2 < (r + 10) ^ 2 then return false end
      -- One that has waited long goes too, and makes room for the next.
      if b.age > 90 then hits = true end
      for q, other in pairs(P) do
        if q ~= p and other.alive and slotOf(q) ~= slotOf(p) then
          local qx, _, qz = game.pos(q)
          if qx and (b.x - qx) ^ 2 + (b.z - qz) ^ 2 < (r * 0.8) ^ 2 then hits = true end
        end
      end
    end
  end
  return hits
end

-- ---- The computer's players (the Debug menu's Bots). A bot runs from a bomb whose blast would reach it and takes
-- an item that lies nearer than the nearest glove. Else it walks to that glove, lays a bomb beside it when it has a
-- way out, and goes away from both until the blast. It sets its remote bombs off when they reach a glove and not
-- itself. It lifts a bomb in reach now and then, and throws it when it faces a glove. A stunned bot presses A. A bot
-- that is out shoves the glove it watches.
local function botFrame()
  for p, pl in pairs(P) do
    if game.bot(p) and game.has_player(p) then
      local x, _, z = game.pos(p)
      -- Each bot has its own beat in each round.
      local f = game.frame() + pl.beat
      local tap = (f + p) % 3 == 0
      if not pl.alive then
        game.press(p, (f + p * 7) % 60 == 0 and B or 0)
      elseif phase ~= "play" then
        game.press(p)
      elseif pl.stun > 0 then
        game.press(p, f % 5 == 0 and 0x8000 or 0)
      else
        local near, nearD = nil, nil
        local lift = false
        for _, b in ipairs(bombs) do
          if tap and b.state == REST and (f + p * 11) % 9 < 3 and (b.x - x) ^ 2 + (b.z - z) ^ 2 < REACH * REACH then
            lift = true
          end
          if b.state ~= FREE and b.state ~= HELD then
            local r = blastRadius(b) + 12
            local d = (b.x - x) ^ 2 + (b.z - z) ^ 2
            if d < r * r and (nearD == nil or d < nearD) then near, nearD = b, d end
          end
        end
        if near then
          -- Away from the bombs. It chooses its way anew every few frames.
          if pl.fleeT == nil or f >= pl.fleeT then
            pl.fleeX, pl.fleeZ = wayOut(p, x, z)
            pl.fleeT = f + 6
          end
          local tx, tz = pl.fleeX, pl.fleeZ
          local buttons = 0
          if tap and pl.held then
            buttons = B
          elseif lift then
            buttons = R
          end
          if (f + p) % 5 == 0 and remoteHits(p, x, z) then buttons = L end
          game.walk(p, tx, tz, buttons)
        else
          pl.fleeT = nil
          local tx, tz, best = nil, nil, nil
          for q, other in pairs(P) do
            if q ~= p and other.alive and game.has_player(q) and slotOf(q) ~= slotOf(p) then
              local qx, _, qz = game.pos(q)
              local d = (qx - x) ^ 2 + (qz - z) ^ 2
              if best == nil or d < best then tx, tz, best = qx, qz, d end
            end
          end
          for k, c in pairs(C) do
            local qx, _, qz = game.hunter_pos(k)
            if c.alive and qx then
              local d = (qx - x) ^ 2 + (qz - z) ^ 2
              if best == nil or d < best then tx, tz, best = qx, qz, d end
            end
          end
          local buttons = 0
          local toItem, itemD = nil, 140 * 140
          for _, it in ipairs(items) do
            local d = (it.x - x) ^ 2 + (it.z - z) ^ 2
            if d < itemD and it.kind ~= CURSE then toItem, itemD = it, d end
          end
          if pl.held then
            local d = best and sqrt(best) or 0
            local faces = best and d > 1 and ((tx - x) * pl.fx + (tz - z) * pl.fz) / d > 0.9
            local turn = (f + p * 5) % 54
            if tap and (turn < 3 or faces and d < 150 and turn % 18 < 3) then buttons = B end
          elseif toItem and (best == nil or itemD < best or out(pl, p) >= pl.cap) then
            tx, tz = toItem.x, toItem.z
          elseif best and best < 60 * 60 then
            if tap and out(pl, p) < pl.cap then
              local r = (BASE_BLAST + FIRE_STEP * pl.fire) * (pl.power and 1.5 or 1)
              local _, _, free = wayOut(p, x, z, r)
              if free then buttons = B end
            end
          elseif best and best < 120 * 120 and out(pl, p) >= pl.cap then
            -- Its bombs are all laid: it goes round the other glove, out of its reach.
            local d = sqrt(best)
            local ux, uz = (x - tx) / d, (z - tz) / d
            tx, tz = inside(x + ux * 60 - uz * 60, z + uz * 60 + ux * 60, 30)
            if lift then buttons = R end
          else
            if tap and (f + p * 11) % 90 < 3 then buttons = R end
          end
          if (f + p) % 5 == 0 and remoteHits(p, x, z) then buttons = L end
          if tx then game.walk(p, tx, tz, buttons) else game.press(p, buttons) end
        end
      end
    end
  end
end

local function arenaFrame()
  local f = game.frame()
  sf_phase = phase
  if phase == "intro" and f >= PLACE and f < GO then
    -- The level's opening is over: each glove goes to its start. A glove that held its ball lets go of it on the
    -- first move and is pulled aside, so the move is made again until the glove is there.
    for p in pairs(P) do
      local sx, sy, sz = startPlace(p)
      local x, _, z = game.pos(p)
      if (x - sx) ^ 2 + (z - sz) ^ 2 > 30 * 30 then game.place(p, sx, sy, sz) end
    end
  end
  if phase == "intro" and f >= PLACE and f < GO and (GO - f) % 20 == 0 then sound(-1, "tick") end
  if phase == "intro" and f >= GO then
    phase = "play"
    sound(-1, "checkpoint")
    -- The game's random numbers start the same each time a level starts. The session's seed and the arenas played
    -- move them on, so each round has its own items.
    for _ = 1, (game.seed() + 131 * game.session(5)) % 997 do game.random() end
    for p = 0, 15 do
      if P[p] then P[p].beat = game.random(90) end
    end
    for p, pl in pairs(P) do
      -- The legend goes when the round starts.
      game.legend_show(p, false)
      game.freeze(p, false)
      local x, _, z = game.pos(p)
      pl.lx, pl.lz = x, z
    end
    local turn = 0
    for p = 0, 15 do
      if P[p] then
        P[p].team = turn % 2
        turn = turn + 1
      end
    end
    lines = true
    draw()
    local began = {}
    sides = cpuCount() > 0 and 1 or 0
    for p in pairs(P) do
      if not began[slotOf(p)] then
        began[slotOf(p)] = true
        sides = sides + 1
      end
    end
    for k = 0, cpuCount() - 1 do
      local x, y, z = startPlace(7 - k)
      game.hunter(k, 3, x, y, z, 40)
      C[k] = {alive = true, cool = 60, shove = 0, stand = 0, hop = 0}
    end
  end

  for k, c in pairs(C) do
    if c.alive and phase == "play" then cpuFrame(k, c) end
  end
  botFrame()
  for p, pl in pairs(P) do
    if game.has_player(p) then
      showHearts(p, pl)
      if not pl.alive then
        ghostFrame(p, pl)
      elseif phase ~= "intro" then
        playerFrame(p, pl)
      end
    end
  end

  for _, b in ipairs(bombs) do bombFrame(b) end
  for _, blast in ipairs(blasts) do blastFrame(blast) end
  for i = #blasts, 1, -1 do
    if blasts[i].t >= BLAST_TIME then
      for _, id in ipairs(blasts[i].shards) do release(id) end
      table.remove(blasts, i)
    end
  end
  for i = #bombs, 1, -1 do
    local b = bombs[i]
    if b.state == FREE then
      table.remove(bombs, i)
    elseif b.id then
      -- The bomb swells and shrinks faster as its fuse runs down: here it bobs, since a script can't scale it.
      local bob = 0
      if b.remote and not b.rain then
        -- A remote bomb lies still and flashes.
        if b.state == REST and b.age % 24 == 0 then effect("flash", b.x, b.y + 8, b.z) end
      elseif b.state == REST then
        bob = 2.5 * math.sin(b.age * (b.fuse < 20 and 1.6 or 0.6))
      end
      game.move_enemy(b.id, b.x, b.y + bob, b.z)
      markFrame(b)
    end
  end
  if (#blasts > 0) ~= shaking then
    shaking = #blasts > 0
    game.view(shaking and "shake" or "none")
  end

  if lines then
    lines = false
    teamLines()
  end

  if phase == "play" then
    -- Items come while the round runs, up to six on the floor.
    local rate = optItems()
    if rate > 0 and f >= nextItem then
      nextItem = f + (rate == 1 and 300 or rate == 2 and 160 or 90)
      if #items < 6 then
        local x, z = randomPlace(0.85)
        dropItem(randomItem(), x, z)
      end
    end
    -- Sudden death: when the time is up, bombs fall, faster and faster.
    local over = f - GO - optTime()
    if over >= 0 and f >= nextRain then
      nextRain = f + math.max(8, 30 - over // 40)
      local x, z = randomPlace(1)
      -- After five seconds, every second bomb falls near a player.
      if game.random(2) == 1 and over >= 100 then
        local alive = {}
        for p, pl in pairs(P) do
          if pl.alive then alive[#alive + 1] = p end
        end
        table.sort(alive)
        if #alive > 0 then
          local px, _, pz = game.pos(alive[game.random(#alive)])
          x, z = px + game.random(-50, 50), pz + game.random(-50, 50)
          if not open(x, floorY + 60, z) then x, z = px, pz end
        end
      end
      local b = newBomb(-1, x, floorY + 280, z, FALLING)
      if b then
        -- The longer it goes on, the wider they blow.
        b.rain = true
        b.fire = math.min(6, over // 150)
      end
    end

    -- The round ends when one player or team is left, or none. A side whose players left the game is not left.
    local slots, count = {}, 0
    for p, pl in pairs(P) do
      local s = slotOf(p)
      if pl.alive and not slots[s] then
        slots[s] = true
        count = count + 1
      end
    end
    for _, c in pairs(C) do
      if c.alive and not slots[CPU] then
        slots[CPU] = true
        count = count + 1
      end
    end
    if over >= DEATH_TIME then slots, count = {}, 0 end
    if count == 0 or (count == 1 and sides > 1) then
      -- The bombs go with the round: nothing hurts the winner.
      phase = "over"
      for _, b in ipairs(bombs) do
        if b.state == HELD and P[b.holder] then P[b.holder].held = nil end
        unmark(b)
        release(b.id)
        b.id, b.state = nil, FREE
      end
      bombs = {}
      overAt = f
      roundWinner = nil
      for s = 0, CPU do
        if slots[s] then roundWinner = s end
      end
      game.add_session(0, 1)
      if roundWinner then
        local k, shift = winKey(roundWinner)
        game.add_session(k, 1 << shift)
      end
      game.add_session(6, (roundWinner and roundWinner + 1 or 100) - game.session(6))
      if roundWinner and roundWinner < CPU then
        for p in pairs(P) do
          if slotOf(p) == roundWinner then sound(p, "good") end
        end
      end
    end
    if phase == "over" then draw() end
  elseif phase == "over" and f >= overAt + 80 then
    -- The next arena, or the lobby for a champion or a player without an opponent.
    local n = cpuCount()
    for p = 0, 15 do
      if game.has_player(p) then n = n + 1 end
    end
    if champion() or n < 2 then leave(LOBBY) else nextArena() end
  end

  if f % 5 == 0 or #blasts > 0 or flashing then
    flashing = #blasts > 0
    draw()
  end
end

-- ================================================================ What the game calls

function on_start()
  if inArena then
    arenaStart()
  elseif level == LOBBY then
    game.lock_exit(true)
    game.pause_row("hub", false)
    if game.tips then game.tips(false) end
    game.legend(1, "[B] BOMB")
    game.legend(2, "[R] LIFT")
    game.legend(3, "[R] PUMP")
    game.legend(4, "[B] THROW")
    game.legend(5, "[R] REMOTE")
  end
end

function on_join(p)
  if level == LOBBY then
    game.legend_show(p, true)
    return
  end
  if not inArena then return end
  if phase == "intro" then
    game.legend_show(p, true)
    newPlayer(p, true)
    game.freeze(p, true)
  else
    -- A player who comes during a round watches it.
    newPlayer(p, false)
    game.set_out(p, true)
  end
end

function on_leave(p)
  if not inArena or P[p] == nil then return end
  if P[p].alive and phase == "play" then eliminate(p, nil) end
  P[p] = nil
end

function on_death(p)
  -- A glove that fell into the sea or off the arena is out.
  if inArena and P[p] and phase == "play" then eliminate(p, nil) end
end

function on_enemy_death(k)
  if not inArena or poolKind[k] == nil then return end
  -- Something killed a bomb's enemy. The bomb goes off, and a new enemy takes the place in the pool.
  local kind = poolKind[k]
  poolKind[k] = nil
  for _, b in ipairs(bombs) do
    if b.id == k then
      b.id = nil
      explode(b, false)
    end
  end
  for _, list in ipairs({freeSmall, freeBig, freeShard}) do
    for i = #list, 1, -1 do
      if list[i] == k then table.remove(list, i) end
    end
  end
  addEnemy(kind, listFor(kind))
end

-- The script decides every hit and every item. The hooks stop the game's own.
function before_hurt()
  if inArena then return false end
end

function before_pickup()
  if inArena then return false end
end

function on_frame()
  if leaving then
    leaveStep()
    if leaving then return end
  end
  if inArena then
    arenaFrame()
  elseif level == LOBBY then
    lobbyFrame()
  elseif game.frame() > 40 then
    -- A session that started in another level goes to the lobby.
    leave(LOBBY)
  end
end
