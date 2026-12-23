# The mode SCORE RUN with two players in Atlantis 1: the higher score wins the run.
players 2
lua tPhase, tScore0, tScore1, tTurf0, tTurf1, tLetters0, tLetters1, tShooter, tWinner, tAt = 0, 0, 0, 0, 0, 0, 0, -1, -1, {}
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
# The run ends at frame 61 + 1200.
run 1100
num tPhase == 4
num tWinner == 0
board 1 WINNER {0}
show 1 SCORE 0
run 260
num tPhase == 2
num tScore0 == 0
