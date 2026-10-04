"""Pure schemas and synthetic owned-process probes; no SDK/private inputs."""
import copy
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


o = load('observation', 'scripts/test/midnight_wallet_replay_observation.py')
cleanup = load('observation_cleanup', 'scripts/test/midnight_product_acceptance.py')
DIAGNOSTIC = {'format': 'cabol-wallet-sync-observation', 'version': 1, 'complete': True, 'code': 'COMPLETE'}


def fixture():
    rows = {}
    for name in ('base', 'pipeline', 'apply', 'replay'):
        prefix = '' if name == 'base' else name + '-'
        header = {'type': prefix + 'header', 'version': 2 if name in ('base', 'pipeline') else 1,
                  'completionAuthority': 'cli'}
        if name in ('base', 'pipeline'):
            header.update(samplePeriodMs=2000, operationCapSeconds=180)
        if name != 'base':
            header['sourceHashes'] = o.REPLAY_PINS if name == 'replay' else o.PINS
        if name == 'pipeline':
            header.update({k: 0 for k in ('offerSettlementAvailable', 'queueOccupancyAvailable',
                'rawByteCountsAvailable', 'allocationOwnershipAvailable', 'unshieldedPipelineAvailable')})
        rows[name] = [header]
        for count in (1, 2):
            sample = {'type': prefix + 'sample', 'elapsedMs': count * 2000, 'lanes': []}
            if name != 'base':
                sample['baseElapsedMs'] = count * 2000
            if name == 'pipeline':
                sample.update(intervalMs=2000, observerCalls=count, observerTotalMs=count)
            if name == 'base':
                sample.update({k: count for k in o.BASE_SAMPLE - {'type', 'elapsedMs', 'lanes'}})
            for lane in (('shielded', 'unshielded', 'dust') if name == 'base' else ('shielded', 'dust')):
                if name == 'base':
                    keys = o.BASE_LANE | (set('appliedId highestTransactionId'.split()) if lane == 'unshielded' else set('appliedIndex highestRelevantWalletIndex highestIndex highestRelevantIndex'.split()))
                    value = {k: 0 for k in keys}
                elif name == 'pipeline':
                    value = {k: 0 for k in o.PIPE_LANE}
                    value.update(epochs=1, activeEpochs=1, latestEpoch=1, associationValid=1,
                        occupancyAvailable=1, applySucceeded=count, applyCalls=count, replayBatches=count,
                        applyTotalMs=count * 150, applyMaxMs=150)
                    value.update({k: None for k in ('offerPending', 'offerSettled', 'offerRejected')})
                else:
                    kind = 'helper' if name == 'apply' else 'replay'
                    value = {kind + 'Calls': count, kind + 'Succeeded': count, kind + 'Failed': 0,
                             kind + 'TotalMs': count * (100 if name == 'apply' else 85),
                             kind + 'MaxMs': 100 if name == 'apply' else 85}
                value['lane'] = lane
                sample['lanes'].append(value)
            rows[name].append(sample)
        rows[name].append({'type': prefix + 'terminal', 'elapsedMs': 4100, 'complete': 0,
                           'provisional': 1, 'completionAuthority': 'cli'})
    return rows


def encoded(rows):
    return b''.join((json.dumps(r) + '\n').encode() for r in rows)


class SchemaGuards(unittest.TestCase):
    def test_four_closed_schemas_accept(self):
        for name, rows in fixture().items():
            self.assertEqual(o.parse_rows(encoded(rows), name), (rows, False))

    def test_replay_rejects_unknown_private_keys_and_strings(self):
        for row in fixture()['replay']:
            for value in ('private synthetic marker', {'sdk': 'synthetic'}, [], True, None):
                bad = copy.deepcopy(row)
                bad['unknown'] = value
                with self.assertRaises(ValueError):
                    o.validate_replay(bad)
        for key in ('replayCalls', 'replaySucceeded', 'replayFailed', 'replayTotalMs', 'replayMaxMs'):
            for value in ('synthetic', None, True, -1, float('nan'), float('inf'), 2**53):
                bad = fixture()['replay'][1]
                bad['lanes'][0][key] = value
                with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                    o.validate_replay(bad)

    def test_replay_counts_timings_lane_and_pins(self):
        mutations = [lambda r: r['sourceHashes'].reverse(), lambda r: r.update(version=True)]
        for mutate in mutations:
            row = copy.deepcopy(fixture()['replay'][0])
            mutate(row)
            with self.assertRaises(ValueError): o.validate_replay(row)
        for key, value in [('replayCalls', 1.0), ('replayCalls', 2), ('replayFailed', 1), ('replayMaxMs', 86)]:
            row = fixture()['replay'][1]
            row['lanes'][0][key] = value
            with self.assertRaises(ValueError): o.validate_replay(row)
        for lanes in ([], list(reversed(fixture()['replay'][1]['lanes']))):
            row = fixture()['replay'][1]
            row['lanes'] = lanes
            with self.assertRaises(ValueError): o.validate_replay(row)

    def test_terminal_types_values_and_authority(self):
        for key, value in [('complete', 1), ('complete', True), ('provisional', 0),
                           ('completionAuthority', 'counter'), ('elapsedMs', None)]:
            row = fixture()['replay'][-1]
            row[key] = value
            with self.assertRaises(ValueError): o.validate_replay(row)

    def test_all_stream_ordering_and_bounds(self):
        for name, rows in fixture().items():
            for bad in ([rows[1]], rows + [rows[0]], rows + [rows[-1]], rows + [rows[1]],
                        [rows[0]] * 1025):
                with self.subTest(name=name), self.assertRaises(ValueError):
                    o.parse_rows(encoded(bad), name)
            with self.assertRaises(ValueError): o.parse_rows(b' ' * (2 * 1024 * 1024 + 1), name)
            parsed, partial = o.parse_rows(encoded(rows) + b'{', name)
            self.assertEqual(parsed, rows)
            self.assertTrue(partial)
            with self.assertRaises(ValueError): o.parse_rows(b'{"type":"header","type":"header"}\n', name)

    def test_matching_keys_and_null_final_aggregates(self):
        rows = fixture()
        self.assertTrue(o.paired(rows))
        for name in ('pipeline', 'apply', 'replay'):
            final = copy.deepcopy(rows[name][-2]); final['baseElapsedMs'] = None
            rows[name].insert(-1, final)
        self.assertTrue(o.paired(rows))
        for name in rows:
            bad = fixture()
            bad[name].pop(1)
            self.assertFalse(o.paired(bad))
        for key in (2000, 1000, None):
            bad = fixture(); bad['replay'][2]['baseElapsedMs'] = key
            self.assertFalse(o.paired(bad))

    def test_null_base_key_and_nonmonotonic_keys_reject(self):
        for value in (None, 2000, 1000):
            rows = fixture()
            rows['base'][2]['elapsedMs'] = value
            if value is None:
                for name in ('pipeline', 'apply', 'replay'):
                    rows[name][2]['baseElapsedMs'] = None
            self.assertFalse(o.paired(rows))

    def test_base_reset_invalidates_window(self):
        rows = fixture()
        rows['base'][2]['lanes'][0]['reset'] = 1
        self.assertEqual(o.hypothesis(rows, False)['lanes'][0]['verdict'], 'inconclusive')

    def test_only_fixed_cli_and_owned_cleanup_complete(self):
        rows = fixture()
        self.assertTrue(o.completed_four(0, DIAGNOSTIC, rows, False, True))
        for exit_code, diagnostic, partial, stopped in [(1, DIAGNOSTIC, False, True),
                (0, DIAGNOSTIC, True, True), (0, DIAGNOSTIC, False, False),
                (0, None, False, True), (0, {**DIAGNOSTIC, 'extra': 1}, False, True),
                (0, {**DIAGNOSTIC, 'complete': 1}, False, True),
                (0, {**DIAGNOSTIC, 'code': 'TIMEOUT'}, False, True)]:
            self.assertFalse(o.completed_four(exit_code, diagnostic, rows, partial, stopped))
        for name in rows:
            bad = fixture(); bad[name].pop()
            self.assertFalse(o.completed_four(0, DIAGNOSTIC, bad, False, True))

    def test_hypothesis_marginal_window_above_and_below_threshold(self):
        rows = fixture()
        self.assertEqual(o.hypothesis(rows, False)['lanes'][0]['verdict'], 'supported')
        rows['replay'][2]['lanes'][0].update(replayTotalMs=160, replayMaxMs=85)
        result = o.hypothesis(rows, False)
        self.assertEqual(result['id'], 'WALLET-INNER-REPLAY-SHARE-1')
        self.assertEqual(result['threshold'], 0.8)
        self.assertEqual(result['lanes'][0]['ratio'], 0.75)
        self.assertEqual(result['lanes'][0]['verdict'], 'falsified')

    def test_hypothesis_missing_disturbed_reset_failure_or_bad_nested_timing(self):
        self.assertEqual(o.hypothesis(fixture(), True)['lanes'][0]['verdict'], 'inconclusive')
        for stream, key, value in [('pipeline', 'activeEpochs', 2), ('pipeline', 'epochs', 2),
                ('pipeline', 'associationValid', 0), ('pipeline', 'lateCallbacks', 1),
                ('pipeline', 'applyFailed', 1), ('apply', 'helperSucceeded', 3),
                ('replay', 'replayFailed', 1), ('replay', 'replayTotalMs', 300),
                ('replay', 'replayTotalMs', 10), ('replay', 'replayTotalMs', float('inf'))]:
            rows = fixture(); rows[stream][2]['lanes'][0][key] = value
            self.assertEqual(o.hypothesis(rows, False)['lanes'][0]['verdict'], 'inconclusive')
        rows = fixture(); rows['base'].pop(1)
        self.assertEqual(o.hypothesis(rows, False)['lanes'][0]['verdict'], 'inconclusive')


class ExecutorGuards(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix='replay synthetic ', dir=ROOT / 'test/midnight_product/metrics')
        self.place = Path(self.tmp.name)
        self.paths = o.output_paths(self.place)
        self.processes = []
        self.fds = []
        self.output = io.StringIO()
        self.real_popen = subprocess.Popen

    def tearDown(self):
        for process in self.processes:
            self.assertIsNotNone(process.poll())
            self.assertTrue(process.stdout.closed)
            with self.assertRaises(ProcessLookupError): os.killpg(process.pid, 0)
        for fd in self.fds:
            with self.assertRaises(OSError): os.fstat(fd)
        self.tmp.cleanup()

    def launch(self, *, rows=None, diagnostic=DIAGNOSTIC, exit_code=0, suffix='',
               native=b'', oversize=False, sig=None, spawn_error=False, cleanup_result=None,
               publish_error=False, timeout=False):
        rows = fixture() if rows is None else rows
        script = 'import os,sys,json,time\n'
        for name, data in rows.items():
            script += 'fd=os.open(' + repr(str(self.paths[name])) + ',os.O_WRONLY|os.O_CREAT|os.O_EXCL|os.O_NOFOLLOW,0o600)\n'
            script += 'os.write(fd,' + repr(encoded(data) + suffix.encode()) + ');os.close(fd)\n'
        script += 'os.write(2,' + repr(native) + ')\n'
        script += 'os.write(1,' + repr(b'x' * 5000 if oversize else json.dumps(diagnostic).encode()) + ')\n'
        script += 'sys.exit(' + str(exit_code) + ')\n'
        def spawn(command, **kwargs):
            self.assertEqual(command, ['make', '--no-print-directory', '-j1', 'midnight-wallet-sync-metrics'])
            self.assertTrue(kwargs['start_new_session'])
            self.fds.append(kwargs['stderr'])
            if spawn_error: raise OSError('synthetic spawn failure')
            process = self.real_popen([sys.executable, '-B', '-c', script], **kwargs)
            self.processes.append(process)
            if sig: os.kill(os.getpid(), sig)
            return process
        real_stop = cleanup.stop_owned_process
        def stop(process):
            result = real_stop(process)
            return result if cleanup_result is None else cleanup_result
        with patch.object(o.subprocess, 'Popen', side_effect=spawn), \
                patch.object(o, 'REPO', ROOT), patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)), \
                patch.object(o, 'CONTROLLER_SECONDS', -1 if timeout else 225), \
                patch.object(cleanup, 'stop_owned_process', side_effect=stop), redirect_stdout(self.output):
            if publish_error:
                with patch.object(o, 'publish', side_effect=OSError('synthetic publication failure')):
                    return o.execute(cleanup, self.paths, {}, 'a' * 40, {})
            return o.execute(cleanup, self.paths, {}, 'a' * 40, {})

    def test_success_and_private_six_paths(self):
        record = self.launch()
        self.assertTrue(record['complete'])
        self.assertEqual(record['sdkSourceHashes'], o.REPLAY_PINS)
        self.assertEqual(len(self.paths), 6)
        for path in self.paths.values():
            self.assertEqual(path.stat().st_mode & 0o777, 0o600)
        self.assertEqual(json.loads(self.paths['observation'].read_text()), record)

    def test_load_guard_and_each_existing_path_or_dangling_symlink_before_spawn(self):
        with patch.object(o.os, 'getloadavg', return_value=(0, 40, 0)), patch.object(o.subprocess, 'Popen') as spawn:
            with self.assertRaises(ValueError): o.preflight(self.paths)
            spawn.assert_not_called()
            self.assertFalse(any(self.place.iterdir()))
        for name, path in self.paths.items():
            for link in (False, True):
                if link: path.symlink_to(self.place / 'absent')
                else: path.touch()
                with patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)):
                    with self.assertRaises(ValueError): o.preflight(self.paths)
                path.unlink()
        with patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)):
            o.preflight(self.paths)

    def test_exit_failure_cannot_complete(self):
        record = self.launch(exit_code=7)
        self.assertFalse(record['complete'])
        self.assertEqual(record['makeExitCode'], 7)
        self.assertTrue(record['ownedGroupAbsent'])

    def test_spawn_failure_closes_files_and_publishes_failure(self):
        record = self.launch(spawn_error=True)
        self.assertFalse(record['complete'])
        self.assertTrue(record['controllerFailure'])
        self.assertTrue(record['ownedGroupAbsent'])

    def test_incomplete_sync_can_have_an_undisturbed_measured_window(self):
        rows = fixture()
        for stream in rows.values(): stream.pop()
        record = self.launch(rows=rows, exit_code=2, diagnostic={**DIAGNOSTIC, 'complete': False, 'code': 'TIMEOUT'})
        self.assertFalse(record['complete'])
        self.assertTrue(record['pairingValid'])
        self.assertTrue(record['ownedGroupAbsent'])
        self.assertEqual(record['hypothesis']['lanes'][0]['verdict'], 'supported')
        self.assertEqual(record['hypothesis']['lanes'][0]['ratio'], 0.85)

    def test_missing_cli_authority_cannot_complete(self):
        record = self.launch(diagnostic={**DIAGNOSTIC, 'complete': False})
        self.assertFalse(record['complete'])

    def test_partial_final_record_cannot_complete(self):
        record = self.launch(suffix='{')
        self.assertFalse(record['complete'])
        self.assertTrue(record['partialReplayRecord'])

    def test_invalid_stream_is_not_published(self):
        rows = fixture(); rows['replay'][1]['secret'] = 'synthetic marker'
        record = self.launch(rows=rows)
        self.assertFalse(record['numericStreamsValid'])
        self.assertNotIn('synthetic marker', self.paths['observation'].read_text())
        self.assertFalse(record['complete'])

    def test_oversize_diagnostic_cleanup(self):
        record = self.launch(oversize=True)
        self.assertFalse(record['complete'])
        self.assertTrue(record['controllerFailure'])

    def test_controller_timeout_cleanup(self):
        record = self.launch(timeout=True)
        self.assertFalse(record['complete'])
        self.assertTrue(record['controllerFailure'])

    def test_cleanup_failure_cannot_complete(self):
        record = self.launch(cleanup_result=False)
        self.assertFalse(record['complete'])
        self.assertFalse(record['ownedGroupAbsent'])

    def test_signal_term_cleanup(self):
        record = self.launch(sig=signal.SIGTERM)
        self.assertFalse(record['complete'])
        self.assertTrue(record['controllerFailure'])

    def test_signal_int_cleanup(self):
        record = self.launch(sig=signal.SIGINT)
        self.assertFalse(record['complete'])
        self.assertTrue(record['controllerFailure'])

    def test_publication_failure_after_cleanup(self):
        with self.assertRaises(OSError): self.launch(publish_error=True)

    def test_fixed_oom_marker_only(self):
        record = self.launch(native=b'synthetic private marker Reached heap limit')
        self.assertTrue(record['nativeOomSignature'])
        self.assertNotIn('synthetic private marker', self.paths['observation'].read_text())
        self.assertNotIn('synthetic private marker', self.output.getvalue())
        self.assertFalse(record['complete'])

    def test_fdopen_failure_closes_each_reserved_descriptor(self):
        real_open, real_fdopen = os.open, os.fdopen
        for fail_at in (1, 2):
            opened = []
            calls = 0
            def capture_open(*args, **kwargs):
                fd = real_open(*args, **kwargs)
                opened.append(fd)
                return fd
            def fdopen(*args, **kwargs):
                nonlocal calls
                calls += 1
                if calls == fail_at: raise OSError('synthetic fdopen fault')
                return real_fdopen(*args, **kwargs)
            with patch.object(o.os, 'open', side_effect=capture_open), \
                    patch.object(o.os, 'fdopen', side_effect=fdopen), \
                    patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)), \
                    patch.object(o.subprocess, 'Popen') as spawn:
                with self.assertRaises(ValueError): o.execute(cleanup, self.paths, {}, 'a' * 40, {})
                spawn.assert_not_called()
            for fd in opened:
                with self.assertRaises(OSError): os.fstat(fd)
            for path in self.paths.values(): path.unlink(missing_ok=True)

    def test_exclusive_reservation_race_closes_first_descriptor(self):
        real_open = os.open
        reserved = []
        def opened(path, *args, **kwargs):
            if path == self.paths['stderr']:
                raise FileExistsError('synthetic competing creator')
            fd = real_open(path, *args, **kwargs)
            reserved.append(fd)
            return fd
        with patch.object(o.os, 'open', side_effect=opened), \
                patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)), \
                patch.object(o.subprocess, 'Popen') as spawn:
            with self.assertRaises(ValueError): o.execute(cleanup, self.paths, {}, 'a' * 40, {})
            spawn.assert_not_called()
        for fd in reserved:
            with self.assertRaises(OSError): os.fstat(fd)

    def test_main_binds_four_helpers_five_pins_and_exact_environment(self):
        with patch.object(o.sys, 'argv', ['observation', '--execute']), \
                patch.object(o, 'REPO', ROOT), patch.object(o, 'output_paths', return_value=self.paths), \
                patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)), \
                patch.object(o.subprocess, 'check_output', return_value='a' * 40 + '\n'), \
                patch.object(o, 'execute') as execute:
            o.main()
        _, paths, env, head, hashes = execute.call_args.args
        self.assertEqual(paths, self.paths)
        self.assertEqual(head, 'a' * 40)
        self.assertEqual(set(hashes), set(o.HELPERS))
        self.assertEqual(len(hashes), 4)
        self.assertEqual(len(o.REPLAY_PINS), 5)
        self.assertEqual(set(env), {'PATH', 'MIDNIGHT_RUNTIME_OUTPUT', 'MIDNIGHT_WALLET_SYNC_PROFILE',
            'MIDNIGHT_WALLET_SYNC_SECONDS', 'MIDNIGHT_WALLET_SYNC_METRICS_FILE',
            'MIDNIGHT_WALLET_PIPELINE_METRICS_FILE', 'MIDNIGHT_WALLET_APPLY_METRICS_FILE',
            'MIDNIGHT_WALLET_REPLAY_METRICS_FILE'})
        self.assertEqual(env['MIDNIGHT_WALLET_SYNC_SECONDS'], '180')
        self.assertEqual(env['MIDNIGHT_WALLET_SYNC_PROFILE'], str(o.ROOT / 'profiles/preprod.json'))
        self.assertEqual(env['MIDNIGHT_WALLET_REPLAY_METRICS_FILE'], str(self.paths['replay']))

    def test_cleanup_import_failure_never_opens_outputs_or_spawns(self):
        with patch.object(o.sys, 'argv', ['observation', '--execute']), \
                patch.object(o, 'output_paths', return_value=self.paths), \
                patch.object(o.os, 'getloadavg', return_value=(0, 0, 0)), \
                patch.object(o.importlib.util, 'spec_from_file_location', side_effect=ImportError('synthetic')), \
                patch.object(o.subprocess, 'Popen') as spawn:
            with self.assertRaises(ImportError): o.main()
            spawn.assert_not_called()
            self.assertFalse(any(self.place.iterdir()))

    def test_no_execution_without_explicit_flag(self):
        with patch.object(o.sys, 'argv', ['observation']), patch.object(o.subprocess, 'Popen') as spawn:
            with self.assertRaises(ValueError): o.main()
            spawn.assert_not_called()


if __name__ == '__main__':
    unittest.main()
