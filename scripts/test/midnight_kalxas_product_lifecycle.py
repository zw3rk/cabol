#!/usr/bin/env python3
"""Fresh-wallet CABOL C7 lifecycle on an owned, disposable Kalxas local stack.

`prepare` writes a new wallet only into a mode-0700 directory and emits its
public funding request. `check-bundle` makes a read-only installed CLI C7
admission check. The owner stack does not yet accept the funding request; `run`
needs an actual indexed funding transaction and a live owner hold. All contract
transactions use the installed public CABOL CLI, one process per operation.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import shutil
import signal
import stat
import subprocess
import sys
import time
from urllib.parse import urlsplit
from urllib.request import Request, build_opener, ProxyHandler

import midnight_map_chain_cycle as chain

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'test/midnight_family/fixtures/map_private_transfer.cabol'
IDENTITY_HELPER = ROOT / 'scripts/test/midnight_kalxas_wallet_identity.mjs'
DUST_BOOTSTRAP = ROOT / 'scripts/test/midnight_kalxas_dust_bootstrap.mjs'
STORE = Path('/nix/store')
CAPABILITY = 'c7-map-guarded-transfer-bytes32-uint64-v1'
NODE_SOURCE = '3acfd2edecdcd91373b6a506933f4c14ad3f0308'
LEDGER_SOURCE = '615be91b079ed8df4026c1fd75352ea6d49de1a4'
ENTRIES = {'initialize': 'SEED-ACCOUNT', 'transfer': 'TRANSFER', 'read': 'READ-BALANCE'}
CELL = 'BALANCES'
TARGET_KEY = '02' * 32
HEX64 = re.compile(r'[0-9a-f]{64}')
MAX_JSON = 1024 * 1024


def need(ok: bool, reason: str) -> None:
    if not ok:
        raise chain.DriverError('SETUP', reason)


def digest(path: Path) -> str:
    return chain.sha256(path)


def private_dir(path: Path, *, new: bool) -> Path:
    need(path.is_absolute() and not path.is_symlink(), 'private-directory-must-be-absolute-real')
    path = path.resolve()
    need(not chain.is_inside_checkout(path), 'private-directory-inside-checkout')
    if new:
        need(not path.exists() or path.is_dir() and not any(path.iterdir()),
             'private-directory-must-be-new-or-empty')
        path.mkdir(parents=True, exist_ok=True, mode=0o700)
        path.chmod(0o700)
    need(path.is_dir() and not path.is_symlink() and path.stat().st_uid == os.getuid()
         and stat.S_IMODE(path.stat().st_mode) == 0o700,
         'private-directory-not-owner-mode-0700')
    return path


def private_file(path: Path) -> Path:
    need(path.is_file() and not path.is_symlink() and path.stat().st_uid == os.getuid()
         and stat.S_IMODE(path.stat().st_mode) == 0o600, 'private-file-mode-or-owner')
    return path


def write_private(path: Path, data: bytes) -> None:
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, 'O_NOFOLLOW', 0), 0o600)
    with os.fdopen(fd, 'wb') as output:
        output.write(data)
        output.flush()
        os.fsync(output.fileno())


def update_private(path: Path, value: dict) -> None:
    """Atomically advance an existing private, non-secret evidence report."""
    private_file(path)
    temporary = path.with_name(path.name + '.' + secrets.token_hex(8) + '.next')
    write_private(temporary, (json.dumps(value, sort_keys=True, indent=2) + '\n').encode())
    os.replace(temporary, path)


def read_json(path: Path, *, private: bool = False) -> dict:
    if private:
        private_file(path)
    need(path.is_file() and not path.is_symlink() and path.stat().st_size <= MAX_JSON,
         'json-file-missing-or-large')
    value = chain.load_json(path)
    need(isinstance(value, dict), 'json-root-not-object')
    return value


def loopback(url: str, schemes: tuple[str, ...], path: str | None = None) -> str:
    try:
        parsed = urlsplit(url)
        good = (parsed.scheme in schemes and parsed.hostname in ('127.0.0.1', 'localhost', '::1')
                and parsed.port is not None and not parsed.username and not parsed.password
                and not parsed.query and not parsed.fragment
                and (path is None or parsed.path == path))
    except ValueError:
        good = False
    need(good, 'endpoint-must-be-exact-loopback')
    return url


def installed_wrapper(cli: Path, runner: Path) -> None:
    need(cli.is_relative_to(STORE) and cli.parent.name == 'bin'
         and cli.name == 'cabol' and cli.is_file() and os.access(cli, os.X_OK)
         and runner.is_relative_to(STORE) and runner.is_file() and os.access(runner, os.X_OK),
         'installed-cabol-cli-and-runner-required')
    wrapper = cli.read_text()
    defaults = re.findall(r"^export CABOL_MIDNIGHT_RUNTIME_RUNNER=\$\{CABOL_MIDNIGHT_RUNTIME_RUNNER-'([^']+)'\}$",
                          wrapper, flags=re.MULTILINE)
    wrapped = cli.parent / '.cabol-wrapped'
    need(defaults == [str(runner)] and wrapped.is_file()
         and re.search(r'^exec -a "\$0" "' + re.escape(str(wrapped)) + r'"\s+"\$@"\s*$',
                       wrapper, flags=re.MULTILINE) is not None,
         'installed-cli-wrapper-runner-mismatch')


def installed_tool_pin(cli: Path, profile: dict) -> dict:
    defaults = re.findall(r"^export CABOL_MIDNIGHT_INSTALLED_TOOLS=\$\{CABOL_MIDNIGHT_INSTALLED_TOOLS-'([^']+)'\}$",
                          cli.read_text(), flags=re.MULTILINE)
    need(len(defaults) == 1, 'installed-cli-tools-wrapper-missing')
    tools_path = Path(defaults[0])
    need(tools_path.is_absolute() and tools_path.is_relative_to(STORE),
         'installed-tools-path-not-immutable')
    installed = read_json(tools_path)
    tool_path = Path(installed.get('path', ''))
    need(installed.get('format') == 'cabol-midnight-installed-tools'
         and installed.get('version') == 1
         and installed.get('zkirVersion') == '2.1.0'
         and installed.get('serializerRevision') == chain.SERIALIZER['revision']
         and tool_path.is_absolute() and tool_path.is_relative_to(STORE)
         and HEX64.fullmatch(installed.get('sha256', ''))
         and digest(tool_path) == installed['sha256'],
         'installed-zkir-tool-pin-invalid')
    zkir = profile.get('zkir')
    need(isinstance(zkir, dict) and zkir.get('version') == '2.1.0'
         and zkir.get('path') in (None, str(tool_path))
         and zkir.get('sha256') in (None, installed['sha256']),
         'profile-zkir-tool-pin-differs')
    return {'path': str(tool_path), 'sha256': installed['sha256'],
            'version': installed['zkirVersion'],
            'installedToolsSha256': digest(tools_path)}


def canonical_profile_pins(cli: Path, profile: dict, pinned: dict) -> dict:
    tool = installed_tool_pin(cli, profile)
    serializer = profile.get('serializer')
    base = {key: value for key, value in chain.SERIALIZER.items() if key != 'revision'}
    need(isinstance(serializer, dict)
         and all(serializer.get(key) == value for key, value in base.items())
         and serializer.get('revision', chain.SERIALIZER['revision']) == chain.SERIALIZER['revision']
         and profile.get('runtime') == chain.RUNTIME_PINS
         and profile.get('irMinor') == 0
         and pinned.get('runtime') == chain.RUNTIME_PINS
         and pinned.get('irMinor') == 0
         and pinned.get('serializer') == chain.SERIALIZER
         and isinstance(pinned.get('zkir'), dict)
         and pinned['zkir'].get('version') == tool['version']
         and pinned['zkir'].get('sha256') == tool['sha256'],
         'bundle-compiler-profile-pins-differ')
    return {'runtime': chain.RUNTIME_PINS, 'serializer': chain.SERIALIZER,
            'irMinor': 0, 'zkir': tool}


def http_json(url: str, *, body: dict | None = None) -> dict:
    payload = json.dumps(body, separators=(',', ':')).encode() if body is not None else None
    request = Request(url, data=payload,
                      headers={'content-type': 'application/json'} if payload is not None else {})
    try:
        with build_opener(ProxyHandler({})).open(request, timeout=5) as response:
            raw = response.read(MAX_JSON + 1)
    except (OSError, TimeoutError):
        raise chain.DriverError('SETUP', 'kalxas-http-request-failed') from None
    need(len(raw) <= MAX_JSON, 'http-response-too-large')
    try:
        parsed = json.loads(raw)
    except (json.JSONDecodeError, UnicodeDecodeError):
        raise chain.DriverError('SETUP', 'kalxas-http-response-invalid-json') from None
    need(isinstance(parsed, dict), 'http-response-not-object')
    return parsed


def graphql(url: str, query: str, variables: dict) -> dict:
    response = http_json(url, body={'query': query, 'variables': variables})
    need(not response.get('errors') and isinstance(response.get('data'), dict),
         'kalxas-graphql-error')
    return response['data']


def transaction_at_indexer(url: str, tx_hash: str) -> dict:
    data = graphql(url, 'query($offset:TransactionOffset!){transactions(offset:$offset)'
                   '{hash block{hash height} unshieldedCreatedOutputs{owner tokenType value outputIndex intentHash}}}',
                   {'offset': {'hash': tx_hash}})
    rows = data.get('transactions')
    need(isinstance(rows, list), 'indexed-transaction-rows-missing')
    matches = [row for row in rows if isinstance(row, dict) and row.get('hash', '').lower() == tx_hash]
    need(len(matches) == 1 and isinstance(matches[0].get('block'), dict),
         'indexed-transaction-not-unique-or-included')
    return matches[0]


def contract_action(url: str, address: str, receipt: dict) -> dict:
    data = graphql(url, 'query($address:HexEncoded!){contractAction(address:$address)'
                   '{address state transaction{hash block{hash height}}}}',
                   {'address': address})
    row = data.get('contractAction')
    tx = row.get('transaction') if isinstance(row, dict) else None
    block = tx.get('block') if isinstance(tx, dict) else None
    need(isinstance(row, dict) and str(row.get('address', '')).lower() == address.lower()
         and isinstance(row.get('state'), str) and len(row['state']) > 0
         and isinstance(tx, dict) and str(tx.get('hash', '')).lower() == receipt['txHash'].lower()
         and isinstance(block, dict) and str(block.get('hash', '')).lower() == receipt['blockHash'].lower()
         and block.get('height') == receipt['blockHeight'],
         'kalxas-contract-action-does-not-bind-included-transfer')
    state = row['state'].removeprefix('0x')
    need(len(state) % 2 == 0 and re.fullmatch(r'[0-9a-fA-F]+', state) is not None,
         'kalxas-contract-action-state-invalid')
    return {'txHash': tx['hash'], 'blockHash': block['hash'], 'blockHeight': block['height'],
            'stateSha256': hashlib.sha256(bytes.fromhex(state)).hexdigest()}


def bootstrap_gate(result: dict, request: dict, funding_hash: str,
                   funding_outputs: list[dict], indexer_url: str) -> dict:
    readiness = result.get('readiness')
    need(result.get('format') == 'cabol-kalxas-dust-bootstrap'
         and result.get('version') == 1 and result.get('status') == 'ready'
         and result.get('fundingTxHash') == funding_hash
         and result.get('dustReceiverAddress') == request['dustReceiverAddress']
         and result.get('nativeNightTokenType') == request['nativeNightTokenType']
         and HEX64.fullmatch(result.get('registrationTxHash', ''))
         and HEX64.fullmatch(result.get('blockHash', ''))
         and type(result.get('blockHeight')) is int and result['blockHeight'] >= 0
         and isinstance(readiness, dict), 'fresh-wallet-dust-bootstrap-invalid')
    indices = readiness.get('fundingOutputIndexes')
    available = {row['outputIndex'] for row in funding_outputs}
    need(isinstance(indices, list) and indices
         and all(type(index) is int and index in available for index in indices)
         and len(indices) == len(set(indices))
         and readiness.get('nativeNightTokenType') == request['nativeNightTokenType']
         and isinstance(readiness.get('nightUnshielded'), str)
         and readiness['nightUnshielded'].isdecimal()
         and int(readiness['nightUnshielded']) > 0
         and type(readiness.get('dustCoins')) is int and readiness['dustCoins'] > 0
         and isinstance(readiness.get('dustBalance'), str)
         and readiness['dustBalance'].isdecimal()
         and int(readiness['dustBalance']) > 0,
         'fresh-wallet-dust-bootstrap-readiness-invalid')
    if result.get('fundingOutputIndex') is not None:
        need(len(indices) == 1 and result['fundingOutputIndex'] == indices[0]
             and readiness.get('fundingOutputIndex') == indices[0],
             'fresh-wallet-dust-bootstrap-output-index-differs')
    indexed = transaction_at_indexer(indexer_url, result['registrationTxHash'])
    block = indexed['block']
    need(str(block.get('hash', '')).lower() == result['blockHash']
         and block.get('height') == result['blockHeight'],
         'fresh-wallet-dust-registration-indexed-inclusion-differs')
    return {'status': 'ready', 'fundingTxHash': funding_hash,
            'fundingOutputIndexes': indices,
            'nativeNightTokenType': request['nativeNightTokenType'],
            'dustReceiverAddress': request['dustReceiverAddress'],
            'registrationTxHash': result['registrationTxHash'],
            'blockHash': result['blockHash'], 'blockHeight': result['blockHeight'],
            'readiness': {'nightUnshielded': readiness['nightUnshielded'],
                          'dustCoins': readiness['dustCoins'],
                          'dustBalance': readiness['dustBalance']}}


def prepare(args: argparse.Namespace) -> dict:
    private = private_dir(args.private_dir, new=True)
    runtime = args.runtime_root.resolve(strict=True)
    need(runtime.is_relative_to(STORE) and (runtime / 'node').is_file()
         and (runtime / 'node_modules').is_dir(), 'installed-runtime-root-required')
    seed = secrets.token_bytes(32)
    password = secrets.token_hex(24)
    owner_secret = secrets.token_bytes(32)
    wrong_secret = secrets.token_bytes(32)
    while wrong_secret == owner_secret:
        wrong_secret = secrets.token_bytes(32)
    seed_path = private / 'wallet.seed'
    password_path = private / 'wallet.password'
    write_private(seed_path, seed.hex().encode() + b'\n')
    write_private(password_path, password.encode() + b'\n')
    write_private(private / 'owner-witness.hex', owner_secret.hex().encode() + b'\n')
    write_private(private / 'wrong-witness.hex', wrong_secret.hex().encode() + b'\n')
    helper = private / IDENTITY_HELPER.name
    shutil.copyfile(IDENTITY_HELPER, helper)
    helper.chmod(0o600)
    (private / 'node_modules').symlink_to(runtime / 'node_modules', target_is_directory=True)
    try:
        result = subprocess.run([runtime / 'node', helper],
                                input=json.dumps({'rootSeedHex': seed.hex(),
                                                  'ownerSecretHex': owner_secret.hex(),
                                                  'network': 'undeployed'}).encode(),
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, cwd=private,
                                env={'PATH': '/usr/bin:/bin', 'HOME': os.environ['HOME']},
                                timeout=30, check=True)
        identity = json.loads(result.stdout)
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        raise chain.DriverError('SETUP', 'official-wallet-public-derivation-failed') from None
    need(identity.get('format') == 'cabol-kalxas-public-wallet-identity'
         and identity.get('network') == 'undeployed'
         and isinstance(identity.get('unshieldedAddress'), str)
         and isinstance(identity.get('dustReceiverAddress'), str)
         and identity['dustReceiverAddress'].startswith('mn_dust_undeployed1')
         and HEX64.fullmatch(identity.get('nativeNightTokenType', ''))
         and HEX64.fullmatch(identity.get('sourceKey', '')),
         'official-wallet-public-identity-invalid')
    request = {'format': 'cabol-kalxas-disposable-funding-request', 'version': 1,
               'network': 'undeployed', 'unshieldedAddress': identity['unshieldedAddress'],
               'dustReceiverAddress': identity['dustReceiverAddress'],
               'nativeNightTokenType': identity['nativeNightTokenType'],
               'purpose': 'fund NIGHT to this fresh wallet and register its NIGHT UTXOs for DUST generation to the distinct DUST receiver on the same generated local genesis'}
    write_private(private / 'funding-request.json', (json.dumps(request, sort_keys=True) + '\n').encode())
    write_private(private / 'public-identity.json',
                  (json.dumps(identity, sort_keys=True) + '\n').encode())
    return {'fundingRequest': str(private / 'funding-request.json'),
            'unshieldedAddress': identity['unshieldedAddress'],
            'dustReceiverAddress': identity['dustReceiverAddress'],
            'ownerGate': 'fund this independent native NIGHT address and expose live loopback endpoints; CABOL registers its own DUST receiver'}


def live_owner(args: argparse.Namespace, profile: dict, request: dict) -> tuple[dict, dict, dict, dict, str]:
    hold = read_json(args.hold_receipt, private=True)
    need(hold.get('schema') == 'kalxas-native-disposable-stack-live-v1'
         and hold.get('status') == 'REFERENCE_HOLD_ACTIVE'
         and hold.get('servicesLive') is True
         and hold.get('compatibilityQualified') is False,
         'owner-reference-hold-not-active')
    expires = hold.get('observedAtUnix', 0) + hold.get('holdGrantedSeconds', 0)
    services = hold.get('servicePids')
    need(type(expires) is int and time.time() < expires
         and isinstance(services, dict)
         and all(type(services.get(name)) is int and services[name] > 0
                 for name in ('node', 'proof', 'postgres', 'native-index')),
         'owner-reference-hold-expired-or-unbound')
    try:
        for pid in services.values():
            os.kill(pid, 0)
    except OSError:
        raise chain.DriverError('SETUP', 'owner-reference-hold-process-exited') from None
    endpoint_path = Path(hold.get('nodeEndpointPath', ''))
    run_receipt_path = Path(hold.get('runReceiptPath', ''))
    need(endpoint_path.is_absolute() and run_receipt_path.is_absolute()
         and endpoint_path.parent == run_receipt_path.parent
         and digest(endpoint_path) == hold.get('nodeEndpointSha256'),
         'owner-node-endpoint-receipt-unbound')
    endpoint = read_json(endpoint_path, private=True)
    owner_run = read_json(run_receipt_path, private=True)
    controls = owner_run.get('controls')
    need(owner_run.get('schema') == 'kalxas-native-disposable-stack-run-v1',
         'owner-run-schema-invalid')
    need(isinstance(controls, dict)
         and isinstance(controls.get('contract'), dict)
         and isinstance(controls.get('facade'), dict),
         'owner-lifecycle-controls-missing')
    genesis = endpoint.get('genesisHash')
    need(endpoint.get('schema') == 'kalxas-local-node-endpoint-v1'
         and endpoint.get('network') == 'undeployed'
         and HEX64.fullmatch(genesis or '')
         and HEX64.fullmatch(endpoint.get('nodeBinarySha256', ''))
         and endpoint.get('nodeSourceCommit') == NODE_SOURCE
         and owner_run.get('walletMaterialRetained') is False
         and owner_run.get('proofReady') is True
         and owner_run.get('status') == 'HOLDING_FOR_REFERENCE'
         and controls['contract'].get('status') == 'passed'
         and controls['facade'].get('status') == 'passed'
         and isinstance(owner_run.get('profile'), dict)
         and owner_run['profile'].get('genesisHash') == genesis
         and owner_run['profile'].get('runtimeVersion') == 'node-1.0.400'
         and owner_run.get('nodeEndpointSha256') == hold.get('nodeEndpointSha256'),
         'owner-stack-identity-invalid')
    bundle = Path(endpoint.get('nodeBundlePath', ''))
    build = bundle / 'build/tool-build.json'
    need(bundle.is_absolute() and digest(build) == endpoint.get('nodeBuildReceiptSha256')
         and owner_run.get('toolBuildReceiptSha256') == digest(build),
         'owner-node-build-receipt-differs')
    build_doc = read_json(build)
    node_build = build_doc.get('node')
    need(isinstance(node_build, dict)
         and node_build.get('sha256') == endpoint['nodeBinarySha256'],
         'owner-node-binary-identity-differs')
    loopback(endpoint['rpcUrl'], ('ws',), '')
    genesis_state = Path(endpoint.get('genesisStatePath', ''))
    need(genesis_state.is_absolute() and genesis_state.parent.parent == endpoint_path.parent
         and digest(genesis_state) == endpoint.get('genesisStateSha256'),
         'generated-genesis-state-unbound')
    configured = profile.get('wallet', {}).get('genesisState')
    need(isinstance(configured, dict) and configured == {
        'path': str(genesis_state), 'sha256': endpoint['genesisStateSha256'],
        'genesisHash': genesis}, 'profile-generated-genesis-not-bound')
    urls = {'rpc': endpoint['rpcUrl'], 'indexer': args.indexer_http,
            'indexerWS': args.indexer_ws, 'proofServer': args.proof_url}
    loopback(args.indexer_http, ('http',), '/api/v4/graphql')
    loopback(args.indexer_ws, ('ws',), '/api/v4/graphql/ws')
    loopback(args.proof_url, ('http',), '')
    need(profile.get('networkId') == 'devnet' and profile.get('endpoints') == urls,
         'profile-live-endpoints-differ')
    indexer_root = args.indexer_http.removesuffix('/api/v4/graphql')
    identity = http_json(indexer_root + '/identity')
    ready = http_json(indexer_root + '/ready')
    live_status = hold.get('liveStatus')
    observed = live_status.get('nativeIdentity') if isinstance(live_status, dict) else None
    need(identity.get('status') == 'ready' and identity.get('genesisHash') == genesis
         and identity.get('profileHash') == owner_run['profile'].get('profileHash')
         and identity.get('generation') == owner_run.get('generation')
         and identity.get('writerFence') == 1
         and isinstance(observed, dict)
         and all(identity.get(key) == observed.get(key)
                 for key in ('network', 'genesisHash', 'profileHash', 'generation', 'writerFence'))
         and isinstance(ready, dict) and ready.get('status') == 'ready',
         'live-kalxas-identity-differs-from-hold')
    sys.path.insert(0, str(ROOT))
    from scripts.midnight.proof_service_qualification import fetch_version
    try:
        proof_version = fetch_version(args.proof_url, timeout=5)
    except RuntimeError:
        raise chain.DriverError('SETUP', 'live-proof-version-unavailable') from None
    need(proof_version == '8.0.3', 'live-proof-version-not-8.0.3')
    need(request.get('unshieldedAddress') and request.get('dustReceiverAddress')
         and HEX64.fullmatch(request.get('nativeNightTokenType', ''))
         and request.get('network') == 'undeployed',
         'fresh-wallet-funding-request-invalid')
    return endpoint, identity, owner_run, node_build, proof_version


def version_tuple(args: argparse.Namespace, pins: dict, endpoint: dict,
                  owner_run: dict, node_build: dict, verifier_id: dict,
                  verifier_pin: dict, indexer_identity: dict, proof_version: str) -> dict:
    runtime_root = args.runtime_runner.parent.parent / 'share/cabol/midnight'
    node = runtime_root / 'node'
    need(node.is_file() and runtime_root.is_relative_to(STORE),
         'installed-runtime-node-missing')
    version = subprocess.run([node, '--version'], stdout=subprocess.PIPE,
                             stderr=subprocess.DEVNULL, timeout=10, check=True).stdout.decode().strip()
    need(re.fullmatch(r'v24\.[0-9]+\.[0-9]+', version) is not None,
         'installed-node-version-not-24')
    packages = {}
    for package in ('ledger-v8', 'compact-runtime', 'compact-js', 'midnight-js-contracts',
                    'wallet-sdk-facade', 'wallet-sdk-hd', 'wallet-sdk-address-format',
                    'wallet-sdk-dust-wallet'):
        path = runtime_root / 'node_modules/@midnight-ntwrk' / package / 'package.json'
        document = read_json(path)
        need(document.get('name') == '@midnight-ntwrk/' + package
             and isinstance(document.get('version'), str),
             'installed-sdk-package-identity-invalid')
        packages[package] = {'version': document['version'], 'packageSha256': digest(path)}
    need(packages['compact-runtime']['version'] == pins['runtime']['compactRuntime']
         and packages['compact-js']['version'] == pins['runtime']['compactJs']
         and packages['midnight-js-contracts']['version'] == pins['runtime']['midnightJs']
         and packages['wallet-sdk-facade']['version'] == pins['runtime']['walletFacade'],
         'installed-sdk-package-versions-differ')
    compiler = args.cli.parent / '.cabol-wrapped'
    need(compiler.is_file() and compiler.is_relative_to(STORE),
         'installed-compiler-executable-missing')
    toolkit = node_build.get('toolkit')
    sdk = owner_run.get('sdk')
    need(isinstance(toolkit, dict) and isinstance(sdk, dict)
         and isinstance(toolkit.get('path'), str)
         and HEX64.fullmatch(toolkit.get('sha256', ''))
         and HEX64.fullmatch(sdk.get('packageLockSha256', ''))
         and HEX64.fullmatch(owner_run.get('workerSha256', '')),
         'owner-version-identities-missing')
    toolkit_path = Path(toolkit.get('path', ''))
    need(toolkit_path.is_absolute() and digest(toolkit_path) == toolkit['sha256'],
         'owner-toolkit-binary-differs')
    return {
        'compiler': {'wrapperPath': str(args.cli), 'wrapperSha256': digest(args.cli),
                     'executableSha256': digest(compiler)},
        'runtime': {'runnerPath': str(args.runtime_runner),
                    'runnerSha256': digest(args.runtime_runner),
                    'nodeVersion': version, 'nodeSha256': digest(node),
                    'packages': packages},
        'compilerPins': pins,
        'proofServer': {'version': proof_version},
        'nativeVerifier': {'ledgerVersion': verifier_id['ledgerVersion'],
                           'proofVerifying': verifier_id['proofVerifying'],
                           'sourceRevision': verifier_id['sourceRevision'],
                           'sha256': verifier_pin['sha256']},
        'ownerNode': {'runtimeVersion': owner_run['profile']['runtimeVersion'],
                      'nodeVersionOutput': node_build.get('version_output'),
                      'nodeBinarySha256': endpoint['nodeBinarySha256'],
                      'toolkitVersionOutput': toolkit.get('version_output'),
                      'toolkitBinarySha256': toolkit['sha256'],
                      'buildReceiptSha256': endpoint['nodeBuildReceiptSha256'],
                      'genesisHash': endpoint['genesisHash'],
                      'genesisStateSha256': endpoint['genesisStateSha256']},
        'kalxas': {'generation': indexer_identity['generation'],
                   'profileHash': indexer_identity['profileHash'],
                   'workerSha256': owner_run['workerSha256'],
                   'sdkOutputPath': sdk.get('nixOutputPath'),
                   'sdkPackageLockSha256': sdk['packageLockSha256']}}


def bundle_gate(args: argparse.Namespace, profile: dict, invoke) -> tuple[str, dict]:
    source_hash = digest(SOURCE)
    checked, _ = invoke('installed-source-check', [args.cli, 'check', SOURCE, '--json'])
    need(checked.get('sourceChecked') is True and checked.get('target') == 'MIDNIGHT-ZKIR-V1',
         'installed-c7-source-check-failed')
    package, _ = invoke('installed-bundle-check', [args.cli, 'check', args.bundle, '--json'])
    manifest = read_json(args.bundle / 'manifest.json')
    abi = read_json(args.bundle / 'contract.midnight-abi.json')
    package_digest = digest(args.bundle / 'manifest.json')
    need(package.get('artifactReady') is True and package.get('deploymentReady') is True
         and package.get('packageDigest') == package_digest
         and manifest.get('sourceDigestSha256') == source_hash,
         'installed-bundle-source-or-package-mismatch')
    pinned = manifest.get('profile')
    need(isinstance(pinned, dict), 'bundle-compiler-profile-missing')
    canonical_profile_pins(args.cli, profile, pinned)
    capability = manifest.get('mapCapability')
    need(isinstance(capability, dict) and capability.get('id') == CAPABILITY
         and capability.get('cell') == 0 and capability.get('keyWidth') == 32
         and capability.get('valueWidth') == 8, 'bundle-not-c7-guarded-transfer')
    declaration = chain.declaration_abi(abi)
    storage, entries = declaration.get('storage'), declaration.get('entries')
    need(isinstance(storage, list) and isinstance(entries, list), 'c7-abi-rows-missing')
    maps = [row for row in storage if isinstance(row, dict) and row.get('storage') == 'ledger']
    need(len(maps) == 1 and maps[0].get('sourceName') == CELL
         and maps[0].get('compactType') == 'Map<Bytes<32>, Uint<64>>',
         'c7-map-abi-mismatch')
    names = {role: [row for row in entries if isinstance(row, dict)
                    and row.get('sourceName') == name] for role, name in ENTRIES.items()}
    need(all(len(rows) == 1 for rows in names.values()), 'c7-entry-abi-mismatch')
    shapes = {row.get('compactName'): row.get('queryShape')
              for row in capability.get('circuits', []) if isinstance(row, dict)}
    need(shapes.get(names['initialize'][0]['compactName']) == 'insert-present-read'
         and shapes.get(names['transfer'][0]['compactName']) == 'guarded-transfer-present-read'
         and shapes.get(names['read'][0]['compactName']) == 'present-read',
         'c7-derived-query-shapes-mismatch')
    return package_digest, abi


def check_bundle(args: argparse.Namespace) -> dict:
    args.cli = args.cli.resolve(strict=True)
    args.runtime_runner = args.runtime_runner.resolve(strict=True)
    args.bundle = args.bundle.resolve(strict=True)
    args.profile = args.profile.resolve(strict=True)
    installed_wrapper(args.cli, args.runtime_runner)
    profile = read_json(args.profile)
    environment = {'PATH': '/usr/bin:/bin', 'HOME': os.environ['HOME'],
                   'LANG': 'C', 'LC_ALL': 'C', 'CABOL_MIDNIGHT_MAP_READS': '1'}
    deadline = time.monotonic() + args.command_timeout * 2
    def invoke(label, argv):
        return chain.run_cli(label, [str(value) for value in argv], env=environment,
                             cwd=ROOT, deadline=deadline, timeout=args.command_timeout)
    package_digest, _ = bundle_gate(args, profile, invoke)
    return {'format': 'cabol-kalxas-c7-bundle-admission', 'status': 'pass',
            'sourceSha256': digest(SOURCE), 'packageDigest': package_digest,
            'installedCliSha256': digest(args.cli),
            'runtimeRunnerSha256': digest(args.runtime_runner)}


def witness_config(private: Path, abi: dict, *, wrong: bool) -> Path:
    callbacks = abi.get('declarationAbi', {}).get('witnessCallbacks', [])
    need(len(callbacks) == 1 and callbacks[0].get('arguments') == [],
         'c7-witness-callback-abi-mismatch')
    name = callbacks[0].get('compactName')
    need(isinstance(name, str) and name, 'c7-witness-callback-name-missing')
    label = 'wrong' if wrong else 'owner'
    secret_path = private_file(private / f'{label}-witness.hex')
    module = private / f'{label}-witness.mjs'
    config = private / f'{label}-witness.json'
    write_private(module, ("import {readFileSync} from 'node:fs';\n"
                           f"const path={json.dumps(str(secret_path))};\n"
                           "export const version=1; export function getSecret({privateState})"
                           "{const hex=readFileSync(path,'utf8').trim();"
                           "if(!/^[0-9a-f]{64}$/.test(hex))throw Error('invalid-witness');"
                           "return [privateState,Uint8Array.from(Buffer.from(hex,'hex'))];}\n").encode())
    write_private(config, (json.dumps({'format': 'cabol-midnight-witness-config',
        'version': 1, 'callbacks': {name: {'kind': 'module', 'version': 1,
        'modulePath': str(module), 'exportName': 'getSecret'}}}) + '\n').encode())
    return config


def run(args: argparse.Namespace) -> dict:
    need(args.live, 'live-flag-required')
    private = private_dir(args.private_dir, new=False)
    identity = read_json(private / 'public-identity.json', private=True)
    request = read_json(private / 'funding-request.json', private=True)
    need(identity.get('unshieldedAddress') == request.get('unshieldedAddress')
         and identity.get('dustReceiverAddress') == request.get('dustReceiverAddress')
         and identity.get('nativeNightTokenType') == request.get('nativeNightTokenType')
         and identity.get('format') == 'cabol-kalxas-public-wallet-identity',
         'prepared-wallet-request-mismatch')
    args.cli = args.cli.resolve(strict=True)
    args.runtime_runner = args.runtime_runner.resolve(strict=True)
    args.bundle = args.bundle.resolve(strict=True)
    args.profile = args.profile.resolve(strict=True)
    try:
        args.hold_receipt = args.hold_receipt.resolve(strict=True)
    except OSError:
        raise chain.DriverError('SETUP', 'owner-reference-hold-missing') from None
    installed_wrapper(args.cli, args.runtime_runner)
    profile = read_json(args.profile)
    need(profile.get('wallet', {}).get('seedFile') == str(private_file(private / 'wallet.seed'))
         and profile.get('wallet', {}).get('passwordFile') == str(private_file(private / 'wallet.password')),
         'profile-must-use-fresh-prepared-wallet')
    need(profile.get('runtime') == chain.RUNTIME_PINS, 'profile-sdk-runtime-pins-mismatch')
    endpoint, indexer_identity, owner_run, node_build, proof_version = live_owner(args, profile, request)
    funding_hash = args.funding_tx_hash.lower()
    need(HEX64.fullmatch(funding_hash) is not None, 'owner-funding-transaction-hash-required')
    funding = transaction_at_indexer(args.indexer_http, funding_hash)
    outputs = funding.get('unshieldedCreatedOutputs', [])
    funding_outputs = [row for row in outputs if isinstance(row, dict)
                       and row.get('owner') == request['unshieldedAddress']
                       and row.get('tokenType', '').lower() == request['nativeNightTokenType']
                       and type(row.get('outputIndex')) is int and row['outputIndex'] >= 0
                       and isinstance(row.get('value'), str) and row['value'].isdecimal()
                       and int(row['value']) > 0]
    need(funding_outputs,
         'owner-funding-not-indexed-for-fresh-wallet')
    verifier = profile.get('nativeVerifier', {})
    verifier_path = Path(verifier.get('path', ''))
    need(verifier_path.is_absolute() and digest(verifier_path) == verifier.get('sha256'),
         'native-proof-verifier-pin-invalid')
    version = subprocess.run([verifier_path, '--version'], stdout=subprocess.PIPE,
                             stderr=subprocess.DEVNULL, timeout=10, check=True)
    verifier_id = json.loads(version.stdout)
    need(verifier_id.get('ledgerVersion') == '8.0.3'
         and verifier_id.get('proofVerifying') is True
         and verifier_id.get('sourceRevision') == verifier.get('sourceRevision') == LEDGER_SOURCE,
         'native-proof-verifier-identity-invalid')
    state = private_dir(args.state_directory, new=True)
    scratch = private_dir(args.command_directory, new=True)
    need(state != private and scratch != private and state != scratch,
         'run-private-directories-overlap')
    environment = {'PATH': '/usr/bin:/bin', 'HOME': os.environ['HOME'],
                   'TMPDIR': str(scratch), 'LANG': 'C', 'LC_ALL': 'C',
                   'CABOL_MIDNIGHT_MAP_READS': '1'}
    deadline = time.monotonic() + args.total_timeout
    base = ['--profile', str(args.profile), '--network', 'devnet',
            '--state-dir', str(state), '--timeout', str(args.command_timeout), '--json']
    def invoke(label, argv, expected=0):
        return chain.run_cli(label, [str(v) for v in argv] + base, env=environment,
                             cwd=scratch, deadline=deadline,
                             timeout=args.command_timeout, expected=expected)
    package_digest, abi = bundle_gate(args, profile, invoke)
    pins = canonical_profile_pins(args.cli, profile, read_json(args.bundle / 'manifest.json')['profile'])
    versions = version_tuple(args, pins, endpoint, owner_run, node_build,
                             verifier_id, verifier, indexer_identity, proof_version)
    owner_witness = witness_config(private, abi, wrong=False)
    wrong_witness = witness_config(private, abi, wrong=True)
    source_key = identity['sourceKey']
    need(HEX64.fullmatch(source_key) and source_key != TARGET_KEY,
         'c7-public-source-key-invalid')
    report = {'format': 'cabol-kalxas-c7-local-lifecycle', 'version': 1,
              'status': 'incomplete', 'network': 'undeployed',
              'nodeGenesisHash': endpoint['genesisHash'],
              'ownerHoldSha256': digest(args.hold_receipt),
              'nodeEndpointSha256': read_json(args.hold_receipt).get('nodeEndpointSha256'),
              'kalxasGeneration': indexer_identity.get('generation'),
              'installedCliSha256': digest(args.cli),
              'runtimeRunnerSha256': digest(args.runtime_runner),
              'bundlePackageDigest': package_digest,
              'nativeVerifierSha256': verifier['sha256'],
              'versions': versions,
              'fundingTxHash': funding_hash, 'transactions': [], 'readbacks': []}
    write_private(args.report, (json.dumps(report, sort_keys=True, indent=2) + '\n').encode())
    def publish():
        update_private(args.report, report)
    need(DUST_BOOTSTRAP.is_file() and not DUST_BOOTSTRAP.is_symlink(),
         'fresh-wallet-dust-bootstrap-helper-missing')
    runtime_root = args.runtime_runner.parent.parent / 'share/cabol/midnight'
    node = runtime_root / 'node'
    need(runtime_root.is_relative_to(STORE) and node.is_file() and os.access(node, os.X_OK),
         'fresh-wallet-dust-bootstrap-node-missing')
    report['bootstrap'] = {'status': 'incomplete', 'fundingTxHash': funding_hash}
    publish()
    bootstrap, _ = chain.run_cli('fresh-wallet-dust-bootstrap',
                                 [str(node), str(DUST_BOOTSTRAP), str(runtime_root),
                                  str(private), str(args.profile), funding_hash,
                                  str(args.command_timeout)],
                                 env=environment, cwd=scratch, deadline=deadline,
                                 timeout=args.command_timeout)
    report['bootstrap'] = bootstrap_gate(bootstrap, request, funding_hash,
                                         funding_outputs, args.indexer_http)
    publish()
    def mapped_read(label):
        response, _ = invoke(label, [args.cli, 'contract', address, '--read'])
        rows = chain.read_ledger(response, network='devnet', address=address,
                                 package_digest=package_digest, cell_name=CELL)
        report['readbacks'].append({'step': label, 'entries': rows})
        publish()
        return {row['key']: row['value'] for row in rows}
    def accepted(label, command):
        response, _ = invoke(label, command)
        receipt = chain.confirmed(response, network='devnet',
                                  address=address if label != 'deploy' else None)
        if label != 'deploy':
            report['transactions'].append({'step': label, **receipt, 'indexed': False})
            publish()
        indexed = transaction_at_indexer(args.indexer_http, receipt['txHash'])
        block = indexed['block']
        need(block.get('hash', '').lower() == receipt['blockHash'].lower()
             and block.get('height') == receipt['blockHeight'],
             'kalxas-inclusion-differs-from-cabol-receipt')
        op = receipt['operationId']
        status, _ = invoke(label + '-status', [args.cli, 'transaction', op, 'status'])
        resume, _ = invoke(label + '-resume', [args.cli, 'transaction', op, 'resume'])
        need(status == resume
             and chain.confirmed(status, network='devnet', address=address) == receipt
             and chain.confirmed(resume, network='devnet', address=address) == receipt,
             'new-process-status-resume-not-idempotent')
        if label == 'deploy':
            report['transactions'][0] = {'step': label, **receipt, 'indexed': True}
        else:
            report['transactions'][-1] = {'step': label, **receipt, 'indexed': True}
        publish()
        return receipt
    deployed, _ = invoke('deploy', [args.cli, 'deploy', args.bundle,
                                    '--witness-config', owner_witness])
    deployment = chain.confirmed(deployed, network='devnet')
    address = deployment['contractAddress']
    report['transactions'].append({'step': 'deploy', **deployment, 'indexed': False})
    publish()
    accepted('deploy', [args.cli, 'transaction', deployment['operationId'], 'status'])
    need(mapped_read('empty') == {}, 'fresh-contract-map-not-empty')
    for label, key, amount in [('seed-source', source_key, '20'),
                               ('seed-target', TARGET_KEY, '3')]:
        accepted(label, [args.cli, 'contract', address, ENTRIES['initialize'],
                         'hex:' + key, amount, '--witness-config', owner_witness])
    before = {source_key: '20', TARGET_KEY: '3'}
    need(mapped_read('seeded') == before, 'seeded-map-readback-mismatch')
    def rejected(label, amount, witness):
        result, _ = invoke(label, [args.cli, 'contract', address, ENTRIES['transfer'],
                                   'hex:' + source_key, 'hex:' + TARGET_KEY, amount,
                                   '--witness-config', witness], expected=5)
        need(result == {'errorCode': 'MIDNIGHT-PRODUCT-REJECT', 'exitCode': 5},
             label + '-did-not-reject')
        need(mapped_read(label + '-unchanged') == before,
             label + '-changed-ledger')
        report.setdefault('rejections', []).append({'step': label, 'errorCode': result['errorCode'],
                                                      'ledgerUnchanged': True})
        publish()
    rejected('wrong-witness', '1', wrong_witness)
    rejected('underflow', '21', owner_witness)
    transfer = accepted('authorized-transfer',
                        [args.cli, 'contract', address, ENTRIES['transfer'],
                         'hex:' + source_key, 'hex:' + TARGET_KEY, '7',
                         '--witness-config', owner_witness])
    need(mapped_read('transferred') == {source_key: '13', TARGET_KEY: '10'},
         'authorized-transfer-readback-mismatch')
    report['kalxasContractAction'] = contract_action(args.indexer_http, address, transfer)
    publish()
    # The read and status calls above each launch a new public CLI process.
    need(mapped_read('reconnected') == {source_key: '13', TARGET_KEY: '10'},
         'new-process-reconnect-readback-mismatch')
    report['status'] = 'pass'
    publish()
    return report


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest='command', required=True)
    setup = sub.add_parser('prepare', help='create fresh private wallet and public owner funding request')
    setup.add_argument('--private-dir', type=Path, required=True)
    setup.add_argument('--runtime-root', type=Path, required=True)
    offline = sub.add_parser('check-bundle', help='read-only installed CLI C7 source and bundle admission')
    for name in ('cli', 'runtime-runner', 'bundle', 'profile'):
        offline.add_argument('--' + name, type=Path, required=True)
    offline.add_argument('--command-timeout', type=int, default=60)
    live = sub.add_parser('run', help='run installed CABOL C7 against a funded owned local stack')
    live.add_argument('--live', action='store_true')
    for name in ('private-dir', 'state-directory', 'command-directory', 'cli',
                 'runtime-runner', 'bundle', 'profile', 'hold-receipt', 'report'):
        live.add_argument('--' + name, type=Path, required=True)
    for name in ('indexer-http', 'indexer-ws', 'proof-url', 'funding-tx-hash'):
        live.add_argument('--' + name, required=True)
    live.add_argument('--command-timeout', type=int, default=600)
    live.add_argument('--total-timeout', type=int, default=3600)
    return p


def dispatch(args: argparse.Namespace) -> int:
    os.umask(0o077)
    try:
        if args.command == 'prepare':
            result = prepare(args)
        elif args.command == 'check-bundle':
            need(1 <= args.command_timeout <= 600, 'invalid-check-deadline')
            result = check_bundle(args)
        else:
            need(1 <= args.command_timeout <= 600
                 and args.command_timeout <= args.total_timeout <= 7200,
                 'invalid-run-deadline')
            need(args.report.is_absolute() and not args.report.exists()
                 and not chain.is_inside_checkout(args.report.parent.resolve()),
                 'report-must-be-new-and-outside-checkout')
            result = run(args)
        print(json.dumps(result, separators=(',', ':')))
        return 0
    except (chain.DriverError, OSError, ValueError, KeyError, subprocess.SubprocessError,
            json.JSONDecodeError) as error:
        reason = error.reason if isinstance(error, chain.DriverError) else type(error).__name__
        if args.command == 'run' and args.report.is_file():
            try:
                partial = read_json(args.report, private=True)
                if partial.get('format') == 'cabol-kalxas-c7-local-lifecycle' and partial.get('status') != 'pass':
                    partial['status'] = 'incomplete'
                    partial['failure'] = reason if re.fullmatch(r'[A-Za-z0-9-]{1,128}', reason) else type(error).__name__
                    update_private(args.report, partial)
            except (OSError, ValueError, chain.DriverError):
                pass
        print('midnight Kalxas CABOL lifecycle: ' + reason, file=sys.stderr)
        return 1


def main() -> int:
    args = parser().parse_args()
    previous = {sig: signal.getsignal(sig) for sig in (signal.SIGINT, signal.SIGTERM)}
    for sig in previous:
        signal.signal(sig, chain.signal_handler)
    try:
        return dispatch(args)
    finally:
        for sig, handler in previous.items():
            signal.signal(sig, handler)


if __name__ == '__main__':
    raise SystemExit(main())
