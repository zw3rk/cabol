"""Argument identity in cost traces, on hand-built UPLC programs.

``src/tools/cost_trace`` records, for every list, pair and Data
builtin argument, an ``ident`` entry: ``id`` (object identity — the
same physical constant object in the reference evaluator),
``hash`` (structural value hash), and for lists ``spine``
(``id``/``tail`` numbers for the physical spine cells, so walk chains
reconstruct). Two walks of one list share identities; walks of two
equal-valued but separately built lists carry distinct ids with equal
hashes.

These tests drive the built tracer binary on hand-written programs, so
they need ``dune build -j 1 src/tools/cost_trace`` first; they skip
otherwise.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
TRACER = (
    ROOT / "_build/default/src/tools/cost_trace/cost_trace_main.exe"
)

CTX_ARG = "(con data (Constr 5 [(I 1), (I 2)]))"

# Two tailList calls on one bound list: both meet the same object.
TWO_WALKS_ONE_LIST = """(program 1.1.0
  (lam ctx
    [(lam xs
       [(lam t1
          [(lam t2 (con unit ()))
           [(builtin tailList) xs]])
        [(builtin tailList) xs]])
     (con (list integer) [(con integer 1) (con integer 2) (con integer 3)])]))"""

# Two textually separate but equal-valued lists, each walked once.
TWO_WALKS_TWO_LISTS = """(program 1.1.0
  (lam ctx
    [(lam a
       [(lam b
          [(lam t1
             [(lam t2 (con unit ()))
              [(builtin tailList) b]])
           [(builtin tailList) a]])
        (con (list integer) [(con integer 1) (con integer 2)])])
     (con (list integer) [(con integer 1) (con integer 2)])]))"""

# A chained walk: tailList of a tailList result follows the tail link.
CHAINED_WALK = """(program 1.1.0
  (lam ctx
    [(lam xs
       [(lam t1
          [(lam t2 (con unit ()))
           [(builtin tailList) t1]])
        [(builtin tailList) xs]])
     (con (list integer) [(con integer 1) (con integer 2) (con integer 3)])]))"""

# Two decodes of the same Data value plus projections of each decode.
TWO_DECODES_ONE_DATA = """(program 1.1.0
  (lam d
    [(lam u1
       [(lam f1
          [(lam u2
             [(lam s2 (con unit ()))
              [(builtin sndPair) u2]])
           [(builtin unConstrData) d]])
        [(builtin fstPair) u1]])
     [(builtin unConstrData) d]]))"""


def run_trace(prog: str, arg: str = CTX_ARG) -> dict:
    with tempfile.TemporaryDirectory() as raw:
        prog_path = Path(raw) / "prog.uplc"
        prog_path.write_text(prog + "\n", encoding="utf-8")
        proc = subprocess.run(
            [str(TRACER), str(prog_path), "--arg", arg],
            capture_output=True,
            text=True,
            timeout=120,
        )
    if proc.returncode != 0:
        raise AssertionError(f"tracer failed: {proc.stderr[:500]}")
    return json.loads(proc.stdout)


def calls_of(trace: dict, name: str) -> list:
    return [c for c in trace["builtins"] if c["name"] == name]


@unittest.skipUnless(TRACER.exists(), "cost-trace binary not built")
class ArgumentIdentityTest(unittest.TestCase):
    def test_two_walks_of_one_list_share_identities(self) -> None:
        trace = run_trace(TWO_WALKS_ONE_LIST)
        self.assertEqual(trace["outcome"], "unit")
        tails = calls_of(trace, "tailList")
        self.assertEqual(len(tails), 2)
        first, second = (t["ident"][0] for t in tails)
        self.assertEqual(first["id"], second["id"])
        self.assertEqual(first["hash"], second["hash"])
        self.assertEqual(
            first["spine"]["id"], second["spine"]["id"]
        )

    def test_two_equal_lists_are_distinct_objects(self) -> None:
        trace = run_trace(TWO_WALKS_TWO_LISTS)
        self.assertEqual(trace["outcome"], "unit")
        tails = calls_of(trace, "tailList")
        self.assertEqual(len(tails), 2)
        first, second = (t["ident"][0] for t in tails)
        self.assertNotEqual(first["id"], second["id"])
        self.assertEqual(first["hash"], second["hash"])
        self.assertNotEqual(
            first["spine"]["id"], second["spine"]["id"]
        )

    def test_chained_walk_follows_tail_link(self) -> None:
        trace = run_trace(CHAINED_WALK)
        self.assertEqual(trace["outcome"], "unit")
        tails = calls_of(trace, "tailList")
        self.assertEqual(len(tails), 2)
        outer, inner = (t["ident"][0] for t in tails)
        self.assertEqual(outer["spine"]["tail"], inner["spine"]["id"])
        self.assertNotEqual(outer["spine"]["id"], inner["spine"]["id"])

    def test_two_decodes_of_one_data_share_scrutinee(self) -> None:
        trace = run_trace(TWO_DECODES_ONE_DATA)
        self.assertEqual(trace["outcome"], "unit")
        decodes = calls_of(trace, "unConstrData")
        self.assertEqual(len(decodes), 2)
        first, second = (d["ident"][0] for d in decodes)
        self.assertEqual(first["id"], second["id"])
        self.assertEqual(first["hash"], second["hash"])
        self.assertIsNone(first["spine"])
        # The two decode results are fresh pairs: distinct objects,
        # equal values.
        fst = calls_of(trace, "fstPair")
        snd = calls_of(trace, "sndPair")
        self.assertEqual(len(fst), 1)
        self.assertEqual(len(snd), 1)
        self.assertNotEqual(
            fst[0]["ident"][0]["id"], snd[0]["ident"][0]["id"]
        )
        self.assertEqual(
            fst[0]["ident"][0]["hash"], snd[0]["ident"][0]["hash"]
        )

    def test_ident_shape_matches_sizes(self) -> None:
        # Costing reads sizes/scopes only; ident rides alongside.
        trace = run_trace(TWO_WALKS_ONE_LIST)
        for call in trace["builtins"]:
            self.assertEqual(len(call["ident"]), len(call["sizes"]))


def wcall(name, scope, spine=None, tail=None, oid=None, h=None):
    """One builtin call in the shape ``src/tools/cost_trace`` emits."""
    if spine is None:
        ident = {"id": oid, "hash": h, "spine": None}
    else:
        ident = {"id": oid, "hash": h, "spine": {"id": spine, "tail": tail}}
    return {"name": name, "sizes": [], "scope": [scope], "ident": [ident]}


def bcall(name, scope):
    """A non-walk builtin call (e.g. ``ifThenElse`` with delay args)."""
    return {
        "name": name,
        "sizes": [],
        "scope": [scope],
        "ident": [
            {"id": None, "hash": None, "spine": None},
            {"id": None, "hash": None, "spine": None},
            {"id": None, "hash": None, "spine": None},
        ],
    }


def trace_of(calls, steps_by_scope=None):
    return {
        "outcome": "unit",
        "steps": {},
        "steps_by_scope": steps_by_scope or {},
        "scope_stacks": {},
        "builtins": calls,
        "budget_used": 0,
    }


class WalkReconstructionTest(unittest.TestCase):
    """Walk/decode reconstruction on hand-built trace dicts.

    Pinned-model costs used below (see ``scripts/cost/costmodel.py``):
    nullList (74433, 32), tailList (81663, 32), headList (83150, 32),
    ifThenElse (76049, 1), unConstrData (24588, 32), fstPair
    (141895, 32), sndPair (141992, 32); force/apply steps (16000, 100).
    """

    @classmethod
    def setUpClass(cls):
        sys.path.insert(0, str(ROOT / "scripts"))
        from cost.costmodel import CostModel  # noqa: E402
        from cost import reuse  # noqa: E402

        cls.model = CostModel()
        cls.analyze = staticmethod(reuse.analyze_trace)

    def test_redescent_reports_branch_and_scope_as_context(self) -> None:
        # Same shape as before: a re-descent null plus its paired
        # branch in a repeat-only scope. The re-descent null is the
        # only exact repeat; adjacency is not dependence and a
        # repeat-only scope may still run unrelated steps, so the
        # branch and the scope steps are context, never exact.
        calls = [
            wcall("nullList", "w", spine=10, tail=11),
            wcall("tailList", "w", spine=10, tail=11),
            wcall("nullList", "u", spine=20, tail=21),
            wcall("nullList", "v", spine=10, tail=11),
            bcall("ifThenElse", "v"),
        ]
        steps = {
            "w": {"force": 1},
            "u": {"force": 1},
            "v": {"force": 2, "apply": 1},
        }
        analysis = self.analyze(trace_of(calls, steps), self.model)
        self.assertEqual(analysis["n_walks"], 3)
        self.assertEqual(analysis["repeat_walk_cpu"], 74433)
        self.assertEqual(analysis["repeat_walk_mem"], 32)
        kinds = [c["kind"] for c in analysis["repeat_calls"]]
        self.assertEqual(kinds, ["walk-repeat"])
        # No scope steps are exact anymore.
        self.assertEqual(analysis["repeat_scope_step_cpu"], 0)
        self.assertEqual(analysis["repeat_scope_step_mem"], 0)
        for scope in ("w", "u", "v"):
            self.assertFalse(analysis["scope_steps"][scope]["repeat_scope"])
            self.assertEqual(
                analysis["scope_steps"][scope]["repeat_force_apply_cpu"], 0
            )
        # Scope v holds the repeat visit: its force/apply stay visible
        # as an upper-bound observation.
        self.assertEqual(
            analysis["scope_steps"]["v"]["context_force_apply_cpu"],
            3 * 16000,
        )
        self.assertEqual(
            analysis["scope_steps"]["v"]["context_force_apply_mem"], 3 * 100
        )
        self.assertEqual(
            analysis["scope_steps"]["w"]["context_force_apply_cpu"], 0
        )
        # The adjacent branch is context with its test-repeat flag.
        (branch,) = analysis["branch_context"]
        self.assertEqual(branch["index"], 4)
        self.assertEqual(branch["cpu"], 76049)
        self.assertEqual(branch["test_index"], 3)
        self.assertTrue(branch["test_repeat"])

    def test_fresh_chain_terminal_is_not_repeat(self) -> None:
        # Two distinct chains sharing only the terminal empty spine 8,
        # each tested through its own fresh wrapper: every visit
        # breaks new ground, so nothing is a repeat.
        calls = [
            wcall("nullList", "w", spine=10, tail=11, oid=1),
            wcall("tailList", "w", spine=10, tail=11, oid=1),
            wcall("nullList", "w", spine=11, tail=8, oid=2),
            wcall("tailList", "w", spine=11, tail=8, oid=2),
            wcall("nullList", "w", spine=8, tail=None, oid=3),
            wcall("nullList", "v", spine=20, tail=21, oid=4),
            wcall("tailList", "v", spine=20, tail=21, oid=4),
            wcall("nullList", "v", spine=21, tail=8, oid=5),
            wcall("tailList", "v", spine=21, tail=8, oid=5),
            wcall("nullList", "v", spine=8, tail=None, oid=6),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])
        self.assertEqual(
            sorted(
                (t["index"], t["status"])
                for t in analysis["terminal_context"]
            ),
            [(4, "first-visit"), (9, "first-visit")],
        )
        self.assertEqual(
            sorted(lst["head_spine"] for lst in analysis["lists"]),
            [10, 20],
        )

    def test_distinct_empty_wrappers_are_not_repeats(self) -> None:
        # Two separately built empty lists: distinct wrapper ids
        # sharing the global terminal spine. Neither check is a repeat.
        calls = [
            wcall("nullList", "a", spine=8, tail=None, oid=1),
            wcall("nullList", "b", spine=8, tail=None, oid=2),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])
        self.assertEqual(
            [t["status"] for t in analysis["terminal_context"]],
            ["first-visit", "first-visit"],
        )

    def test_same_empty_object_recheck_is_repeat(self) -> None:
        # Re-checking one identified empty object is a genuine repeat.
        calls = [
            wcall("nullList", "a", spine=8, tail=None, oid=1),
            wcall("nullList", "b", spine=8, tail=None, oid=1),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 74433)
        self.assertEqual(
            [c["index"] for c in analysis["repeat_calls"]], [1]
        )
        self.assertEqual(
            [
                (t["index"], t["status"])
                for t in analysis["terminal_context"]
            ],
            [(0, "first-visit")],
        )

    def test_shared_nonempty_suffix_tail_is_repeat(self) -> None:
        # tail(xs), tail(prefix) with prefix a fresh cons over xs,
        # tail(back): the last tail re-runs the first on shared spine 7
        # through a new prefix, and it counts.
        calls = [
            wcall("tailList", "s", spine=7, tail=5, oid=1),
            wcall("tailList", "s", spine=9, tail=7, oid=2),
            wcall("tailList", "s", spine=7, tail=5, oid=3),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(analysis["repeat_walk_cpu"], 81663)
        self.assertEqual(
            [c["index"] for c in analysis["repeat_calls"]], [2]
        )

    def test_rewind_starts_new_descent(self) -> None:
        # Four tails, two descents of depth two on one three-element
        # list: a rewind to the head opens the second descent instead
        # of lengthening the first walk.
        calls = [
            wcall("tailList", "s", spine=7, tail=5, oid=1),
            wcall("tailList", "s", spine=5, tail=3, oid=2),
            wcall("tailList", "s", spine=7, tail=5, oid=3),
            wcall("tailList", "s", spine=5, tail=3, oid=4),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(
            [w["depth"] for w in analysis["walks"]], [2, 2]
        )
        self.assertEqual(
            [w["tails"] for w in analysis["walks"]], [2, 2]
        )
        self.assertEqual(analysis["repeat_walk_cpu"], 2 * 81663)

    def test_repeated_tail_at_same_position_starts_new_descent(self) -> None:
        # tail(xs) then tail(xs): the second tail re-executes at the
        # same spine instead of advancing, so it opens a second
        # depth-one descent rather than deepening the first walk. The
        # second tail is still the exact repeat.
        calls = [
            wcall("tailList", "s", spine=7, tail=5, oid=1),
            wcall("tailList", "s", spine=7, tail=5, oid=2),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(
            [w["depth"] for w in analysis["walks"]], [1, 1]
        )
        self.assertEqual(
            [w["positions"] for w in analysis["walks"]],
            [[7, 5], [7, 5]],
        )
        self.assertEqual(analysis["repeat_walk_cpu"], 81663)
        self.assertEqual(
            [c["index"] for c in analysis["repeat_calls"]], [1]
        )

    def test_advance_without_tail_counts_position_depth(self) -> None:
        # Head reads at spine 58 then at its tail 59 advance the
        # descent one position with no tail call: depth comes from the
        # reached positions, so this is one walk of depth 1, not
        # depth 0.
        calls = [
            wcall("headList", "s", spine=58, tail=59, oid=1),
            wcall("headList", "s", spine=59, tail=60, oid=2),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 1)
        self.assertEqual(analysis["walks"][0]["positions"], [58, 59])
        self.assertEqual(analysis["walks"][0]["depth"], 1)
        self.assertEqual(analysis["walks"][0]["tails"], 0)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)

    def test_ambiguous_terminal_over_explored_ground(self) -> None:
        # A fresh-wrapper terminal reached by descending already
        # explored chain ground: the trace cannot establish provenance,
        # so it is an excluded ambiguous observation, not exact.
        calls = [
            wcall("tailList", "s", spine=7, tail=5, oid=1),
            wcall("nullList", "s", spine=5, tail=None, oid=2),
            wcall("tailList", "t", spine=7, tail=5, oid=3),
            wcall("nullList", "t", spine=5, tail=None, oid=4),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 81663)
        self.assertEqual(
            [c["index"] for c in analysis["repeat_calls"]], [2]
        )
        self.assertEqual(
            sorted(
                (t["index"], t["status"])
                for t in analysis["terminal_context"]
            ),
            [(1, "first-visit"), (3, "ambiguous")],
        )

    def test_repeated_decode_and_reprojection(self) -> None:
        calls = [
            wcall("unConstrData", "a", oid=5, h="h1"),
            wcall("fstPair", "a", oid=7, h="p1"),
            wcall("unConstrData", "b", oid=5, h="h1"),
            wcall("fstPair", "b", oid=9, h="p1"),
            wcall("sndPair", "b", oid=11, h="p2"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        # The second decode of the same Data object, costed exactly.
        self.assertEqual(analysis["n_repeated_decodes"], 1)
        self.assertEqual(analysis["decode_repeat_cpu"], 24588)
        self.assertEqual(analysis["decode_repeat_mem"], 32)
        # The second first-projection of the same-valued pair.
        self.assertEqual(analysis["reproject_cpu"], 141895)
        self.assertEqual(analysis["reproject_mem"], 32)
        self.assertEqual(len(analysis["reprojections"]), 1)
        self.assertEqual(analysis["reprojections"][0]["n_oids"], 2)

    def test_head_after_tail_joins_walk(self) -> None:
        calls = [
            wcall("nullList", "w", spine=10, tail=11),
            wcall("tailList", "w", spine=10, tail=11),
            wcall("headList", "w", spine=10, tail=11),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 1)
        self.assertEqual(analysis["walks"][0]["tails"], 1)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)

    def test_equal_value_rewalk_of_fresh_copy(self) -> None:
        # (a) Two fresh copies of one two-element list, each walked
        # fully: every nonempty operation of the second walk re-walks
        # an equal value on a different spine, so it lands in the new
        # category with exact walk-builtin costs, while the exact
        # identity totals stay zero.
        calls = [
            wcall("nullList", "w", spine=10, tail=11, oid=1, h="hA"),
            wcall("tailList", "w", spine=10, tail=11, oid=1, h="hA"),
            wcall("nullList", "w", spine=11, tail=8, oid=2, h="hB"),
            wcall("tailList", "w", spine=11, tail=8, oid=2, h="hB"),
            wcall("nullList", "w", spine=8, tail=None, oid=3, h="hT"),
            wcall("nullList", "v", spine=20, tail=21, oid=4, h="hA"),
            wcall("tailList", "v", spine=20, tail=21, oid=4, h="hA"),
            wcall("nullList", "v", spine=21, tail=8, oid=5, h="hB"),
            wcall("tailList", "v", spine=21, tail=8, oid=5, h="hB"),
            wcall("nullList", "v", spine=8, tail=None, oid=6, h="hT"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_walk_mem"], 0)
        self.assertEqual(analysis["repeat_calls"], [])
        self.assertEqual(
            [c["index"] for c in analysis["equal_value_calls"]],
            [5, 6, 7, 8],
        )
        self.assertEqual(
            analysis["equal_value_walk_cpu"], 2 * 74433 + 2 * 81663
        )
        self.assertEqual(analysis["equal_value_walk_mem"], 4 * 32)
        self.assertEqual(
            analysis["value_reuse_bound_cpu"],
            analysis["equal_value_walk_cpu"],
        )
        self.assertEqual(
            analysis["value_reuse_bound_mem"],
            analysis["equal_value_walk_mem"],
        )

    def test_same_spine_rewalk_stays_exact_only(self) -> None:
        # (b) The same spine walked twice is an exact identity repeat
        # and is not double-counted in the new category, even though
        # the (op class, hash) pairs match.
        calls = [
            wcall("nullList", "s", spine=7, tail=5, oid=1, h="hA"),
            wcall("tailList", "s", spine=7, tail=5, oid=1, h="hA"),
            wcall("nullList", "t", spine=7, tail=5, oid=3, h="hA"),
            wcall("tailList", "t", spine=7, tail=5, oid=3, h="hA"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 74433 + 81663)
        self.assertEqual(
            [c["index"] for c in analysis["repeat_calls"]], [2, 3]
        )
        self.assertEqual(analysis["equal_value_walk_cpu"], 0)
        self.assertEqual(analysis["equal_value_walk_mem"], 0)
        self.assertEqual(analysis["equal_value_calls"], [])
        self.assertEqual(
            analysis["value_reuse_bound_cpu"],
            analysis["repeat_walk_cpu"],
        )

    def test_terminal_operations_never_count_as_equal_value(self) -> None:
        # (c) The terminal empty spine has one shared hash across all
        # empty lists: terminal operations never enter the new
        # category, even with equal hashes and different wrappers.
        calls = [
            wcall("nullList", "a", spine=8, tail=None, oid=1, h="hT"),
            wcall("nullList", "b", spine=8, tail=None, oid=2, h="hT"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["equal_value_walk_cpu"], 0)
        self.assertEqual(analysis["equal_value_calls"], [])
        self.assertEqual(
            [t["status"] for t in analysis["terminal_context"]],
            ["first-visit", "first-visit"],
        )

    def test_independently_built_equal_lists_count(self) -> None:
        # (d) Documented value-level behaviour: two independently
        # built equal lists (distinct spines, equal hashes) count as
        # an equal value re-read.
        calls = [
            wcall("tailList", "a", spine=10, tail=11, oid=1, h="hA"),
            wcall("tailList", "b", spine=20, tail=21, oid=2, h="hA"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])
        self.assertEqual(
            [c["index"] for c in analysis["equal_value_calls"]], [1]
        )
        self.assertEqual(analysis["equal_value_walk_cpu"], 81663)
        self.assertEqual(analysis["equal_value_walk_mem"], 32)

    def test_unequal_lists_do_not_count(self) -> None:
        # (e) Different structural hashes: no equal-value re-walk.
        calls = [
            wcall("tailList", "a", spine=10, tail=11, oid=1, h="hA"),
            wcall("tailList", "b", spine=20, tail=21, oid=2, h="hB"),
            wcall("nullList", "b", spine=20, tail=21, oid=2, h="hB"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["equal_value_walk_cpu"], 0)
        self.assertEqual(analysis["equal_value_calls"], [])

    def test_identity_repeat_on_second_copy_stays_exact_only(self) -> None:
        # (f) From the round-1 review probes: once a second equal copy
        # has been walked, repeating an operation on that same copy is
        # an exact identity repeat only; it is not also an equal-value
        # re-walk (the exact branch takes precedence).
        calls = [
            wcall("tailList", "a", spine=10, tail=11, oid=1, h="hA"),
            wcall("tailList", "b", spine=20, tail=21, oid=2, h="hA"),
            wcall("tailList", "c", spine=20, tail=21, oid=3, h="hA"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(
            [c["index"] for c in analysis["repeat_calls"]], [2]
        )
        self.assertEqual(
            [c["index"] for c in analysis["equal_value_calls"]], [1]
        )
        self.assertEqual(analysis["equal_value_walk_cpu"], 81663)
        self.assertEqual(analysis["repeat_walk_cpu"], 81663)

    def test_different_op_class_on_equal_value_does_not_count(self) -> None:
        # (g) From the round-1 review probes: the value history is
        # keyed by op class, so a head read or emptiness test on an
        # equal copy whose value was only advanced over before is a
        # first visit of that operation.
        calls = [
            wcall("tailList", "a", spine=10, tail=11, oid=1, h="hA"),
            wcall("headList", "b", spine=20, tail=21, oid=2, h="hA"),
            wcall("nullList", "c", spine=30, tail=31, oid=3, h="hA"),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["equal_value_calls"], [])
        self.assertEqual(analysis["equal_value_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])


# Hand-built probe programs from the round-1 review dossier, embedded
# so the regressions run without the review scratch directory. Each
# program takes an ignored ctx argument.
PROBE_DISTINCT_EMPTY_LISTS = """(program 1.1.0 (lam ctx [(lam a [(lam b [(lam x [(lam y (con unit ())) [(force (builtin nullList)) b]]) [(force (builtin nullList)) a]]) (con (list integer) [])]) (con (list integer) [])]))"""

PROBE_DISTINCT_EQUAL_NONEMPTY = """(program 1.1.0 (lam ctx [(lam a [(lam b [(lam x [(lam y (con unit ())) [(force (builtin tailList)) b]]) [(force (builtin tailList)) a]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""

PROBE_SHARED_NONEMPTY_SUFFIX = """(program 1.1.0 (lam ctx [(lam xs [(lam prefix [(lam one [(lam back [(lam again (con unit ())) [(force (builtin tailList)) back]]) [(force (builtin tailList)) prefix]]) [(force (builtin tailList)) xs]]) [[(force (builtin mkCons)) (con integer 9)] xs]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""

PROBE_UNRELATED_ADJACENT_BRANCH = """(program 1.1.0 (lam ctx [(lam xs [(lam one (force [[[(force (builtin ifThenElse)) [(lam unused (con bool True)) [(force (builtin nullList)) xs]]] (delay (con unit ()))] (delay (error))])) [(force (builtin nullList)) xs]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""

PROBE_UNRELATED_FORCE_0 = """(program 1.1.0 (lam ctx [(lam xs [(lam first [(lam answer (con unit ())) [[(builtin addInteger) (con integer 4)] [(lam ignored (con integer 5)) [(force (builtin tailList)) xs]]]]) [(force (builtin tailList)) xs]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""

PROBE_UNRELATED_FORCE_5 = """(program 1.1.0 (lam ctx [(lam xs [(lam first [(lam answer (con unit ())) [[(builtin addInteger) (force (delay (force (delay (force (delay (force (delay (force (delay (con integer 4)))))))))))] [(lam ignored (con integer 5)) [(force (builtin tailList)) xs]]]]) [(force (builtin tailList)) xs]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""

PROBE_TWO_DEPTH_TWO_WALKS = """(program 1.1.0 (lam ctx [(lam xs [(lam a1 [(lam a2 [(lam b1 [(lam b2 (con unit ())) [(force (builtin tailList)) b1]]) [(force (builtin tailList)) xs]]) [(force (builtin tailList)) a1]]) [(force (builtin tailList)) xs]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""

PROBE_TWO_DEPTH_ONE_WALKS = """(program 1.1.0 (lam ctx [(lam xs [(lam a [(lam b (con unit ())) [(force (builtin tailList)) xs]]) [(force (builtin tailList)) xs]]) [[(force (builtin mkCons)) (con integer 1)] [[(force (builtin mkCons)) (con integer 2)] [[(force (builtin mkCons)) (con integer 3)] (con (list integer) [])]]]]))"""


@unittest.skipUnless(TRACER.exists(), "cost-trace binary not built")
class ProbeRegressionTest(unittest.TestCase):
    """Round-1 review counterexamples and positive controls, end to end.

    Real tracer output through the corrected analyzer: unrelated
    empty lists are distinct, shared-suffix operations count, branches
    and scope steps stay context, and rewinds open new descents.
    """

    @classmethod
    def setUpClass(cls):
        sys.path.insert(0, str(ROOT / "scripts"))
        from cost.costmodel import CostModel  # noqa: E402
        from cost import reuse  # noqa: E402

        cls.model = CostModel()
        cls.analyze = staticmethod(reuse.analyze_trace)

    def analyze_prog(self, prog: str) -> dict:
        return self.analyze(run_trace(prog), self.model)

    def test_distinct_empty_lists_are_not_repeats(self) -> None:
        analysis = self.analyze_prog(PROBE_DISTINCT_EMPTY_LISTS)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])
        self.assertEqual(
            [t["status"] for t in analysis["terminal_context"]],
            ["first-visit", "first-visit"],
        )

    def test_distinct_equal_nonempty_are_not_repeats(self) -> None:
        analysis = self.analyze_prog(PROBE_DISTINCT_EQUAL_NONEMPTY)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])

    def test_shared_nonempty_suffix_tail_is_repeat(self) -> None:
        analysis = self.analyze_prog(PROBE_SHARED_NONEMPTY_SUFFIX)
        self.assertEqual(analysis["repeat_walk_cpu"], 81663)
        self.assertEqual(len(analysis["repeat_calls"]), 1)
        self.assertEqual(analysis["repeat_calls"][0]["name"], "tailList")

    def test_unrelated_adjacent_branch_is_context(self) -> None:
        analysis = self.analyze_prog(PROBE_UNRELATED_ADJACENT_BRANCH)
        # Only the repeated emptiness test is exact; the adjacent
        # branch on an unrelated constant stays context.
        self.assertEqual(analysis["repeat_walk_cpu"], 74433)
        self.assertEqual(
            sum(b["cpu"] for b in analysis["branch_context"]), 76049
        )

    def test_unrelated_forces_stay_out_of_exact(self) -> None:
        plain = self.analyze_prog(PROBE_UNRELATED_FORCE_0)
        loaded = self.analyze_prog(PROBE_UNRELATED_FORCE_5)
        self.assertEqual(plain["repeat_walk_cpu"], 81663)
        self.assertEqual(loaded["repeat_walk_cpu"], 81663)
        self.assertEqual(plain["repeat_scope_step_cpu"], 0)
        self.assertEqual(loaded["repeat_scope_step_cpu"], 0)
        plain_ctx = sum(
            s["context_force_apply_cpu"]
            for s in plain["scope_steps"].values()
        )
        loaded_ctx = sum(
            s["context_force_apply_cpu"]
            for s in loaded["scope_steps"].values()
        )
        # The five unrelated force/delay wrappers (80,000 CPU) show up
        # only in the labelled context observation.
        self.assertEqual(loaded_ctx - plain_ctx, 80000)

    def test_two_depth_two_walks(self) -> None:
        analysis = self.analyze_prog(PROBE_TWO_DEPTH_TWO_WALKS)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(
            [w["depth"] for w in analysis["walks"]], [2, 2]
        )
        self.assertEqual(analysis["repeat_walk_cpu"], 2 * 81663)

    def test_two_depth_one_walks(self) -> None:
        # Round-2 review counterexample: tail(xs) twice re-executes at
        # the same spine, so it is two depth-one descents, not one
        # walk of depth two; the second tail is still the exact repeat.
        analysis = self.analyze_prog(PROBE_TWO_DEPTH_ONE_WALKS)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(
            [w["depth"] for w in analysis["walks"]], [1, 1]
        )
        self.assertEqual(analysis["repeat_walk_cpu"], 81663)


if __name__ == "__main__":
    unittest.main()
