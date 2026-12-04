"""Fourth metric path transport, using only a synthetic runtime."""
import itertools
import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'acceptance'))
import test_make_wallet_metrics as fixtures


class WalletReplayTarget(unittest.TestCase):
    def setUp(self):
        self.fixture = fixtures.WalletMetricsTarget()
        self.fixture.setUp()

    def tearDown(self):
        self.fixture.tearDown()

    def options(self):
        f = self.fixture
        return {'MIDNIGHT_RUNTIME_OUTPUT': f.runtime(),
                'MIDNIGHT_WALLET_SYNC_PROFILE': f.root / 'profile space.json',
                **{'MIDNIGHT_WALLET_' + name + '_METRICS_FILE': f.root / (name + '.jsonl')
                   for name in ('SYNC', 'PIPELINE', 'APPLY', 'REPLAY')}}

    def test_all_four_literal_paths_and_bounds(self):
        f = self.fixture
        options = self.options()
        path = f.root / ('replay $(touch ' + str(f.marker) + ') `touch ' + str(f.marker) + '`.jsonl')
        options['MIDNIGHT_WALLET_REPLAY_METRICS_FILE'] = path
        result = f.invoke(options)
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(f.capture.read_text())
        self.assertEqual(row['argv'], ['scripts/test/midnight_wallet_sync_metrics.mjs',
            str(options['MIDNIGHT_RUNTIME_OUTPUT']), str(options['MIDNIGHT_WALLET_SYNC_PROFILE']),
            '180', '--metrics', str(options['MIDNIGHT_WALLET_SYNC_METRICS_FILE']),
            '--pipeline-metrics', str(options['MIDNIGHT_WALLET_PIPELINE_METRICS_FILE']),
            '--apply-metrics', str(options['MIDNIGHT_WALLET_APPLY_METRICS_FILE']), '--replay-metrics', str(path)])
        self.assertIsNone(row['secret'])
        self.assertFalse(f.marker.exists())
        self.assertEqual(json.loads(f.timer_capture.read_text()), ['--kill-after=10s', '210'])

    def test_each_missing_dependency_rejects_before_spawn(self):
        f = self.fixture
        options = self.options()
        for included in itertools.product((False, True), repeat=3):
            if all(included):
                continue
            with self.subTest(included=included):
                f.capture.unlink(missing_ok=True)
                f.timer_capture.unlink(missing_ok=True)
                values = dict(options)
                for name, present in zip(('SYNC', 'PIPELINE', 'APPLY'), included):
                    if not present:
                        del values['MIDNIGHT_WALLET_' + name + '_METRICS_FILE']
                result = f.invoke(values)
                self.assertNotEqual(result.returncode, 0)
                self.assertFalse(f.capture.exists())
                self.assertFalse(f.timer_capture.exists())

    def test_empty_replay_preserves_three_stream_arguments(self):
        f = self.fixture
        options = self.options()
        options['MIDNIGHT_WALLET_REPLAY_METRICS_FILE'] = ''
        result = f.invoke(options)
        self.assertEqual(result.returncode, 0, result.stderr)
        argv = json.loads(f.capture.read_text())['argv']
        self.assertEqual(argv[-2:], ['--apply-metrics', str(options['MIDNIGHT_WALLET_APPLY_METRICS_FILE'])])
        self.assertNotIn('--replay-metrics', argv)


if __name__ == '__main__':
    unittest.main()
