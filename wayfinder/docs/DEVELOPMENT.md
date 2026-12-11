# Development

Wayfinder has two halves:

- **`tools/`** — Python generators that read the game's ESM files (the load order in your `openmw.cfg`) and write the Lua data
  modules in `mod/scripts/wayfinder/data/<locale>/`. Raw extracts go to `build/` (git-ignored; never commit game data).
- **`mod/`** — the OpenMW data directory players install: `wayfinder.omwscripts`, scripts, textures, l10n.
  `scripts/wayfinder/logic/` is pure Lua 5.1 with no `openmw.*` requires, so it runs under LuaJIT in the tests.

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

Hand-written corrections live in `overrides/` (YAML): `quests.yaml` and `quests.d/` for objectives, `world.yaml` for the route
graph, `hints_ru.yaml` / `locale_manual.yaml` for translation pairs.

To build data for a load order with quest mods, point `--cfg` at that `openmw.cfg`. Quests from mods get automatic objectives
only; expect rough edges.

## Tests

```sh
for t in tests/test_*.lua; do WF_LOCALE=en luajit "$t"; done
for t in tests/test_*.lua; do WF_LOCALE=ru luajit "$t"; done
luajit tools/check_quests.lua
```

CI runs the same on every push.

## In-engine smoke runs

`testcfg/run.sh` starts OpenMW with a separate config and user-data dir (it never touches your own config or saves).
`testcfg/capture.sh` runs a scripted scenario on a private Xwayland display and saves screenshots. The configs themselves
(`testcfg/openmw.cfg`, `testcfg/cfg_ru/`) hold local paths and are not committed — create them with your own `data=` lines plus
`data=".../wayfinder/mod"`, `data=".../wayfinder/testcfg/data"` and `content=wayfinder_test.omwscripts`.

For non-keyboard tests, use a fresh test profile and set `testcfg/data/scripts/wayfinder/debug_on.lua` to
`return require('scripts.wayfinder.dbg_s')`. Run `sh testcfg/run.sh 30` and check the log for `scenario S complete`,
no `FAIL:` lines and no script errors. For manual clicks, use `scripts.wayfinder.dbg_seed` instead to start two quests.
Restore `return nil` after testing.

## Release

From the repository root:

```sh
# 1. bump the version in wayfinder/CHANGELOG.md (and the root README table)
git tag wayfinder-v1.0.1 && git push origin wayfinder-v1.0.1
```

GitHub Actions builds `wayfinder-1.0.1.zip` with `tools/package.sh` and publishes a release with the CHANGELOG section as notes.
Upload the same zip to Nexus Mods.
