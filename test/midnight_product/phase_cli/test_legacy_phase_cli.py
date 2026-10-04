"""Offline CLI characterization; only test-owned public inputs and outputs."""

import json
import math
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import unittest


COMPILER = Path(sys.argv.pop(1)).resolve()
FIXTURE = Path(sys.argv.pop(1)).resolve()
SWITCH = "CABOL_MIDNIGHT_PHASE_TIMINGS"
LABELS = set("""
compile legacy-summary file-sha256-read file-sha256-hash artifact-md5
compile-ir frontend-validation lower compact abi plan boundary draft
wire-program encoder-input emitter emitter-map official-text raw-preview
raw-encoder raw-text raw-artifact artifact-parse sidecars initial-writes
toolchain serializer-validation serializer-promotion proof-lifecycle
proof-preflight proof-replay digest-binding final-writes comparison
comparison-write manifest proof-index proof-index-provisional manifest-writes
package-prepare exec-ir package package-exec-sha256 package-assemble
package-index-write package-index-sha256 package-executor-sha256
package-assets package-metadata-write
""".split())
TIMING = re.compile(rb"midnight-phase ([a-z0-9-]+)\.(ok|error) ([0-9]+\.[0-9]{6})\n")


def kill_owned_group(proc):
    try:
        os.killpg(proc.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass


def run_cli(source, output, env):
    previous_sigterm = signal.getsignal(signal.SIGTERM)
    proc = None
    terminated = False

    def terminate_owned_child(_signum, _frame):
        nonlocal terminated
        terminated = True
        # Do not raise during Popen: its child may exist before proc is assigned.
        # Defer that window to the check below; otherwise unblock communicate.
        if proc is not None:
            kill_owned_group(proc)

    try:
        signal.signal(signal.SIGTERM, terminate_owned_child)
        proc = subprocess.Popen(
            [str(COMPILER), "compile", "--midnight-summary-json", "-o",
             str(output), str(source)],
            env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, start_new_session=True,
        )
        if terminated:
            kill_owned_group(proc)
        stdout, stderr = proc.communicate(timeout=45)
        try:
            os.killpg(proc.pid, 0)
        except ProcessLookupError:
            return proc.returncode, stdout, stderr
        raise AssertionError("CLI left an owned process group behind")
    except BaseException:
        if proc is not None:
            kill_owned_group(proc)
            proc.communicate(timeout=5)
        raise
    finally:
        signal.signal(signal.SIGTERM, previous_sigterm)
        if terminated:
            # Exit only after communicate has reaped the child. Do not let
            # unittest catch an ordinary exception and start the next case.
            raise SystemExit(128 + signal.SIGTERM)


class LegacyPhaseCli(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory(prefix="midnight-phase-cli-")
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name).resolve()
        self.output = self.root / "artifacts"
        empty_bin = self.root / "empty-bin"
        empty_bin.mkdir()
        # No ambient profiles, tool/runner configuration, or SDK on PATH.
        self.env = {
            "PATH": str(empty_bin), "HOME": str(self.root),
            "TMPDIR": str(self.root), "LC_ALL": "C", "LANG": "C",
            "CAML_LD_LIBRARY_PATH": os.environ.get("CAML_LD_LIBRARY_PATH", ""),
        }

    def run_mode(self, source, mode):
        if self.output.exists():
            shutil.rmtree(self.output)
        env = dict(self.env)
        if mode is not None:
            env[SWITCH] = mode
        result = run_cli(source, self.output, env)
        artifacts = {
            path.relative_to(self.output).as_posix(): path.read_bytes()
            for path in sorted(self.output.rglob("*")) if path.is_file()
        }
        return result, artifacts

    def split_timings(self, stderr):
        rows, diagnostic_lines = [], []
        for line in stderr.splitlines(keepends=True):
            if line.startswith(b"midnight-phase"):
                match = TIMING.fullmatch(line)
                self.assertIsNotNone(match, "malformed timing record")
                label, status, elapsed = match.groups()
                label = label.decode("ascii")
                self.assertIn(label, LABELS)
                self.assertTrue(math.isfinite(float(elapsed)))
                self.assertGreaterEqual(float(elapsed), 0)
                rows.append((label, status.decode("ascii")))
            else:
                diagnostic_lines.append(line)
        return rows, b"".join(diagnostic_lines)

    def test_fresh_artifacts_and_fail_closed_summary_are_identical(self):
        baseline = None
        for mode in (None, "0", "1"):
            with self.subTest(mode=mode):
                (code, stdout, stderr), artifacts = self.run_mode(FIXTURE, mode)
                rows, diagnostics = self.split_timings(stderr)
                self.assertEqual(code, 1)
                self.assertIn(b"MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED", diagnostics)
                summary = json.loads(stdout)
                self.assertEqual(summary["format"], "cabol-midnight-cli-summary")
                self.assertEqual(summary["outputDir"], str(self.output))
                self.assertIs(summary["officialZkir"], False)
                self.assertIs(summary["rawZkirEmitted"], False)
                self.assertIn("contract.midnight-artifacts.json", artifacts)
                self.assertIn("contract.proof-artifacts.json", artifacts)
                self.assertIn("contract/index.js", artifacts)
                actual = (code, stdout, diagnostics, artifacts)
                if baseline is None:
                    baseline = actual
                else:
                    self.assertEqual(actual, baseline,
                                     "timing mode changed CLI output or artifact bytes")
                if mode != "1":
                    self.assertEqual(rows, [])
                    continue
                self.assertTrue(all(status == "ok" for _, status in rows))
                labels = [label for label, _ in rows]
                self.assertEqual(labels.count("compile"), 1)
                self.assertEqual(labels.count("legacy-summary"), 1)
                self.assertEqual(labels[-1], "legacy-summary")
                compile_end = labels.index("compile")
                self.assertIn("artifact-md5", labels[:compile_end])
                # Each read/hash pair is a sibling inside its enclosing phase.
                for start, end in ((0, compile_end), (compile_end + 1, len(labels) - 1)):
                    part = labels[start:end]
                    self.assertIn("file-sha256-read", part)
                    self.assertEqual(part.count("file-sha256-read"),
                                     part.count("file-sha256-hash"))
                    for index, label in enumerate(part):
                        if label == "file-sha256-read":
                            self.assertEqual(part[index + 1], "file-sha256-hash")

    def test_malformed_source_preserves_diagnostic_without_completed_summary(self):
        source = self.root / "malformed.cabol"
        source.write_bytes(b"THIS IS NOT A CABOL PROGRAM.\n")
        baseline = None
        for mode in (None, "0", "1"):
            with self.subTest(mode=mode):
                result, artifacts = self.run_mode(source, mode)
                code, stdout, stderr = result
                self.assertEqual(code, 1)
                self.assertEqual(stdout, b"")
                self.assertIn(b"malformed.cabol", stderr)
                self.assertEqual(self.split_timings(stderr)[0], [])
                self.assertEqual(artifacts, {})
                if baseline is None:
                    baseline = result
                else:
                    self.assertEqual(result, baseline)


if __name__ == "__main__":
    unittest.main()
