# Three Dawns: the design

## The idea

The mod takes its mechanics from a time-loop adventure: a clock of three days that runs everywhere, events that
need the right place at the right time, a return to the first dawn that takes some progress and keeps the rest,
ways to slow and skip time, and an end that waits on the last night. The names, the numbers, the places and the
code are this mod's own. Everything is set in Glover's world.

| The mechanic | In this mod |
| --- | --- |
| A clock of three days that runs in every place | The session's clock, shown as a day, an hour and a bar. 6 minutes a day |
| A town in the middle | The hub |
| Regions with a dungeon and its boss | A world's first level, then its boss level |
| What a boss leaves is kept through a return | The crystals |
| Events with a place and a time, written in a notebook | Five notes on the board |
| Rewards that are kept and worn one at a time | Five charms |
| A bank that keeps money through a return | The bank |
| A return to the first dawn | `DAWN` in the menu |
| Slow time, and a skip to the next dawn or dusk | `TIME: SLOW` and `SKIP` |
| The end opens on the last night | `TOWER`, in the last half day |
| Time runs out: the loop is lost | The sky falls: a forced return |

## The time

`game.clock()` is the session's clock. It counts on through every move between levels. The session's values hold
the rest:

    time = clock - START + SKIP - BACK - (slow time now: half of the frames since SLOW)

- `START` is the clock at the loop's first dawn. A return sets it to the clock now.
- `SLOW` is the clock at which slow time began. Turning it off adds half of the frames since then to `BACK`.
- `SKIP` holds the frames skipped.
- Once the tower is climbed, the time stands at `STOP`.

Every level's script computes the same time from the same values.

## The session's values

| Value | Holds | A return |
| --- | --- | --- |
| 0 `START` | The clock at the first dawn, plus 1 | Sets it |
| 1 `BACK`, 2 `SLOW`, 3 `SKIP` | Slow and skipped time | Clears them |
| 4 `LOOP`, 13 `FALLS` | The loops begun and the falls | Counts |
| 5 `KEEP` | Bits 0 to 3 the crystals, bits 4 to 8 the charms | Keeps it |
| 6 `BANK` | The garibs in the bank | Keeps it |
| 7 `PURSE` | The garibs carried | Clears it |
| 8 `CYCLE` | Bits 0 to 3 the paths walked, bit 4 the lantern | Clears it |
| 9 `GO` | The level the players are on their way to, plus 1 | |
| 10 `END`, 11 `STOP` | The tower climbed or won, and the time then | Clears them |
| 12 `WORN` | The charm worn | Keeps it |
| 14 `AT` | The level the players are in, plus 1 | |

A script can only ask for an amount to be added, and the value changes a few frames later. The script keeps a list
of the amounts it has asked for, and reads each value with them added (`val`, `add`, `set`, `sync`).

## Travel

Every exit asks the hook `before_exit`. The hook stops every exit and notes it. The frame's call then decides where
the level's end leads, and sets `GO`.

A script has no call of its own that sends players to a level. `game.pod_next` does that, but only while a pod race
is on. While `GO` names another level, the script blinds the players, turns a race on and asks for the level in
each frame. The players move a few frames later, and the new level's script clears `GO`.

If an exit ever leads on without the hook, the next level's script sees that `AT` names another level. It then
treats the level left as ended.

## What the game lacked

These are the gaps the mod met in g64coopdx v0.19.0. Each has the way around it that the mod uses.

1. **No call sends players to a level.** `game.pod_next` works only during a pod race. The mod starts a race for the
   few frames of a move, behind a black screen. A call such as `game.send(level)` would replace this.
2. **A session value can't be set, and a change comes late.** The mod keeps its own list of pending amounts, about
   50 lines. A `game.set_session` that reads back at once in the same level would replace it.
3. **There are 16 values, and none for a player.** The charm worn is one for everyone. A script can't write the
   players' values 32 to 47.
4. **A script can't change the garibs a player has.** The mod counts its own purse and shows it on its own HUD. The
   game's own count stays on the screen beside it.
5. **`on_garib` doesn't say which garib.** The mod asks `game.garib(k)` for its marked garib in each frame.
6. **No call puts a character, a marker or a sign in a level.** A note's place is a tinted garib or an extra enemy.
   The hub has no garibs and takes no marker, so the town's places are rows of the menu.
7. **No call changes the light or the sky.** Night is fog alone.
8. **docs/scripts.md doesn't list the exit kinds** that `before_exit` gets. The mod needs two of them: 13 and 15 are
   the pause menu's ways out. They are in `weemitt/include/enums.h`.
9. **The pause menu has a row that leaves the level** past the mod's rules. `game.pause_row("hub", false)` hides
   it. This worked as documented.
10. **No button is free for a mod, and no call makes a menu.** The mod reads L with `game.buttons`, freezes the
    player while L is held, and draws the menu with `game.hud_text`. The screens hold 32 items together, so one
    player's menu is open at a time.
11. **modworld's tools don't run on Windows.** `tools/game.sh` makes the folder `game/` beside the file `GAME`. On a
    file system that ignores case the two are one name. The tools also need `sh`, `make` and `cc`.
12. **modworld has no way to test a mod's rules.** The mod brings its own test program, written after the game's
    `tests/rom/mods.c`. `tools/check.sh` doesn't run it. A shared test program for packs would serve every mod.
