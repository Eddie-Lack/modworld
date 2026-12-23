-- Harness prelude: near spawns, fake buttons, a state line every 10 frames of play.
fake = {}
local real_buttons = game.buttons
game.buttons = function(p) return fake[p] or real_buttons(p) end
playFrom = nil
lastLine = ""
local done = {}
function once(name) if done[name] then return false end done[name] = true return true end
function aim_at(a, b)
  local x0, y0, z0 = game.pos(a)
  local x1, y1, z1 = game.pos(b)
  local dx, dz = x1 - x0, z1 - z0
  local d = sqrt(dx * dx + dz * dz)
  if d > 1 then S[a].hx, S[a].hz, S[a].still = dx / d, dz / d, 0 end
end
function steps(t) end
local with_log = on_frame
function on_frame()
  if #spawns > 2 and once("spawns") then
    spawns = { { -321, 0, -318 }, { -201, 0, -318 } }
    home.x, home.y, home.z = -201, 0, -318
    if pads[1] then pads[1].x, pads[1].y, pads[1].z = -321, 0, -318 end
  end
  local f = game.frame()
  if phase == "play" and not playFrom then playFrom = f end
  if phase ~= "play" and playFrom then playFrom = nil game.log("T match over, phase " .. phase) end
  if playFrom then
    local t = f - playFrom
    steps(t)
    local line = ""
    for p = 0, 15 do
      if here[p] then
        local s = S[p]
        line = line .. " | p" .. p .. " " .. s.state .. " fl " .. s.flick .. " ar " .. int(s.ar) .. " sc " .. s.score .. " lv " .. s.lives .. " hp " .. int(s.hp)
      end
    end
    if token then line = line .. " | tok " .. token.state .. " " .. (token.holder or -1) end
    line = line .. " | mines " .. #mines
    if line ~= lastLine then lastLine = line game.log("T t " .. t .. line) end
  end
  with_log()
end
