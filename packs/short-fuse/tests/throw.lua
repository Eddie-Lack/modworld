-- Lift, pump and throw: a pumped bomb is a big bomb with a wider blast. A thrown bomb that hits a glove stuns it,
-- and no other.
-- input 0 122 123 4000
-- input 0 126 127 0010
-- input 0 130 131 0010
-- input 0 136 137 4000
-- input 1 152 152 8000
-- input 1 154 154 8000
drive(function(f)
  if f == 118 then
    put(0, 100, 60)
    put(1, 100, -65)
  end
  if f == 134 then P[0].fx, P[0].fz = 0, -1 end
  -- Player 0 stands beside the bomb while it drops, and leaves before the blast.
  if f == 152 then put(0, 110, -60) end
  if f == 162 then put(0, 100, 60) end
end, function(f)
  if f == 129 then
    check(P[0].held == bombs[1] and bombs[1].state == HELD, "player 0 holds the bomb")
    local fuse = bombs[1].fuse
    check(fuse > 40, "it has most of its fuse")
  end
  if f == 133 then
    local b = bombs[1]
    local _, _, _, kind = game.enemy(b.id)
    check(b.pumps == 1 and kind == BIG and blastRadius(b) == 78, "a pump makes it a big bomb with a blast of 78")
    check(b.fuse > 40, "a bomb in hand does not burn")
  end
  if f == 139 then check(bombs[1].state == FLYING and P[0].held == nil and sf_throws == 1, "it flies") end
  if f == 151 then
    check(sf_stuns == 1 and P[1].stun > 0, "it hit player 1, who is stunned")
    stunLeft = P[1].stun
  end
  if f == 156 then check(P[1].stun < stunLeft - 5 - 4, "new presses shorten the stun") end
  if f == 162 then check(sf_stuns == 1 and P[0].stun == 0, "the same bomb stuns nobody else") end
  if f == 215 then
    check(sf_blasts == 1 and P[1].alive == false and P[0].alive, "its blast put player 1 out")
  end
end)
