"""Bounded controller observation; import and pure validators perform no I/O.

The first three validators retain the reviewed apply-wrapper schemas (SHA256
5dd177005d240e61c7eefc7a8c020bad76bfc2d403e88b211507deb6ed39a5d3).
Only --execute may use the fixed controller/runtime/profile or native stderr.
Controller must run this under an external 240-second wall-clock bound.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import hashlib
import importlib.util
import json
import math
import os
import selectors
import stat
import subprocess
import sys
import time
from contextlib import ExitStack
from pathlib import Path

REPO = Path('/Users/angerman/Projects/zw3rk/cabol-midnight-product-controller-20261003')
ROOT = Path('/Users/angerman/.local/share/cabol-midnight-product-acceptance-20261003')
RUNTIME = Path('/nix/store/vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0')
PLACE = ROOT / 'diagnostics/wallet-metrics'
PINS = ['49a9ef852f1714669d18134bcae885526948acf483a8a42268664e5181a94a2c', 'aed823dedc6bc885badfc7c86ae69f87ff5845231d81f868399078097e0fb0ca', 'deffa9157d9eb70fc5dd5e86157146f885b5758b604726fe622cb8429dad6ed9']
PHASES = {'profile.load', 'seed.read', 'imports', 'facade.init', 'facade.start', 'facade.stop', 'context', 'context.afterStart', 'context.close'}
PHASES |= {'import.' + x for x in ['ledger', 'facade', 'shielded', 'unshielded', 'dust', 'hd', 'rxjs', 'ws']}
PHASES |= {x + '.' + y for x in ['shielded', 'unshielded', 'dust'] for y in ['factory', 'start', 'stop', 'firstState', 'firstStrict']}
BASE_SAMPLE = set('type elapsedMs intervalMs delayMs rssBytes heapUsedBytes heapTotalBytes externalBytes arrayBuffersBytes heapSizeLimitBytes cpuUserMicros cpuSystemMicros lanes'.split())
BASE_LANE = set('lane emissions firstStateMs firstStrictMs sinceProgressMs connected strict ratePerSecond reset'.split())
PIPE_LANE = set('lane epochs activeEpochs latestEpoch closedEpochs lateCallbacks associationValid receivedPayloads offeredCalls offerSynchronousThrows decodeStarted decodeSucceeded decodeFailed decodeTotalMs decodeMaxMs applyCalls applyInputStarted applySucceeded applyFailed applyInputCompleted emptyBatches progressOnlyBatches replayBatches replayEventInputs applyTotalMs applyMaxMs occupancyAvailable pendingDecodeInputs pendingApplyInputs offerPending offerSettled offerRejected'.split())

def require(condition):
    if not condition:
        raise ValueError('Invalid numeric observation')

def numbers(row, excluded):
    for key, value in row.items():
        if key not in excluded:
            require(value is None or type(value) in (int, float) and math.isfinite(value) and 0 <= value <= 9007199254740991)

def terminal(row, kind):
    require(set(row) == {'type', 'elapsedMs', 'complete', 'provisional', 'completionAuthority'})
    require(row['type'] == kind and row['complete'] == 0 and row['provisional'] == 1 and row['completionAuthority'] == 'cli')
    numbers(row, {'type', 'completionAuthority'})

def validate(row, pipeline):
    require(type(row) is dict)
    kind = row.get('type')
    if kind == ('pipeline-header' if pipeline else 'header'):
        expected = {'type', 'version', 'completionAuthority', 'samplePeriodMs', 'operationCapSeconds'}
        if pipeline:
            expected |= {'sourceHashes', 'offerSettlementAvailable', 'queueOccupancyAvailable', 'rawByteCountsAvailable', 'allocationOwnershipAvailable', 'unshieldedPipelineAvailable'}
            require(row.get('sourceHashes') == PINS)
            require(all(row.get(k) == 0 for k in expected if k.endswith('Available')))
        require(set(row) == expected and row.get('version') == 2 and row.get('completionAuthority') == 'cli' and row.get('samplePeriodMs') == 2000 and row.get('operationCapSeconds') == 180)
        numbers(row, {'type', 'completionAuthority', 'sourceHashes'})
    elif kind == ('pipeline-terminal' if pipeline else 'terminal'):
        terminal(row, kind)
    elif pipeline and kind == 'pipeline-prepared':
        require(set(row) == {'type', 'durationMs'})
        numbers(row, {'type'})
    elif not pipeline and kind == 'phase':
        require(set(row) == {'type', 'phase', 'startMs', 'durationMs', 'ok'} and row.get('phase') in PHASES and row.get('ok') in (0, 1))
        numbers(row, {'type', 'phase'})
    elif kind == ('pipeline-sample' if pipeline else 'sample'):
        require(set(row) == (set('type elapsedMs baseElapsedMs intervalMs observerCalls observerTotalMs lanes'.split()) if pipeline else BASE_SAMPLE))
        numbers(row, {'type', 'lanes'})
        require(type(row['lanes']) is list and len(row['lanes']) == (2 if pipeline else 3))
        for lane, item in zip(['shielded', 'dust'] if pipeline else ['shielded', 'unshielded', 'dust'], row['lanes']):
            keys = PIPE_LANE if pipeline else BASE_LANE | (set('appliedId highestTransactionId'.split()) if lane == 'unshielded' else set('appliedIndex highestRelevantWalletIndex highestIndex highestRelevantIndex'.split()))
            require(type(item) is dict and set(item) == keys and item.get('lane') == lane)
            numbers(item, {'lane'})
            require(all(item.get(k) in (0, 1) for k in (['associationValid', 'occupancyAvailable'] if pipeline else ['connected', 'strict', 'reset'])))
            if pipeline:
                require(all(item[k] is None for k in ['offerPending', 'offerSettled', 'offerRejected']))
    else:
        require(False)
    return row

# The apply schema has no arbitrary strings, optional payloads or SDK objects.
APPLY_LANE = set('lane helperCalls helperSucceeded helperFailed helperTotalMs helperMaxMs'.split())

def numeric(value):
    require(type(value) in (int, float) and math.isfinite(value) and 0 <= value <= 9007199254740991)

def validate_apply(row):
    require(type(row) is dict)
    kind = row.get('type')
    if kind == 'apply-header':
        require(set(row) == {'type', 'version', 'completionAuthority', 'sourceHashes'})
        require(type(row['version']) is int and row['version'] == 1 and row['completionAuthority'] == 'cli' and row['sourceHashes'] == PINS)
    elif kind == 'apply-terminal':
        terminal(row, kind)
        numeric(row['elapsedMs'])
    elif kind == 'apply-sample':
        require(set(row) == {'type', 'elapsedMs', 'baseElapsedMs', 'lanes'})
        numeric(row['elapsedMs'])
        if row['baseElapsedMs'] is not None:
            numeric(row['baseElapsedMs'])
        require(type(row['lanes']) is list and len(row['lanes']) == 2)
        for name, lane in zip(['shielded', 'dust'], row['lanes']):
            require(type(lane) is dict and set(lane) == APPLY_LANE and lane['lane'] == name)
            for key in APPLY_LANE - {'lane'}:
                numeric(lane[key])
            for key in ['helperCalls', 'helperSucceeded', 'helperFailed']:
                require(type(lane[key]) is int)
            require(lane['helperCalls'] == lane['helperSucceeded'] + lane['helperFailed'])
            require(lane['helperMaxMs'] <= lane['helperTotalMs'])
    else:
        require(False)
    return row


REPLAY_PINS = PINS + [
    '326a1b38e94048d8414dd364efe1a5bd2ef75a9c7690a50d69d8deb167646b84',
    '93d9dba83755bf1d082d449223a65413bb10cfa99f6a87abb1ba48e169546128',
]
REPLAY_LANE = set('lane replayCalls replaySucceeded replayFailed replayTotalMs replayMaxMs'.split())
STREAMS = ('base', 'pipeline', 'apply', 'replay')
HELPERS = tuple('scripts/test/midnight_wallet_' + name + '_metrics.mjs'
                for name in ('sync', 'pipeline', 'apply', 'replay'))
CONTROLLER_SECONDS = 225
MAX_BYTES = 2 * 1024 * 1024


def validate_replay(row):
    """Accept only the version-one fixed two-lane scalar replay schema."""
    require(type(row) is dict)
    kind = row.get('type')
    if kind == 'replay-header':
        require(set(row) == {'type', 'version', 'completionAuthority', 'sourceHashes'})
        require(type(row['version']) is int and row['version'] == 1 and
                row['completionAuthority'] == 'cli' and row['sourceHashes'] == REPLAY_PINS)
    elif kind == 'replay-terminal':
        terminal(row, kind)
        numeric(row['elapsedMs'])
    elif kind == 'replay-sample':
        require(set(row) == {'type', 'elapsedMs', 'baseElapsedMs', 'lanes'})
        numeric(row['elapsedMs'])
        if row['baseElapsedMs'] is not None:
            numeric(row['baseElapsedMs'])
        require(type(row['lanes']) is list and len(row['lanes']) == 2)
        for name, lane in zip(('shielded', 'dust'), row['lanes']):
            require(type(lane) is dict and set(lane) == REPLAY_LANE and lane['lane'] == name)
            for key in REPLAY_LANE - {'lane'}:
                numeric(lane[key])
            for key in ('replayCalls', 'replaySucceeded', 'replayFailed'):
                require(type(lane[key]) is int)
            require(lane['replayCalls'] == lane['replaySucceeded'] + lane['replayFailed'])
            require(lane['replayMaxMs'] <= lane['replayTotalMs'])
    else:
        require(False)
    return row


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result)
        result[key] = value
    return result


def parse_rows(raw, stream):
    """Bounded JSONL parse; discard but explicitly flag an unfinished last line."""
    require(stream in STREAMS and len(raw) <= MAX_BYTES)
    lines = raw.splitlines(keepends=True)
    require(len(lines) <= 1024)
    partial = bool(lines and not lines[-1].endswith(b'\n'))
    if partial:
        lines.pop()
    validator = {'base': lambda r: validate(r, False), 'pipeline': lambda r: validate(r, True),
                 'apply': validate_apply, 'replay': validate_replay}[stream]
    rows = [validator(json.loads(line, object_pairs_hook=unique_object)) for line in lines]
    prefix = '' if stream == 'base' else stream + '-'
    header, final = prefix + 'header', prefix + 'terminal'
    require(not rows or rows[0]['type'] == header)
    require(sum(row['type'] == header for row in rows) <= 1)
    require(sum(row['type'] == final for row in rows) <= 1)
    require(not any(row['type'] == final for row in rows[:-1]))
    return rows, partial


def read_stream(path, stream):
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    except FileNotFoundError:
        return [], True
    with ExitStack() as resources:
        # Keep descriptor ownership even if fdopen or context entry fails.
        resources.callback(os.close, fd)
        source = resources.enter_context(os.fdopen(fd, 'rb', closefd=False))
        info = os.fstat(source.fileno())
        require(stat.S_ISREG(info.st_mode) and info.st_uid == os.getuid() and
                info.st_mode & 0o777 == 0o600 and info.st_size <= MAX_BYTES)
        return parse_rows(source.read(MAX_BYTES + 1), stream)


def periodic(rows, stream):
    kind = 'sample' if stream == 'base' else stream + '-sample'
    key = 'elapsedMs' if stream == 'base' else 'baseElapsedMs'
    return [row for row in rows if row['type'] == kind and
            (stream == 'base' or row[key] is not None)]


def paired(streams):
    """Final null aggregates never enter the common base-clock window."""
    keys = [[row['elapsedMs' if name == 'base' else 'baseElapsedMs']
             for row in periodic(streams[name], name)] for name in STREAMS]
    if any(type(key) not in (int, float) or not math.isfinite(key) or
           not 0 <= key <= 9007199254740991 for group in keys for key in group):
        return False
    return bool(keys[0] and all(key == keys[0] for key in keys[1:]) and
                all(left < right for left, right in zip(keys[0], keys[0][1:])))


def cli_complete(diagnostic):
    return (type(diagnostic) is dict and set(diagnostic) == {'format', 'version', 'complete', 'code'} and
            diagnostic.get('format') == 'cabol-wallet-sync-observation' and
            type(diagnostic.get('version')) is int and diagnostic['version'] == 1 and
            diagnostic.get('complete') is True and diagnostic.get('code') == 'COMPLETE')


def completed_four(exit_code, diagnostic, streams, partial, stopped):
    return bool(type(exit_code) is int and exit_code == 0 and cli_complete(diagnostic) and
                stopped and not partial and paired(streams) and
                all(streams[name] and streams[name][-1]['type'] ==
                    ('terminal' if name == 'base' else name + '-terminal') for name in STREAMS))


def hypothesis(streams, disturbed):
    """Marginal nested elapsed share, never CPU/allocations or a root-cause claim.

    A verdict requires every matched point to retain a unique active epoch,
    coherent cumulative successes and nested timings. Any disturbance invalidates
    the window; final aggregates are excluded. No actual observation is run here.
    """
    result = {'id': 'WALLET-INNER-REPLAY-SHARE-1', 'threshold': 0.8, 'lanes': []}
    for index, name in enumerate(('shielded', 'dust')):
        item = {'lane': name, 'ratio': None, 'verdict': 'inconclusive'}
        try:
            require(not disturbed and paired(streams))
            samples = {key: periodic(streams[key], key) for key in STREAMS}
            require(len(samples['base']) >= 2)
            require(all(row['lanes'][0 if index == 0 else 2]['reset'] == 0
                        for row in samples['base']))
            totals = []
            timed_calls = []
            epoch = None
            for p, a, r in zip(samples['pipeline'], samples['apply'], samples['replay']):
                p, a, r = p['lanes'][index], a['lanes'][index], r['lanes'][index]
                require(p['epochs'] == p['activeEpochs'] == p['associationValid'] == 1 and
                        p['closedEpochs'] == p['lateCallbacks'] == 0)
                require(type(p['latestEpoch']) is int and p['latestEpoch'] > 0)
                if epoch is None:
                    epoch = p['latestEpoch']
                require(p['latestEpoch'] == epoch)
                # Replay is one successful batch class, not every SDK notification.
                counts = tuple(p[key] for key in ('replayBatches', 'emptyBatches',
                    'progressOnlyBatches', 'applyCalls', 'applySucceeded', 'applyFailed',
                    'decodeFailed', 'offerSynchronousThrows')) + (
                    a['helperCalls'], a['helperSucceeded'], a['helperFailed'],
                    r['replayCalls'], r['replaySucceeded'], r['replayFailed'])
                require(all(type(value) is int and 0 <= value <= 9007199254740991
                            for value in counts))
                require(p['applyFailed'] == p['decodeFailed'] == p['offerSynchronousThrows'] ==
                        a['helperFailed'] == r['replayFailed'] == 0)
                require(p['applyCalls'] == p['applySucceeded'] + p['applyFailed'])
                require(p['applySucceeded'] ==
                        p['emptyBatches'] + p['progressOnlyBatches'] + p['replayBatches'])
                require(p['replayBatches'] == a['helperCalls'] ==
                        a['helperSucceeded'] == r['replayCalls'] == r['replaySucceeded'])
                for value in (p['applyTotalMs'], a['helperTotalMs'], r['replayTotalMs']):
                    numeric(value)
                require(r['replayTotalMs'] <= a['helperTotalMs'] <= p['applyTotalMs'])
                totals.append((*counts, p['applyTotalMs'], a['helperTotalMs'], r['replayTotalMs']))
                timed_calls.append((p['applyCalls'], a['helperCalls'], r['replayCalls']))
            for first, last, first_calls, last_calls in zip(totals, totals[1:], timed_calls, timed_calls[1:]):
                require(all(left <= right for left, right in zip(first, last)))
                pipeline_ms, helper_ms, replay_ms = [right - left for left, right in zip(first[-3:], last[-3:])]
                require(0 <= replay_ms <= helper_ms <= pipeline_ms)
                # Each producer records completed calls and elapsed time together.
                # Outer calls include empty/progress batches; zero-time work is valid.
                require(all(after > before or elapsed == 0 for before, after, elapsed in
                            zip(first_calls, last_calls, (pipeline_ms, helper_ms, replay_ms))))
            # Index zero is the replay batch count; each adjacent interval above
            # must be valid before the full-window elapsed share can be used.
            count = totals[-1][0] - totals[0][0]
            pipeline_ms, helper_ms, replay_ms = [last - first for first, last in zip(totals[0][-3:], totals[-1][-3:])]
            require(count > 0 and 0 < helper_ms <= pipeline_ms and 0 <= replay_ms <= helper_ms)
            item['ratio'] = replay_ms / helper_ms
            item['verdict'] = 'supported' if item['ratio'] >= 0.8 else 'falsified'
        except (ValueError, KeyError, TypeError, IndexError):
            pass
        result['lanes'].append(item)
    return result


def output_paths(place=PLACE):
    return {name: place / ('preprod-replay-first-' + name + suffix)
            for name, suffix in [('base', '.jsonl'), ('pipeline', '.jsonl'), ('apply', '.jsonl'),
                                 ('replay', '.jsonl'), ('observation', '.json'), ('stderr', '-native.txt')]}


def preflight(paths):
    require(os.getloadavg()[1] < 40)
    require(set(paths) == set(STREAMS) | {'observation', 'stderr'} and len(set(paths.values())) == 6)
    require(not any(path.exists() or path.is_symlink() for path in paths.values()))


def publish(stream, record):
    # Descriptor was reserved exclusively before spawn and is never reopened.
    json.dump(record, stream, indent=2, allow_nan=False)
    stream.write('\n')
    stream.flush()


def scan_oom(stream):
    """Executor-only fixed signatures; no raw diagnostic leaves this function."""
    stream.seek(0)
    overlap = b''
    found = False
    while chunk := stream.read(8192):
        window = overlap + chunk
        found |= b'heap out of memory' in window or b'Reached heap limit' in window
        overlap = window[-64:]
    return found


def execute(cleanup, paths, env, head, helper_hashes):
    """Fixed bounded Make invocation; tests replace Popen with synthetic children."""
    preflight(paths)
    captured = bytearray()
    start = time.monotonic()
    process = None
    owned_pid = owned_pgid = None
    ended = failure = stopped = False
    with ExitStack() as resources:
        try:
            with cleanup.termination_guard() as checkpoint:
                observation_fd = os.open(paths['observation'], os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
                resources.callback(os.close, observation_fd)
                # The stack owns the descriptor even if fdopen fails.
                observation = resources.enter_context(os.fdopen(observation_fd, 'w', closefd=False))
                stderr_fd = os.open(paths['stderr'], os.O_RDWR | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
                resources.callback(os.close, stderr_fd)
                native = resources.enter_context(os.fdopen(stderr_fd, 'rb', closefd=False))
                try:
                    checkpoint()
                    process = subprocess.Popen(['make', '--no-print-directory', '-j1', 'midnight-wallet-sync-metrics'],
                        cwd=REPO, env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                        stderr=stderr_fd, start_new_session=True)
                    # start_new_session makes this PID the owned process-group ID.
                    # Publish before any checkpoint/wait; even publication failure
                    # remains inside the production ownership cleanup scope.
                    owned_pid = owned_pgid = process.pid
                    print(json.dumps({'measurement': 'preprod-replay-first',
                        'ownedPid': owned_pid, 'ownedPgid': owned_pgid}), flush=True)
                    deadline = start + CONTROLLER_SECONDS
                    next_progress = start + 10
                    with selectors.DefaultSelector() as selector:
                        selector.register(process.stdout, selectors.EVENT_READ)
                        while selector.get_map():
                            checkpoint()
                            require(time.monotonic() < deadline)
                            for key, _ in selector.select(0.2):
                                chunk = os.read(key.fileobj.fileno(), 2048)
                                if chunk:
                                    captured.extend(chunk)
                                    require(len(captured) <= 4096)
                                else:
                                    selector.unregister(key.fileobj)
                            if time.monotonic() >= next_progress:
                                print(json.dumps({'measurement': 'preprod-replay-first',
                                    'elapsedSeconds': round(time.monotonic() - start, 1), 'running': True}), flush=True)
                                next_progress = time.monotonic() + 10
                        process.wait(timeout=max(0.1, deadline - time.monotonic()))
                        ended = True
                        checkpoint()
                finally:
                    try:
                        stopped = cleanup.stop_owned_process(process) if process else True
                    finally:
                        if process and process.stdout:
                            process.stdout.close()
        except BaseException:
            failure = True
        # A reservation failure cannot produce an observation. The stack still
        # closes every descriptor acquired before the failing open/fdopen.
        if 'native' not in locals() or 'observation' not in locals():
            require(False)
        valid = True
        try:
            parsed = {name: read_stream(paths[name], name) for name in STREAMS}
            streams = {name: value[0] for name, value in parsed.items()}
            partial = {name: value[1] for name, value in parsed.items()}
            pairing_valid = paired(streams)
        except Exception:
            valid = False
            streams = {name: [] for name in STREAMS}
            partial = {name: True for name in STREAMS}
            pairing_valid = False
        try:
            diagnostic = json.loads(captured, object_pairs_hook=unique_object) if len(captured) <= 4096 else None
        except Exception:
            diagnostic = None
        oom = scan_oom(native)
        exit_code = process.returncode if process else None
        complete = bool(ended and not failure and not oom and valid and
                        completed_four(exit_code, diagnostic, streams, any(partial.values()), stopped))
        record = {'format': 'cabol-wallet-replay-numeric-observation', 'version': 1,
            'sourceHead': head, 'helperSha256': helper_hashes, 'runtime': str(RUNTIME),
            'sdkSourceHashes': REPLAY_PINS, 'operationSeconds': 180, 'outerSeconds': 210,
            'outerKillAfterSeconds': 10, 'controllerSeconds': 225, 'externalSeconds': 240,
            'elapsedSeconds': round(time.monotonic() - start, 3), 'makeExitCode': exit_code,
            'finished': ended, 'controllerFailure': failure, 'ownedGroupAbsent': stopped,
            'ownedPid': owned_pid, 'ownedPgid': owned_pgid,
            'nativeOomSignature': oom, 'numericStreamsValid': valid, 'pairingValid': pairing_valid,
            'diagnosticOutcome': 'COMPLETE' if cli_complete(diagnostic) else 'UNCONFIRMED',
            'complete': complete,
            # Measured window validity is independent of full-wallet completion.
            'hypothesis': hypothesis(streams, failure or not stopped or oom or not valid or any(partial.values())),
            **{'partial' + name.title() + 'Record': partial[name] for name in STREAMS},
            **{name + 'Records': streams[name] for name in STREAMS}}
        publish(observation, record)
        print(json.dumps({key: record[key] for key in ('makeExitCode', 'elapsedSeconds',
            'ownedPid', 'ownedPgid', 'ownedGroupAbsent', 'nativeOomSignature', 'numericStreamsValid', 'complete')}), flush=True)
        return record


def main():
    require(sys.argv[1:] == ['--execute'])
    paths = output_paths()
    preflight(paths)
    spec = importlib.util.spec_from_file_location('owned_cleanup', REPO / 'scripts/test/midnight_product_acceptance.py')
    cleanup = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(cleanup)
    env = {'PATH': os.environ['PATH'], 'MIDNIGHT_RUNTIME_OUTPUT': str(RUNTIME),
           'MIDNIGHT_WALLET_SYNC_PROFILE': str(ROOT / 'profiles/preprod.json'),
           'MIDNIGHT_WALLET_SYNC_SECONDS': '180',
           **{'MIDNIGHT_WALLET_' + ('SYNC' if name == 'base' else name.upper()) + '_METRICS_FILE':
              str(paths[name]) for name in STREAMS}}
    helper_hashes = {name: hashlib.sha256((REPO / name).read_bytes()).hexdigest() for name in HELPERS}
    head = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=REPO, text=True, timeout=10).strip()
    require(len(head) == 40 and all(c in '0123456789abcdef' for c in head))
    return execute(cleanup, paths, env, head, helper_hashes)


if __name__ == '__main__':
    try:
        main()
    except BaseException:
        print(json.dumps({'measurement': 'preprod-replay-first', 'controllerFailure': True}), flush=True)
        sys.exit(1)
