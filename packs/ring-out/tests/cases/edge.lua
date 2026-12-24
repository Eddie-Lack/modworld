-- run: players=2 level=38 frames=420 options=3=0,5=0
-- in: 0 170 172 0 0 4000
-- in: 0 215 240 0 0 4000
-- in: 0 290 292 0 0 4000
-- in: 0 340 342 0 0 4000
-- An attack near the ring's edge doesn't carry its own glove over it. A jab toward the middle keeps its full push. A
-- jab at a foe in reach stops before the foe.
local function out() return ((game.pos(0) - S.stage.cx) ^ 2 + (select(3, game.pos(0)) - S.stage.cz) ^ 2) ^ 0.5 end
local function place(r, face)
  local st = S.stage
  stand(0, 1, -r, st.cx, st.cz + r)
  S.fighters[0].fz = face
end
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  if t == 160 then place(331, 1) end
  if t == 200 then
    check("a jab at the edge stays in the ring", a.falls == 0 and out() < S.stage.ring, "out " .. out())
    place(325, 1)
  end
  if t == 280 then
    check("a smash at the edge stays in the ring", a.falls == 0 and out() < S.stage.ring, "out " .. out())
    place(331, -1)
  end
  if t == 325 then check("a jab toward the middle keeps its push", out() < 320, "out " .. out()) stand(0, 1, 40) end
  if t == 338 then a.dmg0 = b.dmg end
  if t == 375 then
    check("a jab at a foe in reach hits", b.dmg == a.dmg0 + 3)
    local _, _, z = game.pos(0)
    check("it stops before the foe's place", z < S.stage.cz + 34, "z " .. z)
  end
end
