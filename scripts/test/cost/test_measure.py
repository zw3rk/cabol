"""measure.py is deterministic with a fake compiler and a fake evaluator."""

from __future__ import annotations

import json
import os
import stat
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.manifest import Case
from cost import measure


COMPILER = """#!/bin/sh
out=""
prev=""
for arg in "$@"; do
  if [ "$prev" = "-o" ]; then
    out="$arg"
  fi
  prev="$arg"
done
printf '%s\\n' '(program 1.1.0 (lam x (con unit ())))' > "$out"
"""

PLUC = """#!/usr/bin/env python3
import sys
args = sys.argv[1:]
if "--version" in args:
    sys.stdout.write("pluc version 9.9.9\\n")
    raise SystemExit(0)
if "--echo" in args and "flat" in args:
    sys.stdout.buffer.write(b"FLATDATA")
    raise SystemExit(0)
if "--arg" in args:
    arg = args[args.index("--arg") + 1]
    if "I 1" in arg:
        sys.stderr.write("file.uplc:1:1: Evaluation error: Encountered error term\\n")
        raise SystemExit(1)
    sys.stdout.write("(program 1.1.0 (con unit ()))\\n({cpu: 10 | mem: 20})\\n")
    raise SystemExit(0)
raise SystemExit(2)
"""


def write_executable(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IEXEC)


class MeasureDeterminismTest(unittest.TestCase):
    def test_two_runs_match(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            bindir = root / "bin"
            bindir.mkdir()
            write_executable(bindir / "cabol", COMPILER)
            write_executable(root / "pluc", PLUC)
            parameters = root / "parameters.json"
            parameters.write_text(
                json.dumps(
                    {
                        "executionUnitPrices": {
                            "priceMemory": "0.05",
                            "priceSteps": "0.01",
                        },
                        "txFeePerByte": 2,
                        "minFeeRefScriptCostPerByte": 3,
                    }
                ),
                encoding="utf-8",
            )
            case = Case(
                id="tiny",
                language="cabol",
                source="unused.cabol",
                compiler="cabol",
                accepting=("test_ok",),
                rejecting=("test_no",),
            )
            from cost import contexts

            contexts.NAMED_CONTEXTS["test_ok"] = lambda: contexts.Integer(0)
            contexts.NAMED_CONTEXTS["test_no"] = lambda: contexts.Integer(1)
            out = root / "costs.json"
            argv = [
                "--bindir",
                str(bindir),
                "--out",
                str(out),
                "--pluc",
                str(root / "pluc"),
                "--parameters",
                str(parameters),
                "--work",
                str(root / "work"),
            ]
            saved = measure.manifest_cases
            old_path = os.environ.get("PATH", "")
            measure.manifest_cases = lambda: [case]
            os.environ["PATH"] = str(root) + os.pathsep + old_path
            try:
                self.assertEqual(measure.main(argv), 0)
                first = out.read_bytes()
                self.assertEqual(measure.main(argv), 0)
                second = out.read_bytes()
            finally:
                measure.manifest_cases = saved
                os.environ["PATH"] = old_path
                contexts.NAMED_CONTEXTS.pop("test_ok", None)
                contexts.NAMED_CONTEXTS.pop("test_no", None)
            self.assertEqual(first, second)
            rows = json.loads(first)
            self.assertEqual([row["context_id"] for row in rows], ["test_no", "test_ok"])
            accepted = rows[1]
            self.assertEqual(accepted["verdict"], "accept")
            self.assertEqual(accepted["cpu"], 10)
            self.assertEqual(accepted["memory"], 20)
            self.assertEqual(accepted["flat_bytes"], 8)
            self.assertEqual(accepted["witness_bytes"], 10)
            self.assertEqual(accepted["fee_lovelace"], "21.1")
            self.assertEqual(accepted["fee_ref_script_lovelace"], "31.1")
            self.assertEqual(accepted["pluc_version"], "pluc version 9.9.9")
            self.assertEqual(rows[0]["verdict"], "reject")
            self.assertEqual(rows[0]["reject_kind"], "check")
            self.assertIsNone(rows[0]["cpu"])


if __name__ == "__main__":
    unittest.main()
