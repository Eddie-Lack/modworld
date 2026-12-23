-- One player and two computer gloves, who are one side. A computer glove lays a bomb when a player is near, and no
-- computer glove's blast hurts a computer glove. A player's blast puts one out. The round ends when the player is
-- the last one in.
-- option 7 2
local laid
drive(function(f)
  if f == GO + 20 then
    local x, _, z = game.hunter_pos(0)
    put(0, x + 40, z)
  end
  if laid and f == laid + 3 then put(0, arena.x - 100, arena.z + 100) end
  if f == 300 then
    -- A bomb of the player's beside each computer glove, about to go off.
    P[0].cap = 2
    for k = 0, 1 do
      local x, y, z = game.hunter_pos(k)
      local b = newBomb(0, x, y, z, REST)
      b.fuse = 2
    end
    put(0, arena.x, arena.z + 150)
  end
end, function(f)
  if f == GO + 5 then
    check(C[0] and C[1] and C[2] == nil and game.hunter_pos(0) ~= nil and game.hunter_pos(1) ~= nil, "two computer gloves are in")
  end
  if not laid then
    for _, b in ipairs(bombs) do
      if b.owner >= CPU then laid = f end
    end
  end
  if f == 290 then
    check(laid ~= nil, "a computer glove laid a bomb near the player")
    check(sf_blasts >= 1 and C[0].alive and C[1].alive, "their blasts hurt neither of them")
    check(P[0].alive and phase == "play", "the player got away and the round goes on")
  end
  if f == 315 then
    check(not C[0].alive and not C[1].alive and game.hunter_pos(0) == nil, "the player's blasts put both out")
    check(phase == "over" and roundWinner == 0, "the player won the round")
  end
  if f == 340 then check(wins(0) == 1 and wins(CPU) == 0, "the win is the player's") end
end)
