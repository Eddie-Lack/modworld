-- MINES: the spawn points are 40 apart. Player 0 lays a mine where it stands. The test moves it 47 units away from
-- player 1, to the end of a mine's reach. It trips once it is armed. T4: how often player 1 was knocked out.
TEND = 780
TSPACE = 40
T3 = 0
function steps(t)
  if S[0].state == "alive" and not S[0].has[MINE] and TOUTS[0] == 0 then give_flick(S[0], MINE) S[0].flick = MINE end
  if #mines > 0 then
    T3 = 1
    local x, y, z = game.pos(1)
    mines[1].x, mines[1].y, mines[1].z = x + 47, y, z
  end
  T1, T2, T4 = THITS[0], THITS[1], TOUTS[1]
end
