# The mode TURF with two players in Atlantis 1: a paid combo takes its squares, and a higher combo takes them over.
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
lua local sx, sy, sz
lua tAt[99] = function() sx, sy, sz = game.pos(1) end
# Player 0 goes to player 1's first place before its own combo.
lua tAt[200] = function() game.place(0, sx, sy, sz) end
start
option 0 2
option 1 1
run 100
num tPhase == 2
# Player 1: a double jump, 100. It takes the square of the jump.
tap 1 8000
run 8
tap 1 8000
run 80
num tScore1 == 100
num tTurf1 == 1
num tTurf0 == 0
board 1 1 {1} 1
run 20
# Player 0, in the same square: a double jump and a fist slam, (100 + 250) * 2. It takes the square over.
tap 0 8000
run 8
tap 0 8000
run 8
tap 0 2000
run 70
num tScore0 == 700
num tTurf0 == 1
num tTurf1 == 0
board 1 1 {0} 1
# Player 1 again: a lower combo takes nothing.
tap 1 8000
run 8
tap 1 8000
run 80
num tTurf0 == 1
num tTurf1 == 0
run 900
num tPhase == 4
num tWinner == 0
