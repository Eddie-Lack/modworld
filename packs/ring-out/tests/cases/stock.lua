-- run: players=3 level=13 frames=780 options=0=1,2=2,5=0
-- in: 0 190 215 0 0 4000
-- in: 0 290 315 0 0 4000
-- in: 0 390 415 0 0 4000
-- in: 0 480 505 0 0 4000
-- Stocks: a ring-out takes one. A glove with none is out of the match and watches. The last glove in wins, the
-- board names it, and a new match starts.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b, c = S.fighters[0], S.fighters[1], S.fighters[2]
  if not a or not b or not c then return end
  if t == 150 then check("the match counts stocks", S.stock and a.stocks == 2 and c.stocks == 2) end
  if t == 180 then stand(0, 1, 40) b.dmg = 300 end
  if t == 270 then check("a ring-out takes a stock", b.stocks == 1 and b.inMatch) end
  if t == 280 then stand(0, 1, 40) b.dmg = 300 end
  if t == 370 then
    check("a glove with no stock is out of the match", b.stocks == 0 and not b.inMatch)
    check("it is gray and watches", S.grey[1] == true and S.watching[1] == 0)
    check("the match goes on with two", S.phase == "fight")
  end
  if t == 380 then stand(0, 2, 40) c.dmg = 300 end
  if t == 470 then stand(0, 2, 40) c.dmg = 300 end
  if t == 560 then
    check("the last glove in wins", S.phase == "end" and S.winner == 0, S.phase .. " " .. (S.winner or "nil"))
  end
  if t == 770 then
    check("a new match starts", S.phase ~= "end" and S.matches == 2 and S.fighters[1].inMatch and S.fighters[1].stocks == 2,
      S.phase .. " " .. S.matches)
    check("no glove is gray in the new match", S.grey[1] == false and S.watching[1] == nil)
  end
end
