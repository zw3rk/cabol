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

    def test_redescent_with_branch_and_scope_steps(self) -> None:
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
        # The re-descent null plus its paired branch, costed exactly.
        self.assertEqual(analysis["repeat_walk_cpu"], 74433 + 76049)
        self.assertEqual(analysis["repeat_walk_mem"], 32 + 1)
        # Scope v holds only the repeat visit: its force/apply belong.
        self.assertEqual(analysis["repeat_scope_step_cpu"], 3 * 16000)
        self.assertEqual(analysis["repeat_scope_step_mem"], 3 * 100)
        self.assertTrue(analysis["scope_steps"]["v"]["repeat_scope"])
        self.assertFalse(analysis["scope_steps"]["w"]["repeat_scope"])
        self.assertFalse(analysis["scope_steps"]["u"]["repeat_scope"])
        kinds = [c["kind"] for c in analysis["repeat_calls"]]
        self.assertEqual(kinds, ["walk-repeat", "branch-repeat"])

    def test_fresh_chain_terminal_is_not_repeat(self) -> None:
        # Two distinct chains sharing only the terminal empty spine 8:
        # every visit breaks new ground, so nothing is a repeat.
        calls = [
            wcall("nullList", "w", spine=10, tail=11),
            wcall("tailList", "w", spine=10, tail=11),
            wcall("nullList", "w", spine=11, tail=8),
            wcall("tailList", "w", spine=11, tail=8),
            wcall("nullList", "w", spine=8, tail=None),
            wcall("nullList", "v", spine=20, tail=21),
            wcall("tailList", "v", spine=20, tail=21),
            wcall("nullList", "v", spine=21, tail=8),
            wcall("tailList", "v", spine=21, tail=8),
            wcall("nullList", "v", spine=8, tail=None),
        ]
        analysis = self.analyze(trace_of(calls), self.model)
        self.assertEqual(analysis["n_walks"], 2)
        self.assertEqual(analysis["repeat_walk_cpu"], 0)
        self.assertEqual(analysis["repeat_calls"], [])
        self.assertEqual(
            sorted(lst["head_spine"] for lst in analysis["lists"]),
            [10, 20],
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


if __name__ == "__main__":
    unittest.main()
