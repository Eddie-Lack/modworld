-- Tower Defense: a co-op tower defense in the empty Space arena (level 38 without its boss).
--
-- Creeps walk a fixed path in waves. The players build towers beside the path. Each creep has a bounty. Every hit pays
-- the part of it that the hit took of the creep's health: half to the tower's owner, and half to the whole team in
-- equal shares. Gold buys towers and upgrades. A creep that reaches the end takes one of the team's lives and walks
-- the path again. The team wins when the last wave is beaten, and loses when the lives are gone.
--
-- Each wave may have an element, and four of the six towers have one. An element does more damage to the element
-- it beats, and less to the element that beats it. Each player picks an element at the start and after every boss.
-- A pick raises that element by one level, and a tower of an element goes no higher than its owner's level.
--
-- The game gives a level at most 30 enemies in its whole life, so the creeps are a pool: the script makes them
-- once, keeps beaten ones in a pen far away, and sends them again. A tower is one of the game's pick-ups, which
-- no glove may take here.

local LEVEL = 38

---- The host's options. The menu reads these calls from the text, so each is written with plain values.

local function optWaves()
  return game.option(0, "WAVES", 20, 10, 30, 10)
end
local function optLives()
  return game.option(1, "LIVES", 30, 10, 100, 10)
end
local function optDifficulty()
  return game.option(2, "DIFFICULTY", 1, 0, 3, 1, "EASY|NORMAL|HARD|EXPERT")
end
local function optBuildTime()
  return game.option(3, "BUILD TIME", 20, 5, 60, 5, "S") * 20
end
local function optGold()
  return game.option(4, "START GOLD", 100, 50, 300, 50)
end
local function optMap()
  return game.option(5, "MAP", 0, 0, 2, 1, "SNAKE|SPIRAL|ZIGZAG")
end
local function optView()
  return game.option(6, "VIEW", 2, 0, 2, 1, "NORMAL|FAR|TOP")
end
local function optInterest()
  return game.option(7, "INTEREST", 1, 0, 1, 1, "OFF|ON")
end

---- The rules' numbers. All are this mod's own.

local SETUP = 110         -- the frame the game is set up: the gloves have their control by then
local FIRST_BUILD = 400   -- the build time before wave 1, in frames
local BROKE_BUILD = 100   -- the build time that is left once no player can pay for a tower, or all stand idle
local IDLE_TIME = 100     -- frames without a step or a button that make a player idle
local RUSH = 2            -- a wave's creeps walk this much faster until a tower can shoot one of them
local CHEAPEST = 40       -- the lowest price of a tower
local OVER_TIME = 200     -- frames from the game's end to the next game
local LEAK_TIME = 30      -- frames that a lost life shows
local INTEREST_TIME = 400 -- frames between two payments of interest
local INTEREST = 4        -- percent of a player's gold
local SELL = 70           -- percent of a tower's price that a sale gives back
local STRONG, WEAK = 1.75, 0.5
local BASE_HEALTH = 34
local GROWTH = 1.23       -- a wave's health over the wave before
local LATE_GROWTH = 1.1   -- and in the waves past the first round, when most towers have their top level
local TEAM_HEALTH = 1.1   -- the health that each more player adds, as a share of one player's
local FULL_TEAM = 8       -- each player past this many adds half of that: the level has no room for more towers
local GRID = 20           -- towers stand on a grid of this size
local PATH_CLEAR = 20     -- a tower's least distance from the path's middle
local TOWER_CLEAR = 19    -- and from another tower
local NEAR = 14           -- a glove this near a tower stands at it
local HOLD = 20           -- frames of Z held that sell
local PICK_WAIT = 20      -- frames before a new pick takes a button: a press meant for the glove or a tower is over
local MEND_WAIT = 40      -- frames without a hit before a creep mends
local ARMOR_LEAST = 0.3   -- the share of a hit's damage that always gets through armor
local PICKUPS = 128       -- the pick-ups a level takes in its whole life: the path's marks and every tower built
local SAFE = 60           -- the enemies stand still while a glove or ball is this near a creep
local PEN = 6000          -- so far away that the game lets the enemies there rest: nearer ones fall below the arena

-- The elements, in a circle: each beats the next.
local ELEMENTS = {"TIDE", "EMBER", "MOSS", "SUN"}
local COLORS = {0x50A0FF, 0xFF5030, 0x50E060, 0xFFE040}
local PLAIN = 0xFFFFFF

-- The towers. look is the pick-up kind that stands for the tower. Each level has its price (for the first level,
-- the price to build), its damage, its range, the frames between two shots, and what its effect needs.
local TOWERS = {
  {name = "DART", element = 0, look = 13,
   {cost = 40, damage = 8, range = 62, wait = 12},
   {cost = 60, damage = 20, range = 66, wait = 12},
   {cost = 150, damage = 50, range = 70, wait = 10}},
  {name = "BOMB", element = 0, look = 1, splash = true,
   {cost = 60, damage = 14, range = 66, wait = 36, reach = 28},
   {cost = 90, damage = 34, range = 70, wait = 36, reach = 32},
   {cost = 210, damage = 84, range = 74, wait = 34, reach = 36}},
  {name = "TIDE", element = 1, look = 6, slow = true,
   {cost = 70, damage = 6, range = 60, wait = 20, percent = 30, frames = 40},
   {cost = 100, damage = 16, range = 64, wait = 20, percent = 40, frames = 50},
   {cost = 220, damage = 40, range = 68, wait = 18, percent = 50, frames = 60}},
  {name = "EMBER", element = 2, look = 4, burn = true,
   {cost = 70, damage = 8, range = 60, wait = 24, tick = 3, frames = 80},
   {cost = 100, damage = 18, range = 64, wait = 24, tick = 8, frames = 80},
   {cost = 220, damage = 44, range = 68, wait = 22, tick = 20, frames = 80}},
  {name = "MOSS", element = 3, look = 2, chain = true,
   {cost = 70, damage = 8, range = 62, wait = 22, jumps = 2, reach = 42},
   {cost = 100, damage = 20, range = 66, wait = 22, jumps = 3, reach = 46},
   {cost = 220, damage = 48, range = 70, wait = 20, jumps = 4, reach = 50}},
  {name = "SUN", element = 4, look = 5, strongest = true,
   {cost = 80, damage = 44, range = 105, wait = 50},
   {cost = 120, damage = 110, range = 112, wait = 50},
   {cost = 260, damage = 270, range = 120, wait = 46}},
}
local MARK_LOOK = 14 -- the pick-up kind that marks the path's corners

-- The kinds of wave. look is the enemy kinds that walk in it. health is a creep's share of the wave's base health.
local KINDS = {
  GRUNT = {look = {49}, count = 12, gap = 20, speed = 2.0, health = 1.0},
  RUNNER = {look = {43}, count = 12, gap = 12, speed = 3.0, health = 0.6},
  BRUTE = {look = {26}, count = 6, gap = 36, speed = 1.4, health = 2.4, armor = true},
  FLYER = {look = {24}, count = 8, gap = 30, speed = 2.0, health = 0.9, flies = true},
  SWARM = {look = {49, 43}, count = 24, gap = 8, speed = 2.3, health = 0.4},
  BOSS = {look = {27}, count = 1, gap = 20, speed = 1.2, health = 12, boss = true},
}
-- The enemies the pool holds, by kind. Two more places stay free for an enemy that the game lost.
local POOL = {{49, 9}, {43, 8}, {26, 5}, {24, 4}, {27, 2}}

-- The waves, in a round of 20: the kind, the element (0 for none), and whether the creeps mend.
local WAVES = {
  {"GRUNT", 0}, {"RUNNER", 0}, {"GRUNT", 1}, {"BRUTE", 0}, {"BOSS", 2},
  {"SWARM", 3}, {"FLYER", 0}, {"GRUNT", 4, true}, {"RUNNER", 2}, {"BOSS", 1},
  {"BRUTE", 3}, {"SWARM", 4}, {"FLYER", 1}, {"GRUNT", 2, true}, {"BOSS", 3},
  {"RUNNER", 4}, {"BRUTE", 1, true}, {"SWARM", 2}, {"FLYER", 3}, {"BOSS", 4},
}

-- The maps: the path's corners as x and z around the arena's middle.
local MAPS = {
  {-190, -160, 150, -160, 150, -80, -150, -80, -150, 0, 150, 0, 150, 80, -150, 80, -150, 160, 190, 160},
  {-190, -160, 190, -160, 190, 160, -190, 160, -190, -80, 110, -80, 110, 80, -110, 80, -110, 0, 30, 0},
  {-190, -160, -70, -160, -70, -80, 70, -80, 70, -160, 190, -160, 190, 0, -190, 0, -190, 160, -70, 160, -70, 80, 70, 80,
   70, 160, 190, 160},
}
local BOUNDS_X, BOUNDS_Z = 230, 210
local HOME_X, HOME_Z = 0, 40 -- where the gloves start

-- The view TOP: every player's camera stands above the arena, and the whole path is in the picture. The picture has
-- 320 by 240 points. SCALE is the points for one unit of the level at the height of the towers, and the arena's middle
-- is at MIDDLE_X, MIDDLE_Y. The camera sees 45 degrees from top to bottom.
local SCALE = 0.42
local MIDDLE_X, MIDDLE_Y = 110, 142
local CAMERA_X, CAMERA_Z = (160 - MIDDLE_X) / SCALE, (120 - MIDDLE_Y) / SCALE
local CAMERA_Y = 12 + 289.7 / SCALE
local FAR_UP, FAR_BACK = 340, 260 -- the view FAR: the camera's place over the glove and behind it
local PANEL_FOOT = 68      -- the foot of the tower's panel in the picture
local LANE = 24            -- the drawn path's width
local MARK_GAP = 95        -- the distance between marks on a path that isn't drawn
local LANE_COLOR = 0xE0C080
local END_COLOR = 0xFF3020
local SHOT_TIME = 4        -- frames a shot flies in the picture
local HEALTH_BARS = 8      -- creeps whose health shows: the ones farthest along
local LEVELS_NEAR = 45     -- towers this near a glove show their level
local SHOTS = 24           -- the most shots in one picture, and with the legend: a picture has room for about 180
local SHOTS_LEGEND = 8     -- letters and boxes, and the game leaves out the texts that come after that
local LEGEND_WAVES = 5     -- the waves that a player sees the legend: then the texts are longer and the shots more
local SPARK_GAP = 10       -- the least frames between two flashes at a creep in the views NORMAL and FAR
local NOISE_GAP = 6        -- the least frames between two sounds of a player's kills

-- An older game has no effects and no sounds, and its screens hold 32 items in place of 96.
local FULL = game.effect ~= nil
local function effect(kind, x, z)
  if FULL then
    game.effect(kind, x, 14, z)
  end
end
local function sound(p, kind)
  if game.sound then
    game.sound(p, kind)
  end
end

---- The game's state

local on = game.level() == LEVEL
local G = {
  phase = "wait",   -- wait, build, wave, won, lost
  wave = 0,         -- the wave that runs, or the last one that ran
  timer = 0,        -- the frame the build time ends, or the next game starts
  lives = 0,
  waves = 20,
  builds = 0,       -- towers the game may still build
  allBuilds = 0,    -- and the ones it could build at the start
  path = nil,       -- the corners: {x, z, d} with d the distance from the start
  length = 0,
  toSpawn = 0,      -- creeps of the wave that are not out yet
  nextSpawn = 0,
  alive = 0,        -- creeps of the wave on the path
  total = 0,        -- the wave's health in all, for the bar
  scale = 1,        -- the bounty for the number of players
  strength = 1,     -- and the creeps' health
  speed = "normal",
  rush = false,     -- no tower has reached a creep of the wave yet
  legend = true,    -- a player sees the legend
  buildAt = 0,      -- the frame the build time started
  interestAt = 0,
  leakAt = -1000,   -- the frame of the last lost life
  result = 0,
}
local players = {}  -- by player: gold, pick, levels, choice, held, message
local towers = {}   -- the towers that stand
local pool = {}     -- every enemy the script made: {k, look, creep or nil, lost}
local creeps = {}   -- the creeps on the path, in the order they came out
local shots = {}    -- the shots in the picture: from x, z to tx, tz, since frame at, with the element's factor
local scouts = {}   -- the pool's enemies that show the next wave's path in a build time

local function int(x)
  return math.floor(x)
end

local function waveRow(w)
  return WAVES[(w - 1) % #WAVES + 1]
end

---- The path

local function makePath(map)
  local path, d = {}, 0
  for i = 1, #map, 2 do
    local x, z = map[i], map[i + 1]
    if #path > 0 then
      local last = path[#path]
      d = d + ((x - last.x) ^ 2 + (z - last.z) ^ 2) ^ 0.5
    end
    path[#path + 1] = {x = x, z = z, d = d}
  end
  return path, d
end

-- The place at distance d along the path. A flyer goes straight from the first corner to the last.
local function along(d, flies)
  local path = G.path
  if flies then
    local a, b = path[1], path[#path]
    local t = d / G.flight
    return a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
  end
  for i = 2, #path do
    local b = path[i]
    if d <= b.d or i == #path then
      local a = path[i - 1]
      local t = (d - a.d) / (b.d - a.d)
      return a.x + (b.x - a.x) * t, a.z + (b.z - a.z) * t
    end
  end
end

-- The square of the distance from a place to the path's middle line.
local function pathDistance2(x, z)
  local best = 1e12
  local path = G.path
  for i = 2, #path do
    local a, b = path[i - 1], path[i]
    local dx, dz = b.x - a.x, b.z - a.z
    local t = ((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz)
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local ex, ez = a.x + dx * t - x, a.z + dz * t - z
    local d2 = ex * ex + ez * ez
    if d2 < best then best = d2 end
  end
  return best
end

local function topView()
  return optView() == 2
end

-- A place of the level in the picture of the view TOP.
local function onScreen(x, z)
  return int(MIDDLE_X + x * SCALE + 0.5), int(MIDDLE_Y + z * SCALE + 0.5)
end

---- The pool of enemies

local function penPlace(i)
  return PEN + i * 30, 5, PEN
end

local function toPen(slot)
  local x, y, z = penPlace(slot.i)
  game.move_enemy(slot.k, x, y, z)
  slot.creep = nil
  slot.scout = nil
end

local function makePool()
  local i = 0
  for _, row in ipairs(POOL) do
    for _ = 1, row[2] do
      i = i + 1
      local x, y, z = penPlace(i)
      local k = game.spawn_enemy(row[1], x, y, z)
      if k then
        pool[#pool + 1] = {k = k, look = row[1], i = i}
      end
    end
  end
end

-- A free enemy of a kind, or nothing.
local function freeSlot(look)
  for _, slot in ipairs(pool) do
    if slot.look == look and not slot.lost and not slot.creep and not slot.scout then
      return slot
    end
  end
end

-- Puts a slot's enemy at a place. The enemy keeps its own offset from its home, so the home moves by what is
-- missing. Its height may differ a little, as it stands on the floor.
local function pin(slot, x, y, z)
  local ex, ey, ez, _, live = game.enemy(slot.k)
  if not ex then
    return
  end
  if not slot.hx then
    slot.dy = 0
  end
  if math.abs(y - ey) > 20 then
    slot.dy = slot.dy + y - ey
  end
  slot.hx = (slot.hx or x) + (x - ex)
  slot.hz = (slot.hz or z) + (z - ez)
  if not live or slot.hx ~= slot.hx then
    slot.hx, slot.hz = x, z
  end
  if slot.dy ~= slot.dy then
    slot.dy = 0
  end
  game.move_enemy(slot.k, slot.hx, y + slot.dy, slot.hz)
end

---- Players

local function playerCount()
  local n = 0
  for p = 0, 15 do
    if game.has_player(p) then
      n = n + 1
    end
  end
  return n
end

-- The picks a player has had by now: one at the start and one after each boss.
local function picksDue()
  local n = 1
  for w = 1, G.wave do
    if KINDS[waveRow(w)[1]].boss and (w < G.wave or G.phase ~= "wave") then
      n = n + 1
    end
  end
  return n
end

local function addPlayer(p)
  if players[p] then
    return
  end
  local late = G.wave > 0 and 30 * (G.wave - 1) or 0
  players[p] = {gold = optGold() + late, part = 0, levels = {0, 0, 0, 0}, picks = picksDue(), pick = 1, choice = 1,
                pickAt = game.frame() + PICK_WAIT, held = 0, built = 0, spare = {}, last = 0,
                activeAt = game.frame(), message = "",
                messageUntil = 0, flash = 0, noiseAt = 0, wave = G.wave}
  if G.phase ~= "wait" then
    players[p].placeUntil = game.frame() + 3
  end
end

-- A glove that holds its ball is pulled back toward it for a frame, so the glove is put at its start for a few
-- frames. The ball stays where it was.
local function toHome(p)
  game.place(p, HOME_X + (p % 4) * 24 - 36, 9, HOME_Z + (p // 4) * 24)
end

local function say(p, text)
  local s = players[p]
  s.message = text
  s.messageUntil = game.frame() + 40
end

-- The tower kinds a player may build: the two plain ones, and each element's once it is picked.
local function mayBuild(s, kind)
  local e = TOWERS[kind].element
  return e == 0 or s.levels[e] > 0
end

local function nextChoice(s)
  for _ = 1, #TOWERS do
    s.choice = s.choice % #TOWERS + 1
    if mayBuild(s, s.choice) then
      return
    end
  end
end

local function nextPick(s)
  for _ = 1, #ELEMENTS do
    s.pick = s.pick % #ELEMENTS + 1
    if s.levels[s.pick] < 3 then
      return
    end
  end
end

---- Towers

local function spent(t)
  local sum = 0
  for level = 1, t.level do
    sum = sum + TOWERS[t.kind][level].cost
  end
  return sum
end

-- The tower a place stands at, or nothing.
local function towerAt(x, z, reach)
  local best, bestD = nil, reach * reach
  -- Each step of ipairs is a call, which costs more of the script's work than this loop does.
  for i = 1, #towers do
    local t = towers[i]
    local d = (t.x - x) ^ 2 + (t.z - z) ^ 2
    if d < bestD then
      best, bestD = t, d
    end
  end
  return best
end

local function onGrid(x, z)
  return int(x / GRID + 0.5) * GRID, int(z / GRID + 0.5) * GRID
end

-- Why no tower can stand at a place of the grid, or nothing.
local function siteProblem(gx, gz)
  if gx < -BOUNDS_X or gx > BOUNDS_X or gz < -BOUNDS_Z or gz > BOUNDS_Z then
    return "OUTSIDE"
  end
  if pathDistance2(gx, gz) < PATH_CLEAR * PATH_CLEAR then
    return "PATH"
  end
  if towerAt(gx, gz, TOWER_CLEAR) then
    return "TAKEN"
  end
end

-- The pick-ups of the towers of a kind that a player sold. Each can be a tower of that kind again.
local function spares(s, kind)
  s.spare[kind] = s.spare[kind] or {}
  return s.spare[kind]
end

-- The towers of the chosen kind that a player may still build. The level takes a limited number, and each player has
-- an equal share.
local function buildsLeft(p)
  local s = players[p]
  local share = G.allBuilds // math.max(1, playerCount()) - s.built
  return math.max(0, math.min(G.builds, share)) + #spares(s, s.choice)
end

local function build(p, x, z)
  local s = players[p]
  local def = TOWERS[s.choice]
  local gx, gz = onGrid(x, z)
  if not mayBuild(s, s.choice) then
    return say(p, "NO " .. def.name)
  end
  local problem = siteProblem(gx, gz)
  if problem then
    return say(p, problem)
  end
  if buildsLeft(p) <= 0 then
    return say(p, "NO BUILDS LEFT")
  end
  if s.gold < def[1].cost then
    return say(p, "NO GOLD")
  end
  local pickup = table.remove(spares(s, s.choice))
  if pickup then
    game.move_pickup(pickup, gx, 12, gz)
  elseif game.spawn_pickup(def.look, gx, 12, gz, 30000) then
    pickup = game.pickup_count() - 1
    G.builds = G.builds - 1
    s.built = s.built + 1
  else
    return say(p, "NO BUILDS LEFT")
  end
  s.gold = s.gold - def[1].cost
  towers[#towers + 1] = {kind = s.choice, level = 1, x = gx, z = gz, owner = p, ready = 0, pickup = pickup}
  effect("flash", gx, gz)
  sound(p, "pickup")
end

local function upgrade(p, t)
  local s = players[p]
  local def = TOWERS[t.kind]
  -- A tower whose owner left the game is anyone's.
  if t.owner ~= p and game.has_player(t.owner) then
    return say(p, "NOT YOURS")
  end
  if t.level >= 3 then
    return say(p, "TOP LEVEL")
  end
  if def.element > 0 and s.levels[def.element] <= t.level then
    return say(p, "NO " .. def.name .. " " .. (t.level + 1))
  end
  local cost = def[t.level + 1].cost
  if s.gold < cost then
    return say(p, "NO GOLD")
  end
  s.gold = s.gold - cost
  t.level = t.level + 1
  effect("sparkles", t.x, t.z)
  sound(p, "good")
end

local function sell(p, t)
  -- A tower whose owner left the game is anyone's.
  if t.owner ~= p and game.has_player(t.owner) then
    return say(p, "NOT YOURS")
  end
  for i, other in ipairs(towers) do
    if other == t then
      table.remove(towers, i)
      break
    end
  end
  if game.move_pickup and game.move_pickup(t.pickup, PEN, 5, -PEN) then
    local free = spares(players[p], t.kind)
    free[#free + 1] = t.pickup
  else
    game.remove_pickup(t.pickup)
  end
  sound(p, "select")
  players[p].gold = players[p].gold + spent(t) * SELL // 100
end

---- Creeps

local function multiplier(towerElement, creepElement)
  if towerElement == 0 or creepElement == 0 then
    return 1
  end
  if towerElement % 4 + 1 == creepElement then
    return STRONG
  end
  if creepElement % 4 + 1 == towerElement then
    return WEAK
  end
  return 1
end

-- Gives a player gold. A part of a coin waits for the rest.
local function earn(p, gold)
  local s = players[p]
  s.part = s.part + gold
  local whole = int(s.part + 0.0001)
  s.gold = s.gold + whole
  s.part = s.part - whole
end

-- Half of the gold goes to the owner, and the other half to all players in equal shares. When the owner has left, the
-- players who are here share it all.
local function pay(owner, gold)
  if game.has_player(owner) and players[owner] then
    gold = gold / 2
    earn(owner, gold)
  end
  local n = playerCount()
  for p = 0, 15 do
    if game.has_player(p) and players[p] then
      earn(p, gold / n)
    end
  end
end

local function removeCreep(c)
  for i, other in ipairs(creeps) do
    if other == c then
      table.remove(creeps, i)
      break
    end
  end
  toPen(c.slot)
  G.alive = G.alive - 1
end

local function killed(c, owner)
  if c.boss then
    effect("explosion", c.x, c.z)
    sound(-1, "good")
  else
    effect("sparkles", c.x, c.z)
    local s = players[owner]
    if s and game.frame() >= s.noiseAt then
      s.noiseAt = game.frame() + NOISE_GAP
      sound(owner, "garib")
    end
  end
  removeCreep(c)
end

-- Takes health from a creep for a tower's owner. Armor takes a part off each hit. The hit pays its share of the bounty.
-- Health that a creep mended pays nothing again.
local function hit(c, damage, element, owner)
  if c.health <= 0 then
    return
  end
  damage = damage * multiplier(element, c.element)
  if c.armor > 0 then
    damage = math.max(damage - c.armor, damage * ARMOR_LEAST)
  end
  c.health = c.health - damage
  c.hitAt = game.frame()
  c.hop = c.hitAt + 2
  if not topView() and c.hitAt >= c.sparkAt then
    c.sparkAt = c.hitAt + SPARK_GAP
    effect("flash", c.x, c.z)
  end
  if c.health < c.low then
    local low = math.max(c.health, 0)
    pay(owner, c.bounty * (c.low - low) / c.max)
    c.low = low
  end
  if c.health <= 0 then
    killed(c, owner)
  end
end

-- The creep a tower shoots: the one that is farthest along in its range, or the one with the most health.
local function target(t, range, strongest)
  local best, bestScore = nil, -1
  local r2 = range * range
  for _, c in ipairs(creeps) do
    if (c.x - t.x) ^ 2 + (c.z - t.z) ^ 2 <= r2 then
      local score = strongest and c.health or c.d + c.laps * 100000
      if score > bestScore then
        best, bestScore = c, score
      end
    end
  end
  return best
end

local function addShot(from, to, element, reach)
  shots[#shots + 1] = {x = from.x, z = from.z, tx = to.x, tz = to.z, at = game.frame(), reach = reach,
                       color = element > 0 and COLORS[element] or PLAIN, factor = multiplier(element, to.element)}
end

local function shoot(t)
  local def = TOWERS[t.kind]
  local row = def[t.level]
  local c = target(t, row.range, def.strongest)
  if not c then
    return
  end
  t.ready = game.frame() + row.wait
  local e, owner = def.element, t.owner
  addShot(t, c, e, def.splash and row.reach)
  if def.splash then
    local x, z, r2 = c.x, c.z, row.reach * row.reach
    for i = #creeps, 1, -1 do
      local other = creeps[i]
      if (other.x - x) ^ 2 + (other.z - z) ^ 2 <= r2 then
        hit(other, row.damage, e, owner)
      end
    end
  elseif def.chain then
    local done = {[c] = true}
    local from = c
    hit(c, row.damage, e, owner)
    for _ = 1, row.jumps do
      local nextOne, bestD = nil, row.reach * row.reach
      for _, other in ipairs(creeps) do
        if not done[other] then
          local d = (other.x - from.x) ^ 2 + (other.z - from.z) ^ 2
          if d <= bestD then
            nextOne, bestD = other, d
          end
        end
      end
      if not nextOne then
        break
      end
      done[nextOne] = true
      if FULL then
        addShot(from, nextOne, e)
      end
      from = nextOne
      hit(nextOne, row.damage, e, owner)
    end
  else
    if def.slow and row.percent >= c.slow then
      c.slow = row.percent
      c.slowUntil = game.frame() + row.frames
    end
    if def.burn and row.tick >= c.burn then
      c.burn = row.tick
      c.burnUntil = game.frame() + row.frames
      c.burnOwner = owner
    end
    hit(c, row.damage, e, owner)
  end
end

-- The rush of a wave ends when a tower reaches a creep, and at the latest in the middle of the path.
local function endRush()
  local c = creeps[1]
  if c and c.d * 2 > (c.flies and G.flight or G.length) then
    G.rush = false
    return
  end
  for i = 1, #towers do
    local t = towers[i]
    if target(t, TOWERS[t.kind][t.level].range) then
      G.rush = false
      return
    end
  end
end

-- The health of one creep of wave w, before the kind's share.
local function waveHealth(w)
  local difficulty = ({0.7, 1, 1.35, 1.8})[optDifficulty() + 1]
  local late = math.max(0, w - #WAVES)
  return BASE_HEALTH * GROWTH ^ (w - late - 1) * LATE_GROWTH ^ late * difficulty * G.strength
end

local function spawnCreep()
  local row = waveRow(G.wave)
  local kind = KINDS[row[1]]
  local n = kind.count - G.toSpawn
  local slot = freeSlot(kind.look[n % #kind.look + 1])
  if not slot then
    return false
  end
  local health = waveHealth(G.wave) * kind.health
  local c = {slot = slot, d = 0, laps = 0, health = health, max = health, low = health, element = row[2],
             speed = kind.speed, flies = kind.flies, boss = kind.boss, mends = row[3],
             armor = kind.armor and 2 + G.wave // 2 or 0, bounty = (60 + 13 * G.wave) * G.scale / kind.count,
             slow = 0, slowUntil = 0, burn = 0, burnUntil = 0, hop = 0, hitAt = 0, sparkAt = 0, x = 0, z = 0}
  c.x, c.z = along(0, c.flies)
  slot.creep = c
  slot.hx, slot.hz = nil, nil
  creeps[#creeps + 1] = c
  G.alive = G.alive + 1
  G.toSpawn = G.toSpawn - 1
  return true
end

local function moveCreeps()
  local f = game.frame()
  for i = #creeps, 1, -1 do
    local c = creeps[i]
    local speed = c.speed
    if c.slowUntil > f then
      speed = speed * (100 - c.slow) / 100
    else
      c.slow = 0
    end
    if G.rush then
      speed = speed * RUSH
    end
    if c.burnUntil > f then
      if f % 10 == 0 then
        hit(c, c.burn, 2, c.burnOwner)
      end
    else
      c.burn = 0
    end
    if c.health > 0 then
      if c.mends and f % 20 == 0 and f >= c.hitAt + MEND_WAIT and c.health < c.max then
        c.health = c.health + c.max * 0.02
        if c.health > c.max then c.health = c.max end
      end
      c.d = c.d + speed
      local length = c.flies and G.flight or G.length
      if c.d >= length then
        -- It reached the end: a life is gone, and it walks again.
        -- The flight is short, so a flyer follows the path from its second round on.
        c.d = c.d - length
        c.laps = c.laps + 1
        c.flies = false
        G.lives = G.lives - (c.boss and 5 or 1)
        G.leakAt = f
        effect("burst", c.x, c.z)
        sound(-1, "bad")
        c.slot.hx, c.slot.hz = nil, nil
      end
      c.x, c.z = along(c.d, c.flies)
      pin(c.slot, c.x, c.hop > f and 11 or 5, c.z)
    end
  end
end

---- Scouts: in a build time, a few of the next wave's enemies show its path. No tower shoots them.

local function sendScouts()
  local kind = KINDS[waveRow(G.wave + 1)[1]]
  for i = 1, 3 do
    local slot = freeSlot(kind.look[1])
    if slot then
      slot.scout = {d = -(i - 1) * 90, flies = kind.flies}
      slot.hx, slot.hz = nil, nil
      scouts[#scouts + 1] = slot
    end
  end
end

local function moveScouts()
  for _, slot in ipairs(scouts) do
    local s = slot.scout
    local length = s.flies and G.flight or G.length
    s.d = s.d + 3.5
    if s.d >= length then
      s.d = s.d - length
      slot.hx, slot.hz = nil, nil
    end
    if s.d >= 0 then
      local x, z = along(s.d, s.flies)
      pin(slot, x, 5, z)
    end
  end
end

local function endScouts()
  for _, slot in ipairs(scouts) do
    toPen(slot)
  end
  scouts = {}
end

---- The game's course

-- Marks the path's corners. A part of the path that the picture can't show as a lane (drawLane) has marks between
-- its corners too.
local function markPath()
  for i, b in ipairs(G.path) do
    local a = G.path[i - 1]
    if a and not (topView() and (a.x == b.x or a.z == b.z)) then
      local n = int((b.d - a.d) / MARK_GAP + 0.5)
      for k = 1, n - 1 do
        game.spawn_pickup(MARK_LOOK, a.x + (b.x - a.x) * k / n, 12, a.z + (b.z - a.z) * k / n, 30000)
      end
    end
    game.spawn_pickup(MARK_LOOK, b.x, 12, b.z, 30000)
  end
end

local function setup()
  G.path, G.length = makePath(MAPS[optMap() + 1])
  local a, b = G.path[1], G.path[#G.path]
  G.flight = ((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) ^ 0.5
  markPath()
  G.builds = PICKUPS - game.pickup_count()
  G.allBuilds = G.builds
  makePool()
  G.lives = optLives()
  G.waves = optWaves()
  G.phase = "build"
  G.timer = game.frame() + FIRST_BUILD
  G.interestAt = game.frame() + FIRST_BUILD + INTEREST_TIME
  game.no_hurt(true)
  -- From above, the names cover the towers and the lanes.
  game.hide_names(topView())
  game.keep_ball(true)
  game.ball_forms(0)
  game.input("no_z")
  game.checkpoints(false)
  game.pause_row("checkpoint", false)
  game.legend(1, "[R] NEXT")
  game.legend(2, "[Z] BUILD  UP  PICK")
  game.legend(3, "HOLD [Z] SELL")
  for p = 0, 15 do
    if game.has_player(p) then
      players[p] = nil
      addPlayer(p)
    end
  end
  sendScouts()
end

local function startWave()
  endScouts()
  G.wave = G.wave + 1
  G.phase = "wave"
  local n = playerCount()
  G.scale = 1 + 0.75 * (n - 1)
  G.strength = 1 + TEAM_HEALTH * (n - 1 - math.max(0, n - FULL_TEAM) / 2)
  local kind = KINDS[waveRow(G.wave)[1]]
  G.toSpawn = kind.count
  G.nextSpawn = game.frame()
  G.rush = true
  G.total = waveHealth(G.wave) * kind.health * kind.count
  sound(-1, "start")
end

local function endGame(won)
  G.phase = won and "won" or "lost"
  G.timer = game.frame() + OVER_TIME
  for i = #creeps, 1, -1 do
    removeCreep(creeps[i])
  end
  endScouts()
  sound(-1, won and "life" or "boom")
  game.add_session(won and 0 or 1, 1)
end

local function waveCleared()
  local bonus = 20 + 4 * G.wave
  local boss = KINDS[waveRow(G.wave)[1]].boss
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) then
      s.gold = s.gold + bonus
      if boss and G.wave < G.waves then
        s.picks = s.picks + 1
        s.pickAt = game.frame() + PICK_WAIT
      end
    end
  end
  if G.wave >= G.waves then
    return endGame(true)
  end
  sound(-1, "checkpoint")
  G.phase = "build"
  G.buildAt = game.frame()
  G.timer = G.buildAt + optBuildTime()
  sendScouts()
end

-- A build time gets short once no player has a pick left and each one has no gold for a tower or is idle. Before the
-- first wave nobody counts as idle.
local function shortenBuildTime()
  if G.timer - game.frame() <= BROKE_BUILD then
    return
  end
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) and (s.picks > 0 or s.gold >= CHEAPEST and
        (G.wave == 0 or game.frame() < math.max(s.activeAt, G.buildAt) + IDLE_TIME)) then
      return
    end
  end
  G.timer = game.frame() + BROKE_BUILD
end

local function interest()
  if optInterest() == 0 then
    return
  end
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) then
      local more = s.gold * INTEREST // 100
      if more > 0 then
        s.gold = s.gold + more
        s.flash = game.frame() + 30
      end
    end
  end
end

-- The next game: the level starts again, through a change of the level's height by one hundredth. A new level
-- has all of its enemies and pick-ups to give again.
local function restart()
  local x, y, z = game.scale()
  game.set_scale(x, y % 2 == 0 and y + 1 or y - 1, z)
end

---- The players' buttons

local Z, R = 0x2000, 0x0010

local function buttons(p)
  local s = players[p]
  local now = game.buttons(p) or 0
  local pressed = now & ~s.last
  local released = s.last & ~now
  s.last = now
  local x, _, z = game.pos(p)
  if now ~= 0 or not s.x or (x - s.x) ^ 2 + (z - s.z) ^ 2 > 10 * 10 then
    s.x, s.z, s.activeAt = x, z, game.frame()
  end
  if G.phase == "won" or G.phase == "lost" or G.phase == "wait" then
    return
  end
  if s.picks > 0 then
    if game.frame() < s.pickAt then
      s.held = -1
      return
    end
    if s.levels[s.pick] >= 3 then
      nextPick(s)
    end
    if pressed & R ~= 0 then
      nextPick(s)
    elseif pressed & Z ~= 0 then
      s.levels[s.pick] = s.levels[s.pick] + 1
      s.picks = s.picks - 1
      s.held = -1
    end
    return
  end
  if pressed & R ~= 0 then
    nextChoice(s)
  end
  local t = towerAt(x, z, NEAR)
  if now & Z ~= 0 then
    if s.held >= 0 then
      s.held = s.held + 1
      if t and s.held == HOLD then
        sell(p, t)
        s.held = -1
      end
    end
  else
    if released & Z ~= 0 and s.held > 0 then
      if t then
        upgrade(p, t)
      else
        build(p, x, z)
      end
    end
    s.held = 0
  end
end

---- The enemies stand still while a glove or a ball is near a creep: then no glove can hit one.

local function guard()
  local near = false
  local s2 = SAFE * SAFE
  for p = 0, 15 do
    if game.has_player(p) then
      local x, _, z = game.pos(p)
      local bx, _, bz = game.ball_pos(p)
      for _, slot in ipairs(pool) do
        local c = slot.creep
        local sx, sz
        if c then
          sx, sz = c.x, c.z
        elseif slot.scout and slot.scout.d >= 0 then
          sx, sz = along(slot.scout.d, slot.scout.flies)
        end
        if sx and ((sx - x) ^ 2 + (sz - z) ^ 2 < s2 or (bx and (sx - bx) ^ 2 + (sz - bz) ^ 2 < s2)) then
          near = true
          break
        end
      end
    end
    if near then
      break
    end
  end
  local speed = near and "frozen" or "normal"
  if speed ~= G.speed then
    G.speed = speed
    game.enemy_speed(speed)
  end
end

---- The screen

local function waveText(w)
  local row = waveRow(w)
  local text = row[1]
  if row[2] > 0 then
    text = text .. " " .. ELEMENTS[row[2]]
  end
  if row[3] then
    text = text .. " MEND"
  end
  if KINDS[row[1]].armor then
    text = text .. " ARMOR"
  end
  return text
end

-- A box in the picture. A glove can fall far outside it.
local function box(p, x, y, w, h, color, alpha)
  if x >= 0 and x <= 320 and y >= 0 and y <= 240 then
    game.hud_box(p, x, y, w, h, color, alpha)
  end
end

-- The path as a lane in the picture. A lane has only parts along x or z.
local function drawLane()
  for i = 2, #G.path do
    local a, b = G.path[i - 1], G.path[i]
    local x, y = onScreen((a.x + b.x) / 2, (a.z + b.z) / 2)
    if a.z == b.z then
      box(-1, x, y, int((math.abs(b.x - a.x) + LANE) * SCALE), int(LANE * SCALE), LANE_COLOR, 90)
    elseif a.x == b.x then
      box(-1, x, y, int(LANE * SCALE), int((math.abs(b.z - a.z) - LANE) * SCALE), LANE_COLOR, 90)
    end
  end
end

-- The wave's health at the bottom of the screen.
local function drawWaveBar()
  local sum = 0
  for _, c in ipairs(creeps) do
    sum = sum + c.health
  end
  local row = waveRow(G.wave)
  sum = sum + G.toSpawn * waveHealth(G.wave) * KINDS[row[1]].health
  local w = math.max(2, math.min(120, int(120 * sum / G.total)))
  game.hud_box(-1, 160, 232, 124, 8, 0x000000, 200)
  if #creeps + G.toSpawn > 0 then
    game.hud_box(-1, 100 + w // 2, 232, w, 4, row[2] > 0 and COLORS[row[2]] or PLAIN, 255)
  end
end

-- A frame around a player's own glove. With many players or little room it is one see-through square.
local function drawFrame(p, x, z)
  local sx, sy = onScreen(x, z)
  if FULL and playerCount() <= 4 then
    box(p, sx, sy - 8, 17, 1, PLAIN, 255)
    box(p, sx, sy + 8, 17, 1, PLAIN, 255)
    box(p, sx - 8, sy, 1, 17, PLAIN, 255)
    box(p, sx + 8, sy, 1, 17, PLAIN, 255)
  else
    box(p, sx, sy, 17, 17, PLAIN, 120)
  end
end

-- Under each tower near a player's glove, a line as long as the tower's level: yellow under the player's own towers and
-- gray under the others.
local function drawLevels(p, x, z)
  local room = math.min(8, 32 // playerCount())
  for i = 1, #towers do
    local t = towers[i]
    if room > 0 and (t.x - x) ^ 2 + (t.z - z) ^ 2 < LEVELS_NEAR * LEVELS_NEAR then
      local sx, sy = onScreen(t.x, t.z)
      box(p, sx, sy + 5, t.level * 3 - 1, 2, t.owner == p and 0xFFD040 or 0xC0C0C0, 255)
      room = room - 1
    end
  end
end

-- What a player stands at: a tower's range, or the place of the next tower, in red where none can stand.
local function drawRanges()
  for p = 0, 15 do
    if players[p] and game.has_player(p) then
      local x, _, z = game.pos(p)
      local t = towerAt(x, z, NEAR)
      if t then
        local size = int(TOWERS[t.kind][t.level].range * SCALE * 2)
        local sx, sy = onScreen(t.x, t.z)
        box(p, sx, sy, size, size, PLAIN, 50)
      else
        local gx, gz = onGrid(x, z)
        local sx, sy = onScreen(gx, gz)
        local size = int(GRID * SCALE)
        box(p, sx, sy, size, size, siteProblem(gx, gz) and 0xFF4030 or 0x60FF60, 130)
      end
      drawFrame(p, x, z)
      if FULL then
        drawLevels(p, x, z)
      end
    end
  end
end

-- The health of the wounded creeps that are farthest along. It stands over the creep, and under it where the tower's
-- panel would cover it.
local function drawHealth()
  local wounded = {}
  for i, c in ipairs(creeps) do
    if c.health < c.max then
      wounded[#wounded + 1] = {c = c, i = i, d = c.d}
    end
  end
  table.sort(wounded, function(a, b)
    if a.d ~= b.d then
      return a.d > b.d
    end
    return a.i < b.i
  end)
  for k = 1, math.min(#wounded, HEALTH_BARS) do
    local c = wounded[k].c
    local full = c.boss and 24 or 12
    local w = math.max(1, int(full * c.health / c.max))
    local x, y = onScreen(c.x, c.z)
    box(-1, x, y > PANEL_FOOT + 9 and y - 7 or y + 8, w, 3, c.element > 0 and COLORS[c.element] or PLAIN, 255)
  end
end

-- Each shot flies from its tower to its creep. A BOMB's shot ends in a square of its reach. A shot of an element that
-- beats the creep's is large and ends in a flash. One of an element that the creep's beats is small and dim.
local function drawShots()
  local f = game.frame()
  local room = G.legend and SHOTS_LEGEND or SHOTS
  for i = #shots, 1, -1 do
    local shot = shots[i]
    local t = (f - shot.at + 1) / SHOT_TIME
    local strong = shot.factor > 1
    if t > ((shot.reach or strong) and 1.5 or 1) then
      table.remove(shots, i)
    elseif room <= 0 then
      shot.at = -1000
    elseif t > 1 then
      room = room - 1
      local x, y = onScreen(shot.tx, shot.tz)
      if shot.reach then
        local size = int(shot.reach * SCALE * 2)
        box(-1, x, y, size, size, 0xFF9020, 110)
      else
        box(-1, x, y, 12, 12, PLAIN, 200)
      end
    else
      room = room - 1
      local x, y = onScreen(shot.x + (shot.tx - shot.x) * t, shot.z + (shot.tz - shot.z) * t)
      local size = strong and 7 or shot.factor < 1 and 2 or 4
      box(-1, x, y, size, size, shot.color, shot.factor < 1 and 170 or 255)
    end
  end
end

-- The view TOP's lines above the tower's panel: the lives and the wave, and what walks or comes next.
local function drawTopLines(f)
  local count = "WON " .. game.session(0) .. "  LOST " .. game.session(1)
  local wave = "WAVE " .. G.wave .. "/" .. G.waves
  if G.phase == "won" or G.phase == "lost" then
    game.hud_text(-1, 160, 12, wave)
    game.hud_text(-1, 160, 26, count)
    return
  end
  if f < G.leakAt + LEAK_TIME then
    game.hud_text(-1, 160, 12, "LIVES " .. G.lives, 0xFF4030, 2)
  else
    game.hud_text(-1, 160, 12, "LIVES " .. G.lives .. "  " .. wave)
  end
  if G.phase == "wave" then
    game.hud_text(-1, 160, 26, waveText(G.wave) .. "  LEFT " .. G.alive + G.toSpawn)
  else
    game.hud_text(-1, 160, 26, "NEXT " .. waveText(G.wave + 1) .. "  IN " .. (G.timer - f) // 20 + 1)
    if G.wave == 0 and FULL then
      game.hud_text(-1, 160, 37, count)
    end
  end
end

-- The screens hold 96 boxes and texts in all (32 in an older game), so the ones that matter most come first. A box
-- that has no room is left out.
local function drawHud()
  local f = game.frame()
  local top = topView()
  game.hud_clear()
  if G.phase == "won" or G.phase == "lost" then
    game.hud_text(-1, 160, 120, G.phase == "won" and "VICTORY" or "DEFEAT",
                  G.phase == "won" and 0x60FF60 or 0xFF4030, 3)
  end
  if top then
    drawTopLines(f)
  elseif f < G.leakAt + LEAK_TIME and G.lives > 0 then
    game.hud_text(-1, 160, 30, "LIVES " .. G.lives, 0xFF4030, 2)
  end
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) then
      game.hud_text(p, 160, 220, "GOLD " .. s.gold .. "  BUILDS " .. buildsLeft(p),
                    s.flash > f and 0x60FF60 or 0xFFD040)
    end
  end
  if G.phase == "wave" and G.total > 0 then
    drawWaveBar()
  end
  if top then
    drawLane()
    local x, y = onScreen(G.path[#G.path].x, G.path[#G.path].z)
    local size = f < G.leakAt + LEAK_TIME and 20 or 12
    box(-1, x, y, size, size, END_COLOR, 220)
    drawRanges()
    if G.phase == "wave" then
      drawHealth()
    end
    drawShots()
  else
    shots = {}
  end
end

-- A player sees the legend in the first waves, and later while a pick waits.
local function showLegend()
  G.legend = false
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) then
      local show = G.phase ~= "won" and G.phase ~= "lost" and (G.wave < s.wave + LEGEND_WAVES or s.picks > 0)
      if show ~= s.legend then
        s.legend = show
        game.legend_show(p, show)
      end
      G.legend = G.legend or show
    end
  end
end

-- The score board of the views NORMAL and FAR.
local function drawBoard(f)
  -- Line 1 stays empty: the tower's panel covers it.
  game.board(2, "LIVES " .. (G.lives > 0 and G.lives or 0) .. "  WAVE " .. G.wave .. "/" .. G.waves)
  if G.phase == "build" then
    game.board(3, "NEXT " .. waveText(G.wave + 1))
    game.board(4, "IN " .. (G.timer - f) // 20 + 1)
  elseif G.phase == "wave" then
    game.board(3, waveText(G.wave))
    game.board(4, "LEFT " .. G.alive + G.toSpawn)
  end
  -- The game draws only about 180 characters of text in a frame, so the count of games shows between games.
  local count = "WON " .. game.session(0) .. "  LOST " .. game.session(1)
  if G.phase == "won" or G.phase == "lost" then
    game.board(3, count)
    game.board(4, "")
  end
  game.board(5, G.phase == "build" and G.wave == 0 and count or "")
end

local function draw()
  local f = game.frame()
  showLegend()
  if not topView() then
    drawBoard(f)
  end
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) then
      local top, bottom
      if s.picks > 0 and G.phase ~= "wait" then
        top = "PICK " .. ELEMENTS[s.pick] .. " " .. (s.levels[s.pick] + 1)
        bottom = ""
        for e = 1, 4 do
          bottom = bottom .. ELEMENTS[e] .. " " .. s.levels[e] .. "  "
        end
      else
        local def = TOWERS[s.choice]
        top = def.name .. "  COST " .. def[1].cost
        local x, _, z = game.pos(p)
        local t = towerAt(x, z, NEAR)
        if s.messageUntil > f then
          bottom = s.message
        elseif t then
          local tdef = TOWERS[t.kind]
          bottom = tdef.name .. " " .. t.level
          if t.owner == p then
            if t.level < 3 then
              bottom = bottom .. "  UP " .. tdef[t.level + 1].cost
            end
            bottom = bottom .. "  SELL " .. spent(t) * SELL // 100
          else
            bottom = bottom .. "  P" .. (t.owner + 1)
          end
        else
          bottom = ""
        end
      end
      game.show(p, top .. "\n" .. bottom, 12)
    end
  end
end

---- The computer's players (the Debug menu's Bots). A bot first picks an element of its own, and later others. It
-- builds its kinds of tower in a fixed order at the free places that cover the most of the path. Each bot takes
-- another of the best places. Once it has a few towers, it upgrades them.

local bots = {}

-- The places of the grid beside the path, and points along the path and the flight. They stay the same for a whole game.
local botCells, botPoints

local function botMap()
  botCells, botPoints = {}, {}
  for gx = -BOUNDS_X // GRID * GRID + GRID, BOUNDS_X - GRID, GRID do
    for gz = -BOUNDS_Z // GRID * GRID + GRID, BOUNDS_Z - GRID, GRID do
      local d2 = pathDistance2(gx, gz)
      if d2 >= PATH_CLEAR * PATH_CLEAR and d2 < 50 * 50 then
        botCells[#botCells + 1] = {x = gx, z = gz}
      end
    end
  end
  for d = 0, G.length, 40 do
    local x, z = along(d)
    botPoints[#botPoints + 1] = {x = x, z = z}
  end
  for d = 0, G.flight, 40 do
    local x, z = along(d, true)
    botPoints[#botPoints + 1] = {x = x, z = z}
  end
end

local function botPlace(p, range, skip)
  if not botCells then
    botMap()
  end
  local x, _, z = game.pos(p)
  local found, r2 = {}, range * range
  for _, cell in ipairs(botCells) do
    local gx, gz = cell.x, cell.z
    if not towerAt(gx, gz, TOWER_CLEAR) then
      local cover = 0
      for i = 1, #botPoints do
        local dx, dz = botPoints[i].x - gx, botPoints[i].z - gz
        if dx * dx + dz * dz < r2 then
          cover = cover + 1
        end
      end
      found[#found + 1] = {x = gx, z = gz, score = cover * 1000 - int(((gx - x) ^ 2 + (gz - z) ^ 2) ^ 0.5)}
    end
  end
  table.sort(found, function(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    end
    if a.x ~= b.x then
      return a.x < b.x
    end
    return a.z < b.z
  end)
  return found[math.min(p % 4 + 1 + skip, #found)]
end

-- The element a bot picks next: its own and the next one in the circle in turn, and then the third.
local BOT_PICKS = {0, 1, 0, 1, 2, 0, 1}
local function botPick(p, s)
  local n = s.levels[1] + s.levels[2] + s.levels[3] + s.levels[4]
  return (p + (BOT_PICKS[n + 1] or 2)) % 4 + 1
end

-- The kind of the tower a bot builds when it has n: two DARTs, and then its element, a BOMB, its second element and
-- a DART in turn. Without a picked element of its two it builds a DART.
local function botKind(p, s, n)
  local step = n % 4
  if n < 2 or step == 1 then
    return 1
  elseif step == 3 then
    return 2
  end
  local own = p % 4 + 1
  local e = step == 0 and own % 4 + 1 or own
  if s.levels[e] == 0 then
    e = own
  end
  return s.levels[e] > 0 and e + 2 or 1
end

local function botGoal(p, s, b)
  local own, cheap, cheapCost = 0, nil, 0
  for _, t in ipairs(towers) do
    if t.owner == p then
      own = own + 1
      local def = TOWERS[t.kind]
      if t.level < 3 and (def.element == 0 or s.levels[def.element] > t.level) then
        local cost = def[t.level + 1].cost
        if not cheap or cost < cheapCost then
          cheap, cheapCost = t, cost
        end
      end
    end
  end
  if cheap and (own >= 3 + G.wave // 2 or buildsLeft(p) == 0) then
    return s.gold >= cheapCost and {x = cheap.x, z = cheap.z, tower = cheap} or nil
  end
  if buildsLeft(p) > 0 then
    local kind = botKind(p, s, own)
    if s.choice ~= kind then
      b.turn = true
    elseif s.gold >= TOWERS[kind][1].cost then
      return botPlace(p, TOWERS[kind][1].range, b.skip or 0)
    end
  end
end

local function botFrame(f)
  for p = 0, 15 do
    local s = players[p]
    if s and game.has_player(p) and game.bot(p) then
      local b = bots[p] or {tap = 0}
      bots[p] = b
      local playing = G.phase == "build" or G.phase == "wave"
      if not playing then
        b.goal, b.tap = nil, 0
        game.press(p)
      elseif s.picks > 0 then
        game.press(p, (f + p) % 4 == 0 and (s.pick == botPick(p, s) and Z or R) or 0)
      elseif b.tap > 0 then
        -- Z held for two frames and let go: a build or an upgrade.
        b.tap = b.tap - 1
        game.press(p, b.tap > 0 and Z or 0)
        if b.tap == 0 then
          b.done, b.goal = b.goal, nil
        end
      else
        if b.goal and b.goal.tower == nil and towerAt(b.goal.x, b.goal.z, TOWER_CLEAR) then
          b.goal = nil
        end
        if b.goal and f > b.goal.last then
          b.done, b.goal = b.goal, nil
        end
        if not b.goal and (f + p * 7) % 20 == 0 then
          -- Where no tower came to stand, the next try is at another place.
          if b.done and not b.done.tower then
            b.skip = towerAt(b.done.x, b.done.z, 1) and 0 or (b.skip or 0) + 1
          end
          b.done = nil
          b.goal = botGoal(p, s, b)
          if b.goal then
            b.goal.last = f + 200
          end
        end
        local x, _, z = game.pos(p)
        local still = b.x and (b.x - x) ^ 2 + (b.z - z) ^ 2 < 1
        b.x, b.z = x, z
        local d = b.goal and ((b.goal.x - x) ^ 2 + (b.goal.z - z) ^ 2) ^ 0.5
        if b.turn then
          b.turn = nil
          game.press(p, R)
        elseif not b.goal or d < 8 and not still then
          game.press(p)
        elseif d < 8 then
          b.tap = 3
          game.press(p, Z)
        elseif d < 45 and optView() > 0 then
          -- Slower near the goal: a glove at full speed circles it.
          local k = math.max(28, d * 1.7) / d
          game.press(p, 0, int((b.goal.x - x) * k), int((z - b.goal.z) * k))
        elseif d < 45 and f % 3 == 0 then
          game.press(p)
        else
          game.walk(p, b.goal.x, b.goal.z)
        end
      end
    end
  end
end

---- The game's calls

function on_join(p)
  if on and G.phase ~= "wait" then
    addPlayer(p)
  end
end

-- No glove takes a pick-up here: they are the towers and the path's marks.
function before_pickup(p, kind)
  if game.level() == LEVEL then
    return false
  end
end

-- An enemy that the game lost can't come back. Its place in the pool is gone, and a new enemy takes it while the
-- level has room.
function on_enemy_death(k, p)
  if not on then
    return
  end
  for _, slot in ipairs(pool) do
    if slot.k == k and not slot.lost then
      slot.lost = true
      if slot.creep then
        local c = slot.creep
        for i, other in ipairs(creeps) do
          if other == c then
            table.remove(creeps, i)
            G.alive = G.alive - 1
            break
          end
        end
        slot.creep = nil
      end
      slot.scout = nil
      local x, y, z = penPlace(#pool + 1)
      local fresh = game.spawn_enemy(slot.look, x, y, z)
      if fresh then
        pool[#pool + 1] = {k = fresh, look = slot.look, i = #pool + 1}
      end
      return
    end
  end
end

function on_frame()
  if not on then
    return
  end
  local f = game.frame()
  if G.phase == "wait" then
    if f >= SETUP and game.has_player(0) or f >= SETUP + 200 then
      setup()
    end
    return
  end
  for p = 0, 15 do
    if game.has_player(p) then
      if not players[p] then
        addPlayer(p)
      end
      if topView() then
        game.camera(p, CAMERA_X, CAMERA_Y, CAMERA_Z + 1, CAMERA_X, 0, CAMERA_Z)
      elseif optView() == 1 then
        local x, _, z = game.pos(p)
        game.camera(p, x, FAR_UP, z + FAR_BACK, x, 0, z)
      else
        game.camera(p)
      end
      if players[p].placeUntil and f <= players[p].placeUntil then
        toHome(p)
      end
      buttons(p)
    end
  end
  botFrame(f)
  if G.phase == "build" then
    moveScouts()
    shortenBuildTime()
    if f >= G.timer then
      startWave()
    end
  elseif G.phase == "wave" then
    if G.toSpawn > 0 and f >= G.nextSpawn and spawnCreep() then
      G.nextSpawn = f + KINDS[waveRow(G.wave)[1]].gap // (G.rush and RUSH or 1)
    end
    if G.rush then
      endRush()
    end
    for _, t in ipairs(towers) do
      if f >= t.ready and #creeps > 0 then
        shoot(t)
      end
    end
    moveCreeps()
    if G.lives <= 0 then
      endGame(false)
    elseif G.toSpawn == 0 and G.alive == 0 then
      waveCleared()
    end
  elseif f >= G.timer then
    if f == G.timer or (f - G.timer) % 100 == 0 then
      restart()
    end
  end
  if (G.phase == "build" or G.phase == "wave") and f >= G.interestAt then
    G.interestAt = f + INTEREST_TIME
    interest()
  end
  guard()
  -- The glove's hearts, lives and garibs count for nothing here.
  if not G.view then
    G.view = true
    game.view("no_hud")
  end
  if f % 5 == 0 then
    draw()
  end
  drawHud()
end
