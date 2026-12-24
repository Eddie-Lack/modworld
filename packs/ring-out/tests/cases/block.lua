-- run: players=2 level=33 frames=260 options=3=0,5=0
-- A fast launch into a block at the wall is a ring-out in front of the block. A slow one only ends there.
local function launch(f, speed)
  f.launch = {vx = speed * 0.95, vz = -speed * 0.31}
end
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  if t == 160 then stand(0, 1, 60, 128, -42) end
  if t == 175 then launch(a, 6) end
  if t == 195 then check("a slow launch ends at the block", a.falls == 0 and not a.launch, "falls " .. a.falls) end
  if t == 200 then stand(0, 1, 60, 128, -42) end
  if t == 215 then launch(a, 20) end
  if t == 222 then
    local x, _, z = game.pos(0)
    local r = sqrt((x - S.stage.cx) ^ 2 + (z - S.stage.cz) ^ 2)
    check("a fast launch into the block is a ring-out", a.falls == 1, "falls " .. a.falls)
    check("the glove is in front of the block", r < 180, "distance " .. r)
  end
end
