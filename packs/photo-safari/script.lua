-- Photo Safari: a ride on a set path through a level, with a camera and a roll of film. The players take pictures
-- of the level's creatures. Each picture gets a score for size, pose and how well it is centered. The best picture
-- of each kind goes into an album that lasts for the session. The album opens more courses and three items.
--
-- The script holds each player's camera (game.camera). The camera sits on the path and turns with it. The stick
-- (game.stick) turns the camera from the path's direction. On the ride each player is a prop under the camera: a
-- prop's glove can't die.

-- The courses: a level each, and the kinds the album needs before the course opens.
local COURSES = {
  {level = 10, name = "ATLANTIS", need = 0},
  {level = 15, name = "CARNIVAL", need = 2},
  {level = 20, name = "PIRATES", need = 4},
  {level = 25, name = "PREHISTORIC", need = 6},
  {level = 30, name = "FORTRESS", need = 8},
  {level = 35, name = "SPACE", need = 10},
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
-- The kinds that game.spawn_enemy takes.
local PLAIN = {
  [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [12] = true, [13] = true, [15] = true, [16] = true,
  [17] = true, [18] = true, [19] = true, [20] = true, [21] = true, [22] = true, [23] = true, [24] = true,
  [25] = true, [26] = true, [27] = true, [28] = true, [29] = true, [30] = true, [43] = true, [44] = true,
  [45] = true, [47] = true, [48] = true, [49] = true, [50] = true, [51] = true, [52] = true, [53] = true,
  [54] = true, [55] = true,
}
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
local GAP = 45           -- units between two players' seats on the path
local RAIL_UP = 45       -- the path's height over the garibs it follows
local RAIL_LEG = 4000    -- the longest step from one group of garibs to the next
local RAIL_LONG = 7000   -- the path takes no more garibs once it is this long
local SEAT = 35          -- the prop's glove under the camera
local AHEAD = 140        -- the camera looks at the path this far ahead
local TURN = 0.07        -- the stick's fastest turn in a frame, in radians
local TURN_FINE = 0.03   -- the same with the viewfinder up
local TILT_MAX = 0.7     -- the camera tilts this far up and down, in radians
local FRAME_X = 0.373    -- the picture's half width, as a slope from the view's middle
local FRAME_Y = 0.252    -- its half height
local CENTER = 0.012     -- a subject this near the middle, as a squared slope, is centered
local FAR = 900          -- no subject is farther
local THROW = 200        -- how far an item flies
local THROW_FRAMES = 12
local BAIT_FRAMES = 200
local BAIT_NEAR = 260
local POP_NEAR = 230
local WHISTLE_NEAR = 330
local POSE = {idle = 200, lured = 300, feed = 500, flee = 400, dance = 700, jump = 1000}
local POSE_NAME = {idle = "", lured = "CURIOUS", feed = "FEEDING", flee = "RUNNING", dance = "DANCING",
                   jump = "JUMPING"}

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
local going = nil     -- the level a chosen course is in, until the players are there
local players = {}    -- by player: the seat, the film, the roll and the camera
local seats = 0
local rail = nil      -- the path: points with their distance from the start
local railLen = 0
local creatures = {}  -- by enemy number
local hidden = {}     -- creatures that wait for a popper
local spawned = false
local kindsHere = {}
local landings = {}   -- items in the air
local bait = nil
local baitKind = nil
local whistled = false
local darkUntil = nil
local darkDone = false
local report = {}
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
  local v = game.session(13 + (i - 1) // 3) or 0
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

-- ---- The path. It follows the level's garibs: groups of garibs, taken from the start by the nearest next group,
-- joined by a smooth curve above them.

local function buildRail(sx, sy, sz)
  local groups = {}
  for k = 0, game.garib_count() - 1 do
    local x, y, z = game.garib(k)
    if x then
      local found = nil
      for _, g in ipairs(groups) do
        local dx, dy, dz = x - g.x / g.n, y - g.y / g.n, z - g.z / g.n
        if dx * dx + dy * dy + dz * dz < 180 * 180 then
          found = g
          break
        end
      end
      if found then
        found.x, found.y, found.z, found.n = found.x + x, found.y + y, found.z + z, found.n + 1
      else
        groups[#groups + 1] = {x = x, y = y, z = z, n = 1}
      end
    end
  end
  local pts = {{sx, sy + RAIL_UP, sz}}
  local cx, cy, cz = sx, sy, sz
  local long = 0
  while long < RAIL_LONG do
    local near, nearD = nil, RAIL_LEG * RAIL_LEG
    for i, g in ipairs(groups) do
      if not g.used then
        local dx, dy, dz = g.x / g.n - cx, g.y / g.n - cy, g.z / g.n - cz
        local d = dx * dx + dy * dy * 4 + dz * dz
        if d < nearD then
          near, nearD = i, d
        end
      end
    end
    if not near then
      break
    end
    local g = groups[near]
    g.used = true
    long = long + ((g.x / g.n - cx) ^ 2 + (g.y / g.n - cy) ^ 2 + (g.z / g.n - cz) ^ 2) ^ 0.5
    cx, cy, cz = g.x / g.n, g.y / g.n, g.z / g.n
    if nearD > 60 * 60 then
      pts[#pts + 1] = {cx, cy + RAIL_UP, cz}
    end
  end
  local ex, ey, ez = game.exit_pos()
  if ex then
    local dx, dy, dz = ex - cx, ey - cy, ez - cz
    local d = dx * dx + dy * dy + dz * dz
    if long < RAIL_LONG and d < RAIL_LEG * RAIL_LEG and d > 60 * 60 then
      pts[#pts + 1] = {ex, ey + RAIL_UP, ez}
    end
  end
  if #pts < 3 then
    -- A level without garibs: a circle round the start.
    pts = {}
    for i = 0, 12 do
      local a = i * 6.2831853 / 12
      pts[#pts + 1] = {sx + 300 * math.sin(a) - 0, sy + 70, sz + 300 * math.cos(a) - 300}
    end
  end
  -- The curve through the points (a Catmull-Rom spline), a point about every 25 units.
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
  -- Keep the path over the ground, then even out its height.
  for _, q in ipairs(out) do
    local g = game.ground(q[1], q[2] + 50, q[3])
    if g and q[2] - g < 40 then
      q[2] = g + 40
    end
  end
  local ys = {}
  for i = 1, #out do
    local sum, cnt = 0, 0
    for j = i - 3, i + 3 do
      if out[j] then
        sum, cnt = sum + out[j][2], cnt + 1
      end
    end
    ys[i] = sum / cnt
  end
  local d = 0
  for i = 1, #out do
    if ys[i] > out[i][2] then
      out[i][2] = ys[i]
    end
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

-- ---- The creatures: the level's own enemies, and more of their kinds beside the path.

local function addCreature(k, kind)
  local x, y, z = game.enemy(k)
  if x and kindIndex[kind] then
    creatures[k] = {k = k, kind = kind, state = "idle", t = 0, x = x, y = y, z = z, hx = x, hy = y, hz = z}
  end
end

local function setCreatures()
  creatures = {}
  local seen = {}
  kindsHere = {}
  for k = 0, game.enemy_count() - 1 do
    local x, y, z, kind, alive = game.enemy(k)
    if x and alive then
      addCreature(k, kind)
      if PLAIN[kind] and not seen[kind] then
        seen[kind] = true
        kindsHere[#kindsHere + 1] = kind
      end
    end
  end
  if spawned or #kindsHere == 0 then
    return
  end
  spawned = true
  table.sort(kindsHere)
  local room = 30 - game.enemy_count()
  local n = room < 14 and room or 14
  for i = 1, n do
    local x, y, z, dx, dz = railAt(railLen * (i - 0.3) / n)
    local side = (i % 2 == 0) and 1 or -1
    local kind = kindsHere[(i - 1) % #kindsHere + 1]
    for try = 1, 2 do
      local lat = 110 + (i * 37) % 70
      local px, pz = x + dz * lat * side, z - dx * lat * side
      local g = game.ground(px, y, pz)
      if g and y - g < 200 then
        if i % 4 == 0 then
          hidden[#hidden + 1] = {kind = kind, x = px, y = g + 12, z = pz}
        else
          local k = game.spawn_enemy(kind, px, g + 12, pz)
          if k then
            addCreature(k, kind)
          end
        end
        break
      end
      side = -side
    end
  end
end

local function setState(c, state, tx, tz)
  local x, y, z, _, alive = game.enemy(c.k)
  if not x or not alive then
    return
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
    game.move_enemy(c.k, x + 18 * math.sin(a), c.base + 10 * math.sin(a * 2) * math.sin(a * 2), z + 18 * math.cos(a))
    if c.t >= 100 then
      c.state = "idle"
      game.move_enemy(c.k, x, c.base, z)
    end
    return
  end
  game.move_enemy(c.k, c.x, y, c.z)
end

-- A creature that hunts a glove would sit in the camera. It stays KEEP units from every seat, and within ROAM of
-- its first place.
local KEEP, ROAM = 120, 700

local function keepAway(c)
  local x, y, z, _, alive = game.enemy(c.k)
  if not x or not alive then
    return
  end
  if (x - c.hx) * (x - c.hx) + (z - c.hz) * (z - c.hz) > ROAM * ROAM then
    game.move_enemy(c.k, c.hx, c.hy, c.hz)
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
        game.move_enemy(c.k, s.last[1] + dx / m * KEEP, y, s.last[3] + dz / m * KEEP)
        return
      end
    end
  end
end

-- ---- A picture.

-- Everything in the picture's frame, from an eye with the view v: each with its slopes from the middle. v holds
-- the view's forward, right and up directions.
local function inFrame(ex, ey, ez, v)
  local list = {}
  local function try(kind, state, x, y, z)
    local rx, ry, rz = x - ex, y - ey, z - ez
    local fwd = rx * v.fx + ry * v.fy + rz * v.fz
    if fwd < 25 then
      return
    end
    local dist = (rx * rx + ry * ry + rz * rz) ^ 0.5
    if dist > FAR then
      return
    end
    local sx = (rx * v.rx + rz * v.rz) / fwd
    local sy = (rx * v.ux + ry * v.uy + rz * v.uz) / fwd
    if DEBUG then
      game.log(string.format("photo-safari: kind %d %s far %.0f across %.2f up %.2f", kind, state, dist, sx, sy))
    end
    if sx > -FRAME_X and sx < FRAME_X and sy > -FRAME_Y and sy < FRAME_Y then
      -- Ground between the eye and the subject hides it.
      for s = 1, 3 do
        local t = s / 4
        local g = game.ground(ex + rx * t, ey + ry * t + 60, ez + rz * t)
        if g and g > ey + ry * t + 12 then
          return
        end
      end
      list[#list + 1] = {kind = kind, state = state, dist = dist, off = sx * sx + sy * sy}
    end
  end
  for k, c in pairs(creatures) do
    local x, y, z, _, alive = game.enemy(k)
    if x and alive then
      try(c.kind, c.state, x, y, z)
    end
  end
  local hx, hy, hz = game.hunter_pos(0)
  if hx then
    try(-1, "idle", hx, hy + 15, hz)
  end
  return list
end

-- The picture's score: the subject is the one nearest the middle.
local function scorePicture(list)
  local main = nil
  for _, s in ipairs(list) do
    if not main or s.off < main.off then
      main = s
    end
  end
  if not main then
    return nil
  end
  local size = math.floor(9000 / main.dist) * 10
  if size > 1000 then
    size = 1000
  end
  local pose = main.kind == -1 and 2000 or POSE[main.state]
  local others = 0
  for _, s in ipairs(list) do
    if s ~= main and s.kind == main.kind and others < 450 then
      others = others + 150
    end
  end
  local times = main.off < CENTER and 2 or 1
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

local function drawReport()
  clearBoard()
  local r = report[page]
  if r then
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

-- The ride's HUD: each player's film and item, and the camera's frame while it is up.
local function drawRide(flash)
  local count = 0
  for p = 0, 15 do
    if players[p] then
      count = count + 1
    end
  end
  local sig = flash and "F" or ""
  for p = 0, 15 do
    local s = players[p]
    if s then
      sig = sig .. p .. ":" .. s.film .. ":" .. s.item .. (s.cam and "c" or "-")
    end
  end
  if sig == hudSig then
    return
  end
  hudSig = sig
  game.hud_clear()
  for p = 0, 15 do
    local s = players[p]
    if s then
      local text = "FILM " .. s.film
      if s.item > 0 then
        text = text .. "   " .. ITEM_NAME[s.item]
      end
      game.hud_text(p, 160, 228, text, s.film > 0 and 0xFFD040 or 0xFF6050)
      game.hud_text(p, 160, 120, "+", 0xFFFFFF)
      if s.cam then
        if count <= 4 then
          game.hud_box(p, 160, 47, 216, 2, 0xFFFFFF, 200)
          game.hud_box(p, 160, 193, 216, 2, 0xFFFFFF, 200)
          game.hud_box(p, 52, 120, 2, 146, 0xFFFFFF, 200)
          game.hud_box(p, 268, 120, 2, 146, 0xFFFFFF, 200)
        end
      end
    end
  end
  if flash then
    game.hud_box(-1, 160, 120, 320, 240, 0xFFFFFF, 150)
  end
end

-- ---- The modes.

local function setMode(m)
  mode, modeAt = m, game.frame()
  hudSig = ""
  game.hud_clear()
  page = 1
  -- The report keeps the ride's view, from the path's end.
  local ride = m == "count" or m == "ride" or m == "report"
  for p = 0, 15 do
    local s = players[p]
    if s then
      game.freeze(p, m ~= "count" and m ~= "ride")
      game.legend_show(p, true)
      -- On the ride a player is a prop. A prop's glove is a ghost: it can't die, and it answers the stick in the air.
      if ride then
        game.disguise(p, game.props() - 1)
      else
        game.disguise(p)
      end
      if not ride and s.last then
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
  local first = nil
  for p = 0, 15 do
    if players[p] and players[p].home then
      first = first or players[p].home
    end
  end
  if not first then
    return
  end
  if not rail then
    buildRail(first[1], first[2], first[3])
    game.log("photo-safari: a path of " .. math.floor(railLen) .. " units, " .. #rail .. " points")
  end
  setCreatures()
  landings, bait, whistled, darkUntil, darkDone = {}, nil, false, nil, false
  for p = 0, 15 do
    local s = players[p]
    if s then
      s.film, s.roll, s.cam, s.last, s.wait, s.item, s.turn, s.tilt = film(), {}, false, nil, 0, 0, 0, 0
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
  for _, c in pairs(creatures) do
    c.state = "idle"
  end
  setMode("report")
end

-- An item lands: the bait draws the creatures near it, the popper makes them jump and run.
local function land(l)
  game.log("photo-safari: " .. ITEM_NAME[l.item] .. " lands")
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
    for _, c in pairs(creatures) do
      if c.state == "idle" then
        local x, y, z = game.enemy(c.k)
        if x and (x - l.x) * (x - l.x) + (z - l.z) * (z - l.z) < BAIT_NEAR * BAIT_NEAR then
          setState(c, "lured")
        end
      end
    end
  else
    for n = #hidden, 1, -1 do
      local h = hidden[n]
      if (h.x - l.x) * (h.x - l.x) + (h.z - l.z) * (h.z - l.z) < BAIT_NEAR * BAIT_NEAR then
        local k = game.spawn_enemy(h.kind, h.x, h.y, h.z)
        if k then
          addCreature(k, h.kind)
        end
        table.remove(hidden, n)
      end
    end
    for _, c in pairs(creatures) do
      local x, y, z = game.enemy(c.k)
      if x and (x - l.x) * (x - l.x) + (z - l.z) * (z - l.z) < POP_NEAR * POP_NEAR then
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
  local hx, hz = bx * c + bz * n, bz * c - bx * n
  local tc, tn = math.cos(s.tilt), math.sin(s.tilt)
  return {fx = hx * tc, fy = tn, fz = hz * tc, rx = hz, rz = -hx, ux = -hx * tn, uy = tc, uz = -hz * tn}
end

-- ---- The computer's players (the Debug menu's Bots). On the ride a bot turns its camera to the nearest creature
-- and takes a picture when the creature is near the middle. It throws its item and whistles now and then. On the
-- menu the first bot starts this level's ride, and after a ride the next open course.
local botRode = false

local function botRide(p, s, ex, ey, ez, v, f)
  local bestD, bx, by
  for k in pairs(creatures) do
    local x, y, z, _, alive = game.enemy(k)
    if x and alive then
      local rx, ry, rz = x - ex, y - ey, z - ez
      local d = rx * rx + ry * ry + rz * rz
      if d < FAR * FAR and (not bestD or d < bestD) then
        local fwd = rx * v.fx + ry * v.fy + rz * v.fz
        local across, up = rx * v.rx + rz * v.rz, rx * v.ux + ry * v.uy + rz * v.uz
        if fwd > 25 then
          bestD, bx, by = d, across / fwd, up / fwd
        else
          bestD, bx, by = d, across < 0 and -1 or 1, 0
        end
      end
    end
  end
  local buttons, sx, sy = 0, 0, 0
  if bestD then
    sx = math.floor(math.max(-80, math.min(80, bx * 300)))
    sy = math.floor(math.max(-80, math.min(80, by * 300)))
    if bx * bx + by * by < 0.02 then
      buttons = Z
      if (f + p * 7) % 60 == 0 then
        buttons = Z | A
      end
    end
  end
  if buttons == 0 and (f + p * 60) % 240 == 0 then
    buttons = B
  elseif buttons == 0 and (f + p * 60) % 240 == 120 then
    buttons = C_UP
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
    game.press(first, (f - modeAt) % 12 == 6 and A or 0)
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
  local d = dist - s.seat * GAP
  local rx, ry, rz = railAt(d)
  s.cam = s.now & Z ~= 0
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
  local v = viewOf(s, d)
  if s.wait > 0 then
    s.wait = s.wait - 1
  end
  local flash = false
  local ex, ey, ez = rx, ry, rz
  if mode == "ride" then
    if s.cam and pressed(p, s, A) and s.film > 0 then
      s.film = s.film - 1
      flash = true
      local shot = scorePicture(inFrame(ex, ey, ez, v))
      if shot then
        game.log("photo-safari: player " .. (p + 1) .. " " .. KINDS[shot.i][2] .. " size " .. shot.size .. " pose "
                 .. shot.pose .. " *" .. shot.times .. " same kind " .. shot.others .. " score " .. shot.score)
      else
        game.log("photo-safari: player " .. (p + 1) .. " no subject")
      end
      game.show(p, shot and (KINDS[shot.i][2] .. " " .. shot.score) or "", 30)
      if shot and (not s.roll[shot.i] or shot.score > s.roll[shot.i].score) then
        s.roll[shot.i] = shot
      end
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
      for _, c in pairs(creatures) do
        if c.state == "idle" then
          local cx, cy, cz = game.enemy(c.k)
          if cx and (cx - ex) * (cx - ex) + (cz - ez) * (cz - ez) < WHISTLE_NEAR * WHISTLE_NEAR then
            setState(c, "dance")
          end
        end
      end
    end
  end
  game.place(p, rx, ry - SEAT, rz)
  game.camera(p, ex, ey, ez, ex + v.fx * 100, ey + v.fy * 100, ez + v.fz * 100)
  s.last = {rx, ry, rz}
  if mode == "ride" and game.bot(p) then
    botRide(p, s, ex, ey, ez, v, f)
  end
  return flash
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
    end
    if left <= 0 then
      mode, modeAt = "ride", f
    end
  else
    dist = (f - modeAt) * railLen / rideFrames()
  end
  local flash = false
  for p = 0, 15 do
    local s = players[p]
    if s then
      if ridePlayer(p, s, dist, f) then
        flash = true
      end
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
  for _, c in pairs(creatures) do
    stepCreature(c)
    if c.state == "idle" then
      keepAway(c)
    end
  end
  -- The dark glove shows once in a ride's last third, to players who have whistled.
  if mode == "ride" and whistled and not darkDone and dist > railLen * 0.66 then
    local x, y, z, dx, dz = railAt(dist + 330)
    local px, pz = x + dz * 120, z - dx * 120
    local g = game.ground(px, y, pz)
    if g then
      game.hunter(0, 1, px, g, pz, 1200)
      darkDone, darkUntil = true, f + 200
    end
  end
  if darkUntil and f >= darkUntil then
    game.hunter(0)
    darkUntil = nil
  end
  drawRide(flash)
  if mode == "ride" and dist >= railLen + seats * GAP then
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
    drawMenu()
  end
  if anyPressed(A) then
    if sel == 7 then
      setMode("album")
    elseif courseOpen(sel) then
      if sel == course then
        startRide()
      else
        going = COURSES[sel].level
      end
    end
  end
end

function on_join(p)
  local used = {}
  for q = 0, 15 do
    if players[q] then
      used[players[q].seat] = true
    end
  end
  local seat = 0
  while used[seat] do
    seat = seat + 1
  end
  players[p] = {seat = seat, film = 0, roll = {}, cam = false, wait = 0, item = 0, now = 0, was = 0, turn = 0, tilt = 0}
  if seat + 1 > seats then
    seats = seat + 1
  end
  local ride = mode == "count" or mode == "ride"
  if ride then
    players[p].film = film()
    nextItem(players[p])
  end
  game.freeze(p, not ride)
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
    -- game.pod_next is the only call that moves the players, and the host takes it only while a pod race is on.
    -- The race never starts: the players leave within a few frames.
    game.pod(true)
    game.pod_next(going)
    return
  end
  if mode == "wait" then
    if f >= OPENING then
      setMode("menu")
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
        game.place(p, s.last[1], s.last[2] - SEAT, s.last[3])
      end
    end
    if anyPressed(A) then
      page = page + 1
      if page > #report + 1 then
        setMode("menu")
      else
        drawReport()
      end
    end
  end
end

function on_session()
  if mode == "menu" then
    drawMenu()
  end
end
