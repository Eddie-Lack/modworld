-- A glove that walks into a bomb kicks it. The bomb slides until a glove or the arena's edge stops it.
-- input 0 122 123 4000
-- input 0 172 173 4000
local walk = nil
drive(function(f)
  if f == 112 then P[0].cap = 2 end
  if f == 118 then
    put(0, 100, 60)
    put(1, 160, 60)
  end
  if f == 126 then
    put(0, 60, 60)
    walk = 60
  end
  -- Player 0 walks 4 units a frame toward the bomb.
  if walk and f > 126 and f < 136 then
    walk = walk + 4
    game.place(0, walk, floorY + 10, 60)
  end
  if f == 140 then put(0, -100, -60) end
  -- The second bomb: nothing is in its way, so the edge stops it.
  if f == 168 then put(0, 0, 100) end
  if f == 176 then
    put(0, -40, 100)
    walk = -40
  end
  if walk and f > 176 and f < 186 then
    walk = walk + 4
    game.place(0, walk, floorY + 10, 100)
  end
  if f == 190 then put(0, -100, -60) end
end, function(f)
  if f == 125 then check(bombs[1].inside[0] == true, "the glove that laid the bomb can't kick it yet") end
  if f == 138 then
    local b = bombs[1]
    check(sf_kicks == 1, "the walk kicked the bomb once")
    check(b.state == REST and b.x > 125 and b.x < 150, "player 1 stopped it")
  end
  if f == 180 then check(P[1].alive == false and P[0].alive, "the kicked bomb put player 1 out") end
  if f == 199 then
    local b = bombs[1]
    check(sf_kicks == 2 and b and b.state == REST, "the second bomb was kicked and came to rest")
    local d = b and ((b.x - arena.x) ^ 2 + (b.z - arena.z) ^ 2) ^ 0.5 or 0
    check(d > arena.r - 12 and d < arena.r - 8, "the arena's edge stopped it")
  end
end)
