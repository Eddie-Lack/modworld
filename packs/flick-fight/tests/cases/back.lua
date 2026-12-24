-- GLASS GLOVES: player 0 knocks player 1 out. T1: knockouts. T2: the most frames player 1 was away. T3: 1 when player 1
-- came back at a spawn point.
TEND = 880
T2, T3 = 0, 0
local gone
function steps(t)
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
  T1 = TOUTS[1]
  local f = game.frame()
  if S[1].state ~= "alive" then
    gone = gone or f
    if f - gone > T2 then T2 = f - gone end
  elseif gone then
    gone = nil
    local x, y, z = game.pos(1)
    for n = 1, #spawns do
      if (x - spawns[n][1]) ^ 2 + (z - spawns[n][3]) ^ 2 < 70 * 70 then T3 = 1 end
    end
  end
end
