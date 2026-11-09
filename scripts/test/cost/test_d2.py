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
    equal_cases,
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

    def test_empty_argv_stays_strict(self) -> None:
        flips, reported = compare(
            [row("r", "reject", "check")],
            [row("r", "reject", "evaluator")],
            compile_argv=[],
        )
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_trailing_bare_o_stays_strict(self) -> None:
        flips, reported = compare(
            [row("r", "reject", "check")],
            [row("r", "reject", "evaluator")],
            compile_argv=O3_ARGV + ["-O"],
        )
        self.assertEqual(len(flips), 1)
        self.assertEqual(reported, [])

    def test_default_compare_still_flags_kind_change(self) -> None:
        base = document("case", [row("r", "reject", "check")])
        changed_doc = document("case", [row("r", "reject", "evaluator")])
        self.assertEqual(len(compare_matrices(base, changed_doc)), 1)


O3_UNCHECKED_ARGV = [
    "compiler", "compile", "src", "-o", "out.uplc",
    "--unchecked=ledger-context,fault-guards,purpose",
]


def equal_case(case_id: str, rows: list[dict], argv: object = O3_ARGV) -> dict:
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
        "compile_argv": argv,
    }
    return case


def equal_document(
    ref_rows: list[dict],
    other_rows: list[dict],
    ref_argv: object = O3_ARGV,
    other_argv: object = O3_ARGV,
) -> dict:
    return {
        "cases": [
            equal_case("ref", ref_rows, ref_argv),
            equal_case("other", other_rows, other_argv),
        ],
        "pluc_version": "test",
        "parameters_sha256": "abc",
    }


def run_equal(
    ref_rows: list[dict],
    other_rows: list[dict],
    profile: str | None,
    ref_argv: object = O3_ARGV,
    other_argv: object = O3_ARGV,
) -> tuple[int, str, dict | None]:
    return equal_cases(
        equal_document(ref_rows, other_rows, ref_argv, other_argv),
        ["ref", "other"],
        "ref",
        profile,
    )


class D2EqualTest(unittest.TestCase):
    """guard.equal --profile d2 (user decision 2026-11-05).

    ``equal`` compares sibling languages with no temporal direction, so
    a default-level reject row may move its kind either way between
    ``check`` and ``evaluator`` (reported, not a difference), while
    accept<->reject is still a difference and rows compiled below O3
    stay strict.
    """

    def test_check_to_evaluator_is_reported(self) -> None:
        status, text, payload = run_equal(
            [row("r", "reject", "check")],
            [row("r", "reject", "evaluator")],
            "d2",
        )
        self.assertEqual(status, 0)
        self.assertIn("reported", text)
        self.assertEqual(payload["results"][0]["count"], 0)
        self.assertEqual(len(payload["results"][0]["reported"]), 1)

    def test_evaluator_to_check_is_reported(self) -> None:
        status, text, payload = run_equal(
            [row("r", "reject", "evaluator")],
            [row("r", "reject", "check")],
            "d2",
        )
        self.assertEqual(status, 0)
        self.assertIn("reported", text)
        self.assertEqual(payload["results"][0]["count"], 0)

    def test_accept_to_reject_is_a_difference(self) -> None:
        status, _text, payload = run_equal(
            [row("r", "accept")], [row("r", "reject", "evaluator")], "d2"
        )
        self.assertEqual(status, 1)
        self.assertEqual(payload["results"][0]["count"], 1)

    def test_reject_to_accept_is_a_difference(self) -> None:
        status, _text, payload = run_equal(
            [row("r", "reject", "check")], [row("r", "accept")], "d2"
        )
        self.assertEqual(status, 1)
        self.assertEqual(payload["results"][0]["count"], 1)

    def test_other_kind_change_is_a_difference(self) -> None:
        status, _text, payload = run_equal(
            [row("r", "reject", "check")],
            [row("r", "reject", "non_unit")],
            "d2",
        )
        self.assertEqual(status, 1)
        self.assertEqual(payload["results"][0]["count"], 1)

    def test_no_profile_stays_strict(self) -> None:
        status, _text, _payload = run_equal(
            [row("r", "reject", "check")],
            [row("r", "reject", "evaluator")],
            None,
        )
        self.assertEqual(status, 1)

    def test_o1_other_side_stays_strict(self) -> None:
        status, _text, _payload = run_equal(
            [row("r", "reject", "check")],
            [row("r", "reject", "evaluator")],
            "d2",
            other_argv=O1_ARGV,
        )
        self.assertEqual(status, 1)

    def test_o1_reference_side_stays_strict(self) -> None:
        status, _text, _payload = run_equal(
            [row("r", "reject", "check")],
            [row("r", "reject", "evaluator")],
            "d2",
            ref_argv=O1_ARGV,
        )
        self.assertEqual(status, 1)

    def test_missing_argv_stays_strict(self) -> None:
        doc = equal_document(
            [row("r", "reject", "check")], [row("r", "reject", "evaluator")]
        )
        del doc["cases"][0]["compile_argv"]
        status, _text, _payload = equal_cases(
            doc, ["ref", "other"], "ref", "d2"
        )
        self.assertEqual(status, 1)

    def test_unknown_profile_is_a_usage_error(self) -> None:
        status, text, payload = run_equal(
            [row("r", "reject", "check")],
            [row("r", "reject", "check")],
            "bogus",
        )
        self.assertEqual(status, 2)
        self.assertIn("unknown profile", text)
        self.assertIsNone(payload)

    def test_unchecked_d2_combines_waiver_and_kind_rule(self) -> None:
        ledger = "mutate.vesting_claim.root.0:missing_field"
        status, text, payload = run_equal(
            [row(ledger, "accept"), row("malformed.datum_integer",
                                       "reject", "evaluator")],
            [row(ledger, "reject", "evaluator"),
             row("malformed.datum_integer", "reject", "check")],
            "unchecked,d2",
            ref_argv=O3_UNCHECKED_ARGV,
            other_argv=O3_UNCHECKED_ARGV,
        )
        self.assertEqual(status, 0)
        self.assertIn("reported", text)
        self.assertEqual(payload["results"][0]["count"], 0)
        self.assertEqual(len(payload["results"][0]["reported"]), 2)

    def test_unchecked_alone_still_flags_the_kind_move(self) -> None:
        status, _text, payload = run_equal(
            [row("malformed.datum_integer", "reject", "evaluator")],
            [row("malformed.datum_integer", "reject", "check")],
            "unchecked",
            ref_argv=O3_UNCHECKED_ARGV,
            other_argv=O3_UNCHECKED_ARGV,
        )
        self.assertEqual(status, 1)
        self.assertEqual(payload["results"][0]["count"], 1)


if __name__ == "__main__":
    unittest.main()
