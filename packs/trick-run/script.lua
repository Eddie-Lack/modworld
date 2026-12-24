-- Trick Run: timed runs for points. The glove's own moves are the tricks.
--
-- A run lasts RUN TIME minutes. A trick is one of the glove's moves: a cartwheel, a double jump, a slap in the air,
-- a fist slam, a lob, a catch and the others in TRICKS. Tricks that follow each other make a combo. A combo is worth
-- the sum of its tricks times the number of its tricks. The combo is paid when the glove has stood on the ground for
-- LINK frames without a new trick. A walk on the ball keeps a combo open. A combo is lost, with the special meter,
-- when the glove is hurt, dies, or touches the ground too soon after a trick in the air. That is a fall.
--
-- A trick is worth less each time the player uses it in a run (STALE). In one combo, the same trick counts twice at
-- most.
--
-- Paid combos fill the special meter. A full meter is lit: the glove runs faster and jumps higher, the ball glows,
-- and three orders of moves in one combo become special tricks (SPECIALS). A special trick empties the meter, and its
-- combo doesn't fill it.
--
-- A catch counts only after the glove sent the ball off itself: a lob, a throw or a slap.
--
-- The option MODE picks the game:
--   GOALS       Each level has up to 8 goals: three scores, a combo, the letters G, L, O, V and E on five garibs,
--               a secret garib, knockouts of enemies, and a special trick. The session keeps the goals reached.
--   SCORE RUN   The highest score of the run wins.
--   TURF        The level is cut into squares. A paid combo takes the squares its tricks were done in, when it is
--               worth more than the combo that holds them. The most squares win.
--   SPELL OUT   Players take turns of one combo. After a round, the lowest score gets a letter of the word. In a
--               tie for the lowest, each of the tied gets one. A player with the whole word is out. The last player
--               in wins. When the last players go out together, the highest score of the run wins.
--   FREE PLAY   No clock and no goals.

-- ---- Numbers. A frame is a twentieth of a second.

local LINK = 16             -- frames on the ground before a combo is paid
local AIR_MAX = 90          -- a longer time off the ground is no jump: the glove swims or hangs
local WALK_MAX = 120        -- a walk on the ball or a dribble keeps a combo open for this long
local FALL_FREEZE = 14      -- frames a glove is held after a fall
local READY = 60            -- the count before a run
local FADE = 30             -- the first count waits for the picture's fade at the level's start
local OVERTIME = 200        -- the longest wait for open combos after the clock
local RESULTS = 180         -- how long the results stay
local TURN = 300            -- Spell Out: frames to start a combo
local TURN_GAP = 30         -- Spell Out: frames between two turns, with the result on the screen
local CELL = 300            -- Turf: the side of a square
local SPECIAL_FULL = 1000   -- the special meter's top
local SPECIAL_KEEP = 400    -- a lit meter goes out below this
local SPECIAL_POINTS = 4    -- points of a paid combo for one unit of the meter
local STALE = {100, 75, 50, 25, 10}  -- percent of a trick's value at its 1st, 2nd, ... use in a run
local GARIB_POINTS = 25     -- a garib taken in a combo
local GARIB_LINE = 5        -- garibs in one combo that make a garib line
local WALK_START = 10       -- frames on the ball before the walk is a trick
local WALK_POINTS = 4       -- points for each more frame of the walk
local BIG_AIR = 100         -- a rise this high above the take-off is a trick
local BIG_DROP = 140        -- a landing this far below the take-off is a trick
local LONG_JUMP = 260       -- a jump this far over the ground is a trick
local NAMES_WIDTH = 36      -- letters of the tricks' names that fit in one line of the combo's box

-- The tricks. base is the value, clear the frames the glove must stay in the air after it, and busy the frames
-- the move holds the glove before it can start another.
local TRICKS = {
  cartwheel   = {label = "CARTWHEEL", base = 150, busy = 30},
  double_jump = {label = "DOUBLE JUMP", base = 100, clear = 3},
  air_slap    = {label = "AIR SLAP", base = 150, clear = 5},
  slam        = {label = "FIST SLAM", base = 250, busy = 8},
  slap        = {label = "SLAP", base = 80},
  throw       = {label = "THROW", base = 120, busy = 16},
  lob         = {label = "LOB", base = 100, busy = 12},
  catch       = {label = "CATCH", base = 350},
  bounce      = {label = "DRIBBLE", base = 60},
  climb       = {label = "LEDGE GRAB", base = 200},
  spell       = {label = "BALL SPELL", base = 150, busy = 27},
  frog_jump   = {label = "FROG LEAP", base = 150},
  walk        = {label = "BALL WALK", base = 100},
  big_air     = {label = "BIG AIR", base = 300},
  big_drop    = {label = "BIG DROP", base = 350},
  long_jump   = {label = "LONG JUMP", base = 300},
  garib_line  = {label = "GARIB LINE", base = 300},
  knockout    = {label = "KNOCKOUT", base = 400},
  comet       = {label = "COMET", base = 1500},
  meteor      = {label = "METEOR", base = 2000},
  orbit       = {label = "ORBIT", base = 2500},
}

-- The special tricks: the last moves of the combo, in order, while the meter is lit.
local SPECIALS = {
  {id = "comet", moves = {"cartwheel", "double_jump", "slam"}},
  {id = "meteor", moves = {"bounce", "lob", "double_jump", "slam"}},
  {id = "orbit", moves = {"spell", "lob", "cartwheel", "double_jump", "slam"}},
}

-- The goals of the mode GOALS, in the order of their bits in the session's values.
local SCORE_1, SCORE_2, SCORE_3, COMBO_GOAL = 8000, 20000, 45000, 6000
local KNOCKOUTS = 5
local LETTERS = {"G", "L", "O", "V", "E"}
local G_SCORE1, G_SCORE2, G_SCORE3, G_COMBO, G_LETTERS, G_SECRET, G_KNOCK, G_SPECIAL = 0, 1, 2, 3, 4, 5, 6, 7

local MODE_GOALS, MODE_SCORE, MODE_TURF, MODE_SPELL, MODE_FREE = 0, 1, 2, 3, 4
local WORDS = {"BALL", "GLOVE", "CRYSTAL"}

local LETTER_COLOR, SECRET_COLOR, GOLD = 0x30FFE0, 0x5050FF, 0xFFD020
-- The gloves' colors. The first player's glove is white, as a free square is, so that player has pink.
local TURF_COLORS = {0xFF60B0, 0x60A0FF, 0x70FF70, 0xFFE040, 0xFF6060, 0xC070FF, 0xFFA040, 0x60FFFF}

local LEVEL_NAMES = {
  [9] = "TRAINING", [10] = "ATLANTIS 1", [11] = "ATLANTIS 2", [12] = "ATLANTIS 3", [13] = "ATLANTIS ARENA",
  [14] = "ATLANTIS BONUS", [15] = "CARNIVAL 1", [16] = "CARNIVAL 2", [17] = "CARNIVAL 3", [18] = "CARNIVAL ARENA",
  [19] = "CARNIVAL BONUS", [20] = "PIRATES 1", [21] = "PIRATES 2", [22] = "PIRATES 3", [23] = "PIRATES ARENA",
  [24] = "PIRATES BONUS", [25] = "PREHISTORIC 1", [26] = "PREHISTORIC 2", [27] = "PREHISTORIC 3",
  [28] = "PREHISTORIC ARENA", [29] = "PREHISTORIC BONUS", [30] = "FEAR 1", [31] = "FEAR 2", [32] = "FEAR 3",
  [33] = "FEAR ARENA", [34] = "FEAR BONUS", [35] = "SPACE 1", [36] = "SPACE 2", [37] = "SPACE 3",
  [38] = "SPACE ARENA", [39] = "SPACE ARENA 2", [40] = "SPACE ARENA 3", [41] = "SPACE BONUS",
}

-- ---- Options. The menu reads these lines as they are written.

local function mode_option()
  return game.option(0, "MODE", 0, 0, 4, 1, "GOALS|SCORE RUN|TURF|SPELL OUT|FREE PLAY")
end

local function run_frames()
  return game.option(1, "RUN TIME", 2, 1, 5, 1, "MIN") * 1200
end

local function word()
  return WORDS[game.option(2, "WORD", 1, 0, 2, 1, "BALL|GLOVE|CRYSTAL") + 1]
end

-- ---- State. One table for the level and one for each player keep the script under Lua's limit of local names.

local L = {
  phase = "wait",           -- wait, ready, run, overtime, results
  phaseEnd = 0,             -- the frame the phase ends
  mode = 0,                 -- the mode of this run
  runs = 0,                 -- runs started in this level
  letters = {},             -- GOALS: by place 1 to 5, the garib that carries the letter
  got = {},                 -- by place: true when a player took the letter in this run
  secret = nil,             -- the secret garib
  knocked = 0,              -- enemies knocked out in this level
  knockGoal = 0,            -- how many the goal asks for, 0 for no such goal
  asked = {},               -- by goal: true when the script asked the session to keep it
  turf = {},                -- TURF: by square, {player, points}
  garibCell = nil,          -- by garib: its square
  order = {},               -- SPELL OUT: the players in their order of turns
  turn = 0,                 -- the place in order of the player whose turn it is
  shooter = nil,            -- that player
  turnEnd = 0,              -- the frame by which the shooter must have started a combo
  gapEnd = nil,             -- the frame at which the next turn starts, between two turns
  round = {},               -- by player: the round's score, on the board until the next round's first
  roundOver = false,        -- round holds the last round's scores
  letterCount = {},         -- by player: letters of the word
  winner = nil,             -- the player who won the last run
  tie = false,              -- the last run had no single winner
  home = {},                -- by player: the place where the player came into the level
  seen = {},                -- by player: the frame the player was first seen in the level
  note = "", noteEnd = 0,   -- a line on every screen and the frame it goes away
  dirty = true,             -- the screen must be drawn again
}
local P = {}                -- by player: that player's state

local function new_player()
  return {
    score = 0, best = 0,    -- the run's score and its best combo
    sum = 0, count = 0,     -- the open combo: the sum of its tricks and the number of them
    names = {},             -- its tricks' labels
    moves = {},             -- its moves, for the special tricks
    inCombo = {},           -- by trick: uses in this combo
    used = {},              -- by trick: uses in this run
    cells = {},             -- TURF: the squares of this combo's tricks
    link = 0,               -- the frame at which the combo is paid
    garibs = 0,             -- garibs taken in this combo
    air = false,            -- off the ground
    airTrick = false,       -- a trick was done in this jump
    airStart = 0, takeX = 0, takeY = 0, takeZ = 0, peak = 0,
    clearUntil = 0,         -- a touch of the ground before this frame is a fall
    walk = 0,               -- frames on the ball in a row
    walkTotal = 0,          -- frames on the ball or in a dribble in this combo
    special = 0, lit = false,
    didSpecial = false,     -- the open combo has a special trick
    tossed = false,         -- the glove sent its ball off and hasn't caught it since
    x = nil, z = nil,       -- the glove's place in the last frame
    reset = false,          -- must go back to the start before the run
    cell = nil,             -- TURF: the square the glove is in
    held = 0,               -- held after a fall until this frame
    health = nil,
    frozen = false, watching = nil,
    note = "", noteEnd = 0, -- a line on the screen and the frame it goes away
    noteColor = 0xFFFFFF, noteSize = 1,
  }
end

-- ---- Small helpers

local function players()
  local list = {}
  for p = 0, 15 do
    if game.has_player(p) then
      list[#list + 1] = p
    end
  end
  return list
end

-- A line on one player's screen. A line with a color is large.
local function note(p, text, frames, color)
  local st = P[p]
  if st then
    st.note = text
    st.noteEnd = game.frame() + (frames or 50)
    st.noteColor, st.noteSize = color or 0xFFFFFF, color and 2 or 1
    L.dirty = true
  end
end

-- True while Spell Out has turns. The players who wait see the shooter's glove and texts.
local function turns()
  return L.mode == MODE_SPELL and #L.order >= 2
end

local function show(p, text, frames)
  if turns() and L.shooter == p then
    for q = 0, 15 do
      if P[q] then
        game.show(q, text, frames)
      end
    end
  else
    game.show(p, text, frames)
  end
end

local function level_slot()
  local n = game.level() - 9
  return n // 3, 8 * (n % 3)
end

local function playable()
  local n = game.level()
  return n >= 9 and n <= 41
end

-- True when the session holds goal g of this level, or the script has asked for it.
local function goal_done(g)
  if L.asked[g] then
    return true
  end
  local key, shift = level_slot()
  return (game.session(key) >> (shift + g)) & 1 == 1
end

local function reach_goal(g, label)
  if L.mode ~= MODE_GOALS or goal_done(g) then
    return
  end
  local key, shift = level_slot()
  if game.add_session(key, 1 << (shift + g)) then
    L.asked[g] = true
    L.note, L.noteEnd = "GOAL: " .. label, game.frame() + 80
    L.dirty = true
  end
end

-- The goals this level has now.
local function has_goal(g)
  if g == G_LETTERS then
    return L.letters[5] ~= nil or goal_done(g)
  elseif g == G_SECRET then
    return L.secret ~= nil or goal_done(g)
  elseif g == G_KNOCK then
    return L.knockGoal > 0
  end
  return true
end

-- ---- Goals: the letters and the secret garib

local function untint()
  for i = 1, 5 do
    if L.letters[i] then
      game.tint_garib(L.letters[i], 0xFFFFFF)
    end
  end
  if L.secret then
    game.tint_garib(L.secret, 0xFFFFFF)
  end
  L.letters, L.got, L.secret = {}, {}, nil
end

-- Picks the letters' garibs: the one nearest the start, then four times the garib that is farthest from every
-- garib picked so far. The secret garib is the highest of the others.
local function pick_garibs(sx, sy, sz)
  untint()
  if L.mode ~= MODE_GOALS then
    return
  end
  local free = {}
  for k = 0, game.garib_count() - 1 do
    local x, y, z, there = game.garib(k)
    if x and there then
      free[#free + 1] = {k = k, x = x, y = y, z = z, d = (x - sx) ^ 2 + (y - sy) ^ 2 + (z - sz) ^ 2}
    end
  end
  if not goal_done(G_LETTERS) and #free >= 6 then
    local best = 1
    for i = 2, #free do
      if free[i].d < free[best].d then
        best = i
      end
    end
    for place = 1, 5 do
      local g = table.remove(free, best)
      L.letters[place] = g.k
      game.tint_garib(g.k, LETTER_COLOR)
      best = 1
      for i = 1, #free do
        local f = free[i]
        local d = (f.x - g.x) ^ 2 + (f.y - g.y) ^ 2 + (f.z - g.z) ^ 2
        if place == 1 or d < f.d then
          f.d = d
        end
        if f.d > free[best].d then
          best = i
        end
      end
    end
  end
  if not goal_done(G_SECRET) and #free >= 1 then
    local best = 1
    for i = 2, #free do
      if free[i].y > free[best].y then
        best = i
      end
    end
    L.secret = free[best].k
    game.tint_garib(L.secret, SECRET_COLOR)
  end
end

-- ---- Turf

local function cell_of(x, z)
  return (x // CELL) * 8192 + (z // CELL)
end

local function turf_counts()
  local n = {}
  for _, own in pairs(L.turf) do
    n[own[1]] = (n[own[1]] or 0) + 1
  end
  return n
end

-- A paid combo takes the squares of its tricks that hold no higher combo. The garibs of a square take its
-- holder's color.
local function claim(p, total)
  local st = P[p]
  local took = 0
  for cell in pairs(st.cells) do
    local own = L.turf[cell]
    if not own or (own[1] ~= p and total > own[2]) then
      L.turf[cell] = {p, total}
      took = took + 1
      for k, c in pairs(L.garibCell) do
        if c == cell then
          game.tint_garib(k, TURF_COLORS[p % 8 + 1])
        end
      end
    elseif own[1] == p and total > own[2] then
      own[2] = total
    end
  end
  if took > 0 then
    note(p, "TURF +" .. took, 50, TURF_COLORS[p % 8 + 1])
  end
end

local function turf_start()
  L.turf = {}
  L.garibCell = {}
  for k = 0, game.garib_count() - 1 do
    local x, y, z = game.garib(k)
    if x then
      L.garibCell[k] = cell_of(x, z)
      game.tint_garib(k, 0xFFFFFF)
    end
  end
end

-- ---- Combos

local function reset_combo(st)
  st.sum, st.count = 0, 0
  st.airTrick, st.didSpecial = false, false
  st.names, st.moves, st.inCombo, st.cells = {}, {}, {}, {}
  st.garibs, st.walkTotal = 0, 0
  st.clearUntil = 0
end

local function scoring(p)
  if L.phase ~= "run" and L.phase ~= "overtime" then
    return false
  end
  if L.phase == "overtime" and P[p].count == 0 then
    return false
  end
  return not turns() or (L.shooter == p and not L.gapEnd)
end

local function add_trick(p, id, bonus)
  local st = P[p]
  local t = TRICKS[id]
  local used = st.used[id] or 0
  local value = (t.base + (bonus or 0)) * STALE[used < #STALE and used + 1 or #STALE] // 100
  local again = st.inCombo[id] or 0
  st.inCombo[id] = again + 1
  -- The third use of a trick in one combo adds nothing and does not keep the combo open.
  if again >= 2 then
    return
  end
  st.used[id] = used + 1
  st.sum = st.sum + value
  st.count = st.count + 1
  if st.air then
    st.airTrick = true
  end
  st.names[#st.names + 1] = t.label
  st.link = game.frame() + LINK + (t.busy or 0)
  local x, y, z = game.pos(p)
  if x then
    st.cells[cell_of(x, z)] = true
  end
  if t.base >= 1500 then
    reach_goal(G_SPECIAL, "SPECIAL TRICK")
  end
end

-- The special meter's effects on or off.
local function light(p, on)
  local st = P[p]
  if st.lit ~= on then
    st.lit = on
    if on then
      game.boost(p, 15, 12, 10)
      game.tint_ball(p, GOLD)
      note(p, "SPECIAL", 50, GOLD)
    else
      game.boost(p)
      game.tint_ball(p)
    end
  end
end

-- A move of the glove: a trick, and maybe the last move of a special trick.
local function move(p, id)
  local st = P[p]
  local t = TRICKS[id]
  add_trick(p, id)
  if st.air and t.clear then
    st.clearUntil = game.frame() + t.clear
  end
  st.moves[#st.moves + 1] = id
  if st.lit then
    for _, s in ipairs(SPECIALS) do
      local n, m = #s.moves, #st.moves
      local fits = m >= n
      for i = 1, n do
        if fits and st.moves[m - n + i] ~= s.moves[i] then
          fits = false
        end
      end
      if fits then
        add_trick(p, s.id)
        st.moves = {}
        st.special, st.didSpecial = 0, true
        light(p, false)
        break
      end
    end
  end
end

local spell_turn_done

-- The combo is paid.
local function pay(p)
  local st = P[p]
  local total = st.sum * st.count
  st.score = st.score + total
  if total > st.best then
    st.best = total
  end
  if not st.didSpecial then
    st.special = st.special + total // SPECIAL_POINTS
  end
  if st.special >= SPECIAL_FULL then
    st.special = SPECIAL_FULL
    light(p, true)
  end
  show(p, "LANDED\n" .. total, 40)
  if L.mode == MODE_GOALS then
    if total >= COMBO_GOAL then
      reach_goal(G_COMBO, "COMBO")
    end
    if st.score >= SCORE_1 then
      reach_goal(G_SCORE1, "SCORE")
    end
    if st.score >= SCORE_2 then
      reach_goal(G_SCORE2, "HIGH SCORE")
    end
    if st.score >= SCORE_3 then
      reach_goal(G_SCORE3, "TOP SCORE")
    end
  elseif L.mode == MODE_TURF then
    claim(p, total)
  end
  reset_combo(st)
  L.dirty = true
  if L.mode == MODE_SPELL and L.shooter == p then
    spell_turn_done(total)
  end
end

-- The combo is lost, with the special meter.
local function fall(p)
  local st = P[p]
  local had = st.count > 0
  reset_combo(st)
  st.special = 0
  light(p, false)
  if had then
    st.held = game.frame() + FALL_FREEZE
    show(p, "FALL", 30)
  end
  L.dirty = true
  if L.mode == MODE_SPELL and L.shooter == p and had then
    spell_turn_done(0)
  end
end

-- True while the glove stands on its ball: it has the ball, it stands, and the ball is under it. A glove that holds
-- its ball is level with it, and a glove that bounces it is in the air.
local function on_ball(p, x, y, z)
  if not game.has_ball(p) or not game.on_ground(p) then
    return false
  end
  local bx, by, bz = game.ball_pos(p)
  if not bx then
    return false
  end
  return y - by > 14 and (x - bx) ^ 2 + (z - bz) ^ 2 < 30 * 30
end

-- One frame of a player's combo: the jump's start and end, the walk on the ball, a hurt, and the pay.
local function combo_frame(p)
  local st = P[p]
  local f = game.frame()
  local x, y, z = game.pos(p)
  local health = game.health(p)
  if st.health and health and health < st.health and not game.dying(p) then
    fall(p)
  end
  st.health = health
  if not x or game.dying(p) then
    st.air, st.walk = false, 0
    st.tossed, st.x = false, nil
    return
  end
  -- A jump to another place, as from the pause menu's Checkpoint, brings the ball along.
  if st.x and (x - st.x) ^ 2 + (z - st.z) ^ 2 > 150 * 150 then
    st.tossed = false
  end
  st.x, st.z = x, z
  -- A glove that has its ball is never in a jump: a dribble lifts it off the ground at each bounce.
  local held = game.has_ball(p)
  local ball = on_ball(p, x, y, z)
  local dribble = held and not ball and not game.on_ground(p)
  local ground = held or game.on_ground(p)
  if st.air then
    if y > st.peak then
      st.peak = y
    end
    if ground or ball then
      st.air = false
      if f - st.airStart <= AIR_MAX then
        if f < st.clearUntil and not ball then
          fall(p)
        elseif scoring(p) then
          local far = (x - st.takeX) ^ 2 + (z - st.takeZ) ^ 2
          if st.peak - st.takeY >= BIG_AIR then
            add_trick(p, "big_air")
          end
          if st.takeY - y >= BIG_DROP then
            add_trick(p, "big_drop")
          end
          if far >= LONG_JUMP * LONG_JUMP then
            add_trick(p, "long_jump")
          end
          -- A landing keeps the combo open only after a trick in that jump.
          if st.count > 0 and st.airTrick and st.link < f + LINK then
            st.link = f + LINK
          end
          st.airTrick = false
        end
      end
      st.clearUntil = 0
    end
  elseif not ground and not ball then
    st.air = true
    st.airTrick = false
    st.airStart, st.takeX, st.takeY, st.takeZ, st.peak = f, x, y, z, y
  end
  if dribble and scoring(p) and st.count > 0 then
    -- A dribble keeps the combo open and uses up the same time as a walk on the ball.
    st.walkTotal = st.walkTotal + 1
    if st.walkTotal <= WALK_MAX then
      st.link = f + LINK
    end
  end
  if ball and scoring(p) then
    st.walk = st.walk + 1
    st.walkTotal = st.walkTotal + 1
    -- The walk is a trick once. It pays and keeps the combo open until the combo has WALK_MAX frames of it.
    if st.walkTotal <= WALK_MAX then
      if st.walk == WALK_START then
        add_trick(p, "walk")
      elseif st.walk > WALK_START and st.inCombo.walk then
        st.sum = st.sum + WALK_POINTS
      end
      if st.count > 0 then
        st.link = f + LINK
      end
    end
  else
    st.walk = 0
  end
  if st.count > 0 and not st.air and f >= st.link then
    pay(p)
  end
  -- The special meter runs down while no combo is open.
  if st.count == 0 and st.special > 0 and L.phase == "run" then
    if st.lit then
      st.special = st.special - 2
      if st.special < SPECIAL_KEEP then
        light(p, false)
      end
    elseif f % 4 == 0 then
      st.special = st.special - 1
    end
    if st.special < 0 then
      st.special = 0
    end
  end
end

-- ---- Spell Out

local function spell_in(p)
  return game.has_player(p) and (L.letterCount[p] or 0) < #word()
end

-- The player of the list with the highest score of the run, or nothing when two share it.
local function top_player(list)
  local best, high
  local same = false
  for _, p in ipairs(list) do
    local v = P[p] and P[p].score or 0
    if not best or v > high then
      best, high, same = p, v, false
    elseif v == high then
      same = true
    end
  end
  return not same and best or nil
end

local function spell_next()
  local n = #L.order
  for step = 1, n do
    local i = L.turn + step
    if i > n then
      break
    end
    if spell_in(L.order[i]) then
      L.turn = i
      L.shooter = L.order[i]
      L.turnEnd = game.frame() + TURN
      note(L.shooter, "YOUR TURN", 60)
      return
    end
  end
  -- The round is over: the lowest score gets a letter.
  local low
  for _, p in ipairs(L.order) do
    local v = L.round[p]
    if v and spell_in(p) and (not low or v < low) then
      low = v
    end
  end
  local out = {}
  for _, p in ipairs(L.order) do
    if low and spell_in(p) and L.round[p] == low then
      L.letterCount[p] = (L.letterCount[p] or 0) + 1
      note(p, string.sub(word(), 1, L.letterCount[p]), 80, 0xFF4040)
      if not spell_in(p) then
        out[#out + 1] = p
      end
    end
  end
  L.roundOver = true
  L.turn = 0
  local left, last = 0, nil
  for _, p in ipairs(L.order) do
    if spell_in(p) then
      left, last = left + 1, p
    end
  end
  if left <= 1 then
    if left == 0 then
      last = top_player(out)
    end
    L.winner, L.tie = last, last == nil
    L.shooter = nil
    L.phase = "results"
    L.phaseEnd = game.frame() + RESULTS
  else
    spell_next()
  end
  L.dirty = true
end

spell_turn_done = function(total)
  if L.roundOver then
    L.round, L.roundOver = {}, false
  end
  L.round[L.shooter] = total
  L.gapEnd = game.frame() + TURN_GAP
  L.dirty = true
end

local function spell_start()
  L.order = players()
  L.letterCount, L.round = {}, {}
  L.gapEnd, L.roundOver = nil, false
  L.turn = 0
  L.shooter = nil
  if #L.order >= 2 then
    spell_next()
  end
end

local function spell_frame()
  if #L.order < 2 then
    -- Alone, every combo counts. A second player starts the turns.
    if #players() >= 2 then
      spell_start()
    end
    return
  end
  local s = L.shooter
  if not s or not game.has_player(s) then
    if s then
      L.round[s] = nil
    end
    L.gapEnd = nil
    spell_next()
    return
  end
  if L.gapEnd then
    if game.frame() >= L.gapEnd then
      L.gapEnd = nil
      spell_next()
    end
    return
  end
  if P[s].count == 0 and not P[s].air and game.frame() >= L.turnEnd then
    spell_turn_done(0)
  end
end

-- ---- The screen

local function clock_text(frames)
  local s = (frames + 19) // 20
  local sec = s % 60
  return (s // 60) .. ":" .. (sec < 10 and "0" or "") .. sec
end

local function ranking()
  local list = players()
  local turf = L.mode == MODE_TURF and turf_counts() or nil
  local key = {}
  for _, p in ipairs(list) do
    key[p] = turf and (turf[p] or 0) * 10000000 + P[p].score % 10000000 or P[p].score
  end
  table.sort(list, function(a, b)
    if key[a] ~= key[b] then
      return key[a] > key[b]
    end
    return a < b
  end)
  return list, turf, #list >= 2 and key[list[1]] == key[list[2]]
end

local function goal_line(g, text)
  if not has_goal(g) then
    return nil
  end
  return (goal_done(g) and "* " or "- ") .. text
end

local function letters_text()
  local text = ""
  for i = 1, 5 do
    text = text .. (L.got[i] and LETTERS[i] or ".") .. (i < 5 and " " or "")
  end
  return text
end

-- The board: the goals before and after a run, the ranking in the other modes.
local function board()
  local lines = {}
  local wide = L.phase ~= "run" and L.phase ~= "overtime"
  if not playable() then
    local n = 0
    for key = 0, 10 do
      local v = game.session(key)
      while v > 0 do
        n = n + (v & 1)
        v = v >> 1
      end
    end
    lines[1] = "TRICK RUN"
    lines[2] = "GOALS " .. n
  elseif L.mode == MODE_GOALS then
    if wide then
      local goals = {
        goal_line(G_SCORE1, "SCORE " .. SCORE_1), goal_line(G_SCORE2, "HIGH SCORE " .. SCORE_2),
        goal_line(G_SCORE3, "TOP SCORE " .. SCORE_3), goal_line(G_COMBO, "COMBO " .. COMBO_GOAL),
        goal_line(G_LETTERS, "LETTERS " .. letters_text()), goal_line(G_SECRET, "SECRET GARIB"),
        goal_line(G_KNOCK, "KNOCKOUTS " .. L.knocked .. "/" .. L.knockGoal), goal_line(G_SPECIAL, "SPECIAL TRICK"),
      }
      for g = 1, 8 do
        if goals[g] then
          lines[#lines + 1] = goals[g]
        end
      end
    elseif has_goal(G_LETTERS) and not goal_done(G_LETTERS) then
      lines[1] = letters_text()
    end
  elseif L.mode == MODE_SPELL then
    local w = word()
    for _, p in ipairs(L.order) do
      if #lines < 8 and game.has_player(p) then
        local n = L.letterCount[p] or 0
        lines[#lines + 1] = (p == L.shooter and "* " or "  ") .. "{" .. p .. "} " .. string.sub(w, 1, n) ..
            string.rep(".", #w - n) .. (L.round[p] and " " .. L.round[p] or "")
      end
    end
  elseif L.mode ~= MODE_FREE or wide then
    local list, turf = ranking()
    for i, p in ipairs(list) do
      if i <= 8 then
        lines[i] = i .. " {" .. p .. "} " .. (turf and (turf[p] or 0) or P[p].score)
      end
    end
  end
  local first = 0
  if L.phase == "results" and L.mode ~= MODE_GOALS and (L.winner or L.tie) then
    table.insert(lines, 1, L.winner and "WINNER {" .. L.winner .. "}" or "TIE")
    first = 1
  end
  for i = 1, 8 do
    game.board(i, lines[i] or "")
  end
  return first
end

-- Each player's own items: the clock, the score, the special meter and a note. In Turf, the square under the glove
-- stands in the score's place: the points that hold it, in its holder's color. The screens share HUD_MAX items, so
-- with many players the meters and their frames go first.
-- The line of game.show covers the rows 42 to 68: the clock, the score and the meter sit above it, the note below.
local HUD_MAX = 32
local function hud(first)
  local list = players()
  local n = #list
  local f = game.frame()
  game.hud_clear()
  if not playable() then
    return
  end
  local used = 1 + n
  if L.phase == "ready" then
    local count = (L.phaseEnd - f + 19) // 20
    game.hud_text(-1, 160, 100, "" .. (count < 3 and count or 3), 0xFFFFFF, 3)
  elseif L.phase == "run" and L.mode ~= MODE_SPELL and L.mode ~= MODE_FREE then
    game.hud_text(-1, 160, 12, clock_text(L.phaseEnd - f), L.phaseEnd - f <= 200 and 0xFF4040 or 0xFFFFFF, 2)
  elseif L.phase == "run" and turns() and L.shooter and P[L.shooter] and P[L.shooter].count == 0 and not L.gapEnd then
    game.hud_text(-1, 160, 12, clock_text(L.turnEnd - f), 0xFFFFFF, 2)
  elseif L.mode ~= MODE_SPELL and (L.phase == "overtime" or L.phase == "results") then
    game.hud_text(-1, 160, 12, "TIME", 0xFF4040, 2)
  end
  if f < L.noteEnd then
    game.hud_text(-1, 160, 98, L.note, GOLD, 2)
    used = used + 1
  end
  if L.mode == MODE_TURF then
    -- The holders' colors, beside their lines of the board.
    for i, p in ipairs((ranking())) do
      if i + first <= 8 then
        game.hud_box(-1, 8, 68 + 11 * (i - 1 + first), 6, 7, TURF_COLORS[p % 8 + 1], 255)
        used = used + 1
      end
    end
  end
  for _, p in ipairs(list) do
    if f < P[p].noteEnd then
      used = used + 1
    end
  end
  local bar = used + n <= HUD_MAX
  local frame = used + 2 * n <= HUD_MAX
  for _, p in ipairs(list) do
    local st = P[p]
    local text, color = "" .. st.score, st.lit and GOLD or 0xFFFFFF
    if L.mode == MODE_TURF and (L.phase == "run" or L.phase == "overtime") then
      local own = st.cell and L.turf[st.cell]
      text, color = "SQUARE " .. (own and own[2] or 0), own and TURF_COLORS[own[1] % 8 + 1] or 0xFFFFFF
    end
    game.hud_text(p, 160, 27, text .. (st.lit and not bar and " SP" or ""), color, 1)
    if f < st.noteEnd then
      game.hud_text(p, 160, st.noteSize == 1 and 78 or 82, st.note, st.noteColor, st.noteSize)
    end
    if frame then
      game.hud_box(p, 160, 36, 62, 6, 0x000000, 140)
    end
    if bar then
      local w = st.special * 60 // SPECIAL_FULL
      if w > 0 then
        game.hud_box(p, 130 + w // 2, 36, w, 4, st.lit and GOLD or 0x40A0FF, 220)
      end
    end
  end
end

-- The open combo under the glove: its sum and its number of tricks, then the newest tricks that fit in one line.
local function combo_text(p)
  local st = P[p]
  local text = ""
  for i = #st.names, 1, -1 do
    local more = st.names[i] .. (text == "" and "" or " + ") .. text
    if #more > NAMES_WIDTH then
      break
    end
    text = more
  end
  show(p, st.sum .. " * " .. st.count .. "\n" .. text, 4)
end

-- ---- The run

local function hold(p, on)
  local st = P[p]
  if st.frozen ~= on then
    st.frozen = on
    game.freeze(p, on)
  end
end

local function watch(p, q)
  local st = P[p]
  if st.watching ~= q then
    st.watching = q
    if q then
      game.watch(p, q)
    else
      game.watch(p)
    end
  end
end

-- A run after the level's first starts as the first did: each glove at the place where it came into the level, whole,
-- with its ball. A glove that is dying comes a little later. A glove that holds its ball can't be placed: it slides
-- there from the start.
local function reset_player(p)
  local st, h = P[p], L.home[p]
  if st.reset then
    if not game.to_start(p) then
      return
    end
    st.reset = false
    game.set_health(p, 3)
    if h and not game.has_ball(p) then
      game.place(p, h[1], h[2], h[3])
      game.ball_place(p, h[1], h[2] + 60, h[3])
    end
  elseif h then
    local x, _, z = game.pos(p)
    local dx, dz = h[1] - (x or h[1]), h[3] - (z or h[3])
    local d = math.sqrt(dx * dx + dz * dz)
    if d > 8 and d < 700 then
      local v = d > 60 and 6 or 3
      game.push(p, dx / d * v, 0, dz / d * v)
    end
  end
end

-- The mode of the next run, with its garibs. The options come a few frames after a level's start, so the first count
-- can begin with another mode.
local function set_mode()
  local list = players()
  local sx, sy, sz = 0, 0, 0
  L.mode = mode_option()
  if list[1] then
    sx, sy, sz = game.checkpoint(list[1])
  end
  pick_garibs(sx or 0, sy or 0, sz or 0)
  if L.mode == MODE_TURF then
    turf_start()
  end
  L.dirty = true
end

local function start_ready(again)
  local list = players()
  L.phase = "ready"
  L.phaseEnd = game.frame() + READY + (again and 0 or FADE)
  L.winner, L.tie = nil, false
  L.shooter, L.gapEnd = nil, nil
  L.order, L.round, L.letterCount, L.roundOver = list, {}, {}, false
  for _, p in ipairs(list) do
    local old = P[p]
    local st = new_player()
    st.frozen, st.watching, st.lit = old.frozen, old.watching, old.lit
    P[p] = st
    light(p, false)
    st.reset = again
  end
  set_mode()
end

local function start_run()
  L.phase = "run"
  L.runs = L.runs + 1
  L.phaseEnd = game.frame() + run_frames()
  if L.mode == MODE_SPELL then
    spell_start()
  end
  L.note, L.noteEnd = "GO", game.frame() + 30
  L.dirty = true
end

local function end_run()
  local list, _, same = ranking()
  L.phase = "results"
  L.phaseEnd = game.frame() + RESULTS
  L.tie = same
  L.winner = #list >= 2 and not same and list[1] or nil
  for _, p in ipairs(list) do
    game.show(p, "SCORE " .. P[p].score .. "\nBEST COMBO " .. P[p].best, RESULTS)
  end
  L.dirty = true
end

function on_start()
  if playable() then
    game.lock_exit(true)
    local n = 0
    for k = 0, game.enemy_count() - 1 do
      local x, y, z, kind, alive = game.enemy(k)
      if alive then
        n = n + 1
      end
    end
    L.knockGoal = n < KNOCKOUTS and n or KNOCKOUTS
  end
end

function on_join(p)
  P[p] = new_player()
  L.dirty = true
  if turns() and L.phase == "run" then
    L.order[#L.order + 1] = p
  end
end

function on_leave(p)
  P[p], L.home[p], L.seen[p] = nil, nil, nil
  L.dirty = true
end

function on_action(p, name)
  local st = P[p]
  if not st or not playable() then
    return
  end
  if name == "lob" or name == "throw" or name == "slap" or name == "air_slap" then
    st.tossed = true
  elseif name == "catch" then
    local own = st.tossed
    st.tossed = false
    if not own then
      return
    end
  end
  if TRICKS[name] and scoring(p) and game.frame() >= st.held then
    move(p, name)
    L.dirty = true
  end
end

function on_death(p)
  if P[p] then
    fall(p)
  end
end

function on_garib(p)
  local st = P[p]
  if not st or not playable() then
    return
  end
  if st.count > 0 and scoring(p) then
    st.sum = st.sum + GARIB_POINTS
    st.garibs = st.garibs + 1
    st.link = game.frame() + LINK
    if st.garibs == GARIB_LINE then
      add_trick(p, "garib_line")
    end
  end
  if L.mode ~= MODE_GOALS or L.phase == "ready" or L.phase == "wait" then
    return
  end
  for i = 1, 5 do
    if L.letters[i] and not L.got[i] then
      local x, y, z, there = game.garib(L.letters[i])
      if not there then
        L.got[i] = true
        note(p, "LETTER " .. LETTERS[i])
        L.dirty = true
      end
    end
  end
  if L.letters[5] and L.got[1] and L.got[2] and L.got[3] and L.got[4] and L.got[5] then
    reach_goal(G_LETTERS, "LETTERS")
  end
  if L.secret then
    local x, y, z, there = game.garib(L.secret)
    if not there then
      L.secret = nil
      reach_goal(G_SECRET, "SECRET GARIB")
    end
  end
end

function on_enemy_death(k, p)
  if not p or not P[p] or not playable() then
    return
  end
  if scoring(p) then
    add_trick(p, "knockout")
  end
  if L.phase == "run" or L.phase == "overtime" then
    L.knocked = L.knocked + 1
    if L.knockGoal > 0 and L.knocked >= L.knockGoal then
      reach_goal(G_KNOCK, "KNOCKOUTS")
    end
    L.dirty = true
  end
end

function on_session(key)
  L.dirty = true
end

-- ---- The computer's players (the Debug menu's Bots). A bot walks to a garib, to its ball or some way over safe
-- ground, then does a row of moves. BOT_ROWS and BOT_BALL hold the rows: the frame and the button of each press, and
-- the row's length. A row ends with a wait for the combo's pay. way is the safe ground that a long row needs.
local A, B, Z = 0x8000, 0x4000, 0x2000
local BOT_ROWS = {
  {{0, Z}, {34, A}, {42, A}, {48, Z}, len = 84},
  {{0, A}, {8, A}, {14, Z}, len = 54},
  {{0, Z}, {34, Z}, {68, A}, {76, A}, {82, Z}, way = 360, len = 118},
  {{0, A}, {8, Z}, {30, Z}, {64, A}, {72, A}, way = 280, len = 116},
}
local BOT_BALL = {
  {{0, B}, {6, A}, {7, A}, {8, A}, {9, A}, len = 50},
  {{0, A}, under = 40, len = 70},
  {{0, A}, {42, B}, {48, A}, {49, A}, {50, A}, {51, A}, under = 40, len = 90},
}
local BOT_REACH = 200       -- the way a cartwheel or a slapped ball needs
local bots = {}

-- True when the way from the bot over dist units in the direction dx, dz has ground without a deep drop or a wall.
local function bot_safe(x, y, z, dx, dz, dist)
  local h = game.ground(x, y, z)
  if not h then
    return false
  end
  for d = 40, dist, 40 do
    local g = game.ground(x + dx * d, h + 20, z + dz * d)
    if not g or g < h - 45 or g > h + 40 then
      return false
    end
    h = g
  end
  return true
end

local function rotate(dx, dz, a)
  local c, s = math.cos(a), math.sin(a)
  return dx * c - dz * s, dx * s + dz * c
end

-- A safe direction near dx, dz: that one, or the first that is safe to its left or right.
local function bot_turn(x, y, z, dx, dz, dist)
  local side = game.random(2) == 1 and 1 or -1
  for k = 0, 8 do
    local a = (k + 1) // 2 * (k % 2 == 0 and side or -side) * 0.7854
    local ux, uz = rotate(dx, dz, a)
    if bot_safe(x, y, z, ux, uz, dist) then
      return ux, uz
    end
  end
end

-- Where the bot goes next: its ball, a garib nearby (a letter before the others), or its first place in the level.
local function bot_target(p, b, x, y, z)
  local bx, by, bz = game.ball_pos(p)
  if bx and not game.has_ball(p) and by > y - 60 and by < y + 60 and game.random(3) ~= 1 then
    local d = (bx - x) ^ 2 + (bz - z) ^ 2
    if d < 500 * 500 then
      return bx, bz, true
    end
  end
  local best, gx, gz
  for k = 0, game.garib_count() - 1 do
    local kx, ky, kz, there = game.garib(k)
    if there and not b.bad[k] and ky < y + 70 and ky > y - 70 then
      local d = (kx - x) ^ 2 + (kz - z) ^ 2
      for i = 1, 5 do
        if L.letters[i] == k then
          d = d / 9
        end
      end
      if d < 1000 * 1000 and (not best or d < best) then
        best, gx, gz = d, kx, kz
        b.garib = k
      end
    end
  end
  if best then
    return gx, gz, false
  end
  b.garib = nil
  local h = L.home[p]
  if h and (h[1] - x) ^ 2 + (h[3] - z) ^ 2 > 300 * 300 then
    return h[1], h[3], false
  end
end

local function bot_play(p, b, f)
  local x, y, z = game.pos(p)
  local bx, _, bz = game.ball_pos(p)
  local has = game.has_ball(p)
  if b.row then
    local t = f - b.start
    local buttons = 0
    for _, press in ipairs(b.row) do
      if t == press[1] or t == press[1] + 1 then
        buttons = press[2]
      end
    end
    if b.row.under and t > 2 and t < b.row.under and bx and (bx - x) ^ 2 + (bz - z) ^ 2 > 100 then
      game.walk(p, bx, bz, buttons)
    else
      game.press(p, buttons)
    end
    if t >= b.row.len then
      b.row, b.dx = nil, nil
    end
    return
  end
  if not b.dx or b.wall then
    -- A new way: straight to the target, or around what is in between.
    local tx, tz, ball = bot_target(p, b, x, y, z)
    local dx, dz
    if tx then
      local d = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2)
      if d > 1 then
        dx, dz = (tx - x) / d, (tz - z) / d
      end
    end
    if b.wall then
      -- Away from the wall, in any direction of that half.
      dx, dz = rotate(-b.dx, -b.dz, (game.random(200) - 100) / 100)
      tx, tz, ball, b.wall = nil, nil, false, false
    elseif not dx then
      local a = game.random(628) / 100
      dx, dz = math.cos(a), math.sin(a)
    end
    b.tx, b.tz, b.ball = tx, tz, ball
    b.dx, b.dz = bot_turn(x, y, z, dx, dz, 120)
    b.straight = b.dx == dx and b.dz == dz
    b.go = f + 60
    b.px, b.pz, b.look = x, z, f + 10
    if not b.dx then
      b.dx, b.dz, b.go = dx, dz, f
    end
  end
  local there = has and b.ball or b.tx and (b.tx - x) ^ 2 + (b.tz - z) ^ 2 < 30 * 30
  if f >= b.look then
    -- No way made: a wall. The garib is behind it.
    if (x - b.px) ^ 2 + (z - b.pz) ^ 2 < 15 * 15 then
      b.go = f
      b.wall = true
      if b.garib then
        b.bad[b.garib] = true
      end
    end
    b.px, b.pz, b.look = x, z, f + 10
  end
  if b.wall then
    game.press(p)
    return
  end
  if f < b.go and not there and bot_safe(x, y, z, b.dx, b.dz, 80) then
    if b.ball and bx then
      b.tx, b.tz = bx, bz
    end
    if b.straight and b.tx then
      game.walk(p, b.tx, b.tz)
    else
      game.walk(p, x + b.dx * 200, z + b.dz * 200)
    end
    return
  end
  -- The row needs a safe way ahead. Two steps turn the glove.
  if not b.face then
    local dx, dz = bot_turn(x, y, z, b.dx, b.dz, BOT_REACH)
    b.face, b.dx, b.dz = f + 3, dx or b.dx, dz or b.dz
    b.safe = dx ~= nil
  end
  if f < b.face and b.safe then
    game.walk(p, x + b.dx * 200, z + b.dz * 200)
    return
  end
  b.face = nil
  local rows = has and BOT_BALL or BOT_ROWS
  local row = rows[game.random(#rows)]
  for side = -1, 1 do
    local dx, dz = rotate(b.dx, b.dz, side * 0.3)
    b.safe = b.safe and bot_safe(x, y, z, dx, dz, row.way or BOT_REACH)
  end
  b.row = b.safe and row or BOT_ROWS[2]
  -- The glove comes to a stop first: a press in the last step is lost.
  b.start = f + 10
  game.press(p)
end

local function bot_frame(f)
  for _, p in ipairs(players()) do
    if game.bot(p) then
      local play = (L.phase == "run" or (L.phase == "overtime" and P[p].count > 0)) and not game.dying(p) and
          (not turns() or (L.shooter == p and not L.gapEnd))
      if play and game.pos(p) then
        bots[p] = bots[p] or {bad = {}}
        bot_play(p, bots[p], f)
      else
        bots[p] = nil
        game.press(p)
      end
    end
  end
end

function on_frame()
  local f = game.frame()
  local list = players()
  if not playable() then
    if f % 20 == 0 then
      hud(board())
    end
    return
  end
  for _, p in ipairs(list) do
    if not P[p] then
      P[p] = new_player()
    end
    L.seen[p] = L.seen[p] or f
    if not L.home[p] and f >= L.seen[p] + 3 then
      local x, y, z = game.pos(p)
      if x then
        L.home[p] = {x, y, z}
      end
    end
  end
  bot_frame(f)
  if L.phase == "wait" then
    if #list > 0 then
      start_ready(false)
    end
  elseif L.phase == "ready" then
    if L.mode ~= mode_option() then
      set_mode()
    end
    if L.runs > 0 then
      for _, p in ipairs(list) do
        reset_player(p)
      end
    end
    if f >= L.phaseEnd then
      start_run()
    end
  elseif L.phase == "run" then
    if L.mode == MODE_SPELL then
      spell_frame()
    elseif L.mode ~= MODE_FREE and f >= L.phaseEnd then
      L.phase = "overtime"
      L.phaseEnd = f + OVERTIME
    end
  elseif L.phase == "overtime" then
    local open = false
    for _, p in ipairs(list) do
      open = open or P[p].count > 0
    end
    if not open or f >= L.phaseEnd then
      for _, p in ipairs(list) do
        reset_combo(P[p])
      end
      end_run()
    end
  elseif L.phase == "results" then
    if f >= L.phaseEnd then
      start_ready(true)
    end
  end
  local waits = turns() and L.phase == "run" and L.shooter ~= nil
  for _, p in ipairs(list) do
    local st = P[p]
    combo_frame(p)
    hold(p, L.phase == "ready" or L.phase == "results" or f < st.held or (waits and p ~= L.shooter) or
        (L.phase == "overtime" and st.count == 0 and not st.air))
    watch(p, waits and p ~= L.shooter and L.shooter or nil)
    if st.count > 0 then
      combo_text(p)
    end
    if f == st.noteEnd or f == L.noteEnd then
      L.dirty = true
    end
    if L.mode == MODE_TURF then
      local x, _, z = game.pos(p)
      local cell = x and cell_of(x, z)
      if cell ~= st.cell then
        st.cell = cell
        L.dirty = true
      end
    end
  end
  if L.dirty or f % 20 == 0 then
    L.dirty = false
    hud(board())
  end
end
