"""Compare mode catches a planted flip in each direction."""

from __future__ import annotations

import json
import signal
import stat
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.contexts import context_digest, vesting_context
from cost.guard import MUTATION_GENERATOR, build_matrix, compare_matrices, main
from cost.manifest import cases
from cost import measure


SOURCE = "a" * 64
OTHER_SOURCE = "c" * 64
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
    }
    case.update(overrides)
    return {
        "cases": [case],
        "pluc_version": "test",
        "parameters_sha256": "abc",
    }


def row(name: str, verdict: str, kind: str | None = None, *, digest: str = CONTEXT) -> dict:
    return {
        "name": name,
        "verdict": verdict,
        "reject_kind": kind,
        "context_sha256": digest,
    }


class CompareTest(unittest.TestCase):
    def test_identical_matrices_pass(self) -> None:
        rows = [
            row("accept.vesting_claim", "accept"),
            row("reject.vesting_early", "reject", "check"),
        ]
        flips = compare_matrices(document("a", rows), document("a", rows))
        self.assertEqual(flips, [])

    def test_accept_to_reject_is_a_flip(self) -> None:
        before = document("a", [row("purpose.spending", "accept")])
        after = document("a", [row("purpose.spending", "reject", "check")])
        flips = compare_matrices(before, after)
        self.assertEqual(len(flips), 1)
        self.assertEqual(flips[0]["baseline"], "accept")
        self.assertEqual(flips[0]["changed"], "reject")

    def test_reject_to_accept_is_a_flip(self) -> None:
        before = document("a", [row("malformed.datum_extra_field", "reject", "check")])
        after = document("a", [row("malformed.datum_extra_field", "accept")])
        flips = compare_matrices(before, after)
        self.assertEqual(flips[0]["baseline"], "reject")
        self.assertEqual(flips[0]["changed"], "accept")

    def test_reject_kind_change_fails_the_gate(self) -> None:
        before = document("a", [row("x", "reject", "check")])
        after = document("a", [row("x", "reject", "evaluator")])
        flips = compare_matrices(before, after)
        self.assertEqual(len(flips), 1)
        self.assertEqual(flips[0]["change"], "reject_kind")
        self.assertEqual(flips[0]["baseline"], "reject")
        self.assertEqual(flips[0]["changed"], "reject")
        self.assertEqual(flips[0]["baseline_reject_kind"], "check")
        self.assertEqual(flips[0]["changed_reject_kind"], "evaluator")

    def test_cli_exit_codes(self) -> None:
        same = document("a", [row("x", "accept")])
        flipped = document("a", [row("x", "reject", "evaluator")])
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            baseline = root / "base.json"
            changed = root / "changed.json"
            baseline.write_text(json.dumps(same), encoding="utf-8")
            changed.write_text(json.dumps(same), encoding="utf-8")
            self.assertEqual(main(["compare", str(baseline), str(changed)]), 0)
            changed.write_text(json.dumps(flipped), encoding="utf-8")
            out = root / "flips.json"
            self.assertEqual(
                main(["compare", str(baseline), str(changed), "--out", str(out)]),
                1,
            )
            flips = json.loads(out.read_text(encoding="utf-8"))
            self.assertEqual(flips[0]["name"], "x")


class CoverageTest(unittest.TestCase):
    def test_empty_matrices_are_refused(self) -> None:
        empty = {"cases": [], "pluc_version": "test", "parameters_sha256": "abc"}
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(empty, empty)
        self.assertIn("empty matrix", str(caught.exception))

    def test_unknown_selector_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            out = Path(raw) / "matrix.json"
            with self.assertRaises(SystemExit) as caught:
                main(["matrix", "--case", "NOT-A-CASE", "--out", str(out)])
        self.assertIn("unknown case: NOT-A-CASE", str(caught.exception))
        self.assertFalse(out.exists())

    def test_unknown_measure_selector_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            out = Path(raw) / "costs.json"
            with self.assertRaises(SystemExit) as caught:
                measure.main(["--case", "NOT-A-CASE", "--out", str(out)])
        self.assertIn("unknown case: NOT-A-CASE", str(caught.exception))

    def test_different_single_case_ids_are_not_paired(self) -> None:
        left = document("deleted-pascard", [row("x", "accept")])
        right = document("locked-fc01-pascard", [row("x", "accept")])
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(left, right)
        self.assertIn("do not name the same cases", str(caught.exception))

    def test_explicit_pair_compares_and_still_checks_the_source(self) -> None:
        left = document("deleted-pascard", [row("x", "reject", "check")])
        right = document("locked-fc01-pascard", [row("x", "accept")])
        flips = compare_matrices(left, right, pairs=[("deleted-pascard", "locked-fc01-pascard")])
        self.assertEqual(flips[0]["change"], "verdict")
        right["cases"][0]["source_sha256"] = OTHER_SOURCE
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(left, right, pairs=[("deleted-pascard", "locked-fc01-pascard")])
        self.assertIn("source digest differs", str(caught.exception))

    def test_removed_context_is_a_coverage_error(self) -> None:
        before = document("a", [row("yes", "accept"), row("no", "reject", "check")])
        after = document("a", [row("yes", "accept")])
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, after)
        self.assertIn("context names differ", str(caught.exception))

    def test_removed_case_is_refused(self) -> None:
        before = document("a", [row("x", "accept")])
        after = document("b", [row("x", "accept")])
        # A second case on the baseline, absent from the changed side.
        before["cases"].append(document("b", [row("x", "accept")])["cases"][0])
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, after)
        self.assertIn("do not name the same cases", str(caught.exception))

    def test_duplicate_context_name_hides_nothing(self) -> None:
        rows = [row("no", "reject", "check"), row("no", "accept")]
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(document("a", rows), document("a", rows))
        self.assertIn("duplicate context name", str(caught.exception))

    def test_duplicate_case_id_is_refused(self) -> None:
        doc = document("a", [row("x", "accept")])
        doc["cases"].append(document("a", [row("x", "reject", "check")])["cases"][0])
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(doc, document("a", [row("x", "accept")]))
        self.assertIn("duplicate case id", str(caught.exception))

    def test_changed_context_bytes_fail_before_verdicts(self) -> None:
        low = context_digest(vesting_context(lower=2000))
        high = context_digest(vesting_context(lower=3000))
        self.assertNotEqual(low, high)
        before = document("locked-fc01-pascard", [row("accept.vesting_claim", "accept", digest=low)])
        after = document("locked-fc01-pascard", [row("accept.vesting_claim", "accept", digest=high)])
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, after)
        self.assertIn("context content differs", str(caught.exception))

    def test_parameter_and_evaluator_changes_are_refused(self) -> None:
        before = document("a", [row("x", "accept")])
        changed_parameters = document("a", [row("x", "accept")], parameters_sha256="changed")
        changed_parameters["parameters_sha256"] = "changed"
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, changed_parameters)
        self.assertIn("parameter digest differs", str(caught.exception))
        changed_evaluator = document("a", [row("x", "accept")], pluc_version="other")
        changed_evaluator["pluc_version"] = "other"
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, changed_evaluator)
        self.assertIn("evaluator version differs", str(caught.exception))

    def test_mutation_configuration_must_match(self) -> None:
        before = document("a", [row("x", "accept")])
        after = document("a", [row("x", "accept")], mutation_depth=1)
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(before, after)
        self.assertIn("mutation configuration differs", str(caught.exception))

    def test_compiler_and_uplc_digests_may_differ(self) -> None:
        before = document("a", [row("x", "accept")])
        after = document(
            "a",
            [row("x", "accept")],
            compiler_sha256="1" * 64,
            uplc_sha256="2" * 64,
        )
        self.assertEqual(compare_matrices(before, after), [])

    def test_matrix_records_a_changed_context(self) -> None:
        case = next(item for item in cases() if item.id == "locked-fc01-pascard")
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            pluc = root / "pluc"
            pluc.write_text(
                "#!/usr/bin/env python3\n"
                "import sys\n"
                "args = sys.argv[1:]\n"
                "if '--version' in args:\n"
                "    sys.stdout.write('pluc version test\\n')\n"
                "    raise SystemExit(0)\n"
                "if '--echo' in args:\n"
                "    sys.stdout.buffer.write(b'FLATDATA')\n"
                "    raise SystemExit(0)\n"
                "sys.stdout.write('(program 1.1.0 (con unit ()))\\n({cpu: 10 | mem: 20})\\n')\n"
                "raise SystemExit(0)\n",
                encoding="utf-8",
            )
            pluc.chmod(pluc.stat().st_mode | stat.S_IEXEC)
            uplc = root / "script.uplc"
            uplc.write_text("(program 1.1.0 (lam ctx (con unit ())))\n", encoding="utf-8")
            kwargs = dict(
                pluc=str(pluc),
                version="pluc version test",
                compiler=pluc,
                argv=["compile"],
                compile_error="",
                parameters_sha="abc",
                max_depth=0,
            )
            from cost import contexts

            saved = contexts.NAMED_CONTEXTS["vesting_claim"]
            try:
                first = build_matrix(case, uplc, **kwargs)
                contexts.NAMED_CONTEXTS["vesting_claim"] = lambda: contexts.vesting_context(lower=3000)
                second = build_matrix(case, uplc, **kwargs)
            finally:
                contexts.NAMED_CONTEXTS["vesting_claim"] = saved
        self.assertNotEqual(first, second)
        left = {"cases": [first], "pluc_version": "pluc version test", "parameters_sha256": "abc"}
        right = {"cases": [second], "pluc_version": "pluc version test", "parameters_sha256": "abc"}
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(left, right)
        self.assertIn("context content differs", str(caught.exception))


def _executable(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IEXEC)


class CompileReturnCodeTest(unittest.TestCase):
    """The matrix stores the compiler process status from a real failure."""

    def test_failed_compile_keeps_the_process_status(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            pluc = root / "pluc"
            _executable(
                pluc,
                "#!/usr/bin/env python3\n"
                "import sys\n"
                "if '--version' in sys.argv:\n"
                "    sys.stdout.write('pluc version test\\n')\n"
                "    raise SystemExit(0)\n"
                "raise SystemExit(2)\n",
            )
            source = root / "source.pascard"
            source.write_text("source\n", encoding="utf-8")
            exit_seven = root / "exit7.py"
            _executable(
                exit_seven,
                "#!/usr/bin/env python3\n"
                "import sys\n"
                "sys.stderr.write('deliberate compile failure\\n')\n"
                "raise SystemExit(7)\n",
            )
            silent = root / "silent.py"
            _executable(silent, "#!/usr/bin/env python3\nraise SystemExit(0)\n")
            signaled = root / "signal.sh"
            _executable(signaled, "#!/bin/sh\nkill -TERM $$\n")

            failed = self._matrix(root, source, exit_seven, pluc, "exit7")
            self.assertEqual(failed["returncode"], 7)
            self.assertEqual(failed["diagnostic"], "deliberate compile failure\n")
            with self.assertRaises(SystemExit) as caught:
                main(["compare", str(root / "exit7.json"), str(root / "exit7.json")])
            self.assertIn("experiment error", str(caught.exception))

            quiet = self._matrix(root, source, silent, pluc, "silent")
            self.assertEqual(quiet["returncode"], 0)
            self.assertEqual(quiet["diagnostic"], "compiler exited 0 without writing the output")

            killed = self._matrix(root, source, signaled, pluc, "signal")
            self.assertEqual(killed["returncode"], -signal.SIGTERM)

            missing = self._matrix(root, source, root / "absent-compiler", pluc, "missing")
            self.assertEqual(missing["error"], "missing_tool")
            self.assertIsNone(missing["returncode"])

    def _matrix(self, root: Path, source: Path, compiler: Path, pluc: Path, name: str) -> dict:
        out = root / f"{name}.json"
        code = main(
            [
                "matrix",
                "--source",
                str(source),
                "--binary",
                str(compiler),
                "--compiler",
                "pascard",
                "--language",
                "pascard",
                "--id",
                "control",
                "--accepting",
                "vesting_claim",
                "--pluc",
                str(pluc),
                "--out",
                str(out),
                "--work",
                str(root / f"{name}.work"),
            ]
        )
        self.assertEqual(code, 1)
        case = json.loads(out.read_text(encoding="utf-8"))["cases"][0]
        self.assertEqual(case["status"], "error")
        self.assertEqual(case["rows"], [])
        return case


if __name__ == "__main__":
    unittest.main()
