# State of the work

## Done

- The script: all five scenarios, six flicks, pads, armor, mines, the ball's hit, teams, the board, the HUD, the
  radar and the legend.
- Two-player runs in the Windows window program (v0.19.0), level 13, each with 0 desyncs and 0 hash mismatches:
  SCRAP (hits, KO, score, reload, respawn), COUNTED OUT (out, the match's end, the next match), GARIB KEEPER
  (take, time, drop, the way home), GLASS GLOVES, and mines.

## Not tested yet

- CRYSTAL SHOT, TEAMS, the slap (`on_action`), the ball's hit, a late join, a player who leaves, `game.watch` for
  an out player, the keeper's bigger glove.
- More than 2 players, and the script's work in a frame with 8 or 16.
- Levels other than 13. The arena scan may pick water or ground that kills.
- Real play with a controller: how the aim feels, and what Z, R and L do in the game by themselves.
- `sh tools/check.sh` on Linux, and the ROM check.

## Next

1. Run `sh tools/check.sh` with `GLOVER_ROM`.
2. Test what is listed above. `tests/` has the programs. Turn them into a test that passes or fails.
3. Decide on the game change for the aim (`gaps.md`, gap 1). It goes to Glovebox-360 in its own pull request.
4. Tune the numbers against the model game.
5. Open the pull request. List the strings from `design.md`.

## The tests

`tests/mk.sh` makes a copy of the pack in `tests/t` with some locals made global (`globals.sed`), other option
defaults (sed expressions), a log, and harness files from `HARNESS`. `tests/run2.sh NAME t LEVEL SECONDS` plays it
with a host and a joiner on one machine. `tests/show.sh LOG` prints the events. They need `GLOVER_ROM`,
`GAME_EXE` (the window program) and `PACK_TOOL` (g64pack). They were written for Git Bash on Windows.

    cd tests
    HARNESS="h_pre.lua h_keeper.lua" ./mk.sh "$(cat globals.sed)" 's/"SCENARIO", 0, 0, 4/"SCENARIO", 2, 0, 4/'
    ./run2.sh keeper t 13 55 && ./show.sh logs/keeper-h.log

The harness puts both spawn points and the first pad near the level's start, sets a glove's aim at the other,
and presses Z for it.
