-- The tests' shared lines. TEST_GAME picks the minigame. Players 1 to TEST_FAKES are made up: the script sees them
-- as players, with places and buttons that the test sets in fake[p].
TEST_GAME = TEST_GAME or 0
TEST_FAKES = TEST_FAKES or 0
fake = {}
for p = 1, TEST_FAKES do
  fake[p] = {x = 0, y = 13, z = 1300, b = 0, out = false, pushes = 0}
end
local real = {}
for k, v in pairs(game) do
  real[k] = v
end
game.option = function(n, ...)
  if n == 4 then
    return TEST_GAME
  end
  if n == 0 and TEST_ROUNDS then
    return TEST_ROUNDS
  end
  return real.option(n, ...)
end
game.has_player = function(p)
  return fake[p] ~= nil or real.has_player(p)
end
game.pos = function(p)
  if fake[p] then
    return fake[p].x, fake[p].y, fake[p].z
  end
  return real.pos(p)
end
game.place = function(p, x, y, z)
  if fake[p] then
    fake[p].x, fake[p].y, fake[p].z = x, y, z
    return
  end
  return real.place(p, x, y, z)
end
game.buttons = function(p)
  if fake[p] then
    return fake[p].b
  end
  if testButtons then
    return testButtons
  end
  return real.buttons(p)
end
game.push = function(p, x, y, z)
  if fake[p] then
    fake[p].pushes = fake[p].pushes + 1
    fake[p].x, fake[p].z = fake[p].x + x * 4, fake[p].z + z * 4
    return
  end
  testPushes = (testPushes or 0) + 1
  return real.push(p, x, y, z)
end
game.set_out = function(p, on)
  if fake[p] then
    fake[p].out = on
    return
  end
  return real.set_out(p, on)
end
game.dying = function(p)
  if fake[p] then
    return false
  end
  return real.dying(p)
end
local shown = {}
game.show = function(p, text, frames)
  if text ~= "" and shown[p] ~= text then
    game.log("show P" .. (p + 1) .. " " .. text)
  end
  shown[p] = text
  return real.show(p, text, frames)
end
testHud = ""
game.hud_clear = function(...)
  testHud = ""
  return real.hud_clear(...)
end
game.hud_text = function(p, x, y, text, ...)
  testHud = testHud .. " [" .. text .. "]"
  return real.hud_text(p, x, y, text, ...)
end
local hudLogged = ""
local partyFrame = on_frame
function on_frame()
  if test_before then
    test_before(game.frame())
  end
  partyFrame()
  if testHud ~= hudLogged then
    hudLogged = testHud
    game.log("f " .. game.frame() .. " hud" .. testHud)
  end
  if test_after then
    test_after(game.frame())
  end
end
