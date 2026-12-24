# The mode SPELL OUT with two players and the word BALL: turns, letters, a waiting glove, and the last player in.
players 2
lua tPhase, tScore0, tScore1, tTurf0, tTurf1, tLetters0, tLetters1, tShooter, tWinner, tAt = 0, 0, 0, 0, 0, 0, 0, -1, -1, {}
lua tHealth0 = 0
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
lua   tHealth0 = game.health(0) or 0
lua end
# An enemy comes to player 0 in player 1's first turn.
lua for f = 200, 320, 40 do
lua   tAt[f] = function() local x, y, z = game.pos(0); game.move_enemy(0, x + 5, y, z) end
lua end
start
option 0 3
option 2 0
run 100
num tPhase == 2
num tShooter == 0
board 1 {0} ....
board 2 {1} ....
# Player 0 does a double jump on each turn. Player 1's turn runs out after 8 seconds.
tap 0 8000
run 8
tap 0 8000
run 90
num tShooter == 1
board 1 {0} .... 100
run 172
num tLetters1 == 1
num tLetters0 == 0
num tHealth0 == 3
board 2 {1} B...
# The next round starts 50 frames later, with the next player: player 1, then player 0.
num tShooter == 1
run 240
num tShooter == 0
tap 0 8000
run 8
tap 0 8000
run 80
num tLetters1 == 2
# The third round starts with player 0.
run 50
num tShooter == 0
tap 0 8000
run 8
tap 0 8000
run 272
num tLetters1 == 3
run 240
num tShooter == 0
tap 0 8000
run 8
tap 0 8000
run 80
num tLetters1 == 4
num tPhase == 4
num tWinner == 0
# Each round pays the double jump in full.
num tScore0 == 400
board 1 {0} .... 100
run 260
num tPhase == 2
num tLetters1 == 0
