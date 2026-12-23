
-- One player through every minigame, in turn. These lines move the glove in the minigames that are played with the
-- stick. The test's controller presses the buttons.
party.pick, party.card, party.ready, party.result, party.final = 10, 20, 20, 30, 60
TEST_OPT = {[0] = 12, [2] = 1}
function test_before(T)
  if T < 0 then
    return
  end
  local n = mgNumber
  if n == 3 and S.state == "call" then
    local x, z = pad_place(S.pad)
    game.place(0, x, GY, z)
  elseif n == 6 and S.state == "go" and not S.safe[0] then
    local x, y, z = game.pos(0)
    game.place(0, x, GY, z - 7)
  elseif n == 9 then
    -- The glove takes the potion, then goes to a hunter while it is big.
    if S.potion then
      game.place(0, CX, GY, CZ)
    elseif (S.big[0] or 0) > f then
      for k = 0, 1 do
        local hx, hy, hz = game.hunter_pos(k)
        if hx then
          game.place(0, hx + 20, GY, hz)
          break
        end
      end
    end
  end
end
