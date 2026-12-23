-- GLASS GLOVES: one hit of the PEA flick knocks out.
TEND = 780
function steps(t)
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
  T1, T2 = THITS[1], TOUTS[1]
end
