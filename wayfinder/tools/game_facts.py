"""Write what the game itself checks before it moves a quest: tests/fixtures/game_facts*.txt.

The quest data and its validators share one reading of the ESM files, so a condition that reading loses is
missing from both. These facts are the second opinion: conditions, effects and earlier lines of every dialogue
INFO and script that writes a journal index, straight from the trigger extraction, before any objective is
built. tests/playthrough.lua plays every quest against them. Ids and numbers only, never text of the game.

Usage: uv run tools/game_facts.py  -- needs build/raw_<locale>; takes a few seconds
Format (tab separated, lists joined with "|"; a localized file holds only the rows that differ from English):
  Q <quest id> <indices that finish it>
  L <number> <line id> <speakers or hosts, * = many> <conditions> <effects> <earlier lines that may answer>
  T <quest id> <index> <line> <lines that offer the choice> <conditions inside the script>
Conditions: j journal, d deaths, i item, f faction rank, g global, s player, p disposition, ? anything the
test cannot judge.
"""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path
from typing import TYPE_CHECKING, Any

from console import report

if TYPE_CHECKING:
    from qtriggers import Info

Record = dict[str, Any]
ROOT = Path(__file__).resolve().parent.parent
FIXTURES = ROOT / "tests" / "fixtures"
LOCALES = ("en", "de", "fr", "ru")
KINDS = {"journal": "j", "dead": "d", "item": "i"}
MAX_SPEAKERS = 12
JOINS = ("pcjoinfaction", "pcraiserank")
ITEM_ARGS = 2
HIGH_DISPOSITION = 50  # lower ones are met by being polite, no step has to mention them


def fixture(locale: str) -> Path:
    """Locate the facts of one edition; English is the reference, the others hold the lines that differ."""
    return FIXTURES / ("game_facts.txt" if locale == "en" else f"game_facts_{locale}.txt")


def condition(c: Record) -> str | None:
    """Write one parsed condition in the short form of the fixture."""
    kind, value, name = c["k"], c.get("val"), str(c.get("name") or "").lower()
    if kind == "function" and c.get("fn") == "Choice":
        return None
    if value is None or isinstance(value, bool):
        return f"?:{kind}"
    if kind in KINDS and name:
        return f"{KINDS[kind]}:{name}{c['op']}{value:g}"
    if kind == "global":
        return f"g:{name}{c['op']}{value:g}"
    if kind == "function":
        return f"s:{c['fn']}{c['op']}{value:g}"
    return f"?:{kind}"


def conditions(conds: list[Record], spec: Record | None = None) -> str:
    """Join the conditions of a line, its faction filter included, without repeats."""
    out = [x for x in map(condition, conds) if x is not None]
    if spec is not None and spec["pc_faction"]:
        out.append(f"f:{spec['pc_faction']}>={max(0, spec['pc_rank'])}")
    if spec is not None and spec["disp"] >= HIGH_DISPOSITION:
        out.append(f"p:disposition>={spec['disp']}")
    return "|".join(dict.fromkeys(out))


class Facts:
    """Collect the lines behind every journal write of the active edition."""

    def __init__(self) -> None:
        """Reuse the generator's trigger extraction and nothing after it."""
        import build_quests  # noqa: PLC0415 -- reads WF_LOCALE when imported

        self.bq = build_quests
        self.builder = build_quests.QuestBuilder()
        self.builder.collect()
        self.lines: dict[str, tuple[str, ...]] = {}
        self.rivals: dict[str, list[str]] = {}

    def effects(self, info: Info) -> str:
        """List what a line always does: J journal index, + and - items, F faction joined."""
        if not info.sc:
            return ""
        calls = self.bq.mwscript.journal_calls(info.sc)
        out = [f"J:{q}={n}" for q, n, _v, e in calls if n is not None and n > 0 and not e.guards]
        for e in info.sc.events:
            args = [str(a).lower() for a in e.args]
            if e.guards or not args:
                continue
            count = args[1] if len(args) >= ITEM_ARGS and args[1].isdigit() else "1"
            if e.cmd in ("additem", "removeitem") and e.ref == "player":
                out.append(f"{'+' if e.cmd == 'additem' else '-'}:{args[0]}={count}")
            elif e.cmd in JOINS:
                out.append(f"F:{args[0]}=0")
        return "|".join(dict.fromkeys(out))

    def earlier(self, info: Info) -> list[Info]:
        """Lines the engine tries first and may pick instead (dialogue stops at the first match)."""
        out = []
        choice = self.offers_choice(info)
        for e in self.builder.by_topic[info.gkey]:
            if e.order >= info.order:
                break
            if not self.bq.spec_covers(e.spec, info.spec) or (choice and not self.offers_choice(e)):
                continue
            if all(
                (c["k"] in KINDS and c["val"] is not None) or self.bq.implied(c, info.conds, {})
                for c in e.conds
            ):
                out.append(e)
        return out

    @staticmethod
    def offers_choice(info: Info) -> bool:
        """Tell an answer to a choice from a line of its own."""
        return any(c["k"] == "function" and c["fn"] == "Choice" for c in info.conds)

    @staticmethod
    def speakers(ids: list[str]) -> str:
        """Join speaker ids; a line half the island can say matches anybody."""
        ids = sorted(set(ids))
        return "*" if len(ids) > MAX_SPEAKERS else "|".join(ids)

    def line(self, info: Info, *, rivals: bool = True) -> str:
        """Store a dialogue line, with the earlier lines that compete with it unless it is one of them."""
        key = f"info:{info.id}"
        if key not in self.lines:
            who = self.bq.resolve_speaker(self.builder.ctx, info.spec)[0] or []
            self.lines[key] = (self.speakers(who), conditions(info.conds, info.spec), self.effects(info))
        if rivals and key not in self.rivals:
            self.rivals[key] = [self.line(e, rivals=False) for e in self.earlier(info)]
        return key

    def script(self, t: Record) -> str:
        """Store the guards of one journal write in a script; a script may hold several."""
        row = (self.speakers(t["hosts"]), conditions(t["conds"]), "")
        key, n = str(t["id"]), 1
        while self.lines.setdefault(key, row) != row:
            n += 1
            key = f"{t['id']}#{n}"
        return key

    def build(self, numbers: dict[str, int]) -> list[str]:
        """Render the edition; `numbers` is shared so that the same line has the same number everywhere."""
        quests = self.builder.ctx.quests
        triggers = []
        for t in self.builder.trig:
            if t["quest"] not in quests or not isinstance(t["n"], int):
                continue
            dialogue = t["kind"] == "dialogue"
            parents = [self.line(p) for p in t["parents"]] if dialogue else []
            key = self.line(t["info"]) if dialogue else self.script(t)
            triggers.append(
                (t["quest"], t["n"], key, parents, conditions(t["guard_conds"]) if dialogue else "")
            )
        for key in sorted(self.lines):
            numbers.setdefault(key, len(numbers) + 1)

        def refs(keys: list[str]) -> str:
            return "|".join(str(numbers[k]) for k in keys)

        rows = [
            f"Q\t{q}\t{'|'.join(str(n) for n, s in sorted(v['stages'].items()) if s['finished'])}"
            for q, v in sorted(quests.items())
        ]
        rows += [
            "\t".join(("L", str(numbers[k]), k, *self.lines[k], refs(self.rivals.get(k, []))))
            for k in sorted(self.lines, key=numbers.__getitem__)
        ]
        rows += [
            f"T\t{q}\t{n}\t{numbers[key]}\t{refs(parents)}\t{extra}"
            for q, n, key, parents, extra in sorted(triggers, key=lambda t: (t[0], t[1], numbers[t[2]]))
        ]
        return list(dict.fromkeys(rows))


def read_numbers(rows: list[str]) -> dict[str, int]:
    """Recover the line numbers of the reference edition."""
    return {f[2]: int(f[1]) for f in (r.split("\t") for r in rows) if f[0] == "L"}


def write_one(locale: str) -> None:
    """Write one edition: English in full, any other as the rows to drop (-) and to add."""
    reference = [] if locale == "en" else fixture("en").read_text(encoding="utf-8").splitlines()
    rows = Facts().build(read_numbers(reference))
    if reference:
        old, new = set(reference), set(rows)
        rows = [f"-{r}" for r in reference if r not in new] + [r for r in rows if r not in old]
    fixture(locale).write_text("\n".join(rows) + "\n", encoding="utf-8")


def main() -> None:
    """Write the facts of every edition that has an extract; WF_LOCALE limits it to one."""
    if one := os.environ.get("WF_LOCALE", ""):
        write_one(one)
        return
    present = [x for x in LOCALES if (ROOT / "build" / f"raw_{x}").exists()]
    if "en" not in present:
        message = "The English extract is the reference: build/raw_en is missing"
        raise SystemExit(message)

    def start(locale: str) -> subprocess.Popen[bytes]:
        return subprocess.Popen(  # noqa: S603 -- this file, run again for one edition
            [sys.executable, __file__], env=dict(os.environ, WF_LOCALE=locale), stdout=subprocess.DEVNULL
        )

    if start("en").wait():
        raise SystemExit(1)
    jobs = [start(x) for x in present[1:]]
    codes = [job.wait() for job in jobs]
    if any(codes):
        raise SystemExit(1)
    for x in present:
        rows = fixture(x).read_text(encoding="utf-8").splitlines()
        report(f"{fixture(x).relative_to(ROOT)}: {len(rows)} rows")


if __name__ == "__main__":
    main()
