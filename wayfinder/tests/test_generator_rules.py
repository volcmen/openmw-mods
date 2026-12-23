"""Rules of the quest generator that once lost a condition of the game, each on the smallest case."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from typing import Any
from unittest import mock

from hamcrest import (
    assert_that,
    contains_exactly,
    empty,
    equal_to,
    has_entries,
    has_key,
    has_length,
    is_,
    is_not,
    none,
)

# the tools import each other by bare name, as when they are run as scripts
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import build_places
import build_quests as bq
import build_world
import game_facts
import hints
import mwscript
import qmodel
import qtriggers

Record = dict[str, Any]
ANYBODY = qtriggers.speaker_spec(
    dict.fromkeys(("actor", "race", "class", "faction", "cell", "pc_faction")) | {"conditions": []}
)


class Line(SimpleNamespace):
    """A dialogue line; the generator caches by line, so it needs a hash."""

    __hash__ = object.__hash__


def cond(kind: str, name: str, op: str, val: int, **more: object) -> Record:
    """Write a parsed condition."""
    return {"k": kind, "name": name, "op": op, "val": val, **more}


def choice(number: int) -> Record:
    """Write the condition of a line that answers a choice."""
    return cond("function", "", "==", number, fn="Choice")


def journal(quest: str, value: int, op: str = ">=") -> Record:
    """Write a journal requirement."""
    return {"type": "journal", "id": quest, "op": op, "value": value}


def owned(kind: str, record: str, count: int = 1) -> Record:
    """Write an item or death requirement."""
    return {"type": kind, "id": record, "count": count}


def line(order: int, *conds: Record, actor: str | None = "giver", **more: object) -> Any:  # noqa: ANN401
    """Write a dialogue line of one topic; the engine tries them by `order`."""
    base: Record = dict.fromkeys(("gkey", "type", "topic"), "topic")
    base |= {"id": f"line{order}", "text": f"text {order}"}
    base |= {"choices": [], "sc": None, "d": {"source": "Morrowind.esm"}}
    spec = dict(ANYBODY, actor=actor)
    return Line(**(base | {"order": order, "conds": list(conds), "spec": spec} | more))


def context(*lines: Any, **more: object) -> Any:  # noqa: ANN401
    """Offer the parts of the generator's context that the rules read."""
    base: Record = {"by_topic": {"topic": list(lines)}, "leads": {}, "qgroup": {"quest": "quest"}}
    return SimpleNamespace(**(base | more))


class Scripts(unittest.TestCase):
    """What a script asks for before it writes the journal."""

    @staticmethod
    def guards(text: str) -> list[tuple[str, str, bool]]:
        """List the conditions of the only journal write."""
        (event,) = mwscript.parse_script(text).journal_events()
        return [(g["k"], g["op"], bool(g.get("left"))) for g in event.guards]

    def test_early_return_is_a_condition(self) -> None:
        """`if ( GetJournalIndex X < 80 ) return endif` guards everything after it."""
        text = """begin s
if ( GetJournalIndex bm_first < 80 )
  return
endif
if ( OnDeath == 1 )
  Journal bm_second 10
endif
end"""
        assert_that(self.guards(text), equal_to([("journal", ">=", True), ("ondeath", "==", False)]))

    def test_early_return_ends_with_its_block(self) -> None:
        """A return inside one branch says nothing about the code after that branch."""
        text = """begin s
if ( OnActivate == 1 )
  if ( GetJournalIndex a < 5 )
    return
  endif
  set done to 1
endif
Journal b 10
end"""
        assert_that(self.guards(text), empty())

    def test_own_variables_are_no_condition(self) -> None:
        """A script's own flag or an open menu is not something the player can bring about."""
        text = """begin s
if ( MenuMode == 1 )
  return
endif
if ( doOnce == 1 )
  return
endif
Journal b 10
end"""
        assert_that(self.guards(text), empty())

    def test_what_a_return_leaves_is_not_the_task(self) -> None:
        """An item asked for by an early return is a requirement, not "get the item"."""
        gone = cond("item", "key", ">=", 1, left=True)
        event = cond("ondeath", "", ">=", 1)
        kept = [c for c in (gone, event) if not c.get("left") or c["k"] in mwscript.EVENTS]
        assert_that([a for _, a, _ in bq._guard_actions(kept, ["host"])], equal_to(["kill"]))  # noqa: SLF001


class Counts(unittest.TestCase):
    """Reading `Item X < 1` and `Dead X > 0`."""

    def test_limits(self) -> None:
        """A comparison asks for at least, or for fewer than, a number."""
        cases = {
            (">=", 1): (1, None),
            (">", 0): (1, None),
            ("==", 0): (None, 1),
            ("<", 1): (None, 1),
            ("<=", 2): (None, 3),
            (">=", 0): (None, None),
        }
        for (op, val), (least, below) in cases.items():
            c = cond("item", "x", op, val)
            assert_that(
                (qtriggers.min_count(c), qtriggers.max_count(c)), equal_to((least, below)), f"{op} {val}"
            )


class Silence(unittest.TestCase):
    """Lines that are over once the player has an item or somebody is dead."""

    def test_no_such_item_yet(self) -> None:
        """`Item X < 1` ends the step as soon as X is in the pack; gold and the speaker's death do not."""
        conds = [
            cond("item", "ring", "<", 1),
            cond("dead", "giver", "==", 0),
            cond("item", "gold_001", "<", 100),
        ]
        assert_that(bq.absences(conds, [], ["giver"]), equal_to([owned("item", "ring")]))

    def test_another_line_answers_first(self) -> None:
        """The line above wins when one more item is all it asks for."""
        above, target = line(1, cond("item", "ring", ">=", 1)), line(2)
        held, missing = bq.interruptions(context(above, target), target, "quest")
        assert_that(held, equal_to([owned("item", "ring")]))
        assert_that(missing, empty())

    def test_the_line_below_waits(self) -> None:
        """The reply "you don't have it yet" above a line means that the item is needed for it."""
        above, target = line(1, cond("item", "ring", "<", 1)), line(2)
        held, missing = bq.interruptions(context(above, target), target, "quest")
        assert_that(held, empty())
        assert_that(missing, contains_exactly(has_entries(k="item", name="ring", op=">=", val=1)))

    def test_a_line_of_the_same_quest_is_no_interruption(self) -> None:
        """The other line carries the quest on as well."""
        above, target = line(1, cond("item", "ring", ">=", 1)), line(2)
        ctx = context(above, target, leads={"line1": {"quest"}})
        assert_that(bq.interruptions(ctx, target, "quest"), equal_to(([], [])))

    def test_every_variant_has_to_be_silent(self) -> None:
        """Two variants of a line: only what silences both ends the step, at the higher count."""
        a = [owned("item", "ring", 1), owned("dead", "thief", 1)]
        b = [owned("item", "ring", 3)]
        assert_that(bq.merge_absences(a, b), equal_to([owned("item", "ring", 3)]))

    def test_gossip_comes_first(self) -> None:
        """Everybody on Solstheim talks about one thing until its quest has begun."""
        rumour = line(1, cond("journal", "bm_rumors", "<", 10), actor=None)
        target = line(2)
        told = bq.gossip(context(rumour, target), target)
        assert_that(told, equal_to({"id": "bm_rumors", "value": 10}))
        greeting = line(2, type="greeting")
        assert_that(bq.gossip(context(rumour, greeting), greeting), none())
        assert_that(bq.gossip(context(line(0), rumour), line(0)), none())


class Alternatives(unittest.TestCase):
    """Several lines lead to the same index."""

    def test_one_of_two_quests(self) -> None:
        """Different quests in two variants: one of them is enough, neither may be lost."""
        (gate,) = bq.merge_requires([journal("a", 100)], [journal("b", 50)])
        assert_that(gate, has_entries(type="journal", id="a", value=100))
        assert_that([g["id"] for g in gate["any"]], equal_to(["a", "b"]))

    def test_one_of_two_deaths(self) -> None:
        """The report on either death."""
        (gate,) = bq.merge_requires([owned("dead", "x")], [owned("dead", "y")])
        assert_that(gate, has_entries(type="dead", ids=["x", "y"], count=1))

    def test_weaker_of_the_same(self) -> None:
        """The same quest twice: the lower index opens the step."""
        assert_that(bq.merge_requires([journal("a", 50)], [journal("a", 20)]), equal_to([journal("a", 20)]))

    def test_unlike_wishes_stay_apart(self) -> None:
        """A quest in one variant and a death in the other cannot be one step."""
        assert_that(bq.incomparable([journal("a", 10)], [owned("dead", "x")]), is_(True))
        assert_that(bq.incomparable([journal("a", 10)], [journal("b", 10)]), is_(False))
        assert_that(bq.incomparable([], [owned("dead", "x")]), is_(False))

    def test_gate_of_a_sibling_quest_stays(self) -> None:
        """Only what every way into the stage has already asked for may go."""
        behind = [{"conds": [cond("journal", "part_a", ">=", 50)]}]
        assert_that(bq.journal_gate_redundant(journal("part_a", 50), behind), is_(True))
        assert_that(bq.journal_gate_redundant(journal("part_a", 60), behind), is_(False))
        assert_that(bq.journal_gate_redundant(journal("part_b", 10), behind), is_(False))


class Openings(unittest.TestCase):
    """Which of several journal ids begins a shared quest."""

    @staticmethod
    def quests(**starts: list[Record]) -> Record:
        """Map ids to a start with the given steps."""
        return {i: {"start": {"objectives": steps}} for i, steps in starts.items()}

    def test_not_the_alphabet(self) -> None:
        """The first id counts dead bandits; the quest is given under the second."""
        talk = bq.mk_obj(action="talk", next=10)
        count = bq.mk_obj(action="kill", next=1)
        quests = self.quests(a_count=[count], b_given=[talk])
        assert_that(bq.opening_quest(["a_count", "b_given"], quests, set()), equal_to("b_given"))

    def test_not_its_own_progress(self) -> None:
        """A start that waits for the quest itself is locked for ever."""
        waits = bq.mk_obj(action="talk", next=1, requires=[journal("b_given", 10)])
        quests = self.quests(a_vote=[waits], b_given=[bq.mk_obj(action="talk", next=10)])
        assert_that(bq.opening_quest(["a_vote", "b_given"], quests, set()), equal_to("b_given"))

    def test_reviewed_by_hand(self) -> None:
        """`_openings` in overrides/quests.yaml has the last word."""
        quests = self.quests(a=[bq.mk_obj(action="talk")], b=[])
        assert_that(bq.opening_quest(["a", "b"], quests, {"b"}), equal_to("b"))

    def test_report_is_not_an_offer(self) -> None:
        """Caius takes the reports of quests that he has given himself."""
        ways = [{"n": 1, "own_conds": [cond("journal", "a1", ">=", 5)]}]
        ctx: Any = SimpleNamespace(trig_by_quest={"informant": ways}, stage_list={"informant": [1, 50]})
        assert_that(bq.opened_by(ctx, "informant", "a1"), is_(True))
        assert_that(bq.opened_by(ctx, "informant", "a2"), is_(False))


class Ways(unittest.TestCase):
    """A quest that the game opens in more than one place."""

    def test_side_of_the_colony(self) -> None:
        """The global that remembers the choice is worth its journal entry; other globals stay unknown."""
        ctx: Any = SimpleNamespace()
        falco, unknown = bq.build_requires(ctx, [cond("global", "colonyside", "==", 1)], "q", None)
        assert_that(falco, contains_exactly(journal("co_choice", 40, "==")))
        assert_that(unknown, equal_to(0))
        nothing, unknown = bq.build_requires(ctx, [cond("global", "random100", "<", 50)], "q", None)
        assert_that(nothing, empty())
        assert_that(unknown, equal_to(1))

    def test_membership(self) -> None:
        """The line's own faction filter locks the quest; a rank or the word of a quest page stays a note."""
        temple = {
            "id": "Temple",
            "name": "Tribunal Temple",
            "ranks": [{"name": "Layman"}, {"name": "Novice"}],
        }
        for language in (hints.get("en"), hints.get("ru"), hints.get("de")):
            members = build_places.memberships([temple], language)
            text = language.member_of("Tribunal Temple", "Novice")
            asked = {"requires": [{"type": "stat", "text": text}]}
            entry: Record = {"gates": [], "notes": []}
            build_places.start_requirements(entry, asked | {"src": "info:1"}, members)
            assert_that(
                entry, has_entries(requireFaction="temple", member={"text": text, "rank": 1}, notes=empty())
            )
            entry = {"gates": [], "notes": []}
            build_places.start_requirements(entry, asked | {"src": "override"}, members)
            assert_that(entry, is_not(has_key("requireFaction")))
            assert_that(entry, has_entries(member={"text": text, "rank": 1}))
            entry = {"gates": [], "notes": []}
            anyone = {
                "requires": [{"type": "stat", "text": language.member_of("Tribunal Temple")}],
                "src": "info:1",
            }
            build_places.start_requirements(entry, anyone, members)
            assert_that(entry, equal_to({"gates": [], "notes": [], "requireFaction": "temple"}))

    def test_only_reviewed_lines(self) -> None:
        """The first start stays the start; only a listed line counts as another way."""
        start: list[Record] = [{"src": "info:1"}, {"src": "info:2"}, {"src": "script:x"}]
        bq.mark_ways(start, {"info:2"})
        assert_that([o["src"] for o in start if o.get("way")], contains_exactly("info:2"))


class Choices(unittest.TestCase):
    """Which line offers the choice that another line answers."""

    @staticmethod
    def parents(late_answer: Any, late_offer: Any) -> list[str]:  # noqa: ANN401
        """List the lines that may lead to the opening of the first errand."""
        opening = line(4, choice(1))
        offer = line(5, choices=[("I accept.", 1)])
        lines = [late_answer, late_offer, opening, offer]
        return [p.id for p, _ in qtriggers.find_choice_parents(opening, {"topic": lines}) or []]

    def test_a_later_stage_answers_its_own_choice(self) -> None:
        """Both stages number their choices from 1; the line of the late stage takes the late one."""
        late = cond("journal", "quest", ">=", 35)
        offer = line(2, late, choices=[("It is done.", 1)])
        assert_that(self.parents(line(1, late, choice(1)), offer), equal_to(["line5"]))

    def test_an_answer_that_may_fail_does_not_count(self) -> None:
        """The earlier line asks for something the offer does not: the choice can still come to this one."""
        late = cond("journal", "quest", ">=", 35)
        offer = line(2, late, choices=[("It is done.", 1)])
        for unsure in (cond("item", "ring", ">=", 1), cond("journal", "other", ">=", 1)):
            assert_that(self.parents(line(1, late, unsure, choice(1)), offer), equal_to(["line2", "line5"]))
        assert_that(self.parents(line(1, late, choice(2)), offer), equal_to(["line2", "line5"]))


class Chains(unittest.TestCase):
    """The order of a giver's quests, read from the topic that hands them out, the newest quest first."""

    @staticmethod
    def order(*lines: Any) -> Record:  # noqa: ANN401
        """List what each quest waits for."""
        ctx: Any = SimpleNamespace(en_topics_of={}, quests={q: {} for q in ("a", "b", "c", "d")})
        chains = bq.giver_chains(ctx, {"business": list(lines)})
        return {q: [[r["id"] for r in reqs] for _, reqs, _ in found] for q, found in chains.items()}

    def test_the_next_line_offers_the_quest(self) -> None:
        """What the line below asks for comes before the quest that this line asks for."""
        found = self.order(
            line(1, cond("journal", "d", ">=", 100)),
            line(2, cond("journal", "c", ">=", 100)),
            line(3, cond("journal", "b", ">=", 100)),
            line(4, cond("journal", "a", ">=", 100)),
            line(5),
        )
        assert_that(found, equal_to({"d": [["c"]], "c": [["b"]], "b": [["a"]], "a": [[]]}))

    def test_a_closing_line_does_not_turn_the_order_round(self) -> None:
        """A letter for whoever finished the first and the last quest: the first waits for nothing."""
        found = self.order(
            line(1, cond("journal", "d", ">=", 100), cond("journal", "a", ">=", 100)),
            line(2, cond("journal", "c", ">=", 100), cond("journal", "d", ">=", 100)),
            line(3, cond("journal", "c", ">=", 100)),
            line(4, cond("journal", "b", ">=", 100)),
            line(5, cond("journal", "a", ">=", 100)),
            line(6),
        )
        assert_that(found, equal_to({"d": [["c"]], "c": [["b"]], "b": [["a"]], "a": [[]]}))


class Names(unittest.TestCase):
    """What a hint calls its targets."""

    def test_link_marks_stay_out(self) -> None:
        """A title or a choice is no place for a link; "#" would also start a color code in the window."""
        answer = mwscript.parse_script('Choice "Two @pink robes#." 1 "No." 2')
        assert_that(mwscript.choices(answer), equal_to([("Two pink robes.", 1), ("No.", 2)]))
        title = {"index": 0, "quest_name": True, "text": "@Hvaldur# lives!"}
        quest = {"quest_id": "Hvaldur", "origin": "Morrowind.esm", "stages": [title]}
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "journal.json").write_text(json.dumps([quest]), encoding="utf-8")
            with mock.patch.multiple(qmodel, RAW=Path(folder), has_ref=lambda: False):
                assert_that(qmodel.load_journal()["hvaldur"]["name"], equal_to("Hvaldur lives!"))

    def test_nameless_beside_a_name(self) -> None:
        """An invisible helper is not listed next to what the player sees; alone it keeps its id."""
        ctx: Any = SimpleNamespace(
            objs={"guar": {"name": "Pack Guar"}, "helper_1": {"name": ""}}, language=hints.get("en")
        )
        assert_that(bq.list_names(ctx, ["guar", "helper_1", "helper_2"]), equal_to("Pack Guar"))
        assert_that(bq.list_names(ctx, ["helper_1"]), equal_to("helper_1"))

    def test_class_by_its_name(self) -> None:
        """A class of another mod has a prefix in its id that nobody should read."""
        assert_that(hints.get("en").spec_class("t_glb_barrister", "Barrister"), equal_to("a Barrister"))
        assert_that(hints.get("en").spec_class("enchanter service", "Enchanter"), equal_to("an Enchanter"))
        assert_that(hints.get("en").spec_race("t_sky_reachman", "Reachman"), equal_to("a Reachman"))


class Steps(unittest.TestCase):
    """Which steps of a stage are shown."""

    def test_nothing_known_only_alone(self) -> None:
        """The note "nothing can be located" gives way to any real step, and the edge is remembered."""
        blank = bq.mk_obj(next=30, _blank=True)
        talk = bq.mk_obj(action="talk", next=20, hint="Talk")
        edges: list[list[Any]] = []
        assert_that(bq.drop_idle_steps([blank, talk], edges), equal_to([talk]))
        assert_that(edges, equal_to([[30, 1, []]]))
        assert_that(bq.drop_idle_steps([blank], []), equal_to([blank]))

    def test_stricter_twin(self) -> None:
        """The same words twice: the variant that asks for more leads nowhere else."""
        plain = bq.mk_obj(action="talk", next=20, hint="Talk")
        strict = dict(plain, requires=[journal("a", 10)])
        assert_that(bq.drop_idle_steps([strict, plain], []), equal_to([plain]))
        other = dict(plain, unless=[owned("item", "ring")])
        assert_that(bq.drop_idle_steps([plain, other], []), has_length(2))

    def test_kill_goes_with_its_report(self) -> None:
        """A kill that belongs to a dropped step goes too; the others keep pointing at their parent."""
        report = bq.mk_obj(action="talk", next=40, hint="Report", _avoid=True)
        kill = bq.mk_obj(action="kill", targets=["ally"], hint="Kill", prereq_of=1)
        talk = bq.mk_obj(action="talk", next=20, hint="Talk")
        need = bq.mk_obj(action="kill", targets=["foe"], hint="Kill foe", prereq_of=3)
        left = bq.drop_idle_steps([report, kill, talk, need], [])
        assert_that([o["hint"] for o in left], equal_to(["Talk", "Kill foe"]))
        assert_that(left[1]["prereq_of"], equal_to(1))

    def test_failures_to_avoid(self) -> None:
        """An ally's death, a refusal and a missed day are no errands; the report on a death is."""

        def avoid(why: str, **step: object) -> bool:
            return bq.StageRanker._to_avoid(bq.mk_obj(**step), why, {"ally"})  # noqa: SLF001

        assert_that(avoid("dead-text", action="kill", targets=["ally"]), is_(True))
        assert_that(avoid("text", action="wait"), is_(True))
        assert_that(avoid("text-terminal", action="talk", choice="No."), is_(True))
        dead = [owned("dead", "ally")]
        assert_that(avoid("text-terminal", action="talk", choice="Yes.", requires=dead), is_(False))
        assert_that(avoid("dead-text", action="kill", targets=["foe"]), is_(False))

    def test_place_instead_of_a_record_id(self) -> None:
        """A trigger without a name is called after the place where it stands."""
        spot = [("the cave", 0.0, 0.0, 0.0, None)]
        ctx: Any = SimpleNamespace(
            objs={"trigger": {}, "door": {"name": "Gate"}}, place={"trigger": spot, "door": spot}
        )
        with mock.patch.object(bq, "cell_name", lambda _ctx, space: space.title()):
            assert_that(bq.nameless_place(ctx, ["trigger"]), equal_to("The Cave"))
        assert_that(bq.nameless_place(ctx, ["door"]), none())
        assert_that(bq.nameless_place(ctx, ["nowhere"]), none())


CRANK = """begin crank
if ( OnActivate == 1 )
    set start to 1
endif
if ( start == 1 )
    Rotate X 20
    "slab a"->Rotate Z -10
    Slab_b -> MoveWorld Z 10
    ;slab_c->Rotate Z 10
    "guard"->PlayGroup Idle
endif
end"""


class Levers(unittest.TestCase):
    """A door behind a slab that a crank moves aside."""

    def test_what_a_crank_moves(self) -> None:
        """Other objects count, the crank itself, a comment and a sound do not."""
        assert_that(build_world.moved_by(CRANK), equal_to({"slab a", "slab_b"}))
        assert_that(build_world.moved_by(CRANK.replace("OnActivate", "GetDisabled")), empty())
        assert_that(build_world.moved_by(CRANK.replace("if ( OnActivate", ";if ( OnActivate")), empty())

    def test_covered_doors(self) -> None:
        """The slab must stand at the door, in the same space; the nearest of several cranks is named."""
        world: Any = object.__new__(build_world.WorldBuilder)
        world.objects = [
            {"id": "Crank", "type": "ACTI", "name": "Crank", "script": "Crank"},
            {"id": "npc", "type": "NPC_", "name": "Somebody", "script": "Crank"},
            {"id": "nameless", "type": "ACTI", "name": None, "script": "Crank"},
        ]
        world.scripts = {"crank": {"text": CRANK}}
        doors = [
            {"src": space, "dsp": "tomb", "pos": [x, 0.0, 0.0]}
            for space, x in (("hall", 100.0), ("hall", 900.0), ("attic", 100.0))
        ]
        world.doors = doors
        world.doors_by_space = {"hall": doors[:2], "attic": doors[2:]}
        world.all_refs_by_id = {
            "slab a": [("hall", [0.0, 0.0, 0.0])],
            "crank": [("hall", [5000.0, 0.0, 0.0]), ("hall", [700.0, 0.4, 0.0])],
            "npc": [("hall", [110.0, 0.0, 0.0])],
            "nameless": [("hall", [110.0, 0.0, 0.0])],
        }
        world._collect_levers()  # noqa: SLF001
        assert_that(doors[0]["lever"], equal_to({"id": "crank", "pos": [700, 0, 0]}))
        assert_that([d.get("lever") for d in doors[1:]], contains_exactly(none(), none()))


class Facts(unittest.TestCase):
    """The short form of the referee's fixture."""

    def test_conditions(self) -> None:
        """What a test can judge is written out, the rest is a question mark without its text."""
        conds = [
            cond("journal", "Quest", ">=", 10),
            cond("dead", "thief", ">", 0),
            cond("item", "ring", "==", 0),
            cond("local", "flag", "==", 1),
            cond("function", "", "==", 1, fn="Choice"),
        ]
        spec = {"pc_faction": "redoran", "pc_rank": 8, "disp": 60}
        assert_that(
            game_facts.conditions(conds, spec),
            equal_to("j:quest>=10|d:thief>0|i:ring==0|?:local|f:redoran>=8|p:disposition>=60"),
        )

    def test_politeness_is_no_condition(self) -> None:
        """A low disposition is met by everybody."""
        spec = {"pc_faction": None, "pc_rank": -1, "disp": 30}
        assert_that(game_facts.conditions([], spec), equal_to(""))


if __name__ == "__main__":
    unittest.main()
