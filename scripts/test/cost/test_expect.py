"""expect mode checks the declared verdict of each selected context."""

from __future__ import annotations

import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.guard import MUTATION_GENERATOR, expect_cases, main
from cost.manifest import cases


REPO = Path(__file__).resolve().parents[3]
SOURCE = "a" * 64
CONTEXT = "b" * 64
CASE = "rewarding-pascard"


def document(rows: list[dict], case_id: str = CASE, **overrides: object) -> dict:
    case = {
        "case_id": case_id,
        "status": "measured",
        "source_sha256": SOURCE,
        "pluc_version": "test",
        "parameters_sha256": "abc",
        "mutation_depth": 0,
        "mutation_generator": MUTATION_GENERATOR,
        "rows": rows,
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


def declared_rows() -> list[dict]:
    return [
        row("accept.reward_pascard", "accept"),
        row("reject.reward_pascard_spending", "reject", "check"),
        row("reject.reward_pascard_other", "reject", "check"),
        row("purpose.minting", "reject", "check"),
        row("mutate.reward_pascard.root:wrong_tag", "accept"),
    ]


class ExpectCasesTest(unittest.TestCase):
    def test_declared_verdicts_hold(self) -> None:
        status, text = expect_cases(document(declared_rows()), [CASE])
        self.assertEqual(status, 0, text)
        self.assertIn(f"{CASE}: declared verdicts hold", text)
        self.assertIn("1 case matches declared verdicts", text)

    def test_accept_that_rejects_exits_1(self) -> None:
        rows = declared_rows()
        rows[0] = row("accept.reward_pascard", "reject", "check")
        status, text = expect_cases(document(rows), [CASE])
        self.assertEqual(status, 1, text)
        self.assertIn("accept.reward_pascard expected accept, got reject/check", text)

    def test_control_that_accepts_exits_1(self) -> None:
        rows = declared_rows()
        rows[1] = row("reject.reward_pascard_spending", "accept")
        status, text = expect_cases(document(rows), [CASE])
        self.assertEqual(status, 1, text)
        self.assertIn("expected reject, got accept/None", text)

    def test_missing_row_exits_2(self) -> None:
        rows = [row("accept.reward_pascard", "accept")]
        status, text = expect_cases(document(rows), [CASE])
        self.assertEqual(status, 2, text)
        self.assertIn("missing row reject.reward_pascard_spending", text)

    def test_experiment_error_exits_2(self) -> None:
        status, text = expect_cases(
            document([], status="error", error="compile", diagnostic="boom"),
            [CASE],
        )
        self.assertEqual(status, 2, text)
        self.assertIn("boom", text)

    def test_unknown_case_is_refused(self) -> None:
        with self.assertRaises(SystemExit) as caught:
            expect_cases(document(declared_rows()), ["not-a-case"])
        self.assertIn("unknown case", str(caught.exception))

    def test_unreadable_matrix_exits_2(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            missing = Path(raw) / "missing.json"
            code = main(["expect", str(missing), "--case", CASE])
            self.assertEqual(code, 2)

    def test_manifest_names_the_five_programs(self) -> None:
        by_id = {case.id: case for case in cases()}
        expected = {
            "rewarding-cabol": "test/contracts/blaster_stake_credential_key_hash_accepts_theorem_test.cabol",
            "rewarding-pascard": "scripts/cost/programs/rewarding.pascard",
            "rewarding-adabasic": "scripts/cost/programs/rewarding.abas",
            "rewarding-karda": "scripts/cost/programs/rewarding.karda",
            "rewarding-cardalog": "scripts/cost/programs/rewarding.clog",
        }
        for case_id, source in expected.items():
            case = by_id[case_id]
            self.assertEqual(case.source, source)
            self.assertEqual(len(case.accepting), 1)
            self.assertGreaterEqual(len(case.rejecting), 2)
            self.assertTrue((REPO / source).is_file(), source)


def _executable(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IEXEC)


class ExpectMatrixTest(unittest.TestCase):
    """A fake compiler and evaluator drive expect through the matrix command."""

    def test_fake_evaluator_matches_the_declared_rows(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            pluc = root / "pluc"
            _executable(
                pluc,
                "#!/usr/bin/env python3\n"
                "import sys\n"
                "args = sys.argv[1:]\n"
                "if '--version' in args:\n"
                "    sys.stdout.write('pluc version test\\n')\n"
                "    raise SystemExit(0)\n"
                "if '--echo' in args:\n"
                "    sys.stdout.buffer.write(b'FLATDATA')\n"
                "    raise SystemExit(0)\n"
                "arg = args[args.index('--arg') + 1]\n"
                "marker = '72727272727272727272727272727272727272727272727272727272'\n"
                "if marker in arg:\n"
                "    sys.stdout.write('(program 1.1.0 (con unit ()))\\n({cpu: 10 | mem: 20})\\n')\n"
                "    raise SystemExit(0)\n"
                "sys.stderr.write('file.uplc:1:1: Evaluation error: Encountered error term\\n')\n"
                "raise SystemExit(1)\n",
            )
            compiler = root / "pascard"
            _executable(
                compiler,
                "#!/bin/sh\n"
                "out=\n"
                "prev=\n"
                'for arg in "$@"; do\n'
                '  if [ "$prev" = "-o" ]; then out="$arg"; fi\n'
                '  prev="$arg"\n'
                "done\n"
                "printf '%s\\n' '(program 1.1.0 (lam x (con unit ())))' > \"$out\"\n",
            )
            source = root / "rewarding.pascard"
            source.write_text("purpose rewarding;\n", encoding="utf-8")
            out = root / "matrix.json"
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
                    CASE,
                    "--accepting",
                    "reward_pascard",
                    "--rejecting",
                    "reward_pascard_spending",
                    "--rejecting",
                    "reward_pascard_other",
                    "--depth",
                    "0",
                    "--pluc",
                    str(pluc),
                    "--out",
                    str(out),
                    "--work",
                    str(root / "work"),
                ]
            )
            self.assertEqual(code, 0, out.read_text(encoding="utf-8")[:500])
            status = main(["expect", str(out), "--case", CASE])
            self.assertEqual(status, 0)


def _recipe() -> str:
    lines = (REPO / "Makefile").read_text(encoding="utf-8").splitlines()
    start = next(
        index for index, line in enumerate(lines) if line.startswith("test-cost-rewarding-accept:")
    )
    body = []
    for line in lines[start + 1 :]:
        if not line.startswith("\t"):
            break
        body.append(line[1:])
    return "\n".join(body)


class RewardingAcceptTargetTest(unittest.TestCase):
    def test_recipe_checks_expect_and_is_part_of_make_test(self) -> None:
        text = (REPO / "Makefile").read_text(encoding="utf-8")
        self.assertIn(
            "test-cost-rewarding-accept: ## Check one REWARDING accept and its controls "
            "per language",
            text,
        )
        # `make test` runs the target once (ruling 13, with round 2).
        invocation = "\t@$(MAKE) --no-print-directory test-cost-rewarding-accept"
        lines = text.splitlines()
        start = next(index for index, line in enumerate(lines) if line.startswith("test:"))
        make_test = []
        for line in lines[start + 1 :]:
            if not line.startswith("\t"):
                break
            make_test.append(line)
        self.assertIn(invocation, make_test)
        for line in lines:
            if "test-cost-rewarding-accept" not in line:
                continue
            self.assertTrue(
                line.startswith(".PHONY:")
                or line.startswith("test-cost-rewarding-accept:")
                or line == invocation
                or line.lstrip().startswith("#"),
                line,
            )
        recipe = _recipe()
        self.assertIn("mktemp -d", recipe)
        self.assertIn("trap 'status=$$?; rm -rf \"$$work\"; exit $$status' EXIT", recipe)
        self.assertIn("--bindir _build/install/default/bin", recipe)
        self.assertNotIn("--pluc", recipe)
        self.assertLess(recipe.index("guard.py matrix"), recipe.index("guard.py expect"))
        for case_id in (
            "rewarding-cabol",
            "rewarding-pascard",
            "rewarding-adabasic",
            "rewarding-karda",
            "rewarding-cardalog",
        ):
            self.assertEqual(recipe.count("--case " + case_id), 2)
        printed = subprocess.run(
            ["make", "-n", "--no-print-directory", "-C", str(REPO), "test-cost-rewarding-accept"],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(printed.returncode, 0, printed.stderr)
        self.assertIn("guard.py expect", printed.stdout)
        self.assertNotIn("$$", printed.stdout)
        test_line = next(line for line in text.splitlines() if line.startswith("test:"))
        self.assertNotIn("test-cost-rewarding-accept", test_line)


if __name__ == "__main__":
    unittest.main()
