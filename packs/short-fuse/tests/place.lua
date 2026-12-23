-- An arena's places: each glove starts on the floor inside the play circle, a bomb can be laid there, items fall
-- inside the circle, and a bomb that is thrown at the edge stays inside.
-- input 0 122 123 4000
drive(function(f)
  if f == 130 then
    for _ = 1, 30 do
      local x, z = randomPlace(0.85)
      dropItem(randomItem(), x, z)
    end
  end
  if f == 135 then
    local b = newBomb(1, arena.x + arena.r - 30, floorY + 40, arena.z, FLYING)
    b.vx, b.vy, b.thrower, b.bounced = 11, 9, 1, false
    edge = b
  end
end, function(f)
  if f == GO - 1 then
    for p = 0, 1 do
      local x, y, z = game.pos(p)
      local sx, _, sz = startPlace(p)
      local g = game.ground(x, y + 40, z)
      check((x - sx) ^ 2 + (z - sz) ^ 2 < 400 and g and math.abs(y - g) < 15, "player " .. p .. " stands at its start")
      check((sx - arena.x) ^ 2 + (sz - arena.z) ^ 2 < arena.r ^ 2, "the start is inside the play circle")
    end
  end
  if f == 128 then check(#bombs == 1 and bombs[1].state == REST, "a bomb lies at the start") end
  if f == 132 then
    check(#items >= 20, "at least 20 of 30 items found the floor: " .. #items)
    local inside = true
    for _, it in ipairs(items) do
      if (it.x - arena.x) ^ 2 + (it.z - arena.z) ^ 2 > arena.r ^ 2 then inside = false end
    end
    check(inside, "every item is inside the play circle")
  end
  if f == 160 then
    local d = ((edge.x - arena.x) ^ 2 + (edge.z - arena.z) ^ 2) ^ 0.5
    check(edge.state == REST and d <= arena.r - 9, "the thrown bomb stayed inside the edge")
  end
  if f == 190 then
    check(sf_blasts >= 1 and not P[0].alive, "the bomb at the start went off and put player 0 out")
    check(phase == "over" and roundWinner == 1, "player 1 won")
  end
end)
