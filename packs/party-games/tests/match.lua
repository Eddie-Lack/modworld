
-- A match of 12 rounds, each minigame once, in turn. These lines move the gloves in the minigames that are played
-- with the stick. The test's controllers press the buttons.
TEST_OPT = {[0] = 12, [1] = 0, [2] = 1}
local function test_far(p)
  game.place(p, CX + 400, GY, CZ)
end
function test_before(T)
  if T < 0 then
    return
  end
  local n = mgNumber
  if n == 1 or n == 9 then
    -- Players 1, 2 and 3 leave the ring, one after another. In BIG GLOVE, player 0 takes the potion first.
    if n == 9 and S.potion then
      game.place(0, CX, GY, CZ)
    end
    if T == 200 then
      test_far(1)
    elseif T == 240 then
      test_far(2)
    elseif T == 280 then
      test_far(3)
    end
  elseif n == 3 and S.state == "call" then
    -- Player 0 goes to every pad, player 1 to the first four, player 2 to the first two, player 3 to none.
    local x, z = pad_place(S.pad)
    game.place(0, x, GY, z)
    if S.calls < 5 then
      game.place(1, x + 10, GY, z)
    end
    if S.calls < 3 then
      game.place(2, x - 10, GY, z)
    end
  elseif n == 6 then
    -- Players 0 and 1 walk on GO alone. Player 2 walks all the time. Player 3 stands.
    for p = 0, 2 do
      if alive[p] and not S.safe[p] and (S.state == "go" or p == 2) then
        local x, y, z = game.pos(p)
        game.place(p, x, GY, z - 7)
      end
    end
  elseif n == 7 then
    -- Player 0 jumps away from a near hunter, to the place in the ring farthest from every hunter. The others stand.
    local x, y, z = game.pos(0)
    local near = false
    for k = 0, 3 do
      local hx, hy, hz = game.hunter_pos(k)
      if hx and alive[0] and (hx - x) ^ 2 + (hz - z) ^ 2 < 110 * 110 then
        near = true
      end
    end
    if near then
      local best, bx, bz = -1, x, z
      for i = 0, 15 do
        local cx, cz = CX + 170 * math.cos(i * TAU / 16), CZ + 170 * math.sin(i * TAU / 16)
        local least = 1e9
        for k = 0, 3 do
          local hx, hy, hz = game.hunter_pos(k)
          if hx then
            least = math.min(least, (hx - cx) ^ 2 + (hz - cz) ^ 2)
          end
        end
        if least > best then
          best, bx, bz = least, cx, cz
        end
      end
      game.place(0, bx, GY, bz)
    end
  elseif n == 10 then
    -- The runners go to the giant, one after another.
    local gx, gy, gz = game.pos(S.giant)
    for i, p in ipairs(S.runners) do
      if T == 40 + 40 * i then
        game.place(p, gx + 20, GY, gz)
      end
    end
  end
end
