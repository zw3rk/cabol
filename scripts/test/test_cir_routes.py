#!/usr/bin/env python3
"""CLI integration checks for the cardano-ir-only route (legacy retired).

After legacy-cps retirement:

  * ``--backend=legacy-cps`` on compile, batch and watch fails with
    ``CABOL-BACKEND-RETIRED`` and writes no artifact;
  * the default backend and explicit ``--backend=cardano-ir`` compile
    to byte-identical UPLC and a byte-identical v3 source map, and
    batch output is byte-identical to the explicit compile;
  * the explicit cardano-ir UPLC runs under the pinned pluc on the
    real v3-bench vesting vectors (one accept, one reject);
  * the blueprint ``compiledCode`` is the double-CBOR wrap of the
    same compiled program's flat encoding (via pinned pluc);
  * the ``cps`` dump still works and compile diagnostics stay
    located (file:line:col) with no artifact on failure.

Run:
  timeout 600 python3 scripts/test/test_cir_routes.py [--exe PATH]
      [--pluc PATH]
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "scripts"))
sys.path.insert(0, str(REPO / "scripts" / "cost"))
sys.path.insert(0, str(REPO / "comparison" / "v3-bench"))

from fee import double_cbor_wrap  # noqa: E402  (scripts/cost/fee.py)

PINNED_PLUC = (
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
)
RETIRED_CODE = "CABOL-BACKEND-RETIRED"
VESTING = REPO / "comparison" / "v3-bench" / "contracts" / "cabol" / "vesting.cabol"
COPYBOOKS = REPO / "copybooks"


def _explicit_candidate(value, label):
    """An explicitly named executable must exist; never fall back."""
    if value is None or value == "":
        return None
    p = Path(value)
    if not p.is_file():
        raise AssertionError(f"explicit {label} not found: {value}")
    if not os.access(p, os.X_OK):
        raise AssertionError(f"explicit {label} not executable: {value}")
    return str(value)


def find_exe(explicit):
    got = _explicit_candidate(explicit, "cabol CLI")
    if got is not None:
        return got
    for env in ("CABOL_EXE", "CABOL_CIR_CLI"):
        got = _explicit_candidate(os.environ.get(env), f"cabol CLI ({env})")
        if got is not None:
            return got
    for cand in (REPO / "_build/default/src/cabol.exe", REPO / "src/cabol.exe"):
        if cand.is_file():
            return str(cand)
    raise AssertionError(
        "cabol.exe not built; build it or pass --exe / CABOL_EXE"
    )


def find_pluc(explicit):
    got = _explicit_candidate(explicit, "pluc")
    if got is not None:
        return got
    got = _explicit_candidate(os.environ.get("PLUC"), "pluc (PLUC)")
    if got is not None:
        return got
    got = _explicit_candidate(os.environ.get("CABOL_PLUC"), "pluc (CABOL_PLUC)")
    if got is not None:
        return got
    if Path(PINNED_PLUC).is_file():
        return PINNED_PLUC
    found = shutil.which("pluc")
    if found:
        return found
    raise AssertionError("pinned pluc unavailable (no PLUC/CABOL_PLUC, no PATH pluc)")


def classify_eval(rc, stdout=""):
    """ACCEPT only on rc 0 with an actual unit program; REJECT is rc 6."""
    if rc == 0:
        return "ACCEPT" if "(con unit ())" in " ".join((stdout or "").split()) \
            else "evaluator_error"
    if rc == 6:
        return "REJECT"
    return "evaluator_error"


class CirRoutesTest(unittest.TestCase):
    exe = None
    pluc = None

    @classmethod
    def setUpClass(cls) -> None:
        if not VESTING.is_file():
            raise AssertionError(f"missing vesting contract: {VESTING}")
        cls.tmp = tempfile.TemporaryDirectory(prefix="cir-routes-")
        cls.work = Path(cls.tmp.name)
        # Batch/watch scan a directory; give them a private copy.
        cls.src_dir = cls.work / "src"
        cls.src_dir.mkdir()
        shutil.copy(VESTING, cls.src_dir / VESTING.name)
        cls.src = cls.src_dir / VESTING.name
        # Blueprint shells out to `pluc` on PATH; pin it there.
        cls.env = dict(os.environ)
        pluc_dir = str(Path(cls.pluc).resolve().parent)
        cls.env["PATH"] = pluc_dir + os.pathsep + cls.env.get("PATH", "")

    @classmethod
    def tearDownClass(cls) -> None:
        cls.tmp.cleanup()

    def run_cli(self, args, timeout=180):
        return subprocess.run(
            [self.exe, *args], capture_output=True, text=True,
            timeout=timeout, env=self.env,
        )

    def compile_to(self, name, backend_args, source_map=False):
        uplc = self.work / f"{name}.uplc"
        args = ["compile", *backend_args, "-I", str(COPYBOOKS)]
        map_file = None
        if source_map:
            map_file = self.work / f"{name}.map"
            args += ["--source-map", "--source-map-file", str(map_file)]
        args += ["-o", str(uplc), str(self.src)]
        r = self.run_cli(args)
        return r, uplc, map_file

    def assert_retired(self, result, artifact: Path, label: str) -> None:
        combined = result.stdout + result.stderr
        self.assertNotEqual(
            result.returncode, 0,
            f"{label} accepted --backend=legacy-cps:\n{combined[-1000:]}",
        )
        self.assertIn(
            RETIRED_CODE, combined,
            f"{label} legacy-cps refusal lacks {RETIRED_CODE}:\n{combined[-1000:]}",
        )
        self.assertFalse(artifact.exists(), f"{label} wrote artifact {artifact}")

    # ---- legacy-cps retired on every backend-aware command ----

    def test_legacy_cps_compile_retired(self):
        uplc = self.work / "legacy.uplc"
        map_file = self.work / "legacy.map"
        r = self.run_cli([
            "compile", "--backend=legacy-cps", "-I", str(COPYBOOKS),
            "--source-map", "--source-map-file", str(map_file),
            "-o", str(uplc), str(self.src),
        ])
        self.assert_retired(r, uplc, "compile")
        self.assertFalse(map_file.exists(), "compile wrote a source map")

    def test_legacy_cps_batch_retired(self):
        out_dir = self.work / "batch-legacy-out"
        out_dir.mkdir()
        r = self.run_cli([
            "batch", "--backend=legacy-cps", "-I", str(COPYBOOKS),
            "--output-dir", str(out_dir), str(self.src_dir),
        ])
        self.assert_retired(r, out_dir / "vesting.uplc", "batch")
        self.assertEqual(list(out_dir.glob("*.uplc")), [],
                         "batch wrote UPLC artifacts")

    def test_legacy_cps_watch_retired(self):
        out_dir = self.work / "watch-legacy-out"
        out_dir.mkdir()
        try:
            r = self.run_cli([
                "watch", "--backend=legacy-cps",
                "--watch", str(self.src_dir),
                "--output-dir", str(out_dir),
            ], timeout=20)
        except subprocess.TimeoutExpired:
            self.fail("watch --backend=legacy-cps did not exit promptly "
                      f"(no {RETIRED_CODE} refusal before watching)")
        self.assert_retired(r, out_dir / "vesting.uplc", "watch")
        self.assertEqual(list(out_dir.glob("*.uplc")), [],
                         "watch wrote UPLC artifacts")

    # ---- default route is the cardano-ir route ----

    def test_default_equals_explicit_cardano_ir(self):
        r_def, uplc_def, map_def = self.compile_to(
            "default", [], source_map=True)
        r_exp, uplc_exp, map_exp = self.compile_to(
            "explicit", ["--backend=cardano-ir"], source_map=True)
        for label, r in (("default", r_def), ("explicit", r_exp)):
            combined = r.stdout + r.stderr
            self.assertEqual(r.returncode, 0,
                             f"{label} compile failed:\n{combined[-1000:]}")
            self.assertNotIn("CBL-CIR-FALLBACK", combined)
        self.assertEqual(uplc_def.read_bytes(), uplc_exp.read_bytes(),
                         "default and explicit cardano-ir UPLC differ")
        self.assertEqual(map_def.read_bytes(), map_exp.read_bytes(),
                         "default and explicit v3 source maps differ")
        smap = json.loads(map_def.read_text())
        self.assertEqual(smap.get("version"), 3)
        self.assertTrue(smap.get("sources"), "source map has no sources")
        self.assertTrue(smap.get("mappings"), "source map has no mappings")

    def test_batch_matches_explicit_compile(self):
        r_exp, uplc_exp, _ = self.compile_to(
            "batch-ref", ["--backend=cardano-ir"])
        self.assertEqual(r_exp.returncode, 0,
                         f"explicit compile failed:\n{r_exp.stderr[-1000:]}")
        for label, backend_args in (
            ("default", []),
            ("explicit", ["--backend=cardano-ir"]),
        ):
            with self.subTest(batch=label):
                out_dir = self.work / f"batch-{label}-out"
                out_dir.mkdir()
                r = self.run_cli([
                    "batch", *backend_args, "-I", str(COPYBOOKS),
                    "--output-dir", str(out_dir), str(self.src_dir),
                ])
                combined = r.stdout + r.stderr
                self.assertEqual(r.returncode, 0,
                                 f"batch {label} failed:\n{combined[-1000:]}")
                produced = out_dir / "vesting.uplc"
                self.assertTrue(produced.is_file(),
                                f"batch {label} wrote no vesting.uplc")
                self.assertEqual(produced.read_bytes(), uplc_exp.read_bytes(),
                                 f"batch {label} UPLC != explicit compile UPLC")

    # ---- runtime verdicts on the real vesting vectors ----

    def test_pluc_accept_and_reject_vectors(self):
        import vectors  # comparison/v3-bench/vectors.py

        cases = vectors.vesting_vectors()
        accept = next((v for v in cases if v.accept), None)
        reject = next((v for v in cases if not v.accept), None)
        self.assertIsNotNone(accept, "vesting vectors have no accept case")
        self.assertIsNotNone(reject, "vesting vectors have no reject case")

        r_exp, uplc_exp, _ = self.compile_to(
            "pluc-ref", ["--backend=cardano-ir"])
        self.assertEqual(r_exp.returncode, 0,
                         f"explicit compile failed:\n{r_exp.stderr[-1000:]}")
        for vector in (accept, reject):
            with self.subTest(vector=vector.name):
                ev = subprocess.run(
                    [self.pluc, "--timeout", "30", str(uplc_exp),
                     "--arg", vectors.C.render_arg(vector.ctx)],
                    capture_output=True, text=True, timeout=90, env=self.env,
                )
                expected = "ACCEPT" if vector.accept else "REJECT"
                self.assertEqual(
                    classify_eval(ev.returncode, ev.stdout), expected,
                    f"{vector.name}: rc={ev.returncode} "
                    f"out={ev.stdout[-300:]} err={ev.stderr[-300:]}",
                )

    # ---- blueprint compiledCode is the same program, double-CBOR wrapped ----

    def test_blueprint_compiled_code_matches_cir_flat(self):
        r_exp, uplc_exp, _ = self.compile_to(
            "blueprint-ref", ["--backend=cardano-ir"])
        self.assertEqual(r_exp.returncode, 0,
                         f"explicit compile failed:\n{r_exp.stderr[-1000:]}")
        bp_path = self.work / "vesting-blueprint.json"
        r = self.run_cli([
            "blueprint", "-I", str(COPYBOOKS),
            "-o", str(bp_path), str(self.src),
        ])
        self.assertEqual(r.returncode, 0,
                         f"blueprint failed:\n{(r.stdout + r.stderr)[-1000:]}")
        blueprint = json.loads(bp_path.read_text())
        codes = [v["compiledCode"] for v in blueprint.get("validators", [])
                 if isinstance(v, dict) and v.get("compiledCode")]
        self.assertEqual(len(codes), 1,
                         f"expected one compiledCode, got {len(codes)}")

        flat = subprocess.run(
            [self.pluc, "--echo", "--output-format", "flat", str(uplc_exp)],
            capture_output=True, timeout=90, env=self.env,
        )
        self.assertEqual(flat.returncode, 0,
                         f"pluc flat encode failed: {flat.stderr[-500:]!r}")
        self.assertTrue(flat.stdout, "pluc produced no flat encoding")
        self.assertEqual(codes[0].lower(), double_cbor_wrap(flat.stdout).hex(),
                         "blueprint compiledCode != double-CBOR CIR flat")

    # ---- cps dump and diagnostics survive the retirement ----

    def test_goback_returns_value(self):
        # The argument is intentionally not a ScriptContext. These programs
        # have no LINKAGE record and must not inspect their argument.
        source = self.work / "return.cabol"
        out = self.work / "return.uplc"
        source.write_text("""       IDENTIFICATION DIVISION.
       CONTRACT-ID. RETURN-VALUE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 TOTAL PIC 9(3) VALUE 5.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           ADD 7 TO TOTAL.
           GOBACK RETURNING TOTAL.
       END CONTRACT RETURN-VALUE.
""")
        for level in ("-O0", "-O1", "-O3"):
            with self.subTest(level=level):
                out.unlink(missing_ok=True)
                compiled = self.run_cli(["compile", level, str(source), "-o", str(out)])
                self.assertEqual(compiled.returncode, 0, compiled.stderr)
                evaluated = subprocess.run(
                    [self.pluc, "--timeout", "30", str(out), "--arg", "(con unit ())"],
                    capture_output=True, text=True, timeout=45, env=self.env,
                )
                self.assertEqual(evaluated.returncode, 0, evaluated.stderr)
                self.assertEqual(" ".join(evaluated.stdout.split()),
                                 "(program 1.1.0 (con integer 12))")

    def test_cps_dump(self):
        r = self.run_cli(["cps", "-I", str(COPYBOOKS), str(self.src)])
        self.assertEqual(r.returncode, 0,
                         f"cps failed:\n{(r.stdout + r.stderr)[-1000:]}")
        self.assertIn("CPS Contract: V3-BENCH-VESTING", r.stdout)
        self.assertIn("Body:", r.stdout)

    def test_diagnostics_located_and_no_artifact(self):
        bad = self.work / "bad.cabol"
        bad.write_text("NOT COBOL AT ALL.\n")
        uplc = self.work / "bad.uplc"
        r = self.run_cli([
            "compile", "--backend=cardano-ir",
            "-o", str(uplc), str(bad),
        ])
        combined = r.stdout + r.stderr
        self.assertNotEqual(r.returncode, 0,
                            f"bad source compiled:\n{combined[-1000:]}")
        self.assertIn("CABOL-SYNTAX-ERROR", combined)
        self.assertIn("bad.cabol:1:4", combined)
        self.assertFalse(uplc.exists(), "failed compile wrote an artifact")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--exe", default=None)
    ap.add_argument("--pluc", default=None)
    args, rest = ap.parse_known_args()
    CirRoutesTest.exe = find_exe(args.exe)
    CirRoutesTest.pluc = find_pluc(args.pluc)
    unittest.main(argv=[sys.argv[0]] + rest, verbosity=2)
