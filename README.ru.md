<div align="center">

# OpenMW Mods

Lua-моды для [OpenMW](https://openmw.org) — открытого движка *The Elder Scrolls III: Morrowind*.

[English](README.md) · **Русский**

[![CI](https://github.com/volcmen/openmw-mods/actions/workflows/ci.yml/badge.svg)](https://github.com/volcmen/openmw-mods/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![OpenMW 0.51](https://img.shields.io/badge/OpenMW-0.51-c9a85c.svg)](https://openmw.org)

</div>

## Моды

| Мод | Что делает | Версия | Скачать |
| --- | --- | --- | --- |
| [**Wayfinder**](wayfinder/README.ru.md) | Компас, маркеры заданий, маршруты через двери и транспорт, список всех ещё не начатых заданий по городам и регионам. Русский и английский. | 1.1.0 | [Релизы](https://github.com/volcmen/openmw-mods/releases?q=wayfinder) |

<p align="center">
  <a href="wayfinder/README.ru.md"><img src="wayfinder/docs/media/hero_hud.webp" alt="Wayfinder: компас, маркер и путь в Балморе" width="820"></a>
</p>

## Установка

Каждый мод — обычная папка данных OpenMW. Скачай zip из релиза мода, распакуй куда угодно, затем

- **Лаунчер:** *Каталоги данных* → добавить распакованную папку → *Файлы данных* → отметить `.omwscripts` мода, или
- **openmw.cfg:** добавить две строки (путь и имя файла — в README мода):

  ```ini
  data="/путь/к/Wayfinder"
  content=wayfinder.omwscripts
  ```

## Устройство репозитория

```
<мод>/
  mod/          то, что ставит игрок (папка данных OpenMW)
  tools/        офлайн-генераторы, если мод строит данные из файлов игры
  tests/        тесты чистой Lua-логики (LuaJIT)
  docs/         скриншоты, заметки по устройству
  README.md  README.ru.md  CHANGELOG.md
tools/          общие скрипты: package.sh (zip релиза), changelog.sh
```

Релизы помечаются тегом мода — `wayfinder-v1.0.0` — и собираются [GitHub Actions](.github/workflows/release.yml).

## Примечания

- Код: [MIT](LICENSE). Сообщения об ошибках и pull request'ы приветствуются; для крупных изменений сначала открой [issue](https://github.com/volcmen/openmw-mods/issues).
- Моды пишутся с помощью ИИ-ассистента (Claude) и проверяются автором в игре.
- *The Elder Scrolls* и *Morrowind* — товарные знаки ZeniMax Media Inc. Проект не связан с Bethesda Softworks и ZeniMax и не
  одобрен ими. Игровые ресурсы не включены: моды, которым нужны данные игры, строят их из **твоих** файлов игры или содержат
  только короткие производные ссылки (id записей, имена, координаты).
