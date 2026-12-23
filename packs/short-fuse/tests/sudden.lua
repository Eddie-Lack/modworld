-- Sudden death: when the round's time is up, bombs fall from above until the round ends.
-- option 1 1
drive(function(f)
  if f == 118 then
    put(0, 100, 60)
    put(1, -100, -60)
  end
end, function(f)
  if f == GO + 1190 then check(sf_blasts == 0 and #bombs == 0 and phase == "play", "nothing falls before the time is up") end
  if f == GO + 1215 then check(#bombs >= 1 and bombs[1].rain, "a bomb falls when the time is up") end
  if f == GO + 1420 then check(sf_blasts >= 5, "the bombs go off where they land") end
  if phase == "over" and not told then
    told = true
    say("the round ended at " .. (f - GO - 1200) .. " frames of sudden death")
  end
  if f == GO + 2380 then check(phase == "over", "sudden death ended the round") end
end)
