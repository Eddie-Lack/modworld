-- run: players=2 level=18 frames=700 options=3=0,0=1,2=1,5=0
-- in: 0 190 215 0 0 4000
-- A level takes 128 pick-ups while it runs. With little room left at a match's end, the next match is in the next
-- stage, also with NEXT STAGE at SAME.
function on_frame()
  T_base()
  local t = game.frame()
  local a, b = S.fighters[0], S.fighters[1]
  if game.level() == 18 then
    if t == 180 and a and b then
      stand(0, 1, 40)
      b.dmg = 300
      for n = 1, 100 do
        local i = game.pickup_count()
        game.spawn_pickup(HEAL, 0, 500, 0)
        game.remove_pickup(i)
      end
    end
  elseif t == 150 then
    check("the players are in the next stage", game.level() == 13 and game.pickup_count() < 50, "level " .. game.level())
    check("a match starts there", (S.phase == "count" or S.phase == "fight") and a ~= nil and b ~= nil, S.phase)
  end
end
