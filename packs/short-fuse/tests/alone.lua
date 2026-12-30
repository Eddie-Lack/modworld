-- One player and no CPU option: one computer glove comes in, so that the round has two sides.
drive(nil, function(f)
  if f == GO + 5 then
    check(C[0] and C[1] == nil and game.hunter_pos(0) ~= nil, "a player who is alone gets one computer glove")
    check(sides == 2 and phase == "play", "the round runs with two sides")
  end
end)
