-- run: players=2 level=38 frames=640 options=3=0,5=0
-- in: 0 160 162 0 0 4000
-- in: 0 190 215 0 0 4000
-- in: 1 262 300 0 0 0010
-- in: 0 276 278 0 0 4000
-- in: 0 325 327 0 0 8000
-- in: 0 333 335 0 0 2000
-- in: 0 385 387 0 0 8000
-- in: 0 393 395 0 0 8000
-- in: 0 430 432 0 0 2000
-- in: 0 470 472 0 0 8000
-- in: 0 477 479 0 0 4000
-- in: 1 520 620 0 0 0010
-- Each of the glove's moves hits once, adds its damage and launches. A guard takes a quarter.
local d0
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  local x, y, z = game.pos(1)
  if t == 150 then stand(0, 1, 40) end
  if t == 178 then check("a jab adds 3", b.dmg == 3, "damage " .. b.dmg) check("the jab counts for its glove", b.lastBy == 0) end
  if t == 180 then stand(0, 1, 40) d0 = b.dmg end
  if t == 205 then check("a held B charges", a.charging) check("a charging glove stands still", S.frozen[0] == true) end
  if t == 240 then
    check("a smash adds 10 to 15", b.dmg - d0 >= 10 and b.dmg - d0 <= 15, "added " .. (b.dmg - d0))
    check("a smash launches", z > S.stage.cz + 40 + 40, "z " .. z)
  end
  if t == 258 then stand(0, 1, 40) d0 = b.dmg end
  if t == 272 then check("R guards", b.guarding) check("a guarding glove is gray", S.grey[1] == true) end
  if t == 296 then
    check("a guard takes a quarter", near(b.dmg - d0, 0.75), "added " .. (b.dmg - d0))
    check("a guard is not launched", z < S.stage.cz + 40 + 12, "z " .. z)
    check("a guard wears down", b.guard < GUARD_FULL - 20, "guard " .. b.guard)
  end
  if t == 320 then stand(0, 1, 60) d0 = b.dmg end
  if t == 372 then
    check("the game starts a slam", (T_actions.slam or 0) >= 1)
    check("a slam's landing adds 9", near(b.dmg - d0, 9), "added " .. (b.dmg - d0))
  end
  if t == 380 then stand(0, 1, 20) d0 = b.dmg end
  if t == 415 then
    check("the game starts a double jump", (T_actions.double_jump or 0) >= 1)
    check("a double jump adds 2", near(b.dmg - d0, 2), "added " .. (b.dmg - d0))
  end
  if t == 425 then stand(0, 1, 25) d0 = b.dmg end
  if t == 460 then
    check("the game starts a cartwheel", (T_actions.cartwheel or 0) >= 1)
    check("a cartwheel adds 7", near(b.dmg - d0, 7), "added " .. (b.dmg - d0))
  end
  if t == 465 then stand(0, 1, 30) d0 = b.dmg end
  if t == 500 then check("a hit in the air adds 5", near(b.dmg - d0, 5), "added " .. (b.dmg - d0)) end
  -- A guard that is held too long breaks.
  if t == 515 then stand(0, 1, 200) end
  if t == 610 then check("a guard held too long breaks", not b.guarding and b.stunUntil > t - 40 and b.guard < 30, "guard " .. b.guard) end
end
