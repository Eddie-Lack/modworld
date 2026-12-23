# State of the work

## Done

- The script: five scenarios, six flicks, pads, armor, mines, the ball's hit, teams, the board, the HUD, the radar
  and the legend.
- The aim follows the player's view, with a game that has `game.look` and `game.input("no_z")` (Glovebox-360 pull
  request 22). On v0.19.0 the script plays with the older aim.
- `tests/run.sh` plays scripted matches with the real game, on Linux and as a Windows program under Wine. Both
  print the same. Every case ends with 0 desyncs and 0 hash mismatches.

## Tested by `tests/run.sh`

| Case | What it shows |
| --- | --- |
| `aim`, `away`, `still` | A glove hits the foe it looks at while it walks sideways. It hits nothing when it looks away. Z doesn't move it |
| `travel` | GLOVE CAM sends no look, and the aim is the glove's travel |
| `teams` | 4 players: a friend takes no hit, and the team gets the point |
| `crystal`, `glass` | The crystal's shot, and every hit in GLASS GLOVES, knocks out at once |
| `slap` | B takes 22 points from the foe in front |
| `counted` | The last life ends the match, the winner is marked, the next match starts |
| `keeper` | The keeper's time counts, and a knockout drops the garib |
| `mines` | A mine trips, and its blast hurts the gloves near it |
| `eight`, `sixteen` | 8 and 16 players shoot each other for a minute |
| `join` | A player joins during a match and is hit. Another leaves |
| `level10` and so on | The level's own spawn points and pads, in 8 levels |

A run of the level case in every level from 9 to 41 passed, except level 39, which only leads to level 40, and
level 40, whose opening lasts longer than the case.

## Not tested yet

- The ball's hit by a throw on purpose. It did hit in the log of one run.
- `game.watch` for an out player, and the keeper's bigger glove.
- The window: the HUD's look, the radar, the legend, and how the aim feels with a controller and with a mouse.
- Play against the model game for the numbers.

## Next

1. Play it in the window, with two machines.
2. Tune the numbers against the model game.
3. A flick's shot has no picture of its own (`gaps.md`, gap 3).
