# Party Games

A mod for g64coopdx: a pack of a script alone. It is a match of party minigames for 1 to 16 players, in the game's
bare arena (level 38 with its boss off).

Each round plays one minigame. The round's winners get points. The player with the most points after the last round
wins the match, and a new match starts by itself.

The minigames take their ideas from the minigames of Mario Party 1, 2 and 3 for the N64. The code, the numbers, the
names and the courts are this mod's own. It uses nothing from those games.

## Play it

`MODS`, `PARTY GAMES`, `PLAY`, or choose it on `PACK` in `HOST GAME` with level 38.

A round has five parts:

1. **The pick.** The minigames' names turn like a wheel and stop on one
2. **The card.** The gloves go to the minigame's court. The screen shows its name, and its controls at the lower right
3. **The countdown,** from 3
4. **The play,** from `START` to `FINISH`
5. **The result.** `WINNER` and the winners, `DRAW` when no one wins, or `MISS` for one player who missed the goal

The HUD calls the players `P1`, `P2` and so on. The board at the left shows the four players with the most points,
each with that number, the name and the points. The result shows every player their own number and points.

A player who goes out stands gray and sees the round through the eyes of a player who is still in. A player who
joins during a round does the same, and plays from the next round. A player who leaves is out. When that leaves
one player in the round, that player wins it.

## The minigames

| No. | Name | Kind | Rules | Compare with |
| --- | --- | --- | --- | --- |
| 1 | RING BASH | All against all | The floor is ice. Bump the others out of the ring. The last glove in wins. After 60 seconds no one wins | Bumper Balls (Mario Party) |
| 2 | FLAG CALL | All against all | Press A on `RED` and B on `BLUE`. A wrong or late press is out. The calls get faster. Every glove still in after 30 calls wins | Shy Guy Says (Mario Party) |
| 3 | COLOR DASH | All against all | A color shows. Stand on the pad of that color before the lava comes. The calls get shorter. Every glove still in after 12 calls wins | Mushroom Mix-Up (Mario Party) |
| 4 | LAVA SKIP | All against all | Lava sweeps the floor, faster each time. Jump over it. Every glove still in after 50 sweeps wins | Hot Rope Jump (Mario Party 2) |
| 5 | LAST GARIB | In turn | Take 1 or 2 from the row with A or B. The glove that takes the black potion at its end is out, and a new row starts. The last glove in wins | Bowser's Big Blast (Mario Party 2) |
| 6 | STATUES | All against all | Run to the far line on `GO`. A glove that moves while `STOP` is red is out. Every glove that reaches the line wins | Sneak 'n' Snore (Mario Party 2) |
| 7 | ICE CHASE | All against all | The floor is ice. Up to four hunters chase the gloves in the ring. A touch is out. Every glove still in after 45 seconds wins | Ice Rink Risk (Mario Party 3) |
| 8 | ECHO | All against all | A row of buttons shows, one longer each time. Press them in the same order. Every glove still in at a length of 10 wins | The Beat Goes On (Mario Party 3) |
| 9 | BIG GLOVE | All against all | The red potion has power from time to time. The glove that touches it is big for 6 seconds and throws the others. A glove outside the ring is out. After 60 seconds no one wins | No one minigame. The ring is that of Bounce 'n' Trounce (Mario Party 3) |
| 10 | GIANT TAG | One against all | One glove is big and fast. A glove it touches is out. The giant wins when it catches all. The others win when one of them lasts 30 seconds | Spotlight Swim (Mario Party 3) |
| 11 | TUG | Two teams | `RED` and `BLUE` pull a rope with A. The team that is pulled over the line loses. After 30 seconds the team ahead wins | Tug o' War (Mario Party) |
| 12 | LONG SHOT | All against all | Press A fast for 6 seconds. Each glove then flies 12 units for each press. The farthest wins | Mecha-Marathon (Mario Party 2) |

Gloves that tie share the win. Gloves that all go out in the same frame draw.

One player can play alone. Each minigame then has a goal: 15 calls in FLAG CALL, 8 in COLOR DASH, 20 sweeps in LAVA
SKIP, a length of 7 in ECHO, 40 presses in LONG SHOT. Hunters or a made-up rival take the other players' part.
GIANT TAG needs two players.

### What differs from the originals

- A minigame of the originals has one fixed camera on the whole court. Here each player has the game's own camera
  behind their glove.
- There are no computer players. Places that no one fills stay empty.
- FLAG CALL has no false calls. ECHO shows the row on the screen: no player leads it.
- LAST GARIB is a game of skill: the row's length shows, and each turn takes 1 or 2. The original is a game of luck.
- GIANT TAG's giant catches by touch. TUG is pulled with a button. The original turns the stick, which a script can't
  read.
- There is no board game around the minigames, no coins and no stars: the prize is points.

## Options

| Option | Values | What it sets |
| --- | --- | --- |
| `ROUNDS` | 3 to 18 | The rounds of a match |
| `GAMES` | `ALL`, `SET 1`, `SET 2`, `SET 3` | Every minigame, or the four of one original: 1, 2, 3 and 11; 4, 5, 6 and 12; 7 to 10 |
| `ORDER` | `MIXED`, `IN TURN` | Mixed plays every minigame once before any repeats |
| `PRIZE` | 5 to 50 | The points for a round's win |
| `ONLY GAME` | 0, or 1 to 12 | One minigame every round |

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name, the level and the boss switch |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `tests/` | The test with several players, and the pictures' script |

## How the level is used

The arena's floor has no objects of its own. The script marks rings, lines and pads with the game's pick-ups, and
no glove can take them. A level holds 128 pick-ups, and one that a script removes still counts. The script makes
all 107 marks once, at the level's start. Each minigame has its own court in the arena, and a round moves the gloves
to its court.

The game's camera looks toward smaller z in this arena. The courts are laid out for it: a glove runs away from the
camera, and what a player must see lies beyond the gloves.

## Tests

`tests/party.c` plays the pack with the real game and the ROM. A host and up to eight players run in one process
over a network that delays and loses messages. `tests/probe.lua` and one run's file go after the script's text.
They copy the script's state into variables that the test reads, and move gloves in the minigames that are played
with the stick. The test's controllers press the buttons.

| Run | What it plays |
| --- | --- |
| `match` | Four players, 12 rounds, every minigame once with the pack's own timings: each round's winners, the points, the match's winner, the next match |
| `ties` | Three players: all out in the same frame, a time that runs out, two gloves that fly the same, a rope that no one pulls, 50 sweeps that all three jump, a match that two players win |
| `join` | Six players, two at the start: players who join during a round and stand out; players who leave on their turn, as a whole team, as the giant; down to one player, whose rounds have goals; back up to two |
| `many` | Eight players who press at random for 3000 frames |
| `solo` | One player through every minigame, with a win in eight of them |

Every run ends with no desync, no hash mismatch, a script that still runs, and no glove placed where there is no
ground. The Linux program and the Windows program under Wine must print the same.

```sh
sh tools/game.sh headless
cd game/g64coopdx
sh weemitt/tools/build_sdl_mingw.sh x86_64
GLOVER_ROM=/path/to/rom.z64 make -f Makefile -f ../../packs/party-games/tests/party.mk party
```

`tests/window.py` starts a host and a joiner in the real window under Xvfb, through a lobby server on the same
machine, and saves pictures at the frames given. The HUD, the legend, the board and the courts were checked on those
pictures. Keep the pictures outside the repository.

Not tested: more than two machines in the window, a real Windows computer, and a pad in a person's hand. The
numbers come from measurements in the game (a glove runs about 5 units a frame; a held A jumps again every 15
frames) and from the test's controllers. A person's play may call for other numbers.

## What the game's scripting lacks

Found while making this mod. The game is at v0.19.0.

1. **A removed pick-up keeps its place.** `game.pickup_count` still counts it, and after 128 pick-ups in a level
   `game.spawn_pickup` fails for good. A mod can't make marks for a round and take them away after it.
2. **A script can't move or color a pick-up, and can't make scenery or a platform.** Every mark is a pick-up with
   the look the game gives it. COLOR DASH's pads are groups of pick-ups by their color. No pick-up of the arena is
   blue.
3. **A script can't put a picture on the HUD.** The HUD is text and boxes.
4. **There are no computer players.** Playing alone needs hunters or a made-up rival as stand-ins.
5. **A script can't set the camera, and can't ask which way it looks.** A party minigame wants one fixed view of
   its court. The courts were turned to the camera by trial, with pictures. After a long `game.place` the camera
   needs about 5 seconds to follow.
6. **A script can't read the stick.** `game.buttons` gives the buttons alone. A minigame can't ask for a direction
   or a turn of the stick. STATUES takes a glove's moves from its place in two frames.
7. **A script can't play a sound or change the song.** The countdown, a win and an out are silent.
8. **A script can't hide the game's own counts.** Health, garibs and lives stay on the screen and mean nothing here.
9. **A script can't color a glove.** Teams show as a line of text on each player's screen and as the rope.
10. **`game.hud_text` and `game.show` can't show a player's name.** Only `game.board` knows `{N}`. The HUD calls
    the players `P1`, `P2`, and the board shows the number beside the name.
11. **`game.show` has one line for each player.** `START`, `FINISH`, `OUT` and the prize share it.
12. **The game draws about 180 characters of text in a frame and drops the rest.** The Three Dawns mod found it.
    The board here shows four players for that reason.
13. **No call says that the players who start a level together are all in.** The second player comes in 57 frames
    after the first. The first match waits 100 frames.
14. **Hunters know only real players.** A script can't give a hunter another target or a path.
15. **Playing alone from the command line, a pack's options can't be set.** The pictures of one minigame came from
    a copy of the pack with another default.
16. **modworld has no shared test for a mod's rules.** This mod brings its own program and a make file that builds
    it with the game's sources. `tools/check.sh` doesn't run it. The whole test takes about 25 minutes.
