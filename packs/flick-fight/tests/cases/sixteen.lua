TPLAYERS = 16
TEND = 1180
-- Every glove has the RAPID flick, looks at the next glove and holds Z.
TEND = TEND or 1480
TPLAYERS = TPLAYERS or 8
TSPACE = 70
function steps(t)
  local n, hits, kos = 0, 0, 0
  for p = 0, 15 do
    if here[p] then
      n = n + 1
      if S[p].state == "alive" and not S[p].has[RAPID] then give_flick(S[p], RAPID) S[p].flick = RAPID end
      hits = hits + THITS[p]
      kos = kos + TKOS[p]
    end
  end
  T1, T2, T3 = hits, kos, n
end
