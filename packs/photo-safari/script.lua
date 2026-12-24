-- Photo Safari: a ride on a set path through a level, with a camera and a roll of film. The players take pictures
-- of the level's creatures. Each picture gets a score for size, pose and how well it is centered. The best picture
-- of each kind goes into an album that lasts for the session. The album opens more courses and three items.
--
-- The script holds each player's camera (game.camera). The camera sits on the path and turns with it. The stick
-- (game.stick) turns the camera from the path's direction. All players ride at the same place. Each one is a prop under
-- the camera: a prop's glove can't die. The players are frozen, because the game lets a prop rise and sink with A
-- and B.

-- The courses: a level each, how far a creature shows in the level's fog, the kinds the album needs before the course
-- opens, kinds that the script brings besides the level's own, and the most creatures of a kind (KIND_MOST). CARNIVAL's
-- memory takes few new creatures, but it has many DIBBERs. fish: places in ATLANTIS's water for a LIONFISH each. In
-- most other places it sinks through the floor.
local COURSES = {
  {level = 10, name = "ATLANTIS", far = 900, need = 0, fish = {{-429, -17, 383}, {-164, 74, -923}}},
  {level = 15, name = "CARNIVAL", far = 750, need = 2, more = {52}, most = 9},
  {level = 20, name = "PIRATES", far = 680, need = 4},
  {level = 25, name = "PREHISTORIC", far = 530, need = 6, more = {23}},
  {level = 30, name = "FORTRESS", far = 570, need = 8, more = {19}},
  {level = 35, name = "SPACE", far = 800, need = 10, more = {25, 26}},
}

-- Each course's path: places that the camera passes on a smooth curve. They follow the course's creatures and garibs
-- through free air, with a view of 150 units and more ahead.
local PATHS = {
  {{-653, 114, 346}, {-173, 114, 68}, {15, 114, -174}, {-106, 154, -640}, {-149, 154, -746}, {-81, 154, -902},
   {147, 154, -1005}, {127, 154, -1223}, {-36, 155, -1350}, {-41, 190, -1534}, {161, 194, -1814},
   {-64, 219, -2213}, {-134, 234, -2384}, {-61, 278, -2537}, {186, 271, -2569}, {269, 262, -2366},
   {-23, 195, -2174}, {-173, 179, -1894}},
  {{160, 215, 380}, {77, 244, 310}, {-169, 287, 179}, {-199, 300, -20}, {-141, 340, -430}, {-284, 341, -630},
   {-600, 376, -574}, {-755, 333, -372}, {-599, 252, -210}, {-120, 161, -336}, {120, 128, -253}, {257, 96, -281},
   {319, 87, -396}, {342, 60, -729}, {544, 60, -793}, {880, 60, -494}, {1038, 60, -220}, {1115, 60, 219},
   {1033, 85, 372}, {600, 110, 547}, {240, 130, 540}, {-200, 60, 540}},
  {{346, -34, -319}, {389, -48, -301}, {213, -129, -395}, {251, -293, -645}, {656, -490, -675}, {664, -490, -668},
   {750, -490, -373}, {916, -490, -259}, {1396, -490, -323}, {1796, -490, -394}, {2116, -490, -498},
   {2446, -490, -661}, {2734, -490, -678}, {2850, -490, -419}, {2941, -490, -139}, {2972, -490, 136},
   {3130, -490, 302}, {3301, -471, 277}, {3479, -424, -107}, {3455, -424, -287}, {3396, -424, -339}},
  {{-55, 151, -64}, {-102, 208, -277}, {-4, 299, -387}, {104, 322, -470}, {105, 309, -545}, {106, 304, -624},
   {107, 244, -622}, {108, 100, -798}, {109, 44, -868}, {188, -9, -1075}, {328, 2, -1240}, {362, 30, -1314},
   {410, 134, -1605}, {547, 175, -1931}, {698, 269, -1915}, {652, 270, -1798}, {305, 340, -1706},
   {-215, 395, -1828}, {-615, 406, -1839}, {-904, 391, -1757}, {-1135, 391, -1496}, {-1165, 406, -1464}},
  {{86, 128, -73}, {80, 167, -413}, {164, 167, -521}, {163, 142, -674}, {136, 49, -993}, {146, 23, -1223},
   {54, -2, -1339}, {-283, -2, -1354}, {-387, 15, -1205}, {-223, 55, -1142}, {148, 107, -1436}, {296, 127, -1713},
   {293, 128, -2131}, {196, 157, -2208}, {-3, 188, -2321}, {8, 198, -2753}, {85, 142, -3034}, {282, 57, -3104},
   {453, 14, -3255}, {766, -24, -3200}, {1046, -2, -3353}},
  {{761, 105, -640}, {1081, 58, -477}, {1357, -77, -164}, {1161, -115, 29}, {621, -140, -21}, {419, -124, 19},
   {400, -117, 125}, {463, -116, 215}, {602, -138, 234}, {1081, -140, 240}, {1571, -90, -5}, {1834, -16, 289},
   {1675, 49, 436}, {1481, 115, 210}, {1483, 140, -79}, {1314, 148, -193}, {1162, 156, -9}, {1274, 220, 578},
   {974, 286, 618}, {998, 340, 351}, {1409, 359, 197}, {1561, 395, 40}},
}

-- The kinds of creature, by the game's number for the enemy. The order is the album's and never changes: a kind's
-- place in it is its place in the session's values. -1 is the dark glove.
local KINDS = {
  {7, "BOVVA"}, {8, "CANNONBALL"}, {9, "SAMTEX"}, {10, "MALLET"}, {11, "GENERAL WU"}, {12, "LIONFISH"},
  {13, "CHESTER"}, {14, "KEG"}, {15, "REGGIE"}, {16, "SWISH"}, {17, "KNIGHT"}, {18, "ROBES"}, {19, "FUMBLE"},
  {20, "MIKE"}, {21, "RAPTOR"}, {22, "CRUMPET"}, {23, "TRACEY"}, {24, "YOOFOW"}, {25, "OPEC"}, {26, "CYMON"},
  {27, "SUCKER"}, {28, "BUGLE"}, {29, "DENIS"}, {30, "CHUCK"}, {43, "DIBBER"}, {44, "FLY"}, {45, "SNAIL"},
  {46, "BIG FISH"}, {47, "LITTLE FISH"}, {48, "LADYBIRD"}, {49, "WEEVIL"}, {50, "CATERPILLAR"}, {51, "BUTTERFLY"},
  {52, "SPIDER"}, {53, "BAT"}, {54, "FROG"}, {55, "DRAGONFLY"}, {-1, "DARK GLOVE"},
}
local DARK = #KINDS
local LIONFISH = 12
-- The kinds that the script puts beside the path: those that game.spawn_enemy takes, without LIONFISH.
local PLAIN = {
  [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [13] = true, [15] = true, [16] = true,
  [17] = true, [18] = true, [19] = true, [20] = true, [21] = true, [22] = true, [23] = true, [24] = true,
  [25] = true, [26] = true, [27] = true, [28] = true, [29] = true, [30] = true, [43] = true, [44] = true,
  [45] = true, [47] = true, [48] = true, [49] = true, [50] = true, [51] = true, [52] = true, [53] = true,
  [54] = true, [55] = true,
}
-- The kinds that stay in the air where the script puts them.
local FLIES = {[7] = true, [18] = true, [22] = true, [24] = true, [28] = true, [43] = true, [47] = true, [53] = true}
-- How far the middle of a tall kind's body is over the place that the game gives for it.
local MIDDLE = {[11] = 18, [16] = 16}
local kindIndex = {}
for i, k in ipairs(KINDS) do
  kindIndex[k[1]] = i
end

-- The album's score that gives each item.
local ITEM_SCORE = {3000, 8000, 15000}
local ITEM_NAME = {"BAIT", "POPPER", "WHISTLE"}

-- Buttons, as game.buttons gives them.
local A, B, Z, L, R, C_UP, C_DOWN = 0x8000, 0x4000, 0x2000, 0x0020, 0x0010, 0x0008, 0x0004

-- Numbers of the ride and the camera.
local OPENING = 60       -- frames before the menu shows, while the level's opening runs
local COUNTDOWN = 60     -- frames from a course's choice to the ride's start
local EMPTY = 0.35       -- the ride's time on a part without creatures, against any other part
local TURN_COST = 100    -- a turn of the view by a radian takes the time of this many units of the path
local NEAR = 330         -- a creature this near the path fills its part of the ride
local KIND_MOST = 5      -- a ride gets no more creatures of a kind than this, unless the level has more near the path
local TWINS = 500        -- a new creature is of another kind than the nearest one, up to this far
local COVER = 120        -- a surface up to this far over a place, and the 30 units that game.ground adds, covers it
local SEAT = 35          -- the prop's glove under the camera, while it becomes a prop
local SEAT_LOW = 500     -- and after that: no prop is in a picture
local SEAT_FRAMES = 10   -- a glove takes this long to become a prop
local AHEAD = 140        -- the camera looks at the path this far ahead
local TURN = 0.07        -- the stick's fastest turn in a frame, in radians
local TURN_FINE = 0.03   -- the same with the viewfinder up
local TILT_MAX = 0.7     -- the camera tilts this far up and down, in radians
local FRAME_X = 0.373    -- the picture's half width, as a slope from the view's middle
local FRAME_Y = 0.252    -- its half height
local CENTER = 0.012     -- a subject this near the middle, as a squared slope, is centered
local CENTER_MAX = 0.05  -- the same for a subject so near that it fills the picture
local BODY = 20          -- a creature's half width: a near one is centered when the middle is on its body
local POSE_SIZE = 300    -- a pose counts whole from this size on, and less for a smaller subject
local THROW = 200        -- how far an item flies
local THROW_FRAMES = 12
local BAIT_FRAMES = 200
local BAIT_NEAR = 260
local POP_NEAR = 230
local WHISTLE_NEAR = 330
local POSE = {idle = 200, lured = 300, feed = 500, flee = 400, dance = 700, jump = 1000}
local POSE_NAME = {idle = "", lured = "CURIOUS", feed = "FEEDING", flee = "RUNNING", dance = "DANCING",
                   jump = "JUMPING"}

-- Calls that an older game lacks: a sound for player p, or for everyone with -1, and a burst at a place.
local function sound(p, kind)
  if game.sound then
    game.sound(p, kind)
  end
end

local function effect(kind, x, y, z)
  if game.effect then
    game.effect(kind, x, y, z)
  end
end

local function film()
  return game.option(0, "FILM", 24, 12, 60, 6)
end

local function rideFrames()
  return game.option(1, "RIDE TIME", 100, 60, 240, 20, "S") * 20
end

local DEBUG = false
local level = game.level()
local course = nil
for i, c in ipairs(COURSES) do
  if c.level == level then
    course = i
  end
end

local mode = "wait"   -- wait, menu, album, count, ride, report
local modeAt = 0      -- the frame the mode began
local sel = course or 1
local page = 1
local going = nil     -- the course that the players leave for
local goingAt = 0
local starting = false -- the ride starts when the path is ready
local players = {}    -- by player: the film, the roll and the camera
local plan = nil      -- the path and its creatures while they are made, a step each frame
local rail = nil      -- the path: points with their distance from the start, and the ride's time there
local railLen = 0
local railTime = 0
local creatures = {}  -- by enemy number
local hidden = {}     -- creatures that wait for a popper
local homes = {}      -- the first places of the level's own creatures, by enemy number
local moved = {}      -- by enemy number: true for a creature that the script has moved
local added = {}      -- the numbers of the creatures that the script made
local kindsHere = {}
local uses = {}       -- by kind: how many creatures the path sees
local landings = {}   -- items in the air
local bait = nil
local baitKind = nil
local whistled = false
local darkUntil = nil
local darkDone = false
local report = {}
local ranks = {}      -- the players and their own scores of the ride, the best first
local rideScore = 0
local unlocked = {}
local hudSig = ""
local album = {}      -- by kind's place: the best score, with what this level asked for and the host hasn't added
local adds = {}

-- ---- The album, in the session's values: three kinds to a value, 10 bits each, a score's tenth.

local function stored(i)
  local v = game.session((i - 1) // 3) or 0
  return ((v >> (10 * ((i - 1) % 3))) & 1023) * 10
end

local function best(i)
  local s = stored(i)
  if album[i] and album[i] > s then
    return album[i]
  end
  return s
end

-- A course's record: the best ride's score, in steps of 50. Three courses to a value, in values 13 and 14.
local records = {}

local function record(i)
  local v = game.session(13 + (i - 1) // 3) or 0   -- value 15 is the course that the players leave for
  local r = ((v >> (10 * ((i - 1) % 3))) & 1023) * 50
  if records[i] and records[i] > r then
    return records[i]
  end
  return r
end

local function albumTotals()
  local total, kinds = 0, 0
  for i = 1, #KINDS do
    local s = best(i)
    if s > 0 then
      total = total + s
      kinds = kinds + 1
    end
  end
  return total, kinds
end

local function courseOpen(i)
  local _, kinds = albumTotals()
  return kinds >= COURSES[i].need
end

local function itemOpen(n)
  local total = albumTotals()
  return total >= ITEM_SCORE[n]
end

local function sendAdds()
  local n = 0
  while #adds > 0 and n < 8 do
    local a = table.remove(adds, 1)
    game.add_session(a[1], a[2])
    n = n + 1
  end
end

-- ---- What hides a place. game.sees knows it. In a game without that call a script can ask only for the ground under a
-- place (game.ground). A wall or a rock has a top: when the first surface under a place high over the line lies over
-- the line, something is in the way. A thin upright wall has no top that the script can find: it hides nothing.

local function covered(x, y, z)
  local g = game.ground(x, y + COVER, z)
  return g and g > y + 8
end

-- True under a high roof or in a high rock.
local function deep(x, y, z)
  local g = game.ground(x, y + 370, z)
  return g and g > y + 8
end

local function blocked(ax, ay, az, bx, by, bz)
  if game.sees then
    return not game.sees(ax, ay, az, bx, by, bz)
  end
  local dx, dy, dz = bx - ax, by - ay, bz - az
  local n = math.floor((dx * dx + dy * dy + dz * dz) ^ 0.5 / 16)
  for i = 1, n - 1 do
    local t = i / n
    if covered(ax + dx * t, ay + dy * t, az + dz * t) then
      return true
    end
  end
  return false
end

-- ---- The path, with creatures beside its empty parts. The ride goes faster over the parts that stay empty. planStep
-- does a part of this each frame.

-- The curve through the points (a Catmull-Rom spline), a point about every 25 units.
local function curve(pts)
  local out = {}
  local n = #pts
  for i = 1, n - 1 do
    local p0, p1, p2, p3 = pts[i > 1 and i - 1 or 1], pts[i], pts[i + 1], pts[i + 2 <= n and i + 2 or n]
    local dx, dy, dz = p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3]
    local steps = math.floor((dx * dx + dy * dy + dz * dz) ^ 0.5 / 25) + 1
    if steps > 80 then
      steps = 80
    end
    for s = 0, steps - 1 do
      local t = s / steps
      local t2, t3 = t * t, t * t * t
      local q = {}
      for c = 1, 3 do
        q[c] = 0.5 * (2 * p1[c] + (p2[c] - p0[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t2
                      + (3 * p1[c] - p0[c] - 3 * p2[c] + p3[c]) * t3)
      end
      out[#out + 1] = q
    end
  end
  out[#out + 1] = {pts[n][1], pts[n][2], pts[n][3]}
  local d = 0
  for i = 1, #out do
    if i > 1 then
      local dx, dy, dz = out[i][1] - out[i - 1][1], out[i][2] - out[i - 1][2], out[i][3] - out[i - 1][3]
      d = d + (dx * dx + dy * dy + dz * dz) ^ 0.5
    end
    out[i][4] = d
  end
  rail, railLen = out, d
end

-- The path's place at a distance from its start, and the way it goes there.
local function railAt(d)
  if d <= 0 then
    d = 0
  end
  if d >= railLen then
    d = railLen
  end
  local lo, hi = 1, #rail
  while hi - lo > 1 do
    local mid = (lo + hi) // 2
    if rail[mid][4] <= d then
      lo = mid
    else
      hi = mid
    end
  end
  local a, b = rail[lo], rail[hi]
  local span = b[4] - a[4]
  local t = span > 0 and (d - a[4]) / span or 0
  local dx, dz = b[1] - a[1], b[3] - a[3]
  local m = (dx * dx + dz * dz) ^ 0.5
  if m < 0.001 then
    dx, dz, m = 0, 1, 1
  end
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, dx / m, dz / m
end

-- The ride's distance from the start when a part t of its time is over, 0 to 1.
local function railDist(t)
  t = t * railTime
  local lo, hi = 1, #rail
  while hi - lo > 1 do
    local mid = (lo + hi) // 2
    if rail[mid][5] <= t then
      lo = mid
    else
      hi = mid
    end
  end
  local a, b = rail[lo], rail[hi]
  local span = b[5] - a[5]
  return a[4] + (b[4] - a[4]) * (span > 0 and math.min(1, (t - a[5]) / span) or 0)
end

-- ---- The creatures: the level's own enemies, and more beside the path.

local function addCreature(k, kind, x, y, z)
  creatures[k] = {k = k, kind = kind, state = "idle", t = 0, x = x, y = y, z = z, hx = x, hy = y, hz = z}
  return creatures[k]
end

-- Moves creature k to a place. The game's call moves the start that a creature walks around, and the creature by the
-- same way: the second call takes off how far it was from that start. False for a creature that the call can't bring
-- back: one that walks over an edge with no ground below can be 100000 units down in a frame.
local function put(k, x, y, z)
  moved[k] = true
  if not game.move_enemy(k, x, y, z) then
    return false
  end
  local px, py, pz = game.enemy(k)
  local sy = y + y - py
  return sy > -90000 and sy < 90000 and game.move_enemy(k, x + x - px, sy, z + z - pz)
end

-- The parts of the path that see creature c near them are full. A creature that no part sees is a spare one.
local function mark(c)
  c.spare = true
  for _, q in ipairs(rail) do
    local dx, dy, dz = c.x - q[1], c.y - q[2], c.z - q[3]
    if (c.spare or not q.full) and dx * dx + dy * dy + dz * dz < NEAR * NEAR
       and not blocked(q[1], q[2], q[3], c.x, c.y + 8, c.z) then
      q.full, c.spare = true, false
    end
  end
  if not c.spare then
    uses[c.kind] = (uses[c.kind] or 0) + 1
  end
end

local function setCreatures()
  for _, h in ipairs(COURSES[course].fish or {}) do
    game.spawn_enemy(LIONFISH, h[1], h[2], h[3])
  end
  local seen = {}
  local function take(kind)
    if PLAIN[kind] and not seen[kind] then
      seen[kind] = true
      kindsHere[#kindsHere + 1] = kind
    end
  end
  for k = 0, game.enemy_count() - 1 do
    local x, y, z, kind, alive = game.enemy(k)
    if x and alive and kindIndex[kind] then
      addCreature(k, kind, x, y, z)
      homes[k] = {x, y, z}
      take(kind)
    end
  end
  for _, kind in ipairs(COURSES[course].more or {}) do
    take(kind)
  end
end

-- A creature of a kind at a place: a spare one, or a new one while the level has fewer than most. Nothing when there is
-- none.
local function fetch(kind, x, y, z, most)
  for k = 0, game.enemy_count() - 1 do
    local c = creatures[k]
    if c and c.spare and c.kind == kind and put(k, x, y, z) then
      return addCreature(k, kind, x, y, z)
    end
  end
  local k = game.enemy_count() < most and game.spawn_enemy(kind, x, y, z)
  if k then
    added[#added + 1] = k
    return addCreature(k, kind, x, y, z)
  end
end

-- A place beside the path that its point i sees, with room behind it, or nothing: on the ground, or in the air for a
-- creature that flies.
local function besides(i, flies)
  local q = rail[i]
  local x, y, z, dx, dz = railAt(q[4] + 60 + game.random(0, 60))
  local side = game.random(2) == 1 and 1 or -1
  for try = 1, 4 do
    local lat = (try < 3 and 100 or 50) + game.random(0, 60)
    local px, pz = x + dz * lat * side, z - dx * lat * side
    local g = game.ground(px, y, pz)
    local py = flies and y - 30 + game.random(0, 45) or g and y - g < 200 and g + 12
    if py and flies and g and py < g + 20 then
      py = g + 20
    end
    if py and (game.sees or not deep(px, py, pz))
       and not blocked(q[1], q[2], q[3], px + dz * 25 * side, py + 13, pz - dx * 25 * side) then
      return px, py, pz
    end
    side = -side
  end
end

-- One more creature near point i of the path. Its kind is one that the path has few of, and not the kind of the
-- nearest creature. True when it is there.
local function addNear(i)
  local q = rail[i]
  local twin, near = nil, TWINS * TWINS
  for k = 0, game.enemy_count() - 1 do
    local c = creatures[k]
    if c and not c.spare then
      local dx, dy, dz = c.x - q[1], c.y - q[2], c.z - q[3]
      local d = dx * dx + dy * dy + dz * dz
      if d < near then
        twin, near = c.kind, d
      end
    end
  end
  local order = {}
  for n, kind in ipairs(kindsHere) do
    local have = uses[kind] or 0
    if kind ~= twin and have < (COURSES[course].most or KIND_MOST) then
      order[#order + 1] = {kind = kind, n = n, cost = have + 1.5 * game.random()}
    end
  end
  table.sort(order, function(a, b)
    return a.cost < b.cost or (a.cost == b.cost and a.n < b.n)
  end)
  local places = {}   -- for a creature that walks, and for one that flies
  for _, o in ipairs(order) do
    local w = FLIES[o.kind] and 2 or 1
    if not places[w] then
      places[w] = {besides(i, w == 2)}
    end
    local x, y, z = places[w][1], places[w][2], places[w][3]
    local c = x and fetch(o.kind, x, y, z, 28)
    if c then
      mark(c)
      if game.random(5) == 1 then
        hidden[#hidden + 1] = {kind = o.kind, x = x + 25, y = y, z = z}
      end
      return true
    end
  end
  return false
end

-- One more creature in the middle of the longest part of the path without one. A part that has no place for one stays
-- empty. No such part is left: false.
local function fillGap()
  local gap = plan.gap
  if not gap then
    local from, len, run = 0, 0, 0
    for i, q in ipairs(rail) do
      run = (q.full or q.empty) and 0 or run + 1
      if run > len then
        from, len = i - run + 1, run
      end
    end
    if len < 6 or #kindsHere == 0 then
      return false
    end
    gap = {from = from, len = len, try = 0}
    plan.gap = gap
  end
  local i = gap.from + gap.len // 2 + (gap.try % 2 == 0 and 1 or -1) * ((gap.try + 1) // 2) * (gap.len // 4)
  if addNear(i) then
    rail[i].full = true
    plan.gap = nil
  elseif gap.try < 2 then
    gap.try = gap.try + 1
  else
    for n = gap.from + gap.len // 3, gap.from + gap.len - 1 - gap.len // 3 do
      rail[n].empty = true
    end
    plan.gap = nil
  end
  return true
end

-- The ride's time along the path: less for a part without creatures, with a smooth change of speed, and more where the
-- view turns.
local function setTimes()
  local t = 0
  local hx, hz
  for i = 1, #rail do
    if i > 1 then
      local sum, cnt = 0, 0
      for j = i - 8, i + 8 do
        if rail[j] then
          sum, cnt = sum + (rail[j].full and 1 or EMPTY), cnt + 1
        end
      end
      t = t + (rail[i][4] - rail[i - 1][4]) * sum / cnt
    end
    -- The way the view looks from here, and how far it turned since the last point.
    local x, _, z = railAt(rail[i][4] + AHEAD)
    local dx, dz = x - rail[i][1], z - rail[i][3]
    local m = (dx * dx + dz * dz) ^ 0.5
    if m > 1 then
      dx, dz = dx / m, dz / m
      if hx then
        t = t + TURN_COST * ((dx - hx) * (dx - hx) + (dz - hz) * (dz - hz)) ^ 0.5
      end
      hx, hz = dx, dz
    end
    rail[i][5] = t
  end
  railTime = t
end

local function planStep()
  if plan.step == "path" then
    curve(PATHS[course])
    setCreatures()
    plan.step = "clear"
  elseif plan.step == "clear" then
    -- The level's own creatures go home. The script's are free for new places.
    for _, q in ipairs(rail) do
      q.full, q.empty = nil, nil
    end
    for k = 0, game.enemy_count() - 1 do
      local h = homes[k]
      if h and creatures[k] then
        if moved[k] then
          put(k, h[1], h[2], h[3])
          moved[k] = nil
        end
        addCreature(k, creatures[k].kind, h[1], h[2], h[3])
      end
    end
    for _, k in ipairs(added) do
      creatures[k].spare = true
    end
    hidden, uses = {}, {}
    plan.step, plan.at = "marks", 0
  elseif plan.step == "marks" then
    if homes[plan.at] and creatures[plan.at] then
      mark(creatures[plan.at])
    end
    plan.at = plan.at + 1
    if plan.at >= game.enemy_count() then
      plan.step = "gaps"
    end
  elseif plan.step == "gaps" then
    if not fillGap() then
      plan.step, plan.at = "more", 1
    end
  elseif plan.step == "more" then
    -- The rest of them at even distances.
    if plan.at <= 10 then
      addNear(math.floor(#rail * (plan.at - 0.5) / 10) + 1)
      plan.at = plan.at + 1
    else
      plan.step = "times"
    end
  else
    setTimes()
    plan.step = "done"
    game.log("photo-safari: a path of " .. math.floor(railLen) .. " units, " .. #rail .. " points")
  end
end

-- A creature that hunts a glove would sit in the camera. It stays KEEP units from the players, and within ROAM of
-- its first place. Some walk off an edge and fall. LIONFISH stays in its water, under the camera.
local KEEP, ROAM = 120, 700

local function astray(c, x, y, z)
  return (x - c.hx) * (x - c.hx) + (z - c.hz) * (z - c.hz) > ROAM * ROAM or y - c.hy > ROAM or c.hy - y > ROAM
end

local function setState(c, state, tx, tz)
  local x, y, z, _, alive = game.enemy(c.k)
  if not x or not alive then
    return
  end
  if astray(c, x, y, z) then
    x, y, z = c.hx, c.hy, c.hz
  end
  c.state, c.t, c.x, c.y, c.z, c.tx, c.tz = state, 0, x, y, z, tx, tz
  if DEBUG then
    game.log("photo-safari: state " .. state)
  end
  c.base = y
end

-- A step of a creature that the script moves: toward the bait, away from a popper, a jump or a dance.
local function stepCreature(c)
  if c.state == "idle" then
    return
  end
  c.t = c.t + 1
  local x, y, z = c.x, c.base, c.z
  if c.state == "lured" then
    if not bait then
      c.state = "idle"
      return
    end
    local dx, dz = bait.x - x, bait.z - z
    local m = (dx * dx + dz * dz) ^ 0.5
    if m < 30 then
      c.state, c.t = "feed", 0
      if DEBUG then
        game.log("photo-safari: state feed")
      end
    else
      c.x, c.z = x + dx / m * 2.5, z + dz / m * 2.5
      local g = game.ground(c.x, c.base + 40, c.z)
      if g and g > c.base - 60 and g < c.base + 40 then
        c.base = c.base + (g + 12 - c.base) * 0.3
      end
    end
    y = c.base
  elseif c.state == "feed" then
    if not bait then
      c.state = "idle"
      return
    end
    y = c.base + 4 * math.sin(c.t * 0.8)
  elseif c.state == "jump" then
    y = c.base + 45 * math.sin(c.t * 3.1415927 / 24)
    if c.t >= 24 then
      c.state, c.t = "flee", 0
    end
  elseif c.state == "flee" then
    local dx, dz = x - c.tx, z - c.tz
    local m = (dx * dx + dz * dz) ^ 0.5
    if m < 1 then
      dx, dz, m = 1, 0, 1
    end
    c.x, c.z = x + dx / m * 4, z + dz / m * 4
    if c.t >= 50 then
      c.state = "idle"
    end
  elseif c.state == "dance" then
    local a = c.t * 0.35
    put(c.k, x + 18 * math.sin(a), c.base + 10 * math.sin(a * 2) * math.sin(a * 2), z + 18 * math.cos(a))
    if c.t >= 100 then
      c.state = "idle"
      put(c.k, x, c.base, z)
    end
    return
  end
  put(c.k, c.x, y, c.z)
end

local function keepAway(c)
  local x, y, z, _, alive = game.enemy(c.k)
  if not x or not alive then
    return
  end
  if astray(c, x, y, z) then
    if DEBUG then
      game.log("photo-safari: kind " .. c.kind .. " goes home")
    end
    put(c.k, c.hx, c.hy, c.hz)
    return
  end
  if c.kind == LIONFISH then
    return
  end
  for p = 0, 15 do
    local s = players[p]
    if s and s.last then
      local dx, dz = x - s.last[1], z - s.last[3]
      local m2 = dx * dx + dz * dz
      if m2 < KEEP * KEEP then
        local m = m2 ^ 0.5
        if m < 1 then
          dx, dz, m = 1, 0, 1
        end
        put(c.k, s.last[1] + dx / m * KEEP, y, s.last[3] + dz / m * KEEP)
      end
      return
    end
  end
end

-- ---- A picture.

-- The creatures by their numbers, and -1 for the dark glove, with their places. Every machine goes through them in the
-- same order.
local function eachSubject(f)
  for k = 0, game.enemy_count() - 1 do
    local c = creatures[k]
    local x, y, z, _, alive = game.enemy(k)
    if c and x and alive then
      f(c.kind, c.state, x, y + (MIDDLE[c.kind] or 0), z, k)
    end
  end
  local x, y, z = game.hunter_pos(0)
  if x then
    f(-1, "idle", x, y + 15, z, -1)
  end
end

-- Everything in the picture's frame, from an eye with the view v: each with its slopes from the middle. v holds
-- the view's forward, right and up directions. The nearest to the middle comes first.
local function inFrame(ex, ey, ez, v)
  local list = {}
  local far = course and COURSES[course].far or 900
  eachSubject(function(kind, state, x, y, z, k)
    local rx, ry, rz = x - ex, y - ey, z - ez
    local fwd = rx * v.fx + ry * v.fy + rz * v.fz
    if fwd < 25 then
      return
    end
    local dist = (rx * rx + ry * ry + rz * rz) ^ 0.5
    if dist > far then
      return
    end
    local sx = (rx * v.rx + rz * v.rz) / fwd
    local sy = (rx * v.ux + ry * v.uy + rz * v.uz) / fwd
    if DEBUG then
      game.log(string.format("photo-safari: kind %d %s far %.0f across %.2f up %.2f", kind, state, dist, sx, sy))
    end
    if sx > -FRAME_X and sx < FRAME_X and sy > -FRAME_Y and sy < FRAME_Y then
      list[#list + 1] = {kind = kind, state = state, dist = dist, off = sx * sx + sy * sy, x = x, y = y, z = z, k = k}
    end
  end)
  table.sort(list, function(a, b)
    return a.off < b.off or (a.off == b.off and a.k < b.k)
  end)
  return list
end

-- The picture's subject: the one nearest the middle that nothing hides.
local function subject(list, ex, ey, ez)
  for i, s in ipairs(list) do
    if not blocked(ex, ey, ez, s.x, s.y + 8, s.z) then
      return s, i
    end
  end
end

local function centered(s)
  local body = BODY / s.dist
  return s.off < math.max(CENTER, math.min(CENTER_MAX, body * body))
end

local function scorePicture(list, ex, ey, ez)
  local main, at = subject(list, ex, ey, ez)
  if not main then
    return nil
  end
  local size = math.floor(9000 / main.dist) * 10
  if size > 1000 then
    size = 1000
  end
  local pose = main.kind == -1 and 2000 or POSE[main.state]
  if size < POSE_SIZE then
    pose = pose * size // POSE_SIZE // 10 * 10
  end
  local others = 0
  for i = at + 1, #list do
    local s = list[i]
    if s.kind == main.kind and others < 450 and not blocked(ex, ey, ez, s.x, s.y + 8, s.z) then
      others = others + 150
    end
  end
  local times = centered(main) and 2 or 1
  local score = (size + pose) * times + others
  if score > 10230 then
    score = 10230
  end
  return {i = kindIndex[main.kind], size = size, pose = pose, state = main.state, times = times, others = others,
          score = score}
end

-- ---- The screen.

local function clearBoard()
  for i = 1, 8 do
    game.board(i, "")
  end
end

local function legend(lines)
  for i = 1, 6 do
    game.legend(i, lines[i] or "")
  end
end

local function drawMenu()
  local total, kinds = albumTotals()
  clearBoard()
  game.board(1, "PHOTO SAFARI")
  for i, c in ipairs(COURSES) do
    local text = (sel == i and "* " or "  ") .. c.name
    if kinds < c.need then
      text = text .. ": " .. c.need .. " KINDS"
    elseif record(i) > 0 then
      text = text .. "   " .. record(i)
    end
    game.board(i + 1, text)
  end
  game.board(8, (sel == 7 and "* " or "  ") .. "ALBUM " .. total)
  legend({"[R] NEXT [A] OK"})
end

local function drawAlbum()
  local have = {}
  for i = 1, #KINDS do
    if best(i) > 0 then
      have[#have + 1] = i
    end
  end
  local pages = (#have + 5) // 6
  if pages < 1 then
    pages = 1
  end
  if page > pages then
    page = 1
  end
  local total, kinds = albumTotals()
  clearBoard()
  game.board(1, "ALBUM " .. page .. "/" .. pages .. "   SCORE " .. total)
  for n = 1, 6 do
    local i = have[(page - 1) * 6 + n]
    if i then
      game.board(n + 1, KINDS[i][2] .. "   " .. best(i))
    end
  end
  local items = "ITEMS"
  for n = 1, 3 do
    if itemOpen(n) then
      items = items .. " " .. ITEM_NAME[n]
    end
  end
  game.board(8, items)
  legend({"[A] NEXT [B] BACK"})
end

-- The report's pages: one for each kind, the players by their scores, 7 to a page, and the ride.
local function reportPages()
  return #report + (#ranks + 6) // 7 + 1
end

local function drawReport()
  clearBoard()
  local r = report[page]
  local first = (page - #report - 1) * 7
  if not r and page < reportPages() then
    game.board(1, "REPORT   SCORE")
    for n = 1, 7 do
      local e = ranks[first + n]
      if e then
        game.board(n + 1, (first + n) .. " {" .. e.p .. "}   " .. e.score)
      end
    end
  elseif r then
    game.board(1, "REPORT " .. page .. "/" .. #report)
    game.board(2, KINDS[r.i][2] .. "   {" .. r.p .. "}")
    game.board(3, "SIZE " .. r.size)
    game.board(4, "POSE " .. r.pose .. " " .. (r.i == DARK and "" or POSE_NAME[r.state]))
    game.board(5, "CENTER *" .. r.times)
    game.board(6, "SAME KIND " .. r.others)
    game.board(7, "SCORE " .. r.score)
    game.board(8, r.new and "NEW BEST" or ("ALBUM " .. r.old))
  else
    local total, kinds = albumTotals()
    game.board(1, "REPORT")
    game.board(2, "RIDE " .. rideScore)
    game.board(3, "ALBUM " .. total)
    game.board(4, "KINDS " .. kinds)
    for n, text in ipairs(unlocked) do
      if n <= 4 then
        game.board(4 + n, text)
      end
    end
  end
  legend({"[A] NEXT"})
end

-- A player's own score of the ride: the best picture of each kind.
local function rollScore(s)
  local sum = 0
  for i = 1, #KINDS do
    sum = sum + (s.roll[i] and s.roll[i].score or 0)
  end
  return sum
end

-- The ride's HUD: each player's film, score and item, and the camera's frame while it is up. The cross has a color of
-- its own while a subject is in the frame, and another while the subject is centered. A picture fills the frame with
-- light for a moment, for the player who took it. An older game draws 32 texts and boxes for all players together:
-- there the frame has four sides for up to 4 players, two for up to 8, and one text for more.
local CROSS = {[0] = 0xFFFFFF, 0xFFD040, 0x40FF60}

local function drawRide()
  local count = 0
  local sig = ""
  for p = 0, 15 do
    local s = players[p]
    if s then
      count = count + 1
      sig = sig .. p .. ":" .. s.film .. ":" .. s.item .. ":" .. s.mark .. ":" .. s.score
            .. (s.flash and "f" or s.cam and "c" or "-")
    end
  end
  if sig == hudSig then
    return
  end
  hudSig = sig
  if game.effect then
    count = 1   -- a game with this call draws 96
  end
  game.hud_clear()
  for p = 0, 15 do
    local s = players[p]
    if s then
      local text = "FILM " .. s.film .. "   SCORE " .. s.score
      if s.item > 0 then
        text = text .. "   " .. ITEM_NAME[s.item]
      end
      game.hud_text(p, 160, 228, text, s.film > 0 and 0xFFD040 or 0xFF6050)
      if s.flash then
        game.hud_box(p, 160, 120, 216, 146, 0xFFFFFF, 110)
      elseif s.cam and count > 8 then
        game.hud_text(p, 152, 120, "-" .. string.rep(" ", 18) .. "+" .. string.rep(" ", 18) .. "-", CROSS[s.mark])
      else
        game.hud_text(p, 160, 120, "+", CROSS[s.mark])
        if s.cam then
          game.hud_box(p, 160, 47, 216, 2, 0xFFFFFF, 200)
          game.hud_box(p, 160, 193, 216, 2, 0xFFFFFF, 200)
          if count <= 4 then
            game.hud_box(p, 52, 120, 2, 146, 0xFFFFFF, 200)
            game.hud_box(p, 268, 120, 2, 146, 0xFFFFFF, 200)
          end
        end
      end
    end
  end
end

-- ---- The modes.

local function setMode(m)
  mode, modeAt = m, game.frame()
  hudSig = ""
  game.hud_clear()
  page = 1
  local ride = m == "count" or m == "ride" or m == "report"
  for p = 0, 15 do
    local s = players[p]
    if s then
      game.legend_show(p, true)
      -- On the ride a player is a prop. A prop's glove is a ghost: it can't die, and it answers the stick in the air.
      if ride then
        game.disguise(p, game.props() - 1)
      else
        game.disguise(p)
      end
      if m == "report" then
        -- The view back along the path, which is free.
        local x, y, z = railAt(railLen)
        local ax, ay, az = railAt(railLen - AHEAD)
        game.camera(p, x, y, z, ax, ay, az)
      elseif not ride and s.last then
        game.camera(p)
        game.to_start(p)
        s.last = nil
      end
    end
  end
  if m == "menu" then
    drawMenu()
  elseif m == "album" then
    drawAlbum()
  elseif m == "report" then
    drawReport()
  elseif ride then
    clearBoard()
  end
end

local function nextItem(s)
  for n = 1, 2 do
    local i = s.item % 2 + 1
    s.item = i
    if itemOpen(i) then
      return
    end
  end
  s.item = 0
end

local function startRide()
  starting = false
  landings, bait, whistled, darkUntil, darkDone = {}, nil, false, nil, false
  for p = 0, 15 do
    local s = players[p]
    if s then
      s.film, s.roll, s.cam, s.last, s.wait, s.item, s.turn, s.tilt = film(), {}, false, nil, 0, 0, 0, 0
      s.score, s.mark, s.flash, s.sat = 0, 0, false, 0
      nextItem(s)
    end
  end
  setMode("count")
  local lines = {"[Z] CAMERA", itemOpen(1) and "[A] PICTURE [B] THROW" or "[A] PICTURE"}
  if itemOpen(2) or itemOpen(3) then
    lines[#lines + 1] = (itemOpen(2) and "[R] ITEM " or "") .. (itemOpen(3) and "[CU] WHISTLE" or "")
  end
  lines[#lines + 1] = "[CD] AHEAD"
  legend(lines)
end

-- The ride's end: the best picture of each kind, over all players' rolls, against the album.
local function endRide()
  local beforeTotal, beforeKinds = albumTotals()
  report = {}
  for i = 1, #KINDS do
    local top = nil
    for p = 0, 15 do
      local s = players[p]
      if s and s.roll[i] and (not top or s.roll[i].score > top.score) then
        top = s.roll[i]
        top.p = p
      end
    end
    if top then
      top.old = best(i)
      top.new = top.score > top.old
      if top.new then
        adds[#adds + 1] = {(i - 1) // 3, ((top.score - stored(i)) // 10) << (10 * ((i - 1) % 3))}
        album[i] = top.score
      end
      report[#report + 1] = top
    end
  end
  local total, kinds = albumTotals()
  unlocked = {}
  rideScore = 0
  for _, r in ipairs(report) do
    rideScore = rideScore + r.score
  end
  local steps = rideScore // 50
  if steps > 1023 then
    steps = 1023
  end
  if steps * 50 > record(course) then
    adds[#adds + 1] = {13 + (course - 1) // 3, (steps - record(course) // 50) << (10 * ((course - 1) % 3))}
    records[course] = steps * 50
    unlocked[#unlocked + 1] = "NEW RECORD"
  end
  -- The menu's record is in steps of 50 too.
  rideScore = steps * 50
  ranks = {}
  for p = 0, 15 do
    if players[p] then
      ranks[#ranks + 1] = {p = p, score = rollScore(players[p])}
      game.show(p, "")
    end
  end
  table.sort(ranks, function(a, b)
    return a.score > b.score or (a.score == b.score and a.p < b.p)
  end)
  for i, c in ipairs(COURSES) do
    if beforeKinds < c.need and kinds >= c.need then
      unlocked[#unlocked + 1] = "NEW COURSE " .. c.name
    end
  end
  for n = 1, 3 do
    if beforeTotal < ITEM_SCORE[n] and total >= ITEM_SCORE[n] then
      unlocked[#unlocked + 1] = "NEW ITEM " .. ITEM_NAME[n]
    end
  end
  if bait then
    game.remove_pickup(bait.pk)
    bait = nil
  end
  game.hunter(0)
  for k = 0, game.enemy_count() - 1 do
    if creatures[k] then
      creatures[k].state = "idle"
    end
  end
  setMode("report")
  sound(-1, "checkpoint")
end

-- An item lands: the bait draws the creatures near it, the popper makes them jump and run.
local function land(l)
  game.log("photo-safari: " .. ITEM_NAME[l.item] .. " lands")
  effect(l.item == 1 and "sparkles" or "burst", l.x, l.y + 15, l.z)
  if l.item == 1 then
    if bait then
      game.remove_pickup(bait.pk)
      bait = nil
    end
    local tries = baitKind and {baitKind} or {5, 4, 3, 2, 13, 14, 6, 0}
    for _, kind in ipairs(tries) do
      if game.spawn_pickup(kind, l.x, l.y + 14, l.z, 1) then
        baitKind = kind
        bait = {x = l.x, y = l.y, z = l.z, pk = game.pickup_count() - 1, t = BAIT_FRAMES}
        break
      end
    end
    if not bait then
      bait = {x = l.x, y = l.y, z = l.z, pk = -1, t = BAIT_FRAMES}
    end
    for k = 0, game.enemy_count() - 1 do
      local c = creatures[k]
      if c and c.state == "idle" then
        local x, y, z = game.enemy(k)
        if x and (x - l.x) * (x - l.x) + (z - l.z) * (z - l.z) < BAIT_NEAR * BAIT_NEAR then
          setState(c, "lured")
        end
      end
    end
  else
    for n = #hidden, 1, -1 do
      local h = hidden[n]
      if (h.x - l.x) * (h.x - l.x) + (h.z - l.z) * (h.z - l.z) < BAIT_NEAR * BAIT_NEAR then
        fetch(h.kind, h.x, h.y, h.z, 30)
        table.remove(hidden, n)
      end
    end
    for k = 0, game.enemy_count() - 1 do
      local c = creatures[k]
      local x, y, z = game.enemy(k)
      if c and x and (x - l.x) * (x - l.x) + (z - l.z) * (z - l.z) < POP_NEAR * POP_NEAR then
        setState(c, "jump", l.x, l.z)
      end
    end
  end
end

local function pressed(p, s, bit)
  return s.now & bit ~= 0 and s.was & bit == 0
end

local function anyPressed(bit)
  for p = 0, 15 do
    local s = players[p]
    if s and pressed(p, s, bit) then
      return true
    end
  end
  return false
end

-- The view of a player on the path: the path's direction ahead, turned and tilted by the player.
local function viewOf(s, d)
  local x, y, z = railAt(d)
  local ax, ay, az = railAt(d + AHEAD)
  local bx, bz = ax - x, az - z
  local m = (bx * bx + bz * bz) ^ 0.5
  if m < 1 then
    local _, _, _, dx, dz = railAt(d)
    bx, bz, m = dx, dz, 1
  end
  bx, bz = bx / m, bz / m
  local c, n = math.cos(s.turn), math.sin(s.turn)
  -- With x to the right and z toward the viewer, the right of a direction (x, z) is (-z, x). A turn goes to the right.
  local hx, hz = bx * c - bz * n, bz * c + bx * n
  local tc, tn = math.cos(s.tilt), math.sin(s.tilt)
  return {fx = hx * tc, fy = tn, fz = hz * tc, rx = -hz, rz = hx, ux = -hx * tn, uy = tc, uz = -hz * tn}
end

-- ---- The computer's players (the Debug menu's Bots). On the ride a bot turns its camera to a creature that nothing
-- hides and stays with it for a while. It takes a picture when the creature is near the middle. It throws its item,
-- changes it and whistles now and then. On the menu the first bot starts this level's ride, and after a ride the next
-- open course.
local botRode = false

-- The slopes from the view's middle to a place, and its distance. A place behind the view counts as far to a side.
local function aim(ex, ey, ez, v, x, y, z)
  local rx, ry, rz = x - ex, y - ey, z - ez
  local fwd = rx * v.fx + ry * v.fy + rz * v.fz
  local across, up = rx * v.rx + rz * v.rz, rx * v.ux + ry * v.uy + rz * v.uz
  local dist = (rx * rx + ry * ry + rz * rz) ^ 0.5
  if fwd > 25 then
    return across / fwd, up / fwd, dist
  end
  return across < 0 and -2 or 2, 0, dist
end

local function botRide(p, s, ex, ey, ez, v, f)
  if (f + p * 5) % 20 == 0 then
    -- The best of the creatures: near, near the middle, and of a kind that the roll lacks.
    local near = {}
    eachSubject(function(kind, _, x, y, z, k)
      local bx, by, dist = aim(ex, ey, ez, v, x, y, z)
      if dist < 550 then
        local have = s.roll[kindIndex[kind]]
        near[#near + 1] = {k = k, x = x, y = y, z = z,
                           cost = dist + 200 * (bx < 0 and -bx or bx) + (have and 250 or 0)
                                  - (s.target == k and 80 or 0)}
      end
    end)
    table.sort(near, function(a, b)
      return a.cost < b.cost or (a.cost == b.cost and a.k < b.k)
    end)
    s.target = nil
    for n = 1, math.min(4, #near) do
      local e = near[n]
      if not blocked(ex, ey, ez, e.x, e.y + 8, e.z) then
        s.target = e.k
        break
      end
    end
  end
  local x, y, z
  if s.target == -1 then
    x, y, z = game.hunter_pos(0)
  elseif s.target then
    x, y, z = game.enemy(s.target)
    y = y and y + (MIDDLE[creatures[s.target].kind] or 0)
  end
  local buttons, sx, sy = 0, 0, 0
  if x then
    local bx, by, dist = aim(ex, ey, ez, v, x, y, z)
    sx = math.floor(math.max(-80, math.min(80, bx * 600)))
    sy = math.floor(math.max(-80, math.min(80, by * 700)))
    if bx * bx + by * by < 0.03 then
      buttons = Z
      -- One picture every 30 frames for a kind that the roll lacks, and else few enough for the film to last.
      local c = creatures[s.target]
      local wait = (not c or not s.roll[kindIndex[c.kind]]) and 30 or 80
      if f >= (s.shotAt or 0) + wait + p * 3 and s.mark == 2 and dist < 450 then
        buttons = Z | A
        s.shotAt = f
      end
    end
  elseif s.turn > 0.1 or s.turn < -0.1 or s.tilt > 0.1 or s.tilt < -0.1 then
    -- Nothing to see: back to the path's direction.
    sx = math.floor(math.max(-80, math.min(80, -s.turn * 80)))
    sy = math.floor(math.max(-80, math.min(80, -s.tilt * 80)))
  end
  local t = (f + p * 60) % 240
  if t == 0 then
    buttons = buttons | B
  elseif t == 60 then
    buttons = buttons | R
  elseif t == 120 then
    buttons = buttons | C_UP
  end
  game.press(p, buttons, sx, sy)
end

local function botMenu(f)
  local first = nil
  for p = 0, 15 do
    if players[p] and game.bot(p) then
      first = first or p
      if mode ~= "count" and mode ~= "ride" then
        game.press(p)
      end
    end
  end
  if not first or going then
    return
  end
  if mode == "report" then
    botRode = true
    game.press(first, (f - modeAt) % 60 == 59 and A or 0)
  elseif mode == "album" then
    game.press(first, (f - modeAt) % 12 == 6 and B or 0)
  elseif mode == "menu" and f - modeAt >= 30 and (f - modeAt) % 8 == 0 then
    local want = course or 1
    if botRode or not course then
      want = courseOpen(want % #COURSES + 1) and want % #COURSES + 1 or 1
    end
    game.press(first, sel == want and A or R)
  end
end

local function ridePlayer(p, s, dist, f)
  local rx, ry, rz = railAt(dist)
  if s.cam ~= (s.now & Z ~= 0) then
    s.cam = not s.cam
    -- The list of controls would lie over the frame.
    game.legend_show(p, not s.cam)
  end
  local sx, sy = game.stick(p)
  if sx then
    local rate = s.cam and TURN_FINE or TURN
    if sx > 8 or sx < -8 then
      s.turn = s.turn + sx / 80 * rate
    end
    if sy > 8 or sy < -8 then
      s.tilt = s.tilt + sy / 80 * rate * 0.7
    end
    if s.turn > 3.1415927 then
      s.turn = s.turn - 6.2831853
    elseif s.turn < -3.1415927 then
      s.turn = s.turn + 6.2831853
    end
    if s.tilt > TILT_MAX then
      s.tilt = TILT_MAX
    elseif s.tilt < -TILT_MAX then
      s.tilt = -TILT_MAX
    end
  end
  if pressed(p, s, C_DOWN) then
    s.turn, s.tilt = 0, 0
  end
  local v = viewOf(s, dist)
  if s.wait > 0 then
    s.wait = s.wait - 1
  end
  s.flash = false
  local ex, ey, ez = rx, ry, rz
  if mode == "ride" then
    if s.cam and pressed(p, s, A) and s.film > 0 then
      s.film = s.film - 1
      s.flash = true
      local shot = scorePicture(inFrame(ex, ey, ez, v), ex, ey, ez)
      s.mark = shot and shot.times or 0
      local noise = shot and "select" or "bad"
      if shot then
        game.log("photo-safari: player " .. (p + 1) .. " " .. KINDS[shot.i][2] .. " size " .. shot.size .. " pose "
                 .. shot.pose .. " *" .. shot.times .. " same kind " .. shot.others .. " score " .. shot.score)
      else
        game.log("photo-safari: player " .. (p + 1) .. " no subject")
      end
      local text = shot and KINDS[shot.i][2] .. " " .. shot.score or "0"
      if shot and (not s.roll[shot.i] or shot.score > s.roll[shot.i].score) then
        s.roll[shot.i] = shot
        s.score = rollScore(s)
        if shot.score > best(shot.i) then
          text = text .. "   NEW BEST"
          noise = "good"
        end
      end
      game.show(p, text, 30)
      sound(p, noise)
    elseif not s.cam then
      s.mark = 0
    elseif (f + p) % 4 == 0 then
      local main = subject(inFrame(ex, ey, ez, v), ex, ey, ez)
      s.mark = main and (centered(main) and 2 or 1) or 0
    end
    if pressed(p, s, B) and s.item > 0 and s.wait == 0 then
      for step = 2, 20 do
        local far = step * 20
        local tx, ty, tz = ex + v.fx * far, ey + v.fy * far, ez + v.fz * far
        local g = game.ground(tx, ty + 60, tz)
        if g and (g >= ty or step == 20) then
          landings[#landings + 1] = {item = s.item, x = tx, y = g, z = tz, at = f + THROW_FRAMES}
          s.wait = 40
          break
        end
      end
    end
    if pressed(p, s, R) and s.item > 0 then
      nextItem(s)
    end
    if (pressed(p, s, C_UP) or pressed(p, s, L)) and itemOpen(3) and s.wait == 0 then
      s.wait = 100
      whistled = true
      sound(p, "life")
      for k = 0, game.enemy_count() - 1 do
        local c = creatures[k]
        if c and c.state == "idle" then
          local cx, cy, cz = game.enemy(k)
          if cx and (cx - ex) * (cx - ex) + (cz - ez) * (cz - ez) < WHISTLE_NEAR * WHISTLE_NEAR then
            setState(c, "dance")
          end
        end
      end
    end
  end
  s.sat = (s.sat or 0) + 1
  game.place(p, rx, ry - (s.sat > SEAT_FRAMES and SEAT_LOW or SEAT), rz)
  game.camera(p, ex, ey, ez, ex + v.fx * 100, ey + v.fy * 100, ez + v.fz * 100)
  s.last = {rx, ry, rz}
  if game.bot(p) then
    if mode == "ride" then
      botRide(p, s, ex, ey, ez, v, f)
    else
      game.press(p)
    end
  end
end

local function rideFrame(f)
  local dist = 0
  if mode == "count" then
    local left = COUNTDOWN - (f - modeAt)
    if left % 20 == 0 and left > 0 then
      for p = 0, 15 do
        if players[p] then
          game.show(p, "" .. left // 20, 20)
        end
      end
      sound(-1, "tick")
    end
    if left <= 0 then
      mode, modeAt = "ride", f
      sound(-1, "start")
    end
  else
    dist = railDist(math.min(1, (f - modeAt) / rideFrames()))
  end
  for p = 0, 15 do
    local s = players[p]
    if s then
      ridePlayer(p, s, dist, f)
    end
  end
  for n = #landings, 1, -1 do
    if f >= landings[n].at then
      land(landings[n])
      table.remove(landings, n)
    end
  end
  if bait then
    bait.t = bait.t - 1
    if bait.t <= 0 then
      game.remove_pickup(bait.pk)
      bait = nil
    end
  end
  for k = 0, game.enemy_count() - 1 do
    local c = creatures[k]
    if c then
      stepCreature(c)
      if c.state == "idle" then
        keepAway(c)
      end
    end
  end
  -- The dark glove shows once in a ride's last third, to players who have whistled.
  if mode == "ride" and whistled and not darkDone and dist > railLen * 0.66 and f % 5 == 0 then
    local x, y, z, dx, dz = railAt(dist + 330)
    local ex, ey, ez = railAt(dist + 100)
    for side = -120, 120, 240 do
      local px, pz = x - dz * side, z + dx * side
      local g = game.ground(px, y, pz)
      if g and not darkDone and not blocked(ex, ey, ez, px, g + 15, pz) then
        game.hunter(0, 1, px, g, pz, 1200)
        darkDone, darkUntil = true, f + 200
      end
    end
  end
  if darkUntil and f >= darkUntil then
    game.hunter(0)
    darkUntil = nil
  end
  drawRide()
  if mode == "ride" and f - modeAt >= rideFrames() then
    endRide()
  end
end

local function menuFrame()
  local move = 0
  if anyPressed(R) then
    move = 1
  elseif anyPressed(L) then
    move = -1
  end
  if move ~= 0 then
    sel = (sel - 1 + move) % 7 + 1
    sound(-1, "tick")
    drawMenu()
  end
  if anyPressed(A) then
    sound(-1, (sel == 7 or courseOpen(sel)) and "select" or "bad")
    if sel == 7 then
      setMode("album")
    elseif courseOpen(sel) then
      if sel == course then
        starting = true
      else
        going, goingAt = sel, game.frame()
        adds[#adds + 1] = {15, sel - (game.session(15) or 0)}
      end
    end
  end
end

function on_join(p)
  players[p] = {film = 0, roll = {}, cam = false, wait = 0, item = 0, now = 0, was = 0, turn = 0, tilt = 0, score = 0,
                mark = 0}
  local ride = mode == "count" or mode == "ride"
  if ride then
    players[p].film = film()
    nextItem(players[p])
  end
  game.freeze(p, true)
  game.legend_show(p, true)
  if ride then
    game.disguise(p, game.props() - 1)
  end
end

function on_leave(p)
  players[p] = nil
end

function on_frame()
  local f = game.frame()
  if f == 1 then
    game.no_hurt(true)
    game.view("no_hud")
    game.lock_exit(true)
    game.checkpoints(false)
    game.hide_names(true)
    if game.tips then
      game.tips(false)
    end
  end
  sendAdds()
  for p = 0, 15 do
    local s = players[p]
    if s then
      s.was, s.now = s.now, game.buttons(p) or 0
      if not s.home and f >= OPENING - 1 then
        local x, y, z = game.pos(p)
        if x then
          s.home = {x, y, z}
        end
      end
    end
  end
  botMenu(f)
  if going then
    -- The course goes with the players in the session's value 15: the ride starts when they are there.
    if game.session(15) ~= going and f < goingAt + 40 then
      return
    end
    -- The screens are black until the players leave. In a game without game.to_level only game.pod_next moves them, and
    -- the host takes it only while a pod race is on. The race never starts: the players leave within a few frames.
    for p = 0, 15 do
      if players[p] then
        game.blind(p, true)
      end
    end
    clearBoard()
    legend({})
    if game.to_level then
      game.to_level(COURSES[going].level)
    else
      game.pod(true)
      game.pod_next(COURSES[going].level)
    end
    return
  end
  if course and f >= OPENING and not plan then
    -- Every ride has its own creatures: the draws start at a place that the session's seed and its clock give.
    for _ = 1, (game.seed() ~ game.clock()) % 997 do
      game.random()
    end
    plan = {step = "path"}
  elseif plan and plan.step ~= "done" then
    planStep()
  end
  if mode == "wait" then
    if f >= OPENING then
      local to = game.session(15) or 0
      if to ~= 0 then
        adds[#adds + 1] = {15, -to}
      end
      starting = course ~= nil and to == course
      setMode("menu")
      if starting then
        clearBoard()
        legend({})
      end
    end
  elseif starting then
    if plan and plan.step == "done" then
      startRide()
    end
  elseif mode == "menu" then
    menuFrame()
  elseif mode == "album" then
    if anyPressed(A) then
      page = page + 1
      drawAlbum()
    elseif anyPressed(B) then
      setMode("menu")
    end
  elseif mode == "count" or mode == "ride" then
    rideFrame(f)
  elseif mode == "report" then
    for p = 0, 15 do
      local s = players[p]
      if s and s.last then
        game.place(p, s.last[1], s.last[2] - SEAT_LOW, s.last[3])
      end
    end
    if anyPressed(A) then
      page = page + 1
      if page > reportPages() then
        setMode("menu")
        plan = {step = "clear"}
      else
        drawReport()
        sound(-1, page == reportPages() and #unlocked > 0 and "life" or report[page] and report[page].new and "good"
                  or "tick")
      end
    end
  end
end

function on_session()
  if mode == "menu" and not starting and not going then
    drawMenu()
  end
end
