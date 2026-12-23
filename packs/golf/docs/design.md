# Golf: design, findings and next steps

This page is the working note for the golf mod. The mod is not finished. `script.lua` is a stub.

## The goal

Golf with Glover's ball, modeled on how a console golf game of the late 1990s plays. A hole has a tee, a cup and a
par. A shot is a timed swing with power and accuracy. The player chooses a club. Wind moves the ball in the air.
Hazards cost penalty strokes. Players take turns. A scorecard shows the round. The formats are stroke play, match
play, skins and a ring challenge. Everything is set in Glover's world, with the mod's own numbers and names.

## Findings about the game (v0.19.0, commit f413087)

- `game.buttons(p)` reads every button a player held in the frame before. A script can read no stick.
- No call moves a free ball. `game.push` moves a ball only while the glove holds it or walks on it.
- The game's code already has `G64PlaceBall` and `G64PushBall` in `weemitt/src/game/g64players.c`. Only tests use them.
- `game.ground(x, y, z)` gives the floor's height under a place. A script can map a level's terrain with it.
- `game.freeze(p, on)` stops a player's stick and buttons in the game. `game.buttons` still reads them.
- `game.watch(p, q)` shows player `q`'s view to player `p`.
- The screens hold 32 HUD items in all. The board has 8 lines, the legend 6, and `game.show` 2 rows.
- The HUD font has capitals, digits and `! ' * + , - . / : ; ?`.
- `pack.txt` may name a start level (`start=38`) and turn the boss arenas' bosses off (`bosses=off`).
- `game.pod_next(level)` asks the host to send every player to a level.

## Gaps in the script calls

Each gap is a result of the stress test.

1. **A free ball can't be placed or pushed.** Golf needs it for the swing, the wind and the drop after a penalty.
   The game change below closes this gap.
2. **A script can't read the stick.** The mod aims with the D-pad.
3. **A script can't aim the camera.** The camera follows the glove. The plan below moves the glove along the ground
   under the ball's flight.
4. **A script can't draw in the level.** There is no call for a marker, a flag or a line to a place. `game.line` joins
   two gloves only. The plan uses a pick-up at the cup, kept in place by `before_pickup`.
5. **A script can't read the kind of ground** under a place: water, ice, a floor that kills. The plan marks hazards
   by the mod's own zones and heights.
6. **A script can't turn a glove** or start one of its animations.

## The game change

Branch `claude/script-free-ball` in Glovebox-360, one commit on the commit that `GAME` names. It adds three calls:

| Call | What it does |
| --- | --- |
| `game.ball_place(p, x, y, z)` | puts player `p`'s free ball at a place, at rest. Gives `true` when it did |
| `game.ball_push(p, x, y, z)` | adds a speed to player `p`'s free ball, each part from -200 to 200. Gives `true` when it did |
| `game.ball_speed(p)` | the ball's speed: three numbers |

A free ball is one that no glove holds or walks on, and that the game doesn't hold out of play (`ballStatic`). The
code is in `g64rules.c`, with the calls in `g64lua.c`, the stand-ins in `tests/net/lua_test.c` and
`tests/fuzz/lua_fuzz.c`, and the docs in `docs/scripts.md` and `docs/script-reference.md`.

What is left for it:

- It has not been compiled or run yet. CI started on the push.
- It needs a test with the ROM: a push on a free ball in a level, the same on Linux and under Wine. `tests/rom/rules.c`
  is the place.
- It needs a pull request, a merge, and then `GAME` moved to the merged commit in a commit of its own here.

## The plan for the mod

### A shot

1. **Aim.** The player whose turn it is stands frozen behind their ball. D-left and D-right turn the aim. The glove
   is placed on the far side of the ball from the target. D-up and D-down change the club. The C buttons choose
   where the club meets the ball: up and down for top spin and back spin, left and right for a curve.
2. **Swing.** A starts a cursor along a bar. A second press sets the power. The cursor comes back, and a third press
   near the mark sets the accuracy. A late or early press turns the shot and takes distance away. A missed press is
   a poor shot.
3. **Flight.** `game.ball_push` launches the ball. The game's own physics moves it. While the ball is above the
   ground, the wind pushes it a little each frame. Spin adds a push at the first landing.
4. **Rest.** The shot ends when the ball's speed stays near zero. A ball in a hazard zone, below the hole's water
   height, or with no ground under it costs one stroke and goes back to the last lie.
5. **The cup.** A ball within the cup's radius and under the capture speed is in.

### Clubs

Seven clubs, each with a top speed and a loft: 1W, 3W, 5I, 8I, PW, SW and PT. The putter pushes along the ground
only. The lie scales the power: rough and sand take some away. The numbers need tuning against the game's gravity
and friction, which nobody has measured yet.

### Turns and formats

- The first tee goes by player number, later tees by the last hole's scores. After that, the player farthest from
  the cup plays.
- Every other player watches the shot through `game.watch`.
- A hole has a stroke limit of three times its par.
- **Stroke play:** the fewest strokes over the round win.
- **Match play:** with two players, the lower score wins the hole, a hole ends once it is decided, and the match
  ends when the lead is larger than the holes left. With more players, the most holes won win.
- **Skins:** each hole is worth one skin. A tied hole carries its skins to the next.
- **Rings:** the ball must pass through each ring of the hole and be in the cup at par or better. Rings are shown
  as floating pick-ups.

Options for the host: FORMAT, HOLES and WIND.

### The screen

- The board: the hole, its par, the format and each player's score.
- The legend: the buttons, as labels.
- HUD items: the power bar, its mark and cursor, the club, the distance to the cup, the wind, the lie, and a small
  map of the hole from above with the tee, the cup, the ball and the aim.
- `game.show` for a result such as a hole's score name.

### The course

Not chosen yet. The holes will sit in one of the game's own levels, with `bosses=off` where that helps. Each hole
is a row of numbers in the script: the tee, the cup, the par, the fairway's line and width, hazard zones, a water
height and the rings. Choosing them needs a map of the level from `game.ground`.

## Next steps

1. Build the game with the change and run a script that pushes a free ball. Measure gravity, bounce and roll for
   each ball form.
2. Check that a frozen glove moved by `game.place` each frame gives a steady camera, and how near a glove may be
   before it takes the ball.
3. Check which pick-up kinds a level has for the cup's marker.
4. Map a level with `game.ground` and lay out the holes.
5. Write the script, then a test with the ROM that plays a hole with scripted buttons.
6. Land the game change, move `GAME`, then land this folder.

## Testing notes

- The build on the owner's computer was not possible: its Linux side had too little memory for ten builds at once.
- CI in Glovebox-360 builds the Windows and Linux programs on every push and keeps them as artifacts.
- The tests with the ROM in `tests/rom/` show how to run a script with scripted controllers: `rules.c` appends test
  lines to a pack's script and reads its globals.
