-- run: players=2 level=38 frames=330 options=3=0,5=0
-- in: 0 190 214 0 0 4000
-- in: 0 260 310 0 0 4000
-- A charge ends the safe time, and goes on after a jab, but not after a stronger hit. The game doesn't see B while no
-- glove has a ball in reach. A safe glove hits no one.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  if t == 180 then stand(0, 1, 120) a.safeUntil = t + 200 end
  if t == 184 then check("a safe glove hits no one", not hit(a, b, MOVES.jab, 0, 1) and b.dmg == 0) end
  if t == 196 then check("a safe glove that holds B is still safe", a.safeUntil > t) end
  if t == 196 then check("the game doesn't see B", S.input == "no_b", S.input) end
  if t == 204 then
    check("a charge ends the safe time", a.charging and a.safeUntil <= t)
    hit(b, a, MOVES.jab, 0, -1)
    check("a charge goes on after a jab", a.charging and not a.launch and not a.pending and near(a.dmg, 3), "damage " .. a.dmg)
  end
  if t == 250 then stand(0, 1, 120) end
  if t == 280 then
    check("the second charge is on", a.charging)
    hit(b, a, MOVES.air, 0, -1)
    check("a stronger hit ends a charge", not a.charging)
  end
end
