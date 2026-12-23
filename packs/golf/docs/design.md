# Golf: how it works, what the game lacked, and how it is tested

## The goal

Golf with Glover's ball, modeled on how Mario Golf (N64) plays: holes with a par, a swing timed on a bar, a bag of
clubs, wind, lies, hazards, turns, a scorecard and several formats. The mod takes the mechanics as ideas. The course,
every number and every name are its own. Everything is set in Glover's world: the ball is Glover's ball, the golfer
is the glove, and the rings of the ring format are the mod's own hoops.

## How it works

**The course** is one level made from scratch. `course/make_course.py` holds nine rows of numbers, one for each
hole: the tee, the fairway's line, the green and its slope, the cup, the bunkers, the ponds and the rings. From the
rows it makes a height for every place, a mesh of 11,138 triangles on a grid of 20 units, and one small picture with
four bands: sand, rough, fairway and green. The cup is a real pit in the mesh, 16 units deep. The sea is the game's
own water, set by `game.set_surface("water", 0)`.

**The script knows the course** from the same rows. `course/build.sh` writes them as a Lua table in front of
`src/golf.lua`. The game can't tell a script what kind of ground a place has, so the script works the kind out from
the rows, as the course's maker does for the picture.

**A shot** has two parts:

1. The script flies the ball itself until it first lands. Each frame it moves the ball with `game.ball_place`. Its
   own gravity is 0.3 units a frame each frame. The game's is 1.2, and the game caps a ball's fall, so a ball thrown
   by the game can't fly like a golf ball. The club sets the carry and the height. The wind pushes the ball each
   frame, more the higher it is. The place the club meets the ball lifts, lowers or bends the flight.
2. At the first landing the script gives the ball to the game with `game.ball_push`. From there the ball bounces and
   rolls by the game's rules, over the real slopes, and drops into the real cup. The script only slows it by the
   kind of ground.

**The bar** is three presses of A. The cursor takes 26 frames from the line to full power. The third press counts
frames from the line: each frame off turns the shot and takes a little carry. More than 5 frames past the line is a
miss.

**The camera** is the script's for every player: behind the ball for the aim, after the ball in flight, at the cup
for a ball that drops, and from above with L.

**The gloves** are frozen. The glove of the player whose shot it is stands beside the ball and faces the way of the
shot. The others wait behind the tee.

**The marker** on the course and the **rings** are platforms with the pack's own models. The script moves them with
`game.move_platform`.

## What the game lacked

The mod is part of a stress test of the script calls. This is every gap it found.

### Closed by a game change

[Glovebox-360 pull request 21](https://github.com/Eddie-Lack/Glovebox-360/pull/21) adds these calls. The mod needs
the game at that change or later.

1. **A free ball could not be placed or pushed.** `game.push` moves a ball only while a glove holds it or walks on
   it. New: `game.ball_place`, `game.ball_push`, `game.ball_speed`.
2. **A script had no camera.** `game.watch` shows another player's view and nothing else. New: `game.camera`. The
   window program's free camera had to go off while a script holds the camera, or the script's camera did not show.
3. **A script could not read the stick.** New: `game.stick`.
4. **A script could not turn a glove.** `game.place` moves it and keeps its turn. New: `game.turn`.

### Open, with what the mod does about each

5. **A script can't start a glove's animation.** The glove has no swing. It hops at the third press.
6. **A script can't play a sound.** The swing, the cup and the water are silent.
7. **A script can't hide the game's own counts.** The hearts, the lives and the garib count stay on the screen in a
   game that has none of them. The power bar sits between them.
8. **A script can't ask what kind of ground a place has.** The script works it out from the course's rows.
9. **A script can't draw in the level and can't add an object.** The marker and the rings are platforms that the
   level holds from the start. The script moves them out of sight under the course.
10. **`game.move_platform` moves only a platform that things can touch.** A platform with `PlatNoClip` in the level
    file stays where it is, and the call gives `false`. So the marker and the rings are solid. That has two costs:
    - `game.ground` takes them for ground. The marker steps away each frame before the script asks for the
      ground's height under it. The flight looks for the ground under a ring.
    - A ball that bounces can hit a ring.
11. **A script can't turn a platform.** The pack holds four ring models that face four ways. The level picks one for
    each ring.
12. **The game draws about 180 characters of text in a frame and drops the rest without a word.** The Three Dawns
    mod found this first. Here the scorecard lost its first rows. The board now shows four players during a hole
    and five on the scorecard, and the scorecard writes each hole's strokes as one character. With more players,
    the rest are not on the screen. A scorecard needs a table call, or a higher limit.
13. **Only `game.board` can show a player's name.** `game.hud_text` and `game.show` can't. The winner's line says
    `P1 WINS`.
14. **`game.hud_box` and `game.hud_text` stop the script on a number with a fraction.** The script rounds every
    coordinate.
15. **A level pack can't name its start level.** `pack.txt` refuses `start=` with `level=`. The script calls
    `game.pod_next(10)` from any other level.
16. **In the window program the D-pad comes to a script as the stick** (found by the Three Dawns mod). The mod
    reads both, so either one aims and changes the club.
17. **The script's Lua has gaps.** `math.atan`, `tostring`, `print` and `string.gsub` are missing. The script finds
    an aim's angle by turning a guess toward the target. `docs/scripts.md` should list what is there.
18. **`game.log` prints nothing in the test engine.** The tests read the script's globals.
19. **A line that only reads the game can change a round.** A test line that called `game.pos(0)` each frame, and
    did nothing with the answer, moved later shots by a few units. Both machines still agreed with each other, with
    and without the line. The cause is not found. The reading calls put a player's state in and out of the game's
    globals, and that step may not be exact.
20. **The level tool draws seams where a corner of the mesh has two texture coordinates.** The first course had tan
    lines between its bands. Now each corner has one coordinate.
21. **modworld has no shared test program for a pack with a level.** This mod brings its own (`tests/round.c`).

## The numbers

All of them are the mod's own. They were set by playing rounds with the test players and reading the results.

- A full drive carries 500 units and rolls about 50 more on a fairway.
- A putt at full power starts at 14.4 units a frame and rolls about 240 units on a flat green. The cup takes a
  rolling ball up to about 12 units a frame. A faster ball skips over.
- A wind of 5 moves a full drive about 60 units.
- A test player with perfect timing and the right power plays the nine holes in 26, nine under par. It never reads
  the wind or a slope.

## How it is tested

`tests/run.sh` builds `tests/round.c` against the game and plays the pack in the real game with the ROM. Each
player has a machine of its own, and the machines talk over a made-up network with a delay, so frames run again.
`tests/bot.lua` presses for the players by the bar's own state. Each test checks the round's result, that no machine
left the others, and that the Windows program under Wine prints the same as Linux.

| Test | Players | What it checks |
| --- | --- | --- |
| `stroke` | 2 | Three holes of stroke play end with the right winner's line. No ring is in sight |
| `match` | 2 | The holes won match the strokes of each hole |
| `skins` | 3 | The skins match the strokes of each hole, with a tied hole's skin carried on |
| `rings` | 1 | The hole's rings stand, the other holes' rings are out of sight, and a low drive goes through a ring |
| `water` | 1 | A short shot at the island green costs one stroke and is played again from the tee |
| `clock` | 1 | The shot clock plays the shot after 30 seconds with no press |

Not tested by a program: a player who joins or leaves during a round. The test players are all there from the
start. The screen was checked by eye in the window program on Linux, with one player.

## What a later version could add

- A second course, and tees of different lengths.
- A putting grid that shows a green's slope.
- A swing animation and sounds, once a script can start them.
- Character strengths, such as a longer or a straighter hitter.
