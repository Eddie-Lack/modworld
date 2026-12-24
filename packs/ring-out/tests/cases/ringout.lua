-- run: players=2 level=18,13,33,23,38 frames=560 options=3=0,5=0
-- in: 0 190 215 0 0 4000
-- A smash on a glove with much damage sends it out of the ring. The ring-out counts for the glove that hit. A glove
-- that leaves by itself gets no one a point. The glove stays in sight for a moment, comes back at the middle with no
-- damage and is safe a while.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  local st = S.stage
  if t == 180 then stand(0, 1, 40) b.dmg = 250 end
  if t == 300 then
    check("the smash sends the glove out", b.falls == 1, "falls " .. b.falls)
    check("the ring-out counts for the glove that hit", a.kos == 1 and a.falls == 0)
    check("the glove comes back with no damage", b.dmg == 0)
    local x, y, z = game.pos(1)
    check("the glove comes back at the middle", (x - st.cx) ^ 2 + (z - st.cz) ^ 2 < 100 * 100, x .. " " .. z)
    check("the game killed no glove", not game.dying(1) and game.health(1) == 3)
  end
  if b.falls == 1 and b.backAt then T_out = (T_out or 0) + 1 end
  if t == 300 then check("the glove stays in sight for a moment", T_out == OUT_FRAMES, "frames " .. (T_out or 0)) end
  if t == 280 then check("a glove that came back is safe", b.safeUntil > t or b.falls == 0) end
  -- By itself: far outside, above the ground.
  if t == 420 then
    b.lastBy = nil
    game.place(1, st.cx + st.far - 100, st.floor + 60, st.cz)
  end
  if t == 421 and st.ring then check("a glove in the air outside the ring is still in", b.falls == 1) end
  if t == 550 then
    check("a glove that leaves by itself is out", b.falls == 2, "falls " .. b.falls)
    check("it gets no one a point", a.kos == 1)
    check("the time mode counts the score", score(a) == 1 and score(b) == -2)
  end
end
