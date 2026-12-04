"""Check the read-only measurement driver without starting a wallet or SDK."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[3]


class WalletMetricsTarget(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="wallet metrics make ")
        self.root = Path(self.temporary.name).resolve()
        self.capture = self.root / "capture.json"
        self.timer_capture = self.root / "timer.json"
        self.marker = self.root / "must-not-exist"
        self.make = shutil.which("make")
        self.assertIsNotNone(self.make)
        tools = self.root / "tools"
        tools.mkdir()
        timer = tools / "timeout"
        timer.write_text("#!" + sys.executable + "\nimport json,os,sys\n"
                         "with open(" + repr(str(self.timer_capture)) + ",'x') as f: json.dump(sys.argv[1:3],f)\n"
                         "os.execv(sys.argv[3],sys.argv[3:])\n")
        timer.chmod(0o700)
        self.env = {"PATH": str(tools) + ":/usr/bin:/bin",
                    "SYNTHETIC_SECRET_TOKEN": "fixture only"}

    def tearDown(self):
        self.temporary.cleanup()

    def runtime(self):
        # The shell must transport this name literally, even with substitutions.
        runtime = self.root / ("runtime $(touch " + str(self.marker) + ") `touch " + str(self.marker) + "`")
        node = runtime / "share/cabol/midnight/node"
        node.parent.mkdir(parents=True)
        node.write_text("#!" + sys.executable + "\nimport json,os,sys\n"
                        "row={'argv':sys.argv[1:], 'secret':os.environ.get('SYNTHETIC_SECRET_TOKEN')}\n"
                        "with open(" + repr(str(self.capture)) + ",'x') as f: json.dump(row,f)\n")
        node.chmod(0o700)
        return runtime

    def invoke(self, values):
        # Environment values bypass Make command-line dollar interpolation.
        return subprocess.run([self.make, "--no-print-directory", "midnight-wallet-sync-metrics"],
                              cwd=ROOT, env={**self.env, **{k: str(v) for k, v in values.items()}},
                              capture_output=True, text=True, timeout=20)

    def test_default_off_and_literal_transport_without_ambient_secrets(self):
        runtime = self.runtime()
        profile = self.root / "profile with spaces $ literal.json"
        result = self.invoke({"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                              "MIDNIGHT_WALLET_SYNC_PROFILE": profile})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(self.capture.read_text())
        self.assertEqual(row['argv'], ['scripts/test/midnight_wallet_sync_metrics.mjs',
                                      str(runtime), str(profile), '180'])
        self.assertIsNone(row['secret'])
        self.assertNotIn('--metrics', row['argv'])
        self.assertEqual(json.loads(self.timer_capture.read_text()), ['--kill-after=10s', '210'])
        self.assertFalse(self.marker.exists())

    def test_enabled_metrics_passes_only_the_requested_sink(self):
        runtime = self.runtime()
        profile = self.root / "profile.json"
        sink = self.root / "metrics $ literal.jsonl"
        result = self.invoke({"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                              "MIDNIGHT_WALLET_SYNC_PROFILE": profile,
                              "MIDNIGHT_WALLET_SYNC_SECONDS": 17,
                              "MIDNIGHT_WALLET_SYNC_METRICS_FILE": sink})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(self.capture.read_text())
        self.assertEqual(row['argv'], ['scripts/test/midnight_wallet_sync_metrics.mjs',
                                      str(runtime), str(profile), '17', '--metrics', str(sink)])
        self.assertIsNone(row['secret'])
        self.assertFalse(self.marker.exists())

    def test_missing_profile_stops_before_node(self):
        result = self.invoke({'MIDNIGHT_RUNTIME_OUTPUT': self.runtime()})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Set MIDNIGHT_WALLET_SYNC_PROFILE', result.stderr)
        self.assertFalse(self.capture.exists())
        self.assertFalse(self.timer_capture.exists())

    def test_missing_runtime_stops_before_node(self):
        result = self.invoke({'MIDNIGHT_RUNTIME_OUTPUT': self.root / 'missing runtime',
                              'MIDNIGHT_WALLET_SYNC_PROFILE': self.root / 'profile.json'})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('Run make build-midnight-runtime first', result.stderr)
        self.assertFalse(self.capture.exists())
        self.assertFalse(self.timer_capture.exists())


if __name__ == '__main__':
    unittest.main()
