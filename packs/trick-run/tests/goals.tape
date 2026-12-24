# The mode GOALS alone in Atlantis 1: tricks, a combo, a fall, the special meter, each goal and a run's end.
# The buttons: A 8000, B 4000, Z 2000. Z on the ground is a cartwheel, and Z in the air is a fist slam.
lua tPhase, tScore, tCount, tSum, tSpecial, tLit, tGoals, tBest, tAt = 0, 0, 0, 0, 0, 0, 0, 0, {}
lua local testFrame = on_frame
lua function on_frame()
lua   local f, st = game.frame(), P[0]
lua   if st and tAt[f] then tAt[f](st) end
lua   testFrame()
lua   st = P[0]
lua   tPhase = ({wait = 0, ready = 1, run = 2, overtime = 3, results = 4})[L.phase]
lua   if st then tScore, tCount, tSum, tSpecial, tLit, tBest = st.score, st.count, st.sum, st.special, st.lit and 1 or 0, st.best end
lua   tGoals = game.session(0)
lua end
lua local sx, sy, sz
lua tAt[99] = function() sx, sy, sz = game.pos(0) end
lua local function back() game.place(0, sx, sy, sz) end
lua local function to_garib(k) local x, y, z = game.garib(k); game.place(0, x, y, z) end
# The glove goes back to its first place before each part: a cartwheel moves it.
lua tAt[172], tAt[280], tAt[430] = back, back, back
# A hurt with a combo open.
lua tAt[292] = function() game.hurt(0) end
# A nearly full meter before the next paid combo, and a score just under the first goal. The run's fourth cartwheel
# pays 37.
lua tAt[360] = function(st) st.special, st.score = 999, 7970; back() end
# The letters' garibs and the secret garib, one a second.
lua for i = 1, 5 do tAt[600 + 20 * i] = function() to_garib(L.letters[i]) end end
lua tAt[720] = function() to_garib(L.secret) end
start
option 1 1
run 100
num tPhase == 2
# One cartwheel: 150.
tap 0 2000
run 12
num tCount == 1
num tSum == 150
show 0 CARTWHEEL
run 60
num tScore == 150
num tCount == 0
# A cartwheel, a double jump and a fist slam: (112 + 100 + 250) * 3. A jump starts 32 frames after a cartwheel.
tap 0 2000
run 34
tap 0 8000
run 8
tap 0 8000
run 8
tap 0 2000
run 12
num tCount == 3
num tSum == 462
show 0 CARTWHEEL + DOUBLE JUMP + FIST SLAM
run 46
num tScore == 1536
num tBest == 1386
# Frame 292: a hurt loses the open combo.
tap 0 2000
run 10
num tCount == 1
run 10
num tCount == 0
num tScore == 1536
show 0 FALL
run 60
# Frame 360: the meter at 999 and the score at 7970. The next combo lights the meter and reaches SCORE.
# Atlantis 1 keeps its goals in the second byte of the session's value 0.
tap 0 2000
run 70
num tLit == 1
num tGoals == 256
# Lit: a cartwheel, a double jump and a fist slam are a COMET. It reaches SPECIAL TRICK and COMBO.
tap 0 2000
run 34
tap 0 8000
run 8
tap 0 8000
run 8
tap 0 2000
run 12
show 0 COMET
show 0 * 4
run 60
# The special trick empties the meter.
num tLit == 0
num tSpecial == 0
num tGoals == 35072
# Frames 620 to 720: the letters and the secret garib.
run 200
num tGoals == 47360
# The run ends at frame 91 + 1200. The results and the board follow.
run 550
num tPhase == 4
board 1 * SCORE 8000
board 2 - HIGH SCORE 20000
board 5 * LETTERS
show 0 BEST COMBO
run 260
num tPhase == 2
num tScore == 0
