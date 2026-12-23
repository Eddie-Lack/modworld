# Making a mod

A mod is a pack: a folder that g64coopdx reads from its `packs` folder. This page says how a mod is laid out here
and how to check it. The game's own pages say what a pack and a script can do:

- [Making packs](https://github.com/Eddie-Lack/Glovebox-360/blob/viralers/kind-sagan-rrgv0z/g64coopdx/docs/guide/Making-packs.md), the player's guide
- [Scripts](https://github.com/Eddie-Lack/Glovebox-360/blob/viralers/kind-sagan-rrgv0z/g64coopdx/docs/scripts.md), every call a script may make
- [The pack format](https://github.com/Eddie-Lack/Glovebox-360/blob/viralers/kind-sagan-rrgv0z/g64coopdx/docs/discovery/level-pack.md)

After `sh tools/game.sh`, the same pages are in `game/g64coopdx/docs/`, at the version that `GAME` names.

## Start one

Copy `template/` to `packs/NAME`. Use a short name in lower case with hyphens, such as `packs/hot-floor`.

| File | What |
| --- | --- |
| `pack.txt` | `format=1` and the pack's name. A level pack also names its level. `api=` names the version of the script calls the pack needs: `1` for the calls of v0.19.0, `2` for the calls added in v0.20.0. An older game refuses the pack |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, if the mod has one |
| `level.lev` | The level, if the mod has one. It is made from scratch, never from the ROM's levels |
| `models.bin` | The mod's own models, if it has any |
| `README.md` | What the mod does, its files, and how it is tested |

A larger mod may add folders of its own inside its folder: `docs/` for its design and `tests/` for its tests.

## Check it

```sh
sh tools/check.sh
```

The check fetches the game at `GAME`'s commit into `game/`, builds the pack tool, and reads the template and every
pack as the game does. It needs no ROM. With `GLOVER_ROM` set, it also checks that no pack holds the ROM's levels,
models or pictures.

## Play it

```sh
export GLOVER_ROM=/path/to/your/rom.z64
sh tools/run.sh packs/NAME
```

This builds the window program the first time and hosts a game alone with the pack. Options after the pack's folder
go to the game, such as `--start-level 10`.

## A mod that needs more from the game

A script can only use the calls that the game gives it. A mod that needs a new call, a new drawing or a new menu
page needs a change to the game:

1. Make the change in Glovebox-360 (`g64coopdx/`), under that repository's rules, with its own tests
2. Once it is merged, set `commit` in `GAME` to the merged commit, and `version` to the release that will hold it
3. Then add the mod here

## A new version of the game

Change `GAME`, run `sh tools/check.sh`, and test each mod with the ROM. Commit the change to `GAME` by itself.
