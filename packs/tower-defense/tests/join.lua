-- A test of a late player and of a creep lost to the game, for the runner (tests/README.md). The runner's two
-- players are there from the start, so the test takes player 2 out of the script's list and calls on_join for it
-- during wave 1. Then it calls on_enemy_death for a creep on the path, as the game does when a glove kills one.
tdFail = 0
local fails, note = 0, ""
local function check(ok, what)
  if not ok then
    fails = fails + 1
    note = note .. what .. "; "
  end
end

local old_frame = on_frame
local before, lost
function on_frame()
  local f = game.frame()
  if f == 200 then
    players[1] = nil
  elseif f == 760 then
    check(G.phase == "wave" and G.wave == 1, "wave 1 runs")
    on_join(1)
    local s = players[1]
    check(s and s.gold == optGold() and s.picks == 1, "a late player gets the start gold and a pick")
    on_join(1)
    check(players[1] == s, "a second join changes nothing")
    G.wave = 6
    players[1] = nil
    on_join(1)
    check(players[1].gold == optGold() + 150 and players[1].picks == 2, "a player who joins in wave 6 gets 150 more and two picks")
    G.wave = 1
  elseif f == 770 then
    check(#creeps > 0, "creeps walk")
    lost = creeps[1].slot
    before = {alive = G.alive, pool = #pool, enemies = game.enemy_count()}
    on_enemy_death(lost.k, 0)
    check(G.alive == before.alive - 1 and lost.lost and not lost.creep, "the lost creep leaves the wave")
  elseif f == 772 then
    check(#pool == before.pool + 1 and game.enemy_count() == before.enemies + 1, "a spare enemy takes its place")
    check(pool[#pool].look == lost.look, "the spare is of the same kind")
  elseif f == 880 then
    check(G.phase == "wave" or G.phase == "build", "the game goes on")
    check(G.lives == optLives() or G.lives < optLives(), "lives are counted")
  end
  old_frame()
  tdFail = fails
  tdOut1 = fails .. " failed " .. note
end
