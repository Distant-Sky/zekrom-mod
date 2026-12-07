# Zekrom

A custom character mod for **The Binding of Isaac: Repentance+**, built on
[REPENTOGON](https://repentogon.com/).

Zekrom replaces the tear-based attack with a hand-driven **claw**: you aim, the
claw swings, and everything it touches takes damage along a short arc in front of
you. The character also runs its own **energy meter** that doubles as a battery
pool for active items, and its own black-heart health bar.

> **Requires REPENTOGON.** This mod will not load on vanilla Repentance.

---

## Features

**The claw**
- Replaces tears entirely. Swing direction follows your aim, and the claw hits in
  a short arc rather than a single point.
- Charge attacks: hold to build up, release for a heavier swing.
- Interaction with a large number of tear-modifying items, which either alter the
  claw or take it over completely (see *Compatibility* below).

**Energy system**
- A separate energy meter, filled by clearing rooms and by specific item events.
- Spent automatically to recharge your active item, so a charged active is
  available more often.
- Several items expand the cap or the gain rate.

**Character**
- Custom black-heart health bar.
- Custom character select art, portraits, boss name plate, and death screen.
- Ending protection so story sequences (Dogma, The Beast, chest endings) are not
  broken by the custom attack path.

**Mod integration**
- Optional [EID](https://github.com/wofsauge/External-Item-Descriptions) support:
  item descriptions for everything this mod changes.

---

## Requirements

| | |
|---|---|
| Game | The Binding of Isaac: Repentance+ |
| Framework | [REPENTOGON](https://repentogon.com/) 1.1.3a or newer |
| Optional | External Item Descriptions (for the description entries) |

---

## Installation

1. Install REPENTOGON first and confirm the game runs with it.
2. Download the latest `zekrom_mod_<version>.zip` from
   [Releases](https://github.com/Distant-Sky/zekrom-mod/releases).
3. Extract it so that `metadata.xml` and `main.lua` sit directly inside
   `.../The Binding of Isaac Rebirth/mods/zekrom/`.
4. Launch the game and pick Zekrom from the character select screen.

The folder name does not have to be `zekrom`, but keeping it makes updates
simpler: replacing the contents of that one folder is enough.

---

## How the claw behaves

| Situation | What happens |
|---|---|
| Normal | Claw swings toward your aim on the fire key |
| Charged | Hold the fire key, release for a stronger swing |
| Holding an item that replaces tears | The claw is taken over; that item's own attack is used |
| Holding Marked (crosshair) | The claw only fires at the crosshair marker, and will not attack before the marker exists |
| Invincible from a cannot-attack source | The claw stops; the Neptunus charge bar is left untouched |

---

## Compatibility

This mod is built around **replacing the tear attack**, so items that assume
tears need explicit handling. Two broad categories exist:

1. **Modified** — the item still works, but its effect is translated onto the
   claw (damage, size, fire rate, on-hit procs, and so on).
2. **Overriding** — the item replaces the claw outright and vanilla behaviour
   takes over. Examples: Dr. Fetus, Brimstone, Epic Fetus, Mom's Knife, Tech X,
   Spirit Sword, Caesarean Section.

Because item IDs for modded content are assigned at runtime, this mod resolves
its own collectible and character IDs by name rather than hard-coding them. It
does not assume a fixed ID for anything it adds.

---

## Building from source

The repository tracks only the mod itself (`mod/`). The static-check tooling is
kept out of the repository on purpose, so a fresh clone cannot run the checks
until those tools are present.

To install a development build, copy the contents of `mod/` into
`mods/zekrom/`. There is no compile step: `main.lua` is loaded directly by
REPENTOGON.

---

## Artwork and credits

Character art, costumes, portraits, UI elements, and the claw effect are **in
part original work by the mod author**. Some auxiliary sprites are **sourced from
publicly available sprite resources**.

If you recognise your own work here and believe it is used without proper
attribution, please open an issue and it will be credited or replaced.

See `CREDITS.md` for the per-asset breakdown once it is filled in.

*The Binding of Isaac and all related assets are property of Edmund McMillen and
Nicalis, Inc. This is a fan project and is not affiliated with or endorsed by
them.*

---

## License

The source code and original artwork in this repository are released under
**TODO: choose a license** (e.g. MIT for code, CC BY-NC-SA 4.0 for art).

Third-party sprites remain the property of their original authors and are used
here under their respective terms.

---

## Reporting issues

Please include:

- the mod version shown in the log or `metadata.xml`
- whether REPENTOGON was loaded correctly
- what you were holding at the time (some interactions are item-specific)

The game log at `Documents/My Games/Binding of Isaac Repentance+/log.txt` is the
most useful artifact for any crash or Lua error.