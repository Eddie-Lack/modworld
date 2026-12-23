# Party Games

A mod for g64coopdx: a pack of a script alone. It plays a match of party minigames in the game's bare arena
(level 38 with its boss off). Each round is one minigame. The round's winners get points, and the glove with the
most points after the last round wins the match. A new match starts by itself.

The minigames take their ideas from the minigames of three party games for the N64. The code, the numbers and the
names are this mod's own.

| File | What |
| --- | --- |
| `pack.txt` | The pack's name, the level and the boss switch |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `tests/` | Lua lines that the tests add to the script's end |

## The minigames

| Name | Rules | Idea from |
| --- | --- | --- |
| RING BASH | Bump the others out of the ring on a slippery floor. The last glove in wins | a bumper ring game |
| FLAG CALL | Press A on RED and B on BLUE before the time ends. The time gets shorter | a flag-raising game |
| COLOR DASH | Stand on the called color's pad before the lava comes | an island-hopping color game |
| LAVA SKIP | Jump as the lava passes. The lava gets faster | a rope-skipping game |
| LAST GARIB | In turn, take 1 or 2 from the row. The glove that takes the black potion is out | a take-turns luck game |
| STATUES | Run on GO, stand still on STOP. A glove that moves on STOP goes back to the start | a stop-and-go race |
| ICE CHASE | Stay away from the hunters on a slippery floor for 45 seconds | a survive-the-chasers game |
| ECHO | Repeat a row of buttons that grows by one each time | a repeat-the-leader game |
| BIG GLOVE | Touch the red potion when it has power, then throw the others out of the ring | a grow-and-stomp game |

One player can play alone: hunters or a made-up rival take the other players' part.

## Options

`ROUNDS` (3 to 18), `GAMES` (`ALL`, `SET 1`, `SET 2`, `SET 3`), `ORDER` (`MIXED`, `IN TURN`), `PRIZE` (5 to 50
points) and `ONLY GAME` (0 for all, or 1 to 9).

## How the level is used

A level holds 128 pick-ups, and one that a script removes still counts. The script makes all 83 marks once, at the
level's start. Each minigame has its own court in the arena, and a round moves the gloves to its court.

## State of the work

This is work in progress, moved from a Windows computer.

Tested with the ROM, on the v0.19.0 Windows program played alone, with a test's lines added to the script (see
`tests/`): each minigame from start to result, with made-up players where a minigame needs more than one, and a
match of nine rounds. No script error in any log. LAVA SKIP was also played with real pad presses.

Not tested yet:

- two or more real players, and the same result on every computer
- `tools/check.sh` (`g64pack check` with the ROM passes)
- more than 4 players in one court
- how each minigame feels with a pad in hand, next to the game its idea is from

Next steps: run `tools/check.sh`, play each minigame with a pad and set the numbers, test with two games joined, then
list every string of the script in the pull request.

## How to run a test

`tests/common.lua` makes up players and logs the HUD. A test is: `script.lua`, then one `tests/tN.lua`, then
`tests/common.lua`, joined into one `script.lua` of a copy of the pack. Play the copy alone on level 38 with
`WEEMITT_QUIT_FRAMES` set, and read the `script:` lines of the log. `t1` to `t9s` are the minigames (`s` is for one
player), `tm` is a whole match, and `tcap` shows the pick-up limit.

## What the game's scripting lacks

Found while making this mod:

1. `game.remove_pickup` does not free the pick-up's place: `game.pickup_count` still counts it, and after 128
   pick-ups in a level `game.spawn_pickup` fails for good.
2. A script cannot move or color a pick-up, and cannot make scenery, a platform or a picture on the HUD.
3. A script has no computer players. Playing alone needs hunters as stand-ins.
4. A script cannot set the camera. After a long `game.place` the camera needs about 5 seconds to follow.
5. Playing alone from the command line, a pack's options cannot be set.
6. Hunters know only real players: a script cannot give a hunter another target.