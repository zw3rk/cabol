"""Check optional pipeline metrics transport without importing the SDK."""
import json
import unittest

import test_make_wallet_metrics as fixtures


class WalletPipelineTarget(unittest.TestCase):
    def setUp(self):
        self.fixture = fixtures.WalletMetricsTarget()
        self.fixture.setUp()

    def tearDown(self):
        self.fixture.tearDown()

    def test_enabled_pipeline_transports_literal_paths_without_secrets(self):
        f = self.fixture
        runtime = f.runtime()
        profile = f.root / "profile with spaces.json"
        metrics = f.root / "base $ literal.jsonl"
        pipeline = f.root / ("pipeline $(touch " + str(f.marker) + ") `touch " + str(f.marker) + "`.jsonl")
        result = f.invoke({"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                           "MIDNIGHT_WALLET_SYNC_PROFILE": profile,
                           "MIDNIGHT_WALLET_SYNC_SECONDS": 17,
                           "MIDNIGHT_WALLET_SYNC_METRICS_FILE": metrics,
                           "MIDNIGHT_WALLET_PIPELINE_METRICS_FILE": pipeline})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(f.capture.read_text())
        self.assertEqual(row["argv"], ["scripts/test/midnight_wallet_sync_metrics.mjs",
                                       str(runtime), str(profile), "17", "--metrics", str(metrics),
                                       "--pipeline-metrics", str(pipeline)])
        self.assertIsNone(row["secret"])
        self.assertEqual(json.loads(f.timer_capture.read_text()), ["--kill-after=10s", "210"])
        self.assertFalse(f.marker.exists())

    def test_pipeline_without_base_metrics_stops_before_node(self):
        f = self.fixture
        result = f.invoke({"MIDNIGHT_RUNTIME_OUTPUT": f.runtime(),
                           "MIDNIGHT_WALLET_SYNC_PROFILE": f.root / "profile.json",
                           "MIDNIGHT_WALLET_PIPELINE_METRICS_FILE": f.root / "pipeline.jsonl"})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Set MIDNIGHT_WALLET_SYNC_METRICS_FILE", result.stderr)
        self.assertFalse(f.capture.exists())
        self.assertFalse(f.timer_capture.exists())

    def test_empty_pipeline_reference_keeps_existing_metrics_arguments(self):
        f = self.fixture
        runtime = f.runtime()
        profile = f.root / "profile.json"
        metrics = f.root / "base.jsonl"
        result = f.invoke({"MIDNIGHT_RUNTIME_OUTPUT": runtime,
                           "MIDNIGHT_WALLET_SYNC_PROFILE": profile,
                           "MIDNIGHT_WALLET_SYNC_METRICS_FILE": metrics,
                           "MIDNIGHT_WALLET_PIPELINE_METRICS_FILE": ""})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(f.capture.read_text())
        self.assertEqual(row["argv"], ["scripts/test/midnight_wallet_sync_metrics.mjs",
                                       str(runtime), str(profile), "180", "--metrics", str(metrics)])
        self.assertIsNone(row["secret"])
        self.assertFalse(f.marker.exists())


if __name__ == "__main__":
    unittest.main()
