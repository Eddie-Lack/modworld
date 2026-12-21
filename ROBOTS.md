# Guide for agents

modworld holds mods for g64coopdx, the online co-op version of Glover (N64, USA, NGVE) on PC. A mod is a pack: a
folder that the game reads from its `packs` folder. The game's own code lives in
[Glovebox-360](https://github.com/Eddie-Lack/Glovebox-360), in `g64coopdx/`. Read this file, then
[docs/making-a-mod.md](docs/making-a-mod.md).

| Folder or file | What it is |
| --- | --- |
| `packs/` | The mods, one folder each |
| `template/` | A pack to copy for a new mod |
| `GAME` | The game's version and commit that the mods are made for |
| `tools/` | `game.sh` fetches and builds the game, `check.sh` checks every pack, `run.sh` hosts a game with one pack |
| `docs/` | How to make a mod here |
| `game/` | The game's checkout, made by `tools/game.sh`. It is not committed |

## Rules

- **Never commit a ROM** or anything made from it: levels, banks, textures, sounds, memory dumps, savestates,
  recordings that hold memory, save files, pictures of the game. The game reads the player's own ROM. Keep such
  files outside the repository.
- **A pack holds no game data.** A level in a pack is made from scratch. `tools/check.sh` with `GLOVER_ROM` set
  checks each pack against the ROM.
- **Never use leaked original source code**, the N64 SDK's source, or code from other games, ports, remakes or
  editors. A mod may take another game's mechanics as ideas. It does not take its code, data, tables of numbers,
  names, characters, levels, art or music. The owner's projects (weemitt, gloveworld, Glovebox, g64coopdx,
  Glovebox-360) may be used.
- **Everything is set in Glover's world.** Write your own code and set your own numbers.
- **Do not use the other Glover Archipelago world.** Its developer has asked for no AI involvement. Do not read,
  search for, fetch, quote or reuse it in any form, and do not contact its developer.
- **The game stays exact.** Two machines with the same inputs give the same state hash every frame, on Linux and
  Windows, bots included. A script has no clock, no files and no random numbers of its own.
- **Game changes go to Glovebox-360,** in their own pull request there. A mod that needs a new call waits for it.
  Then `GAME` moves to the commit that has it, in its own commit here. Without the mod, the game plays as before.
- **One mod, one folder.** A change to a mod stays in its folder, with its tests. Commit messages start with the
  mod's folder name and a colon (`flood: `), or `modworld: ` for the repository's own files.
- **Test with the ROM.** Set `GLOVER_ROM`. Never mark work done with its ROM tests skipped. The Windows program
  comes first: test under Wine or on Windows.
- **Everything from the network is untrusted.** A new parser gets a fuzz target.
- **Never commit a secret.**
- **UI text:** labels and icons only. No tooltips, no hint lines and no advice in messages. List every new string
  in the pull request.
- Write all prose (docs, comments, commits, pull requests) in plain language (ISO 24495-1): short sentences, one
  idea each, terms defined on first use. American English. No em dashes. No AI model names.
- Do not end sentences with a purpose clause that explains why the preceding detail matters. State the fact and
  stop.
- No `Co-Authored-By` lines and no session links in commits, pull requests or files.

## Everyday work

```sh
sh tools/check.sh                 # every pack reads as the game reads it; with GLOVER_ROM, also against the ROM
sh tools/run.sh packs/NAME        # host a game alone with one pack, in the window (needs GLOVER_ROM)
sh tools/game.sh client headless  # build the game's window program and the game without a window
```

`.github/workflows/packs.yml` runs the check on every push. A run started by hand with a version (such as
`v0.1.0`) publishes the packs as a pre-release. Before it, write `docs/releases/VERSION.md`: the release's
description, a short list of what is new. The run fails without it.
