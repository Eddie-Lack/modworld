# The ball's tricks alone in Atlantis 1: a lob with a catch, a slap, a throw, a dribble with a slap in the air, and
# a ball spell. The buttons: A 8000, B 4000, R 0010.
lua tScore, tCount, tSum, tAt = 0, 0, 0, {}
lua local testFrame = on_frame
lua function on_frame()
lua   local f, st = game.frame(), P[0]
lua   if st and tAt[f] then tAt[f](st) end
lua   testFrame()
lua   st = P[0]
lua   if st then tScore, tCount, tSum = st.score, st.count, st.sum end
lua end
# The ball starts far from the glove. The glove goes to it before each part, and takes it by its touch.
lua local sx, sy, sz
lua tAt[99] = function() sx, sy, sz = game.pos(0) end
lua local function to_ball() local x, y, z = game.ball_pos(0); game.place(0, x + 12, y, z) end
lua tAt[110], tAt[320], tAt[420] = to_ball, to_ball, to_ball
# A lobbed ball comes down in front of the glove. The glove goes under it, as a player who runs there.
lua tAt[163] = function() local x, y, z = game.ball_pos(0); local gx, gy, gz = game.pos(0); game.place(0, x, gy, z) end
# The glove goes back to the start for the spell.
lua tAt[520] = function() game.place(0, sx, sy, sz) end
start
option 1 1
run 140
# A is a lob. Frame 163: the glove is under the ball and catches it.
tap 0 8000
run 30
show 0 LOB + CATCH
num tSum == 450
run 60
num tScore == 900
# A held for 3 frames or more, then let go: a slap.
pad 0 8000 0 0
run 6
pad 0 0 0 0
run 10
show 0 SLAP
num tCount == 1
run 74
num tScore == 980
# Frame 320: the glove takes the ball. B held, then let go: a throw.
run 20
pad 0 4000 0 0
run 30
pad 0 0 0 0
run 10
show 0 THROW
run 46
num tScore == 1100
# Frame 420: the glove takes the ball. B is a dribble. A held in it is a slap in the air, once the glove is
# level with the ball.
run 14
tap 0 4000
run 10
num tCount == 1
pad 0 8000 0 0
run 12
pad 0 0 0 0
run 4
show 0 DRIBBLE + AIR SLAP
num tSum == 210
run 50
num tScore == 1520
# Frame 520: B held away from the ball, then R: a ball spell.
run 10
pad 0 4000 0 0
run 10
pad 0 4010 0 0
run 3
pad 0 0 0 0
run 10
show 0 BALL SPELL
run 60
num tScore == 1670
