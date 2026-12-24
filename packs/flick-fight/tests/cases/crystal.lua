-- CRYSTAL SHOT: the crystal lies where player 0 starts. Player 0 takes it, looks at player 1 and shoots. T4: 1 when the
-- crystal left player 0 after its last shot. T5: 1 when it went to the spawn point away from player 0.
TEND = 780
THOME = 0
T3, T4, T5 = 0, 0, 0
function steps(t)
  if S[0].has[SHARD] then T3 = 1 end
  if T3 == 1 and TOUTS[0] == 0 and not S[0].has[SHARD] and not token.holder and token.k then
    if T4 == 0 and token.x ~= home.x then T5 = 1 end
    T4 = 1
  end
  T1, T2 = THITS[1], TOUTS[1]
end
