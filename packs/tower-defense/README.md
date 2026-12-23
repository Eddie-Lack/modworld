# Tower Defense

A mod for g64coopdx: a co-op tower defense, as the custom tower defense maps of older strategy games play, the kind
where each tower and each wave has an element. It is a pack of a script alone. It plays in the empty Space arena.

Creeps walk a fixed path in waves. The gloves do not fight. They walk the field and build towers, and the towers
shoot. The team shares one count of lives. A creep that reaches the path's end takes a life and walks the path
again. The team wins when the last wave is beaten and loses when the lives are gone. Then the next game starts.

## The rules

- **Gold.** Each player has their own. A kill pays the tower's owner. Every player gets a bonus at a wave's end.
  With `INTEREST` on, unspent gold earns 4 percent every 20 seconds.
- **Towers** stand on a grid, off the path. Each has three levels. A sale gives back 70 percent. Only the owner
  upgrades or sells a tower.

  | Tower | What it does |
  | --- | --- |
  | DART | Fast single shots |
  | BOMB | Slow shots that hurt every creep near the target |
  | TIDE | Slows its target |
  | EMBER | Sets its target on fire, which burns on for 4 seconds |
  | MOSS | Its shot jumps on to more creeps |
  | SUN | Long range, slow, strong, and aims at the creep with the most health |

- **Elements.** TIDE beats EMBER, EMBER beats MOSS, MOSS beats SUN, and SUN beats TIDE. A tower does 1.75 times its
  damage to the element it beats and half to the element that beats it. DART and BOMB have no element.
- **Picks.** Each player picks an element at the start and after each boss. A pick raises the player's level in that
  element by one. A player builds that element's tower up to that level.
- **Waves** come in a round of 20, with a boss every fifth wave. Each wave is one kind of creep, and from wave 3
  most have an element.

  | Kind | What it is |
  | --- | --- |
  | GRUNT | Twelve plain creeps |
  | RUNNER | Twelve fast, weak creeps |
  | BRUTE | Six slow creeps with much health and armor, which takes a fixed amount off each hit |
  | FLYER | Eight creeps that fly straight from the start to the end |
  | SWARM | Twenty-four weak creeps close together |
  | BOSS | One creep with very much health. It takes 5 lives at the end |

  `MEND` creeps get health back as they walk. More players make the creeps tougher and the bounties larger.
- **Build time.** Between waves, three creeps of the next wave walk its path as a show. They take no lives.

## Buttons

| Button | What |
| --- | --- |
| Stick | Walk |
| R | The next tower kind, or the next element while a pick is open |
| L | Take the pick. Else build here, or upgrade the tower here |
| L held for a second | Sell the tower here |

The gloves' own moves stay, but a glove does not hurt a creep and takes no harm.

## Host options

`WAVES` (10 to 30), `LIVES`, `EASY` to `EXPERT`, `BUILD TIME`, `START GOLD`, the map (`SNAKE`, `SPIRAL`, `ZIGZAG`),
the view (`NORMAL`, `FAR`, `TOP`) and `INTEREST`.

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name and its level: the Space arena without its boss |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The mod |
| `docs/notes.md` | How it is built, what was found in the game, and the gaps in the script calls |
| `tests/` | Tests with the real game and the ROM. See [tests/README.md](tests/README.md) |
