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
-- and three orders of moves in one combo become special tricks (SPECIALS).
--
-- The option MODE picks the game:
--   GOALS       Each level has up to 8 goals: three scores, a combo, the letters G, L, O, V and E on five garibs,
--               a secret garib, knockouts of enemies, and a special trick. The session keeps the goals reached.
--   SCORE RUN   The highest score of the run wins.
--   TURF        The level is cut into squares. A paid combo takes the squares its tricks were done in, when it is
--               worth more than the combo that holds them. The most squares win.
--   SPELL OUT   Players take turns of one combo. After a round, the lowest score gets a letter of the word. A
--               player with the whole word is out. The last player in wins.
--   FREE PLAY   No clock and no goals.

-- ---- Numbers. A frame is a twentieth of a second.

local LINK = 16             -- frames on the ground before a combo is paid
local AIR_MAX = 90          -- a longer time off the ground is no jump: the glove swims or hangs
local WALK_MAX = 120        -- a walk on the ball or a dribble keeps a combo open for this long
local FALL_FREEZE = 14      -- frames a glove is held after a fall
local READY = 60            -- the count before a run
local OVERTIME = 200        -- the longest wait for open combos after the clock
local RESULTS = 180         -- how long the results stay
local TURN = 300            -- Spell Out: frames to start a combo
local CELL = 300            -- Turf: the side of a square
local SPECIAL_FULL = 1000   -- the special meter's top
local SPECIAL_KEEP = 400    -- a lit meter goes out below this
local SPECIAL_POINTS = 8    -- points of a paid combo for one unit of the meter
local STALE = {100, 75, 50, 25, 10}  -- percent of a trick's value at its 1st, 2nd, ... use in a run
local GARIB_POINTS = 25     -- a garib taken in a combo
local GARIB_LINE = 5        -- garibs in one combo that make a garib line
local WALK_START = 10       -- frames on the ball before the walk is a trick
local WALK_POINTS = 4       -- points for each more frame of the walk
local BIG_AIR = 100         -- a rise this high above the take-off is a trick
local BIG_DROP = 140        -- a landing this far below the take-off is a trick
local LONG_JUMP = 260       -- a jump this far over the ground is a trick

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
local TURF_COLORS = {0xFF4040, 0x4060FF, 0x40FF60, 0xFF40FF, 0x40FFFF, 0xFFA020, 0xA060FF, 0x909090}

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
  round = {},               -- by player: the round's score
  letterCount = {},         -- by player: letters of the word
  winner = nil,             -- the player who won the last run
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
    held = 0,               -- held after a fall until this frame
    health = nil,
    frozen = false, watching = nil,
    note = "", noteEnd = 0, -- a line on the screen and the frame it goes away
    textEnd = 0,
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

local function note(p, text, frames)
  local st = P[p]
  if st then
    st.note = text
    st.noteEnd = game.frame() + (frames or 50)
    L.dirty = true
  end
end

local function note_all(text, frames)
  for p = 0, 15 do
    note(p, text, frames)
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
    note_all("GOAL: " .. label, 80)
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
    note(p, "TURF +" .. took)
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
  st.airTrick = false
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
  return L.mode ~= MODE_SPELL or L.shooter == p or #L.order < 2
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
        break
      end
    end
  end
end

local spell_turn_done

local function light(p, on)
  local st = P[p]
  if st.lit ~= on then
    st.lit = on
    if on then
      game.boost(p, 15, 12, 10)
      game.tint_ball(p, GOLD)
      note(p, "SPECIAL")
    else
      game.boost(p)
      game.tint_ball(p)
    end
  end
end

-- The combo is paid.
local function pay(p)
  local st = P[p]
  local total = st.sum * st.count
  st.score = st.score + total
  if total > st.best then
    st.best = total
  end
  st.special = st.special + total // SPECIAL_POINTS
  if st.special >= SPECIAL_FULL then
    st.special = SPECIAL_FULL
    light(p, true)
  end
  game.show(p, "LANDED\n" .. total, 40)
  st.textEnd = game.frame() + 40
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
    game.show(p, "FALL", 30)
    st.textEnd = game.frame() + 30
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
    return
  end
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
      note_all("TURN: {" .. L.shooter .. "}", 60)
      return
    end
  end
  -- The round is over: the lowest score gets a letter, unless every score is the same.
  local low, high
  for _, p in ipairs(L.order) do
    local s = L.round[p]
    if s and spell_in(p) then
      low = (not low or s < low) and s or low
      high = (not high or s > high) and s or high
    end
  end
  if low and low < high then
    for _, p in ipairs(L.order) do
      if L.round[p] == low and spell_in(p) then
        L.letterCount[p] = (L.letterCount[p] or 0) + 1
        note(p, string.sub(word(), 1, L.letterCount[p]), 80)
      end
    end
  end
  L.round = {}
  L.turn = 0
  local left, last = 0, nil
  for _, p in ipairs(L.order) do
    if spell_in(p) then
      left, last = left + 1, p
    end
  end
  if left <= 1 and #L.order >= 2 then
    L.winner = last
    L.shooter = nil
    L.phase = "results"
    L.phaseEnd = game.frame() + RESULTS
  else
    spell_next()
  end
  L.dirty = true
end

spell_turn_done = function(total)
  L.round[L.shooter] = total
  spell_next()
end

local function spell_start()
  L.order = players()
  L.letterCount, L.round = {}, {}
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
    spell_next()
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
  return list, turf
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
            string.rep(".", #w - n)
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
  if L.phase == "results" and L.winner and L.mode ~= MODE_GOALS and #lines < 8 then
    table.insert(lines, 1, "WINNER {" .. L.winner .. "}")
  end
  for i = 1, 8 do
    game.board(i, lines[i] or "")
  end
end

-- Each player's own items: the clock, the score, the special meter and a note. The screens share 32 items.
-- The line of game.show covers the rows 42 to 68: the clock, the score and the meter sit above it, the note below.
local function hud()
  local list = players()
  local n = #list
  local f = game.frame()
  game.hud_clear()
  if not playable() then
    return
  end
  if L.phase == "ready" then
    game.hud_text(-1, 160, 100, "" .. (L.phaseEnd - f + 19) // 20, 0xFFFFFF, 3)
  elseif L.phase == "run" and L.mode ~= MODE_SPELL and L.mode ~= MODE_FREE then
    game.hud_text(-1, 160, 12, clock_text(L.phaseEnd - f), L.phaseEnd - f <= 200 and 0xFF4040 or 0xFFFFFF, 2)
  elseif L.phase == "run" and L.mode == MODE_SPELL and L.shooter and P[L.shooter].count == 0 then
    game.hud_text(-1, 160, 12, clock_text(L.turnEnd - f), 0xFFFFFF, 2)
  elseif L.phase == "overtime" or L.phase == "results" then
    game.hud_text(-1, 160, 12, "TIME", 0xFF4040, 2)
  end
  for _, p in ipairs(list) do
    local st = P[p]
    local bar = 2 * n + 1 <= 32
    game.hud_text(p, 160, 27, st.score .. (st.lit and not bar and " SP" or ""), st.lit and GOLD or 0xFFFFFF, 1)
    if bar then
      local w = st.special * 60 // SPECIAL_FULL
      if w > 0 then
        game.hud_box(p, 130 + w // 2, 36, w, 4, st.lit and GOLD or 0x40A0FF, 220)
      end
      if 3 * n + 1 <= 32 then
        game.hud_box(p, 160, 36, 62, 6, 0x000000, 140)
      end
    end
    if 4 * n + 1 <= 32 and f < st.noteEnd then
      game.hud_text(p, 160, 78, st.note, 0xFFFFFF, 1)
    end
  end
end

-- The open combo under the glove: its tricks, then its sum and its number of tricks.
local function combo_text(p)
  local st = P[p]
  if st.count == 0 then
    return
  end
  local text = ""
  for i = #st.names, 1, -1 do
    local more = st.names[i] .. (text == "" and "" or " + ") .. text
    if #more > 56 then
      break
    end
    text = more
  end
  game.show(p, text .. "\n" .. st.sum .. " * " .. st.count, 4)
  st.textEnd = 0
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

local function start_ready(again)
  local list = players()
  L.phase = "ready"
  L.phaseEnd = game.frame() + READY
  L.mode = mode_option()
  L.winner = nil
  L.shooter = nil
  for _, p in ipairs(list) do
    local old = P[p]
    local st = new_player()
    st.frozen, st.watching, st.lit = old.frozen, old.watching, old.lit
    P[p] = st
    light(p, false)
    if again then
      game.to_start(p)
    end
  end
  local sx, sy, sz = 0, 0, 0
  if list[1] then
    sx, sy, sz = game.checkpoint(list[1])
  end
  pick_garibs(sx or 0, sy or 0, sz or 0)
  if L.mode == MODE_TURF then
    turf_start()
  end
  L.dirty = true
end

local function start_run()
  local was = L.mode
  L.phase = "run"
  L.runs = L.runs + 1
  L.mode = mode_option()
  L.phaseEnd = game.frame() + run_frames()
  -- The options come a few frames after a level's start: the first count may have had another mode.
  if L.mode ~= was then
    local list = players()
    local sx, sy, sz = 0, 0, 0
    if list[1] then
      sx, sy, sz = game.checkpoint(list[1])
    end
    pick_garibs(sx or 0, sy or 0, sz or 0)
    if L.mode == MODE_TURF then
      turf_start()
    end
  end
  if L.mode == MODE_SPELL then
    spell_start()
  end
  note_all("GO", 30)
  L.dirty = true
end

local function end_run()
  local list = ranking()
  L.phase = "results"
  L.phaseEnd = game.frame() + RESULTS
  L.winner = #list >= 2 and list[1] or nil
  for _, p in ipairs(list) do
    game.show(p, "SCORE " .. P[p].score .. "\nBEST COMBO " .. P[p].best, RESULTS)
    P[p].textEnd = game.frame() + RESULTS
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
  if L.mode == MODE_SPELL and L.phase == "run" and #L.order >= 2 then
    L.order[#L.order + 1] = p
  end
end

function on_leave(p)
  P[p] = nil
  L.dirty = true
end

function on_action(p, name)
  local st = P[p]
  if not st or not playable() then
    return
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

-- ---- The computer's players (the Debug menu's Bots). A bot does two rows of moves in turn. Without the ball: a
-- cartwheel, a double jump and a fist slam. At the ball: a lob with a run under it, a dribble and a slap in the air.
local function bot_frame(f)
  for _, p in ipairs(players()) do
    if game.bot(p) then
      local buttons = 0
      local t = (f + p * 17) % 120
      local with_ball = ((f + p * 17) // 120 + p) % 2 == 1
      local run = (L.phase == "run" or L.phase == "overtime") and not game.dying(p)
      if not run then
        game.press(p)
      elseif with_ball then
        local x, _, z = game.pos(p)
        local bx, _, bz = game.ball_pos(p)
        if game.has_ball(p) then
          if t < 2 or (t >= 50 and t < 52) then
            buttons = t < 2 and 0x8000 or 0x4000
          elseif t >= 56 and t < 62 then
            buttons = 0x8000
          end
        end
        if bx and (bx - x) ^ 2 + (bz - z) ^ 2 > 100 then
          game.walk(p, bx, bz, buttons)
        else
          game.press(p, buttons)
        end
      else
        if t < 2 or (t >= 48 and t < 50) then
          buttons = 0x2000
        elseif (t >= 34 and t < 36) or (t >= 42 and t < 44) then
          buttons = 0x8000
        end
        game.press(p, buttons)
      end
    end
  end
end

function on_frame()
  local f = game.frame()
  local list = players()
  if not playable() then
    if f % 20 == 0 then
      board()
      hud()
    end
    return
  end
  for _, p in ipairs(list) do
    if not P[p] then
      P[p] = new_player()
    end
  end
  bot_frame(f)
  if L.phase == "wait" then
    if #list > 0 then
      start_ready(false)
    end
  elseif L.phase == "ready" then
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
  local turns = L.mode == MODE_SPELL and L.phase == "run" and L.shooter ~= nil
  for _, p in ipairs(list) do
    local st = P[p]
    combo_frame(p)
    hold(p, L.phase == "ready" or L.phase == "results" or f < st.held or
        (L.phase == "overtime" and st.count == 0 and not st.air))
    watch(p, turns and p ~= L.shooter and L.shooter or nil)
    if st.count > 0 then
      combo_text(p)
    end
    if f == st.noteEnd then
      L.dirty = true
    end
  end
  if L.dirty or f % 20 == 0 then
    L.dirty = false
    board()
    hud()
  end
end
