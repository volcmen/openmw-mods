# Changelog

All notable changes to Wayfinder. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions: [SemVer](https://semver.org/).

## [1.1.0] - 2026-12-11

### Added
- Non-keyboard triggers for Android, touch screens and gamepads:
  - *Wayfinder's Guide* spell (0 magicka, 100 % success, assignable to Quick Keys) to open the quest window or "Quests here".
  - **Quick actions** in *Options → Scripts → Wayfinder*. Open the quest window or "Quests here" directly, or cycle active quests without closing Options.
  - Built-in Journal integration: **Wayfinder** and **Quests here** buttons above the paper journal, or an option to open Wayfinder directly when pressing the Journal button.
  - Footer **Close** button in the quest window for easier touch navigation.

## [1.0.0] - 2026-12-10

First public release.

### Added
- Compass bar with the active quest's marker, objective line and distance.
- Floating world marker over the next waypoint; door, travel and teleport markers along the route.
- Route planner across interiors, doors, silt striders, boats, gondolas, Guild Guides and (optionally) Mark/Recall and Interventions.
- *Wayfinder's Sight* spell: a trail of dots on the ground to the next waypoint (or always / never, configurable).
- Quest window (`K`): search, categories, objectives with alternatives, route steps and the journal of the quest.
- Quest discovery: every quest you have **not started yet**, grouped by region and town, with where it starts, who gives it,
  how to start it and what it is waiting for (`Locked: available after …`).
- "Here" view (`N`) and an optional notice when you enter a town that still has quests you have not started.
- Progress line: quests done out of all quests in the game.
- English and Russian (1C localisation) data and interface, picked automatically from the game you run.
