# The mode SPELL OUT with two players who do nothing: every round is a tie, each gets a letter, and the game ends
# without a winner.
players 2
lua tPhase, tLetters0, tLetters1, tWinner = 0, 0, 0, -1
lua local testFrame = on_frame
lua function on_frame()
lua   testFrame()
lua   tPhase = ({wait = 0, ready = 1, run = 2, overtime = 3, results = 4})[L.phase]
lua   tLetters0, tLetters1 = L.letterCount[0] or 0, L.letterCount[1] or 0
lua   tWinner = L.winner or -1
lua end
start
option 0 3
option 2 0
run 100
num tPhase == 2
# A round is two turns of 160 frames and the 30 frames after each. The next one starts 50 frames later.
run 380
num tLetters0 == 1
num tLetters1 == 1
run 1290
num tPhase == 4
num tLetters0 == 4
num tLetters1 == 4
num tWinner == -1
board 1 {0} BALL 0
