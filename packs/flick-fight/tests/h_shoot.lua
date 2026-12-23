-- Player 0 gets the flick WANT and shoots player 1.
function steps(t)
  if not (here[0] and here[1]) then return end
  if S[0].state == "alive" and S[1].state == "alive" then
    if WANT and not S[0].has[WANT] then give_flick(S[0], WANT) S[0].flick = WANT end
    aim_at(0, 1)
  end
  fake[0] = (t % 8 < 4) and 0x2000 or 0
end
