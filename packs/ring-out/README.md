# Ring Out

A mod for g64coopdx: a platform brawl. It is not finished. [docs/notes.md](docs/notes.md) has the design, what was
found so far and the next steps.

| File | What |
| --- | --- |
| `pack.txt` | The pack's name. It names no level: the script plays in the game's own levels, with the boss arenas free of their bosses |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script. Today it is a start only |
| `docs/notes.md` | The design, the findings and the next steps |
| `tests/brawlrun.c` | A runner: a host and up to 8 players in one process, with the real game and no window |
| `tests/build.sh`, `tests/run.sh` | Build the runner and run it |
| `tests/probe1.lua` | A script that logs what a level holds and what a push does |
