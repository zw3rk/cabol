"""Unchecked profile: ledger and purpose rows are reported, user rows stay compared."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from io import StringIO
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.guard import (  # noqa: E402
    MUTATION_GENERATOR,
    classes_off,
    compare_matrices,
    equal_cases,
    main,
    row_subject,
    unchecked_compare,
)

SOURCE = "a" * 64
CONTEXT = "b" * 64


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
        "compile_argv": ["compiler", "compile", "src", "-o", "out.uplc"],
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


LEDGER = "mutate.vesting_claim.root.0.7:wrong_tag"
DATUM = "mutate.vesting_claim.root.2.1.0.1:wrong_kind"
REDEEMER = "mutate.vesting_claim.root.1:off_by_one"
PURPOSE = "purpose.rewarding"
REFERENCE = "malformed.reference_integer"


class ClassParseTest(unittest.TestCase):
    def test_comma_list_and_checked_precedence(self) -> None:
        argv = ["c", "compile", "s", "-o", "o", "--unchecked=ledger-context,fault-guards,purpose"]
        self.assertEqual(
            classes_off(argv),
            frozenset({"ledger-context", "fault-guards", "purpose"}),
        )
        beaten = argv + ["--checked=fault-guards"]
        self.assertEqual(classes_off(beaten), frozenset({"ledger-context", "purpose"}))
        self.assertEqual(classes_off(argv + ["--checked=all"]), frozenset())
        spaced = ["c", "compile", "s", "-o", "o", "--unchecked", "purpose", "--checked", "purpose"]
        self.assertEqual(classes_off(spaced), frozenset())

    def test_unknown_class_is_ignored(self) -> None:
        argv = ["c", "compile", "s", "-o", "o", "--unchecked=nope,ledger-context"]
        self.assertEqual(classes_off(argv), frozenset({"ledger-context"}))


class SubjectTest(unittest.TestCase):
    def test_subjects(self) -> None:
        samples = {
            "purpose.spending": "purpose",
            "purpose.rewarding": "purpose",
            "accept.vesting_claim": "user",
            "reject.vesting_early": "user",
            "malformed.datum_integer": "user",
            "malformed.maybe_nothing": "user",
            "malformed.reference_tag_1": "ledger",
            "mutate.vesting_claim.root.1:wrong_kind": "user",
            "mutate.vesting_claim.root.2.1.0.1:wrong_kind": "user",
            "mutate.vesting_claim.root.2.1:wrong_tag": "user",
            "mutate.vesting_claim.root.2:wrong_tag": "purpose",
            "mutate.vesting_claim.root.2:missing_field": "ledger",
            "mutate.vesting_claim.root.2.0:wrong_tag": "ledger",
            "mutate.vesting_claim.root.0.8:missing_field": "ledger",
            "mutate.vesting_claim.root:wrong_kind": "ledger",
        }
        for name, subject in samples.items():
            self.assertEqual(row_subject(name), subject, name)


def _flagged(rows: list[dict], flag: str) -> dict:
    return document(
        "locked",
        rows,
        compile_argv=["compiler", "compile", "src", "-o", "out.uplc", flag],
    )


class UncheckedCompareTest(unittest.TestCase):
    def test_default_compare_still_rejects_a_fault_kind(self) -> None:
        before = document("locked", [row(DATUM, "reject", "check")])
        after = document("locked", [row(DATUM, "reject", "evaluator")])
        flips = compare_matrices(before, after)
        self.assertEqual(len(flips), 1)
        self.assertEqual(flips[0]["change"], "reject_kind")

    def test_ledger_row_is_reported_and_datum_row_is_a_flip(self) -> None:
        before = document(
            "locked",
            [row(LEDGER, "reject", "check"), row(DATUM, "reject", "check"), row(REDEEMER, "reject", "check")],
        )
        after = _flagged(
            [row(LEDGER, "accept"), row(DATUM, "accept"), row(REDEEMER, "reject", "check")],
            "--unchecked=ledger-context",
        )
        flips, reported = unchecked_compare(before, after)
        self.assertEqual([item["name"] for item in flips], [DATUM])
        self.assertEqual([item["name"] for item in reported], [LEDGER])
        self.assertEqual(reported[0]["subject"], "ledger")

    def test_purpose_off_does_not_waive_a_ledger_row(self) -> None:
        before = document("locked", [row(PURPOSE, "reject", "check"), row(LEDGER, "reject", "check")])
        after = _flagged(
            [row(PURPOSE, "accept"), row(LEDGER, "accept")],
            "--unchecked=purpose",
        )
        flips, reported = unchecked_compare(before, after)
        self.assertEqual([item["name"] for item in reported], [PURPOSE])
        self.assertEqual([item["name"] for item in flips], [LEDGER])

    def test_fault_guards_allow_only_check_to_evaluator(self) -> None:
        before = document(
            "locked",
            [
                row(DATUM, "reject", "check"),
                row(REDEEMER, "reject", "evaluator"),
                row("accept.vesting_claim", "accept"),
            ],
        )
        after = _flagged(
            [
                row(DATUM, "reject", "evaluator"),
                row(REDEEMER, "reject", "check"),
                row("accept.vesting_claim", "reject", "evaluator"),
            ],
            "--unchecked=fault-guards",
        )
        flips, reported = unchecked_compare(before, after)
        self.assertEqual(reported, [])
        self.assertEqual(
            [item["name"] for item in flips],
            [REDEEMER, "accept.vesting_claim"],
        )

    def test_checked_all_compares_the_ledger_row(self) -> None:
        before = document("locked", [row(REFERENCE, "reject", "check")])
        after = document(
            "locked",
            [row(REFERENCE, "accept")],
            compile_argv=[
                "compiler",
                "compile",
                "src",
                "-o",
                "out.uplc",
                "--unchecked=ledger-context",
                "--checked=all",
            ],
        )
        flips, reported = unchecked_compare(before, after)
        self.assertEqual(reported, [])
        self.assertEqual([item["name"] for item in flips], [REFERENCE])


class UncheckedEqualTest(unittest.TestCase):
    def test_user_rows_must_match_and_ledger_rows_are_reported(self) -> None:
        flag = ["compiler", "compile", "src", "-o", "out.uplc", "--unchecked=ledger-context,purpose"]
        shared = [
            row(DATUM, "reject", "check"),
            row(REDEEMER, "accept"),
            row("malformed.datum_tag_1", "reject", "check"),
        ]
        reference = document(
            "locked-fc01-cabol",
            shared + [row(LEDGER, "reject", "check"), row(PURPOSE, "reject", "check")],
            compile_argv=flag,
        )
        other = document(
            "locked-fc01-karda",
            shared + [row(LEDGER, "accept"), row(PURPOSE, "accept")],
            compile_argv=flag,
        )
        document_both = {
            "cases": reference["cases"] + other["cases"],
            "pluc_version": "test",
            "parameters_sha256": "abc",
        }
        status, text, payload = equal_cases(
            document_both,
            ["locked-fc01-cabol", "locked-fc01-karda"],
            "locked-fc01-cabol",
            "unchecked",
        )
        self.assertEqual(status, 0)
        self.assertIn("reported locked-fc01-karda " + LEDGER, text)
        self.assertIn("reported locked-fc01-karda " + PURPOSE, text)
        self.assertIn("all compared rows equal to locked-fc01-cabol", text)
        self.assertEqual(payload["results"][0]["count"], 0)
        self.assertEqual(len(payload["results"][0]["reported"]), 2)

    def test_a_user_kind_difference_fails(self) -> None:
        flag = ["compiler", "compile", "src", "-o", "out.uplc", "--unchecked=fault-guards"]
        left = document("locked-fc01-cabol", [row(DATUM, "reject", "evaluator")], compile_argv=flag)
        right = document("locked-fc01-pascard", [row(DATUM, "reject", "check")], compile_argv=flag)
        status, text, _payload = equal_cases(
            {"cases": left["cases"] + right["cases"], "pluc_version": "test", "parameters_sha256": "abc"},
            ["locked-fc01-cabol", "locked-fc01-pascard"],
            "locked-fc01-cabol",
            "unchecked",
        )
        self.assertEqual(status, 1)
        self.assertIn("reject/evaluator -> reject/check", text)

    def test_different_classes_are_an_input_error(self) -> None:
        left = document(
            "locked-fc01-cabol",
            [row(DATUM, "reject", "check")],
            compile_argv=["c", "compile", "s", "-o", "o", "--unchecked=ledger-context"],
        )
        right = document(
            "locked-fc01-pascard",
            [row(DATUM, "reject", "check")],
            compile_argv=["c", "compile", "s", "-o", "o", "--unchecked=purpose"],
        )
        status, text, payload = equal_cases(
            {"cases": left["cases"] + right["cases"], "pluc_version": "test", "parameters_sha256": "abc"},
            ["locked-fc01-cabol", "locked-fc01-pascard"],
            "locked-fc01-cabol",
            "unchecked",
        )
        self.assertEqual(status, 2)
        self.assertIn("check classes differ", text)
        self.assertIsNone(payload)


class UncheckedCliTest(unittest.TestCase):
    def test_compare_profile_prints_reported_rows(self) -> None:
        before = document("locked", [row(LEDGER, "reject", "check"), row(DATUM, "reject", "check")])
        after = _flagged(
            [row(LEDGER, "accept"), row(DATUM, "reject", "check")],
            "--unchecked=ledger-context",
        )
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            base = root / "base.json"
            changed = root / "changed.json"
            base.write_text(json.dumps(before), encoding="utf-8")
            changed.write_text(json.dumps(after), encoding="utf-8")
            stdout = StringIO()
            stderr = StringIO()
            old_out, old_err = sys.stdout, sys.stderr
            try:
                sys.stdout, sys.stderr = stdout, stderr
                code = main(["compare", "--profile", "unchecked", str(base), str(changed)])
            finally:
                sys.stdout, sys.stderr = old_out, old_err
        self.assertEqual(code, 0)
        self.assertEqual(json.loads(stdout.getvalue()), [])
        self.assertIn("reported locked " + LEDGER, stderr.getvalue())
        self.assertIn("1 row reported, not compared", stderr.getvalue())
        self.assertIn("no flips", stderr.getvalue())


if __name__ == "__main__":
    unittest.main()
