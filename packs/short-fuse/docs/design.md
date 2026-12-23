# Short Fuse: design, findings and next steps

Short Fuse is an arena battle with timed bombs. The last glove standing wins a round, and a match is several rounds.
It follows the battle mode of a reference game, which the project thread names. This page is work in progress. No
rule is in `script.lua` yet.

## The rules to match

These come from the reference game's manual and public pages. Check each one in play before it is final.

- A bomb has a timer of about 2.5 seconds. Its blast is a sphere, not a cross. A bomb inside a blast goes off at
  once (a chain).
- Every player can kick, throw and pump from the start. Walking into a bomb kicks it. A held bomb is thrown, and a
  longer hold throws it farther. Pressing a button again and again while holding a bomb pumps it: a bigger blast.
- A thrown or kicked bomb that hits a player stuns them for a second or two. Fast presses end the stun sooner.
- Power-ups: a bigger blast, and more bombs out at once. The reference game also has remote bombs and a harmful
  item. These are second priority.
- Single battle: one hit and a player is out. The last one in wins the round. A match is first to a number of round
  wins, 1 to 5. A round has a time limit. When the time is short, the arena itself becomes dangerous (sudden death).
- A player who is out comes back as a ghost that can bother the players still in, and cannot place bombs.
- Team battle: two teams. A player who is out comes back to life. The reference game's team goal is to destroy
  the other team's gem a set number of times.

## The plan in Glover's world

- **Bombs** are cannonballs (enemy kind 8) from a pool that the script spawns once and moves with
  `game.move_enemy`, with `game.enemy_speed("frozen")`. The script does a bomb's flight, roll and bounce itself, with
  `game.ground` for the floor. A bomb waits far below the arena while it is not in use.
- **The glove's own ball** stays out of the rules, or becomes the first bomb in hand. Decide after the probe.
- **Blasts** have no object. Show them with a short `game.view("shake")`, a tint, and a ring of pool cannonballs
  that fly outward. Find something better if the probe shows one.
- **Power-ups** are the game's pick-ups (`game.spawn_pickup`). `before_pickup` stops the game's own effect and
  records who touched which kind. `on_frame` then removes the pick-up and gives the script's own effect.
- **Out players** are gray and still (`game.set_out`) and watch a player who is in (`game.watch`). A button gives
  the watched glove a small shove (`game.push`) with a wait between shoves. That is the ghost.
- **Stun** is `game.freeze` for 30 frames, less 2 frames for each new button press (`game.buttons`).
- **Sudden death**: `game.set_surface("lava", y)` rises, or bombs fall from above at random places.
- **Rounds and wins**: wins are kept in the script's variables while the level runs. If each round moves to another
  arena (`game.pod_next`), wins go in the session's values with `game.add_session`.
- **Team play**: an option `TEAMS` (`OFF|ON`). Players split by number, even and odd. Lines between teammates
  (`game.line`) show the teams, since a glove has no color call.
- **Arenas**: the boss arenas without their bosses (`bosses=off`): 13, 18, 23, 28, 33, and the canvas, 38. The
  pack starts in the Pirates arena, 23.
- **Screen text**: labels only, listed in the pull request. `game.board` for the round, the time and each player's
  wins. `game.legend` for the buttons.
- **Options**: `WINS` 1 to 5 (3), `ROUND TIME` 1 to 5 minutes (2), `FUSE` in half seconds, `TEAMS`, `ITEMS`.

## Findings so far

1. `tools/game.sh` cannot run in a checkout on Windows. The file `GAME` and the folder `game/` are the same name
   on a file system that ignores case, and `mkdir game` fails. The tools work inside WSL's own file system.
2. A script cannot add an object of its own to show. It can add only the game's enemies and pick-ups.
   - There is no `game.spawn_platform`, though the Forge can add a platform.
   - There is no `game.move_pickup`, though the Forge can move a pick-up.
   - A pick-up that is removed keeps its slot. A level takes 128 pick-ups in its whole life.
   - An enemy that is removed or dies keeps its slot. A level takes 30 enemies in its whole life.
3. A script cannot place a ball. `game.place` moves the glove only. `game.disguise(p, k)` followed by
   `game.disguise(p)` puts the ball beside the glove as a side effect. The probe tests it.
4. A script cannot color a glove. Teams need another mark.
5. A script cannot read a player's stick. `game.buttons` gives the buttons and the D-pad only.
6. A script cannot play a sound, and it cannot show an effect at a place in the level (a flash, smoke, a ring).
7. A script cannot ask for walls. `game.ground` gives the floor's height only, so a script's own moving object
   passes through walls.
8. No script event says that an enemy was hit without dying, and no hook can stop an enemy's death. A slap may
   kill a cannonball of the pool. The probe tests it.
9. modworld has no place for a mod's tests that need the game's engine. `tests/build.sh` here builds one against
   the game's checkout, with the sources of the game's own hide test.
10. A level of one's own with one's own models would solve finding 2 (platforms as bombs, moved with
    `game.move_platform`). It needs Glovebox's `gbtool` and Rust, which the build machine did not have.

## The probe

`tests/probe.c` runs a script in one level with a few players, over the same lossy network as the game's tests, and
prints the script's global texts `out1` to `outN`. `tests/probe.lua` asks:

- which enemy kinds and pick-up kinds the level lets a script add
- whether a frozen enemy can be moved every frame, whether its touch hurts, and whether it dies
- whether the disguise trick brings the ball back
- the floor's heights round the start

```sh
sh tools/game.sh
sh packs/short-fuse/tests/build.sh probe
build/short-fuse/probe "$GLOVER_ROM" packs/short-fuse/tests/probe.lua 23 2 460
```

The probe was written and not yet run: the first build was stopped when the work moved.

## Next steps

1. Build and run the probe in arenas 13, 18, 23, 28, 33 and 38. Fill in the answers above.
2. If cannonballs do not work as bombs, choose from: another enemy kind that the arena holds, the players' own
   balls as the only bombs, or a request for a new call in Glovebox-360 (its own pull request).
3. Write `script.lua`: bombs, blasts, chains, kick, throw, pump, stun, items, rounds, wins, the ghost, teams, sudden
   death, the board and the legend.
4. Write `tests/short_fuse.c` from the probe: two to four players, the rules above, 0 desyncs and 0 hash
   mismatches. Run it with the ROM on Linux and under Wine.
5. Play it in the window beside the reference game and tune the numbers.
6. Write `README.md` for the pack, list every screen text and every gap in the pull request.
