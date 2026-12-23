-- One player and one computer glove. A computer glove lays a bomb when a player is near, and its own blast does
-- not hurt it. A player's blast puts it out. The round ends when the player is the last one in.
-- option 7 1
local laid
drive(function(f)
  if f == GO + 20 then
    local x, _, z = game.hunter_pos(0)
    put(0, x + 40, z)
  end
  if laid and f == laid + 3 then put(0, arena.x - 100, arena.z + 100) end
  if f == 300 then
    -- A bomb of the player's beside the computer glove, about to go off.
    local x, y, z = game.hunter_pos(0)
    local b = newBomb(0, x, y, z, REST)
    b.fuse = 2
    put(0, arena.x, arena.z + 150)
  end
end, function(f)
  if f == GO + 5 then
    check(C[0] and C[1] == nil and game.hunter_pos(0) ~= nil, "one computer glove is in")
  end
  if not laid then
    for _, b in ipairs(bombs) do
      if b.owner == CPU then laid = f end
    end
  end
  if f == 290 then
    check(laid ~= nil, "the computer glove laid a bomb near the player")
    check(sf_blasts >= 1 and C[0].alive and game.hunter_pos(0) ~= nil, "its own blast did not hurt it")
    check(P[0].alive and phase == "play", "the player got away and the round goes on")
  end
  if f == 315 then
    check(not C[0].alive and game.hunter_pos(0) == nil, "the player's blast put it out")
    check(phase == "over" and roundWinner == 0, "the player won the round")
  end
  if f == 340 then check(wins(0) == 1 and wins(CPU) == 0, "the win is the player's") end
end)
