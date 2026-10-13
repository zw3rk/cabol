"""Experiment failures are not script rejections."""

from __future__ import annotations

import stat
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.evaluate import classify, evaluate_arg
from cost.guard import build_matrix, compare_matrices
from cost.manifest import Case, cases, declared_gap
from cost.measure import measure_case


PARSE_ARGUMENT = (
    "Error parsing argument 1: <term>:1:22: Parse error: Expected data constructor name"
)
PARSE_SCRIPT = "script.uplc:1:10: Parse error: Expected VERSION but found NAME"
ERROR_TERM = "file.uplc:1:25: Evaluation error: Encountered error term"
BUILTIN_FAULT = (
    "Type mismatch: unIData((B #)) failed: expected I (integer), "
    "got major type 2 (bytestring)"
)


def _parameters() -> dict:
    return {
        "path": "parameters.json",
        "sha256": "abc",
        "priceMemory": "0.05",
        "priceSteps": "0.01",
        "txFeePerByte": 2,
        "minFeeRefScriptCostPerByte": 3,
    }


class ClassifyFailureTest(unittest.TestCase):
    def test_argument_parse_is_not_a_rejection(self) -> None:
        verdict, category, cpu, memory = classify(1, "", PARSE_ARGUMENT)
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "parse")
        self.assertIsNone(cpu)
        self.assertIsNone(memory)

    def test_script_parse_is_not_a_rejection(self) -> None:
        verdict, category, _, _ = classify(1, "", PARSE_SCRIPT)
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "parse")

    def test_error_term_is_still_a_check(self) -> None:
        self.assertEqual(classify(1, "", ERROR_TERM), ("reject", "check", None, None))

    def test_builtin_fault_is_still_a_rejection(self) -> None:
        self.assertEqual(
            classify(1, "", BUILTIN_FAULT),
            ("reject", "evaluator", None, None),
        )

    def test_other_evaluation_failure_is_a_fault_not_a_check(self) -> None:
        verdict, kind, _, _ = classify(1, "", "Evaluation error: Division by zero")
        self.assertEqual(verdict, "reject")
        self.assertEqual(kind, "evaluator")

    def test_unknown_exit_is_an_error(self) -> None:
        verdict, category, _, _ = classify(7, "", "compiler blew up")
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "unknown_exit")

    def test_signal_is_an_error(self) -> None:
        verdict, category, _, _ = classify(-9, "", "")
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "signal")


class EvaluateFailureTest(unittest.TestCase):
    def test_timeout_is_not_a_rejection(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            script = root / "sleep-pluc.py"
            script.write_text("#!/usr/bin/env python3\nimport time\ntime.sleep(5)\n", encoding="utf-8")
            script.chmod(script.stat().st_mode | stat.S_IEXEC)
            uplc = root / "term.uplc"
            uplc.write_text("(program 1.1.0 (lam ctx (error)))\n", encoding="utf-8")
            outcome = evaluate_arg(uplc, "(con data (I 0))", pluc=str(script), timeout=0.05)
        self.assertEqual(outcome["verdict"], "error")
        self.assertEqual(outcome["error"], "timeout")
        self.assertIsNone(outcome["reject_kind"])
        self.assertIsNone(outcome["returncode"])
        self.assertIn("timed out", outcome["diagnostic"])

    def test_missing_evaluator_is_an_error(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            uplc = Path(raw) / "term.uplc"
            uplc.write_text("(program 1.1.0 (lam ctx (error)))\n", encoding="utf-8")
            missing = Path(raw) / "does-not-exist"
            outcome = evaluate_arg(uplc, "(con data (I 0))", pluc=str(missing))
        self.assertEqual(outcome["verdict"], "error")
        self.assertEqual(outcome["error"], "missing_tool")
        self.assertIsNone(outcome["reject_kind"])


class ExperimentCompareTest(unittest.TestCase):
    def test_error_on_a_rejecting_row_is_not_equivalent(self) -> None:
        before = {
            "cases": [
                {
                    "case_id": "a",
                    "rows": [{"name": "no", "verdict": "reject", "reject_kind": "check"}],
                }
            ]
        }
        after = {
            "cases": [
                {
                    "case_id": "a",
                    "rows": [{"name": "no", "verdict": "error", "reject_kind": None}],
                }
            ]
        }
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, after)
        self.assertIn("not a script verdict", str(caught.exception))

    def test_two_compile_failures_do_not_compare_equal(self) -> None:
        case = Case(
            id="bad",
            language="cabol",
            source="missing.cabol",
            compiler="cabol",
            accepting=("vesting_claim",),
        )
        matrix = build_matrix(
            case,
            None,
            pluc="pluc",
            version="test",
            compiler=Path("cabol"),
            argv=[],
            compile_error="compile failed",
            parameters_sha="abc",
            max_depth=8,
        )
        self.assertEqual(matrix["status"], "error")
        self.assertEqual(matrix["rows"], [])
        self.assertNotIn("reject", str(matrix["rows"]))
        document = {"cases": [matrix]}
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(document, document)
        self.assertIn("experiment error", str(caught.exception))


class DeclaredGapTest(unittest.TestCase):
    def test_the_five_gaps_are_named(self) -> None:
        gaps = sorted(case.id for case in cases() if declared_gap(case))
        self.assertEqual(
            gaps,
            [
                "fc04-cardalog-port",
                "fc05-adabasic-cancel",
                "fc05-adabasic-claim",
                "fc06-adabasic-refund",
                "fc06-cardalog-port",
            ],
        )

    def test_a_gap_is_excluded_without_a_verdict(self) -> None:
        case = next(case for case in cases() if case.id == "fc05-adabasic-claim")
        with tempfile.TemporaryDirectory() as raw:
            rows = measure_case(
                case,
                bindir=None,
                work=Path(raw),
                pluc="missing-pluc",
                version="test",
                parameters=_parameters(),
                root=Path(raw),
            )
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["status"], "excluded")
        self.assertIsNone(rows[0]["verdict"])
        self.assertIsNone(rows[0]["reject_kind"])


if __name__ == "__main__":
    unittest.main()
