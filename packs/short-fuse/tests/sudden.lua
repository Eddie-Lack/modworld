-- Sudden death: when the round's time is up, bombs fall from above until the round ends. The players
-- stand at the walls, past the play circle.
-- option 1 1
drive(function(f)
  if f == 118 then
    put(0, 285, 0)
    put(1, -285, 0)
  end
end, function(f)
  if f == GO + 1190 then check(sf_blasts == 0 and #bombs == 0 and phase == "play", "nothing falls before the time is up") end
  if f == GO + 1215 then check(#bombs >= 1 and bombs[1].rain, "a bomb falls when the time is up") end
  if phase == "over" and not told then
    told = true
    say("the round ended at " .. (f - GO - 1200) .. " frames of sudden death")
    check(sf_blasts >= 1 and sf_outs >= 1, "a bomb that fell went off and put a player out")
  end
  if f == GO + 2380 then check(phase == "over", "sudden death ended the round") end
end)
