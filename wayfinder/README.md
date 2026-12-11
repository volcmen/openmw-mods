<div align="center">

# Wayfinder

**Find every quest in Morrowind — and the way to it.**

A compass, quest markers and routes for OpenMW, plus a list of every quest you haven't started yet, sorted by town and region.

**English** · [Русский](README.ru.md)

[![Release](https://img.shields.io/github/v/release/volcmen/openmw-mods?filter=wayfinder*&display_name=release&label=release)](https://github.com/volcmen/openmw-mods/releases?q=wayfinder)
[![OpenMW 0.51](https://img.shields.io/badge/OpenMW-0.51-c9a85c.svg)](https://openmw.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](../LICENSE)

<img src="docs/media/demo.webp" alt="Wayfinder demo: compass and trail, quests not started here, all quests by region" width="860">

</div>

## Why

I played Morrowind as a kid. I didn't like reading, so I didn't understand most of what was going on, skipped a lot and
couldn't get through the game without the wiki or guides. In later years I tried to replay it, and every time the same thing
stopped me: you have to read, get into it and understand. I didn't want to read the journal, so I made this mod. It tells me
where to go, the way the later games, Oblivion and Skyrim, do. If you enjoy navigating by the journal's directions, you don't
need this mod, and that's fine.

## Features

- **Compass and marker** — the active quest's direction and distance on a compass bar, a marker over the next waypoint in the
  world. Everything is optional.
- **Routes, not straight lines** — through doors, interiors, silt striders, boats, gondolas and Guild Guides; Mark/Recall and
  Interventions if you allow them. Cast *Wayfinder's Sight* for a trail of dots on the ground.
- **Quest window** (`K`) — search, categories, current objectives with their alternatives, the route step by step, and the
  quest's journal.
- **Quests you haven't started** — every quest in the game grouped by region and town: who gives it, where they stand, how to
  start it, and what it is still waiting for (*Locked: available after …*). Set one active and the marker leads you to the
  quest giver.
- **"What's here?"** (`N`) — quests that start where you stand and active quests with a step nearby. Entering a town tells you
  how many quests there you haven't started.
- **Progress** — quests done out of all quests in the game.
- **English and Russian** — interface and quest data for the English (GOTY) and Russian (1C) releases, picked automatically.

<table>
  <tr>
    <td><img src="docs/media/log_here.webp" alt="Quests not started in Balmora, grouped by place"></td>
    <td><img src="docs/media/log_category.webp" alt="Active quest with objectives, route and journal"></td>
  </tr>
  <tr>
    <td align="center"><sub>Not started, by place — where it starts and how</sub></td>
    <td align="center"><sub>Active quest — objectives, route, journal</sub></td>
  </tr>
</table>

<details>
<summary>More screenshots</summary>
<br>

<img src="docs/media/route_doors.webp" alt="Path dots leading to the silt strider in Seyda Neen" width="860">
<p><sub>Routes use travel services — here the silt strider to Balmora.</sub></p>

<img src="docs/media/toast.webp" alt="Notice on entering Balmora: 14 quests not started here" width="860">
<p><sub>Entering a town tells you how many of its quests you haven't started.</sub></p>

</details>

## Requirements

- [OpenMW](https://openmw.org/downloads/) **0.51** or newer.
- *Morrowind* with *Tribunal* and *Bloodmoon* — English GOTY or the Russian 1C release.

## Installation

1. Download `wayfinder-<version>.zip` from [Releases](https://github.com/volcmen/openmw-mods/releases?q=wayfinder) and unpack it,
   e.g. to `Mods/Wayfinder`.
2. Enable it — in the **launcher**: *Data Directories* → add `Mods/Wayfinder`, then tick `wayfinder.omwscripts` under
   *Content Files*. Or in **openmw.cfg**:

   ```ini
   data="/path/to/Mods/Wayfinder"
   content=wayfinder.omwscripts
   ```

3. **Russian release only:** `openmw.cfg` must contain `encoding=win1251`. Wayfinder warns you if it doesn't.

Works with new and existing saves.

## Controls

| Key / Trigger | Action |
| --- | --- |
| `K` | Open or close the quest window |
| `N` | "What's here?" — the quest window for the place you're in |
| `]` / `[` | Follow the next / previous active quest |
| *Wayfinder's Guide* | Spell (0 magicka, always succeeds): opens the quest window (or "Quests here") |
| *Wayfinder's Sight* | Spell (5 magicka, 30 s): shows the trail to your destination |
| Built-in Journal (`J`) | Shows **Wayfinder** / **Quests here** buttons above the journal (or opens Wayfinder directly, configurable) |
| *Options → Scripts → Wayfinder* | **Quick actions** buttons to open the quest window, open "Quests here" or switch active quests |

**Without a keyboard** (Android, touch or gamepad)

- Open the built-in journal and tap **Wayfinder** or **Quests here**. For one-tap access, set *Built-in journal integration* to *Open Wayfinder instead*.
- Cast *Wayfinder's Guide* from your spellbook. It costs no magicka. You can change its destination or disable it in Wayfinder's settings.
- During a game, go to *Options → Scripts → Wayfinder → Quick actions*. **Open** closes the menu and shows the selected window. **Switch** cycles active quests while keeping the menu open.

Tap **Close** at the bottom of the quest window to return to the game.

Keys can be changed in *Options → Scripts → Wayfinder*, along with the compass, marker, trail, spells, journal integration, route options (travel, teleports), auto-switching after a quest ends and the town notice.

## Compatibility

- Shipped data covers the vanilla game and both expansions. Quests from other mods (e.g. Tamriel Rebuilt) are not listed and
  get no markers. You can [rebuild the data](docs/DEVELOPMENT.md) from your own load order.
- Other compass or quest-marker mods will overlap on screen. Use one or switch parts off in the settings.
- Other game languages use the English data until a build for them exists.

## Good to know

- Guidance is generated from the game's own quest data and dialogue, then corrected by hand. Some steps may be imprecise —
  please [report them](https://github.com/volcmen/openmw-mods/issues) with the quest name.
- "100 %" has limits: only one Great House and one vampire clan can be joined, and a quest whose giver is dead stays listed
  as not started. Wayfinder notes the exclusive cases.
- No journal text is shipped; the quest window reads your journal from the game.

## Similar mods

[Completionist](https://www.nexusmods.com/morrowind/mods/58020) (quest checklist) and
[Quest Markers Plus](https://www.nexusmods.com/morrowind/mods/58701) (quest markers) solve related problems in their own way.
Wayfinder was written from scratch and shares no code with them.

## Development

The data is generated offline from the ESM files by Python tools; the runtime is plain OpenMW Lua with LuaJIT tests. See
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) and the [data contract](docs/DATA_CONTRACT.md).

## License

[MIT](../LICENSE). *Morrowind* is a trademark of ZeniMax Media Inc.; this mod is not affiliated with Bethesda.
