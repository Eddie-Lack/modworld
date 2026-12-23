# Design

## Scenarios

| Name | Rule | It ends |
| --- | --- | --- |
| SCRAP | A KO is a point. A fall takes a point away | By the option LENGTH |
| COUNTED OUT | Each glove has LIVES lives. A glove without lives watches | When one side is left, or by LENGTH |
| GARIB KEEPER | One lucky garib lies in the arena. A glove scores while it carries it. The keeper can't attack and is bigger | By LENGTH. A point of LENGTH is 12 seconds with the garib |
| CRYSTAL SHOT | One crystal flick lies in the arena. Its shot knocks out at once. Its owner drops it when knocked out | By LENGTH |
| GLASS GLOVES | Every hit knocks out at once | By LENGTH |

TEAMS makes two teams by the player's number: even is RED, odd is BLUE. Friends can't hurt each other.

## Attacks

A new glove has only its slap. Flicks lie on pads. A knocked out glove loses its flicks and armor.

| Flick | Points | Reach | Shots a second | Clip | Notes |
| --- | --- | --- | --- | --- | --- |
| PEA | 25 | 900 | 3.3 | 7 | One shot for each press of Z |
| RAPID | 11 | 700 | 10 | 30 | Z held keeps shooting |
| THUNDER | 70 near, 18 far | 450 | 1 | 5 | Strong up close |
| BEAM | 16 | 1200 | 4 | none | No ammo |
| MINE | up to 140 | 150 blast | | 3 a pad | Trips when a glove comes within 48 |
| CRYSTAL | all | 1000 | 0.8 | 1 | Only in CRYSTAL SHOT |

A slap takes 22 points within 62 units, at most once in 12 frames. B slaps unless the glove holds its ball. A thrown or slapped ball takes 45. Health is 100 and armor up to 100.
Armor takes the points first.

A shot picks the foe nearest to the aim, inside a cone, with a clear way. The chance of a hit falls with the
distance and with the angle off the aim. The script draws it with `game.random`.

## The aim

With a game that has `game.look` (after v0.19.0), the aim is where the player looks, left and right. The option
AIM HELP sets the cone's half angle: 6, 10 or 16 degrees. Up and down, the shot finds its target by itself.

A game without the call, and a player in the GLOVE CAM view, has no look. The aim is then the way the glove last
traveled. AIM HELP sets a wider cone: 20, 35 or 55 degrees, and up to 30 more for a glove at rest.

Z is the mode's own button. With a game that has `game.input("no_z")`, the glove doesn't cartwheel on Z.

## The arena

The mode plays in any level. At the level's start the script reads the ground on a grid of 41 by 41 cells of 45
units around the first glove. It keeps the cells a glove can walk to. It then picks 16 points, each the flat cell
farthest from the points before it. They become spawn points and pads in turn. The last pad is the home of the
garib or the crystal. The work is spread over about 30 frames.

A level with fewer than 4 points has no pads. A glove there has the pads' flicks when it comes into play. A spawn
point where a glove dies by itself within 3 seconds is not used again while two others are left.

Pads are the game's pick-up objects, which the script keeps any glove from taking. A pad that gave its item is
empty for 10 seconds (a flick), 15 (ammo) or 30 (armor). The object stays in view while the pad is empty (`gaps.md`).

## Coming back

A knocked out glove dies by the game's own death, about 7 seconds. During it the script holds the glove at the
spawn point farthest from its foes. A glove that came back can't be hit for 2.5 seconds, or until it attacks. A
match's start moves every glove the same way.

## The screen

The board has the scenario, the clock or the target, the ranks and the latest KO. Each player has a line with
health, armor, flick and ammo, a cross in the middle, a red flash on a hit, and a radar with north up. The game's
hearts follow the health. The HUD holds 32 items for all screens, so the radar shows only with 4 players or fewer.

## Strings

`FLICK FIGHT`, the scenario names, the option names and values, `READY`, `GO`, `KO`, `OUT`, `BOOM`, `2 PLAYERS`,
`YOU WIN`, `YOU LOSE`, `DRAW`, `AMMO`, `ARMOR`, `LUCKY GARIB`, `CRYSTAL`, `PEA FLICK`, `RAPID FLICK`,
`THUNDER FLICK`, `BEAM FLICK`, `MINES`, `CRYSTAL FLICK`, `HP`, `AR`, `SLAP`, `MINE`, `RED`, `BLUE`, `TO`, and the
legend `[Z] FLICK`, `[B] SLAP`, `[R] NEXT FLICK`, `[A] JUMP`.
