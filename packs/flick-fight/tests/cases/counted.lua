-- COUNTED OUT with one life: player 0 knocks player 1 out. The match ends, player 0 wins, and the next one starts.
-- T4: 1 when the board keeps the time that was left.
TEND = 1280
T1, T2, T3, T4 = 0, 0, 0, 0
local ended
local base = on_frame
function on_frame()
  base()
  if game.frame() >= TEND then return end
  if phase == "end" and not ended then
    ended = true
    T1 = 1
    T4 = endLeft > 0 and 1 or 0
    T2 = (S[1].lives == 0 and S[0].lives == 1) and 1 or 0
  end
  if ended and phase == "count" then T3 = 1 end
end
function steps(t)
  if S[0].state == "alive" and not S[0].has[PEA] then give_flick(S[0], PEA) S[0].flick = PEA end
end
