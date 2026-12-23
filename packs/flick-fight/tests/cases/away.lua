-- Player 0 has the PEA flick and looks away from player 1.
TEND = 680
local least = 7
function steps(t)
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
  local c = S[0].clip[PEA]
  if c and c < least then least = c end
  T1, T4 = THITS[1], 7 - least
end
