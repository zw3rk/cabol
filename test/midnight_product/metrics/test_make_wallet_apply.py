"""Verify optional apply metrics transport with the existing mock runtime."""
import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "acceptance"))
import test_make_wallet_metrics as fixtures


class WalletApplyTarget(unittest.TestCase):
    def setUp(self):
        self.fixture = fixtures.WalletMetricsTarget()
        self.fixture.setUp()

    def tearDown(self):
        self.fixture.tearDown()

    def test_apply_transports_literal_paths_without_secrets(self):
        f = self.fixture
        runtime = f.runtime()
        profile = f.root / "profile with spaces.json"
        base = f.root / "base.jsonl"
        pipeline = f.root / "pipeline.jsonl"
        apply = f.root / ("apply $(touch " + str(f.marker) + ") `touch " + str(f.marker) + "`.jsonl")
        result = f.invoke({"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                           "MIDNIGHT_WALLET_SYNC_PROFILE": profile,
                           "MIDNIGHT_WALLET_SYNC_METRICS_FILE": base,
                           "MIDNIGHT_WALLET_PIPELINE_METRICS_FILE": pipeline,
                           "MIDNIGHT_WALLET_APPLY_METRICS_FILE": apply})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(f.capture.read_text())
        self.assertEqual(row["argv"], ["scripts/test/midnight_wallet_sync_metrics.mjs",
                                       str(runtime), str(profile), "180", "--metrics", str(base),
                                       "--pipeline-metrics", str(pipeline), "--apply-metrics", str(apply)])
        self.assertIsNone(row["secret"])
        self.assertEqual(json.loads(f.timer_capture.read_text()), ["--kill-after=10s", "210"])
        self.assertFalse(f.marker.exists())

    def test_apply_requires_both_existing_sinks_before_node(self):
        f = self.fixture
        runtime = f.runtime()
        for include_base, include_pipeline in ((False, False), (True, False), (False, True)):
            with self.subTest(base=include_base, pipeline=include_pipeline):
                f.capture.unlink(missing_ok=True)
                f.timer_capture.unlink(missing_ok=True)
                options = {"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                           "MIDNIGHT_WALLET_SYNC_PROFILE": f.root / "profile.json",
                           "MIDNIGHT_WALLET_APPLY_METRICS_FILE": f.root / "apply.jsonl"}
                if include_base:
                    options["MIDNIGHT_WALLET_SYNC_METRICS_FILE"] = f.root / "base.jsonl"
                if include_pipeline:
                    options["MIDNIGHT_WALLET_PIPELINE_METRICS_FILE"] = f.root / "pipeline.jsonl"
                result = f.invoke(options)
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(f.capture.exists())
                self.assertFalse(f.timer_capture.exists())

    def test_empty_apply_reference_preserves_existing_arguments(self):
        f = self.fixture
        runtime = f.runtime()
        profile, base, pipeline = (f.root / n for n in ("profile.json", "base.jsonl", "pipeline.jsonl"))
        result = f.invoke({"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                           "MIDNIGHT_WALLET_SYNC_PROFILE": profile,
                           "MIDNIGHT_WALLET_SYNC_METRICS_FILE": base,
                           "MIDNIGHT_WALLET_PIPELINE_METRICS_FILE": pipeline,
                           "MIDNIGHT_WALLET_APPLY_METRICS_FILE": ""})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(f.capture.read_text())
        self.assertEqual(row["argv"], ["scripts/test/midnight_wallet_sync_metrics.mjs",
                                       str(runtime), str(profile), "180", "--metrics", str(base),
                                       "--pipeline-metrics", str(pipeline)])
        self.assertIsNone(row["secret"])
        self.assertFalse(f.marker.exists())


if __name__ == "__main__":
    unittest.main()
