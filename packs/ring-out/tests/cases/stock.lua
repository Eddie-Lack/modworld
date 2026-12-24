-- run: players=3 level=13 frames=920 options=3=0,0=1,2=2,5=0
-- in: 0 190 215 0 0 4000
-- in: 0 330 355 0 0 4000
-- in: 0 470 495 0 0 4000
-- in: 0 610 635 0 0 4000
-- Stocks: a ring-out takes one. A glove with none is out of the match and sees the stage. The last glove in wins, the
-- board names it, and a new match starts.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b, c = S.fighters[0], S.fighters[1], S.fighters[2]
  if not a or not b or not c then return end
  if t == 150 then check("the match counts stocks", S.stock and a.stocks == 2 and c.stocks == 2) end
  if t == 180 then stand(0, 1, 40) b.dmg = 300 end
  if t == 310 then check("a ring-out takes a stock", b.stocks == 1 and b.inMatch) end
  if t == 320 then stand(0, 1, 40) b.dmg = 300 end
  if t == 450 then
    check("a glove with no stock is out of the match", b.stocks == 0 and not b.inMatch)
    check("it is gray and sees the stage", S.grey[1] == true and S.camera[1] == math.huge)
    check("the match goes on with two", S.phase == "fight")
  end
  if t == 460 then stand(0, 2, 40) c.dmg = 300 end
  if t == 600 then stand(0, 2, 40) c.dmg = 300 end
  if t == 710 then
    check("the last glove in wins", S.phase == "end" and S.winner == 0, S.phase .. " " .. (S.winner or "nil"))
  end
  if t == 900 then
    check("a new match starts", S.phase ~= "end" and S.matches == 2 and S.fighters[1].inMatch and S.fighters[1].stocks == 2,
      S.phase .. " " .. S.matches)
    check("no glove is gray in the new match", S.grey[1] == false and S.camera[1] == nil)
  end
end
