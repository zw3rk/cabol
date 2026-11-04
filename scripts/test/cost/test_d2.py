"""D2 comparison mode: same verdict required, check->evaluator reported.

Covers guard.compare --profile d2 (user decision 2026-11-05): a
default-level reject row may move from check to evaluator (reported,
not flipped); accept<->reject is still a flip; rows compiled below O3
stay strict.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.guard import (  # noqa: E402
    MUTATION_GENERATOR,
    compare_matrices,
    d2_compare,
)

SOURCE = "a" * 64
CONTEXT = "b" * 64

O3_ARGV = ["compiler", "compile", "src", "-o", "out.uplc"]
O1_ARGV = ["compiler", "compile", "src", "-o", "out.uplc", "-O", "1"]


def document(case_id: str, rows: list[dict], **overrides: object) -> dict:
    case = {
        "case_id": case_id,
        "status": "measured",
        "source_sha256": SOURCE,
        "pluc_version": "test",
        "parameters_sha256": "abc",
        "mutation_depth": 8,
        "mutation_generator": MUTATION_GENERATOR,
        "rows": rows,
        "compiler_sha256": "d" * 64,
        "uplc_sha256": "e" * 64,
        "compile_argv": O3_ARGV,
    }
    case.update(overrides)
    return {"cases": [case], "pluc_version": "test", "parameters_sha256": "abc"}


def row(name: str, verdict: str, kind: str | None = None) -> dict:
    return {
        "name": name,
        "verdict": verdict,
        "reject_kind": kind,
        "context_sha256": CONTEXT,
    }


def compare(baseline_rows, changed_rows, **overrides):
    base = document("case", baseline_rows)
    changed_doc = document("case", changed_rows, **overrides)
    return d2_compare(base, changed_doc)


class D2CompareTest(unittest.TestCase):
    def test_check_to_evaluator_is_reported_not_flipped(self) -> None:
        flips, reported = compare(
            [row("r", "reject", "check")], [row("r", "reject", "evaluator")]
        )
        self.assertEqual(flips, [])
        self.assertEqual(len(reported), 1)
        self.assertEqual(reported[0]["change"], "reject_kind")

    def test_accept_to_reject_is_a_flip(self) -> None:
        flips, reported = compare(
            [row("r", "accept")], [row("r", "reject", "evaluator")]
        )
        self.assertEqual(len(flips), 1)
        self.assertEqual(flips[0]["change"], "verdict")
        self.assertEqual(reported, [])

    def test_reject_to_accept_is_a_flip(self) -> None:
        flips, reported = compare(
            [row("r", "reject", "check")], [row("r", "accept")]
        )
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_o1_changed_side_stays_strict(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        changed_doc = document(
            "case", [row("r", "reject", "evaluator")], compile_argv=O1_ARGV
        )
        flips, reported = d2_compare(base, changed_doc)
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_o1_baseline_side_stays_strict(self) -> None:
        base = document(
            "case", [row("r", "reject", "check")], compile_argv=O1_ARGV
        )
        changed_doc = document("case", [row("r", "reject", "evaluator")])
        flips, reported = d2_compare(base, changed_doc)
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_no_optimize_stays_strict(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        changed_doc = document(
            "case",
            [row("r", "reject", "evaluator")],
            compile_argv=["compiler", "compile", "src", "-o", "out",
                          "--no-optimize"],
        )
        flips, reported = d2_compare(base, changed_doc)
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_o2_stays_strict(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        changed_doc = document(
            "case",
            [row("r", "reject", "evaluator")],
            compile_argv=["compiler", "compile", "src", "-o", "out",
                          "-O", "2"],
        )
        flips, reported = d2_compare(base, changed_doc)
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_explicit_o3_allows_the_move(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        changed_doc = document(
            "case",
            [row("r", "reject", "evaluator")],
            compile_argv=["compiler", "compile", "src", "-o", "out",
                          "-O", "3"],
        )
        flips, reported = d2_compare(base, changed_doc)
        self.assertEqual(flips, [])
        self.assertEqual(len(reported), 1)

    def test_reverse_direction_is_a_flip(self) -> None:
        flips, reported = compare(
            [row("r", "reject", "evaluator")], [row("r", "reject", "check")]
        )
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_other_kind_change_is_a_flip(self) -> None:
        flips, reported = compare(
            [row("r", "reject", "check")], [row("r", "reject", "non_unit")]
        )
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_missing_argv_stays_strict(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        del base["cases"][0]["compile_argv"]
        changed_doc = document("case", [row("r", "reject", "evaluator")])
        flips, reported = d2_compare(base, changed_doc)
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_default_compare_still_flags_kind_change(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        changed_doc = document("case", [row("r", "reject", "evaluator")])
        self.assertEqual(len(compare_matrices(base, changed_doc)), 1)


if __name__ == "__main__":
    unittest.main()
