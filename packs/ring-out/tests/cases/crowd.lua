-- run: players=8 level=38,18,13,33,23 frames=1500 options=3=3,5=2
-- random: 7 150
-- Eight players who press buttons at random, with two shadows and many items, in every stage. The script runs to the
-- end, and every machine has the same game.
local hits, outs = 0, 0
function on_frame()
  T_base()
  local t = game.frame()
  local n = 0
  each_fighter(function(f)
    n = n + 1
    if f.dmg > 0 then hits = hits + 1 end
    outs = math.max(outs, f.falls)
  end)
  if t == 200 then check("ten fighters are in the match", n == 10, "fighters " .. n) end
  if t == 1490 then
    check("gloves were hit", hits > 0)
    check("the match is running", S.phase == "fight" or S.phase == "end" or S.phase == "count", S.phase)
  end
end
