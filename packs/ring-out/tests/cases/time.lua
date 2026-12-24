-- run: players=2 level=38 frames=1700 options=3=0,1=1,5=0
-- in: 0 1390 1415 0 0 4000
-- A match on time: a minute with no ring-out ends in a tie, and the tied gloves fight a sudden death with high
-- damage. The first ring-out ends it.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if not a or not b then return end
  if t == 200 then check("the match is on time", not S.stock and S.length == 1200) end
  if t == 1360 then
    check("a tie starts a sudden death", S.sudden and S.phase == "fight")
    check("the tied gloves have high damage and one stock", a.dmg == 300 and b.dmg == 300 and a.stocks == 1)
  end
  if t == 1380 then stand(0, 1, 40) end
  if t == 1500 then check("the first ring-out ends it", S.phase == "end" and S.winner == 0, S.phase) end
  if t == 1690 then check("a new match on time starts", S.phase ~= "end" and not S.sudden and not S.stock) end
end
