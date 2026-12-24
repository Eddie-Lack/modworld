-- The items: each gives its effect, a blast burns an item, a heart takes one hit, a curse passes on a touch, and a
-- remote bomb waits for R and then burns for a moment.
-- input 0 172 173 4000
-- input 0 232 233 4000
-- input 0 262 263 0010
-- input 1 232 233 4000
local n0
drive(function(f)
  if f == 118 then
    put(0, 100, 60)
    put(1, -100, -60)
  end
  -- One item of each kind in a row, 40 apart. Player 0 steps onto each.
  if f == 120 then
    n0 = game.pickup_count()
    for kind = 1, 7 do dropItem(kind, 100 - kind * 40 + 160, -100) end
  end
  for kind = 1, 6 do
    if f == 120 + kind * 6 then put(0, 100 - kind * 40 + 160, -100) end
  end
  if f == 160 then put(0, 100, 60) end
  -- A bomb beside the curse burns it. Player 0 has a heart and stays in its blast.
  if f == 166 then put(1, 150, 80) end
  if f == 168 then put(0, -100, -70) end
  -- Player 0 is cursed by hand and touches player 1.
  if f == 226 then
    P[0].curse, P[0].curseT = 2, 200
    put(0, 60, 0)
    put(1, 70, 0)
  end
  if f == 236 then put(1, -100, 100) end
  if f == 240 then put(0, 60, 100) end
end, function(f)
  if f == 121 then check(#items == 7 and game.pickup_count() == n0 + 7, "seven items lie on the floor") end
  if f == 159 then
    local pl = P[0]
    check(pl.cap == 2 and pl.fire == 1 and pl.speed == 1, "BOMB, FIRE and SPEED each add one")
    check(pl.remote and pl.power and pl.hearts == 1, "REMOTE, POWER and HEART are held")
    check(#items == 1 and sf_items == 6, "the six items are gone from the floor")
    local _, _, _, _, there = game.pickup(n0)
    check(not there, "the game's pick-up is gone too")
  end
  if f == 176 then
    local b = bombs[1]
    check(b and b.remote and b.power and blastRadius(b) == 111, "the bomb is a remote power bomb with a blast of 111")
    b.fuse = 3
    b.remote = false
  end
  if f == 190 then
    check(sf_blasts == 1 and #items == 0, "the blast burned the curse")
    check(P[0].alive and P[0].hearts == 0, "the heart took the hit")
  end
  if f == 231 then check(P[0].curse == nil and P[1].curse == 2, "the curse passed to player 1 on a touch") end
  if f == 238 then
    local mine, theirs = 0, 0
    for _, b in ipairs(bombs) do
      if b.owner == 0 then mine = mine + 1 else theirs = theirs + 1 end
    end
    check(mine == 1 and theirs == 0, "the cursed player can't lay a bomb, the other can")
  end
  if f == 260 then
    check(#bombs == 1 and bombs[1].remote and bombs[1].fuse > 0, "the remote bomb waits")
    P[1].curse = nil
  end
  if f == 270 then
    check(#bombs == 1 and bombs[1].lit and bombs[1].marks and sf_blasts == 1, "R lights it, and marks show its blast")
  end
  if f == 285 then check(#bombs == 0 and sf_blasts == 2, "it goes off a moment later") end
end)
