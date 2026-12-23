-- TEAMS: players 0 and 2 are friends. Player 0 looks at 2 and shoots. Player 1 looks at 0 and shoots.
TEND = 880
TPLAYERS = 4
TSPACE = 70
function steps(t)
  for p = 0, 1 do
    if S[p].state == "alive" and not S[p].has[PEA] then give_flick(S[p], PEA) S[p].flick = PEA end
  end
  T1, T2 = TFRIENDLY, THITS[0]
  T3 = S[1].score + S[3].score
end
