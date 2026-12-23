-- Two teams of two. A blast does not hurt the bomber's own team. A player who is out can shove a player who is in.
-- The round ends when one team is left, and the win is the team's.
-- option 3 1
-- input 0 122 123 4000
-- input 1 196 197 0010
-- input 1 206 207 4000
-- input 0 222 223 4000
drive(function(f)
  if f == 118 then
    put(0, 100, 60)
    put(2, 120, 60)
    put(1, 100, 85)
    put(3, -100, -60)
  end
  if f == 130 then put(0, 30, 120) end
  if f == 218 then put(0, -100, -30) end
  if f == 228 then put(0, 100, 60) end
end, function(f)
  if f == 112 then check(slotOf(0) == 0 and slotOf(2) == 0 and slotOf(1) == 1 and slotOf(3) == 1, "the teams are 0 and 2, 1 and 3") end
  if f == 185 then
    check(sf_blasts == 1 and P[1].alive == false, "the blast put player 1 of the other team out")
    check(P[0].alive and P[2].alive, "it hurt nobody of the bomber's team")
    check(phase == "play", "the round goes on")
    check(P[1].watch == 0, "player 1 watches the bomber")
    game.watch(1, 0)
  end
  if f == 194 then watched = P[1].watch end
  if f == 204 then
    check(P[1].watch ~= watched and P[P[1].watch].alive, "R changed the player that player 1 watches")
    check(P[1].haunt == 0, "player 1 has not shoved anyone")
    P[1].watch = 0
  end
  if f == 212 then check(P[1].haunt > 0, "player 1, who is out, shoved the player it watches") end
  if f == 290 then
    check(P[3].alive == false and phase == "over" and roundWinner == 0, "team 0 won the round")
  end
  if f == 310 then check(wins(0) == 1 and wins(1) == 0, "the win is the team's") end
end)
