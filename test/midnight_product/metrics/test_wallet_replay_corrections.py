"""Paired review regressions using independent numeric fixtures and owned children."""
import importlib.util
import io
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]


def load(name, relative):
    spec = importlib.util.spec_from_file_location(name, ROOT / relative)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


o = load('replay_corrections', 'scripts/test/midnight_wallet_replay_observation.py')
cleanup = load('replay_corrections_cleanup', 'scripts/test/midnight_product_acceptance.py')
DIAGNOSTIC = {'format': 'cabol-wallet-sync-observation', 'version': 1,
              'complete': True, 'code': 'COMPLETE'}


def fixture(points=((1, 150, 100, 85), (2, 300, 200, 170)), batches=None):
    """Coherent successful replay snapshots; optional empty/progress successes."""
    streams = {}
    for name in o.STREAMS:
        prefix = '' if name == 'base' else name + '-'
        header = {'type': prefix + 'header', 'version': 2 if name in ('base', 'pipeline') else 1,
                  'completionAuthority': 'cli'}
        if name in ('base', 'pipeline'):
            header.update(samplePeriodMs=2000, operationCapSeconds=180)
        if name != 'base':
            header['sourceHashes'] = o.REPLAY_PINS if name == 'replay' else o.PINS
        if name == 'pipeline':
            header.update({key: 0 for key in ('offerSettlementAvailable', 'queueOccupancyAvailable',
                'rawByteCountsAvailable', 'allocationOwnershipAvailable', 'unshieldedPipelineAvailable')})
        rows = [header]
        for index, (count, outer, helper, replay) in enumerate(points):
            row = {'type': prefix + 'sample', 'elapsedMs': (index + 1) * 2000, 'lanes': []}
            if name != 'base':
                row['baseElapsedMs'] = row['elapsedMs']
            if name == 'base':
                row.update({key: 0 for key in o.BASE_SAMPLE - {'type', 'elapsedMs', 'lanes'}})
            if name == 'pipeline':
                row.update(intervalMs=2000, observerCalls=index + 1, observerTotalMs=index + 1)
            for lane in (('shielded', 'unshielded', 'dust') if name == 'base' else ('shielded', 'dust')):
                if name == 'base':
                    extra = ('appliedId highestTransactionId' if lane == 'unshielded' else
                             'appliedIndex highestRelevantWalletIndex highestIndex highestRelevantIndex')
                    value = {key: 0 for key in o.BASE_LANE | set(extra.split())}
                elif name == 'pipeline':
                    empty, progress = batches[index] if batches else (0, 0)
                    value = {key: 0 for key in o.PIPE_LANE}
                    value.update(epochs=1, activeEpochs=1, latestEpoch=1, associationValid=1,
                        occupancyAvailable=1, applyCalls=count + empty + progress,
                        applySucceeded=count + empty + progress, emptyBatches=empty,
                        progressOnlyBatches=progress, replayBatches=count,
                        applyTotalMs=outer, applyMaxMs=outer)
                    value.update({key: None for key in ('offerPending', 'offerSettled', 'offerRejected')})
                else:
                    kind, duration = ('helper', helper) if name == 'apply' else ('replay', replay)
                    value = {kind + 'Calls': count, kind + 'Succeeded': count,
                             kind + 'Failed': 0, kind + 'TotalMs': duration, kind + 'MaxMs': duration}
                value['lane'] = lane
                row['lanes'].append(value)
            rows.append(row)
        rows.append({'type': prefix + 'terminal', 'elapsedMs': (len(points) + 1) * 2000,
                     'complete': 0, 'provisional': 1, 'completionAuthority': 'cli'})
        streams[name] = rows
    return streams


def encoded(rows):
    return b''.join((json.dumps(row) + '\n').encode() for row in rows)


class CountAndIntervalGuards(unittest.TestCase):
    def verdict(self, rows, expected, ratio=None):
        # Schema-valid counterexamples must reach the production hypothesis gate.
        for name, stream in rows.items():
            self.assertEqual(o.parse_rows(encoded(stream), name), (stream, False))
        for lane in o.hypothesis(rows, False)['lanes']:
            self.assertEqual(lane['verdict'], expected)
            self.assertEqual(lane['ratio'], ratio)

    def test_coherent_replay_supports_and_falsifies(self):
        self.verdict(fixture(), 'supported', 0.85)
        self.verdict(fixture(points=((1, 150, 100, 85), (2, 300, 200, 160))), 'falsified', 0.75)

    def test_empty_and_progress_batches_before_and_during_window(self):
        for batches in (((1, 0), (1, 0)), ((0, 1), (0, 1)), ((1, 2), (3, 4))):
            with self.subTest(batches=batches):
                self.verdict(fixture(batches=batches), 'supported', 0.85)

    def test_replay_classifier_mismatch_and_reset(self):
        for value in (0, 1, 3):
            rows = fixture()
            for lane in rows['pipeline'][2]['lanes']:
                lane['replayBatches'] = value
            with self.subTest(value=value):
                self.verdict(rows, 'inconclusive')

    def test_impossible_batch_decomposition_and_apply_calls(self):
        for key in ('emptyBatches', 'progressOnlyBatches', 'applyCalls', 'applySucceeded'):
            rows = fixture()
            for lane in rows['pipeline'][2]['lanes']:
                lane[key] += 1
            with self.subTest(key=key):
                self.verdict(rows, 'inconclusive')

    def test_classification_reset_despite_coherent_endpoint_sums(self):
        for batches in (((2, 0), (1, 1)), ((0, 2), (1, 1))):
            with self.subTest(batches=batches):
                self.verdict(fixture(batches=batches), 'inconclusive')

    def test_wrong_count_types_and_negative_values(self):
        keys = {'pipeline': ('applyCalls', 'applySucceeded', 'applyFailed', 'emptyBatches',
                    'progressOnlyBatches', 'replayBatches', 'decodeFailed', 'offerSynchronousThrows'),
                'apply': ('helperCalls', 'helperSucceeded', 'helperFailed'),
                'replay': ('replayCalls', 'replaySucceeded', 'replayFailed')}
        for stream, names in keys.items():
            for key in names:
                for value in (None, True, False, 0.0, 1.0, -1, 2**53):
                    rows = fixture()
                    for lane in rows[stream][2]['lanes']:
                        lane[key] = value
                    with self.subTest(stream=stream, key=key, value=value):
                        self.assertTrue(all(lane['verdict'] == 'inconclusive'
                            for lane in o.hypothesis(rows, False)['lanes']))

    def test_failures_reject_with_coherent_call_sum(self):
        for stream, called, failed in (('pipeline', 'applyCalls', 'applyFailed'),
                ('apply', 'helperCalls', 'helperFailed'), ('replay', 'replayCalls', 'replayFailed')):
            rows = fixture()
            for lane in rows[stream][2]['lanes']:
                lane[called] += 1
                lane[failed] = 1
            with self.subTest(stream=stream):
                self.verdict(rows, 'inconclusive')

    def test_three_points_adjacent_nested_control(self):
        self.verdict(fixture(points=((1, 150, 100, 85), (3, 300, 200, 170),
                                    (5, 450, 300, 255))), 'supported', 0.85)

    def test_three_points_bad_middle_replay_105_inside_helper_100(self):
        self.verdict(fixture(points=((1, 150, 100, 85), (3, 300, 200, 190),
                                    (5, 450, 300, 255))), 'inconclusive')

    def test_three_points_bad_middle_helper_inside_pipeline(self):
        self.verdict(fixture(points=((1, 150, 100, 85), (3, 240, 200, 170),
                                    (5, 450, 300, 255))), 'inconclusive')

    def test_zero_adjacent_interval_allowed_but_no_replay_work_is_inconclusive(self):
        self.verdict(fixture(points=((1, 150, 100, 85), (1, 150, 100, 85),
                                    (2, 300, 200, 170))), 'supported', 0.85)
        self.verdict(fixture(points=((1, 150, 100, 85), (1, 150, 100, 85))), 'inconclusive')


class DescriptorGuards(unittest.TestCase):
    def probe(self, fault=None):
        with tempfile.TemporaryDirectory(prefix='replay fd synthetic ', dir=Path(__file__).parent) as place:
            path = Path(place) / 'metrics.jsonl'
            path.write_bytes(encoded(fixture()['replay']))
            path.chmod(0o600 if fault != 'mode' else 0o644)
            real_open, real_fdopen, real_fstat, real_close = os.open, os.fdopen, os.fstat, os.close
            owned = []
            closes = []

            def opened(*args, **kwargs):
                fd = real_open(*args, **kwargs)
                owned.append(fd)
                return fd

            def closed(fd):
                closes.append(fd)
                return real_close(fd)

            def fdopen(*args, **kwargs):
                if fault == 'fdopen':
                    raise OSError('synthetic fdopen fault')
                source = real_fdopen(*args, **kwargs)

                class Stream:
                    def __enter__(self):
                        if fault == 'enter':
                            raise OSError('synthetic enter fault')
                        source.__enter__()
                        return self

                    def __exit__(self, *exc):
                        source.__exit__(*exc)
                        if fault == 'exit':
                            raise OSError('synthetic exit fault')

                    def fileno(self):
                        return source.fileno()

                    def read(self, count):
                        if fault == 'read':
                            raise OSError('synthetic read fault')
                        return b'{}\n' if fault == 'parse' else source.read(count)

                return Stream()

            def fstat(fd):
                if fault == 'fstat':
                    raise OSError('synthetic fstat fault')
                return real_fstat(fd)

            try:
                with patch.object(o.os, 'open', side_effect=opened), \
                        patch.object(o.os, 'fdopen', side_effect=fdopen), \
                        patch.object(o.os, 'fstat', side_effect=fstat), \
                        patch.object(o.os, 'close', side_effect=closed):
                    if fault:
                        with self.assertRaises((OSError, ValueError)):
                            o.read_stream(path, 'replay')
                    else:
                        self.assertEqual(o.read_stream(path, 'replay'), (fixture()['replay'], False))
                self.assertEqual(len(owned), 1)
                for fd in owned:
                    with self.assertRaises(OSError):
                        real_fstat(fd)
                    self.assertLessEqual(closes.count(fd), 1)
            finally:
                # Red-stage fault probes must also release any exposed leak.
                for fd in owned:
                    try:
                        real_fstat(fd)
                    except OSError:
                        pass
                    else:
                        real_close(fd)

    def test_read_stream_success_closes_owned_fd(self):
        self.probe()

    def test_read_stream_fdopen_failure_closes_owned_fd(self):
        self.probe('fdopen')

    def test_read_stream_post_open_faults_close_owned_fd(self):
        for fault in ('fstat', 'mode', 'read', 'parse', 'enter', 'exit'):
            with self.subTest(fault=fault):
                self.probe(fault)


class OwnershipGuards(unittest.TestCase):
    def run_owned(self, *, sig=None, publication_fault=None, spawn_failure=False, incomplete=False):
        with tempfile.TemporaryDirectory(prefix='replay pid synthetic ', dir=Path(__file__).parent) as place:
            paths = o.output_paths(Path(place))
            streams = fixture()
            if incomplete:
                for rows in streams.values():
                    rows.pop()
            diagnostic = {**DIAGNOSTIC, 'complete': False, 'code': 'TIMEOUT'} if incomplete else DIAGNOSTIC
            script = 'import os,sys,time\n'
            for name, rows in streams.items():
                script += 'fd=os.open(' + repr(str(paths[name])) + ',os.O_CREAT|os.O_EXCL|os.O_WRONLY,0o600)\n'
                script += 'os.write(fd,' + repr(encoded(rows)) + ');os.close(fd)\n'
            script += 'os.write(1,' + repr(json.dumps(diagnostic).encode()) + ')\n'
            script += 'sys.exit(' + str(2 if incomplete else 0) + ')\n'
            real_popen, real_selector = subprocess.Popen, o.selectors.DefaultSelector
            processes, events = [], []
            real_print = print
            output = io.StringIO()
            handlers = {value: signal.getsignal(value) for value in (signal.SIGINT, signal.SIGTERM)}

            def spawn(command, **kwargs):
                self.assertEqual(command, ['make', '--no-print-directory', '-j1', 'midnight-wallet-sync-metrics'])
                self.assertTrue(kwargs['start_new_session'])
                if spawn_failure:
                    raise OSError('synthetic spawn fault')
                process = real_popen([sys.executable, '-B', '-c', script], **kwargs)
                processes.append(process)
                self.assertEqual(os.getpgid(process.pid), process.pid)
                if sig:
                    os.kill(os.getpid(), sig)
                return process

            def publication(text, **kwargs):
                event = json.loads(text)
                events.append(event)
                if len(events) == 1 and not spawn_failure:
                    self.assertEqual(set(event), {'measurement', 'ownedPid', 'ownedPgid'})
                    self.assertEqual(event['measurement'], 'preprod-replay-first')
                    for key in ('ownedPid', 'ownedPgid'):
                        self.assertIs(type(event[key]), int)
                        self.assertEqual(event[key], processes[0].pid)
                    self.assertEqual(kwargs, {'flush': True})
                    if publication_fault == 'write':
                        raise OSError('synthetic public write fault')
                real_print(text, **kwargs)
                if len(events) == 1 and publication_fault == 'flush':
                    raise OSError('synthetic public flush fault')

            def selector():
                self.assertTrue(events, 'Owned identity must be flushed before waiting on the child')
                return real_selector()

            try:
                with patch.object(o.subprocess, 'Popen', side_effect=spawn), \
                        patch.object(o, 'REPO', ROOT), patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)), \
                        patch.object(o.selectors, 'DefaultSelector', side_effect=selector), \
                        patch.object(o, 'print', side_effect=publication, create=True), redirect_stdout(output):
                    record = o.execute(cleanup, paths, {}, 'a' * 40, {})
                self.assertEqual(json.loads(paths['observation'].read_text()), record)
                if spawn_failure:
                    self.assertIsNone(record['ownedPid'])
                    self.assertIsNone(record['ownedPgid'])
                else:
                    self.assertEqual(record['ownedPid'], processes[0].pid)
                    self.assertEqual(record['ownedPgid'], events[0]['ownedPgid'])
                    self.assertEqual(events[-1]['ownedPid'], record['ownedPid'])
                    self.assertEqual(events[-1]['ownedPgid'], record['ownedPgid'])
                self.assertTrue(record['ownedGroupAbsent'])
                self.assertEqual(record['controllerFailure'], bool(sig or publication_fault or spawn_failure))
                self.assertEqual(record['complete'], not (sig or publication_fault or spawn_failure or incomplete))
                return record
            finally:
                for value, handler in handlers.items():
                    self.assertEqual(signal.getsignal(value), handler)
                for process in processes:
                    self.assertIsNotNone(process.poll())
                    self.assertTrue(process.stdout.closed)
                    with self.assertRaises(ProcessLookupError):
                        os.killpg(process.pid, 0)

    def test_owned_identity_precedes_wait_and_binds_final(self):
        self.run_owned()

    def test_spawn_failure_retains_null_identity(self):
        self.run_owned(spawn_failure=True)

    def test_early_signal_keeps_owned_identity_and_cleanup(self):
        for sig in (signal.SIGINT, signal.SIGTERM):
            with self.subTest(sig=sig):
                self.run_owned(sig=sig)

    def test_initial_publication_fault_still_cleans_owned_group(self):
        for fault in ('write', 'flush'):
            with self.subTest(fault=fault):
                self.run_owned(publication_fault=fault)

    def test_valid_incomplete_wallet_window_remains_eligible(self):
        record = self.run_owned(incomplete=True)
        self.assertFalse(record['complete'])
        for lane in record['hypothesis']['lanes']:
            self.assertEqual(lane['verdict'], 'supported')
            self.assertEqual(lane['ratio'], 0.85)


if __name__ == '__main__':
    unittest.main()
