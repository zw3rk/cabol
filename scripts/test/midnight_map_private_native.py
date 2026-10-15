#!/usr/bin/env python3
"""Bounded public-CLI and SDK qualification for the private C3 map fixture."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import signal
import secrets
import stat
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'test/midnight_family/fixtures/map_private_accounting.cabol'
RUNTIME = ROOT / 'scripts/test/midnight_map_private_runtime.mjs'
MAP = {
    'entries': {'initialize': 'INITIALIZE', 'debit': 'DEBIT', 'read': 'READ-BALANCE'},
    'keys': {'absent': '1f1e1d1c1b1a191817161514131211100f0e0d0c0b0a09080706050403020100'},
    'values': {'initial': '171205'},
}
CAPABILITY = 'c3-map-guarded-rmw-bytes32-uint64-v1'


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open('rb') as source:
        for block in iter(lambda: source.read(1024 * 1024), b''):
            digest.update(block)
    return digest.hexdigest()


def run(argv: list[str], cwd: Path, timeout: int, log: Path) -> subprocess.CompletedProcess[bytes]:
    process = subprocess.Popen([str(x) for x in argv], cwd=cwd, stdin=subprocess.DEVNULL,
                               stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                               start_new_session=True, env={**{k: v for k, v in os.environ.items()
                               if not k.startswith(('CABOL_MIDNIGHT_', 'CABOL_PRIVACY_'))},
                               'CABOL_MIDNIGHT_MAP_READS': '1'})
    try:
        stdout, stderr = process.communicate(timeout=timeout)
    except subprocess.TimeoutExpired:
        try:
            os.killpg(process.pid, signal.SIGTERM)
        except ProcessLookupError:
            pass
        try:
            stdout, stderr = process.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            stdout, stderr = process.communicate(timeout=3)
        raise RuntimeError(f'{Path(argv[0]).name} exceeded {timeout}s deadline') from None
    result = subprocess.CompletedProcess(argv, process.returncode, stdout, stderr)
    fd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'wb') as stream:
        stream.write(result.stdout + b'\n--- stderr ---\n' + result.stderr)
    if result.returncode:
        raise RuntimeError(f'{Path(argv[0]).name} failed with exit {result.returncode}; see private logs')
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cli', type=Path, required=True)
    parser.add_argument('--descriptor-checker', type=Path, required=True)
    parser.add_argument('--runtime-root', type=Path, required=True)
    parser.add_argument('--profile', type=Path, required=True)
    parser.add_argument('--native-verifier', type=Path, required=True)
    parser.add_argument('--private-dir', type=Path, required=True)
    parser.add_argument('--timeout', type=int, default=240)
    args = parser.parse_args()
    os.umask(0o077)
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('private directory must be new or empty')
    private.mkdir(parents=True, exist_ok=True, mode=0o700); private.chmod(0o700)
    if stat.S_IMODE(private.stat().st_mode) != 0o700:
        raise RuntimeError('private directory must have mode 0700')
    if any((p / '.git').exists() for p in (private, *private.parents)):
        raise RuntimeError('private directory must be outside every checkout')
    bundle = private / 'bundle'
    mapping = private / 'mapping.json'
    mapping.write_text(json.dumps(MAP)); mapping.chmod(0o600)
    env = {k: v for k, v in os.environ.items()
           if not k.startswith(('CABOL_MIDNIGHT_', 'CABOL_PRIVACY_'))}
    env['CABOL_MIDNIGHT_MAP_READS'] = '1'
    # Raw owner/wrong witnesses are held only in the private run directory.
    secret_doc = {'owner': secrets.token_hex(32), 'wrong': secrets.token_hex(32)}
    while secret_doc['owner'] == secret_doc['wrong']:
        secret_doc['wrong'] = secrets.token_hex(32)
    secret_path = private / 'secrets.json'
    secret_path.write_text(json.dumps(secret_doc)); secret_path.chmod(0o600)
    module_path = private / 'witness.mjs'
    module_path.write_text('export const version=1; export function getSecret({privateState}) { return [privateState, privateState.secret]; }\n')
    module_path.chmod(0o600)
    checked = run([args.cli, 'check', SOURCE, '--json'], ROOT, args.timeout, private / 'check.log')
    if json.loads(checked.stdout).get('sourceChecked') is not True:
        raise RuntimeError('public source check did not confirm the fixture')
    compiled = run([args.cli, 'compile', SOURCE, '-o', bundle, '--profile', args.profile,
                    '--timeout', '120', '--json'], ROOT, args.timeout, private / 'compile.log')
    compile_report = json.loads(compiled.stdout)
    if compile_report.get('artifactReady') is not True or compile_report.get('proofVerified') != 'not-requested':
        raise RuntimeError('public compile did not produce an unproved artifact')
    manifest = json.loads((bundle / 'manifest.json').read_text())
    cap = manifest.get('mapCapability')
    if not isinstance(cap, dict) or any(cap.get(k) != v for k, v in {
            'id': CAPABILITY, 'cell': 0, 'keyWidth': 32, 'valueWidth': 8}.items()):
        raise RuntimeError('compiled package lacks the exact C3 capability header')
    abi = json.loads((bundle / 'contract.midnight-abi.json').read_text())
    callbacks = abi.get('declarationAbi', {}).get('witnessCallbacks', [])
    if len(callbacks) != 1:
        raise RuntimeError('fixture ABI must expose exactly one loader-derived witness callback')
    config = {'format': 'cabol-midnight-witness-config', 'version': 1,
              'callbacks': {callbacks[0]['compactName']: {'kind': 'module', 'version': 1,
                  'modulePath': str(module_path), 'exportName': 'getSecret'}}}
    config_path = private / 'witness-config.json'
    config_path.write_text(json.dumps(config)); config_path.chmod(0o600)
    descriptor = run([args.descriptor_checker, bundle], ROOT, args.timeout, private / 'descriptor.log')
    descriptor_doc = json.loads(descriptor.stdout)
    if descriptor_doc.get('format') != 'cabol-midnight-validated-bundle' or descriptor_doc.get('manifest') != manifest:
        raise RuntimeError('production descriptor did not validate the exact compiled package')
    checked_path = private / 'checked.json'
    checked_path.write_text(descriptor.stdout.decode()); checked_path.chmod(0o600)
    node = args.runtime_root.resolve() / 'node'
    runtime_result = run([node, RUNTIME, bundle, args.runtime_root, private, mapping,
                          checked_path, args.profile, args.native_verifier],
                         ROOT, args.timeout, private / 'runtime.log')
    result = json.loads(runtime_result.stdout)
    if result.get('format') != 'cabol-midnight-map-private-sdk-cycle' or result.get('capability') != CAPABILITY:
        raise RuntimeError('C3 SDK runtime did not report the expected capability cycle')
    print(json.dumps({'format': 'cabol-midnight-map-private-driver', 'version': 1,
                      'source': str(SOURCE.relative_to(ROOT)), 'capability': CAPABILITY,
                      'cli': str(args.cli.resolve()), 'cliSha256': sha256(args.cli.resolve()),
                      'runtimeRoot': str(args.runtime_root.resolve()),
                      'nativeVerifier': str(args.native_verifier.resolve()),
                      'packageDigest': compile_report.get('packageDigest'), **result}, separators=(',', ':')))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (RuntimeError, OSError, subprocess.TimeoutExpired, json.JSONDecodeError) as error:
        print(f'midnight private map driver: {error}', file=sys.stderr)
        raise SystemExit(1)
