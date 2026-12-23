-- Player 2 joins at tick 500, during the match. Player 0 has the BEAM flick, which needs no ammo, looks at
-- player 2 and shoots. Player 1 leaves at tick 1100.
TEND = 1480
TPLAYERS = 3
TSPACE = 70
T1, T3 = 0, 0
function steps(t)
  if S[0].state == "alive" and not S[0].has[BEAM] then give_flick(S[0], BEAM) S[0].flick = BEAM end
  if here[2] and S[2] and S[2].state == "alive" then T1 = 1 end
  T2 = THITS[2]
  if game.frame() > 1300 and not here[1] and phase == "play" then T3 = 1 end
end
