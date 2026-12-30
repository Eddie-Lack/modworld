-- The lobby with one player: it waits, then asks for the first arena.
drive(nil, function(f)
  if f == 60 then check(leaving == nil and not inArena, "the lobby waits first") end
  if f == 140 then check(leaving == ARENAS[1].level, "alone, it asks for the first arena") end
end)
