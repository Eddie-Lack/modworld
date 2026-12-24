-- run: players=2 level=38 frames=420 options=3=0,5=0
-- in: 0 240 242 0 0 4000
-- in: 0 246 248 0 0 8000
-- A glove that holds its ball bounces it with B and slaps it away with A. A ball that flies fast hits the glove in its way, and the hit
-- counts for the ball's owner. A glove that holds its ball lets go of it when it is launched.
local thrown, d0, ox, oz
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  local st = S.stage
  if t == 160 then
    -- Player 0 goes to its ball and takes it, as a glove that touches its ball does.
    local x, y, z = game.ball_pos(0)
    game.place(0, x + 14, y + 4, z)
  end
  if t == 230 then check("a glove that touches its ball holds it", game.has_ball(0)) end
  if t == 236 then check("a glove with its ball does not start the mod's own hits", not a.charging and a.bDown == nil) end
  if T_actions.air_slap and not thrown then
    thrown = t
    d0 = b.dmg
  end
  local bx, by, bz = game.ball_pos(0)
  if thrown and t == thrown + 3 then
    -- Player 1 stands in the ball's way, 3 frames ahead of it.
    b.safeUntil = 0
    game.place(1, bx + (bx - ox) * 3, st.floor + 13, bz + (bz - oz) * 3)
    check("a slapped ball flies fast", (bx - ox) ^ 2 + (bz - oz) ^ 2 > 36, (bx - ox) .. " " .. (bz - oz))
  end
  ox, oz = bx, bz
  if t == 300 then
    check("B and A slap the ball away", thrown ~= nil)
    check("the ball hits", thrown and b.dmg > d0, "damage " .. b.dmg)
    check("the hit counts for the ball's owner", b.lastBy == 0)
  end
  -- A glove that holds its ball is hit.
  if t == 320 then
    local x, y, z = game.ball_pos(1)
    game.place(1, x + 14, y + 4, z)
  end
  if t == 380 then
    check("player 1 holds its ball", game.has_ball(1))
    b.safeUntil = 0
    -- A glove that bounces its ball is above it. A jab reaches it there.
    local px, py, pz = game.pos(1)
    game.place(0, px, py - 75, pz - 30)
    a.fx, a.fz, a.stunUntil, a.launch = 0, 1, 0, nil
    local was = b.dmg
    start_attack(a, MOVES.jab, 3)
    run_attack(a)
    check("a jab reaches a glove on top of its ball", b.dmg > was, "damage " .. b.dmg)
    local x, y, z = game.pos(1)
    b.T_x, b.T_z = x, z
    hit(a, b, MOVES.smash, 0, 1, 1.5)
  end
  if t == 410 then
    local x, y, z = game.pos(1)
    check("a launched glove lets go of its ball", not game.has_ball(1))
    check("it is launched all the same", z - b.T_z > 60, "moved " .. (z - b.T_z))
  end
end
