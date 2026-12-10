<div align="center">

# OpenMW Mods

Lua mods for [OpenMW](https://openmw.org) — the open-source engine for *The Elder Scrolls III: Morrowind*.

**English** · [Русский](README.ru.md)

[![CI](https://github.com/volcmen/openmw-mods/actions/workflows/ci.yml/badge.svg)](https://github.com/volcmen/openmw-mods/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![OpenMW 0.51](https://img.shields.io/badge/OpenMW-0.51-c9a85c.svg)](https://openmw.org)

</div>

## Mods

| Mod | What it does | Version | Download |
| --- | --- | --- | --- |
| [**Wayfinder**](wayfinder/) | Compass, quest markers, routes through doors and travel, and a list of every quest you haven't started yet — by town and region. English & Russian. | 1.0.0 | [Releases](https://github.com/volcmen/openmw-mods/releases?q=wayfinder) |

<p align="center">
  <a href="wayfinder/"><img src="wayfinder/docs/media/hero_hud.webp" alt="Wayfinder: compass, quest marker and path in Balmora" width="820"></a>
</p>

## Installing a mod

Every mod is a plain OpenMW data directory. Download the zip from the mod's release, unpack it anywhere, then either

- **Launcher:** *Data Directories* → add the unpacked folder → *Content Files* → tick the mod's `.omwscripts`, or
- **openmw.cfg:** add two lines (path and file name are in each mod's README):

  ```ini
  data="/path/to/Wayfinder"
  content=wayfinder.omwscripts
  ```

## Repository layout

```
<mod>/
  mod/          what players install (the OpenMW data directory)
  tools/        offline generators, if the mod builds data from the game files
  tests/        LuaJIT tests for the pure-Lua logic
  docs/         screenshots, design notes
  README.md  README.ru.md  CHANGELOG.md
tools/          shared scripts: package.sh (release zip), changelog.sh
```

Releases are tagged per mod — `wayfinder-v1.0.0` — and built by [GitHub Actions](.github/workflows/release.yml).

## Notes

- Code: [MIT](LICENSE). Bug reports and pull requests are welcome — please open an [issue](https://github.com/volcmen/openmw-mods/issues) first for larger changes.
- Mods are developed with AI coding assistance (Claude) and tested in-engine by the author.
- *The Elder Scrolls* and *Morrowind* are trademarks of ZeniMax Media Inc. This project is not affiliated with or endorsed by
  Bethesda Softworks or ZeniMax. No game assets are included; mods that need game data generate it from **your** game files or
  ship only short derived references (record ids, names, coordinates).
