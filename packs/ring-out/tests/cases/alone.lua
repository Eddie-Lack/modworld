-- run: players=1 level=10,38 frames=500 options=5=0
-- random: 3 150
-- A player alone with no shadow, also in a level that is no stage: the match runs, nothing ends it, and the level
-- gets a ring round the player's start.
function on_frame()
  T_base()
  local t = game.frame()
  if t == 490 then
    check("the match runs", S.phase == "fight" and S.fighters[0] ~= nil, S.phase)
    check("a level that is no stage gets a ring", S.stage ~= nil and (STAGES[game.level()] ~= nil or S.stage.marks == true))
  end
end
