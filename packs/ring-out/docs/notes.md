# Ring Out: design, findings and gaps

Ring Out is a platform brawl for g64coopdx, made as a test of what a mod can do at the game's version v0.19.0. The
pack is a script alone. All numbers are the mod's own. [The README](../README.md) says how it plays.

This page says how the mod works, what was measured in the game, and what a script could not do.

## How it works

### Fighters

- A fighter is a player's glove or a shadow. A shadow is the game's hunter (`game.hunter`).
- Each fighter has damage, stocks, ring-outs for and against, and the fighter that hit it last.

### Hits

- The mod's own hits come from `game.buttons`: B, B held, B in the air, and R for the guard.
- The game's own actions come from `on_action`: `cartwheel`, `double_jump` and `slam`.
- A hit has a reach, and some hits only reach in front of the glove. A script cannot read which way a glove faces.
  The mod keeps the way the glove last moved.
- A hit adds the move's damage. The launch is `base + growth * damage / 100`, times the option `LAUNCH`.
- A move hits each fighter once.

### Launches

- `game.push` gives the height. The game then moves the glove up and down.
- Along the ground, the script moves the glove with `game.place` in each frame. The speed starts at the launch's
  size and keeps 88 percent in each frame. A launch of size 10 carries about 80 units.
- A launch stops at ground that is more than 30 units higher. It does not stop at a wall. A launched glove goes
  through the arenas' unseen walls and falls outside.
- The glove's input is off (`game.freeze`) while the launch lasts.
- A shadow's launch is all the script's: it moves the hunter with `game.hunter` in each frame, with its own gravity,
  and lands it on `game.ground`.

### Ring-outs

- A fighter is out when it is below the stage's bottom, above its top, or too far from its middle.
- In a stage with a ring, a fighter who touches the ground outside the ring is out. In the air it is still in.
- The script sees a fall before the game's own death and puts the glove back at once. The game's death takes about
  4 seconds.
- The point goes to the fighter that hit last, within 10 seconds.

### The ball

- Each glove has its ball, as in the game. A glove that touches its ball takes it.
- A glove that holds its ball has the game's ball moves and none of the mod's hits.
- A ball that moves faster than 6 units a frame along the ground hits the fighters in its way. The hit counts for
  the ball's owner.
- A glove that holds its ball cannot be moved by `game.place`: the ball pulls it back. So a glove lets go of its ball
  before a launch and before a placement. The game has no call for that. The mod calls `game.disguise(p, 0)`, waits
  two frames, and calls `game.disguise(p)`: a glove that looked like an object gets its ball back beside it.

### Shadows

- A shadow walks to the nearest glove by the game's own rules. Its touch is its hit, with a pause after each hit.
- The hunter knows no edge. The script puts a walking shadow back inside the stage's edge.
- A guarding glove is gray (`game.set_out`), and a hunter does not chase or touch a gray glove.

### Items and marks

- An item is one of the game's pick-ups, put at a random place inside the stage's edge.
- `before_pickup` notes who touched which kind. Two kinds have a meaning of the mod's own: the hook stops the game's
  effect, and `on_frame` removes the pick-up and applies the mod's effect.
- The ring's marks are pick-ups that `before_pickup` never lets a glove take.
- A level takes 128 pick-ups while it runs, and a removed pick-up keeps its place. With little room left at a match's
  end, the next match is in the next stage.

### The next stage

- `game.pod_next` moves the players only while a pod race is on. The mod turns a race on in the frame of its request
  (`game.pod(true, 1, 0, 1)`). The players move before the race's grid.

## What was measured

All in the real game, with the runner in `tests/`.

- A glove runs 7 units a frame. A jump rises 31 units, a double jump 57.
- `game.push` along the ground: the game takes the speed away within 3 frames. A push of 30 moves the glove 24
  units. A push in each frame gives at most 14 units a frame.
- `game.push` upward: a push of 8 rises 23 units and a push of 12 rises 54. From about 15, the game limits the speed
  after the first frame: a push of 20 rises 120, 40 rises 140, 100 rises 200, 200 rises 300.
- `game.place` in each frame moves a glove at any speed and leaves its height to the game.
- The arenas of levels 13, 18 and 33 are floors over a drop, with unseen walls at the edge. A glove that is placed
  past the wall falls. The game's death comes about 215 units below the floor, and the glove is back 4 seconds
  later.
- Level 13 has more ground outside its bowl, from about 500 units out. Level 23's sea holds a glove up at a height
  of -38.
- Level 38 is flat for more than 1,200 units each way.
- Every arena takes the pick-up kinds 0 to 6, 13 and 14.
- Without the ball near, B and B in the air start no action of the game. Z on the ground starts `cartwheel`, Z in
  the air `slam`, and A in the air `double_jump`.
- With the ball: B is `bounce`, B then A is `air_slap` (the ball leaves at 15 units a frame), a held B is `throw`
  (straight up without the stick), and A is `lob`.
- A glove that is placed into its ball pushes the ball through the floor.
- The stick is turned by the camera. The same stick input walks a glove in a circle in an arena whose camera turns.

## Gaps in what a script can do

These are the mod's main result. Each one names what the mod did in its place.

| Gap | What the mod does |
| --- | --- |
| No call reads a glove's facing, its speed or the stick | It keeps the way the glove last moved. A glove that stands still after a launch may face the wrong way |
| No call starts an animation or a move of the glove. B without the ball does nothing in the game | The quick hit, the smash and the guard have no animation. The glove lunges, and the player's own screen shows a bar |
| No call plays a sound | Hits are silent |
| No call sets a glove's speed, and the game takes a push along the ground away at once | The script moves a launched glove with `game.place`, which goes through walls |
| No call makes a glove let go of its ball, or takes a ball out of play | `game.disguise` on and off, 2 frames. The glove cannot be seen for those frames |
| `game.place` on a glove that holds its ball is pulled back, and a glove placed into a ball pushes it through the floor | The glove lets go first, and comes in from above |
| `game.pod_next` works only while a pod race is on. The reference does not say so | The mod turns a pod race on for the request. A plain call to move every player to a level is missing |
| No call draws a mark in the level, such as a ring's edge | Pick-ups that cannot be taken. They cost 20 of the level's 128 pick-ups |
| A removed pick-up keeps its place among the level's 128, and a script cannot start its level again | The next match is in the next stage when little room is left |
| No call adds solid ground or a platform | The stages are the game's arenas as they are |
| No computer player. The hunter cannot be told where to go, when to stop, or to stay on a floor | The script puts a walking shadow back inside the edge, and makes its touch a hit. A shadow does not guard, jump or use items |
| A hunter's own height and falls are the game's | During a launch the script moves the hunter itself in each frame |
| No text or mark over a glove. `game.ball_text` follows the ball | Each fighter's damage is on the board and on the player's own screen only |
| The only way to mark a glove is gray (`game.set_out`), which also takes its input and hides it from hunters | The guard is gray. A shadow cannot hit a guard |
| The game's own counts (hearts, garibs, lives) cannot be hidden | They stay on the screen and mean nothing in the mod |
| The font has no percent sign | The damage is a number alone |
| The screens hold 32 items for all players together | Each player gets 2 or 3 items. With 16 players it would not fit |
| A pick-up's own effect cannot be changed | `before_pickup` stops it, and the script removes the pick-up |
| The reference does not say what `on_pickup` passes | The mod uses `before_pickup`, which gets the kind |
| The window program drops text past about 180 characters a frame (found by the Three Dawns mod) | The board's lines are short. With 8 fighters the board may still lose text. Not checked in the window with 8 players |
| A hook may call almost nothing | The hooks set variables, and `on_frame` acts a frame later |

Another thread adds a call for a glove's facing to the game. This mod would use it for the hits' direction.

## Findings on the tools

- `game.log` prints nothing in the engine library unless the engine's option `verbose` is set. The runner sets it
  with `BRAWL_LOG`.
- `tools/run.sh` starts in the hub: the window program does not use a pack's `start=` with `--pack`. The mod sends
  the players on from the hub.
- `tools/game.sh` makes a folder `game/` next to the file `GAME`. On Windows the two names are the same, and the tool
  fails. Under WSL or Linux it works.
- The Windows build of the engine library needs SDL2 for MinGW (`weemitt/tools/build_sdl_mingw.sh x86_64`), also for
  a program without a window.
- The runner cannot add a player during a game or take one away.

## What is left

- Play it with people and set the numbers by feel: the launch sizes, the stun, the shadows' pauses.
- Test a player who joins and one who leaves during a match.
- Try the game's own spells from items in a fight: speed, vanish and the rotor blades.
- With a call for the facing, an animation and a sound, the mod's own hits could look and sound like hits.
