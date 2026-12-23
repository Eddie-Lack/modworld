-- The level's own spawn points and pads. Player 0 looks at player 1 and shoots. Nobody may die where it starts.
TEND = 880
TKEEP = 1
T3, T4 = 0, 0
function steps(t)
  T1, T2 = TSPAWNS, TPADS
  T4 = 1
  if S[1].kit then T5 = 1 end
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
  -- A death in the first 100 frames that no foe made.
  if t < 100 then
    for p = 0, 1 do
      if TOUTS[p] > TKOS[1 - p] then T3 = TOUTS[p] - TKOS[1 - p] end
    end
  end
end
