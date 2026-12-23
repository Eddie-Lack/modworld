-- Player 0 has the PEA flick, looks at player 1 and walks from side to side.
TEND = 880
local x0, z0
function steps(t)
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
  local x, y, z = game.pos(0)
  if t == 0 then x0, z0, T5 = x, z, 0 end
  local d = sqrt((x - x0) ^ 2 + (z - z0) ^ 2)
  if d > T5 then T5 = int(d) end
  T1, T2 = THITS[1], TKOS[0]
end
