-- Tests of the rules, for the runner (tests/README.md). These lines come after the script, so they see its values.
-- The level starts three times. Run 1: the build rules, a leak, a boss's leak and a defeat. Run 2: a wave beaten
-- by towers, the gold for it, and a victory with one wave. Run 3: the counts of both, kept by the session.
-- The session's value 5 counts the failed checks of the runs before.
tdFail = 0
local fails, checks = 0, 0
local run = game.session(0) + game.session(1) + 1
local step = 0
local note = {}

local function check(ok, what)
  checks = checks + 1
  if not ok then
    fails = fails + 1
    note[#note + 1] = what
    game.add_session(5, 1)
  end
end

local function gives(p, text, what)
  check(players[p].message == text, what .. ": " .. players[p].message)
end

-- One wave in run 2, and a short build time.
local realWaves = optWaves
optWaves = function()
  return run == 2 and 1 or realWaves()
end

local function buildRules()
  local s = players[0]
  check(multiplier(1, 2) == 1.75 and multiplier(2, 1) == 0.5 and multiplier(1, 3) == 1 and multiplier(4, 1) == 1.75
        and multiplier(0, 3) == 1 and multiplier(2, 0) == 1, "the elements' circle")
  local x, z = along(0)
  local x2, z2 = along(G.length)
  check(G.length == 1900 and x == -190 and z == -160 and x2 == 190 and z2 == 160, "the path's ends and length")
  check(s.gold == 100 and s.picks == 1 and players[1].picks == 1, "the start: 100 gold and one pick")
  s.choice = 1
  build(0, 3, -158)
  gives(0, "PATH", "no tower on the path")
  build(0, 500, 0)
  gives(0, "OUTSIDE", "no tower outside the map")
  build(0, 4, -123)
  check(#towers == 1 and towers[1].x == 0 and towers[1].z == -120 and s.gold == 60, "a tower on the grid for 40")
  build(0, 0, -120)
  gives(0, "TAKEN", "no tower on a tower")
  s.choice = 3
  build(0, 40, -120)
  gives(0, "NO TIDE", "no tower of an element that is not picked")
  s.choice = 1
  build(0, 40, -120)
  build(0, 80, -120)
  gives(0, "NO GOLD", "no tower without the gold")
  check(#towers == 2 and s.gold == 20, "two towers, 20 gold left")
  s.gold = 1000
  upgrade(0, towers[1])
  upgrade(0, towers[1])
  check(towers[1].level == 3 and s.gold == 790, "two upgrades for 60 and 150")
  upgrade(0, towers[1])
  gives(0, "TOP LEVEL", "no fourth level")
  upgrade(1, towers[1])
  gives(1, "NOT YOURS", "no upgrade of another player's tower")
  sell(1, towers[1])
  check(#towers == 2, "no sale of another player's tower")
  s.levels[1] = 1
  s.choice = 3
  build(0, -40, -120)
  check(#towers == 3 and towers[3].kind == 3, "a tower of a picked element")
  upgrade(0, towers[3])
  gives(0, "NO TIDE 2", "an element's tower stops at its owner's level")
  s.levels[1] = 2
  upgrade(0, towers[3])
  check(towers[3].level == 2, "and goes on with the next pick")
  local k, before = towers[1].pickup, s.gold
  sell(0, towers[1])
  local _, _, _, _, there = game.pickup(k)
  check(#towers == 2 and s.gold == before + 175 and not there, "a sale gives 70 percent back and removes the tower")
  s.gold = 200
  interest()
  check(s.gold == 208, "interest of 4 percent")
  -- No towers for the leak test.
  while #towers > 0 do
    sell(0, towers[1])
  end
  s.gold = 0
  check(G.builds == 128 - 10 - 3, "the builds left count each tower once")
  -- Each of the two players may build half of the towers. A sale gives no build back.
  check(buildsLeft(0) == 59 - 3 and buildsLeft(1) == 59, "each player has an equal share of the builds")
  s.built, s.gold = 59, 1000
  build(0, 0, -120)
  gives(0, "NO BUILDS LEFT", "no tower past a player's share")
  s.built, s.gold = 3, 0
  -- A build time gets short when no player can buy.
  local other = players[1]
  local gold, picks, own = other.gold, other.picks, s.picks
  G.timer, s.picks = game.frame() + 300, 0
  shortenBuildTime()
  check(G.timer == game.frame() + 300, "a build time stays while a player has gold or a pick")
  other.gold, other.picks = 39, 0
  shortenBuildTime()
  check(G.timer == game.frame() + 100, "a build time gets short when nobody can buy a tower")
  other.gold, other.picks, s.picks = gold, picks, own
end

local old_frame = on_frame
function on_frame()
  old_frame()
  local f = game.frame()
  check(game.enemy_count() <= 30 and #pool <= 30, "the level never holds more than 30 enemies")
  if G.phase == "wait" then
    return
  end
  for _, c in ipairs(creeps) do
    local _, y = game.enemy(c.slot.k)
    check(c.laps > 0 or c.d < 20 or y > -10, "the creeps walk on the floor")
  end
  if run == 1 then
    if step == 0 then
      step = 1
      buildRules()
      G.timer = f + 1
    elseif step == 1 and G.phase == "wave" and G.lives < 30 then
      -- The first grunt reached the end: one life, and it walks again.
      step = 2
      check(G.lives == 29 and creeps[1].laps == 1 and creeps[1].d < 10, "a leak takes one life and the creep walks again")
      check(G.alive + G.toSpawn == 12, "the wave keeps its creeps")
      -- On to a boss wave: the wave ends, and the next is wave 5.
      for i = #creeps, 1, -1 do
        removeCreep(creeps[i])
      end
      G.toSpawn = 0
      G.wave = 4
    elseif step == 2 and G.phase == "build" then
      step = 3
      check(players[0].gold == 20 + 4 * 4, "the bonus for a beaten wave")
      G.timer = f + 1
    elseif step == 3 and G.phase == "wave" and G.wave == 5 and G.lives < 29 then
      step = 4
      check(G.lives == 24 and creeps[1].boss, "a boss's leak takes five lives")
      check(creeps[1].max == waveHealth(5) * 16, "a boss has 16 creeps' health")
      G.lives = 5
    elseif step == 4 and G.phase == "lost" then
      step = 5
      check(#creeps == 0 and G.lives <= 0, "no lives: defeat, and the creeps are gone")
    end
  elseif run == 2 then
    local s = players[0]
    if step == 0 then
      step = 1
      -- Strong towers along the first lane: TIDE at level 3 and a SUN.
      s.levels[1], s.levels[4], s.gold = 3, 3, 5000
      s.picks = 0
      for i, x in ipairs({-80, -40, 0, 40, 80}) do
        s.choice = i == 3 and 6 or 3
        build(0, x, -120)
        upgrade(0, towers[i])
        upgrade(0, towers[i])
      end
      check(#towers == 5 and towers[3].level == 3, "five towers at level 3")
      s.gold = 0
      players[1].gold = 0
      G.timer = f + 1
    elseif step == 1 and G.phase == "wave" and #creeps > 0 and creeps[1].slow > 0 then
      step = 2
      check(creeps[1].slow == 50, "a TIDE tower at level 3 slows by half")
    elseif (step == 1 or step == 2) and G.phase == "won" then
      step = 3
      -- Wave 1 pays 73 a player's share times the scale for two players, by the creep, and 24 for the wave.
      local bounty = int(73 * 1.75) // 12 * 12
      check(G.lives == 30, "no leak past the towers")
      check(s.gold == bounty + 24 and players[1].gold == 24, "the kills pay the towers' owner, the wave pays both")
    end
  elseif run == 3 and step == 0 then
    step = 1
    check(game.session(0) == 1 and game.session(1) == 1, "one victory and one defeat counted")
  end
  tdFail = fails + game.session(5)
  tdLine = "run " .. run .. " step " .. step .. " " .. G.phase .. " wave " .. G.wave .. " lives " .. G.lives
           .. (note[1] and (" FAILED: " .. note[#note]) or "")
  tdOut1 = "run " .. run .. ": " .. checks .. " checks, " .. tdFail .. " failed in all"
  for i = 1, 8 do
    _G["tdOut" .. (i + 1)] = note[i] and ("FAILED: " .. note[i]) or ""
  end
end
