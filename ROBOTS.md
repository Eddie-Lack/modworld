# Guide for agents

modworld holds mods for g64coopdx, the online co-op version of Glover (N64, USA, NGVE) on PC. A mod is a pack: a
folder that the game reads from its `packs` folder. The game's own code lives in
[Glovebox-360](https://github.com/Eddie-Lack/Glovebox-360), in `g64coopdx/`. Read this file first.

| Folder or file | What it is |
| --- | --- |
| `packs/` | The mods, one folder each |
| `template/` | A pack to copy for a new mod |
| `GAME` | The game's version and commit that the mods are made for |
| `tools/` | `game.sh` fetches and builds the game, `check.sh` checks every pack, `run.sh` hosts a game with one pack, `bots.sh` plays packs with bots |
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

## Writing

These rules apply to documentation, code comments, commit and pull request messages, and replies to the owner. They
also apply to subagents. Instructions to a subagent must not conflict with them, unless the owner says otherwise.

- No instructional prose.
- Write precisely in clear, complete sentences. Keep text concise and proportional to the task.
- Don't add eyebrow headers or kickers.
- Write for the end user, not for a reviewer.
- Stay focused. Avoid filler, repetition, over-the-top detail and tangents nobody asked for. Once a fact is stated,
  don't restate it for effect. Don't editorialize. Don't note whether something is local-only unless asked.
- Use ISO 24495-1:2023 plain language over dense technical jargon: short sentences, one idea per sentence, terms
  defined on first use. American English.
- When reporting your own mistake, give the cause and the fix in one sentence each. No apology, no framing, no
  post-mortem.
- No em dashes. No cataphoric teasers such as "Here's the thing" or "But there's a catch".
- Don't end a sentence with a purpose clause that explains why the preceding detail matters, such as "so that X
  instead of Y". No trailing elaboration. State the fact and stop.
- Write the way people speak when helping a friend. When a button, setting or step has no effect, use a negative
  contraction with an any- word ("doesn't change anything"), not an affirmative verb with a no- word ("changes
  nothing").
- No AI model names.
- No links to an AI session in commits, descriptions, comments or files.
- No `Co-Authored-By` lines in commits or pull requests.
- A Thanks section doesn't list projects that are also by the owner.
- Don't write UI strings unless absolutely necessary.
- Don't add hints to the UI.

## Everyday work

```sh
sh tools/check.sh                 # every pack reads as the game reads it; with GLOVER_ROM, also against the ROM
sh tools/run.sh packs/NAME        # host a game alone with one pack, in the window (needs GLOVER_ROM)
sh tools/bots.sh NAME             # bots play one pack, or every pack without a name (needs GLOVER_ROM)
sh tools/game.sh client headless  # build the game's window program and the game without a window
```

`.github/workflows/packs.yml` runs the check on every push. A run started by hand with a version (such as
`v0.1.0`) publishes the packs as a pre-release. Before it, write `docs/releases/VERSION.md`: the release's
description, a short list of what is new. The run fails without it.
