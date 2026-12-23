# Flick Fight

A mod for g64coopdx: a pack of a script alone. It is a first-person match of gloves against gloves, for 2 players
or more. Its model is the multiplayer of a first-person shooter of the N64's time: scenarios, flicks and armor on
pads, respawns and a score table. It takes that game's ideas only. The names, numbers and code are its own.

This is work in progress. `docs/handoff.md` says what is done and what is next.

| File | What |
| --- | --- |
| `pack.txt` | The pack's name. It starts in level 13, with the boss arenas free of their bosses |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `docs/design.md` | The rules and the numbers |
| `docs/gaps.md` | What the game's calls could not do |
| `docs/handoff.md` | The state of the work and the next steps |
| `tests/` | Programs that play scripted two-player matches in the game's window |

## Controls

Z flicks. B slaps. R picks the next flick. A jumps. L held shows the controls.

## Options

`SCENARIO`, `FLICKS`, `LENGTH`, `LIVES`, `HEALTH`, `TEAMS`, `RADAR`, `VIEW` and `AIM HELP`.
