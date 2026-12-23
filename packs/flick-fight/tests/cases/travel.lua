-- VIEW is GLOVE CAM: no machine sends a look. The test sets player 0's travel toward player 1, as a walk does.
TEND = 680
T6 = 0
function steps(t)
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
  if game.look and game.look(0) then T6 = 1 end
  local ax, ay, az = game.pos(0)
  local bx, by, bz = game.pos(1)
  local d = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
  if d > 1 then S[0].hx, S[0].hz, S[0].still = (bx - ax) / d, (bz - az) / d, 0 end
  T1 = THITS[1]
end
