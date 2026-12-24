-- run: players=1 level=18,38 frames=900 options=3=0,0=1,2=1,5=2,6=4
-- in: 0 590 615 0 0 4000
-- in: 0 720 745 0 0 4000
-- Shadows fight a player who is alone: they come, hit, take damage, are launched and can be out. With stocks, a
-- shadow with none leaves, and the player wins when no shadow is left.
local seen = 0
function on_frame()
  T_base()
  local t = game.frame()
  local a, s1, s2 = S.fighters[0], S.fighters[16], S.fighters[17]
  if not a or not s1 or not s2 then return end
  if a.dmg > seen then seen = a.dmg end
  if t == 150 then check("two shadows are in the match", game.hunter_pos(0) ~= nil and game.hunter_pos(1) ~= nil and S.fighters[18] == nil) end
  if t > 150 and t < 560 then a.stocks = 9 end
  if t == 560 then check("a shadow hits the player", seen > 0, "damage " .. seen) a.stocks = 1 end
  if t == 580 then stand(0, 16, 40) s1.dmg = 300 put_shadow(s2, S.stage.cx, S.stage.floor, S.stage.cz - 150, 300) end
  if t == 690 then
    check("a shadow is launched out of the ring", s1.falls == 1 and not s1.inMatch, "falls " .. s1.falls)
    check("a shadow with no stock is gone", game.hunter_pos(0) == nil)
    check("the ring-out counts for the player", a.kos == 1)
  end
  if t == 710 then stand(0, 17, 40) s2.dmg = 300 a.safeUntil = t + 200 end
  if t == 830 then check("the player wins when no shadow is left", S.phase == "end" and S.winner == 0, S.phase) end
end
