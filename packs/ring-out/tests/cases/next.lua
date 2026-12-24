-- run: players=2 level=38 frames=640 options=3=0,0=1,2=1,5=0,7=1
-- in: 0 190 215 0 0 4000
-- With NEXT STAGE at NEXT, the players move to the next stage after the match's end, and a match starts there.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if game.level() == 38 then
    if t == 180 and a and b then stand(0, 1, 40) b.dmg = 300 end
  elseif t == 150 then
    check("the players are in the next stage", game.level() == 18, "level " .. game.level())
    check("a match starts there", (S.phase == "count" or S.phase == "fight") and a ~= nil and b ~= nil, S.phase)
  end
end
