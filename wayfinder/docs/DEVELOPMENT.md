# Development

Wayfinder has two halves:

- **`tools/`** — Python generators that read the game's ESM files (the load order in your `openmw.cfg`) and write the Lua data
  modules in `mod/scripts/wayfinder/data/<locale>/`. Raw extracts go to `build/` (git-ignored; never commit game data).
- **`mod/`** — the OpenMW data directory players install: `wayfinder.omwscripts`, scripts, textures, l10n.
  The settings page uses OpenMW localization. The HUD, journal and spells read the same YAML
  files by language code through `catalog.lua`. LuaJIT tests provide a reader for the flat catalog
  format in `tests/openmw/markup.lua`. OpenMW uses its built-in YAML parser.

The interface between them is [`DATA_CONTRACT.md`](DATA_CONTRACT.md) — change it first when the data shape changes.

## Requirements

- [uv](https://docs.astral.sh/uv/) (Python dependencies are declared inline in each script)
- LuaJIT 2.1
- The game files, set up in `openmw.cfg` (`data=` / `content=` lines). Every localisation found in the load order is built.

## Rebuild the data

```sh
tools/build_all.sh              # all locales, reusing build/raw_<locale>
tools/build_all.sh --extract    # re-read the game files first (~40 s)
tools/build_all.sh --only ru    # one locale (English is always extracted as the reference)
tools/build_all.sh --cfg FILE   # another openmw.cfg
```

The script extracts, builds quests, validates, builds the world graph, places and quest starts, loads every module with LuaJIT
and runs the test suites per locale. Reports land in `build/reports/<locale>/`.

The quest generator assigns groups to 32 packs per edition. Shared rules live in `data/rules/`.
Rebuild one locale at a time with `--only` or use the sequential build above. Commit the updated
index, localized packs and shared rules together. Run `luajit tools/check_quests.lua` to verify
all native editions after a partial rebuild.

Hand-written corrections live in `overrides/` (YAML): `quests.yaml` and `quests.d/` for objectives, `world.yaml` for the route
graph, `hints_<locale>.yaml` for custom text and `locale_manual_<locale>.yaml` for exceptional mappings.

To rebuild German and French together, pass an **extraction-only** config to `tools/build_all.sh --extract --cfg FILE`.
List the English, German and French `Data Files` directories on separate `data=` lines, followed by one `content=`
line each for Morrowind.esm, Tribunal.esm and Bloodmoon.esm in that order. The extractor groups the files by
language. A playing profile should enable just one translation. The Base build does not require Tamriel Rebuilt.
Review each locale report for missing translations and ambiguous choices before committing the generated Lua.

To build data for a load order with quest mods, point `--cfg` at that `openmw.cfg`. Quests from mods get automatic objectives
only; expect rough edges.

## Tests

From the repository root, run `./tools/check.sh` and
`./tools/prepare-release.sh wayfinder-v0.0.0 --smoke`.
See the [contribution guide](../../CONTRIBUTING.md) for prerequisites and language coverage.
CI runs on pushes to main and pull requests. PRs limited to top-level Markdown and issue
forms take a fast path through the same required job.

### What checks the guidance

The generator, its validator and the resolver share one reading of the ESM files. A condition that this reading loses is missing
from all of them, so they agree with each other and are wrong together. These suites look from outside:

- `tests/test_playthrough.lua` plays every quest the way its steps say, in every native edition. The referee is
  `tests/fixtures/game_facts*.txt`: conditions, effects and competing lines of each dialogue INFO and script that writes the
  journal, taken before any objective is built. A step the game refuses, a start that can never open, a start kept locked although
  another line lets the player in, a dead end and a kill of somebody already dead are findings. Repair the finding, or list it in
  the test with the reason; an entry that no longer matches fails too. Read the INFO or script before writing a reason: "another
  quest has begun by then" once hid a missing step of the main quest.
- `tests/test_questlog.lua` opens the real quest window on every quest, before it starts and at each journal entry, and reads the
  page. `tests/window.lua` stands in for OpenMW's UI. Give a test the groups of a real `State`: a hand-written table with a field
  the runtime does not have proves nothing.
- `tests/test_hud.lua` draws the real HUD through a pinhole camera: where the marker, the side arrow and the lever's mark stand.
- `tests/test_shown_hints.lua` reads every hint and start text for record ids and placeholders.
- `tests/test_generator_rules.py` and `tests/test_step_rules.lua` hold one small case for each rule of the generator and the
  resolver that once lost a condition.

`uv run tools/game_facts.py` writes the facts from `build/raw_<locale>`. Run it after a change to `tools/mwscript.py` or
`tools/qtriggers.py` and read the diff: every changed line is a condition of the game that is now read differently.

### Where a correction belongs

1. The game has the condition and the data does not: `tools/`. One rule repairs every quest and edition, and the playthrough shows
   the others that had the same defect.
2. The game files do not say it, or the generated text misleads: `overrides/`, with `why:` naming the INFO, script or source.
3. A counter, a wait or a state only the running game knows: `data/objective_fixes.lua`, `data/start_fixes.lua` or `logic/`. A key in
   `objective_fixes.lua` is a hash of the generated rule and is lost when that rule changes.

Rebuild all editions after a change to `tools/` or `overrides/` and commit the data with it. Two runs must give the same files.

## In-engine smoke runs

`testcfg/run.sh` starts OpenMW with a separate config and user-data dir (it never touches your own config or saves).
`testcfg/capture.sh` runs a scripted scenario on a private Xwayland display and saves screenshots. The configs themselves
(`testcfg/openmw.cfg`, `testcfg/cfg_<locale>/openmw.cfg`) hold local paths and are not committed — create them with your own `data=` lines plus
`data=".../wayfinder/mod"`, `data=".../wayfinder/testcfg/data"` and `content=wayfinder_test.omwscripts`.

### Automated OpenMW checks

From `wayfinder/`, run the following with OpenMW and each edition's local config installed.

```sh
uv run tools/e2e.py de fr
uv run tools/e2e.py --scenario journey fr
uv run tools/e2e.py --mod /path/to/unpacked/Wayfinder
```

The default matrix runs German, French, English and Russian. Each edition needs
`openmw.cfg` and `settings.cfg` in its config directory above. Use absolute game data paths,
the edition's encoding and the three masters. Set the resolution to 1280×720 for the layout tests.
The runner replaces Wayfinder paths in a private copy, loads a temporary scenario driver and
keeps the config, saves, storage and logs under the printed `build/openmw-*/` directory.
It needs an offscreen SDL video driver and a working OpenGL implementation.

- `s` checks localized spells, journal controls, quick actions and deferred opening.
- `journey` seeds journal stages, adds the package for Caius and Fargoth's ring, tests search and language switching,
  then teleports to quest interiors in Balmora, Fort Frostmoth and Mournhold to check route updates.
- `g` tests journal geometry, filtering and scrolling after adding 150 journal entries.

A failed assertion, script error, wrong language, incomplete scenario or abnormal exit fails the run.
For manual clicks, use `scripts.wayfinder.dbg_seed` with `testcfg/run.sh` and restore
`return nil` in `testcfg/data/scripts/wayfinder/debug_on.lua` afterwards.

## Release

Update the Wayfinder changelog and both root README tables, commit the changes to
`main` and verify CI. Before tagging, run the following from the repository root
with the intended stable version in place of the example.

```sh
tag=wayfinder-v2.1.0
./tools/prepare-release.sh "$tag"
```

Inspect the ZIP, release notes and SHA256SUMS.txt in `dist/$tag/`. The script
refuses to overwrite an existing bundle. Release tags are protected against
changes and deletion. Once the commit and version are final, the owner can run

```sh
git tag "$tag" && git push origin "refs/tags/$tag"
```

GitHub Actions checks that the tagged commit belongs to main, tests that commit
and publishes the verified base ZIP with its checksum and changelog notes.
Add any separately tested TR editions and media to the release, updating the
checksum list to cover the additional archives. Upload the corresponding files
to Nexus Mods separately and verify the public downloads on both sites.
