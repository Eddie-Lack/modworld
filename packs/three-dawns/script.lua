-- Three Dawns: a time-loop adventure. The sky falls after three days. The players win four crystals from four
-- regions, climb the tower on the last night and beat what waits there. One loop is too short for all of it. A
-- return to the first dawn starts the three days again: it takes the garibs carried and the loop's own progress,
-- and keeps the crystals, the charms and the bank. Once the tower is won, a return takes the crystals too.
--
-- How it is made:
--   - The time is the session's clock (game.clock), which counts on through every level. The session's values hold
--     the loop's start and what slow time and skipped time changed. Every level's script reads the same time.
--   - The town is the hub. The players travel from a menu on L. A region is a path level and then its lair, a boss
--     level. The lair's end gives the region's crystal.
--   - game.to_level sends the players to a level. An older game lacks it: there game.pod_next does, while a pod race
--     is on, so the script turns a race on for the few frames of the move, behind a black screen.
--   - Five notes name a place and a time. Each gives a charm, which is kept.
--   - An older game also lacks the sounds, the bursts, and the calls that hide Mr Tip and one player's name.

-- The hub's stages are levels 0 to 7. Level 0 opens with the game's own scene and Mr Tip's box, so the script doesn't
-- lead there. The town is level 1 without a crystal and one stage brighter with each. The win leads to level 7.
local TOWN = 0
local FIRST_TOWN, WON_TOWN = 1, 7
local TOWER = 33
local REGIONS = {
  -- haze: night, the last hours and the fall draw a haze there. Elsewhere it would hide the ground or part from the
  -- sky with a hard edge.
  -- For the bots. slam: the switch that opens the way to the exit. from: a place past a puzzle that they can't solve.
  { name = "ATLANTIS", path = 10, lair = 13, haze = true, slam = { 79, 160, -2471 } },
  { name = "CARNIVAL", path = 15, lair = 18, from = { 1031, 15, -300 } },
  { name = "PIRATES", path = 20, lair = 23, from = { 1296, 34, -2833 } },
  { name = "PREHISTORIC", path = 25, lair = 28, haze = true },
}
local CHARMS = { "SWIFT", "LEAP", "MIGHT", "LUCK", "CALM" }
local SWIFT, LEAP, MIGHT, LUCK, CALM = 1, 2, 3, 4, 5

-- The session's values.
local START = 0   -- the session's clock at the loop's first dawn, plus 1; 0 before the first loop
local BACK = 1    -- frames that slow time has given back in this loop
local SLOW = 2    -- the session's clock when slow time began, plus 1; 0 while time runs as usual. Slow time runs at
                  -- a third of the speed: it gives back two of every three frames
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

local BLUE, PALE = 0x4060FF, 0xA0F0FF
-- The menu's buttons. The window program turns the D-pad into the stick before a script sees it, so the menu moves
-- with C-up and C-down.
local L_BUTTON, A_BUTTON, B_BUTTON, UP, DOWN = 0x0020, 0x8000, 0x4000, 0x0008, 0x0004
local Z_BUTTON = 0x2000
local Z_HOLD = 10      -- frames of Z held that open the menu
local MENU_IDLE = 600  -- frames without a press after which an open menu closes, while others wait for theirs
local STICK_REST = 12  -- the stick counts as at rest below this
local zHeld = {}
local tilted = { way = 0, at = 0 }  -- the stick's last push in the menu, and the frame from which it counts again

-- ---- The session's values, with the requests that the host hasn't added yet
--
-- game.add_session changes a value a few frames later. The script counts what it has asked for, and reads each
-- value with those amounts added.
local val, add, sync
do
  local base, asked, outbox, quiet = {}, {}, {}, {}
  for k = 0, 14 do
    base[k], asked[k], quiet[k] = game.session(k), {}, 0
  end

  function val(k)
    local v = base[k]
    for _, d in ipairs(asked[k]) do
      v = v + d
    end
    return v
  end

  function add(k, n)
    if n ~= 0 then
      table.insert(asked[k], n)
      table.insert(outbox, { k, n })
      quiet[k] = 0
    end
  end

  -- Sends the requests, and takes each value's change off the amounts asked for, oldest first.
  function sync()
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
    e = e - (now - slow) * 2 // 3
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

-- The last hours: the last quarter of the last day. The tower opens, the ground shakes and the screen counts down.
local function last_hours(e)
  local len = day_length()
  return e >= 3 * len - len // 4
end

local function hours_left(e)
  local len = day_length()
  return math.max(((3 * len - e) * 24 + len - 1) // len, 0)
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

-- The calls that an older game lacks.
local function sound(p, kind)
  if game.sound then
    game.sound(p, kind)
  end
end

local function effect(kind, x, y, z)
  if game.effect and x then
    game.effect(kind, x, y, z)
  end
end

-- An open menu stays clear of these lines.
local owner = nil       -- the player whose menu is open
local function show_all(text, frames)
  for _, p in ipairs(players()) do
    if p ~= owner then
      game.show(p, text, frames)
    end
  end
end

local function give_charm(c)
  if not has_charm(c) then
    give(KEEP, 3 + c)
    if val(WORN) == 0 then
      set(WORN, c)
    end
    show_all("CHARM: " .. CHARMS[c], 100)
    sound(-1, "life")
  end
end

-- ---- Travel

local function town_level()
  return val(END) == 2 and WON_TOWN or FIRST_TOWN + crystal_count()
end

local function travel(to)
  set(GO, (to == TOWN and town_level() or to) + 1)
end

-- The return to the first dawn. fell is true when the sky fell.
local function dawn(fell)
  set(START, game.clock() + 1)
  set(BACK, 0)
  set(SLOW, 0)
  set(SKIP, 0)
  set(PURSE, 0)
  set(CYCLE, 0)
  if val(END) == 2 then
    -- A won loop's crystals go, and the next one needs them again.
    add(KEEP, -(val(KEEP) & 15))
  end
  set(END, 0)
  set(STOP, 0)
  add(LOOP, 1)
  if fell then
    add(FALLS, 1)
  end
  if level == town_level() then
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
      give(KEEP, r - 1)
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
local wonNow = false  -- the players come from the tower that they won
local function arrive()
  arrived = true
  local from, go = val(AT) - 1, val(GO)
  if go - 1 == level then
    set(GO, 0)
    wonNow = from == TOWER and val(END) == 2
    for r, region in ipairs(REGIONS) do
      if from == region.lair and inTown and has(KEEP, r - 1) then
        show_all("CRYSTAL " .. crystal_count() .. "/" .. crystals_needed(), 140)
        sound(-1, "good")
      end
    end
  elseif go == 0 and from >= 0 and from ~= level and not (inTown and is_town(from)) then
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
local wasActive = false  -- the note was open in the frame before
local markX, markY, markZ = 0, 0, 0
local prowler = nil      -- the note's enemy, by its number
local prowlerTried = false
local PROWLER_FLASH = 12  -- frames from one blue flash at the prowler to the next
local tinted = 0         -- the marked garib's color, or 0 for its own
for _, note in ipairs(NOTES) do
  if note.level == level then
    noteNow = note
  end
end

-- The garib at the middle of those that are still there, by their distance from where the first player starts.
local startX, startY, startZ = nil, 0, 0
local function pick_garib()
  markGarib = nil
  local far = {}
  for k = 0, game.garib_count() - 1 do
    local x, y, z, there = game.garib(k)
    if x and there then
      far[#far + 1] = { k, (x - startX) * (x - startX) + (y - startY) * (y - startY) + (z - startZ) * (z - startZ) }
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
      sound(-1, "good")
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

-- Whether a region's note is open in this half day.
local function path_note(region, half)
  for _, note in ipairs(NOTES) do
    if note.level == region.path and note.half == half and note_open(note) then
      return true
    end
  end
  return false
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
  if not startX then
    local first = players()[1]
    if first then
      startX, startY, startZ = game.checkpoint(first)
    end
  end
  if not noteNow or not startX then
    return
  end
  -- The garib is chosen when the note opens: one that the players took earlier is no mark.
  local active = half == noteNow.half and note_open(noteNow) and val(END) == 0
  if active and not wasActive then
    pick_garib()
  end
  wasActive = active
  if not markGarib then
    return
  end
  local kind = noteNow.kind
  if kind == "enemy" then
    if active and not prowlerTried then
      send_prowler()
    elseif not active and prowler then
      game.remove_enemy(prowler)
      prowler = nil
    end
    if prowler and game.frame() % PROWLER_FLASH == 0 then
      local x, y, z, _, alive = game.enemy(prowler)
      if alive then
        effect("flash", x, y, z)
      end
    end
    -- A level that takes no enemy marks a garib in the enemy's place.
    if prowlerTried and not prowler then
      kind = "garib"
    end
  end
  -- Without the flashes, the garib under the prowler shows where it is.
  if kind ~= "gate" and not (prowler and game.effect) then
    local tint = active and (game.frame() // 8 % 2 == 0 and BLUE or PALE) or 0
    if tint ~= tinted then
      tinted = tint
      game.tint_garib(markGarib, active and tint or 0xFFFFFF)
    end
    local _, _, _, there = game.garib(markGarib)
    if markWas and not there and active and kind ~= "enemy" then
      effect("stars", markX, markY, markZ)
      note_done(noteNow)
    end
    markWas = there == true
  end
end

function on_enemy_death(k, p)
  if prowler and k == prowler and noteNow and half_of(elapsed()) == noteNow.half then
    effect("stars", game.enemy(k))
    prowler = nil
    note_done(noteNow)
  end
end

function on_checkpoint(p)
  if noteNow and noteNow.kind == "gate" and half_of(elapsed()) == noteNow.half and note_open(noteNow) then
    note_done(noteNow)
  end
end

local lastGarib = 0      -- the frame of the last garib taken here
function on_garib(p)
  lastGarib = game.frame()
  add(PURSE, val(WORN) == LUCK and 2 or 1)
end

-- ---- The menu on L

local page = "menu"     -- what the open menu shows: its rows, or the notes
local cursor = 1
local sure = false      -- DAWN was chosen once
local menuAt = 0        -- the frame of the owner's last press
local held = {}         -- by player: the buttons of the frame before
local close_menu

local function slow_toggle()
  local now, slow = game.clock() + 1, val(SLOW)
  if slow > 0 then
    add(BACK, (now - slow) * 2 // 3)
    set(SLOW, 0)
  else
    set(SLOW, now)
  end
end

local function skip()
  local e, part = elapsed(), day_length() // 2
  -- The last night's SKIP leads to the last hours.
  local to = half_of(e) == NIGHT3 and 3 * day_length() - day_length() // 4 or (e // part + 1) * part
  add(SKIP, to - e)
  close_menu()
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
  local running = val(END) == 0
  list[#list + 1] = { sure and "DAWN?" or "DAWN", function()
    if sure then
      dawn(false)
      close_menu()
    else
      sure = true
    end
  end }
  if running then
    list[#list + 1] = { val(SLOW) > 0 and "TIME: SLOW" or "TIME: NORMAL", slow_toggle }
    if not last_hours(e) then
      list[#list + 1] = { "SKIP", skip }
    end
  end
  local worn = val(WORN)
  list[#list + 1] = { "CHARM: " .. (worn > 0 and CHARMS[worn] or "NONE"), next_charm }
  list[#list + 1] = { "NOTES", function()
    page = "notes"
  end }
  if inTown then
    list[#list + 1] = { "BANK " .. val(BANK) .. " + " .. val(PURSE), function()
      if val(PURSE) > 0 then
        sound(-1, "pickup")
      end
      add(BANK, val(PURSE))
      set(PURSE, 0)
    end }
    if has(CYCLE, LANTERN_BIT) and not has_charm(CALM) then
      list[#list + 1] = { "LANTERN", function()
        give_charm(CALM)
      end }
    end
    -- A walked path's row gives way to its lair's. While the region's note is open, both are there.
    for r, region in ipairs(REGIONS) do
      local kept = has(KEEP, r - 1)
      local lair = has(CYCLE, r - 1) and not kept
      if not lair or path_note(region, half_of(e)) then
        list[#list + 1] = { "GO " .. region.name .. (kept and "*" or ""), function()
          travel(region.path)
        end }
      end
      if lair then
        list[#list + 1] = { "LAIR " .. region.name, function()
          travel(region.lair)
        end }
      end
    end
    -- The tower stays open to players who left it before they won it.
    if (running and last_hours(e) or val(END) == 1) and crystal_count() >= crystals_needed() then
      list[#list + 1] = { "TOWER", function()
        if val(END) == 0 then
          set(STOP, elapsed())
          set(END, 1)
        end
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

-- The others' name tags would lie on an open menu. An older game can only hide every name.
local function hide_tags(on)
  if game.hide_name then
    for p = 0, 15 do
      game.hide_name(p, on and p ~= owner)
    end
  else
    game.hide_names(on)
  end
end

function close_menu()
  if owner then
    game.freeze(owner, false)
    game.camera(owner)
    hide_tags(false)
    owner = nil
    sure = false
    page = "menu"
  end
end

-- The notes' lines: the half day, the place, the task, and a plus sign once its charm is held.
local function note_lines()
  local lines, done = {}, 0
  for k, note in ipairs(NOTES) do
    local mark = ""
    if has_charm(note.charm) then
      mark, done = " +", done + 1
    elseif note.kind == "lantern" and has(CYCLE, LANTERN_BIT) then
      mark = " TOWN"
    end
    lines[k + 1] = (note.when ~= "" and note.when .. " " or "") .. note.place .. " " .. note.what .. mark
  end
  lines[1] = "NOTES " .. done .. "/" .. #NOTES
  return lines
end

-- L opens the menu and closes it. Z held with the stick at rest by a glove without its ball opens it too. C-up and
-- C-down move, A chooses, B goes back. One player's menu is open at a time.
local function menu_frame(moving)
  if owner and (not game.has_player(owner) or moving or #players() > 1 and game.frame() - menuAt > MENU_IDLE) then
    close_menu()
  end
  for _, p in ipairs(players()) do
    local b = game.buttons(p) or 0
    local pressed = b & ~(held[p] or 0)
    held[p] = b
    local sx, sy = game.stick(p)
    sx, sy = sx or 0, sy or 0
    local rest = sx * sx + sy * sy < STICK_REST * STICK_REST
    local z = b & Z_BUTTON ~= 0 and rest and not owner and not game.has_ball(p) and (zHeld[p] or 0) + 1 or 0
    zHeld[p] = z
    if z == Z_HOLD then pressed = pressed | L_BUTTON end
    if owner == p and pressed ~= 0 then
      menuAt = game.frame()
    end
    if not owner and not moving and pressed & L_BUTTON ~= 0 then
      menuAt = game.frame()
      owner, cursor, sure, page = p, 1, false, "menu"
      game.show(p, "")
      game.freeze(p, true)
      -- Under the script's camera the stick reaches the script as it is held.
      local x, y, z = game.pos(p)
      if x then
        game.camera(p, x, y + 90, z + 180, x, y + 20, z)
      end
      hide_tags(true)
      sound(p, "select")
    elseif owner == p and pressed & L_BUTTON ~= 0 then
      close_menu()
    elseif owner == p and page == "notes" then
      if pressed & (A_BUTTON | B_BUTTON) ~= 0 then
        page = "menu"
        sound(p, "select")
      end
    elseif owner == p then
      local list = rows()
      -- The stick moves the cursor as C-up and C-down do, and again while it is held.
      local tilt = sy > 40 and UP or sy < -40 and DOWN or 0
      if tilt ~= 0 and (tilt ~= tilted.way or game.frame() >= tilted.at) then
        tilted.at = game.frame() + (tilt ~= tilted.way and 10 or 4)
        pressed = pressed & ~(UP | DOWN) | tilt
      end
      tilted.way = tilt
      if pressed & UP ~= 0 then
        cursor, sure = cursor - 1, false
      elseif pressed & DOWN ~= 0 then
        cursor, sure = cursor + 1, false
      end
      if pressed & (UP | DOWN) ~= 0 then
        sound(p, "tick")
      end
      if cursor < 1 then
        cursor = #list
      elseif cursor > #list then
        cursor = 1
      end
      if pressed & B_BUTTON ~= 0 then
        close_menu()
      elseif pressed & A_BUTTON ~= 0 then
        sound(p, "select")
        list[cursor][2]()
      end
    end
  end
end

-- ---- Night, the stalker and the last night's tremors

local fogOn, stalker, viewOn = 0, false, ""
local redraw = false       -- the view changed: the screen's items follow in the same frame
local boosted = {}
local safe = {}            -- by player: the frame until which the stalker's touch does nothing
local STALKER = {
  after = 100,   -- frames in a level before it starts
  again = 200,   -- frames from its touch until it starts again
  near = 500,    -- how far from every player it starts at least
  safe = 60,     -- frames without harm after a death and after its start
  menu = 40,     -- frames without harm after the player's menu closes
  flash = 12,    -- frames of the red flash after its touch
}
local stalkerNext = STALKER.after  -- the frame from which it may start
local struck, struckEnd = nil, 0  -- the player it touched last, and the end of their red flash
local FALL_FRAMES = 200    -- the loop's last 10 seconds

local onPath, hazy = false, false
for _, region in ipairs(REGIONS) do
  if level == region.path then
    onPath, hazy = true, region.haze == true
  end
end

-- Where the stalker starts: the garib's place nearest to the players that isn't near any of them.
local function stalker_place(list)
  local bx, by, bz, best = nil, 0, 0, 0
  for k = 0, game.garib_count() - 1 do
    local x, y, z = game.garib(k)
    local d = nil
    for _, p in ipairs(list) do
      local px, _, pz = game.pos(p)
      if x and px then
        local dp = (px - x) * (px - x) + (pz - z) * (pz - z)
        d = d and math.min(d, dp) or dp
      end
    end
    if d and d >= STALKER.near * STALKER.near and (not bx or d < best) then
      bx, by, bz, best = x, y, z, d
    end
  end
  if bx then
    by = game.ground(bx, by, bz) or by
  end
  return bx, by, bz
end

-- A color between two, t from 0 to 1.
local function blend(a, b, t)
  local c = 0
  for shift = 0, 16, 8 do
    local from, to = a >> shift & 255, b >> shift & 255
    c = c | math.floor(from + (to - from) * t) << shift
  end
  return c
end

-- A burst in the air near the players, each time beside the next one of them.
local function burst_near(kind, turn, far, low, high)
  local list = players()
  local x, y, z = game.pos(list[turn % #list + 1])
  if x then
    x, z = x + game.random(-far, far), z + game.random(-far, far)
    effect(kind, x, (game.ground(x, y + 60, z) or y) + game.random(low, high), z)
  end
end

-- The last seconds: bursts fall around the players, and each second sounds.
local fellAt = 0
local function falling_sky(left)
  -- In slow time the same count stands for three frames.
  if left == fellAt then
    return
  end
  fellAt = left
  if left % 20 == 0 then
    sound(-1, left <= 60 and "boom" or "tick")
  end
  if left % 8 == 0 then
    burst_near("burst", left // 8, 150, 10, 10)
  end
end

local function world_frame(e, half)
  local running = val(END) == 0
  local night = half % 2 == 1 and running
  local last = running and last_hours(e)
  local left = running and 3 * day_length() - e or FALL_FRAMES
  -- In the last seconds the haze closes in and brightens. Everywhere else the picture alone does (draw).
  local wantFog = 0
  if left < FALL_FRAMES and (hazy or inTown) then
    wantFog = 3 + math.max(left, 0) // 4
  elseif hazy and last then
    wantFog = 2
  elseif hazy and night then
    wantFog = 1
  end
  if wantFog ~= fogOn then
    fogOn = wantFog
    if fogOn == 1 then
      game.set_fog(980, 1000, 0x283060)
    elseif fogOn == 2 then
      game.set_fog(980, 1000, 0x581810)
    elseif fogOn > 2 then
      local t = 1 - (fogOn - 3) * 4 / FALL_FRAMES
      game.set_fog(996 - math.floor(40 * t), 1000, blend(0x581810, 0xFF9050, t))
    else
      game.set_fog()
    end
  end
  -- Night is a dark blue picture in the town and on the paths, and the last hours are a red one everywhere. In them
  -- the ground shakes for 2 seconds in every 15, and at the end it doesn't stop.
  local wantView = "none"
  if left < FALL_FRAMES or last and game.frame() % 300 < 40 then
    wantView = "shake"
  elseif last then
    wantView = "red"
  elseif night and (onPath or inTown) then
    wantView = "night"
  end
  if wantView ~= viewOn then
    viewOn, redraw = wantView, true
    if viewOn == "red" then
      game.view("tint", 0x500800)
    elseif viewOn == "night" then
      game.view("tint", 0x081070)
    else
      game.view(viewOn)
    end
  end
  if left < FALL_FRAMES and left > 0 then
    falling_sky(left)
  end
  -- The stalker hunts on a path at night. Its touch hurts and ends it, and after a while it starts again far away. The
  -- charm CALM keeps it away.
  local wantStalker = night and onPath and stalker_on() and val(WORN) ~= CALM
  local list, now = players(), game.frame()
  for _, p in ipairs(list) do
    if game.dying(p) then
      safe[p] = now + STALKER.safe
    elseif p == owner then
      safe[p] = math.max(safe[p] or 0, now + STALKER.menu)
    end
  end
  if wantStalker and not stalker and now >= stalkerNext and now % 10 == 0 then
    local x, y, z = stalker_place(list)
    if x then
      game.hunter(0, half // 2 + 1, x, y, z, 0)
      stalker = true
      for _, p in ipairs(list) do
        safe[p] = now + STALKER.safe
      end
    end
  elseif not wantStalker and stalker then
    game.hunter(0)
    stalker = false
  end
  if stalker then
    local p = game.hunter_touch(0)
    if p then
      effect("burst", game.hunter_pos(0))
      game.hunter(0)
      stalker, stalkerNext = false, now + STALKER.again
      if now >= (safe[p] or 0) then
        struck, struckEnd = p, now + STALKER.flash
        game.hurt(p)
      end
    end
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

-- The game draws at most about 180 characters of text in a frame, its own included, and drops the rest. The clock's
-- second line makes room while a menu is open.
local function draw(e, half)
  game.hud_clear()
  local total = 3 * day_length()
  if viewOn == "shake" and e < total then
    -- One view at a time: a box stands in for the last hours' red picture while the ground shakes. It burns brighter
    -- through the last seconds.
    local t = math.max(1 - (total - e) / FALL_FRAMES, 0)
    game.hud_box(-1, 160, 120, 320, 240, blend(0x902010, 0xFF4010, t), 90 + math.floor(165 * t * t))
  end
  local flash = struckEnd - game.frame()
  if struck and flash > 0 then
    game.hud_box(struck, 160, 120, 320, 240, 0xFF0000, 160 * flash // STALKER.flash)
  end
  game.hud_box(-1, 160, 214, 132, 36, 0x101828, 180)
  if val(END) == 2 then
    game.hud_text(-1, 160, 206, "NEW DAY", 0xFFE080)
    if wonNow and game.frame() < 240 then
      game.hud_text(-1, 160, 80, "NEW DAY", 0xFFE080, 3)
      game.hud_text(-1, 160, 110, "LOOP " .. val(LOOP), 0xFFFFFF, 2)
    end
  else
    local text = HALF_NAMES[half + 1] .. "  " .. clock_text(math.min(e, total))
    if val(END) == 1 then
      text = text .. "  STOPPED"
    elseif val(SLOW) > 0 then
      text = text .. "  SLOW"
    end
    game.hud_text(-1, 160, 206, text, half % 2 == 1 and 0xD8E0FF or 0xFFE080)
    -- The bar of the three days, with a mark at each dawn and dusk.
    local w = math.min(e, total) * 120 // total
    game.hud_box(-1, 160, 213, 120, 3, 0x404040, 255)
    if w > 0 then
      game.hud_box(-1, 100 + w // 2, 213, w, 3, last_hours(e) and 0xFF4040 or 0xFFD040, 255)
    end
    for k = 1, 5 do
      game.hud_box(-1, 100 + k * 20, 213, 1, 5, k % 2 == 0 and 0xFFFFFF or 0x8090E0, 255)
    end
  end
  if not owner then
    -- The garibs carried, and a square for each crystal that the tower asks for.
    local need, have = crystals_needed(), crystal_count()
    game.hud_text(-1, 134, 224, "GARIBS " .. val(PURSE), 0xFFFFFF)
    for k = 1, need do
      game.hud_box(-1, 172 + k * 11, 223, 8, 8, k <= have and 0x60F0FF or 0x687890, 255)
    end
  end
  if last_hours(e) and val(END) == 0 then
    -- The last hours' count: the minutes and seconds of play that are left.
    local left = math.max(total - e, 0)
    if val(SLOW) > 0 then
      left = left * 3
    end
    game.hud_text(-1, 160, 24, string.format("%02d:%02d", left // 1200, left // 20 % 60), 0xFF8070, 2)
  end
  if owner and page == "notes" then
    local lines = note_lines()
    game.hud_box(owner, 160, 110, 170, #lines * 12 + 12, 0x101828, 220)
    for k, line in ipairs(lines) do
      game.hud_text(owner, 160, 110 - #lines * 6 + k * 12 - 6, line, k == 1 and 0xFFD040 or 0xFFFFFF)
    end
  elseif owner then
    local list = rows()
    local top = 110 - #list * 6
    game.hud_box(owner, 160, 110, 130, #list * 12 + 12, 0x101828, 220)
    for k, row in ipairs(list) do
      game.hud_text(owner, 160, top + k * 12 - 6, row[1], k == cursor and 0xFFD040 or 0xFFFFFF)
    end
  end
end

-- ---- The computer's players
--
-- The Debug menu's Bots. On a path the bots walk to its garibs, the note's mark and, after a while, the exit. They
-- find the way on a map of the ground: cells on a grid, each with the cells that a walk, a jump or a double jump
-- reaches from it. The map grows from the players' start over the first seconds. Where a way fails, the cell behind it
-- counts as bad. The first bot also works the menu.
local CELL, LAYER = 30, 40        -- a cell's width, and the height that parts two floors
local STEP_UP, JUMP_UP, DOUBLE_UP = 18, 42, 62
local JUMP_LONG, DROP = 95, 190   -- a single jump's length, and the deepest drop
local STEEP = 7                   -- the rise over 6 units from which the ground is steep
local MAP_CELLS = 5000
local BUILD_CELLS, SEARCH_CELLS = 14, 250  -- the work of one frame
local BOT_TIME = {
  garibs = 1300,                  -- frames on a path before the bots go to the exit
  path = 2600, lair = 1200,       -- frames before they leave without it
  idle = 500,                     -- frames without a garib before they leave a path with no way to its exit
}
local DIRS = { { 1, 0 }, { 0, 1 }, { -1, 0 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }

local mapX, mapY, mapZ = nil, 0, 0  -- where the map begins
local cellI, cellJ, cellY = {}, {}, {}
local cellAt = {}                 -- by column and layer: the cell, or 0 for steep ground
local edgesA, edgesB = {}, {}     -- by cell: the cells reached from it, four in a number, 13 bits each
local built = 0                   -- the cells whose edges are known
local bad = {}                    -- by cell: how often the way to it failed
local rested = {}                 -- by garib: the frame until which no bot tries it again
local walkers = {}                -- by player: a bot's way and state
local search = nil                -- the search that runs
local reached, stamp, came = {}, 0, {}

local function column_key(i, j)
  return ((i + 2048) * 4096 + j + 2048) * 1024 + 512
end

-- The cell on the grid's column i, j at about this height. A call costs much of a script's work, so there is none.
local function cell_on(i, j, y)
  local key = ((i + 2048) * 4096 + j + 2048) * 1024 + 512 + y // LAYER
  local best, off = nil, LAYER
  for l = key - 1, key + 1 do
    local k = cellAt[l]
    if k and k > 0 then
      local d = cellY[k] - y
      if d < off and -d < off then
        best, off = k, d < 0 and -d or d
      end
    end
  end
  return best
end

-- A glove slides on steep ground and can't jump from it.
local function is_steep(x, y, z)
  for _, d in ipairs(DIRS) do
    local g = d[1] * d[2] == 0 and game.ground(x + d[1] * 6, y, z + d[2] * 6)
    if g and math.abs(g - y) > STEEP and math.abs(g - y) < 20 then
      return true
    end
  end
  return false
end

local function add_cell(i, j, y)
  local k = cell_on(i, j, y)
  if k or #cellI >= MAP_CELLS then
    return k
  end
  local key = column_key(i, j) + y // LAYER
  if cellAt[key] == 0 then
    return nil
  elseif is_steep(mapX + i * CELL, y, mapZ + j * CELL) then
    cellAt[key] = 0
    return nil
  end
  k = #cellI + 1
  cellI[k], cellJ[k], cellY[k] = i, j, y
  cellAt[key] = k
  return k
end

local function build_map()
  if not cellI[1] then
    local g = mapX and game.ground(mapX, mapY, mapZ)
    if g then
      add_cell(0, 0, g)
    end
    return
  end
  for _ = 1, BUILD_CELLS do
    local k = built + 1
    if not cellI[k] then
      return
    end
    built = k
    local y, a, b, n = cellY[k], 0, 0, 0
    for _, d in ipairs(DIRS) do
      local long = d[1] * d[2] ~= 0
      for s = 1, long and 3 or 5 do
        local length = (long and 42 or 30) * s
        local up = s == 1 and DOUBLE_UP or length <= JUMP_LONG and JUMP_UP or 20
        local i, j = cellI[k] + d[1] * s, cellJ[k] + d[2] * s
        local g = game.ground(mapX + i * CELL, y + up - 30, mapZ + j * CELL)
        if g and g <= y + up and g >= y - DROP then
          local to = add_cell(i, j, g)
          if to and n < 4 then
            a, n = a << 13 | to, n + 1
          elseif to then
            b, n = b << 13 | to, n + 1
          end
          -- Ground beside a cell ends the look in this direction, unless a jump leads over a dip or up from it.
          if g <= y + STEP_UP and g >= y - STEP_UP or s > 1 then
            break
          end
        elseif g and g > y + up then
          break
        end
      end
    end
    edgesA[k], edgesB[k] = a, b
  end
end

-- The cell near a place, for a garib or an exit: the nearest one whose ground is under it.
local function cell_near(x, y, z, reach)
  local ci, cj = math.floor((x - mapX) / CELL + 0.5), math.floor((z - mapZ) / CELL + 0.5)
  local best, bd = nil, 1e9
  for i = ci - reach, ci + reach do
    for j = cj - reach, cj + reach do
      for down = 0, 80, 40 do
        local k = cell_on(i, j, y - down)
        if k then
          local dx, dz, dy = mapX + i * CELL - x, mapZ + j * CELL - z, cellY[k] - y
          local d = dx * dx + dz * dz + dy * dy // 2
          if d < bd then
            best, bd = k, d
          end
        end
      end
    end
  end
  return best
end

-- What the bots walk to now: by cell, the garib's number, or one of these.
local EXIT, ENEMY, SWITCH = -1, -2, -3
local switch, from = nil, nil     -- the path's switch, until a bot has slammed it, and where the bots set out
for _, region in ipairs(REGIONS) do
  if level == region.path then
    switch, from = region.slam, region.from
  end
end
local goals, goalCount, garibCell, garibNext = {}, 0, {}, 0
local wayOut = nil                -- the exit's cell, once the bots look for it
local function find_goals()
  -- Ten garibs in a turn look for their cells, until each has one.
  local count = game.garib_count()
  for _ = 1, math.min(count, 10) do
    garibNext = (garibNext + 1) % count
    if not garibCell[garibNext] then
      -- A cell far under a garib or on a ledge over it doesn't count. The map may still grow a better one.
      local x, y, z = game.garib(garibNext)
      local k = x and cell_near(x, y, z, 1)
      if k and y - cellY[k] < 80 and cellY[k] - y < 20 then
        garibCell[garibNext] = k
      end
    end
  end
  goals, goalCount = {}, 0
  local now = game.frame()
  local function goal(k, what)
    if k and (rested[what] or 0) <= now and (bad[k] or 0) < 3 and not goals[k] then
      goals[k], goalCount = what, goalCount + 1
    end
  end
  if prowler then
    local x, y, z, _, alive = game.enemy(prowler)
    if alive then
      goal(cell_near(x, y, z, 2), ENEMY)
    end
  end
  local x, y, z = game.exit_pos()
  local out = x and game.frame() > BOT_TIME.garibs and cell_near(x, y, z, 1)
  wayOut = out or nil
  for k = 0, game.garib_count() - 1 do
    local gx, gy, gz, there = game.garib(k)
    if gx and there then
      if not out or tinted ~= 0 and k == markGarib then
        goal(garibCell[k], k)
      end
    end
  end
  if out and switch then
    goal(cell_near(switch[1], switch[2], switch[3], 1), SWITCH)
  else
    goal(out, EXIT)
  end
end

-- A search runs from a bot's cell to the nearest goal that no other bot walks to.
local function search_frame()
  local s = search
  if not s then
    return
  end
  for _ = 1, SEARCH_CELLS do
    local k = s.queue[s.head]
    if not k then
      search = nil
      walkers[s.p].rest = 60
      return
    end
    s.head = s.head + 1
    local what = goals[k]
    local taken = false
    if what and what >= 0 then
      for q = 0, 15 do
        taken = taken or q ~= s.p and walkers[q] and walkers[q].goal == what
      end
    end
    if what and not taken then
      local way = {}
      while k ~= 0 do
        table.insert(way, 1, k)
        k = came[k]
      end
      local w = walkers[s.p]
      w.way, w.at, w.goal, w.since, w.jump = way, 1, what, 0, nil
      search = nil
      return
    end
    local word, rest = edgesA[k] or 0, edgesB[k] or 0
    while word > 0 do
      local to = word & 8191
      word = word >> 13
      if word == 0 then
        word, rest = rest, 0
      end
      if reached[to] ~= stamp and (bad[to] or 0) < 3 then
        reached[to], came[to] = stamp, k
        s.queue[#s.queue + 1] = to
      end
    end
  end
end

local function start_search(p, x, y, z)
  local k = cell_near(x, y, z, 1)
  if k then
    stamp = stamp + 1
    reached[k], came[k] = stamp, 0
    search = { p = p, queue = { k }, head = 1 }
  end
  return k
end

-- A jump's buttons, by its frame: A held is a high jump, and A again in the air is a double jump.
local function jump_button(w)
  if not w.jump then
    return 0
  end
  w.jump = w.jump + 1
  if w.jump > (w.double and 24 or 14) then
    w.jump = nil
    return 0
  end
  return w.double and w.jump >= 8 and w.jump < 11 and 0 or A_BUTTON
end

local function drop_way(w, failed, stuck)
  if failed and w.way and w.way[w.at] then
    -- What stops a glove at one cell, a wall mostly, is likely to stop it beside that cell too. The second time in a row
    -- at about the same place, all cells around it count as bad.
    local at = w.way[w.at]
    local ci, cj = cellI[at], cellJ[at]
    local again = stuck and w.stuckI and math.abs(w.stuckI - ci) <= 4 and math.abs(w.stuckJ - cj) <= 4
    if stuck then
      w.stuckI, w.stuckJ = ci, cj
    end
    local reach = again and 3 or 1
    for i = ci - reach, ci + reach do
      for j = cj - reach, cj + reach do
        local k = cell_on(i, j, cellY[at])
        if k then
          bad[k] = (bad[k] or 0) + (again and 3 or k == at and 2 or 1)
        end
      end
    end
    if w.goal >= 0 then
      rested[w.goal] = game.frame() + 600
    end
  end
  w.way, w.goal = nil, nil
end

local function is_near(x, z, tx, tz, reach)
  return (x - tx) * (x - tx) + (z - tz) * (z - tz) < reach * reach
end

local function walk_bot(p)
  local w = walkers[p]
  if not w then
    w = { rest = 0, since = 0 }
    walkers[p] = w
  end
  local x, y, z = game.pos(p)
  if not x or game.dying(p) then
    drop_way(w, true)
    game.press(p)
    return
  end
  if from and is_near(x, z, startX, startZ, 90) then
    if game.frame() > 60 then
      -- The game's camera would fly after the bot for seconds. It goes on from where the script's was.
      game.place(p, from[1], from[2] + 20, from[3])
      game.camera(p, from[1], from[2] + 90, from[3] + 180, from[1], from[2] + 20, from[3])
      w.camera = 3
      drop_way(w, false)
    end
    game.press(p)
    return
  end
  if w.camera then
    w.camera = w.camera > 1 and w.camera - 1 or nil
    if not w.camera then
      game.camera(p)
    end
  end
  if not w.way then
    w.rest = w.rest - 1
    if w.rest > 0 then
      return
    end
    game.press(p)
    if not search and goalCount > 0 and not start_search(p, x, y, z) then
      w.rest = 40
    end
    return
  end
  local k = w.way[w.at]
  if not k then
    -- At the goal: a garib may hang above it, and the exit wants the ball.
    w.since = w.since + 1
    local what, gx, gy, gz, there = w.goal, nil, nil, nil, nil
    if what >= 0 then
      gx, gy, gz, there = game.garib(what)
    elseif what == ENEMY and prowler then
      gx, gy, gz, _, there = game.enemy(prowler)
    elseif what == SWITCH and switch then
      -- A slam: a jump, then Z in the air.
      gx, gz = switch[1], switch[3]
      local t = w.since % 60
      if t == 27 and math.abs(x - gx) < 25 and math.abs(z - gz) < 25 then
        switch = nil
      end
      game.walk(p, gx, gz, t >= 10 and t < 20 and A_BUTTON or t >= 23 and t < 27 and Z_BUTTON or 0)
      return
    elseif what == EXIT then
      gx, gy, gz = game.exit_pos()
      there = gx ~= nil
      game.ball_place(p, x, y + 5, z)
    end
    if not there or w.since > 80 or what == EXIT and switch then
      if there then
        -- A garib out of reach over this cell, often over a ledge: the cell counts as bad after the second try.
        bad[w.way[#w.way]] = (bad[w.way[#w.way]] or 0) + 2
        rested[what] = game.frame() + 600
      end
      drop_way(w, false)
      game.press(p)
      return
    end
    if not w.jump and w.since % 30 == 10 and what ~= EXIT then
      w.jump, w.double = 0, w.since > 30
    end
    game.walk(p, gx, gz, jump_button(w))
    return
  end
  local tx, tz = mapX + cellI[k] * CELL, mapZ + cellJ[k] * CELL
  -- The next edge: a long or a high one is a jump, and it starts from the cell's middle.
  local n = w.way[w.at + 1]
  local up = n and cellY[n] - cellY[k] or 0
  local across = n and math.max(math.abs(cellI[n] - cellI[k]), math.abs(cellJ[n] - cellJ[k])) or 1
  local leap = across > 1 or up > STEP_UP
  local close = leap and 14 or 22
  if is_near(x, z, tx, tz, close) and math.abs(y - 13 - cellY[k]) < 35 then
    w.at, w.since = w.at + 1, 0
    if leap then
      w.jump, w.double = 0, up > JUMP_UP or across > 3
    end
  else
    w.since = w.since + 1
    if w.since > 90 then
      drop_way(w, true, true)
      game.press(p)
      return
    end
    if w.since == 55 and not w.jump then
      w.jump, w.double = 0, true
    end
    -- A glove that is held up tries a cartwheel, which fits under a low beam, and then a jump.
    if w.since >= 25 and w.since < 40 and not w.jump then
      game.walk(p, tx, tz, w.since < 28 and Z_BUTTON or 0)
      return
    end
  end
  game.walk(p, tx, tz, jump_button(w))
end

-- The rows that the first bot wants next, by where the players are and what they have.
local botWant, botTime, botNext = nil, 0, 0
local botRow = 0

local function region_row(half)
  for _, region in ipairs(REGIONS) do
    if path_note(region, half) then
      return "GO " .. region.name
    end
  end
  for n = 0, 3 do
    local r = (half + n) % 4 + 1
    if not has(KEEP, r - 1) then
      return (has(CYCLE, r - 1) and "LAIR " or "GO ") .. REGIONS[r].name
    end
  end
end

local function bot_plan(e, half)
  if val(END) == 2 then
    return game.frame() > 600 and "DAWN" or nil
  end
  if not inTown then
    local now = game.frame()
    local late = now > (onPath and BOT_TIME.path or BOT_TIME.lair)
      or onPath and now > BOT_TIME.garibs and not wayOut and now - lastGarib > BOT_TIME.idle
    if botRow == 0 then
      botRow = 1
      return "NOTES"
    end
    return val(END) == 0 and (late or onPath and built > 0 and built == #cellI and goalCount == 0
      and now > 600) and "TOWN" or nil
  end
  botRow = botRow + 1
  if val(PURSE) > 0 then
    return "BANK"
  elseif has(CYCLE, LANTERN_BIT) and not has_charm(CALM) then
    return "LANTERN"
  elseif crystal_count() >= crystals_needed() then
    return last_hours(e) and "TOWER" or "SKIP"
  end
  return region_row(half) or "SKIP"
end

local function bot_frame(moving, e, half)
  local lead = nil
  for _, p in ipairs(players()) do
    if game.bot(p) then
      lead = lead or p
    end
  end
  if not lead or moving then
    botWant = nil
    return
  end
  local now = game.frame()
  if onPath and startX and not mapX then
    mapX, mapY, mapZ = table.unpack(from or { startX, startY, startZ })
  end
  if onPath and mapX then
    -- The work is spread over the frames: a script may only do so much in one.
    if now % 20 == 0 or now < 60 and now % 4 == 0 then
      find_goals()
    elseif search then
      search_frame()
    else
      build_map()
    end
    for _, p in ipairs(players()) do
      if game.bot(p) and p ~= owner then
        walk_bot(p)
      end
    end
  end
  if not botWant and not owner and now >= 160 and now >= botNext then
    botWant, botTime, botNext = bot_plan(e, half), 0, now + 60
  end
  if not botWant then
    return
  end
  -- One press every four frames.
  botTime = botTime + 1
  if botTime % 4 ~= 1 then
    game.press(lead)
  elseif owner ~= lead then
    if owner or botWant == "CLOSE" then
      botWant = nil
    else
      game.press(lead, L_BUTTON)
    end
  elseif botWant == "CLOSE" and botTime % 32 == 1 or botTime > 240 then
    game.press(lead, L_BUTTON)
  elseif botWant == "CLOSE" then
    game.press(lead)
  elseif rows()[cursor][1]:sub(1, #botWant) == botWant then
    game.press(lead, A_BUTTON)
    if botWant ~= "DAWN" or sure then
      botWant = "CLOSE"
    end
  else
    game.press(lead, DOWN)
  end
end

-- ---- The frame

local exitHit = false
-- door: the kind of a town's door that a player stands in. legend: by player, whether the legend shows.
local town = { legend = {} }
local lastHalf = nil
local fall = nil  -- frames left of the fall's black screen

-- Every exit is the script's: a hook may only note it. Kinds 13 and 15 are the pause menu's ways out, which end
-- no level.
function before_exit(p, kind)
  if kind ~= 13 and kind ~= 15 then
    exitHit = true
    if inTown and kind >= 6 and kind <= 10 then
      town.door = kind
    end
  end
  return false
end

-- A door of the town leads where its menu row leads: a region's door to its path, or to its lair once the path is
-- walked, and the fifth door to the tower while it is open.
function town.take(kind, e)
  local region = REGIONS[kind - 5]
  if region then
    travel(has(CYCLE, kind - 6) and not has(KEEP, kind - 6) and region.lair or region.path)
  elseif (val(END) == 0 and last_hours(e) or val(END) == 1) and crystal_count() >= crystals_needed() then
    if val(END) == 0 then
      set(STOP, elapsed())
      set(END, 1)
    end
    travel(TOWER)
  else
    return
  end
  close_menu()
  sound(-1, "select")
end

function on_start()
  -- Mr Tip's box would stop a player while the time runs.
  if game.tips then
    game.tips(false)
  end
  game.pause_row("hub", false)
  game.legend(1, "[L] MENU")
end

function on_frame()
  sync()
  if not arrived then
    arrive()
  end
  local go = val(GO)
  local moving = go > 0 and go - 1 ~= level
  if moving then
    -- On the way: a black screen, until the host has the request and moves everyone.
    for _, p in ipairs(players()) do
      game.blind(p, true)
    end
    if game.session(GO) == go then
      if game.to_level then
        game.to_level(go - 1)
      else
        game.pod(true, 1)
        game.pod_next(go - 1)
      end
    end
  end
  local e = elapsed()
  local half = half_of(e)
  if exitHit then
    exitHit = false
    if not inTown and not moving and go == 0 then
      complete(level)
      moving = true
    elseif town.door and not moving and go == 0 and fall == nil and arrived then
      town.take(town.door, e)
      moving = val(GO) > 0
    end
  end
  town.door = nil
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
    elseif lastHalf ~= half and val(END) == 0 and (lastHalf or e % (day_length() // 2) < 100) then
      local name = half % 2 == 0 and "DAWN OF DAY " or "NIGHT OF DAY "
      show_all(name .. (half // 2 + 1) .. "\n" .. hours_left(e) .. " HOURS LEFT", 100)
      sound(-1, "checkpoint")
    end
    lastHalf = half
    if inTown and val(BANK) >= BANK_GOAL then
      give_charm(LUCK)
    end
    notes_frame(half)
    world_frame(e, half)
    if wonNow and game.frame() >= 40 and game.frame() < 240 and game.frame() % 5 == 0 then
      local turn = game.frame() // 5
      burst_near(turn % 2 == 0 and "burst" or "flash", turn, 70, 30, 90)
      if turn % 12 == 0 then
        sound(-1, "life")
      end
    end
  end
  local falling = fall ~= nil or val(END) == 0 and 3 * day_length() - e < FALL_FRAMES
  menu_frame(moving or falling)
  for _, p in ipairs(players()) do
    local on = not owner and not moving and not falling
    if town.legend[p] ~= on then
      town.legend[p] = on
      game.legend_show(p, on)
    end
  end
  bot_frame(moving or fall ~= nil, e, half)
  if owner or falling or redraw or game.frame() <= struckEnd or game.frame() % 5 == 0 then
    redraw = false
    draw(e, half)
  end
end
