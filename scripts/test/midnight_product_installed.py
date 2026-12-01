#!/usr/bin/env python3
"""Qualify immutable installed family CLIs through public compile → check --prove.

The helper only derives an owner key and inspects encrypted evidence after the
unmodified CLI has proved and natively verified every call. It never constructs,
proves or applies transactions. Existing SDK/native adversarial drivers remain
the detailed rejection and swapped-proof qualification for these capabilities.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import secrets
import signal
import sys
import time
from urllib.parse import urlsplit

import midnight_map_family_native as processes
from midnight_map_private_native import sha256
from midnight_transfer_native import CASES as TRANSFERS, module

ROOT = Path(__file__).resolve().parents[2]
LANGUAGES = {'cabol': 'cabol', 'adabasic': 'abas', 'pascard': 'pas',
             'karda': 'karda', 'cardalog': 'clog'}
SOURCES = {'c2': 'map_accounting', 'c3': 'map_private_accounting',
           'c4': 'map_transfer', 'c5': 'map_cross_cell_transfer',
           'c6': 'bounded_vector_working_return',
           'c7': 'map_private_transfer', 'c8': 'map_private_cross_cell_transfer'}
CAPABILITIES = {'c2': 'c2-map-rmw-bytes32-uint64-v1',
                'c3': 'c3-map-guarded-rmw-bytes32-uint64-v1',
                'c6': None,
                **{case: spec['capability'] for case, spec in TRANSFERS.items()}}
MAX = 2**64 - 1


def mapping(case: str, language: str) -> dict:
    base = ROOT / 'test/midnight_family/composition_driver'
    if case == 'c6':
        roles = ('first', 'second', 'direct', 'ledger', 'read')
        if language == 'cabol':
            names = ('SET-FIRST', 'SET-SECOND', 'SET-FIRST-DIRECT-RETURN',
                     'SET-FIRST-RETURN-LEDGER', 'READ-COUNTER')
        elif language == 'cardalog':
            names = ('set_first', 'set_second', 'set_first_direct_return',
                     'set_first_return_ledger', 'read_counter')
        else:
            names = ('setFirst', 'setSecond', 'setFirstDirectReturn',
                     'setFirstReturnLedger', 'readCounter')
            if language == 'adabasic':
                names = tuple(name[0].upper() + name[1:] for name in names)
        return {'entries': dict(zip(roles, names))}
    if case == 'c2':
        name = 'map_accounting_cases_v1.json' if language == 'cabol' else f'map_accounting_{language}_v1.json'
        return json.loads((base / name).read_text())['mapping']
    if language != 'cabol':
        return json.loads((base / f'{SOURCES[case]}_{language}_v1.json').read_text())
    if case == 'c3':
        return {'entries': {'initialize': 'INITIALIZE', 'debit': 'DEBIT', 'read': 'READ-BALANCE'}}
    return TRANSFERS[case]['mapping']


def scenario(case: str, names: dict, key: str, owner: str) -> tuple[dict, dict]:
    calls, expected = [], []
    b = lambda value: {'kind': 'bytes', 'hex': value}
    u = lambda value: {'kind': 'uint', 'decimal': str(value)}

    def call(role, args, result, readback=False):
        calls.append({'entrypoint': names['entries'][role], 'arguments': args})
        expected.append({'entrypoint': names['entries'][role], 'result': str(result), 'readback': readback})

    target = 'ef' * 32
    if case == 'c6':
        pair = lambda a, b: {'kind': 'vector', 'items': [u(a), u(b)]}
        call('read', [], 0, True)
        for role, values, result in [('first', (7, 99), 7), ('second', (13, 99), 99),
                                     ('direct', (23, 41), 23), ('ledger', (31, 47), 31),
                                     ('first', (MAX, 0), MAX), ('second', (MAX, 0), 0)]:
            call(role, [pair(*values)], result)
            call('read', [], result, True)
    elif case == 'c2':
        call('initialize', [b(key), u(MAX - 7)], MAX - 7)
        call('credit', [b(key), u(7)], MAX)
        call('read', [b(key)], MAX, True)
        call('debit', [b(key), u(MAX)], 0)
        call('read', [b(key)], 0, True)
    elif case == 'c3':
        call('initialize', [b(key), u(MAX)], MAX)
        call('debit', [b(key), u(5)], MAX - 5)
        call('read', [b(key)], MAX - 5, True)
    elif case in ('c4', 'c7'):
        call('initialize', [b(key), u(MAX - 5)], MAX - 5)
        call('initialize', [b(target), u(0)], 0)
        call('transfer', [b(key), b(target), u(5)], 5)
        call('read', [b(key)], MAX - 10, True)
        call('read', [b(target)], 5, True)
    elif case in ('c5', 'c8'):
        call('initializeSource', [b(key), u(MAX - 5)], MAX - 5)
        call('initializeTarget', [b(key), u(0)], 0)
        call('transfer', [b(key), u(5)], 5)
        call('readSource', [b(key)], MAX - 10, True)
        call('readTarget', [b(key)], 5, True)
    else:
        raise RuntimeError('unsupported installed scenario case')
    private_state = {'secret': b(owner)} if case in ('c3', 'c7', 'c8') else {}
    return ({'format': 'cabol-midnight-proof-scenarios', 'version': 1,
             'scenarios': [{'privateState': private_state, 'calls': calls}]},
            {'capability': CAPABILITIES[case], 'calls': expected})


def select_sources(args, install: Path, runtime: Path) -> list:
    selected = []
    for case in dict.fromkeys(args.case or SOURCES):
        for language in dict.fromkeys(args.language or LANGUAGES):
            cli = install / 'bin' / language
            if not cli.is_file() or not os.access(cli, os.X_OK):
                raise RuntimeError(f'installed CLI missing: {language}')
            # A caller cannot qualify one runtime while the public CLI uses another.
            wrapper = cli.read_text()
            runtime_package = runtime.parents[2]
            if str(runtime_package / 'bin/cabol-midnight-runtime') not in wrapper:
                raise RuntimeError(f'{language} does not embed the supplied runtime')
            fixture_dir = 'vector_boundary' if case == 'c6' else 'fixtures'
            source = ROOT / 'test/midnight_family' / fixture_dir / f'{SOURCES[case]}.{LANGUAGES[language]}'
            source.resolve(strict=True)
            selected.append((case, language, cli, source, mapping(case, language)))
    return selected


def source_checks(args, install: Path, runtime: Path, selected: list) -> int:
    """Exercise installed source admission only, without a profile or proof service."""
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('source-check directory must be new or empty')
    if any((p / '.git').exists() for p in (private, *private.parents)):
        raise RuntimeError('source-check logs must stay outside Git checkouts')
    os.umask(0o077)
    private.mkdir(parents=True, exist_ok=True, mode=0o700)
    private.chmod(0o700)
    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, processes.handle_signal)
    env = {'PATH': os.environ.get('PATH', '/usr/bin:/bin'),
           'CABOL_MIDNIGHT_MAP_READS': '1'}
    deadline = time.monotonic() + args.total_timeout
    rows = []
    report = {'format': 'cabol-midnight-product-installed-source-checks', 'version': 1,
              'compilerOutput': str(install), 'runtimeRoot': str(runtime),
              'selection': [{'case': case, 'frontend': language}
                            for case, language, *_ in selected],
              'rows': rows, 'complete': False, 'proofVerified': 'not-requested',
              'chainOutcome': 'not-requested'}
    args.report.parent.mkdir(parents=True, exist_ok=True)

    def write_report():
        args.report.write_text(json.dumps(report, indent=2) + '\n')

    write_report()
    try:
        for case, language, cli, source, _ in selected:
            label = f'{case}-{language}'
            remaining = int(deadline - time.monotonic())
            if remaining < 1:
                raise RuntimeError('installed source-check total deadline expired')
            cell = private / label
            cell.mkdir(mode=0o700)
            processes.run_command('check', [cli, 'check', source, '--json'], cwd=ROOT,
                                  env=env, timeout=min(args.command_timeout, remaining),
                                  private_dir=cell)
            checked = json.loads((cell / 'check.stdout.log').read_text())
            if (checked.get('sourceChecked') is not True or
                    checked.get('target') != 'MIDNIGHT-ZKIR-V1' or
                    checked.get('compileSucceeded') is not False or
                    checked.get('artifactReady') is not False or
                    checked.get('deploymentReady') is not False or
                    checked.get('proofVerified') != 'not-requested' or
                    checked.get('chainOutcome') != 'not-requested'):
                raise RuntimeError(f'{label}: expected read-only source admission')
            rows.append({'case': case, 'frontend': language,
                         'source': str(source.relative_to(ROOT)),
                         'sourceSha256': sha256(source), 'cliSha256': sha256(cli),
                         'sourceCheck': checked})
            write_report()
            print(f'{label}: source check PASS (no compilation or proof)', flush=True)
        report['complete'] = True
        return 0
    finally:
        write_report()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--install-root', type=Path, required=True)
    parser.add_argument('--runtime-root', type=Path, required=True,
                        help='immutable share/cabol/midnight directory embedded in the installed CLI')
    parser.add_argument('--profile', type=Path,
                        help='required for proof qualification; unused with --source-checks-only')
    parser.add_argument('--source-checks-only', action='store_true',
                        help='check installed source admission without compilation, profiles or proofs')
    parser.add_argument('--private-dir', type=Path, required=True)
    parser.add_argument('--report', type=Path, required=True)
    parser.add_argument('--case', choices=tuple(SOURCES), action='append')
    parser.add_argument('--language', choices=tuple(LANGUAGES), action='append')
    parser.add_argument('--command-timeout', type=int, default=240)
    parser.add_argument('--total-timeout', type=int, default=3600)
    args = parser.parse_args()
    if not args.source_checks_only and args.profile is None:
        parser.error('--profile is required unless --source-checks-only is selected')
    if not 1 <= args.command_timeout <= 600 or not 1 <= args.total_timeout <= 7200:
        raise RuntimeError('invalid bounded command/total timeout')
    install = args.install_root.expanduser().resolve(strict=True)
    runtime = args.runtime_root.expanduser().resolve(strict=True)
    if not all(path.is_relative_to('/nix/store') for path in (install, runtime)):
        raise RuntimeError('installed qualification requires immutable Nix compiler and runtime outputs')
    selected = select_sources(args, install, runtime)
    if args.source_checks_only:
        return source_checks(args, install, runtime, selected)
    profile = args.profile.expanduser().resolve(strict=True)
    profile_doc = json.loads(profile.read_text())
    endpoint = profile_doc.get('endpoints', {}).get('proofServer', '')
    url = urlsplit(endpoint)
    if (url.hostname not in {'127.0.0.1', 'localhost', '::1'} or
            url.scheme not in {'http', 'https'} or url.username or url.password or
            url.query or url.fragment):
        raise RuntimeError('installed qualification requires an owned loopback proof service')
    identity = module('installed_proof_service_identity', ROOT / 'scripts/midnight/proof_service_qualification.py')
    proof_version = identity.fetch_version(endpoint, timeout=5)
    if proof_version != '8.0.3':
        raise RuntimeError('actual local proof service does not report the pinned 8.0.3 version')
    verifier = profile_doc.get('nativeVerifier', {})
    if verifier.get('sourceRevision') != '615be91b079ed8df4026c1fd75352ea6d49de1a4':
        raise RuntimeError('profile must pin the official proof-verifying native verifier')
    if sha256(Path(verifier['path']).resolve(strict=True)) != verifier.get('sha256'):
        raise RuntimeError('native verifier digest does not match')
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('private directory must be new or empty')
    if any((p / '.git').exists() for p in (private, *private.parents)):
        raise RuntimeError('private evidence must stay outside Git checkouts')
    os.umask(0o077)
    private.mkdir(parents=True, exist_ok=True, mode=0o700)
    private.chmod(0o700)
    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, processes.handle_signal)
    env = {'PATH': os.environ.get('PATH', '/usr/bin:/bin'), 'CABOL_MIDNIGHT_MAP_READS': '1',
           'TMPDIR': str(private / 'tmp')}
    # Keep the real home for upstream's public proving-parameter cache. Product
    # state is always explicit; never repurpose HOME or load an ambient profile.
    if 'HOME' in os.environ:
        env['HOME'] = os.environ['HOME']
    (private / 'tmp').mkdir(mode=0o700)
    deadline = time.monotonic() + args.total_timeout
    rows = []
    report = {'format': 'cabol-midnight-product-installed', 'version': 1,
              'compilerOutput': str(install), 'runtimeRoot': str(runtime),
              'nativeVerifier': verifier, 'publicRouteUnmodified': True,
              'proofServerVersion': proof_version,
              'selection': [{'case': case, 'frontend': language}
                            for case, language, *_ in selected],
              'rows': rows, 'complete': False}
    args.report.parent.mkdir(parents=True, exist_ok=True)

    def write_report():
        args.report.write_text(json.dumps(report, indent=2) + '\n')

    try:
        for case, language, cli, source, names in selected:
            label = f'{case}-{language}'
            print(f'{label}: installed public compile → --prove', flush=True)
            cell = private / label
            cell.mkdir(mode=0o700)

            def run(name, command):
                remaining = int(deadline - time.monotonic())
                if remaining < 1:
                    raise RuntimeError('installed matrix total deadline expired')
                processes.run_command(name, command, cwd=ROOT,
                                      env={**env, 'CABOL_MIDNIGHT_STATE_DIR': str(cell / 'state')},
                                      timeout=min(args.command_timeout, remaining), private_dir=cell)
                return json.loads((cell / f'{name}.stdout.log').read_text())

            owner, key = '', '01' * 32
            if case in ('c3', 'c7', 'c8'):
                owner = secrets.token_hex(32)
                (cell / 'secrets.json').write_text(json.dumps({'owner': owner}) + '\n')
                prepared = run('prepare', [runtime / 'node', ROOT / 'scripts/test/midnight_installed_evidence.mjs',
                                          'prepare', runtime, cell, profile])
                key = prepared['key']
            scenarios, expected = scenario(case, names, key, owner)
            (cell / 'scenarios.json').write_text(json.dumps(scenarios) + '\n')
            (cell / 'expected.json').write_text(json.dumps(expected) + '\n')
            checked = run('check', [cli, 'check', source, '--json'])
            if checked.get('sourceChecked') is not True:
                raise RuntimeError(f'{label}: source was not checked')
            compiled = run('compile', [cli, 'compile', source, '-o', cell / 'bundle', '--profile', profile,
                                       '--timeout', '180', '--json'])
            if compiled.get('artifactReady') is not True or compiled.get('proofVerified') != 'not-requested':
                raise RuntimeError(f'{label}: compile did not yield an unproved native package')
            abi = json.loads((cell / 'bundle/contract.midnight-abi.json').read_text())
            manifest = json.loads((cell / 'bundle/manifest.json').read_text())
            if manifest.get('sourceDigestSha256') != sha256(source):
                raise RuntimeError(f'{label}: original source/package binding mismatch')
            if (manifest.get('mapCapability') or {}).get('id') != CAPABILITIES[case]:
                raise RuntimeError(f'{label}: compiled capability mismatch')
            provenance = abi.get('frontendProvenance', {})
            vector_frontends = {'adabasic': 'AdaBasic', 'pascard': 'PasCard',
                                'karda': 'karda', 'cardalog': 'cardalog'}
            if case == 'c6' and language != 'cabol':
                provenance_ok = (provenance.get('format') == 'cabol-midnight-bounded-vector-provenance'
                                 and provenance.get('version') == 1
                                 and provenance.get('frontend') == vector_frontends[language])
            else:
                provenance_ok = (case == 'c6' or
                    provenance.get('frontend', provenance.get('privacyFrontend')) == language)
            if not provenance_ok:
                raise RuntimeError(f'{label}: compiled frontend provenance mismatch')
            callbacks = abi['declarationAbi']['witnessCallbacks']
            witness_args = []
            if case in ('c3', 'c7', 'c8'):
                if len(callbacks) != 1:
                    raise RuntimeError('private fixture must expose exactly one actual ABI callback')
                config = {'format': 'cabol-midnight-witness-config', 'version': 1,
                          'callbacks': {callbacks[0]['compactName']: {'kind': 'state-field', 'path': ['secret'],
                                       'type': {'kind': 'bytes', 'length': 32}}}}
                (cell / 'witness.json').write_text(json.dumps(config) + '\n')
                witness_args = ['--witness-config', cell / 'witness.json']
            elif callbacks:
                raise RuntimeError('unguarded fixture unexpectedly requires witnesses')
            vector_gate = None
            if case == 'c6':
                vector_gate = run('vector-arguments', [runtime / 'node',
                    ROOT / 'scripts/test/midnight_vector_direct_sparse.mjs',
                    cell / 'bundle', runtime, names['entries']['first']])
                if (vector_gate.get('refusedAtTypeGate') !=
                        ['first-hole', 'second-hole', 'explicit-undefined'] or
                        vector_gate.get('boundaryRefusals') !=
                        ['length-zero', 'length-one', 'length-three', 'negative',
                         'overflow', 'number', 'wrong-element'] or
                        vector_gate.get('validPairResult') != '7'):
                    raise RuntimeError(f'{label}: generated SDK vector argument gate failed')
            proved = run('prove', [cli, 'check', cell / 'bundle', '--prove', cell / 'scenarios.json',
                                   '--profile', profile, '--state-dir', cell / 'state', '--timeout', '180',
                                   '--json', *witness_args])
            evidence = run('inspect', [runtime / 'node', ROOT / 'scripts/test/midnight_installed_evidence.mjs',
                                      'inspect', runtime, cell, profile])
            if evidence['packageDigest'] != compiled.get('packageDigest'):
                raise RuntimeError(f'{label}: compiled/proved package binding mismatch')
            rows.append({'case': case, 'frontend': language, 'source': str(source.relative_to(ROOT)),
                         'sourceSha256': sha256(source), 'cliSha256': sha256(cli),
                         'capability': CAPABILITIES[case], 'proofAttestation': proved,
                         'evidence': evidence})
            if vector_gate is not None:
                rows[-1]['directSdkArgumentGate'] = vector_gate
            write_report()
            print(f'{label}: PASS ({evidence["nativeVerifiedCalls"]} native verifications, '
                  f'{evidence["ledgerReadbackCalls"]} ledger readbacks)', flush=True)
        report['complete'] = True
        report['nativeVerifiedCalls'] = sum(r['evidence']['nativeVerifiedCalls'] for r in rows)
        write_report()
        return 0
    finally:
        write_report()


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (RuntimeError, OSError, ValueError, KeyError, processes.DriverError) as error:
        print(f'installed Midnight qualification: {error}', file=sys.stderr)
        raise SystemExit(1)
