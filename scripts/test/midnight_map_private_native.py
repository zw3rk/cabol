#!/usr/bin/env python3
"""Bounded public-CLI and SDK qualification for the private C3 map fixture."""
from __future__ import annotations

import argparse
import hashlib
import importlib.util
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
    'values': {'initial': '171205'},
}
CAPABILITY = 'c3-map-guarded-rmw-bytes32-uint64-v1'
PROCESS_DRIVER = None


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open('rb') as source:
        for block in iter(lambda: source.read(1024 * 1024), b''):
            digest.update(block)
    return digest.hexdigest()


def run(argv: list[str], cwd: Path, timeout: int, log: Path,
        env: dict[str, str] | None = None) -> subprocess.CompletedProcess[bytes]:
    if PROCESS_DRIVER is None:
        raise RuntimeError('bounded process supervisor was not initialized')
    effective_env = env or {**{k: v for k, v in os.environ.items()
                               if not k.startswith(('CABOL_MIDNIGHT_', 'CABOL_PRIVACY_'))},
                            'CABOL_MIDNIGHT_MAP_READS': '1'}
    label = PROCESS_DRIVER.safe_label(log.stem)
    PROCESS_DRIVER.run_command(label, argv, cwd=cwd, env=effective_env, timeout=timeout,
                               private_dir=log.parent)
    stdout_path = log.parent / f'{label}.stdout.log'
    stderr_path = log.parent / f'{label}.stderr.log'
    stdout, stderr = stdout_path.read_bytes(), stderr_path.read_bytes()
    result = subprocess.CompletedProcess(argv, 0, stdout, stderr)
    fd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'wb') as stream:
        stream.write(result.stdout + b'\n--- stderr ---\n' + result.stderr)
    if result.returncode:
        raise RuntimeError(f'{Path(argv[0]).name} failed with exit {result.returncode}; see private logs')
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cli', type=Path, required=True)
    parser.add_argument('--source', type=Path, default=SOURCE,
                        help='private-accounting fixture for the selected frontend')
    parser.add_argument('--frontend', default='cabol',
                        help='frontend provenance expected in the checked ABI')
    parser.add_argument('--mapping', type=Path,
                        help='JSON map-entry/value mapping; defaults to the CABOL fixture')
    parser.add_argument('--descriptor-checker', type=Path, required=True)
    parser.add_argument('--runtime-root', type=Path, required=True)
    parser.add_argument('--profile', type=Path, required=True)
    parser.add_argument('--native-verifier', type=Path, required=True)
    parser.add_argument('--private-dir', type=Path, required=True)
    parser.add_argument('--timeout', type=int, default=240)
    args = parser.parse_args()
    source_path = args.source.expanduser().resolve(strict=True)
    try:
        source_label = str(source_path.relative_to(ROOT))
    except ValueError:
        raise RuntimeError('fixture source must be inside the candidate checkout') from None
    mapping_doc = (json.loads(args.mapping.expanduser().resolve(strict=True).read_text())
                   if args.mapping else MAP)
    if (not isinstance(mapping_doc, dict) or not isinstance(mapping_doc.get('entries'), dict)
            or not all(isinstance(mapping_doc['entries'].get(name), str) and mapping_doc['entries'][name]
                       for name in ('initialize', 'debit', 'read'))
            or not isinstance(mapping_doc.get('values'), dict)
            or not isinstance(mapping_doc['values'].get('initial'), str)):
        raise RuntimeError('mapping must provide initialize/debit/read entries and an initial value')
    os.umask(0o077)
    private = args.private_dir.expanduser().resolve()
    if private.exists() and (not private.is_dir() or any(private.iterdir())):
        raise RuntimeError('private directory must be new or empty')
    private.mkdir(parents=True, exist_ok=True, mode=0o700); private.chmod(0o700)
    if stat.S_IMODE(private.stat().st_mode) != 0o700:
        raise RuntimeError('private directory must have mode 0700')
    if any((p / '.git').exists() for p in (private, *private.parents)):
        raise RuntimeError('private directory must be outside every checkout')
    family_spec = importlib.util.spec_from_file_location('map_family_native', ROOT / 'scripts/test/midnight_map_family_native.py')
    if family_spec is None or family_spec.loader is None:
        raise RuntimeError('established clean execution environment is unavailable')
    family_driver = importlib.util.module_from_spec(family_spec)
    family_spec.loader.exec_module(family_driver)
    global PROCESS_DRIVER
    PROCESS_DRIVER = family_driver
    signal.signal(signal.SIGINT, family_driver.handle_signal)
    signal.signal(signal.SIGTERM, family_driver.handle_signal)
    composition_path = ROOT / 'scripts/test/midnight_composition_native.py'
    composition_spec = importlib.util.spec_from_file_location('midnight_composition_native', composition_path)
    if composition_spec is None or composition_spec.loader is None:
        raise RuntimeError('established clean execution environment is unavailable')
    composition_driver = importlib.util.module_from_spec(composition_spec)
    sys.modules[composition_spec.name] = composition_driver
    composition_spec.loader.exec_module(composition_driver)
    execution_env = composition_driver.clean_execution_env(family_driver, private)
    execution_env.update({'TMP': str(private / 'tmp'), 'TEMP': str(private / 'tmp'),
        'CABOL_MIDNIGHT_RUNTIME_ROOT': str(args.runtime_root.resolve())})
    bundle = private / 'bundle'
    mapping = private / 'mapping.json'
    mapping.write_text(json.dumps(mapping_doc)); mapping.chmod(0o600)
    # Raw owner/wrong witnesses are held only in the private run directory.
    secret_doc = {'owner': secrets.token_hex(32), 'wrong': secrets.token_hex(32)}
    while secret_doc['owner'] == secret_doc['wrong']:
        secret_doc['wrong'] = secrets.token_hex(32)
    secret_path = private / 'secrets.json'
    secret_path.write_text(json.dumps(secret_doc)); secret_path.chmod(0o600)
    module_path = private / 'witness.mjs'
    module_path.write_text('export const version=1; export function getSecret({privateState}) { return [privateState, privateState.secret]; }\n')
    module_path.chmod(0o600)
    checked = run([args.cli, 'check', source_path, '--json'], ROOT, args.timeout, private / 'check.log', execution_env)
    if json.loads(checked.stdout).get('sourceChecked') is not True:
        raise RuntimeError('public source check did not confirm the fixture')
    compiled = run([args.cli, 'compile', source_path, '-o', bundle, '--profile', args.profile,
                    '--timeout', '120', '--json'], ROOT, args.timeout, private / 'compile.log', execution_env)
    compile_report = json.loads(compiled.stdout)
    if compile_report.get('artifactReady') is not True or compile_report.get('proofVerified') != 'not-requested':
        raise RuntimeError('public compile did not produce an unproved artifact')
    manifest = json.loads((bundle / 'manifest.json').read_text())
    cap = manifest.get('mapCapability')
    if not isinstance(cap, dict) or any(cap.get(k) != v for k, v in {
            'id': CAPABILITY, 'cell': 0, 'keyWidth': 32, 'valueWidth': 8}.items()):
        raise RuntimeError('compiled package lacks the exact C3 capability header')
    abi = json.loads((bundle / 'contract.midnight-abi.json').read_text())
    provenance = abi.get('frontendProvenance', {})
    if (provenance.get('format') != 'cabol-midnight-map-privacy-input-v1'
            or provenance.get('privacyFrontend') != args.frontend
            or provenance.get('map', {}).get('frontend') != args.frontend):
        raise RuntimeError('compiled ABI does not preserve the requested map/privacy provenance')
    protected_entries = provenance.get('protectedMapEntries')
    abi_entries = abi.get('declarationAbi', {}).get('entries', [])
    debit_rows = [entry for entry in abi_entries
                  if entry.get('sourceName') == mapping_doc['entries']['debit']]
    if len(debit_rows) != 1 or not isinstance(debit_rows[0].get('compactName'), str):
        raise RuntimeError('compiled ABI must resolve the selected debit source name exactly once')
    if protected_entries != [debit_rows[0]['compactName']]:
        raise RuntimeError('compiled ABI does not mark the mapped debit entry as protected')
    privacy_declarations = provenance.get('privacyDeclarations')
    if not isinstance(privacy_declarations, list) or not privacy_declarations:
        raise RuntimeError('compiled ABI lacks privacy declaration identities')
    declaration_ids = set()
    for declaration in privacy_declarations:
        identity = declaration.get('id', {})
        if identity.get('frontend') != args.frontend or not isinstance(identity.get('ordinal'), int):
            raise RuntimeError('compiled ABI has an invalid privacy declaration identity')
        declaration_ids.add(identity['ordinal'])
    privacy_entries = provenance.get('privacyEntries')
    if (not isinstance(privacy_entries, list) or len(privacy_entries) != 1
            or privacy_entries[0].get('name') != mapping_doc['entries']['debit']):
        raise RuntimeError('compiled ABI lacks the protected debit privacy entry')
    privacy_entry = privacy_entries[0]
    privacy_entry_id = privacy_entry.get('id', {})
    if (privacy_entry_id.get('frontend') != args.frontend
            or not isinstance(privacy_entry_id.get('ordinal'), int)
            or not privacy_entry.get('arguments')
            or any(argument.get('frontend') != args.frontend
                   or argument.get('ordinal') not in declaration_ids
                   for argument in privacy_entry['arguments'])):
        raise RuntimeError('compiled ABI privacy entry identities do not link to declarations')
    callbacks = abi.get('declarationAbi', {}).get('witnessCallbacks', [])
    if len(callbacks) != 1:
        raise RuntimeError('fixture ABI must expose exactly one loader-derived witness callback')
    config = {'format': 'cabol-midnight-witness-config', 'version': 1,
              'callbacks': {callbacks[0]['compactName']: {'kind': 'module', 'version': 1,
                  'modulePath': str(module_path), 'exportName': 'getSecret'}}}
    config_path = private / 'witness-config.json'
    config_path.write_text(json.dumps(config)); config_path.chmod(0o600)
    descriptor = run([args.descriptor_checker, bundle], ROOT, args.timeout, private / 'descriptor.log', execution_env)
    descriptor_doc = json.loads(descriptor.stdout)
    if (descriptor_doc.get('format') != 'cabol-midnight-validated-bundle'
            or descriptor_doc.get('manifest') != manifest
            or descriptor_doc.get('packageDigest') != compile_report.get('packageDigest')):
        raise RuntimeError('production descriptor did not validate the exact compiled package')
    checked_path = private / 'checked.json'
    checked_path.write_text(descriptor.stdout.decode()); checked_path.chmod(0o600)
    node = args.runtime_root.resolve() / 'node'
    profile_doc = json.loads(args.profile.expanduser().resolve(strict=True).read_text())
    endpoint = profile_doc.get('endpoints', {}).get('proofServer')
    from urllib.parse import urlsplit
    if not isinstance(endpoint, str) or urlsplit(endpoint).hostname not in {'127.0.0.1', 'localhost', '::1'}:
        raise RuntimeError('proof-server endpoint must be loopback')
    validator_spec = importlib.util.spec_from_file_location('proof_service_qualification',
        ROOT / 'scripts/midnight/proof_service_qualification.py')
    if validator_spec is None or validator_spec.loader is None:
        raise RuntimeError('proof-service identity checker is unavailable')
    validator = importlib.util.module_from_spec(validator_spec); validator_spec.loader.exec_module(validator)
    observed_version = validator.fetch_version(endpoint, timeout=5)
    if observed_version != '8.0.3':
        raise RuntimeError(f'local proof service version mismatch: observed {observed_version!r}')
    verifier_path = args.native_verifier.expanduser().resolve(strict=True)
    verifier_digest = sha256(verifier_path)
    pin = profile_doc.get('nativeVerifier')
    expected_revision = '615be91b079ed8df4026c1fd75352ea6d49de1a4'
    if (not isinstance(pin, dict) or pin.get('path') != str(verifier_path)
            or pin.get('sha256') != verifier_digest or pin.get('sourceRevision') != expected_revision):
        raise RuntimeError('profile does not pin the invoked official native verifier bytes')
    helper_version = json.loads(run([verifier_path, '--version'], ROOT, args.timeout,
        private / 'native-verifier-version.log', execution_env).stdout)
    if (helper_version.get('status') != 'identity' or helper_version.get('ledgerVersion') != '8.0.3'
            or helper_version.get('sourceRevision') != expected_revision or helper_version.get('proofVerifying') is not True):
        raise RuntimeError('native verifier identity/version does not match its profile pin')
    runtime_result = run([node, RUNTIME, bundle, args.runtime_root, private, mapping,
                          checked_path, args.profile, args.native_verifier],
                         ROOT, args.timeout, private / 'runtime.log', execution_env)
    result = json.loads(runtime_result.stdout)
    if result.get('format') != 'cabol-midnight-map-private-sdk-cycle' or result.get('capability') != CAPABILITY:
        raise RuntimeError('C3 SDK runtime did not report the expected capability cycle')
    if result.get('packageDigest') != compile_report.get('packageDigest'):
        raise RuntimeError('SDK cycle package digest differs from public compilation')
    print(json.dumps({'format': 'cabol-midnight-map-private-driver', 'version': 1,
                      'source': source_label, 'frontend': args.frontend, 'capability': CAPABILITY,
                      'sourceSha256': sha256(source_path),
                      'driver': str(Path(__file__).resolve()), 'driverSha256': sha256(Path(__file__).resolve()),
                      'runtimeHarness': str(RUNTIME.resolve()), 'runtimeHarnessSha256': sha256(RUNTIME),
                      'cli': str(args.cli.resolve()), 'cliSha256': sha256(args.cli.resolve()),
                      'runtimeRoot': str(args.runtime_root.resolve()),
                      'nativeVerifier': {'path': str(verifier_path), 'sha256': verifier_digest,
                          'sourceRevision': expected_revision, 'ledgerVersion': helper_version['ledgerVersion']},
                      'proofServerVersion': observed_version,
                      'packageDigest': compile_report.get('packageDigest'), **result}, separators=(',', ':')))
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (RuntimeError, OSError, subprocess.TimeoutExpired, json.JSONDecodeError) as error:
        print(f'midnight private map driver: {error}', file=sys.stderr)
        raise SystemExit(1)
