# Cursed Gloves

A mod for g64coopdx: a hidden-role game for 2 to 16 players, in any of the game's levels. It is a pack of a script
alone.

This is work in progress. The script is a first full draft that has not run in the game yet.
[docs/notes.md](docs/notes.md) has the design, what was found out about the game, and the next steps.

## The round

- **Ready.** Everyone walks free for the ready time. Nothing harms a glove.
- **Roles.** One glove in every four is CURSED. From five players on, one glove is the SEER. The rest are TRUE. Each
  player sees their own role alone. The cursed see who the other cursed are. Everyone sees who the seer is.
- **Play.** Any glove can harm any glove. A glove has 100 points: a slap takes 20, a slam's landing 40, a thrown or
  slapped ball 30 to 70 by its form. A glove at 0 is out, and so is a glove that falls.
- **Bodies.** A glove that is out leaves a body. Its player watches the gloves still in play. A glove that stands at a
  body and presses L searches it. The first search tells everyone whose body it is and which role it had.
- **The end.** The cursed win when no true glove and no seer is left. The others win when no cursed glove is left, or
  when the time runs out. Each glove that goes out adds time to the round.

The cursed and the seer carry charms and spend them in the pouch (L away from a body). A glove that harms its own
side loses trust, and does less harm in the next rounds.

| File | What |
| --- | --- |
| `pack.txt` | The pack's name. It names no level: the script plays in the game's own levels |
| `about.txt` | The line the game's `MODS` page shows |
| `script.lua` | The script, written from scratch |
| `docs/notes.md` | The design, the findings and the next steps |
