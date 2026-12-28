-- Trick Run: timed runs for points. The glove's own moves are the tricks.
--
-- A run lasts RUN TIME minutes. A trick is one of the glove's moves: a cartwheel, a double jump, a slap in the air,
-- a fist slam, a lob, a catch and the others in TRICKS. Tricks that follow each other make a combo. A combo is worth
-- the sum of its tricks times the number of its tricks. The combo is paid when the glove has stood on the ground for
-- LINK frames without a new trick. A walk on the ball keeps a combo open. A combo is lost, with the special meter,
-- when the glove is hurt, dies, or touches the ground too soon after a trick in the air. That is a fall.
--
-- A trick is worth less each time the player uses it in a run (STALE). In SPELL OUT each round starts anew. In one
-- combo, the same trick counts twice at most.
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
--               tie for the lowest, each of the tied gets one. The next round begins with the next player. A player
--               with the whole word is out. The last player in wins. When the last players go out together, the
--               highest score of the run wins.
--   FREE PLAY   No clock and no goals.
--
-- Nothing hurts a glove that the script holds: before and after a run, after a fall, and in the other players' turns
-- of SPELL OUT.
-- The calls game.tips, effect, sound and sees are newer than the others, and so are 96 items on the screens. An
-- older game plays without them.

-- ---- Numbers. A frame is a twentieth of a second.

local LINK = 16             -- frames on the ground before a combo is paid
local AIR_MAX = 90          -- a longer time off the ground is no jump: the glove swims or hangs
local WALK_MAX = 120        -- a walk on the ball or a dribble keeps a combo open for this long
local FALL_FREEZE = 14      -- frames a glove is held after a fall
local READY = 60            -- the count before a run
local FADE = 30             -- the first count waits for the picture's fade at the level's start
local OVERTIME = 100        -- the longest wait for open combos after the clock
local RESULTS = 180         -- how long the results stay
local TURN = 160            -- Spell Out: frames to start a combo
local TURN_GAP = 30         -- Spell Out: frames between two turns, with the result on the screen
local ROUND_GAP = 50        -- Spell Out: frames between two rounds, with the new letters on the screen
local CELL = 300            -- Turf: the side of a square
local SPECIAL_FULL = 1000   -- the special meter's top
local SPECIAL_KEEP = 400    -- a lit meter goes out below this
local SPECIAL_POINTS = 4    -- points of a paid combo for one unit of the meter
local METER_LOSS = 100      -- a loss of this much of the meter is a fall on the screen, without a combo too
local STALE = {100, 75, 50, 25, 10}  -- percent of a trick's value at its 1st, 2nd, ... use in a run (SPELL OUT: a round)
local GARIB_POINTS = 25     -- a garib taken in a combo
local GARIB_LINE = 5        -- garibs in one combo that make a garib line
local WALK_START = 10       -- frames on the ball before the walk is a trick
local WALK_POINTS = 4       -- points for each more frame of the walk
local BIG_AIR = 100         -- a rise this high above the take-off is a trick
local BIG_DROP = 140        -- a landing this far below the take-off is a trick
local LONG_JUMP = 260       -- a jump this far over the ground is a trick
local VIEW_BACK, VIEW_UP = 170, 80  -- that camera's place behind the glove and over it
local VIEW = 40             -- frames of a later run's count in which the script holds the camera
local NAMES_WIDTH = 28      -- letters of the tricks' names that fit in one line of the combo's box
local NEW_HUD = game.effect ~= nil  -- the screens take 96 items in place of 32, and {N} is a name in their texts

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

local LETTER_COLOR, SECRET_COLOR, GOLD, RED = 0x30FFE0, 0x5050FF, 0xFFD020, 0xFF4040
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
  losers = {},              -- the players who got a letter in the last round, until the next one starts
  round = {},               -- by player: the round's score, on the board until the next round's first
  roundOver = false,        -- round holds the last round's scores
  letterCount = {},         -- by player: letters of the word
  winner = nil,             -- the player who won the last run
  tie = false,              -- the last run had no single winner
  home = {},                -- by player: the place where the player came into the level, and the way with the best view
  seen = {},                -- by player: the frame the player was first seen in the level
  note = "", noteEnd = 0,   -- a line on every screen and the frame it goes away
  noteBy = nil,             -- the player whose name stands under it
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
    used = {},              -- by trick: uses in this run, or in this round of SPELL OUT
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
    fetch = false,          -- the script brings the ball: from a later run's count until the glove has it
    viewEnd = nil,          -- the frame at which the script lets go of the camera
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

-- A sound of the game for one player, or for everyone with -1.
local function sound(p, kind)
  if game.sound then
    game.sound(p, kind)
  end
end

-- A burst at a player's glove.
local function effect(kind, p)
  local x, y, z = game.pos(p)
  if x and game.effect then
    game.effect(kind, x, y + 10, z)
  end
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

local function reach_goal(g, label, p)
  if L.mode ~= MODE_GOALS or goal_done(g) then
    return
  end
  local key, shift = level_slot()
  if game.add_session(key, 1 << (shift + g)) then
    L.asked[g] = true
    L.note, L.noteEnd, L.noteBy = "GOAL: " .. label, game.frame() + 80, p
    L.dirty = true
    sound(-1, "good")
    effect("sparkles", p)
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
    sound(p, "pickup")
    effect("sparkles", p)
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
    reach_goal(G_SPECIAL, "SPECIAL TRICK", p)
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
      sound(p, "checkpoint")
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
        effect("burst", p)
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
      reach_goal(G_COMBO, "COMBO", p)
    end
    if st.score >= SCORE_1 then
      reach_goal(G_SCORE1, "SCORE", p)
    end
    if st.score >= SCORE_2 then
      reach_goal(G_SCORE2, "HIGH SCORE", p)
    end
    if st.score >= SCORE_3 then
      reach_goal(G_SCORE3, "TOP SCORE", p)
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
  local had, meter = st.count > 0, st.special
  reset_combo(st)
  st.special = 0
  light(p, false)
  if had then
    st.held = game.frame() + FALL_FREEZE
  end
  if had or meter >= METER_LOSS then
    show(p, "FALL", 30)
    sound(p, "bad")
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
  -- After the clock, a walk and a dribble don't keep a combo open.
  local clock = L.phase == "run"
  if dribble and scoring(p) and st.count > 0 then
    -- A dribble keeps the combo open and uses up the same time as a walk on the ball.
    st.walkTotal = st.walkTotal + 1
    if clock and st.walkTotal <= WALK_MAX then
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
      if clock and st.count > 0 then
        st.link = f + LINK
      end
    end
  else
    st.walk = 0
  end
  if st.count > 0 and not st.air and f >= st.link then
    pay(p)
  end
  -- The special meter runs down while no combo is open. It waits in the other players' turns.
  if st.count == 0 and st.special > 0 and L.phase == "run" and scoring(p) then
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
      L.losers = {}
      note(L.shooter, "YOUR TURN", 60)
      sound(L.shooter, "select")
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
      L.losers[#L.losers + 1] = p
      if not NEW_HUD then
        note(p, string.sub(word(), 1, L.letterCount[p]), ROUND_GAP, RED)
      end
      sound(p, "bad")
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
    sound(-1, "good")
  else
    -- The next round begins with the next player. The letters stay on the screen until then.
    repeat
      table.insert(L.order, (table.remove(L.order, 1)))
    until spell_in(L.order[1])
    for _, p in ipairs(L.order) do
      if P[p] then
        P[p].used = {}
      end
    end
    L.gapEnd = game.frame() + ROUND_GAP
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
  L.gapEnd, L.roundOver, L.losers = nil, false, {}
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
    -- Between two rounds the next one waits all the same.
    if not L.gapEnd or not L.roundOver then
      L.gapEnd = nil
      spell_next()
      return
    end
  end
  if L.gapEnd then
    if game.frame() >= L.gapEnd then
      L.gapEnd = nil
      spell_next()
    end
    return
  end
  -- A glove that swims or hangs is in no jump: its turn doesn't wait for a landing.
  local st, f = P[s], game.frame()
  local jump = st.air and f - st.airStart <= AIR_MAX
  if st.count > 0 and st.air and not jump and f >= st.link then
    pay(s)
  elseif st.count == 0 and not jump and f >= L.turnEnd then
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

local function letters_text()
  local text = ""
  for i = 1, 5 do
    text = text .. (L.got[i] and LETTERS[i] or ".") .. (i < 5 and " " or "")
  end
  return text
end

-- The end of a run that has a winner or a tie.
local function winner_text()
  if L.phase == "results" and L.mode ~= MODE_GOALS and (L.winner or L.tie) then
    return L.winner and "WINNER {" .. L.winner .. "}" or "TIE"
  end
end

-- The board: the goals before and after a run, the ranking in the other modes. Gives the colors of the marks beside
-- its lines: gold for a goal that is done and for the player whose turn it is, and in Turf the holders' colors.
local function board()
  local lines, marks = {}, {}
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
        {G_SCORE1, "SCORE " .. SCORE_1}, {G_SCORE2, "HIGH SCORE " .. SCORE_2}, {G_SCORE3, "TOP SCORE " .. SCORE_3},
        {G_COMBO, "COMBO " .. COMBO_GOAL}, {G_LETTERS, "LETTERS " .. letters_text()}, {G_SECRET, "SECRET GARIB"},
        {G_KNOCK, "KNOCKOUTS " .. L.knocked .. "/" .. L.knockGoal}, {G_SPECIAL, "SPECIAL TRICK"},
      }
      for _, g in ipairs(goals) do
        if has_goal(g[1]) then
          lines[#lines + 1] = g[2]
          marks[#lines] = goal_done(g[1]) and GOLD or 0x202020
        end
      end
    elseif has_goal(G_LETTERS) and not goal_done(G_LETTERS) then
      lines[1] = letters_text()
    end
  elseif L.mode == MODE_SPELL then
    local w = word()
    for _, p in ipairs(players()) do
      if #lines < 8 then
        local n = L.letterCount[p] or 0
        lines[#lines + 1] = "{" .. p .. "} " .. string.sub(w, 1, n) .. string.rep(".", #w - n) ..
            (L.round[p] and " " .. L.round[p] or "")
        marks[#lines] = p == L.shooter and GOLD or nil
      end
    end
  elseif L.mode ~= MODE_FREE or wide then
    local list, turf = ranking()
    for i, p in ipairs(list) do
      if i <= 8 then
        lines[i] = i .. " {" .. p .. "} " .. (turf and (turf[p] or 0) or P[p].score)
        if turf then
          marks[i] = TURF_COLORS[p % 8 + 1]
          -- The score breaks a tie of the squares. Only a tie for the first place shows it: a picture has room for about
          -- 180 letters.
          local first = turf[list[1]] or 0
          if L.phase == "results" and i <= 3 and first == (turf[list[2]] or 0) and first == (turf[p] or 0) then
            lines[i] = lines[i] .. "  " .. P[p].score
          end
        end
      end
    end
  end
  -- An older game has no names in the texts of hud, which shows the winner otherwise.
  if winner_text() and not NEW_HUD then
    table.insert(lines, 1, winner_text())
    for i = 8, 1, -1 do
      marks[i + 1] = marks[i]
    end
    marks[1] = nil
  end
  for i = 1, 8 do
    game.board(i, lines[i] or "")
  end
  return marks
end

-- The first player with an open combo.
local function open_player()
  for _, p in ipairs(players()) do
    if P[p].count > 0 then
      return p
    end
  end
end

-- Each player's own items: the clock, the score, the special meter and a note. In Turf, the square under the glove
-- stands in the score's place: the points that hold it, in its holder's color. The screens share HUD_MAX items, so
-- with many players the meters and their frames go first.
-- The line of game.show covers the rows 42 to 68: the clock, the score and the meter sit above it, the note below.
local HUD_MAX = NEW_HUD and 96 or 32
local function hud(marks)
  local list = players()
  local n = #list
  local f = game.frame()
  game.hud_clear()
  if not playable() or n == 0 then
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
    if L.noteBy and NEW_HUD and n >= 2 then
      game.hud_text(-1, 160, 114, "{" .. L.noteBy .. "}", 0xFFFFFF, 1)
      used = used + 1
    end
  end
  if NEW_HUD then
    -- Spell Out: who got a letter in the round. In a tie, the first three of them.
    for i = 1, #L.losers < 3 and #L.losers or 3 do
      local p = L.losers[i]
      game.hud_text(-1, 160, 82 + 18 * (i - 1), "{" .. p .. "} " .. string.sub(word(), 1, L.letterCount[p] or 0), RED, 2)
      used = used + 1
    end
  end
  if winner_text() and NEW_HUD then
    game.hud_text(-1, 160, 182, winner_text(), GOLD, 2)
    used = used + 1
  end
  -- After the clock: whose combo is still open.
  local open = NEW_HUD and L.phase == "overtime" and open_player()
  for i = 1, 8 do
    if marks[i] then
      game.hud_box(-1, 8, 68 + 11 * (i - 1), 6, 7, marks[i], 255)
      used = used + 1
    end
  end
  for _, p in ipairs(list) do
    if f < P[p].noteEnd or open then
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
    -- A player's own note, the round's letters and the open combo's name share one place.
    if f < st.noteEnd and not (NEW_HUD and #L.losers > 0) then
      game.hud_text(p, 160, st.noteSize == 1 and 78 or 82, st.note, st.noteColor, st.noteSize)
    elseif open then
      game.hud_text(p, 160, 78, "{" .. open .. "}", 0xFFFFFF, 1)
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
  text = st.sum .. " * " .. st.count .. "\n" .. text
  show(p, text, 4)
  -- After the clock, those who wait see the open combo.
  if L.phase == "overtime" and p == open_player() then
    for _, q in ipairs(players()) do
      if P[q].count == 0 then
        game.show(q, text, 4)
      end
    end
  end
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

-- True when a glove stands safely at a place: ground under it and around it.
local STEPS = {{0, 0}, {20, 0}, {-20, 0}, {0, 20}, {0, -20}}
local function solid(x, y, z)
  for _, d in ipairs(STEPS) do
    local g = game.ground(x + d[1], y + 90, z + d[2])
    if not g or g < y - 120 then
      return false
    end
  end
  return true
end

-- Keeps the place where a player came into the level. The game puts the players in a row, which can go on past the
-- edge of a small start. Such a player gets a free place around the start.
local function set_home(p, x, y, z)
  local cx, cy, cz = game.checkpoint(p)
  if cx and not solid(x, y, z) then
    local hx, hy, hz = cx, cy, cz
    local best
    for i = -4, 4 do
      for j = -4, 4 do
        local tx, tz, d = cx + i * 36, cz + j * 36, i * i + j * j
        if (not best or d < best) and solid(tx, cy, tz) then
          local free = true
          for q = 0, 15 do
            local o = L.home[q]
            if o and (o[1] - tx) ^ 2 + (o[3] - tz) ^ 2 < 34 * 34 then
              free = false
            end
          end
          if free then
            best, hx, hz = d, tx, tz
          end
        end
      end
    end
    x, y, z = hx, hy, hz
    game.place(p, x, y, z)
  end
  L.home[p] = {x, y, z, look = 0, far = -1}
end

-- True when nothing of the level is between two places. An older game only looks for a wall's top at the second.
local function clear(x, y, z, tx, ty, tz)
  if game.sees then
    return game.sees(x, y, z, tx, ty, tz)
  end
  local g = game.ground(tx, ty, tz)
  return g ~= nil and g < y and g > y - 100
end

-- Looks in one of eight directions from a player's first place, for the view at a later run's start. The best one has
-- room for the camera behind the glove and the longest open ground ahead. One look a frame keeps the work small.
local function look_around(h)
  local a = h.look * 0.7854
  h.look = h.look + 1
  local x, y, z, dx, dz = h[1], h[2], h[3], math.sin(a), math.cos(a)
  if not clear(x, y + 25, z, x - dx * (VIEW_BACK + 30), y + VIEW_UP, z - dz * (VIEW_BACK + 30)) then
    return
  end
  local far = 0
  for d = 80, 640, 80 do
    local g = game.ground(x + dx * d, y + 40, z + dz * d)
    if not g or g < y - 120 or not clear(x, y + 40, z, x + dx * d, g + 40, z + dz * d) then
      break
    end
    far = d
  end
  if far > h.far then
    h.far, h.angle, h.dx, h.dz = far, a, dx, dz
  end
end

-- A run after the level's first starts as the first did: each glove at the place where it came into the level, whole,
-- with its ball, and with a clear view. A glove that is dying comes a little later. A glove that holds its ball can't
-- be placed: it slides there from the start. The ball can be stuck to a part of the level for a while, so the script
-- brings it until the glove has it.
local function reset_player(p)
  local st, h, f = P[p], L.home[p], game.frame()
  if st.reset then
    if not game.to_start(p) then
      return
    end
    st.reset, st.fetch = false, true
    game.set_health(p, 3)
    if h then
      st.viewEnd = h.angle and f + VIEW or nil
      if not game.has_ball(p) then
        game.place(p, h[1], h[2], h[3])
        game.ball_place(p, h[1], h[2] + 45, h[3])
      end
    end
    return
  end
  local x, y, z = game.pos(p)
  if not h or not x then
    return
  end
  local dx, dz = h[1] - x, h[3] - z
  local d = math.sqrt(dx * dx + dz * dz)
  if game.has_ball(p) then
    if d > 8 and d < 700 then
      local v = d > 60 and 6 or 3
      game.push(p, dx / d * v, 0, dz / d * v)
    end
  elseif f % 12 == 0 then
    if d > 8 then
      game.place(p, h[1], h[2], h[3])
    end
    game.ball_place(p, h[1], h[2] + 45, h[3])
  end
  if st.viewEnd and f < st.viewEnd then
    game.turn(p, h.angle)
    game.camera(p, x - h.dx * VIEW_BACK, y + VIEW_UP, z - h.dz * VIEW_BACK, x, y + 25, z)
  end
end

-- An enemy can knock the ball away in the count. The script goes on bringing it in the run's first seconds.
local function fetch_ball(p, f)
  local st = P[p]
  if not st.fetch then
    return
  end
  local x, y, z = game.pos(p)
  if game.has_ball(p) or f > L.phaseEnd - run_frames() + 40 then
    st.fetch = false
  elseif x and f % 12 == 0 then
    game.ball_place(p, x, y + 45, z)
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
  L.order, L.round, L.letterCount, L.roundOver, L.losers = list, {}, {}, false, {}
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
  L.note, L.noteEnd, L.noteBy = "GO", game.frame() + 30, nil
  sound(-1, "start")
  L.dirty = true
end

local function end_run()
  local list, _, same = ranking()
  L.phase = "results"
  L.phaseEnd = game.frame() + RESULTS
  L.tie = same
  L.winner = #list >= 2 and not same and list[1] or nil
  sound(-1, "good")
  for _, p in ipairs(list) do
    game.show(p, "SCORE " .. P[p].score .. "\nBEST COMBO " .. P[p].best, RESULTS)
  end
  L.dirty = true
end

function on_start()
  if playable() then
    -- The button for tricks also opens Mr Tip's box.
    if game.tips then
      game.tips(false)
    end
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

-- The seat may go to another player: nothing of the run names it any more.
function on_leave(p)
  P[p], L.home[p], L.seen[p] = nil, nil, nil
  L.letterCount[p], L.round[p] = nil, nil
  for i = #L.order, 1, -1 do
    if L.order[i] == p then
      table.remove(L.order, i)
      if i <= L.turn then
        L.turn = L.turn - 1
      end
    end
  end
  for i = #L.losers, 1, -1 do
    if L.losers[i] == p then
      table.remove(L.losers, i)
    end
  end
  for cell, own in pairs(L.turf) do
    if own[1] == p then
      L.turf[cell] = nil
      for k, c in pairs(L.garibCell or {}) do
        if c == cell then
          game.tint_garib(k, 0xFFFFFF)
        end
      end
    end
  end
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

-- Hooks: a glove that the script holds can't get away, so nothing hurts it or kills it.
function before_hurt(p)
  return not (P[p] and P[p].frozen)
end

function before_death(p)
  return not (P[p] and P[p].frozen)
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
    reach_goal(G_LETTERS, "LETTERS", p)
  end
  if L.secret then
    local x, y, z, there = game.garib(L.secret)
    if not there then
      L.secret = nil
      reach_goal(G_SECRET, "SECRET GARIB", p)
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
      reach_goal(G_KNOCK, "KNOCKOUTS", p)
    end
    L.dirty = true
  end
end

function on_session(key)
  L.dirty = true
end

-- ---- The computer's players (the Debug menu's Bots). A bot walks to a garib, to its ball or some way over safe
-- ground, then does a row of moves. BOT_ROWS and BOT_BALL hold the rows. Each press has its frame, its button, and
-- how many frames it is held, 2 when left out. len is the row's length: it ends with a wait for the combo's pay.
-- way is the safe ground that a long row needs. under is the frame until which the bot follows its lobbed ball.
-- tricks are the row's tricks, and special is the special trick that it ends with while the meter is lit.
-- spot marks a row that stays where it is. ball marks a row that sends the ball a short way ahead.
local A, B, Z, SPELL = 0x8000, 0x4000, 0x2000, 0x4010
local BOT_ROWS = {
  {{0, Z}, {34, A}, {42, A}, {48, Z}, len = 84, tricks = {"cartwheel", "double_jump", "slam"}, special = "comet"},
  {{0, A}, {8, A}, {14, Z}, spot = true, len = 54, tricks = {"double_jump", "slam"}},
  {{0, Z}, {34, Z}, {68, A}, {76, A}, {82, Z}, way = 360, len = 118,
      tricks = {"cartwheel", "cartwheel", "double_jump", "slam"}, special = "comet"},
  {{0, A}, {8, Z}, {30, Z}, {64, A}, {72, A}, way = 280, len = 116, tricks = {"slam", "cartwheel", "double_jump"}},
  {{0, B, 10}, {10, SPELL, 3}, {34, Z}, {68, A}, {76, A}, {82, Z}, len = 118,
      tricks = {"spell", "cartwheel", "double_jump", "slam"}, special = "comet"},
  {{0, B, 10}, {10, SPELL, 3}, {36, A}, {44, A}, {50, Z}, spot = true, len = 86,
      tricks = {"spell", "double_jump", "slam"}},
}
local BOT_BALL = {
  {{0, B}, {6, A, 4}, ball = true, len = 50, tricks = {"bounce", "air_slap"}},
  {{0, A}, under = 40, ball = true, len = 70, tricks = {"lob", "catch"}},
  {{0, A}, {42, B}, {48, A, 4}, under = 40, ball = true, len = 90,
      tricks = {"lob", "catch", "bounce", "air_slap"}},
  {{0, B, 28}, {48, Z}, {82, A}, {90, A}, {96, Z}, way = 280, len = 132,
      tricks = {"throw", "cartwheel", "double_jump", "slam"}, special = "comet"},
  {{0, B, 28}, {50, A}, {58, A}, {64, Z}, len = 100, tricks = {"throw", "double_jump", "slam"}},
}
local BOT_REACH = 200       -- the way a cartwheel or a slapped ball needs
local BOT_BALL_REACH = 150  -- and the way that a lobbed ball needs, with the steps that turn the glove
local BOT_BALL_LAND = 90    -- the part of it that is left once the glove stands
local BOT_IDLE = 100        -- frames without a row after which the bot does one where it stands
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
  if bx and not game.has_ball(p) and by > y - 60 and by < y + 60 and game.random(5) ~= 1 then
    local d = (bx - x) ^ 2 + (bz - z) ^ 2
    if d < 800 * 800 then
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

-- The points a row pays the player now, when all of its tricks work.
local function bot_worth(st, row)
  local sum, n = 0, #row.tricks
  local more = {}
  for _, id in ipairs(row.tricks) do
    local used = (st.used[id] or 0) + (more[id] or 0)
    more[id] = (more[id] or 0) + 1
    sum = sum + TRICKS[id].base * STALE[used < #STALE and used + 1 or #STALE] // 100
  end
  if st.lit and row.special then
    sum, n = sum + TRICKS[row.special].base, n + 1
  end
  return sum * n
end

-- The row for now: the one worth most among those with safe ground, with some chance in it. Without safe ground, a
-- row on the spot, or with a short safe way ahead (near) a row for the ball. A bot with only worn rows of that kind
-- walks on half the time: then it gives nothing. A bot that must do a row does one, as in each turn of Spell Out.
local function bot_row(st, rows, safe, near, must, ground)
  local best, row = -1, nil
  for _, r in ipairs(rows) do
    -- In Spell Out every round starts without wear, and the bots would all do the same row.
    local v = (safe or r.spot or r.ball and near) and bot_worth(st, r) * (turns() and game.random(100) or
        50 + game.random(50)) or -1
    if v > best and (not safe or ground(r.way or BOT_REACH)) then
      best, row = v, r
    end
  end
  if not row or ((row.spot or row.ball) and best < 200 * 75 and not must and game.random(2) > 1) then
    return nil
  end
  return row
end

local function bot_play(p, b, f)
  local x, y, z = game.pos(p)
  local bx, _, bz = game.ball_pos(p)
  local has = game.has_ball(p)
  b.last = b.last or f
  local must = turns() or f - b.last > BOT_IDLE
  if b.row then
    local t = f - b.start
    -- The glove slides on for some way with its ball. When it stands at an edge now, the bot looks for another place.
    if t == 0 and b.row.ball and not bot_safe(x, y, z, b.dx, b.dz, BOT_BALL_LAND) then
      b.row, b.dx = nil, nil
      game.press(p)
      return
    end
    local buttons = 0
    for _, press in ipairs(b.row) do
      if t >= press[1] and t < press[1] + (press[3] or 2) then
        buttons = press[2]
      end
    end
    local d = bx and math.sqrt((bx - x) ^ 2 + (bz - z) ^ 2) or 0
    if b.row.under and t > 2 and t < b.row.under and d > 10 and
        bot_safe(x, y, z, (bx - x) / d, (bz - z) / d, 40) then
      game.walk(p, bx, bz, buttons)
    else
      game.press(p, buttons)
    end
    if t >= b.row.len then
      b.row, b.dx, b.last = nil, nil, f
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
    b.go = f + (turns() and 25 or 60)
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
  if f < b.go and not there and (not must or turns()) and bot_safe(x, y, z, b.dx, b.dz, 80) then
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
    b.safe = dx ~= nil
    if has and not dx then
      dx, dz = bot_turn(x, y, z, b.dx, b.dz, BOT_BALL_REACH)
    end
    b.near = dx ~= nil
    b.face, b.dx, b.dz = f + 3, dx or b.dx, dz or b.dz
  end
  if f < b.face and b.near then
    game.walk(p, x + b.dx * 200, z + b.dz * 200)
    return
  end
  b.face = nil
  b.row = bot_row(P[p], has and BOT_BALL or BOT_ROWS, b.safe, b.near, must, function(dist)
    for side = -1, 1 do
      local dx, dz = rotate(b.dx, b.dz, side * 0.3)
      if not bot_safe(x, y, z, dx, dz, dist) then
        return false
      end
    end
    return true
  end)
  if not b.row then
    -- It walks on, to try again at another place.
    b.dx = nil
    if b.last < f - BOT_IDLE // 2 then
      b.last = f - BOT_IDLE // 2
    end
    game.press(p)
    return
  end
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
        set_home(p, x, y, z)
      end
    end
  end
  for _, p in ipairs(list) do
    local h = L.home[p]
    if h and h.look < 8 then
      look_around(h)
      break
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
    local left = L.phaseEnd - f
    if left % 20 == 0 and left > 0 and left <= 60 then
      sound(-1, "tick")
    end
    if f >= L.phaseEnd then
      start_run()
    end
  elseif L.phase == "run" then
    for _, p in ipairs(list) do
      fetch_ball(p, f)
    end
    if L.mode ~= mode_option() and (L.mode == MODE_FREE or L.mode == MODE_SPELL and not turns()) then
      -- These runs have no end of their own: another mode starts at once.
      start_ready(true)
    elseif L.mode == MODE_SPELL then
      spell_frame()
    elseif L.mode ~= MODE_FREE and f >= L.phaseEnd then
      L.phase = "overtime"
      L.phaseEnd = f + OVERTIME
      L.dirty = true
    end
  elseif L.phase == "overtime" then
    local open = false
    for _, p in ipairs(list) do
      open = open or P[p].count > 0
    end
    if not open or f >= L.phaseEnd then
      for _, p in ipairs(list) do
        if P[p].count > 0 then
          pay(p)
        end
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
    if st.viewEnd and (f >= st.viewEnd or L.phase ~= "ready") then
      st.viewEnd = nil
      game.camera(p)
    end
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
