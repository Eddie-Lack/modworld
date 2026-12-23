-- Two bombs near each other: the first one's blast sets the second one off two frames later.
-- input 0 122 123 4000
-- input 0 131 132 4000
drive(function(f)
  if f == 112 then P[0].cap = 3 end
  if f == 118 then
    put(0, 100, 60)
    put(1, -100, -60)
  end
  if f == 128 then put(0, 145, 60) end
  if f == 137 then put(0, -100, 60) end
end, function(f)
  if sf_blasts == 1 and not first then first = f end
  if sf_blasts == 2 and not second then second = f end
  if f == 140 then check(#bombs == 2 and sf_blasts == 0, "two bombs burn") end
  if f == 168 then check(sf_blasts == 0, "no blast before the first fuse ends") end
  if f == 185 then
    check(sf_blasts == 2 and sf_chains == 1 and #bombs == 0, "both went off, the second in a chain")
    check(second - first <= 3 and second < 180, "the second went off just after the first, before its own fuse ended")
    check(P[0].alive and P[1].alive, "both players were away and are in")
  end
end)
