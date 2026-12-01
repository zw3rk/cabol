#!/usr/bin/env python3
"""Compile checked C4/C5/C7/C8 sources and run real SDK/native-ledger transfers."""
from __future__ import annotations

import argparse
import importlib.util
import json
import os
from pathlib import Path
import re
import signal
import stat
import subprocess
import sys
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
REVISION = '615be91b079ed8df4026c1fd75352ea6d49de1a4'
MAPPING_C4 = {
    'cell': 'BALANCES',
    'entries': {'initialize': 'SEED-ACCOUNT', 'transfer': 'TRANSFER', 'read': 'READ-BALANCE'},
    'keys': dict(zip(('source', 'target', 'absent', 'wideSource', 'wideTarget'),
                     (f'{n:02x}' * 32 for n in range(1, 6)))),
}
MAPPING_C5 = {
    'cells': {'source': 'BALANCES', 'target': 'RESERVES'},
    'entries': {'initializeSource': 'SEED-BALANCE', 'initializeTarget': 'SEED-RESERVE',
                'transfer': 'MOVE-TO-RESERVE', 'readSource': 'READ-BALANCE',
                'readTarget': 'READ-RESERVE'},
    'keys': dict(zip(('primary', 'absent', 'wide', 'full'),
                     (f'{n:02x}' * 32 for n in range(1, 5)))),
}
MAPPING_C7 = MAPPING_C4
MAPPING_C8 = MAPPING_C5
CASES = {
    'c4': {'source': 'map_transfer.cabol', 'runtime': 'midnight_transfer_runtime.mjs',
           'capability': 'c4-map-transfer-bytes32-uint64-v1', 'header': {'cell': 0},
           'format': 'cabol-midnight-c4-transfer', 'mapping': MAPPING_C4},
    'c5': {'source': 'map_cross_cell_transfer.cabol', 'runtime': 'midnight_cross_cell_runtime.mjs',
           'capability': 'c5-map-cross-cell-transfer-bytes32-uint64-v1', 'header': {'cells': [0, 1]},
           'format': 'cabol-midnight-c5-cross-cell', 'mapping': MAPPING_C5},
    'c7': {'source': 'map_private_transfer.cabol', 'runtime': 'midnight_transfer_runtime.mjs',
           'capability': 'c7-map-guarded-transfer-bytes32-uint64-v1', 'header': {'cell': 0},
           'format': 'cabol-midnight-c7-guarded-transfer', 'mapping': MAPPING_C7, 'guarded': True},
    'c8': {'source': 'map_private_cross_cell_transfer.cabol', 'runtime': 'midnight_cross_cell_runtime.mjs',
           'capability': 'c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1', 'header': {'cells': [0, 1]},
           'format': 'cabol-midnight-c8-guarded-cross-cell-transfer', 'mapping': MAPPING_C8,
           'guarded': True},
}


def module(name: str, source: Path):
    spec = importlib.util.spec_from_file_location(name, source)
    if spec is None or spec.loader is None:
        raise RuntimeError(f'required local helper unavailable: {source.name}')
    loaded = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = loaded
    spec.loader.exec_module(loaded)
    return loaded


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--case', choices=sorted(CASES), default='c4')
    parser.add_argument('--frontend', choices=['cabol', 'adabasic', 'pascard', 'karda', 'cardalog'], default='cabol')
    parser.add_argument('--source', type=Path)
    parser.add_argument('--mapping', type=Path)
    parser.add_argument('--cli', type=Path, required=True)
    parser.add_argument('--descriptor-checker', type=Path, required=True)
    parser.add_argument('--runtime-root', type=Path, required=True)
    parser.add_argument('--profile', type=Path, required=True)
    parser.add_argument('--native-verifier', type=Path, required=True)
    parser.add_argument('--private-dir', type=Path, required=True)
    parser.add_argument('--timeout', type=int, default=240)
    args = parser.parse_args()
    case = CASES[args.case]
    source = (args.source or ROOT / 'test/midnight_family/fixtures' / case['source']).resolve(strict=True)
    if not source.is_relative_to(ROOT):
        raise RuntimeError('fixture source must be inside the candidate checkout')
    mapping_doc = json.loads(args.mapping.resolve(strict=True).read_text()) if args.mapping else case['mapping']
    expected_mapping = case['mapping']
    if (not isinstance(mapping_doc, dict) or set(mapping_doc) != set(expected_mapping)
            or not isinstance(mapping_doc.get('entries'), dict)
            or set(mapping_doc['entries']) != set(expected_mapping['entries'])
            or not all(isinstance(name, str) and name for name in mapping_doc['entries'].values())
            or not isinstance(mapping_doc.get('keys'), dict)
            or set(mapping_doc['keys']) != set(expected_mapping['keys'])
            or not all(isinstance(key, str) and re.fullmatch(r'[0-9a-fA-F]{64}', key)
                       for key in mapping_doc['keys'].values())
            or len({key.lower() for key in mapping_doc['keys'].values()}) != len(expected_mapping['keys'])):
        raise RuntimeError('mapping must be a plain entry/cell/key object for the selected transfer case')
    if args.case in ('c4', 'c7'):
        if not isinstance(mapping_doc['cell'], str) or not mapping_doc['cell']:
            raise RuntimeError('C4 mapping needs one nonempty source cell name')
    elif (not isinstance(mapping_doc['cells'], dict)
          or set(mapping_doc['cells']) != {'source', 'target'}
          or not all(isinstance(name, str) and name for name in mapping_doc['cells'].values())
          or mapping_doc['cells']['source'] == mapping_doc['cells']['target']):
        raise RuntimeError('C5 mapping needs distinct source and target cell names')
    runtime = ROOT / 'scripts/test' / case['runtime']
    if not 1 <= args.timeout <= 600:
        raise RuntimeError('per-command timeout must be between 1 and 600 seconds')
    os.umask(0o077)
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('private directory must be new or empty')
    if any((parent / '.git').exists() for parent in (private, *private.parents)):
        raise RuntimeError('private directory must be outside every checkout')
    private.mkdir(parents=True, exist_ok=True, mode=0o700)
    private.chmod(0o700)
    if stat.S_IMODE(private.stat().st_mode) != 0o700:
        raise RuntimeError('private directory must have mode 0700')
    helpers = module('transfer_private_helpers', ROOT / 'scripts/test/midnight_map_private_native.py')
    family = module('transfer_family_env', ROOT / 'scripts/test/midnight_map_family_native.py')
    helpers.PROCESS_DRIVER = family
    signal.signal(signal.SIGINT, family.handle_signal)
    signal.signal(signal.SIGTERM, family.handle_signal)
    composition = module('transfer_composition_env', ROOT / 'scripts/test/midnight_composition_native.py')
    run, sha256 = helpers.run, helpers.sha256
    runtime_root = args.runtime_root.expanduser().resolve(strict=True)
    profile_path = args.profile.expanduser().resolve(strict=True)
    verifier_path = args.native_verifier.expanduser().resolve(strict=True)
    env = composition.clean_execution_env(family, private)
    env.update({'TMP': str(private / 'tmp'), 'TEMP': str(private / 'tmp'),
                'CABOL_MIDNIGHT_RUNTIME_ROOT': str(runtime_root)})
    source_hash, runtime_hash = sha256(source), sha256(runtime)
    driver_hash = sha256(Path(__file__))
    cli_hash = sha256(args.cli.resolve(strict=True))
    bundle = private / 'bundle'
    mapping = private / 'mapping.json'
    mapping.write_text(json.dumps(mapping_doc) + '\n')
    checked = json.loads(run([args.cli, 'check', source, '--json'], ROOT,
                             args.timeout, private / 'check.log', env).stdout)
    if checked.get('sourceChecked') is not True:
        raise RuntimeError('public source check did not confirm the transfer source')
    compiled = json.loads(run([args.cli, 'compile', source, '-o', bundle,
                              '--profile', profile_path, '--timeout', '120', '--json'],
                             ROOT, args.timeout, private / 'compile.log', env).stdout)
    if compiled.get('artifactReady') is not True or compiled.get('proofVerified') != 'not-requested':
        raise RuntimeError('public compile did not produce an unproved native artifact')
    manifest = json.loads((bundle / 'manifest.json').read_text())
    cap = manifest.get('mapCapability')
    if not isinstance(cap, dict) or any(cap.get(k) != v for k, v in {
            'id': case['capability'], **case['header'], 'keyWidth': 32, 'valueWidth': 8}.items()):
        raise RuntimeError('compiled package lacks the exact transfer capability header')
    abi = json.loads((bundle / 'contract.midnight-abi.json').read_text())
    provenance = abi.get('frontendProvenance', {})
    if case.get('guarded'):
        provenance_ok = (provenance.get('format') == 'cabol-midnight-map-privacy-input-v1'
                         and provenance.get('privacyFrontend') == args.frontend
                         and provenance.get('map', {}).get('frontend') == args.frontend)
    else:
        provenance_ok = (provenance.get('format') == 'cabol-midnight-map-input-v1'
                         and provenance.get('frontend') == args.frontend
                         and provenance.get('target') == 'MIDNIGHT-ZKIR-V1')
    if not provenance_ok:
        raise RuntimeError('compiled package lacks checked frontend map provenance')
    descriptor = run([args.descriptor_checker, bundle], ROOT, args.timeout,
                     private / 'descriptor.log', env)
    checked_bundle = json.loads(descriptor.stdout)
    if (checked_bundle.get('format') != 'cabol-midnight-validated-bundle'
            or checked_bundle.get('manifest') != manifest
            or checked_bundle.get('packageDigest') != compiled.get('packageDigest')):
        raise RuntimeError('production descriptor did not validate the exact package')
    descriptor_path = private / 'checked.json'
    descriptor_path.write_bytes(descriptor.stdout)
    preflight = None
    if args.case == 'c4':
        preflight = json.loads(run([runtime_root / 'node',
                                   ROOT / 'scripts/test/midnight_transfer_preflight_probe.mjs',
                                   bundle, runtime_root, mapping], ROOT, args.timeout,
                                  private / 'preflight.log', env).stdout)
        if (preflight.get('noWriteBeforeRefusal') is not True
                or preflight.get('readQueries') != 2 or preflight.get('insertQueries') != 0):
            raise RuntimeError('actual SDK preflight attempted a write before overflow refusal')
    profile = json.loads(profile_path.read_text())
    endpoint = profile.get('endpoints', {}).get('proofServer')
    if not isinstance(endpoint, str) or urlsplit(endpoint).hostname not in {'127.0.0.1', 'localhost', '::1'}:
        raise RuntimeError('proof-server endpoint must be loopback')
    identity = module('transfer_service_identity', ROOT / 'scripts/midnight/proof_service_qualification.py')
    observed_version = identity.fetch_version(endpoint, timeout=5)
    if observed_version != '8.0.3':
        raise RuntimeError('local proof service must report the pinned 8.0.3 version')
    verifier_hash = sha256(verifier_path)
    if profile.get('nativeVerifier') != {
            'path': str(verifier_path), 'sha256': verifier_hash, 'sourceRevision': REVISION}:
        raise RuntimeError('profile must pin the exact invoked native verifier')
    verifier_version = json.loads(run([verifier_path, '--version'], ROOT, args.timeout,
                                     private / 'verifier-version.log', env).stdout)
    if (verifier_version.get('status') != 'identity' or verifier_version.get('ledgerVersion') != '8.0.3'
            or verifier_version.get('sourceRevision') != REVISION
            or verifier_version.get('proofVerifying') is not True):
        raise RuntimeError('native verifier identity does not match the required feature-enabled build')
    outcome = run([runtime_root / 'node', runtime, bundle, runtime_root, private, mapping,
                   descriptor_path, profile_path, verifier_path], ROOT, args.timeout,
                  private / 'runtime.log', env)
    result = json.loads(outcome.stdout)
    if (result.get('format') != case['format'] + '-runtime'
            or result.get('version') != 1 or result.get('derivedCapability') != cap
            or result.get('packageDigest') != compiled.get('packageDigest')
            or result.get('chainSubmitted') is not False
            or result.get('swappedAmountProofRejected') is not True
            or result.get('staleStateApplyRejected') is not True
            or result.get('preflightNoWritesBeforeRefusal') is not True
            or result.get('overflowPreflightReadQueries') != 2
            or result.get('overflowPreflightInsertQueries') != 0
            or result.get('allRefusalsBeforeProofAndStateUnchanged') is not True):
        raise RuntimeError('SDK/native scenario did not establish the required transfer outcomes')
    if case.get('guarded'):
        required_refusals = ({'same-key-empty', 'same-key-present', 'same-key-zero',
                              'missing-source-empty', 'missing-source', 'missing-target',
                              'underflow', 'overflow', 'wrong-witness-zero'} if args.case == 'c7'
                             else {'missing-both', 'missing-source', 'missing-target',
                                   'underflow', 'overflow', 'wrong-witness-zero'})
        refusals = result.get('refusals')
        if not isinstance(refusals, dict) or not all(refusals.get(name) is True
                                                     for name in required_refusals):
            raise RuntimeError('guarded transfer did not establish every rejection control')
    proof_count = result.get('totalProofCount')
    if (type(proof_count) is not int or proof_count < 1
            or result.get('nativeVerifiedTransactions') != proof_count
            or result.get('acceptedProofCount') != len(result.get('accepted', []))
            or proof_count != result.get('acceptedProofCount', 0) + 1):
        raise RuntimeError('SDK/native proof counts do not agree')
    if (sha256(source) != source_hash or sha256(runtime) != runtime_hash
            or sha256(args.cli.resolve()) != cli_hash or sha256(Path(__file__)) != driver_hash):
        raise RuntimeError('source, driver or CLI changed during the scenario')
    report = {'format': case['format'] + '-driver', 'version': 1,
              'source': str(source.relative_to(ROOT)), 'frontend': args.frontend, 'sourceSha256': source_hash,
              'cliSha256': cli_hash, 'sdkDriverSha256': runtime_hash,
              'driverSha256': driver_hash,
              'runtimeRoot': str(runtime_root), 'proofServerVersion': observed_version,
              'nativeVerifier': {**profile['nativeVerifier'], 'ledgerVersion': '8.0.3'},
              'preflight': preflight, 'scenario': result}
    serialized = json.dumps(report, separators=(',', ':')) + '\n'
    (private / 'driver-result.json').write_text(serialized)
    sys.stdout.write(serialized)
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (RuntimeError, OSError, subprocess.TimeoutExpired, json.JSONDecodeError) as error:
        print(f'midnight transfer driver: {error}', file=sys.stderr)
        raise SystemExit(1)
