-- A round of two: a bomb is laid, burns for its fuse, and its blast puts the glove beside it out. The round ends,
-- the winner's win goes to the session's values, and the next arena follows.
-- input 0 122 123 4000
drive(function(f)
  if f == 118 then
    put(0, 100, 60)
    put(1, 135, 60)
  end
  if f == 135 then put(0, -100, -60) end
  -- As in a match, where the lobby counted this arena.
  if f == 140 then game.add_session(5, 1) end
end, function(f)
  if f == 109 then
    check(phase == "intro" and P[0] and P[1] and P[0].alive and P[1].alive, "both players are in at the start")
    local x, _, z = game.pos(0)
    local sx, _, sz = startPlace(0)
    check((x - sx) ^ 2 + (z - sz) ^ 2 < 100, "player 0 stands at its start")
  end
  if f == 128 then
    local b = bombs[1]
    check(#bombs == 1 and b.state == REST and b.owner == 0, "player 0 laid one bomb")
    local x, y, _, kind, alive = game.enemy(b.id)
    check(kind == SMALL and alive and math.abs(x - 100) < 5 and math.abs(y - floorY - 9) < 5, "a small bomb shows it")
    check(blastRadius(b) == 60, "its blast is 60")
  end
  if f == 160 then check(#bombs == 1 and sf_blasts == 0, "the bomb still burns at 160") end
  if f == 185 then
    check(sf_blasts == 1 and #bombs == 0, "it went off after its fuse")
    check(P[1].alive == false and game.out(1), "player 1 was in the blast and is out")
    check(P[0].alive and not game.out(0), "player 0 was away and is in")
    check(phase == "over" and roundWinner == 0, "the round is over and player 0 won")
    check(P[1].watch == 0, "player 1 watches player 0")
  end
  if f == 210 then
    check(game.session(0) == 1 and wins(0) == 1 and wins(1) == 0 and game.session(6) == 1, "the session has the win")
    check(#freeSmall == SMALLS and #freeBig == BIGS and #freeShard == SHARDS, "every enemy is back in the pool")
  end
  if phase == "over" and f == overAt + 81 then check(leaving == ARENAS[2].level, "the script asks for the next arena") end
end)
