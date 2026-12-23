# Short Fuse

Arena battles with timed bombs, for 2 to 16 players, or for one player against computer gloves. The last glove
standing wins a round. The first to the set number of round wins is the champion. It follows the battle mode of a
bomb game for the N64, which the project thread names, with its own code and its own numbers.

## How a match goes

1. The session starts in the lobby, the canvas. The board shows the wins. With two players, or one player and a
   computer glove, the first round starts after five seconds.
2. Each round plays in an arena: Carnival's ring, Pirates' island or Atlantis's temple, each without its boss.
3. Every glove starts at the arena's edge. A count of three, then the round runs.
4. A glove in a blast is out. It turns gray, and its player watches a glove that is still in.
5. The last player, team or side that is in wins the round. Everyone goes back to the lobby, then to the next arena.
6. The first to the option `WINS` is the champion. The lobby shows it, and a new match starts.

## Bombs

- **Lay:** B lays a bomb at the glove's feet. It burns for 2.5 seconds and goes off.
- **Blast:** a sphere. Its radius is 60 units, and each `FIRE` adds 14. Yellow shards fly out to its edge.
- **Chain:** a bomb in a blast goes off two frames later.
- **Kick:** a glove that walks into a bomb kicks it. It slides until a glove, a bomb, a step or the arena's edge
  stops it. The glove that laid a bomb can kick it after it has stepped off it.
- **Lift:** R lifts the nearest bomb in reach. A bomb in hand does not burn.
- **Pump:** R again, up to three times. Each pump adds 30% to the blast, and the bomb becomes the black block.
- **Throw:** B throws the bomb in hand the way the glove last walked. It lands about 130 units away and bounces
  once. A pumped bomb lands nearer.
- **Stun:** a thrown bomb that hits a glove stuns it for two seconds. Each new button press takes time off.
- **The arena's edge** sends a thrown bomb back in.

## Items

An item falls at a random place every 8 seconds (`ITEMS` changes it), up to six on the floor. A blast burns an item.
A glove that is put out drops up to three of its items.

| Item | Looks like | What it does |
| --- | --- | --- |
| `BOMB` | the blue bottle | one more bomb out at once, up to 4 |
| `FIRE` | the red bottle | a wider blast, up to 4 times |
| `SPEED` | the yellow bottle | a faster glove, up to 3 times |
| `REMOTE` | the red star | the glove's bombs wait for L, for up to 20 seconds |
| `POWER` | the orange bottle | the glove's bombs are big bombs: half as wide again |
| `HEART` | the green bottle | takes one hit, up to 2 |
| `CURSE` | the black bottle | 12 seconds of `LEAK` (bombs lay themselves), `JAM` (no bombs) or `SHORT` (a short fuse). It passes to a glove that the cursed glove touches |

## More rules

- **Out:** a player who is out watches a player who is in. D-left and D-right change the player. B shoves that
  player, once every 6 seconds.
- **Sudden death:** when the round's time is up, bombs fall from above, faster and faster.
- **Teams:** with `TEAMS`, players with even numbers are RED and the others BLUE. A blast does not hurt the bomber's
  team. A line joins teammates.
- **Computer gloves:** with `CPU`, up to three dark gloves chase the players and lay bombs. They are one side. No
  computer glove's blast hurts a computer glove.
- **The sea** round the island puts a glove out.
- A player who joins during a round watches it and plays from the next round.

## Options

| Option | Values | Default |
| --- | --- | --- |
| `WINS` | 1 to 5 | 3 |
| `ROUND TIME` | 1 to 5 minutes | 2 |
| `FUSE` | `SHORT` (1.5 s), `NORMAL` (2.5 s), `LONG` (3.5 s) | `NORMAL` |
| `TEAMS` | `OFF`, `ON` | `OFF` |
| `ITEMS` | `OFF`, `FEW`, `NORMAL`, `MANY` | `NORMAL` |
| `ARENA` | `ALL`, `RING`, `ISLAND`, `TEMPLE` | `ALL` |
| `HEARTS` | 0 to 2 at the start of a round | 0 |
| `CPU` | 0 to 3 computer gloves | 0 |

## Files

| File | What |
| --- | --- |
| `pack.txt` | The pack's name. It starts in the canvas, with the boss arenas without their bosses |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The whole mode |
| `docs/design.md` | How each rule is made with the game's script calls, and what the game lacked |
| `tests/arena.c` | A test program: it runs the script in the game's engine with a driver |
| `tests/*.lua` | The drivers, one for each test. `head.lua` is the start of each |
| `tests/build.sh`, `tests/run.sh` | Build the test program and run every test |

## Play it

From the game's `MODS` page, `PLAY` starts in the lobby. From this repository:

```sh
export GLOVER_ROM=/path/to/your/rom.z64
sh tools/run.sh packs/short-fuse --start-level 38
```

Alone, set `CPU` to 1 or more in the Esc menu's **Mod options**.

## Test it

```sh
sh tools/game.sh
GLOVER_ROM=/path/to/your/rom.z64 sh packs/short-fuse/tests/run.sh
GLOVER_ROM=/path/to/your/rom.z64 WINDOWS=1 sh packs/short-fuse/tests/run.sh
```

There are 12 tests: a round, a chain, kicks, a throw with a pump and a stun, the items, teams, computer gloves, each
of the three arenas, sudden death and the lobby. Each runs 1 to 4 players over a network that loses packets. A test
fails when a check fails, the script stops, a game goes out of step or a hash does not match.

With `WINDOWS=1` each test also runs as a Windows program under Wine. Both programs must print the same checks and
the same hash of the game's memory. This needs MinGW-w64, Wine, and SDL2 for MinGW
(`game/g64coopdx/weemitt/tools/build_sdl_mingw.sh x86_64`).
