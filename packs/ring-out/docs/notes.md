# Ring Out: design, findings and next steps

Ring Out is a platform brawl for g64coopdx. Each hit adds damage, shown as a number. More damage makes each hit
launch a glove further. A glove that leaves the ring is out and comes back at the middle. A match runs on stocks
(lives) or on a timer. The pack is a script alone. All numbers are the mod's own.

This page is a hand-over. The script is not written yet.

## Design

### Stages

- The six boss arenas without their bosses (`bosses=off` in `pack.txt`): levels 13, 18, 23, 28, 33 and 38.
- A table in the script holds, for each stage: the middle, the ring's radius, the height of the top and bottom
  limits, the places where gloves start, and the place where a glove comes back.
- In a level that the table lacks, the middle is the first player's start, with default sizes.
- `game.set_surface("lava", y)` shows the bottom limit.
- At the start: `game.lock_exit(true)`, `game.checkpoints(false)`, `game.pause_row` hides Checkpoint and the hub
  row, and the script removes the level's enemies.

### Damage and launches

- Each player has a damage number that starts at 0.
- A hit adds the move's damage. The launch speed is the move's base plus its growth times the damage. Each move
  has its own angle.
- The launch goes away from the attacker, through `game.push`. `game.freeze` holds the victim's input for a few
  frames that grow with the launch.
- A script cannot read which way a glove faces. Keep each glove's last direction of travel from `game.pos`.
- A move hits each victim once.

### Moves, from `on_action`

| Action | Role | Idea |
| --- | --- | --- |
| `slap` | quick hit | low damage, low launch |
| `air_slap` | air hit | medium damage |
| `cartwheel` | running hit | medium damage, the hit follows the glove for some frames |
| `slam` | finisher | a glove under it in the air is sent down; the landing sends gloves near it up and away |
| `double_jump` | rising hit | low damage, sends up |
| a thrown or slapped ball | far hit | damage by the ball's speed and kind, along the ball's path |

A hit from the level (`before_hurt`) adds damage in place of a health point. The hook may only set the script's
own variables. `on_frame` then applies the damage.

### Ring-outs

- A glove is out when it passes the ring's radius, the top limit or the bottom limit, and when it dies by a fall
  (`on_death`).
- The last player who hit it within 10 seconds gets the credit. With no such hit it counts against the glove alone.
- The glove comes back above the middle with 0 damage. It hangs there a moment, then cannot be hit for 3 seconds.

### Match rules, as options

| Option | Values | Default |
| --- | --- | --- |
| `MODE` | `TIME`, `STOCK` | `TIME` |
| `TIME` | 1 to 10 minutes | 3 |
| `STOCKS` | 1 to 9 | 3 |
| `ITEMS` | `OFF`, `LOW`, `MEDIUM`, `HIGH` | `MEDIUM` |
| `DAMAGE` | 50 to 200 percent, in steps of 10 | 100 |
| `SHADOW` | `OFF`, 1 to 6 | 3 |
| `NEXT STAGE` | `SAME`, `NEXT`, `RANDOM` | `SAME` |

- `TIME`: a ring-out is +1 for the player with the credit and -1 for the glove that is out. The highest score
  wins when the time is up. A tie starts a sudden death: the tied players fight on with high damage.
- `STOCK`: a ring-out takes a stock. A player with none is out of the match (`game.set_out`) and watches
  (`game.watch`). The last player in wins.
- A countdown starts a match. A results board ends it. Then a new match starts, in the stage that `NEXT STAGE`
  gives (`game.pod_next`).

### Items

- `game.spawn_pickup` puts an item at a random place in the ring, by the `ITEMS` level. An item goes away after
  a while (`game.remove_pickup`).
- For an item with a meaning of the mod's own, such as one that takes damage away: `before_pickup` gives `false`
  and notes the player and the kind. `on_frame` then removes the pick-up and applies the effect.
- Which kinds each arena's banks hold is not known yet. `tests/probe1.lua` tries each kind.

### The shadow, a fighter for a player alone

- With one player and `SHADOW` on, a hunter (`game.hunter`) fights as a computer player. Its difficulty is the
  option's value.
- `game.hunter_touch` is its hit. The script keeps the shadow's damage. A hit on it moves it along a path that
  the script works out, by `game.hunter` with a new place each frame, with `game.ground` for the landing.
- This is not tried yet. If the hunter cannot be moved like this, the mode needs two players.

### The screen

- `game.board`: one line for each fighter, up to 8, with `{N}` for the name, the damage and the stocks or score.
- `game.hud_text`: each player's own damage, large, colored from white to red as it grows. The timer at the top.
- The font has no percent sign. The damage shows as a number alone.

## Findings

- `tools/game.sh` makes a folder `game/` next to the file `GAME`. On Windows the two names are the same, and the
  tool fails. Under WSL or Linux it works.
- A level of the mod's own needs Glovebox's `gbtool`, which needs Rust. This computer has none. The mod is a
  script alone for that reason.
- This computer has no MinGW, no Wine and no SDL2 development files. Only the Linux engine library and the tests
  without a window build here.
- `tests/brawlrun.c` builds and runs. Levels 13 and 38 start with `bosses=off`, the script is active, and a run of
  520 frames with one player gives 0 desyncs and 0 hash mismatches.
- `game.log` printed nothing in the runner. The engine library may keep the log quiet (`port_log_quiet` in
  `weemitt/src/port/libultra.c`). Set it to 0 in the runner, or read results from the script's globals.
- The runner prints the script's globals `R0` to `R39`. `G64LuaGlobal` gives -1 for a global that is not set.
- `game.push` adds to the glove's speed once, at most 200 for each part (`G64RulesPush` in
  `weemitt/src/game/g64rules.c`). How far one push carries a glove on the ground and in the air is not measured
  yet.
- `slap` is the game's `HAND_WHACK`. It is not known yet whether B starts it with no ball near the glove. If it
  does not, read B from `game.buttons`.
- `slam` starts with Z in the air. `cartwheel` starts on the ground when Z is let go within 5 frames of its press.

## Gaps in what a script can do

- No call reads a glove's facing or its speed.
- No call sets a glove's speed. `game.push` only adds to it.
- No call draws a mark in the level, such as the ring's edge.
- No call adds solid ground or a platform. `game.move_platform` moves the level's own.
- No computer player. The hunter is the nearest thing.
- The font has no percent sign.
- The screens hold 32 items in all, shared by every player.
- A pick-up's own effect cannot be changed. The way round is `before_pickup` with `game.remove_pickup`.

## Next steps

1. Make the runner show the log. Run `tests/probe1.lua` in the six arenas: the start, the ground on a grid, the
   platforms, and the pick-up kinds that each arena takes.
2. Measure `game.push` on the ground and in the air. Find which inputs give `slap`, `slam` and `cartwheel` with
   no ball near.
3. Write the stage table and `script.lua`.
4. Write the test `tests/ringout.c` in the form of the game's `tests/rom/rules.c`: hits, launches, a ring-out, the
   credit, both modes, the sudden death, items, a late joiner, 0 desyncs and 0 hash mismatches.
5. Play it in the window. Write the README and list every string of the screen in the pull request.
