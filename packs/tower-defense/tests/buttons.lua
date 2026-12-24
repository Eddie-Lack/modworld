-- A test of the players' buttons, for the runner with buttons.txt (tests/README.md). Player 1 (the script's 0)
-- steps to EMBER with R and picks it with Z, steps to the EMBER tower with R twice, builds it with Z, tries an
-- upgrade with Z, and sells it with Z held. Player 2 picks TIDE and builds a DART.
tdFail = 0
local fails, note = 0, ""
local function check(ok, what)
  if not ok then
    fails = fails + 1
    note = note .. what .. "; "
  end
end

local old_frame = on_frame
function on_frame()
  old_frame()
  local f = game.frame()
  local a, b = players[0], players[1]
  if f == 140 then
    local x, _, z = game.pos(0)
    check(x == -36 and z == 40, "the first glove stands at its start")
    check(a.picks == 1 and b.picks == 1 and a.pick == 1, "each player has a pick")
  elseif f == 168 then
    check(a.levels[2] == 1 and a.picks == 0, "R then Z picks EMBER")
    check(b.levels[1] == 1 and b.picks == 0, "Z picks TIDE")
  elseif f == 186 then
    check(a.choice == 4, "R steps over the tower of an element that is not picked")
  elseif f == 200 then
    check(#towers == 2, "two towers")
    check(a.gold == 30 and b.gold == 60, "an EMBER tower for 70 and a DART for 40")
    local t = towerAt(-40, 40, 5)
    check(t and t.kind == 4 and t.owner == 0, "the EMBER tower stands on the grid at the glove")
  elseif f == 240 then
    check(a.message == "NO EMBER 2" and towers[1].level == 1, "Z at the tower asks for an upgrade")
  elseif f == 275 then
    check(#towers == 2, "Z held for less than a second sells nothing")
  elseif f == 300 then
    check(#towers == 1 and a.gold == 79 and towers[1].owner == 1, "Z held sells the tower for 49")
    local _, _, _, _, there = game.pickup(towers[1].pickup)
    check(there, "a glove that stands on a tower does not take it")
  end
  tdFail = fails
  tdOut1 = fails .. " failed " .. note
end
