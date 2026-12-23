# Changelog

All notable changes to Wayfinder. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versions: [SemVer](https://semver.org/).

## [2.1.2] - 2026-12-23

**Wayfinder 2.1.2 · Every quest checked against the game's own dialogue**

A bug-fix release. Your settings and saves carry over unchanged.

### Choose one download

| Edition | Use with | Quest guidance |
| --- | --- | --- |
| [Base](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.2/wayfinder-2.1.2.zip) | Morrowind, Tribunal and Bloodmoon | English, Русский, Deutsch, Français, Italiano |
| [TR](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.2/wayfinder-2.1.2-TR.zip) | Base game and expansions with Tamriel_Data 26.08 and Tamriel Rebuilt 26.11.19 | English, Русский |
| [TR-Factions](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.2/wayfinder-2.1.2-TR-Factions.zip) | Same as TR with `TR_Factions.esp` enabled | English, Русский |

### Quest steps

- The Rite of the Wolf Giver follows both errands: petals for Fallaise and ripe belladonna for Isobel. The marker leads to a ripe plant or to the nearest barrow that has some, then back to Isobel and Ettiene.
- An ally's death is no longer offered as a step. Duels to a yield, partial deliveries and optional items say so.
- A step you cannot do yet, and the branch you did not choose, stay in the list without a marker.
- Markers follow people and item carriers as they move, and start fresh when you load a save.
- "Speak to the People" asks for the broadside until Ravani Llethan has told you about it.
- Every quest of Morrowind, Tribunal and Bloodmoon is now checked against the conditions in the game's own dialogue and scripts. More than 500 steps and starts that the game would refuse, or that led nowhere, are corrected in all languages.
- Steps say when somebody wants to like you better first, when another question has to come before, and which of several quests opens them.
- A step ends when its target is dead, when you already carry what it asks for, or when another line has taken its place.
- Refusals, missed days and the deaths of people you protect are no longer listed as things to do.
- Hircine's Hunt leads through the glacier one gate after the other. A Show of Power says which lever makes the ashstorm. The rituals, the hunts and the smugglers of Solstheim name places instead of invisible triggers.
- French game: Nibani Maesa's question about the lost prophecies is no longer suggested before the test. Asked first, it left the main quest without a way on.
- Main quest: once the Houses or the tribes have named you, the journal says what is still to do and where to go next. It used to stay empty until you found Danso Indules.
- No hint shows a record id any more.

### On the way

- Doors behind a slab or a dome name the lever that opens them, and the compass marks it: Arkngthand, Dagoth Ur and the way out of Akulakhan's Chamber.
- With the target straight ahead but above or below your view, the marker waits at the top or bottom edge. It used to turn into an arrow to the left or right.
- Looking straight down or up no longer turns the compass round by 180 degrees.
- The line under the compass no longer ends in "no previous discussion in your journal, check the dialogue options". The note took the room of the answer to pick; it is still in the quest window.

### Quest starts

- Locked quests say what is missing: the faction, the rank, the stage of another quest, your clan or an earlier choice.
- 17 quests are now offered that always stayed locked before, eight of them parts of the main quest. A quest that several journal entries share starts with the person who gives it.
- A quest with several ways in follows the one open to you. The East Empire Company works on Falco's side to the end, an Imperial Cult errand you gave up no longer blocks the next, and Edwinna Elbert sends you to Nchuleftingth without the main quest. Four Corners names Tholer Saryoni if you are not a Diviner of the Temple.
- A quest waiting for the Threads of the Webspinner or the Oracle says what to bring and whom to ask, not the name of a journal record.
- Quests wait for everything the game asks for: items, deaths, ranks and earlier quests. The last act of the main quest no longer appears on the first day.
- All chapters of the main quest are listed under Main Quest, before and after you start them.
- *Delivery for Bivale Teneran* no longer waits for *The Death of Ralen Hlaalo* and Larrius Varro's story, nor *Pilgrimage to Maar Gan* for *Compassion*.
- Quests ruled out by your Great House or an earlier choice are listed as locked. Turn off *Show excluded quests* to hide them, as in 2.1.1.

### Settings

- *Recover Isobel's hand-in* (off by default) repairs a Rite of the Wolf Giver that is stuck at stage 70. It can take one bunch of ripe berries from you and write the missing journal entry, so keep a copy of your save.

### Tamriel Rebuilt

- The mainland guidance is built anew with the same rules and goes through the same check. More than 1,700 steps and starts that the game would refuse, or that led nowhere, are corrected.
- More than 40 mainland quests that could never start, because they waited for themselves, are offered again. Among them are the errands of Alvynu Llervas and Chavana Emalur.
- Russian game: quest titles and choices no longer show the link marks of the translation, as in "@Хвалдур".
- Not every mainland quest is reviewed by hand yet. If one sends you the wrong way, please [report it](https://github.com/volcmen/openmw-mods/issues/new/choose).

Thanks to [@TedMosly](https://github.com/volcmen/openmw-mods/pull/7) for the reports and most of the work.

### Updating from an earlier version

Back up your save and profile. Replace the old **Wayfinder** folder with a clean copy from one archive and enable `wayfinder.omwscripts` once.

[English guide](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.2/wayfinder/README.md) · [Инструкция на русском](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.2/wayfinder/README.ru.md) · [Guida in italiano](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.2/wayfinder/mod/LEGGIMI_IT.md) · [Report a problem](https://github.com/volcmen/openmw-mods/issues/new/choose)

## [2.1.1] - 2026-12-18

**Wayfinder 2.1.1 · Quest fixes from Tribunal and Bloodmoon**

A bug-fix release. Your settings and saves carry over unchanged.

### Choose one download

| Edition | Use with | Quest guidance |
| --- | --- | --- |
| [Base](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.1/wayfinder-2.1.1.zip) | Morrowind, Tribunal and Bloodmoon | English, Русский, Deutsch, Français, Italiano |
| [TR](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.1/wayfinder-2.1.1-TR.zip) | Base game and expansions with Tamriel_Data 26.08 and Tamriel Rebuilt 26.11.19 | English, Русский |
| [TR-Factions](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.1/wayfinder-2.1.1-TR-Factions.zip) | Same as TR with `TR_Factions.esp` enabled | English, Русский |

### Quest steps

- The Skaal Test of Loyalty lists every stone you still need. The Ritual of the Sun offers the ice wall only once you hold the Flaming Eye, and the Ritual of Earth points at the three stalagmites with the order to strike them.
- Escorts lead to their destination. A target or item carrier who has died is found at the body, and a carrier who is not where the data expects is looked for elsewhere.
- Steps that need an earlier stage, a higher disposition or a wait now say so. Each step is shown once, and of two equal steps the one you can do now is kept.
- Route steps use the names from your game instead of record ids, in every language. Routes skip travel services whose operator is missing and house doors that are not built yet.
- The Factor's Estate and Blood Ties appear in the journal.

### Quest starts

- Faction quests stay locked until you join, and rank quests until you reach the rank they ask for. Quests of rival Great Houses are hidden, unless you joined both houses.
- Expelled members see their faction's quests as locked until they are reinstated.
- Quests that need another quest first now wait for it, including the werewolf dreams, the Thirsk mead hall follow-ups and the East Empire Company on Carnius' side.
- Corprus Stalker, Dagon Fel and the Dark Brotherhood contact are available to every player, as in the game.

Thanks to [@TedMosly](https://github.com/volcmen/openmw-mods/pull/5) for finding and fixing most of these while playing.

### Updating from an earlier version

Back up your save and profile. Replace the old **Wayfinder** folder with a clean copy from one archive and enable `wayfinder.omwscripts` once.

[English guide](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.1/wayfinder/README.md) · [Инструкция на русском](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.1/wayfinder/README.ru.md) · [Guida in italiano](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.1/wayfinder/mod/LEGGIMI_IT.md) · [Report a problem](https://github.com/volcmen/openmw-mods/issues/new/choose)

## [2.1.0] - 2026-12-13

**Wayfinder 2.1.0 · Five interface languages in every edition**

Press **K** to open your journal or **N** to see what’s nearby. Leave both language settings on **Auto** to follow the game. You can change the interface language separately under **Options → Scripts → Wayfinder**.

### Choose one download

All five interface languages are included in every ZIP. The table shows which languages are available for quest guidance.

| Edition | Use with | Quest guidance |
| --- | --- | --- |
| [Base](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.0/wayfinder-2.1.0.zip) | Morrowind, Tribunal and Bloodmoon | English, Русский, Deutsch, Français, Italiano |
| [TR](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.0/wayfinder-2.1.0-TR.zip) | Base game and expansions with Tamriel_Data 26.08 and Tamriel Rebuilt 26.11.19 | English, Русский |
| [TR-Factions](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.1.0/wayfinder-2.1.0-TR-Factions.zip) | Same as TR with `TR_Factions.esp` enabled | English, Русский |

### What changed

- German and French use the localized game files for quest hints, dialogue choices, place names and routes. Search accepts `Caius Cosades` for `Caïus Cosadès` and `ss` for `ß`.
- Italian translates the interface and quest guidance over English data, using names and topics from your game where possible. Some dialogue choices and interior names remain in English.
- Markers follow moving characters more closely. Routes skip missing or disabled doors and avoid unreachable interior waypoints when OpenMW can detect them.
- The journal explains when another quest blocks a step. Discovery respects more quest conditions, including your choice at Raven Rock.
- Quest data now shares common rules across languages, reducing the number of files installed.

Thanks to [@TedMosly](https://github.com/volcmen/openmw-mods/pull/1) for the Italian translation and improvements to quest tracking and navigation.

### Updating from an earlier version

Back up your save and profile. Replace the old **Wayfinder** folder with a clean copy from one archive and enable `wayfinder.omwscripts` once. Keep your existing game and expansion files. Restart OpenMW after changing the game data language.

[English guide](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.0/wayfinder/README.md) · [Инструкция на русском](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.0/wayfinder/README.ru.md) · [Guida in italiano](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.1.0/wayfinder/mod/LEGGIMI_IT.md) · [Report a problem](https://github.com/volcmen/openmw-mods/issues/new/choose)

## [2.0.0] - 2026-12-12

**Wayfinder 2.0.0 · From Balmora to the mainland**

Find errands in town with **N**, follow the compass to the right door, and open **K** to see where the journey goes next. Click **Route** to fold a long itinerary down to a single stop.

[Gameplay tour · 48 seconds](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.0.0/Wayfinder-2.0.0.mp4) · [Русские субтитры](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.0.0/Wayfinder-2.0.0.ru.srt) · [Gallery · 15 PNGs](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.0.0/Wayfinder-15-Lossless.zip)

### What's new

- A redesigned journal with a clearer selection, current objective, keyboard focus and a one-click search reset. Compact filters fit narrower windows.
- Compass bearings and waypoints now sit on separate rows. Distance stays beside the marker or moves to the caption when world markers are hidden.
- Four guidance profiles. Try **Explorer** for local counts without revealing quest names. Select **Custom** to return to your settings.
- Optional Tamriel Rebuilt routes and discovery in English and Russian, with a separate edition for TR_Factions. Russian search treats е and ё alike.
- Named quests beyond the route index can appear under **Journal only** after you start them. These entries have no navigation.

### Which file do I need?

Install **one** archive for Morrowind with Tribunal and Bloodmoon. Both languages are included.

- [**Base**](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.0.0/wayfinder-2.0.0.zip) for the original game and expansions.
- [**TR**](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.0.0/wayfinder-2.0.0-TR.zip) for Tamriel_Data 26.08 and Tamriel Rebuilt 26.11.19.
- [**TR-Factions**](https://github.com/volcmen/openmw-mods/releases/download/wayfinder-v2.0.0/wayfinder-2.0.0-TR-Factions.zip) for the same setup with TR_Factions.esp enabled.

Base indexes 495 entries. Both mainland editions index 1,523 each. Some quests are mutually exclusive.

Back up your save, replace the previous Wayfinder folder and enable `wayfinder.omwscripts` once. Install mainland dependencies and translations separately. See the [English guide](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.0.0/wayfinder/README.md) or [инструкция на русском](https://github.com/volcmen/openmw-mods/blob/wayfinder-v2.0.0/wayfinder/README.ru.md).

### Known limits

A listed quest may still need a rank, a dialogue choice or a timed event. Some stages have journal guidance only. The tests cover selected in-game states and automated route checks. Full playthroughs of every branch remain unverified.

If a marker sends you to the wrong place, please include your location, quest name, last journal entry, language and edition in the [issue](https://github.com/volcmen/openmw-mods/issues).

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
