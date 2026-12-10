"""Experiment failures are not script rejections."""

from __future__ import annotations

import stat
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

import shutil
import subprocess

from cost.contexts import i, render_arg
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

    def test_case_out_of_bounds_is_a_rejection(self) -> None:
        # PV11 [Case] traps on out-of-range untrusted tags print a bare
        # diagnostic (no "Evaluation error:" prefix); fail-closed.
        verdict, kind, _, _ = classify(
            6, "", "Case out of bounds: Invalid case on builtin constant"
        )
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


class ExactResultTest(unittest.TestCase):
    def test_unit_with_one_cost_line_accepts(self) -> None:
        stdout = "(program 1.1.0 (con unit ()))\n({cpu: 64100 | mem: 500})\n"
        self.assertEqual(classify(0, stdout, ""), ("accept", None, 64100, 500))

    def test_residual_lambda_is_not_unit(self) -> None:
        stdout = "(program 1.1.0 (lam x (con unit ())))\n({cpu: 64100 | mem: 500})\n"
        self.assertEqual(classify(0, stdout, ""), ("reject", "non_unit", 64100, 500))

    def test_unit_inside_a_string_does_not_accept_or_steal_the_cost(self) -> None:
        stdout = (
            '(program 1.1.0 (con string "(con unit ()) cpu: 1 | mem: 2"))\n'
            "({cpu: 64100 | mem: 500})\n"
        )
        self.assertEqual(classify(0, stdout, ""), ("reject", "non_unit", 64100, 500))

    def test_non_unit_bytestring_keeps_the_real_cost(self) -> None:
        stdout = "(program 1.1.0 (con bytestring #))\n({cpu: 180568 | mem: 1104})\n"
        self.assertEqual(classify(0, stdout, ""), ("reject", "non_unit", 180568, 1104))

    def test_missing_cost_is_an_error(self) -> None:
        verdict, category, cpu, memory = classify(0, "(program 1.1.0 (con unit ()))\n", "")
        self.assertEqual((verdict, category), ("error", "missing_cost"))
        self.assertIsNone(cpu)
        self.assertIsNone(memory)

    def test_two_cost_lines_are_ambiguous(self) -> None:
        stdout = (
            "({cpu: 1 | mem: 2})\n"
            "(program 1.1.0 (con unit ()))\n"
            "({cpu: 100 | mem: 200})\n"
        )
        verdict, category, _, _ = classify(0, stdout, "")
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "ambiguous_cost")

    def test_a_stray_cost_like_line_is_not_a_result(self) -> None:
        stdout = (
            "cpu: 1 | mem: 2\n"
            "(program 1.1.0 (con unit ()))\n"
            "({cpu: 100 | mem: 200})\n"
        )
        verdict, category, cpu, memory = classify(0, stdout, "")
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "malformed_output")
        self.assertIsNone(cpu)
        self.assertIsNone(memory)

    def test_a_cost_only_on_stderr_is_missing(self) -> None:
        verdict, category, _, _ = classify(
            0,
            "(program 1.1.0 (con unit ()))\n",
            "({cpu: 10 | mem: 20})\n",
        )
        self.assertEqual((verdict, category), ("error", "malformed_output"))


class RealPlucResultTest(unittest.TestCase):
    def setUp(self) -> None:
        if shutil.which("pluc") is None:
            self.skipTest("pluc is not on PATH")

    def _run(self, script: str) -> dict:
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "term.uplc"
            path.write_text(script + "\n", encoding="utf-8")
            return evaluate_arg(path, render_arg(i(0)))

    def test_residual_lambda(self) -> None:
        outcome = self._run("(program 1.1.0 (lam ctx (lam x (con unit ()))))")
        self.assertEqual(outcome["verdict"], "reject")
        self.assertEqual(outcome["reject_kind"], "non_unit")
        self.assertEqual(outcome["cpu"], 64100)
        self.assertEqual(outcome["memory"], 500)

    def test_string_does_not_fabricate_acceptance(self) -> None:
        script = '(program 1.1.0 (lam ctx (con string "(con unit ()) cpu: 1 | mem: 2")))'
        outcome = self._run(script)
        self.assertEqual(outcome["verdict"], "reject")
        self.assertEqual(outcome["reject_kind"], "non_unit")
        self.assertEqual((outcome["cpu"], outcome["memory"]), (64100, 500))

    def test_argument_parse_error_is_not_a_rejection(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "term.uplc"
            path.write_text("(program 1.1.0 (lam ctx (error)))\n", encoding="utf-8")
            proc = subprocess.run(
                ["pluc", "--costs-stdout", str(path), "--arg", "(con data (Constr 0 [))"],
                capture_output=True,
                text=True,
                timeout=30,
                check=False,
            )
        # pluc exits 2 for the parse/scope/format class (pluc USAGE.md,
        # "Exit Codes"; it exited 1 for every failure before the pin of
        # 2026-10-14). classify() reads the diagnostic text, not the status.
        self.assertEqual(proc.returncode, 2)
        verdict, category, _, _ = classify(proc.returncode, proc.stdout, proc.stderr)
        self.assertEqual(verdict, "error")
        self.assertEqual(category, "parse")


class ExperimentCompareTest(unittest.TestCase):
    def test_error_on_a_rejecting_row_is_not_equivalent(self) -> None:
        identity = {
            "case_id": "a",
            "status": "measured",
            "source_sha256": "a" * 64,
            "pluc_version": "test",
            "parameters_sha256": "abc",
            "mutation_depth": 8,
            "mutation_generator": "bounded-preorder",
        }
        before = {
            "cases": [
                {
                    **identity,
                    "rows": [
                        {
                            "name": "no",
                            "verdict": "reject",
                            "reject_kind": "check",
                            "context_sha256": "b" * 64,
                        }
                    ],
                }
            ],
            "pluc_version": "test",
            "parameters_sha256": "abc",
        }
        after = {
            "cases": [
                {
                    **identity,
                    "rows": [{"name": "no", "verdict": "error", "reject_kind": None}],
                }
            ],
            "pluc_version": "test",
            "parameters_sha256": "abc",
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
    # Lane 91 r2 rewrote the FC04 cardalog port to the forward surface, so
    # fc04-cardalog-port now carries accepting/rejecting contexts and is no
    # longer a declared gap; four gaps remain (r11 re-pin, exact list kept).
    def test_the_four_gaps_are_named(self) -> None:
        gaps = sorted(case.id for case in cases() if declared_gap(case))
        self.assertEqual(
            gaps,
            [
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
        self.assertNotIn("accepts every context", rows[0]["note"] or "")
        self.assertIn("function", rows[0]["note"] or "")


if __name__ == "__main__":
    unittest.main()
