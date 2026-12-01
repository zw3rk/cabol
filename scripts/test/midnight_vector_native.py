#!/usr/bin/env python3
"""Qualify fixed Uint64 pairs, direct returns, and scalar read-after-write."""
from __future__ import annotations
import argparse
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
from types import SimpleNamespace
from urllib.parse import urlsplit
from midnight_transfer_native import module, ROOT, REVISION


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ['source', 'cli', 'descriptor-checker', 'runtime-root', 'profile',
                 'native-verifier', 'private-dir']:
        parser.add_argument('--' + name, type=Path, required=True)
    parser.add_argument('--timeout', type=int, default=240)
    args = parser.parse_args()
    if not 1 <= args.timeout <= 600:
        raise RuntimeError('per-command timeout must be between 1 and 600 seconds')
    os.umask(0o077)
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('private directory must be new or empty')
    if any((p / '.git').exists() for p in (private, *private.parents)):
        raise RuntimeError('private directory must be outside every checkout')
    private.mkdir(parents=True, exist_ok=True, mode=0o700)
    private.chmod(0o700)
    helper = module('vector_private_helpers', ROOT / 'scripts/test/midnight_map_private_native.py')
    family = module('vector_family_environment', ROOT / 'scripts/test/midnight_map_family_native.py')
    composition = module('vector_clean_environment', ROOT / 'scripts/test/midnight_composition_native.py')
    sha = helper.sha256
    signal.signal(signal.SIGINT, family.handle_signal)
    signal.signal(signal.SIGTERM, family.handle_signal)
    def run(argv, cwd, timeout, log, env):
        # Reuse the established owned-process-group supervisor, including
        # cleanup when the outer deadline sends SIGTERM to this driver.
        family.run_command(log.stem, argv, cwd=cwd, timeout=timeout,
                           private_dir=private, env=env)
        return SimpleNamespace(stdout=(private / f'{log.stem}.stdout.log').read_bytes())
    source, cli = args.source.resolve(strict=True), args.cli.resolve(strict=True)
    runtime_root = args.runtime_root.resolve(strict=True)
    verifier = args.native_verifier.resolve(strict=True)
    profile_path = args.profile.resolve(strict=True)
    sdk_driver = ROOT / 'scripts/test/midnight_vector_runtime.mjs'
    hashes = {str(p): sha(p) for p in [source, cli, sdk_driver, Path(__file__)]}
    env = composition.clean_execution_env(family, private)
    env.update({'TMP': str(private / 'tmp'), 'TEMP': str(private / 'tmp'),
                'CABOL_MIDNIGHT_RUNTIME_ROOT': str(runtime_root)})
    checked_source = json.loads(run([cli, 'check', source, '--json'], ROOT, args.timeout,
                                   private / 'check.log', env).stdout)
    if checked_source.get('sourceChecked') is not True:
        raise RuntimeError('source check did not establish the vector source')
    bundle = private / 'bundle'
    compiled = json.loads(run([cli, 'compile', source, '-o', bundle, '--profile', profile_path,
                              '--timeout', '120', '--json'], ROOT, args.timeout,
                             private / 'compile.log', env).stdout)
    if compiled.get('artifactReady') is not True or compiled.get('proofVerified') != 'not-requested':
        raise RuntimeError('native compilation did not produce an unproved artifact')
    descriptor = run([args.descriptor_checker.resolve(strict=True), bundle], ROOT, args.timeout,
                     private / 'descriptor.log', env)
    checked = json.loads(descriptor.stdout)
    if (checked.get('format') != 'cabol-midnight-validated-bundle'
            or checked.get('packageDigest') != compiled.get('packageDigest')
            or 'mapCapability' in checked.get('manifest', {})):
        raise RuntimeError('production descriptor did not validate a scalar-ledger vector bundle')
    checked_path = private / 'checked.json'
    checked_path.write_bytes(descriptor.stdout)
    direct = json.loads(run([runtime_root / 'node', ROOT / 'scripts/test/midnight_vector_direct_sparse.mjs',
                             bundle, runtime_root], ROOT, args.timeout, private / 'direct-sparse.log', env).stdout)
    if (direct.get('refusedAtTypeGate') != ['first-hole', 'second-hole', 'explicit-undefined']
            or direct.get('validPairResult') != '7'):
        raise RuntimeError('generated SDK vector argument type gate did not enforce dense pairs')
    profile = json.loads(profile_path.read_text())
    endpoint = profile.get('endpoints', {}).get('proofServer')
    if not isinstance(endpoint, str) or urlsplit(endpoint).hostname not in {'127.0.0.1', 'localhost', '::1'}:
        raise RuntimeError('proof-server endpoint must be loopback')
    identity = module('vector_service_identity', ROOT / 'scripts/midnight/proof_service_qualification.py')
    if identity.fetch_version(endpoint, timeout=5) != '8.0.3':
        raise RuntimeError('local proof service must report the pinned 8.0.3 version')
    pin = {'path': str(verifier), 'sha256': sha(verifier), 'sourceRevision': REVISION}
    if profile.get('nativeVerifier') != pin:
        raise RuntimeError('profile does not pin the invoked native verifier')
    version = json.loads(run([verifier, '--version'], ROOT, args.timeout,
                             private / 'verifier-version.log', env).stdout)
    if (version.get('status') != 'identity' or version.get('ledgerVersion') != '8.0.3'
            or version.get('sourceRevision') != REVISION or version.get('proofVerifying') is not True):
        raise RuntimeError('native verifier identity/feature mismatch')
    outcome = run([runtime_root / 'node', sdk_driver, bundle, runtime_root, private,
                   checked_path, profile_path], ROOT, args.timeout, private / 'runtime.log', env)
    result = json.loads(outcome.stdout)
    if (result.get('format') != 'cabol-midnight-fixed-vector-sdk-cycle'
            or result.get('packageDigest') != compiled.get('packageDigest')
            or result.get('proofCount') != 13 or result.get('nativeVerifiedCalls') != 13
            or len(result.get('accepted', [])) != 13 or result.get('chainSubmitted') is not False
            or result.get('malformedArgumentsRefusedBeforeProviders') is not True
            or len(result.get('argumentRefusals', [])) != 8):
        raise RuntimeError('SDK/native vector scenario did not establish the required outcomes')
    if any(sha(Path(p)) != digest for p, digest in hashes.items()):
        raise RuntimeError('source, compiler or harness changed during the scenario')
    report = {'format': 'cabol-midnight-fixed-vector-driver', 'version': 1,
              'source': str(source), 'sourceSha256': hashes[str(source)],
              'cliSha256': hashes[str(cli)], 'sdkDriverSha256': hashes[str(sdk_driver)],
              'driverSha256': hashes[str(Path(__file__))], 'runtimeRoot': str(runtime_root),
              'proofServerVersion': '8.0.3', 'nativeVerifier': pin,
              'directSdkArgumentGate': direct, 'scenario': result}
    serialized = json.dumps(report, separators=(',', ':')) + '\n'
    (private / 'driver-result.json').write_text(serialized)
    sys.stdout.write(serialized)
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (RuntimeError, OSError, subprocess.TimeoutExpired, json.JSONDecodeError) as error:
        print(f'midnight vector driver: {error}', file=sys.stderr)
        raise SystemExit(1)
