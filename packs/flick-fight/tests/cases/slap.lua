-- The spawn points are 45 apart. Player 0 looks at player 1 and slaps with B.
TEND = 680
TSPACE = 45
local hp
function steps(t)
  if t == 0 then hp = S[1].hp end
  if THITS[1] == 1 and not T2 then T2 = hp - S[1].hp end
  T1 = THITS[1]
end
