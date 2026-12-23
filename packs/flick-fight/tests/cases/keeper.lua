-- GARIB KEEPER: the garib lies where player 0 starts. Player 1 has the PEA flick and knocks the keeper out.
TEND = 980
THOME = 0
T3 = 0
function steps(t)
  if S[1].state == "alive" and not S[1].has[PEA] and t > 150 then give_flick(S[1], PEA) S[1].flick = PEA end
  if S[0].held > (T1 or 0) then T1 = S[0].held end
  T2 = TOUTS[0]
  if TOUTS[0] >= 1 and token and token.holder ~= 0 then T3 = 1 end
end
