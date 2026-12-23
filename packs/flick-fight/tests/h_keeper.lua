function steps(t)
  if not (here[0] and here[1]) then return end
  -- The glove without the garib gets a flick and shoots the keeper.
  for p = 0, 1 do
    local q = 1 - p
    if token and token.holder == q and S[p].state == "alive" then
      if not S[p].has[PEA] then give_flick(S[p], PEA) end
      aim_at(p, q)
      fake[p] = (t % 8 < 4) and 0x2000 or 0
    else
      fake[p] = 0
    end
  end
end
