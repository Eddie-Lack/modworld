-- The island's sea: a glove that stays in it is out, one that comes back in time isn't. A player with items who leaves
-- drops them. Nothing hurts the winner once the round is over.
-- input 0 122 123 4000
drive(function(f)
  if f == 118 then
    put(0, arena.x, arena.z)
    put(1, arena.x + 550, arena.z)
  end
  if f == 140 then put(1, arena.x - 100, arena.z) end
  if f == 150 then put(0, arena.x + 100, arena.z) end
  if f == 160 then put(2, arena.x, arena.z - 80) end
  if f == 170 then
    P[2].cap, P[2].fire = 3, 2
    local pos = game.pos
    -- What the game gives for a player who has left.
    game.pos = function(p) if p ~= 2 then return pos(p) end end
    on_leave(2)
    game.pos = pos
  end
  if f == 200 then put(1, arena.x + 550, arena.z) end
end, function(f)
  if f == 138 then check(P[1].sea > 10 and P[1].alive, "player 1 is in the sea and still in the round") end
  if f == 145 then check(P[1].sea == 0 and P[1].alive, "player 1 came back in time") end
  if f == 170 then check(P[2] == nil and #items == 3, "three of the items of a player who left lie on the floor") end
  if f == 230 then check(P[1].alive, "player 1 has time left") end
  if f == 250 then
    check(not P[1].alive and phase == "over" and roundWinner == 0, "the sea put player 1 out and player 0 won")
    hit(0, 0, arena.x, arena.z)
    check(P[0].alive and #bombs == 0, "nothing hurts the winner")
  end
end)
