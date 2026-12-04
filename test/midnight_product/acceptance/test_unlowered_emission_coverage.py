"""Exercise the real unlowered guard with a bounded, public mock compiler."""

import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import unittest


REPOSITORY = Path(__file__).resolve().parents[3]
GUARD = REPOSITORY / "scripts/test/midnight_unlowered_guard.sh"
MOCK_COMPILER = r'''
import json
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[3]
args = sys.argv[1:]
assert args[0] == "compile"
output = Path(args[args.index("-o") + 1])
source = Path(args[-1])
mode = source.read_text().strip()
with (root / "invocations.jsonl").open("a") as log:
    log.write(json.dumps({"source": str(source.relative_to(root)),
                          "output": str(output), "mode": mode}) + "\n")
if mode != "missing":
    output.mkdir(parents=True, exist_ok=True)
    value = "draft.unsupported.fixture" if mode == "retired" else "supported"
    (output / "contract.midnight-ir.json").write_text(json.dumps({"op": value}))
sys.exit(1 if mode in ("missing", "nonzero") else 0)
'''


class UnloweredEmissionCoverage(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(
            prefix="cabol-unlowered-coverage-", dir="/tmp")
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.guard = self.root / "scripts/test/midnight_unlowered_guard.sh"
        self.guard.parent.mkdir(parents=True)
        original = GUARD.read_bytes()
        self.guard.write_bytes(original)
        self.assertEqual(self.guard.read_bytes(), original)
        (self.root / "src/midnight").mkdir(parents=True)
        (self.root / "tmp").mkdir()
        compiler = self.root / "_build_midnight/default/src/cabol.exe"
        compiler.parent.mkdir(parents=True)
        compiler.write_text("#!" + sys.executable + " -I\n" + MOCK_COMPILER)
        compiler.chmod(0o700)

    def source(self, relative, mode="emit"):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(mode + "\n")

    def run_guard(self, expected_invocations):
        process = subprocess.Popen(
            ["/bin/bash", str(self.guard)], cwd=self.root,
            env={"PATH": "/usr/bin:/bin", "TMPDIR": str(self.root / "tmp")},
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, start_new_session=True)
        try:
            output, _ = process.communicate(timeout=10)
        finally:
            # This group belongs only to this invocation and its mock children.
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            process.communicate(timeout=2)
        log = self.root / "invocations.jsonl"
        invocations = [json.loads(line) for line in log.read_text().splitlines()] \
            if log.exists() else []
        self.assertEqual(len(invocations), expected_invocations, output)
        self.assertEqual(list((self.root / "tmp").iterdir()), [], output)
        return process.returncode, output, invocations

    def assert_rejected(self, result):
        code, output, _ = result
        self.assertNotEqual(code, 0, output)
        self.assertIn("GUARD RESULT: FAIL", output)

    def test_empty_corpus_is_rejected(self):
        self.assert_rejected(self.run_guard(0))

    def test_missing_all_fresh_ir_is_rejected(self):
        self.source("examples/midnight/board.cabol", "missing")
        self.assert_rejected(self.run_guard(1))

    def test_shared_basename_cannot_cover_a_missing_emission(self):
        self.source("examples/midnight/shared.cabol")
        self.source("test/golden/midnight/other/shared.cabol", "missing")
        result = self.run_guard(2)
        self.assert_rejected(result)
        outputs = [row["output"] for row in result[2]]
        self.assertEqual(len(set(outputs)), 2, "sources must have separate output directories")

    def test_complete_emission_accepts_intentional_nonzero_exit(self):
        self.source("examples/midnight/board.cabol")
        self.source("test/golden/midnight/negative/negative.cabol", "nonzero")
        code, output, invocations = self.run_guard(2)
        self.assertEqual(code, 0, output)
        self.assertIn("GUARD RESULT: PASS", output)
        self.assertEqual({row["mode"] for row in invocations}, {"emit", "nonzero"})
        self.assertEqual(len({row["output"] for row in invocations}), 2)

    def test_retired_emitted_token_is_rejected(self):
        self.source("examples/midnight/board.cabol", "retired")
        self.assert_rejected(self.run_guard(1))

    def test_retired_source_producer_is_rejected(self):
        self.source("examples/midnight/board.cabol")
        (self.root / "src/midnight/producer.ml").write_text(
            'let retired name = "wire.unsupported:" ^ name\n')
        self.assert_rejected(self.run_guard(1))


if __name__ == "__main__":
    unittest.main(verbosity=2)
