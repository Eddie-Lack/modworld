# The mode SCORE RUN with two players in Atlantis 1: the higher score wins the run.
players 2
lua tPhase, tScore0, tScore1, tTurf0, tTurf1, tLetters0, tLetters1, tShooter, tWinner, tAt = 0, 0, 0, 0, 0, 0, 0, -1, -1, {}
lua tHealth1, tApart, tBall0, tBall1 = 0, 0, 0, 0
# Player 1 is hurt in the first run.
lua tAt[1000] = function() game.hurt(1) end
lua local testFrame = on_frame
lua function on_frame()
lua   local f = game.frame()
lua   if P[0] and P[1] and tAt[f] then tAt[f]() end
lua   testFrame()
lua   tPhase = ({wait = 0, ready = 1, run = 2, overtime = 3, results = 4})[L.phase]
lua   if P[0] then tScore0 = P[0].score end
lua   if P[1] then tScore1 = P[1].score end
lua   local n = turf_counts()
lua   tTurf0, tTurf1 = n[0] or 0, n[1] or 0
lua   tLetters0, tLetters1 = L.letterCount[0] or 0, L.letterCount[1] or 0
lua   tShooter, tWinner = L.shooter or -1, L.winner or -1
lua   tHealth1 = game.health(1) or 0
lua   local x0, _, z0 = game.pos(0)
lua   local x1, _, z1 = game.pos(1)
lua   if x0 and x1 then tApart = math.sqrt((x0 - x1) ^ 2 + (z0 - z1) ^ 2) end
lua   tBall0, tBall1 = game.has_ball(0) and 1 or 0, game.has_ball(1) and 1 or 0
lua end
start
option 0 1
option 1 1
run 100
num tPhase == 2
# Player 0: one cartwheel. Player 1: nothing.
tap 0 2000
run 80
num tScore0 == 150
num tScore1 == 0
board 1 1 {0} 150
board 2 2 {1} 0
# The run ends at frame 91 + 1200.
run 1130
num tPhase == 4
num tWinner == 0
num tHealth1 == 2
board 1 WINNER {0}
show 1 SCORE 0
run 260
num tPhase == 2
num tScore0 == 0
# The second run starts as the first did: side by side, whole, each with a ball.
num tHealth1 == 3
num tApart > 30
num tApart < 60
num tBall0 == 1
num tBall1 == 1
