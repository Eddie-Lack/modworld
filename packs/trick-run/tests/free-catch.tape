# In Pirates 2 the ball drops into the glove at the start and after a death. The glove didn't send it off, so the
# catch pays nothing.
level 21
lua tScore, tBall, tPhase = 0, 0, 0
lua local testFrame = on_frame
lua function on_frame()
lua   testFrame()
lua   tPhase = L.phase == "run" and 2 or 0
lua   if P[0] then tScore, tBall = P[0].score, game.has_ball(0) and 1 or 0 end
lua   if game.frame() == 200 then game.kill(0) end
lua end
start
option 0 1
option 1 1
run 190
num tPhase == 2
num tBall == 1
num tScore == 0
run 250
num tBall == 1
num tScore == 0
