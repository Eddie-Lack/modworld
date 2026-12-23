-- MINES: the spawn points are 40 apart. Player 0 lays a mine where it stands. It trips once it is armed.
TEND = 780
TSPACE = 40
T3 = 0
function steps(t)
  if S[0].state == "alive" and not S[0].has[MINE] and TOUTS[0] == 0 then give_flick(S[0], MINE) S[0].flick = MINE end
  if #mines > 0 then T3 = 1 end
  T1, T2 = THITS[0], THITS[1]
end
