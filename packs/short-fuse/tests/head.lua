-- The start of every test's driver. tests/run.sh puts it between the pack's script and the test, so all three are
-- one text and the test sees the script's own variables.
outN, fails = 0, 0
function say(t)
  outN = outN + 1
  _G["out" .. outN] = t
end
function check(ok, what)
  if not ok then fails = fails + 1 end
  say((ok and "ok: " or "FAILED: ") .. what)
end
-- Puts a glove on the arena's floor, standing still.
function put(p, x, z)
  game.place(p, x, floorY + 10, z)
  if P[p] then P[p].lx, P[p].lz = x, z end
end
-- The test's own steps: before(f) runs before the script's frame and after(f) after it.
function drive(before, after)
  local frame0 = on_frame
  function on_frame()
    local f = game.frame()
    if before then before(f) end
    frame0()
    if after then after(f) end
  end
end
-- A test stays in its level. The move to another level would start the script again there, without the checks.
leaveStep = function() end
