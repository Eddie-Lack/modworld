-- Cursed Gloves: a hidden-role game. A few gloves are secretly cursed. The others must find them out.
--
-- A round has three parts. In the ready time (ready_frames()) everyone walks free and nothing harms a glove. Then the
-- roles are dealt: one glove in every share (share()) is CURSED, one is the SEER when enough play (seer_from()), and
-- the rest are TRUE. Each player sees their own role alone. The cursed also see who the other cursed are. Everyone
-- sees who the seer is. Nothing harms a glove for the first SAFE_FRAMES. The round runs for the round time
-- (round_frames()), and each glove that goes out adds the time of out_frames(), up to half the round time in all.
-- The board's clock shows that time once the body is found or the rest has run down.
--
-- Any glove can harm any glove. A glove has 100 points. A slap takes 20, a slam's landing 40 from every glove near
-- it, and a thrown or slapped ball 30 to 70 by its form. A glove at 0 is out. A fall puts a glove out too.
-- A glove that is out leaves a body: a dark glove where it went out. Its player watches the gloves still in play.
-- A glove in play that stands at a body and presses L searches it. The first search tells everyone whose body it
-- is and which role it had. The searcher also sees how the glove went out and how long ago. The seer's search of a
-- fresh body sets a trace: the seer then sees how far the glove is that did it.
--
-- The cursed and the seer carry charms, and spend them in the pouch (L away from a body). The cursed get a charm
-- for every second true glove that goes out, and one for the seer. The seer gets one for each cursed glove out.
-- A cursed glove also gets KILL_POINTS back for each glove of the other side that it puts out. A round with one cursed
-- glove against LONE_FOES or more gives it a charm for every glove that goes out, and all its points back.
--
-- VANISH makes a cursed glove look like an object of the level, without a name tag. A slap ends it.
--
-- The cursed win when no true glove and no seer is left. The others win when no cursed glove is left, or when the
-- time runs out. After the round the board names every role, and the next round starts.
--
-- Trust: a glove that harms its own side loses trust, and a glove with less trust does less harm in the next
-- rounds. Rounds without such harm bring trust back. Trust lasts from level to level in the session's values 0 to 3.

-- The pause menu has no Checkpoint: it would take a glove out of a fight at once.
game.pause_row("checkpoint", false)
-- The round stays in this level.
game.lock_exit(true)

-- Times are in frames, 20 a second. Distances are in the game's units; a meter on the screen is 20 units.
local MIN_PLAYERS = 2
local END_FRAMES = 10 * 20        -- how long the board names the roles after a round
local SETTLE = 10                 -- frames a glove must be in the level before a round may deal roles
local SAFE_FRAMES = 10 * 20       -- nothing harms a glove for this long after the roles are dealt
local POINTS = 100                -- a glove's points
local METER = 20
local SLAP_REACH = 50             -- how far a slap reaches
local SLAP_HARM = 20
local SLAP_WAIT = 20              -- frames between two slaps that count
local SLAP_CLOSE = 18             -- a glove this near is hit on any side of the slapper
local TURN_SPEED = 1.5            -- a glove that moves this far in a frame faces the way it moves
local KILL_POINTS = 40            -- the points a cursed glove gets back for a glove it puts out
local LONE_FOES = 4               -- a cursed glove alone against this many gets more for each glove it puts out
local BOT_SIGHT = 150             -- a bot this near sees who puts a glove out
local BOT_HUNT = 200              -- frames it then goes for that glove
local BOT_TRACE = 160             -- frames a seer bot follows its trace
local BOT_FLEE = 100              -- frames a cursed bot walks away after it put a glove out
local HIT_FRAMES = 14             -- how long a hit's number shows
local SLAM_REACH = 75
local SLAM_HARM = 40
local SLAM_FRAMES = 60            -- a slam must land within this time
local BALL_REACH = 38             -- how near a ball must pass a glove to hit it
local BALL_LIVE = 60              -- frames a ball can hit after its throw or slap
local BALL_SPEED = 6              -- a ball slower than this in a frame hits nothing
local BALL_HARM = {[1] = 30, [2] = 55, [8] = 45, [64] = 70}  -- rubber, bowling, bearing, crystal
local BALL_HARM_OTHER = 30
local HAZARD_HARM = 34            -- for each point the level's own hurt would take
local PUSHED_FRAMES = 100         -- a fall this soon after a hit counts for the glove that hit
local BODY_REACH = 45             -- how near a glove must stand to search a body
local LINGER = 30                 -- frames the view stays on a glove that went out
local BOARD_BODIES = 4            -- the bodies the board lists: the game drops text past about 180 letters
local CARD_FRAMES = 6 * 20        -- how long a search's result shows
local BANNER_FRAMES = 5 * 20      -- how long a new role shows in large letters
local TRACE_FRESH = 2 * 60 * 20   -- a body older than this gives the seer no trace
local TRACE_FRAMES = 60 * 20      -- how long a trace lasts
local TRACE_EVERY = 40
local RADAR_EVERY = 15 * 20
local HEX_FUSE = 20 * 20          -- a hex bursts this long after it is laid
local HEX_WARN = 10 * 20          -- gloves near a hex see its count this long before
local HEX_SEEN = 160
local HEX_NEAR, HEX_FAR = 55, 115 -- a hex takes HEX_HARM_NEAR within HEX_NEAR and HEX_HARM_FAR within HEX_FAR
local HEX_HARM_NEAR, HEX_HARM_FAR = 100, 50
local UNHEX_REACH = 200
local WELL_REACH = 60
local WELL_POINTS = 150           -- the points a well gives before it runs dry
local WELL_EVERY = 4              -- frames between two points
local VANISH_FRAMES = 15 * 20
local FROG_FRAMES = 10 * 20
local FROG_REACH = 100
local ARMOR_PERCENT = 70          -- what a glove with armor takes of another glove's harm
local CHARMS_CURSED, CHARMS_SEER = 2, 1
local TRUST_MAX = 100
local TRUST_FLOOR = 40            -- the least percent of harm a glove with no trust does
local TRUST_ROUND = 3             -- trust back after each round
local TRUST_CLEAN = 5             -- more trust back after a round without harm to the own side
local TRUST_OUT = 15              -- trust lost for putting a glove of the own side out
local TRUST_PER_HARM = 5          -- one point of trust lost for this many points of harm to the own side

local L_BUTTON, A_BUTTON, B_BUTTON = 0x0020, 0x8000, 0x4000
local NEXT_BUTTON, PREV_BUTTON = 0x0100, 0x0200  -- D-Right, D-Left
local Z_BUTTON, R_BUTTON = 0x2000, 0x0010
local Z_HOLD = 10                 -- frames of Z held that search a body or open the pouch
local STICK_REST = 12             -- the stick counts as at rest below this
local zHeld = {}
local round = 0

local COLOR = {["true"] = 0x40E060, cursed = 0xFF4040, seer = 0x40A0FF}
local ROLE_NAME = {["true"] = "TRUE", cursed = "CURSED", seer = "SEER"}

-- The pouch of each role: an item's name and its cost in charms.
local POUCH = {
  cursed = {{"VENOM", 2}, {"HEX", 1}, {"VANISH", 1}, {"FROG", 1}, {"RADAR", 1}, {"ARMOR", 1}},
  seer = {{"WELL", 1}, {"UNHEX", 1}, {"RADAR", 1}, {"ARMOR", 1}},
}

-- Frames of the ready time: the option READY TIME, 20 seconds unless the host sets it. From the second round on it
-- is half as long.
local function ready_frames()
  return game.option(0, "READY TIME", 20, 10, 60, 5, "S") * (round > 1 and 10 or 20)
end

-- Frames of the round: the option ROUND TIME, 4 minutes unless the host sets it.
local function round_frames()
  return game.option(1, "ROUND TIME", 4, 2, 10, 1, "MIN") * 1200
end

-- Frames each glove that goes out adds to the round: the option TIME PER OUT, 30 seconds unless the host sets it.
local function out_frames()
  return game.option(2, "TIME PER OUT", 30, 0, 60, 10, "S") * 20
end

-- One glove in this many is cursed: the option ONE CURSED IN, 4 unless the host sets it.
local function share()
  return game.option(3, "ONE CURSED IN", 4, 3, 6, 1)
end

-- A round has a seer from this many players on: the option SEER FROM, 5 unless the host sets it.
local function seer_from()
  return game.option(4, "SEER FROM", 5, 3, 16, 1)
end

local phase = "wait"      -- "wait", "ready", "play" or "end"
local phaseFrom = 0       -- the frame the phase began
local extra = 0           -- frames that gloves going out added to this round
local extraOf = {}        -- the frames each glove that went out added
local extraTold = 0       -- the part of extra that the board's clock shows
local winner              -- "cursed" or "true", in "end"
local here = {}           -- the players in this level
local joined = {}         -- the frame each player came in
local restart = {}        -- true for a player who must go back to the level's start
local role = {}           -- "true", "cursed" or "seer": the players of this round
local alive = {}          -- true while a player of this round is in play
local points = {}
local outAt = {}          -- the frame a glove went out
local cause = {}          -- how it went out, as the search shows it
local doer = {}           -- the player who put it out, or nothing
local body = {}           -- 1: the glove must first come back from its fall; 2: it is placed; 3: the body lies
local found = {}          -- true once a body was searched
local seen = {}           -- seen[p][b] is true once player p has searched body b
local foundList = {}      -- the bodies in the order they were found
local seer                -- the round's seer, or nothing
local lone = false        -- true in a round with one cursed glove against LONE_FOES or more
local truesOut = 0        -- the true gloves out so far, for the charms of the cursed
local charms = {}
local venom = {}          -- true while the next slap puts its glove out
local armor = {}
local radar = {}          -- true for a player with the radar
local radarShown = {}     -- the meters the radar showed last
local vanished = {}       -- the frame a glove's VANISH ends
local closing = {}        -- true for a player who closed the pouch and still holds the button
local outList = {}        -- the gloves that went out, in order
local hits = {}           -- a number on a player's screen: {the text, the color, the last frame}
local trace = {}          -- {the glove a seer's trace follows, its last frame, the meters shown last}
local pouch = {}          -- the item a player looks at in the open pouch
local watched = {}        -- the player an out player watches
local copied = {}         -- true once a body's dark copy is there
local nextViewAt = {}     -- the frame an out player's view moves on from a glove that just went out
local hexShown = {}       -- the count of the nearest hex on each player's screen
local legendOn = {}       -- true for a player who sees the legend
local legendKind          -- the rows the legend has now
local lastButtons = {}
local slapAt = {}         -- the frame of each player's last slap that counted
local facing = {}         -- the way each glove moved last: {x, z} of length 1
local stoodAt = {}        -- each glove's place in the frame before
local slamUntil = {}      -- the frame until which a player's slam may land
local ballUntil = {}      -- the frame until which a player's ball can hit
local ballWas = {}        -- each ball's place in the frame before
local safe, safeOld = {}, {}  -- each glove's last two places on the ground
local lastHit = {}        -- {the player who harmed this glove last, the frame, how, that player's hits in a row}
local hazard = {}         -- points the level's own hurts took since the last frame (set in the hook)
local trust = {}          -- each player's trust, 0 to 100
local trustLost = {}      -- trust lost in this round
local percent = {}        -- the percent of harm each glove does in this round, from its trust
local hexes = {}          -- {x, y, z, the frame it bursts, the player who laid it}
local wells = {}          -- {x, y, z, the points left}
local cards = {}          -- the result of a player's search: {the lines, the color, the last frame}
local banners = {}        -- a text in large letters: {the text, the color, the last frame}
-- What the bots have in mind: goal, the glove a bot goes for. item, what it opened its pouch for. flee, the frame until
-- which it walks away from the glove near it. way, its way round something: {the way x, z, its last frame, how many in
-- a row}. at, {its place, the frame it last moved away from there}. since, the last frame it had no goal or hit it.
-- rest, the frame until which it goes for nothing. foe, the glove that it saw put another out: {the glove, the last
-- frame it goes for it}.
local mind = {goal = {}, item = {}, flee = {}, way = {}, at = {}, since = {}, rest = {}, foe = {}}
local hudDirty = false
local boardDirty = true
local waitShown = -1000

local function clock(frames)
  local s = (frames + 19) // 20
  return (s // 60) .. ":" .. string.format("%02d", s % 60)
end

-- The name the screen has for a player: P and the number of the player list.
local function tag(p)
  return "P" .. (p + 1)
end

local function count_here()
  local n = 0
  for p = 0, 15 do
    if here[p] then n = n + 1 end
  end
  return n
end

-- The cursed are one side. The true gloves and the seer are the other.
local function side(p)
  return role[p] == "cursed" and 1 or 2
end

local function count_alive(s)
  local n = 0
  for p = 0, 15 do
    if alive[p] and side(p) == s then n = n + 1 end
  end
  return n
end

local function dist(ax, ay, az, bx, by, bz)
  local dx, dy, dz = ax - bx, ay - by, az - bz
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- How far two players' gloves are apart, or nothing.
local function apart(a, b)
  local ax, ay, az = game.pos(a)
  local bx, by, bz = game.pos(b)
  if not ax or not bx then return nil end
  return dist(ax, ay, az, bx, by, bz)
end

local function meters(d)
  return math.floor(d / METER)
end

-- The glove in play nearest to player p within reach, other than p. With foes, only gloves of the other side.
local function nearest(p, reach, foes)
  local best, bestD
  for q = 0, 15 do
    if q ~= p and alive[q] and not game.dying(q) and (not foes or side(q) ~= side(p)) then
      local d = apart(p, q)
      if d and (not reach or d <= reach) and (not bestD or d < bestD) then
        best, bestD = q, d
      end
    end
  end
  return best, bestD
end

-- Trust lasts from level to level: the session's values 0 to 3 hold a byte for each player, the trust that the
-- player lacks. A new session's values are 0: full trust.
local function trust_stored(p)
  return TRUST_MAX - ((game.session(p // 4) >> (8 * (p % 4))) & 0xFF)
end

-- The game takes 8 changes of the session's values in a frame: the players of one value share a change.
local function trust_store()
  for k = 0, 3 do
    local change = 0
    for p = 4 * k, 4 * k + 3 do
      if here[p] and role[p] then change = change + (trust_stored(p) - trust[p]) * (1 << (8 * (p % 4))) end
    end
    if change ~= 0 then game.add_session(k, change) end
  end
end

-- The three points the game draws follow the glove's own points.
local function show_health(p)
  game.set_health(p, math.max(1, math.min(3, (points[p] + 33) // 34)))
end

-- A sound for one player, or for everyone with -1, and a burst at a glove. Older games don't have these calls.
local function sound(p, kind)
  if game.sound then game.sound(p, kind) end
end

local function burst(p, kind)
  local x, y, z = game.pos(p)
  if x and game.effect then game.effect(kind, x, y + 10, z) end
end

-- A number on player p's screen for a moment.
local function hit_text(p, text, color)
  hits[p] = {text, color, game.frame() + HIT_FRAMES}
  hudDirty = true
end

-- VANISH: the glove looks like an object of the level and has no name tag. An older game can only hide every tag.
local function vanish(p, frames)
  if frames and not vanished[p] and not game.disguise(p, 0) then return false end
  if not frames and vanished[p] then game.disguise(p) end
  if game.hide_name and (frames or vanished[p]) then game.hide_name(p, frames ~= nil) end
  vanished[p] = frames and game.frame() + frames or nil
  if not game.hide_name then
    local any = false
    for q = 0, 15 do any = any or vanished[q] ~= nil end
    game.hide_names(any)
  end
  return true
end

local function legend_show(p, on)
  if (legendOn[p] or false) ~= on then
    legendOn[p] = on or nil
    game.legend_show(p, on)
  end
end

-- Everything this script set on a player goes back.
local function release(p)
  game.set_out(p, false)
  game.watch(p)
  game.clone(p)
  copied[p] = nil
  game.freeze(p, false)
  vanish(p)
  game.spell(p, "frog", 0)
  legend_show(p, false)
  pouch[p], closing[p] = nil, nil
  watched[p] = nil
  nextViewAt[p] = nil
end

-- The body's dark copy. The game hides the glove of a player who watches another.
local function copy_body(p)
  if body[p] == 3 and not copied[p] then
    copied[p] = true
    game.clone(p, p, 1)
  end
end

-- An out player watches the next glove in play after the one they watch now.
local function watch_next(p)
  nextViewAt[p] = nil
  copy_body(p)
  local from = watched[p] or p
  for i = 1, 16 do
    local q = (from + i) % 16
    if q ~= p and alive[q] then
      watched[p] = q
      game.watch(p, q)
      return
    end
  end
  watched[p] = nil
  game.watch(p)
end

-- True in the first part of a round, when nothing harms a glove.
local function safe_time()
  return game.frame() - phaseFrom < SAFE_FRAMES
end

local LEGENDS = {
  ready = {"HOLD [Z]  SEARCH/POUCH", " ", ""},
  pouch = {"[R]  PICK", "[A]  TAKE", "[B]  CLOSE"},
  out = {"[A]  NEXT VIEW", " ", ""},
}

-- The legend has one text for every screen. In the ready time all players see it. In play it is for the players at
-- their pouch, and with no pouch open for the players who are out. A row with a space keeps the text above the lives.
local function legend()
  local kind = phase == "ready" and "ready" or phase == "play" and "out" or nil
  if kind == "out" then
    for p = 0, 15 do
      if pouch[p] then kind = "pouch" end
    end
  end
  if kind and kind ~= legendKind then
    legendKind = kind
    for i = 1, 3 do game.legend(i, LEGENDS[kind][i]) end
  end
  for p = 0, 15 do
    if here[p] then
      legend_show(p, kind == "ready" or kind == "pouch" and pouch[p] ~= nil
        or kind == "out" and not alive[p] and watched[p] ~= nil)
    end
  end
end

local function board()
  boardDirty = false
  local f = game.frame()
  local n, out = 0, 0
  for p = 0, 15 do
    if role[p] then
      n = n + 1
      if found[p] then out = out + 1 end
    end
  end
  if phase == "ready" then
    game.board(1, "ROUND " .. round .. "   READY " .. clock(math.max(0, ready_frames() - (f - phaseFrom))))
    game.board(2, "")
    for i = 3, 8 do game.board(i, "") end
  elseif phase == "play" then
    -- The clock comes first: a wide row at the top of the screen covers the end of this line.
    game.board(1, clock(math.max(0, round_frames() + extraTold - (f - phaseFrom))) .. "   ROUND " .. round)
    game.board(2, (seer and here[seer] and ("SEER {" .. seer .. "}   ") or "") .. out .. "/" .. n .. " FOUND")
    -- The newest bodies found.
    local first = math.max(0, #foundList - BOARD_BODIES)
    for i = 1, 6 do
      local b = i <= BOARD_BODIES and foundList[first + i]
      game.board(i + 2, b and ("{" .. b .. "} " .. ROLE_NAME[role[b]]) or "")
    end
  elseif phase == "end" then
    game.board(1, "ROUND " .. round)
    -- Every role: the cursed three to a line, then the seer.
    local line, names, k = 2, "", 0
    for p = 0, 15 do
      if role[p] == "cursed" then
        names = names .. " {" .. p .. "}"
        k = k + 1
        if k % 3 == 0 and line <= 7 then
          game.board(line, "CURSED" .. names)
          line, names = line + 1, ""
        end
      end
    end
    if names ~= "" and line <= 7 then
      game.board(line, "CURSED" .. names)
      line = line + 1
    end
    if seer and line <= 8 then
      game.board(line, "SEER {" .. seer .. "}")
      line = line + 1
    end
    -- The last gloves out: who did it, how, and the glove.
    for i = math.max(1, #outList - math.min(BOARD_BODIES, 8 - line) + 1), #outList do
      local v = outList[i]
      game.board(line, (doer[v] and "{" .. doer[v] .. "}  " or "") .. cause[v] .. "  {" .. v .. "}")
      line = line + 1
    end
    for i = line, 8 do game.board(i, "") end
  else
    for i = 1, 8 do game.board(i, "") end
  end
end

-- The large texts, a near hex's count, a hit's number and the search results. They sit below the rows of game.show and
-- the board's first four lines, and after the round below the whole board. An older game holds 32 items for all
-- screens together, and this one 96.
local function hud()
  hudDirty = false
  game.hud_clear()
  local left = game.effect and 96 or 32
  local function text(...)
    if left > 0 then left = left - 1; game.hud_text(...) end
  end
  for p = 0, 15 do
    local b, h = banners[p], hits[p]
    if b and here[p] then
      text(p, 160, phase == "end" and 170 or 122, b[1], b[2], 2)
    elseif hexShown[p] and here[p] then
      text(p, 160, 122, "HEX " .. hexShown[p], COLOR.cursed, 2)
    end
    if h and here[p] then
      if left > 1 then left = left - 1; game.hud_box(p, 160, 97, math.max(54, 16 + 11 * #h[1]), 24, h[2], 220) end
      text(p, 160, 102, h[1], 0xFFFFFF, 2)
    end
  end
  for p = 0, 15 do
    local c = cards[p]
    if c and here[p] and left > #c[1] then
      left = left - 1
      game.hud_box(p, 160, 188, 132, 10 + 12 * #c[1], 0x000000, 230)
      for i = 1, #c[1] do
        text(p, 160, 186 - 6 * #c[1] + 12 * i, c[1][i], i == 1 and c[2] or 0xFFFFFF, 1)
      end
    end
  end
end

local function banner(p, text, color)
  banners[p] = {text, color, game.frame() + BANNER_FRAMES}
  hudDirty = true
end

local put_out

-- Player by harms glove v by an amount, or the level does with no player. how is the word a search shows.
local function harm(v, amount, by, how)
  if phase ~= "play" or not alive[v] or safe_time() then return end
  if by and by ~= v then
    amount = amount * (percent[by] or 100) // 100
    if armor[v] then amount = amount * ARMOR_PERCENT // 100 end
    if side(by) == side(v) then
      trustLost[by] = (trustLost[by] or 0) + amount
    end
    local h = lastHit[v]
    local row = h and h[1] == by and game.frame() - h[2] < 200 and h[4] + 1 or 1
    lastHit[v] = {by, game.frame(), how, row}
  end
  if amount <= 0 then return end
  points[v] = points[v] - amount
  hit_text(v, "-" .. amount, 0xC00000)
  sound(v, "bad")
  if by and by ~= v then
    if points[v] > 0 then burst(v, "burst") end
    sound(by, "tick")
  end
  if points[v] <= 0 then
    put_out(v, by, how)
  else
    show_health(v)
  end
end

-- True while player p's glove stands on the ground or on its ball on the ground. game.on_ground is false for a
-- glove on its ball.
local function standing(p)
  if game.on_ground(p) then return true end
  if not game.has_ball(p) then return false end
  local x, y, z = game.pos(p)
  local h = x and game.ground(x, y, z)
  return h ~= nil and y - h < 45
end

-- A push away from a place, for a glove that was hit.
local function knock(v, x, z, strength)
  local vx, vy, vz = game.pos(v)
  if not vx then return end
  local dx, dz = vx - x, vz - z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 1 then dx, dz, d = 1, 0, 1 end
  game.push(v, dx / d * strength, strength / 2, dz / d * strength)
end

-- The body lies where the glove stands now. A moment later its player watches the others.
local function lay_body(p)
  body[p] = 3
  nextViewAt[p] = game.frame() + LINGER
end

put_out = function(v, by, how)
  local f = game.frame()
  alive[v] = false
  points[v] = 0
  outAt[v] = f
  cause[v] = how
  doer[v] = by ~= v and by or nil
  venom[v] = nil
  trace[v] = nil
  outList[#outList + 1] = v
  if pouch[v] or closing[v] then
    pouch[v], closing[v] = nil, nil
    game.freeze(v, false)
  end
  vanish(v)
  game.spell(v, "frog", 0)
  game.set_out(v, true)
  burst(v, "stars")
  if by and alive[by] and role[by] == "cursed" and side(v) == 2 then
    local more = math.min(lone and POINTS or KILL_POINTS, POINTS - points[by])
    if more > 0 then
      points[by] = points[by] + more
      show_health(by)
      hit_text(by, "+" .. more, 0x008030)
    end
    sound(by, "good")
    mind.flee[by] = f + BOT_FLEE
  end
  extraOf[v] = math.max(0, math.min(out_frames(), round_frames() // 2 - extra))
  extra = extra + extraOf[v]
  if by and by ~= v and side(by) == side(v) then
    trustLost[by] = (trustLost[by] or 0) + TRUST_OUT * TRUST_PER_HARM
  end
  -- Charms: the cursed get one for every second true glove out, or for every one in a lone round, and the one who put
  -- the seer out gets one. The seer gets one for each cursed glove out.
  if role[v] == "cursed" then
    if seer and alive[seer] then charms[seer] = charms[seer] + 1 end
  else
    truesOut = truesOut + 1
    for q = 0, 15 do
      if alive[q] and role[q] == "cursed" and (lone or truesOut % 2 == 0 or (role[v] == "seer" and q == by)) then
        charms[q] = charms[q] + 1
      end
    end
  end
  if by and by ~= v and role[v] ~= "cursed" then
    for q = 0, 15 do
      if q ~= by and alive[q] and side(q) == 2 and (apart(q, v) or 1000) < BOT_SIGHT then
        mind.foe[q] = {by, f + BOT_HUNT}
      end
    end
  end
  -- A glove that fell comes back at its checkpoint first. Its body then lies at its last place on the ground.
  if game.dying(v) then
    body[v] = 1
  else
    lay_body(v)
  end
  -- Those who watched this glove watch another.
  for q = 0, 15 do
    if here[q] and watched[q] == v then nextViewAt[q] = f + LINGER end
  end
  boardDirty = true
end

-- The game has no call for the way a glove faces. The script takes the way the glove moved last.
local function turn(p)
  local x, _, z = game.pos(p)
  local was = stoodAt[p]
  stoodAt[p] = {x, z}
  if not was then return end
  local dx, dz = x - was[1], z - was[2]
  local d = math.sqrt(dx * dx + dz * dz)
  if d >= TURN_SPEED and d < 40 then facing[p] = {dx / d, dz / d} end
end

-- A slap by player p hits the nearest glove in reach on the side the slapper faces. A glove that touches the
-- slapper is hit on any side.
local function slap(p)
  local f = game.frame()
  if f - (slapAt[p] or -1000) < SLAP_WAIT then return end
  local x, y, z = game.pos(p)
  if not x then return end
  slapAt[p] = f
  if vanished[p] then vanish(p) end
  local v, best
  for q = 0, 15 do
    if q ~= p and alive[q] and not game.dying(q) then
      local qx, qy, qz = game.pos(q)
      local d = qx and dist(x, y, z, qx, qy, qz)
      local face = facing[p]
      if d and d <= SLAP_REACH and (not best or d < best)
          and (d <= SLAP_CLOSE or not face or (qx - x) * face[1] + (qz - z) * face[2] >= 0) then
        v, best = q, d
      end
    end
  end
  if not v then return end
  knock(v, x, z, 12)
  if venom[p] and not safe_time() then
    venom[p] = nil
    lastHit[v] = {p, f, "VENOM", 1}
    hit_text(v, "VENOM", 0xC00000)
    sound(v, "bad")
    put_out(v, p, "VENOM")
  else
    harm(v, SLAP_HARM, p, "SLAP")
  end
end

-- Player p's slam lands: every other glove near it is hit.
local function slam(p)
  local x, _, z = game.pos(p)
  for v = 0, 15 do
    if v ~= p and alive[v] and not game.dying(v) then
      local d = apart(p, v)
      if d and d <= SLAM_REACH then
        knock(v, x, z, 16)
        harm(v, SLAM_HARM, p, "SLAM")
      end
    end
  end
end

-- A thrown or slapped ball hits the first glove it passes, once.
local function ball_frame(p)
  local bx, by, bz = game.ball_pos(p)
  if not bx then return end
  local was = ballWas[p]
  ballWas[p] = {bx, by, bz}
  if not was or (ballUntil[p] or 0) < game.frame() or game.has_ball(p) then return end
  if dist(bx, by, bz, was[1], was[2], was[3]) < BALL_SPEED then return end
  for v = 0, 15 do
    if v ~= p and alive[v] and not game.dying(v) then
      local x, y, z = game.pos(v)
      if x and dist(bx, by, bz, x, y, z) <= BALL_REACH then
        ballUntil[p] = 0
        knock(v, was[1], was[3], 14)
        harm(v, BALL_HARM[game.ball_type(p) or 0] or BALL_HARM_OTHER, p, "BALL")
        return
      end
    end
  end
end

-- The nearest body within reach that player p has not searched yet, or nothing.
local function body_near(p)
  local best, bestD
  for b = 0, 15 do
    if b ~= p and body[b] == 3 and here[b] and not (seen[p] and seen[p][b]) then
      local d = apart(p, b)
      if d and d <= BODY_REACH and (not bestD or d < bestD) then
        best, bestD = b, d
      end
    end
  end
  return best
end

local function search(p, b)
  local f = game.frame()
  seen[p] = seen[p] or {}
  seen[p][b] = true
  if not found[b] then
    found[b] = true
    foundList[#foundList + 1] = b
    sound(-1, "checkpoint")
    extraTold = extraTold + (extraOf[b] or 0)
    boardDirty = true
  end
  local lines = {tag(b) .. "  " .. ROLE_NAME[role[b]], cause[b] .. "  " .. clock(f - outAt[b]) .. " AGO"}
  if role[p] == "seer" then
    local d = doer[b]
    if d and alive[d] and f - outAt[b] <= TRACE_FRESH then
      trace[p] = {d, f + TRACE_FRAMES, meters(apart(p, d) or 0)}
      lines[3] = "TRACE SET"
      if role[b] ~= "cursed" then mind.foe[p] = {d, f + BOT_TRACE} end
    else
      lines[3] = "NO TRACE"
    end
  end
  cards[p] = {lines, COLOR[role[b]], f + CARD_FRAMES}
  hudDirty = true
end

-- Player p takes an item from the pouch. Gives true when the item worked and its charms are spent.
local function take(p, name)
  local f = game.frame()
  local x, y, z = game.pos(p)
  if not x then return false end
  if name == "VENOM" then
    if venom[p] then return false end
    venom[p] = true
  elseif name == "HEX" then
    hexes[#hexes + 1] = {x, y, z, f + HEX_FUSE, p}
  elseif name == "VANISH" then
    return not vanished[p] and vanish(p, VANISH_FRAMES)
  elseif name == "FROG" then
    local v = nearest(p, FROG_REACH)
    return v ~= nil and game.spell(v, "frog", FROG_FRAMES)
  elseif name == "RADAR" then
    if radar[p] then return false end
    radar[p] = true
    local _, d = nearest(p, nil, true)
    radarShown[p] = d and meters(d) or nil
  elseif name == "ARMOR" then
    if armor[p] then return false end
    armor[p] = true
  elseif name == "WELL" then
    wells[#wells + 1] = {x, y, z, WELL_POINTS}
  elseif name == "UNHEX" then
    local kept, n = {}, 0
    for i = 1, #hexes do
      local h = hexes[i]
      if dist(x, y, z, h[1], h[2], h[3]) <= UNHEX_REACH then
        n = n + 1
      else
        kept[#kept + 1] = h
      end
    end
    hexes = kept
    return n > 0
  end
  return true
end

local function buttons(p)
  local b = game.buttons(p) or 0
  local pressed = b & ~(lastButtons[p] or 0)
  lastButtons[p] = b
  -- Z held with the stick at rest counts as L for a glove without its ball.
  local sx, sy = game.stick(p)
  sx, sy = sx or 0, sy or 0
  local rest = sx * sx + sy * sy < STICK_REST * STICK_REST
  local z = b & Z_BUTTON ~= 0 and rest and not game.has_ball(p) and (zHeld[p] or 0) + 1 or 0
  zHeld[p] = z
  if z == Z_HOLD then pressed = pressed | L_BUTTON end
  -- The press that closes the pouch doesn't reach the game: there it would slap, or open a tip's text.
  if closing[p] and b & (B_BUTTON | L_BUTTON) == 0 then
    closing[p] = nil
    game.freeze(p, false)
  end
  if phase ~= "play" then return end
  if not alive[p] then
    if pressed & A_BUTTON ~= 0 and (body[p] == 3 or not role[p]) then watch_next(p) end
    return
  end
  local items = POUCH[role[p]]
  if pouch[p] then
    if pressed & (L_BUTTON | B_BUTTON) ~= 0 then
      pouch[p], closing[p] = nil, true
    elseif pressed & (R_BUTTON | NEXT_BUTTON) ~= 0 then
      pouch[p] = pouch[p] % #items + 1
    elseif pressed & PREV_BUTTON ~= 0 then
      pouch[p] = (pouch[p] - 2) % #items + 1
    elseif pressed & A_BUTTON ~= 0 then
      local item = items[pouch[p]]
      if charms[p] >= item[2] and take(p, item[1]) then
        charms[p] = charms[p] - item[2]
        sound(p, "pickup")
      end
    end
  elseif pressed & B_BUTTON ~= 0 and not game.has_ball(p) and not game.dying(p) then
    -- The game tells of a slap only when the glove slaps its ball. A glove without its ball slaps with B.
    slap(p)
  elseif pressed & L_BUTTON ~= 0 and not game.dying(p) then
    local b = body_near(p)
    if b then
      search(p, b)
    elseif items then
      pouch[p], closing[p] = 1, nil
      game.freeze(p, true)
    end
  end
end

-- The hexes burst when their time is up. The wells give points to the gloves that stand at them.
local function things()
  local f = game.frame()
  local kept = {}
  for i = 1, #hexes do
    local h = hexes[i]
    if f >= h[4] then
      if game.effect then game.effect("explosion", h[1], h[2] + 10, h[3]) end
      for v = 0, 15 do
        if alive[v] and not game.dying(v) then
          local x, y, z = game.pos(v)
          local d = x and dist(x, y, z, h[1], h[2], h[3])
          if d and d <= HEX_FAR then
            knock(v, h[1], h[3], 20)
            harm(v, d <= HEX_NEAR and HEX_HARM_NEAR or HEX_HARM_FAR, h[5], "HEX")
          end
        end
      end
    else
      kept[#kept + 1] = h
      -- The gloves near a hex see where it is once its count shows.
      if game.effect and h[4] - f <= HEX_WARN and (h[4] - f) % 20 == 0 then
        game.effect("flash", h[1], h[2] + 10, h[3])
      end
    end
  end
  hexes = kept
  for i = 1, #wells do
    if game.effect and (f + i * 7) % 30 == 0 then
      game.effect("sparkles", wells[i][1], wells[i][2] + 10, wells[i][3])
    end
  end
  if f % WELL_EVERY == 0 then
    kept = {}
    for i = 1, #wells do
      local w = wells[i]
      for v = 0, 15 do
        if w[4] > 0 and alive[v] and points[v] < POINTS then
          local x, y, z = game.pos(v)
          if x and dist(x, y, z, w[1], w[2], w[3]) <= WELL_REACH then
            points[v] = points[v] + 1
            w[4] = w[4] - 1
            show_health(v)
          end
        end
      end
      if w[4] > 0 then kept[#kept + 1] = w end
    end
    wells = kept
  end
end

-- The count of the nearest hex that player p can see, in seconds, or nothing.
local function hex_count(p)
  local f = game.frame()
  local x, y, z = game.pos(p)
  local best
  for i = 1, #hexes do
    local h = hexes[i]
    if x and h[4] - f <= HEX_WARN and dist(x, y, z, h[1], h[2], h[3]) <= HEX_SEEN then
      local s = (h[4] - f + 19) // 20
      if not best or s < best then best = s end
    end
  end
  return best
end

-- The points left in the nearest well that player p stands at, or nothing.
local function well_left(p)
  local x, y, z = game.pos(p)
  local best, bestD
  for i = 1, #wells do
    local w = wells[i]
    local d = x and dist(x, y, z, w[1], w[2], w[3])
    if d and d <= WELL_REACH and (not bestD or d < bestD) then best, bestD = w[4], d end
  end
  return best
end

-- The two rows at each player's own screen: the role and the points, then what the player carries and what is
-- near. The game cuts a row after 40 letters. The trust shows in the ready time and after the round.
local function status(p)
  local f = game.frame()
  if phase == "wait" then return end
  if phase == "ready" then
    game.show(p, "READY  " .. POINTS .. " HP  TRUST " .. (trust[p] or TRUST_MAX), 10)
    return
  end
  if not role[p] then
    game.show(p, "NEXT ROUND" .. (watched[p] and ("\nVIEW " .. tag(watched[p])) or ""), 10)
    return
  end
  local name = ROLE_NAME[role[p]]
  if role[p] == "cursed" then
    -- The cursed see the other cursed.
    for q = 0, 15 do
      if q ~= p and role[q] == "cursed" then name = name .. " " .. tag(q) end
    end
  end
  if phase == "end" then
    game.show(p, name .. "  TRUST " .. trust[p], 10)
    return
  end
  if not alive[p] then
    game.show(p, "OUT  " .. name .. (watched[p] and ("\nVIEW " .. tag(watched[p])) or ""), 10)
    return
  end
  local row = name .. "  " .. points[p] .. " HP"
  local more
  if pouch[p] then
    local item = POUCH[role[p]][pouch[p]]
    more = item[1] .. "  COST " .. item[2] .. "  HAVE " .. charms[p]
  else
    more = ""
    local function add(text)
      more = more == "" and text or (more .. "  " .. text)
    end
    if safe_time() then add("SAFE " .. (SAFE_FRAMES - f + phaseFrom + 19) // 20) end
    local well = well_left(p)
    if well then add("WELL " .. well) end
    if vanished[p] then
      add("VANISH " .. (vanished[p] - f + 19) // 20)
    elseif POUCH[role[p]] then
      add("CHARMS " .. charms[p])
    end
    if venom[p] then add("VENOM") end
    if armor[p] then add("ARMOR") end
    if radar[p] and radarShown[p] then add("RADAR " .. radarShown[p] .. "M") end
    if trace[p] then add("TRACE " .. trace[p][3] .. "M") end
  end
  game.show(p, row .. "\n" .. more, 10)
end

local function clear_round()
  role, alive, points, outAt, cause, doer, body, found, seen = {}, {}, {}, {}, {}, {}, {}, {}, {}
  foundList, charms, venom, armor, radar, radarShown, trace = {}, {}, {}, {}, {}, {}, {}
  slapAt, slamUntil, ballUntil, lastHit, hazard, trustLost, percent = {}, {}, {}, {}, {}, {}, {}
  facing, stoodAt = {}, {}
  outList, hits = {}, {}
  extraOf, extraTold, hexShown, nextViewAt, copied = {}, 0, {}, {}, {}
  mind = {goal = {}, item = {}, flee = {}, way = {}, at = {}, since = {}, rest = {}, foe = {}}
  hexes, wells, cards, banners = {}, {}, {}, {}
  seer, winner, truesOut, extra = nil, nil, 0, 0
  hudDirty, boardDirty = true, true
end

local function to_wait()
  phase = "wait"
  clear_round()
  for p = 0, 15 do
    if here[p] then release(p) end
  end
end

-- The ready time: everyone is back in play at the level's start, and nothing harms a glove.
local function start_ready()
  round = round + 1
  phase = "ready"
  phaseFrom = game.frame()
  clear_round()
  for p = 0, 15 do
    if here[p] then
      release(p)
      restart[p] = true
      game.set_health(p, 3)
      -- A player's trust comes from the session once. After that this level's own count is the newer one.
      trust[p] = trust[p] or trust_stored(p)
    end
  end
end

-- The roles are dealt to the players who are in the level, in an order from the game's random numbers.
local function start_play()
  local list = {}
  for p = 0, 15 do
    if here[p] then list[#list + 1] = p end
  end
  for i = #list, 2, -1 do
    local j = game.random(i)
    list[i], list[j] = list[j], list[i]
  end
  local cursed = math.max(1, #list // share())
  lone = cursed == 1 and #list - cursed >= LONE_FOES
  for i = 1, #list do
    local p = list[i]
    if i <= cursed then
      role[p] = "cursed"
      charms[p] = CHARMS_CURSED
    elseif i == cursed + 1 and #list >= seer_from() then
      role[p] = "seer"
      charms[p] = CHARMS_SEER
      seer = p
    else
      role[p] = "true"
      charms[p] = 0
    end
    alive[p] = true
    points[p] = POINTS
    trustLost[p] = 0
    trust[p] = trust[p] or trust_stored(p)
    percent[p] = math.max(TRUST_FLOOR, trust[p])
    show_health(p)
    banner(p, ROLE_NAME[role[p]] .. " GLOVE", COLOR[role[p]])
  end
  sound(-1, "start")
  phase = "play"
  phaseFrom = game.frame()
  boardDirty = true
end

-- The round is over: every role shows, and each player's trust is counted and kept.
local function end_round(who)
  phase = "end"
  phaseFrom = game.frame()
  winner = who
  hexes, wells, cards, hexShown = {}, {}, {}, {}
  for p = 0, 15 do
    if here[p] then
      if pouch[p] or closing[p] then
        pouch[p], closing[p] = nil, nil
        game.freeze(p, false)
      end
      vanish(p)
      if role[p] then sound(p, (role[p] == "cursed") == (who == "cursed") and "life" or "boom") end
      if role[p] then
        local lost = ((trustLost[p] or 0) + TRUST_PER_HARM - 1) // TRUST_PER_HARM
        local t = trust[p] - lost + TRUST_ROUND + (lost == 0 and TRUST_CLEAN or 0)
        trust[p] = math.max(0, math.min(TRUST_MAX, t))
      end
      banners[p] = {who == "cursed" and "CURSED GLOVES WIN" or "TRUE GLOVES WIN", COLOR[who], phaseFrom + END_FRAMES}
    end
  end
  trust_store()
  hudDirty, boardDirty = true, true
end

-- The level's own hurts take points in place of the game's three. The script counts them at the next frame.
function before_hurt(p, n)
  if phase == "play" and alive[p] then
    hazard[p] = (hazard[p] or 0) + (n < 0 and POINTS or n * HAZARD_HARM)
  end
  return false
end

-- No glove dies the game's own death but by a fall, which the game doesn't ask about.
function before_death()
  return false
end

-- Nothing of this round names player p any more.
local function forget(p)
  role[p], alive[p], body[p], found[p], seen[p], charms[p], pouch[p] = nil, nil, nil, nil, nil, nil, nil
  local function without(list)
    local kept = {}
    for i = 1, #list do
      if list[i] ~= p then kept[#kept + 1] = list[i] end
    end
    return kept
  end
  foundList, outList = without(foundList), without(outList)
  for q = 0, 15 do
    if doer[q] == p then doer[q] = nil end
    if lastHit[q] and lastHit[q][1] == p then lastHit[q] = nil end
    if trace[q] and trace[q][1] == p then trace[q] = nil end
    if mind.foe[q] and mind.foe[q][1] == p then mind.foe[q] = nil end
    if mind.goal[q] == p then mind.goal[q] = nil end
  end
  for i = 1, #hexes do
    if hexes[i][5] == p then hexes[i][5] = nil end
  end
end

function on_start()
  -- The level's enemies go: the gloves are each other's danger.
  for k = 0, (game.enemy_count() or 0) - 1 do
    game.remove_enemy(k)
  end
  -- Mr Tip's box would cover a fight. An older game keeps it.
  if game.tips then game.tips(false) end
end

function on_join(p)
  here[p] = true
  joined[p] = game.frame()
  lastButtons[p] = 0
  if phase == "play" or phase == "end" then
    -- A player who comes in during a round watches it and plays from the next round on. The seat may be one that a
    -- player of this round left: that player's role and body are not the new player's.
    forget(p)
    game.set_out(p, true)
    watch_next(p)
  end
  boardDirty = true
end

function on_leave(p)
  here[p] = nil
  release(p)
  restart[p] = nil
  alive[p] = nil
  body[p] = nil
  cards[p] = nil
  banners[p] = nil
  hits[p] = nil
  trust[p] = nil
  if seer == p then seer = nil end
  for q = 0, 15 do
    if here[q] and watched[q] == p then watch_next(q) end
  end
  hudDirty, boardDirty = true, true
end

-- A fall puts a glove out. It counts for the glove that hit this one a moment before.
local function fall_out(p)
  local h = lastHit[p]
  if h and game.frame() - h[2] <= PUSHED_FRAMES then
    put_out(p, h[1], h[3])
  else
    put_out(p, nil, "FALL")
  end
  body[p] = 1
end

function on_death(p)
  if phase ~= "play" or not role[p] then return end
  if alive[p] then
    -- In the safe time a glove that falls comes back.
    if not safe_time() then fall_out(p) end
  elseif body[p] == 3 then
    -- A body that fell lies again at its last place on the ground.
    game.clone(p)
    copied[p] = nil
    body[p] = 1
  end
end

-- The computer's players (the Debug menu's Bots). A cursed bot goes for a glove of the other side that has no other
-- such glove near it, and for any glove when the round is BOT_PATIENCE old. Another bot goes for the glove that hit it
-- twice in a row, that it saw put a glove out, or that its trace follows, or walks to a body and searches it. A bot
-- without a goal wanders, and keeps its buttons still near other gloves and edges. A bot walks away from a hex that it
-- laid or sees the count of, and a cursed bot from a glove that it put out. A bot with charms opens its pouch for one
-- item when no glove is near. A bot that is out watches the next glove.
-- Their code sits in a function of its own: Lua allows 200 local names in one.
local bot_frame = (function()
local BOT_PATIENCE = 75 * 20
local BOT_ALONE = 220             -- a glove with no other glove this near is alone
local BOT_ANGRY = 2               -- a bot that is not cursed fights back after this many hits in a row
local BOT_CALM = 80               -- a fight is over when the last hit is this old
local BOT_POLITE = 110            -- a bot without a goal presses no button with a glove this near
local BOT_CHASE = 300             -- frames a bot goes for gloves and bodies that it doesn't reach
local BOT_REST = 160              -- frames it then wanders
local BOT_DROP = 120              -- ground this far below a bot is an edge
local BOT_HEX = 150               -- a bot keeps this far from a hex
local BOT_CLEAR = 160             -- after the safe time, a bot opens its pouch with no glove this near
local BOT_STUCK = 30              -- a bot that stays in place this long goes round, or presses A when it has no goal

-- The nearest glove of the other side for a cursed bot, or nothing.
local function bot_prey(p)
  local at, foes = {}, {}
  for q = 0, 15 do
    if alive[q] and side(q) == 2 and not game.dying(q) then
      local x, y, z = game.pos(q)
      if x then
        foes[#foes + 1] = q
        at[q] = {x, y, z}
      end
    end
  end
  local x, y, z = game.pos(p)
  if not x then return nil end
  local any = #foes <= 2 or game.frame() - phaseFrom >= BOT_PATIENCE
  local best, bestD
  for i = 1, #foes do
    local v = at[foes[i]]
    local d = dist(x, y, z, v[1], v[2], v[3])
    if not bestD or d < bestD then
      local alone = true
      for k = 1, any and 0 or #foes do
        local w = at[foes[k]]
        if k ~= i and dist(v[1], v[2], v[3], w[1], w[2], w[3]) < BOT_ALONE then alone = false end
      end
      if alone then best, bestD = foes[i], d end
    end
  end
  return best
end

-- The item of the pouch that a bot buys now: one it can pay and use, by chance.
local function bot_choice(p)
  local items, can = POUCH[role[p]], {}
  for i = 1, #items do
    local name = items[i][1]
    local use = not (name == "VENOM" and venom[p] or name == "RADAR" and radar[p] or name == "ARMOR" and armor[p]
      or name == "FROG" or name == "UNHEX" and #hexes == 0 or name == "WELL" and points[p] > 60)
    if use and charms[p] >= items[i][2] then can[#can + 1] = i end
    -- VENOM two times in three when it can pay for it.
    if use and name == "VENOM" and charms[p] >= items[i][2] and game.random(3) > 1 then return i end
  end
  return #can > 0 and can[game.random(#can)] or nil
end

-- True when bot p has not moved for a while.
local function bot_stuck(p)
  local f = game.frame()
  local x, y, z = game.pos(p)
  local at = mind.at[p]
  if not x then return false end
  if not at or dist(x, y, z, at[1], at[2], at[3]) > 8 then
    mind.at[p] = {x, y, z, f}
    return false
  end
  return f - at[4] >= BOT_STUCK
end

-- The place bot p walks away from, or nothing: a hex, or the glove near it after it put one out.
local function bot_fear(p, f, x, y, z)
  for i = 1, #hexes do
    local h = hexes[i]
    if (h[5] == p or h[4] - f <= HEX_WARN) and dist(x, y, z, h[1], h[2], h[3]) < BOT_HEX then return h[1], h[3] end
  end
  if f < (mind.flee[p] or 0) then
    local q = nearest(p, BOT_ALONE)
    if q then
      local qx, _, qz = game.pos(q)
      return qx, qz
    end
  end
end

-- True when the ground goes on from a place in the direction dx, dz of length 1.
local function bot_ground(x, y, z, dx, dz)
  for d = 40, 100, 60 do
    local h = game.ground(x + dx * d, y + 30, z + dz * d)
    if not h or h < y - BOT_DROP then return false end
  end
  return true
end

-- Bot p goes toward a place, but turns aside at an edge, and stays where every way leads over one.
local function bot_go(p, x, z, press)
  local px, py, pz = game.pos(p)
  local dx, dz = x - px, z - pz
  local d = math.sqrt(dx * dx + dz * dz)
  if d > 1 and standing(p) then
    dx, dz = dx / d, dz / d
    for i = 0, 7 do
      -- The straight way, then ways that turn more and more, to one side and the other.
      local a = (i + 1) // 2 * 0.75 * (i % 2 == p % 2 and 1 or -1)
      local c, n = math.cos(a), math.sin(a)
      local wx, wz = dx * c - dz * n, dx * n + dz * c
      if bot_ground(px, py, pz, wx, wz) then
        if i > 0 then x, z = px + wx * 200, pz + wz * 200 end
        game.walk(p, x, z, press)
        return
      end
    end
    game.press(p, 0)
    return
  end
  game.walk(p, x, z, press)
end

-- Bot p walks toward a place. When something holds it up, it goes to one side for a while, longer each time.
local function bot_walk(p, x, z, press)
  local f = game.frame()
  local px, _, pz = game.pos(p)
  local way = mind.way[p]
  if way and f < way[3] then
    bot_go(p, px + way[1], pz + way[2], (f + p) % 4 == 0 and A_BUTTON or 0)
    return
  end
  if bot_stuck(p) then
    local n = way and f - way[3] < 100 and math.min(way[4] + 1, 4) or 1
    local a = (game.random(2) * 2 - 3) * (1 + game.random(8) / 8)
    local dx, dz = x - px, z - pz
    mind.way[p] = {dx * math.cos(a) - dz * math.sin(a), dx * math.sin(a) + dz * math.cos(a), f + 20 * n, n}
    mind.at[p] = nil
  end
  bot_go(p, x, z, press)
end

local function bot_play(p)
  local f = game.frame()
  local px, py, pz = game.pos(p)
  if not px then return end
  local tap = (f + p) % 4 == 0
  if pouch[p] then
    local press = 0
    if (f + p) % 8 == 0 then
      local want = mind.item[p]
      if not want then
        press = L_BUTTON
      elseif pouch[p] ~= want then
        press = R_BUTTON
      else
        press, mind.item[p] = A_BUTTON, nil
      end
    end
    mind.at[p] = nil
    game.press(p, press)
    return
  end
  -- Over an edge: back to its last place on the ground.
  local under = game.ground(px, py, pz)
  if safe[p] and (not under or under < py - BOT_DROP) then
    game.walk(p, safe[p][1], safe[p][3], 0)
    return
  end
  local fx, fz = bot_fear(p, f, px, py, pz)
  if fx then
    bot_walk(p, px + (px - fx) * 4 + 1, pz + (pz - fz) * 4, 0)
    return
  end
  local hit = lastHit[p]
  local v
  if hit and hit[1] and alive[hit[1]] and f - hit[2] < BOT_CALM
      and (role[p] ~= "cursed" and hit[4] >= BOT_ANGRY or role[p] == "cursed" and side(hit[1]) == 2) then
    v = hit[1]
  elseif mind.foe[p] and alive[mind.foe[p][1]] and f < mind.foe[p][2] and f >= (mind.rest[p] or 0) then
    v = mind.foe[p][1]
  elseif role[p] == "cursed" and not safe_time() and f >= (mind.rest[p] or 0) then
    if (f + p) % 10 == 0 or not mind.goal[p] or not alive[mind.goal[p]] then mind.goal[p] = bot_prey(p) end
    v = mind.goal[p]
  end
  if POUCH[role[p]] and charms[p] > 0 and (f + p * 7) % 10 == 0 and not (hit and f - hit[2] < 200)
      and not nearest(p, safe_time() and SLAP_REACH or BOT_CLEAR) and game.on_ground(p) and not body_near(p) then
    mind.item[p] = bot_choice(p)
    if mind.item[p] then
      game.press(p, L_BUTTON)
      return
    end
  end
  local to, d = v, v and apart(p, v)
  if not v and f >= (mind.rest[p] or 0) then
    for q = 0, 15 do
      if q ~= p and body[q] == 3 and here[q] and not (seen[p] and seen[p][q]) then
        local bd = apart(p, q)
        if bd and (not d or bd < d) then to, d = q, bd end
      end
    end
  end
  -- A glove or a body that it can't get at, on a roof or behind a wall: it gives up for a while.
  local h = v and lastHit[v]
  if not to or h and h[1] == p and f - h[2] < 5 then mind.since[p] = f end
  if to and f - (mind.since[p] or f) > BOT_CHASE then mind.rest[p], to = f + BOT_REST, nil end
  if not to or not d then
    local q = nearest(p, BOT_POLITE)
    local _, qy = game.pos(q or p)
    if q and math.abs(qy - py) < 50 or not bot_ground(px, py, pz, 1, 0) or not bot_ground(px, py, pz, -1, 0)
        or not bot_ground(px, py, pz, 0, 1) or not bot_ground(px, py, pz, 0, -1) then
      -- On past the others or away from an edge, by a way that changes every three seconds.
      local way = (f // 60 * 5 + p * 7) % 16 * math.pi / 8
      bot_walk(p, px + 200 * math.sin(way), pz + 200 * math.cos(way), 0)
    elseif bot_stuck(p) then
      game.press(p, tap and A_BUTTON or 0)
    end
    return
  end
  local x, _, z = game.pos(to)
  if v and d <= SLAP_REACH - 5 then
    -- A bot on its ball gets off with A, and slaps the ball away with B.
    local press = 0
    local q = nearest(p, SLAP_REACH)
    if role[p] == "cursed" and q and side(q) == 1 then
      -- The cursed know each other. One of two that go for the same glove leaves it.
      if q < p then mind.flee[p] = f + BOT_FLEE end
    elseif tap then
      press = game.has_ball(p) and (f + p) % 16 == 0 and A_BUTTON or B_BUTTON
    end
    bot_go(p, x, z, press)
  elseif not v and d <= BODY_REACH then
    game.walk(p, x, z, tap and L_BUTTON or 0)
  else
    bot_walk(p, x, z, 0)
  end
end

return function()
  local f = game.frame()
  for p = 0, 15 do
    if here[p] and game.bot(p) then
      if phase == "play" and role[p] then
        if not alive[p] then
          game.press(p, (f + p * 7) % 100 == 0 and A_BUTTON or 0)
        elseif not game.dying(p) then
          bot_play(p)
        end
      elseif bot_stuck(p) then
        game.press(p, (f + p) % 4 == 0 and A_BUTTON or 0)
      end
    end
  end
end
end)()

function on_action(p, name)
  if phase ~= "play" or not alive[p] or pouch[p] then return end
  local f = game.frame()
  if name == "slap" or name == "air_slap" or name == "throw" or name == "lob" then
    ballUntil[p] = f + BALL_LIVE
  elseif name == "slam" then
    slamUntil[p] = f + SLAM_FRAMES
  end
end

function on_frame()
  local f = game.frame()
  local n = count_here()
  -- A player who must go back to the level's start: the game says when it could.
  for p = 0, 15 do
    if restart[p] and (not here[p] or game.to_start(p)) then
      restart[p] = nil
      joined[p] = f
    end
  end
  if phase == "wait" then
    if n >= MIN_PLAYERS then
      start_ready()
    elseif f - waitShown >= 40 then
      waitShown = f
      for p = 0, 15 do
        if here[p] then game.show(p, "CURSED GLOVES: " .. n .. "/" .. MIN_PLAYERS .. " PLAYERS", 60) end
      end
    end
  elseif n < MIN_PLAYERS and phase ~= "end" then
    to_wait()
  end
  for p = 0, 15 do
    if here[p] then buttons(p) end
  end
  bot_frame()
  local t = f - phaseFrom
  if phase == "ready" then
    if t >= ready_frames() then
      -- The roles wait for every glove to be in the level. A glove that falls gets its role on the way: the safe time
      -- covers its fall.
      local ready = true
      for p = 0, 15 do
        if here[p] and (restart[p] or f - (joined[p] or f) < SETTLE) then ready = false end
      end
      if ready then start_play() end
    end
  elseif phase == "play" then
    for p = 0, 15 do
      if here[p] and role[p] then
        if alive[p] then
          if hazard[p] then
            -- Below the level's edge the game hurts a glove in every frame of its fall.
            local x, y, z = game.pos(p)
            if hazard[p] >= points[p] and not safe_time() and x and not game.ground(x, y, z) then
              fall_out(p)
            else
              harm(p, hazard[p], nil, "HAZARD")
            end
            hazard[p] = nil
          end
          if alive[p] then
            local hex = #hexes > 0 and hex_count(p) or nil
            if hex ~= hexShown[p] then
              hexShown[p], hudDirty = hex, true
              if hex then sound(p, "tick") end
            end
            if vanished[p] and f >= vanished[p] then vanish(p) end
          end
          if alive[p] and not game.dying(p) then
            turn(p)
            if game.on_ground(p) then
              if slamUntil[p] then
                if f <= slamUntil[p] and f > slamUntil[p] - SLAM_FRAMES + 2 then slam(p) end
                if f > slamUntil[p] - SLAM_FRAMES + 2 then slamUntil[p] = nil end
              end
            end
            if f % 10 == 0 and standing(p) then
              safeOld[p] = safe[p]
              safe[p] = {game.pos(p)}
            end
            ball_frame(p)
          end
        elseif body[p] == 1 then
          -- The glove is back from its fall: it goes to its last place on the ground.
          if not game.dying(p) then
            local s = safeOld[p] or safe[p]
            if s then game.place(p, s[1], s[2], s[3]) end
            body[p] = 2
          end
        elseif body[p] == 2 then
          lay_body(p)
        end
      end
      if here[p] and nextViewAt[p] then
        -- A copy shows two frames after it is made.
        if f >= nextViewAt[p] - 2 then copy_body(p) end
        if f >= nextViewAt[p] then watch_next(p) end
      end
    end
    things()
    if f % RADAR_EVERY == 0 or f % TRACE_EVERY == 0 then
      for p = 0, 15 do
        if alive[p] then
          if radar[p] and f % RADAR_EVERY == 0 then
            local _, d = nearest(p, nil, true)
            radarShown[p] = d and meters(d) or nil
          end
          local tr = trace[p]
          if tr and f % TRACE_EVERY == 0 then
            local d = alive[tr[1]] and f <= tr[2] and apart(p, tr[1])
            if d then tr[3] = meters(d) else trace[p] = nil end
          end
        end
      end
    end
    -- The board's clock shows all the time that is left once the time it knew of is over.
    if extraTold < extra and t >= round_frames() + extraTold then extraTold, boardDirty = extra, true end
    -- The round's end. With no glove left on either side, the cursed win.
    if count_alive(2) == 0 then
      end_round("cursed")
    elseif count_alive(1) == 0 or t >= round_frames() + extra then
      end_round("true")
    end
  elseif phase == "end" then
    if t >= END_FRAMES then
      if n >= MIN_PLAYERS then start_ready() else to_wait() end
    end
  end
  -- The large texts and the search results go away when their time is up.
  for p = 0, 15 do
    if banners[p] and f > banners[p][3] then banners[p] = nil; hudDirty = true end
    if hits[p] and f > hits[p][3] then hits[p] = nil; hudDirty = true end
    if cards[p] and f > cards[p][3] then cards[p] = nil; hudDirty = true end
  end
  legend()
  if hudDirty then hud() end
  if boardDirty or f % 20 == 0 then board() end
  for p = 0, 15 do
    if here[p] then status(p) end
  end
end
