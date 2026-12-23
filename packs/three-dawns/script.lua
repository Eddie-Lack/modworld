-- Three Dawns: a time-loop adventure. The sky falls after three days. The players win four crystals from four
-- regions, climb the tower on the last night and beat what waits there. One loop is too short for all of it. A
-- return to the first dawn starts the three days again: it takes the garibs carried and the loop's own progress,
-- and keeps the crystals, the charms and the bank.
--
-- How it is made:
--   - The time is the session's clock (game.clock), which counts on through every level. The session's values hold
--     the loop's start and what slow time and skipped time changed. Every level's script reads the same time.
--   - The town is the hub. The players travel from a menu on L. A region is a path level and then its lair, a boss
--     level. The lair's end gives the region's crystal.
--   - A script can't send players to a level by a call of its own. game.pod_next can, while a pod race is on. The
--     script turns a race on for the few frames of the move, behind a black screen.
--   - Five notes name a place and a time. Each gives a charm, which is kept.

-- The hub's stages are levels 0 to 7. The town is level 0.
local TOWN = 0
local TOWER = 33
local REGIONS = {
  { name = "ATLANTIS", path = 10, lair = 13 },
  { name = "CARNIVAL", path = 15, lair = 18 },
  { name = "PIRATES", path = 20, lair = 23 },
  { name = "PREHISTORIC", path = 25, lair = 28 },
}
local CHARMS = { "SWIFT", "LEAP", "MIGHT", "LUCK", "CALM" }
local SWIFT, LEAP, MIGHT, LUCK, CALM = 1, 2, 3, 4, 5

-- The session's values.
local START = 0   -- the session's clock at the loop's first dawn, plus 1; 0 before the first loop
local BACK = 1    -- frames that slow time has given back in this loop
local SLOW = 2    -- the session's clock when slow time began, plus 1; 0 while time runs as usual
local SKIP = 3    -- frames skipped in this loop
local LOOP = 4    -- the loops begun
local KEEP = 5    -- what a return keeps: bits 0 to 3 the crystals, bits 4 to 8 the charms
local BANK = 6    -- the garibs in the bank
local PURSE = 7   -- the garibs carried
local CYCLE = 8   -- what a return takes: bits 0 to 3 the paths walked, bit 4 the lantern
local GO = 9      -- the level the players are on their way to, plus 1; 0 for none
local END = 10    -- 0 the loop runs, 1 the tower is climbed and the time stands, 2 the tower is won
local STOP = 11   -- the loop's time when the tower was climbed
local WORN = 12   -- the charm worn, 1 to 5, or 0
local FALLS = 13  -- the times the sky fell
local AT = 14     -- the level the players are in, plus 1
local LANTERN_BIT = 4
local BANK_GOAL = 60

-- The half days of a loop, from 0: day 1, night 1, day 2, night 2, day 3, night 3.
local NIGHT1, DAY2, NIGHT2, DAY3, NIGHT3 = 1, 2, 3, 4, 5
-- The notes: where, in which half day, what, and the charm. kind is how the script checks it.
local NOTES = {
  { when = "N1", place = "ATLANTIS", what = "BLUE GARIB", charm = SWIFT, level = 10, half = NIGHT1, kind = "garib" },
  { when = "D2", place = "CARNIVAL", what = "PROWLER", charm = LEAP, level = 15, half = DAY2, kind = "enemy" },
  { when = "D3", place = "PIRATES", what = "GATE", charm = MIGHT, level = 20, half = DAY3, kind = "gate" },
  { when = "", place = "TOWN", what = "BANK 60", charm = LUCK, kind = "bank" },
  { when = "N2", place = "PREHISTORIC", what = "LANTERN", charm = CALM, level = 25, half = NIGHT2, kind = "lantern" },
}

local BLUE = 0x4060FF
local L_BUTTON, A_BUTTON, UP, DOWN = 0x0020, 0x8000, 0x0800, 0x0400

-- ---- The session's values, with the requests that the host hasn't added yet
--
-- game.add_session changes a value a few frames later. The script counts what it has asked for, and reads each
-- value with those amounts added.
local base, asked, outbox, quiet = {}, {}, {}, {}
for k = 0, 14 do
  base[k], asked[k], quiet[k] = game.session(k), {}, 0
end

local function val(k)
  local v = base[k]
  for _, d in ipairs(asked[k]) do
    v = v + d
  end
  return v
end

local function add(k, n)
  if n ~= 0 then
    table.insert(asked[k], n)
    table.insert(outbox, { k, n })
    quiet[k] = 0
  end
end

local function set(k, v)
  add(k, v - val(k))
end

local function has(k, bit)
  return (val(k) >> bit) & 1 == 1
end

local function give(k, bit)
  if not has(k, bit) then
    add(k, 1 << bit)
  end
end

-- Sends the requests, and takes each value's change off the amounts asked for, oldest first.
local function sync()
  while outbox[1] and game.add_session(outbox[1][1], outbox[1][2]) do
    table.remove(outbox, 1)
  end
  for k = 0, 14 do
    local v = game.session(k)
    local diff = v - base[k]
    quiet[k] = quiet[k] + 1
    if diff ~= 0 then
      quiet[k] = 0
      while diff ~= 0 and asked[k][1] do
        diff = diff - table.remove(asked[k], 1)
      end
      base[k] = v
    elseif quiet[k] > 200 and asked[k][1] and #outbox == 0 then
      -- Amounts that summed to nothing changed nothing.
      asked[k] = {}
    end
  end
end

-- ---- The time

local level = game.level()
local function is_town(l)
  return l <= 7
end
local inTown = is_town(level)

local function day_length()
  return game.option(0, "DAY LENGTH", 6, 2, 18, 2, "MIN") * 1200
end

local function crystals_needed()
  return game.option(1, "CRYSTALS", 4, 1, 4, 1)
end

local function stalker_on()
  return game.option(2, "NIGHT STALKER", 1, 0, 1, 1, "OFF|ON") == 1
end

-- The loop's time in frames, from the first dawn.
local function elapsed()
  if val(END) > 0 then
    return val(STOP)
  end
  local start = val(START)
  if start == 0 then
    return 0
  end
  local now = game.clock() + 1
  local e = now - start + val(SKIP) - val(BACK)
  local slow = val(SLOW)
  if slow > 0 then
    e = e - (now - slow) // 2
  end
  return math.max(e, 0)
end

local function half_of(e)
  return math.min(e * 2 // day_length(), 5)
end

local function clock_text(e)
  local len = day_length()
  local minutes = (e % len) * 1440 // len
  local hour = (6 + minutes // 60) % 24
  return string.format("%02d:%02d", hour, minutes % 60 // 10 * 10)
end

local function hours_left(e)
  local len = day_length()
  return math.max((3 * len - e) * 24 // len, 0)
end

local function crystal_count()
  local n = 0
  for r = 1, 4 do
    if has(KEEP, r - 1) then
      n = n + 1
    end
  end
  return n
end

local function has_charm(c)
  return has(KEEP, 3 + c)
end

local function players()
  local list = {}
  for p = 0, 15 do
    if game.has_player(p) then
      list[#list + 1] = p
    end
  end
  return list
end

local function show_all(text, frames)
  for _, p in ipairs(players()) do
    game.show(p, text, frames or 80)
  end
end

local function give_charm(c)
  if not has_charm(c) then
    give(KEEP, 3 + c)
    show_all("CHARM: " .. CHARMS[c], 100)
  end
end

-- ---- Travel

local function travel(to)
  set(GO, to + 1)
end

local function same_place(a, b)
  return a == b or (is_town(a) and is_town(b))
end

-- The return to the first dawn. fell is true when the sky fell.
local function dawn(fell)
  set(START, game.clock() + 1)
  set(BACK, 0)
  set(SLOW, 0)
  set(SKIP, 0)
  set(PURSE, 0)
  set(CYCLE, 0)
  set(END, 0)
  set(STOP, 0)
  add(LOOP, 1)
  if fell then
    add(FALLS, 1)
  end
  if inTown then
    for _, p in ipairs(players()) do
      game.to_start(p)
    end
  else
    travel(TOWN)
  end
end

-- The players have reached the end of a level.
local function complete(l)
  for r, region in ipairs(REGIONS) do
    if l == region.path then
      give(CYCLE, r - 1)
      travel(has(KEEP, r - 1) and TOWN or region.lair)
      return
    elseif l == region.lair then
      if not has(KEEP, r - 1) then
        give(KEEP, r - 1)
        show_all("CRYSTAL " .. crystal_count() .. "/" .. crystals_needed(), 100)
      end
      travel(TOWN)
      return
    end
  end
  if l == TOWER and val(END) == 1 then
    add(END, 1)
  end
  travel(TOWN)
end

-- The first frame with the session's values: where the players came from decides what happened.
local arrived = false
local function arrive()
  arrived = true
  local from, go = val(AT) - 1, val(GO)
  if go > 0 and same_place(go - 1, level) then
    set(GO, 0)
  elseif go == 0 and from >= 0 and not same_place(from, level) then
    -- An exit that the script didn't stop led here.
    complete(from)
  end
  set(AT, level + 1)
  if val(START) == 0 then
    set(START, game.clock() + 1)
    add(LOOP, 1)
  end
end

-- ---- The notes

local noteNow = nil      -- this level's note
local markGarib = nil    -- the garib of a note, by its number
local markWas = false    -- it could be taken in the frame before
local markX, markY, markZ = 0, 0, 0
local prowler = nil      -- the note's enemy, by its number
local prowlerTried = false
local tinted = false
for _, note in ipairs(NOTES) do
  if note.level == level then
    noteNow = note
  end
end

-- The garib at the middle of the level's garibs, by its distance from where the first player starts.
local function pick_garib()
  local list = players()
  if markGarib or not list[1] then
    return
  end
  local sx, sy, sz = game.checkpoint(list[1])
  if not sx then
    sx, sy, sz = game.pos(list[1])
  end
  local far = {}
  for k = 0, game.garib_count() - 1 do
    local x, y, z, there = game.garib(k)
    if x and there then
      far[#far + 1] = { k, (x - sx) * (x - sx) + (y - sy) * (y - sy) + (z - sz) * (z - sz) }
    end
  end
  if #far == 0 then
    return
  end
  table.sort(far, function(a, b)
    if a[2] ~= b[2] then
      return a[2] < b[2]
    end
    return a[1] < b[1]
  end)
  markGarib = far[(#far + 1) // 2][1]
  markX, markY, markZ = game.garib(markGarib)
  markWas = true
end

local function note_done(note)
  if note.kind == "lantern" then
    if not has(CYCLE, LANTERN_BIT) then
      give(CYCLE, LANTERN_BIT)
      show_all("LANTERN", 100)
    end
  else
    give_charm(note.charm)
  end
end

local function note_open(note)
  if note.kind == "lantern" then
    return not has_charm(note.charm) and not has(CYCLE, LANTERN_BIT)
  end
  return not has_charm(note.charm)
end

-- A note's enemy: the first of the level's own kinds that the level takes, above the marked garib.
local function send_prowler()
  prowlerTried = true
  for k = 0, game.enemy_count() - 1 do
    local _, _, _, kind = game.enemy(k)
    if kind then
      prowler = game.spawn_enemy(kind, markX, markY + 30, markZ)
      if prowler then
        return
      end
    end
  end
end

local function notes_frame(half)
  if not noteNow then
    return
  end
  pick_garib()
  if not markGarib then
    return
  end
  local active = half == noteNow.half and note_open(noteNow) and val(END) == 0
  local kind = noteNow.kind
  if kind == "enemy" then
    if active and not prowlerTried then
      send_prowler()
    elseif not active and prowler then
      game.remove_enemy(prowler)
      prowler = nil
    end
    -- A level that takes no enemy marks a garib in the enemy's place.
    if prowlerTried and not prowler then
      kind = "garib"
    end
  end
  if kind == "garib" or kind == "lantern" then
    if active ~= tinted then
      tinted = active
      game.tint_garib(markGarib, active and BLUE or 0xFFFFFF)
    end
    local _, _, _, there = game.garib(markGarib)
    if markWas and not there and active then
      note_done(noteNow)
    end
    markWas = there == true
  end
end

function on_enemy_death(k, p)
  if prowler and k == prowler and noteNow and half_of(elapsed()) == noteNow.half then
    prowler = nil
    note_done(noteNow)
  end
end

function on_checkpoint(p)
  if noteNow and noteNow.kind == "gate" and half_of(elapsed()) == noteNow.half and note_open(noteNow) then
    note_done(noteNow)
  end
end

function on_garib(p)
  add(PURSE, val(WORN) == LUCK and 2 or 1)
end

-- ---- The menu on L

local owner = nil       -- the player whose menu is open
local cursor = 1
local sure = false      -- DAWN was chosen once
local held = {}         -- by player: the buttons of the frame before

local function slow_toggle()
  local now, slow = game.clock() + 1, val(SLOW)
  if slow > 0 then
    add(BACK, (now - slow) // 2)
    set(SLOW, 0)
  else
    set(SLOW, now)
  end
end

local function skip()
  local e, part = elapsed(), day_length() // 2
  add(SKIP, (e // part + 1) * part - e)
end

local function next_charm()
  local c = val(WORN)
  for _ = 1, #CHARMS + 1 do
    c = (c + 1) % (#CHARMS + 1)
    if c == 0 or has_charm(c) then
      break
    end
  end
  set(WORN, c)
end

-- The menu's rows now: each a label and what A does.
local function rows()
  local list = {}
  local e = elapsed()
  local half = half_of(e)
  local running = val(END) == 0
  list[#list + 1] = { sure and "DAWN?" or "DAWN", function()
    if sure then
      sure = false
      dawn(false)
    else
      sure = true
    end
  end }
  if running then
    list[#list + 1] = { val(SLOW) > 0 and "TIME: SLOW" or "TIME: NORMAL", slow_toggle }
    if half < NIGHT3 then
      list[#list + 1] = { "SKIP", skip }
    end
  end
  local worn = val(WORN)
  list[#list + 1] = { "CHARM: " .. (worn > 0 and CHARMS[worn] or "NONE"), next_charm }
  if inTown then
    list[#list + 1] = { "BANK " .. val(BANK) .. " + " .. val(PURSE), function()
      add(BANK, val(PURSE))
      set(PURSE, 0)
    end }
    if has(CYCLE, LANTERN_BIT) and not has_charm(CALM) then
      list[#list + 1] = { "LANTERN", function()
        give_charm(CALM)
      end }
    end
    for r, region in ipairs(REGIONS) do
      local to = region.path
      if has(CYCLE, r - 1) and not has(KEEP, r - 1) then
        to = region.lair
      end
      list[#list + 1] = { "GO " .. region.name .. (has(KEEP, r - 1) and " *" or ""), function()
        travel(to)
      end }
    end
    if running and half == NIGHT3 and crystal_count() >= crystals_needed() then
      list[#list + 1] = { "TOWER", function()
        set(STOP, elapsed())
        set(END, 1)
        travel(TOWER)
      end }
    end
  else
    list[#list + 1] = { "TOWN", function()
      travel(TOWN)
    end }
  end
  return list
end

local function close_menu()
  if owner then
    game.freeze(owner, false)
    owner = nil
    sure = false
    for line = 1, 8 do
      game.board(line, "")
    end
  end
end

-- The notes on the board, while a menu is open.
local function draw_board()
  game.board(1, string.format("CRYSTALS %d/%d  DAWNS %d  FALLS %d", crystal_count(), crystals_needed(), val(LOOP),
    val(FALLS)))
  for k, note in ipairs(NOTES) do
    local mark = has_charm(note.charm) and "+" or "-"
    if note.kind == "lantern" and not has_charm(note.charm) and has(CYCLE, LANTERN_BIT) then
      mark = "TOWN"
    end
    game.board(k + 1, string.format("%-2s %-11s %-10s %-5s %s", note.when, note.place, note.what,
      CHARMS[note.charm], mark))
  end
end

local function menu_frame(moving)
  local list = players()
  if owner and (not game.has_player(owner) or game.buttons(owner) & L_BUTTON == 0 or moving) then
    close_menu()
  end
  for _, p in ipairs(list) do
    local b = game.buttons(p) or 0
    local was = held[p] or 0
    if not owner and not moving and b & L_BUTTON ~= 0 then
      owner, cursor, sure = p, 1, false
      game.freeze(p, true)
    elseif owner == p then
      local list2 = rows()
      local pressed = b & ~was
      if pressed & UP ~= 0 then
        cursor, sure = cursor - 1, false
      elseif pressed & DOWN ~= 0 then
        cursor, sure = cursor + 1, false
      end
      if cursor < 1 then
        cursor = #list2
      elseif cursor > #list2 then
        cursor = 1
      end
      if pressed & A_BUTTON ~= 0 then
        list2[cursor][2]()
      end
    end
    held[p] = b
  end
end

-- ---- Night, the stalker and the last night's tremors

local fogOn, stalker, shaking = false, false, false
local boosted = {}

local function is_path(l)
  for _, region in ipairs(REGIONS) do
    if l == region.path then
      return true
    end
  end
  return false
end
local onPath = is_path(level)

local function world_frame(e, half)
  local night = half % 2 == 1 and val(END) == 0
  local wantFog = night and (onPath or inTown)
  if wantFog ~= fogOn then
    fogOn = wantFog
    if fogOn then
      game.set_fog(900, 1000, 0x101030)
    else
      game.set_fog()
    end
  end
  -- The stalker hunts on a path at night. Its touch hurts. The charm CALM keeps it away.
  local wantStalker = night and onPath and stalker_on() and val(WORN) ~= CALM
  local list = players()
  if wantStalker and not stalker and list[1] then
    local x, y, z = game.checkpoint(list[1])
    if x then
      game.hunter(0, half // 2 + 1, x, y, z, 200)
      stalker = true
    end
  elseif not wantStalker and stalker then
    game.hunter(0)
    stalker = false
  end
  if stalker then
    local p = game.hunter_touch(0)
    if p then
      game.hurt(p)
    end
  end
  local wantShake = half == NIGHT3 and val(END) == 0 and game.frame() % 400 < 40
  if wantShake ~= shaking then
    shaking = wantShake
    game.view(shaking and "shake" or "none")
  end
  local worn = val(WORN)
  for _, p in ipairs(list) do
    if boosted[p] ~= worn then
      boosted[p] = worn
      if worn == SWIFT then
        game.boost(p, 35, 0, 0)
      elseif worn == LEAP then
        game.boost(p, 0, 30, 0)
      elseif worn == MIGHT then
        game.boost(p, 0, 0, 50)
      else
        game.boost(p)
      end
    end
  end
end

-- ---- The screen

local HALF_NAMES = { "DAY 1", "NIGHT 1", "DAY 2", "NIGHT 2", "DAY 3", "NIGHT 3" }

local function draw(e, half)
  game.hud_clear()
  local total = 3 * day_length()
  game.hud_box(-1, 160, 216, 132, 30, 0x101828, 180)
  if val(END) == 2 then
    game.hud_text(-1, 160, 208, "NEW DAY", 0xFFE080)
  else
    local text = HALF_NAMES[half + 1] .. "  " .. clock_text(e)
    if val(END) == 1 then
      text = text .. "  STOPPED"
    elseif val(SLOW) > 0 then
      text = text .. "  SLOW"
    end
    game.hud_text(-1, 160, 208, text, half % 2 == 1 and 0xA0B0FF or 0xFFE080)
    local w = math.min(e, total) * 100 // total
    game.hud_box(-1, 160, 217, 100, 3, 0x404040, 255)
    if w > 0 then
      game.hud_box(-1, 110 + w // 2, 217, w, 3, half == NIGHT3 and 0xFF4040 or 0xFFD040, 255)
    end
  end
  game.hud_text(-1, 160, 225, string.format("GARIBS %d  CRYSTALS %d/%d", val(PURSE), crystal_count(),
    crystals_needed()), 0xFFFFFF)
  if half == NIGHT3 and val(END) == 0 then
    -- The last night's count: the minutes and seconds of play that are left.
    local left = math.max(total - e, 0)
    if val(SLOW) > 0 then
      left = left * 2
    end
    game.hud_text(-1, 160, 40, string.format("%02d:%02d", left // 1200, left // 20 % 60), 0xFF4040, 2)
  end
  if owner then
    local list = rows()
    local top = 118 - #list * 6
    game.hud_box(owner, 160, 118, 150, #list * 12 + 10, 0x101828, 220)
    for k, row in ipairs(list) do
      game.hud_text(owner, 160, top + k * 12 - 6, row[1], k == cursor and 0xFFD040 or 0xFFFFFF)
    end
    draw_board()
  end
end

-- ---- The frame

local exitHit = false
local lastHalf = nil
local fall = nil  -- frames left of the fall's black screen

-- Every exit is the script's: a hook may only note it. Kinds 13 and 15 are the pause menu's ways out, which end
-- no level.
function before_exit(p, kind)
  if kind ~= 13 and kind ~= 15 then
    exitHit = true
  end
  return false
end

function on_start()
  game.pause_row("hub", false)
end

function on_frame()
  sync()
  if not arrived then
    arrive()
  end
  local go = val(GO)
  local moving = go > 0 and not same_place(go - 1, level)
  if moving then
    -- On the way: a black screen. Once the host has the request, a pod race carries the call that moves everyone.
    for _, p in ipairs(players()) do
      game.blind(p, true)
    end
    if game.session(GO) == go then
      game.pod(true, 1)
      game.pod_next(go - 1)
    end
  end
  local e = elapsed()
  local half = half_of(e)
  if exitHit then
    exitHit = false
    if not inTown and not moving and go == 0 then
      complete(level)
      moving = true
    end
  end
  if not moving then
    if val(END) == 0 and val(START) > 0 and e >= 3 * day_length() then
      -- The sky falls: a black screen, then the first dawn.
      fall = fall or 60
      for _, p in ipairs(players()) do
        game.blind(p, true)
        game.show(p, "THE SKY FELL", 20)
      end
      fall = fall - 1
      if fall <= 0 then
        fall = nil
        for _, p in ipairs(players()) do
          game.blind(p, false)
        end
        dawn(true)
      end
    elseif lastHalf ~= half and val(END) == 0 then
      local name = half % 2 == 0 and "DAWN OF DAY " or "NIGHT OF DAY "
      show_all(name .. (half // 2 + 1) .. "\n" .. hours_left(e) .. " HOURS LEFT", 100)
    end
    lastHalf = half
    if inTown and val(BANK) >= BANK_GOAL then
      give_charm(LUCK)
    end
    notes_frame(half)
    world_frame(e, half)
  end
  menu_frame(moving or fall ~= nil)
  if owner or game.frame() % 5 == 0 then
    draw(e, half)
  end
end
