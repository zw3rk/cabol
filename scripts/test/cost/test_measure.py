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


SILENT = "#!/bin/sh\nexit 0\n"

CARDALOG_COMPILER = """#!/bin/sh
prev=""
for arg in "$@"; do
  case "$prev" in
    --out|--compact-out|--map|--fingerprint|--blueprint)
      printf '%s\\n' '(program 1.1.0 (lam x (con unit ())))' > "$arg"
      ;;
  esac
  prev="$arg"
done
"""

PARAMETERS = {
    "path": "parameters.json",
    "sha256": "abc",
    "priceMemory": "0.05",
    "priceSteps": "0.01",
    "txFeePerByte": 2,
    "minFeeRefScriptCostPerByte": 3,
}


class StaleWorkTest(unittest.TestCase):
    def _parameters(self) -> dict:
        return dict(PARAMETERS)

    def _install_context(self) -> None:
        from cost import contexts

        contexts.NAMED_CONTEXTS["test_ok"] = lambda: contexts.Integer(0)

    def _remove_context(self) -> None:
        from cost import contexts

        contexts.NAMED_CONTEXTS.pop("test_ok", None)

    def test_reused_directory_does_not_keep_stale_uplc(self) -> None:
        """Exit 0 without a new file is an experiment error, not the old script."""
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            bindir = root / "bin"
            bindir.mkdir()
            write_executable(bindir / "cabol", SILENT)
            write_executable(root / "pluc", PLUC)
            work = root / "work"
            work.mkdir()
            seeded = work / "stale.uplc"
            seeded.write_text("(program 1.1.0 (lam ctx (con unit ())))\n", encoding="utf-8")
            case = Case(
                id="stale",
                language="cabol",
                source="unused.cabol",
                compiler="cabol",
                accepting=("test_ok",),
            )
            self._install_context()
            try:
                rows = measure.measure_case(
                    case,
                    bindir=bindir,
                    work=work,
                    pluc=str(root / "pluc"),
                    version="pluc version 9.9.9",
                    parameters=self._parameters(),
                    root=root,
                )
            finally:
                self._remove_context()
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["verdict"], "error")
            self.assertEqual(rows[0]["error"], "compile")
            self.assertIsNone(rows[0]["cpu"])
            self.assertIsNone(rows[0]["uplc_sha256"])
            self.assertFalse(seeded.exists())

    def test_cardalog_profile_requires_every_sidecar(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            bindir = root / "bin"
            bindir.mkdir()
            write_executable(bindir / "cardalog", SILENT)
            write_executable(root / "pluc", PLUC)
            work = root / "work"
            work.mkdir()
            names = (
                "stale-cdl.uplc",
                "stale-cdl.uplc.compact",
                "stale-cdl.uplc.map",
                "stale-cdl.uplc.fp",
                "stale-cdl.uplc.bp",
            )
            for name in names:
                (work / name).write_text("stale\n", encoding="utf-8")
            case = Case(
                id="stale-cdl",
                language="cardalog",
                source="unused.clog",
                compiler="cardalog",
                accepting=("test_ok",),
                profile="cardalog-source",
            )
            self._install_context()
            try:
                rows = measure.measure_case(
                    case,
                    bindir=bindir,
                    work=work,
                    pluc=str(root / "pluc"),
                    version="pluc version 9.9.9",
                    parameters=self._parameters(),
                    root=root,
                )
            finally:
                self._remove_context()
            self.assertEqual(rows[0]["verdict"], "error")
            self.assertEqual(rows[0]["error"], "compile")
            self.assertIsNone(rows[0]["cpu"])
            for name in names:
                self.assertFalse((work / name).exists(), name)

            write_executable(bindir / "cardalog", CARDALOG_COMPILER)
            self._install_context()
            try:
                rows = measure.measure_case(
                    case,
                    bindir=bindir,
                    work=work,
                    pluc=str(root / "pluc"),
                    version="pluc version 9.9.9",
                    parameters=self._parameters(),
                    root=root,
                )
            finally:
                self._remove_context()
            self.assertEqual(rows[0]["verdict"], "accept")
            self.assertEqual(rows[0]["cpu"], 10)
            for name in names:
                self.assertGreater((work / name).stat().st_size, 0, name)


class PathCompilerTest(unittest.TestCase):
    def test_path_resolution_hashes_the_compiler_that_ran(self) -> None:
        """A cwd file of the same name is not the compiler, and a missing local file is not a null digest."""
        from cost import contexts
        from cost.evaluate import file_sha256

        contexts.NAMED_CONTEXTS["test_ok"] = lambda: contexts.Integer(0)
        old_cwd = Path.cwd()
        old_path = os.environ.get("PATH", "")
        try:
            with tempfile.TemporaryDirectory() as raw:
                root = Path(raw)
                bindir = root / "bin"
                bindir.mkdir()
                real = bindir / "cabol"
                write_executable(real, COMPILER)
                write_executable(root / "pluc", PLUC)
                decoy_dir = root / "cwd"
                decoy_dir.mkdir()
                decoy = decoy_dir / "cabol"
                write_executable(decoy, "#!/bin/sh\nexit 1\n")
                case = Case(
                    id="pathc",
                    language="cabol",
                    source="unused.cabol",
                    compiler="cabol",
                    accepting=("test_ok",),
                )
                os.chdir(decoy_dir)
                python_dir = str(Path(sys.executable).resolve().parent)
                os.environ["PATH"] = str(bindir) + os.pathsep + python_dir
                work = root / "work"
                work.mkdir()
                rows = measure.measure_case(
                    case,
                    bindir=None,
                    work=work,
                    pluc=str(root / "pluc"),
                    version="pluc version 9.9.9",
                    parameters=dict(PARAMETERS),
                    root=decoy_dir,
                )
                self.assertEqual(rows[0]["verdict"], "accept")
                self.assertEqual(rows[0]["compiler_sha256"], file_sha256(real))
                self.assertNotEqual(rows[0]["compiler_sha256"], file_sha256(decoy))
                self.assertEqual(rows[0]["compiler_path"], str(real.resolve()))
                self.assertEqual(rows[0]["compile_argv"][0], str(real.resolve()))
                from cost.guard import compile_one

                produced, err, argv, compiler, _code = compile_one(
                    case, bindir=None, work=work, root=decoy_dir
                )
                self.assertEqual(err, "")
                self.assertEqual(produced, work / "pathc.uplc")
                self.assertEqual(compiler, real.resolve())
                self.assertEqual(argv[0], str(real.resolve()))

                empty = root / "empty"
                empty.mkdir()
                os.chdir(empty)
                work2 = root / "work2"
                work2.mkdir()
                rows = measure.measure_case(
                    case,
                    bindir=None,
                    work=work2,
                    pluc=str(root / "pluc"),
                    version="pluc version 9.9.9",
                    parameters=dict(PARAMETERS),
                    root=empty,
                )
                self.assertFalse((empty / "cabol").exists())
                self.assertEqual(rows[0]["verdict"], "accept")
                self.assertEqual(rows[0]["compiler_sha256"], file_sha256(real))
                self.assertEqual(rows[0]["compile_argv"][0], str(real.resolve()))

                os.environ["PATH"] = str(empty)
                work3 = root / "work3"
                work3.mkdir()
                rows = measure.measure_case(
                    case,
                    bindir=None,
                    work=work3,
                    pluc=str(root / "pluc"),
                    version="pluc version 9.9.9",
                    parameters=dict(PARAMETERS),
                    root=empty,
                )
                self.assertEqual(rows[0]["verdict"], "error")
                self.assertEqual(rows[0]["error"], "missing_tool")
                self.assertIsNone(rows[0]["cpu"])
        finally:
            os.chdir(old_cwd)
            os.environ["PATH"] = old_path
            contexts.NAMED_CONTEXTS.pop("test_ok", None)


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
