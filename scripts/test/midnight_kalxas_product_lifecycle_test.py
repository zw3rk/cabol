#!/usr/bin/env python3
"""Bounded ownership and interruption checks for the local Kalxas probe."""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import importlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from unittest import mock

import midnight_kalxas_product_lifecycle as lifecycle


class LiveOwnerAdmissionTest(unittest.TestCase):
    """Offline receipt controls; fixture identities are synthetic and never live claims."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix='cabol-kalxas-admission-fixture-')
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        sys.path.insert(0, str(lifecycle.ROOT))
        self.addCleanup(lambda: sys.path.remove(str(lifecycle.ROOT))
                        if str(lifecycle.ROOT) in sys.path else None)
        self.proof_qualification = importlib.import_module('scripts.midnight.proof_service_qualification')
        self.genesis = '11' * 32
        self.profile_hash = '22' * 32
        self.generation = '12345678-1234-4234-8234-123456789abc'
        self.endpoint = {
            'schema': 'kalxas-local-node-endpoint-v1', 'network': 'undeployed',
            'genesisHash': self.genesis, 'nodeBinarySha256': '33' * 32,
            'nodeSourceCommit': lifecycle.NODE_SOURCE, 'nodeBundlePath': str(self.root / 'bundle'),
            'nodeBuildReceiptSha256': '', 'rpcUrl': 'ws://127.0.0.1:10001',
            'genesisStatePath': str(self.root / 'generated-genesis' / 'state.json'),
            'genesisStateSha256': ''}
        build = self.root / 'bundle/build/tool-build.json'
        build.parent.mkdir(parents=True)
        self.write(build, {'node': {'sha256': self.endpoint['nodeBinarySha256']}})
        self.endpoint['nodeBuildReceiptSha256'] = lifecycle.digest(build)
        genesis_state = Path(self.endpoint['genesisStatePath'])
        genesis_state.parent.mkdir()
        self.write(genesis_state, {'fixture': 'temporary synthetic generated genesis'})
        self.endpoint['genesisStateSha256'] = lifecycle.digest(genesis_state)
        self.endpoint_path = self.root / 'node-endpoint.json'
        self.write(self.endpoint_path, self.endpoint, private=True)
        self.run_path = self.root / 'owner-run.json'
        self.owner_run = {
            'schema': 'kalxas-native-disposable-stack-run-v1',
            'status': 'HOLDING_FOR_REFERENCE', 'walletMaterialRetained': False,
            'proofReady': True, 'controls': {'contract': {'status': 'passed'},
                                               'facade': {'status': 'passed'}},
            'profile': {'genesisHash': self.genesis, 'runtimeVersion': 'node-1.0.400',
                        'profileHash': self.profile_hash},
            'generation': self.generation, 'nodeEndpointSha256': lifecycle.digest(self.endpoint_path),
            'toolBuildReceiptSha256': lifecycle.digest(build)}
        self.write(self.run_path, self.owner_run, private=True)
        now = int(time.time())
        self.hold = {
            'schema': 'kalxas-native-disposable-stack-live-v1',
            'status': 'REFERENCE_HOLD_ACTIVE', 'servicesLive': True,
            'compatibilityQualified': False, 'observedAtUnix': now,
            'holdGrantedSeconds': 600,
            'servicePids': {name: os.getpid() for name in ('node', 'proof', 'postgres', 'native-index')},
            'nodeEndpointPath': str(self.endpoint_path),
            'nodeEndpointSha256': lifecycle.digest(self.endpoint_path),
            'runReceiptPath': str(self.run_path),
            'liveStatus': {'nativeIdentity': {'network': 'undeployed',
                'genesisHash': self.genesis, 'profileHash': self.profile_hash,
                'generation': self.generation, 'writerFence': 1}}}
        self.hold_path = self.root / 'hold.json'
        self.write(self.hold_path, self.hold, private=True)
        self.identity = {'status': 'ready', 'genesisHash': self.genesis,
                         'profileHash': self.profile_hash, 'generation': self.generation,
                         'writerFence': 1, 'network': 'undeployed'}
        self.args = type('Args', (), {
            'hold_receipt': self.hold_path,
            'indexer_http': 'http://127.0.0.1:10002/api/v4/graphql',
            'indexer_ws': 'ws://127.0.0.1:10002/api/v4/graphql/ws',
            'proof_url': 'http://127.0.0.1:10003'})()
        self.profile = {'wallet': {'genesisState': {
            'path': str(genesis_state), 'sha256': self.endpoint['genesisStateSha256'],
            'genesisHash': self.genesis}}, 'networkId': 'devnet',
            'endpoints': {'rpc': self.endpoint['rpcUrl'],
                'indexer': self.args.indexer_http, 'indexerWS': self.args.indexer_ws,
                'proofServer': self.args.proof_url}}
        self.request = {'network': 'undeployed', 'unshieldedAddress': 'mn_addr_fixture',
                        'dustReceiverAddress': 'mn_dust_fixture',
                        'nativeNightTokenType': '44' * 32}

    def write(self, path, value, private=False):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(value))
        path.chmod(0o600 if private else 0o644)

    def admit(self):
        with mock.patch.object(lifecycle, 'http_json', side_effect=[self.identity, {'status': 'ready'}]), \
             mock.patch.object(self.proof_qualification, 'fetch_version', return_value='8.0.3'), \
             mock.patch.object(lifecycle.os, 'kill') as kill:
            result = lifecycle.live_owner(self.args, self.profile, self.request)
        self.assertEqual(kill.call_count, 4)
        return result

    def test_positive_admission_returns_receipt_bound_identities(self):
        endpoint, identity, owner_run, node_build, proof = self.admit()
        self.assertEqual(endpoint['genesisHash'], self.genesis)
        self.assertEqual(identity, self.identity)
        self.assertEqual(owner_run['generation'], self.generation)
        self.assertEqual(node_build['sha256'], self.endpoint['nodeBinarySha256'])
        self.assertEqual(proof, '8.0.3')

    def rejected(self, reason, *, kill=None):
        with mock.patch.object(lifecycle.os, 'kill', side_effect=kill) if kill else mock.patch.object(lifecycle.os, 'kill'), \
             mock.patch.object(lifecycle, 'http_json', side_effect=[self.identity, {'status': 'ready'}]) as http, \
             mock.patch.object(self.proof_qualification, 'fetch_version', return_value='8.0.3'):
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.live_owner(self.args, self.profile, self.request)
        self.assertIn(reason, str(raised.exception))
        return http

    def test_stale_hold_and_missing_service_process_fail_closed(self):
        self.hold['observedAtUnix'] -= 1000
        self.write(self.hold_path, self.hold, private=True)
        http = self.rejected('owner-reference-hold-expired-or-unbound')
        http.assert_not_called()
        self.hold['observedAtUnix'] = int(time.time())
        self.write(self.hold_path, self.hold, private=True)
        self.rejected('owner-reference-hold-process-exited', kill=ProcessLookupError())

    def test_contract_and_facade_controls_must_pass(self):
        for control in ('contract', 'facade'):
            with self.subTest(control=control):
                self.owner_run['controls'][control]['status'] = 'failed'
                self.write(self.run_path, self.owner_run, private=True)
                self.rejected('owner-stack-identity-invalid')
                self.owner_run['controls'][control]['status'] = 'passed'
                self.write(self.run_path, self.owner_run, private=True)

    def test_owner_run_schema_is_required(self):
        self.owner_run['schema'] = 'wrong-owner-run-schema'
        self.write(self.run_path, self.owner_run, private=True)
        self.rejected('owner-run-schema-invalid')

    def test_genesis_receipt_hash_and_profile_endpoint_bindings_are_required(self):
        self.owner_run['profile']['genesisHash'] = '55' * 32
        self.write(self.run_path, self.owner_run, private=True)
        self.rejected('owner-stack-identity-invalid')
        self.owner_run['profile']['genesisHash'] = self.genesis
        self.write(self.run_path, self.owner_run, private=True)
        self.hold['nodeEndpointSha256'] = 'ff' * 32
        self.write(self.hold_path, self.hold, private=True)
        self.rejected('owner-node-endpoint-receipt-unbound')
        self.hold['nodeEndpointSha256'] = lifecycle.digest(self.endpoint_path)
        self.write(self.hold_path, self.hold, private=True)
        self.profile['endpoints']['indexer'] = 'http://127.0.0.1:19999/api/v4/graphql'
        self.rejected('profile-live-endpoints-differ')

    def test_actual_indexer_and_proof_versions_must_match(self):
        self.identity['profileHash'] = '66' * 32
        http = self.rejected('live-kalxas-identity-differs-from-hold')
        self.assertEqual(http.call_count, 2)
        self.identity['profileHash'] = self.profile_hash
        with mock.patch.object(lifecycle, 'http_json', side_effect=[self.identity, {'status': 'ready'}]), \
             mock.patch.object(self.proof_qualification, 'fetch_version', return_value='8.0.2'):
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.live_owner(self.args, self.profile, self.request)
        self.assertIn('live-proof-version-not-8.0.3', str(raised.exception))

    def test_not_ready_indexer_readiness_is_rejected(self):
        with mock.patch.object(lifecycle, 'http_json', side_effect=[self.identity, {'status': 'starting'}]), \
             mock.patch.object(self.proof_qualification, 'fetch_version', return_value='8.0.3'):
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.live_owner(self.args, self.profile, self.request)
        self.assertIn('live-kalxas-identity-differs-from-hold', str(raised.exception))

    def test_unavailable_proof_version_is_a_redacted_setup_error(self):
        with mock.patch.object(lifecycle, 'http_json', side_effect=[self.identity, {'status': 'ready'}]), \
             mock.patch.object(self.proof_qualification, 'fetch_version',
                               side_effect=RuntimeError('sensitive transport details')):
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.live_owner(self.args, self.profile, self.request)
        self.assertIn('live-proof-version-unavailable', str(raised.exception))
        self.assertNotIn('sensitive transport details', str(raised.exception))

    def test_http_transport_and_invalid_json_have_actionable_setup_errors(self):
        with mock.patch.object(lifecycle, 'build_opener', side_effect=OSError('private transport detail')):
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.http_json('http://127.0.0.1:1/identity')
        self.assertIn('kalxas-http-request-failed', str(raised.exception))
        self.assertNotIn('private transport detail', str(raised.exception))
        response = mock.MagicMock()
        response.__enter__.return_value.read.return_value = b'{bad json'
        opener = mock.MagicMock()
        opener.open.return_value = response
        with mock.patch.object(lifecycle, 'build_opener', return_value=opener):
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.http_json('http://127.0.0.1:1/identity')
        self.assertIn('kalxas-http-response-invalid-json', str(raised.exception))

    def test_stale_hold_stops_run_before_secret_reads_or_cli(self):
        private = self.root / 'prepared'
        private.mkdir(mode=0o700)
        private.chmod(0o700)
        private = private.resolve()
        identity = {'format': 'cabol-kalxas-public-wallet-identity',
                    'unshieldedAddress': self.request['unshieldedAddress'],
                    'dustReceiverAddress': self.request['dustReceiverAddress'],
                    'nativeNightTokenType': self.request['nativeNightTokenType'],
                    'sourceKey': '77' * 32}
        request = {'format': 'cabol-kalxas-disposable-funding-request',
                   **self.request}
        self.write(private / 'public-identity.json', identity, private=True)
        self.write(private / 'funding-request.json', request, private=True)
        seed, password = private / 'wallet.seed', private / 'wallet.password'
        seed.write_text('synthetic sentinel seed'); seed.chmod(0o600)
        password.write_text('synthetic sentinel password'); password.chmod(0o600)
        profile_path = self.root / 'profile.json'
        self.profile['wallet'].update({'seedFile': str(seed), 'passwordFile': str(password)})
        self.profile['runtime'] = lifecycle.chain.RUNTIME_PINS
        self.write(profile_path, self.profile)
        cli, runner, bundle = self.root / 'cabol', self.root / 'runner', self.root / 'bundle'
        cli.write_text('fixture')
        runner.write_text('fixture')
        self.hold['observedAtUnix'] -= 1000
        self.write(self.hold_path, self.hold, private=True)
        args = type('RunArgs', (), {
            'live': True, 'private_dir': private, 'cli': cli, 'runtime_runner': runner,
            'bundle': bundle, 'profile': profile_path, 'hold_receipt': self.hold_path,
            'indexer_http': self.args.indexer_http, 'indexer_ws': self.args.indexer_ws,
            'proof_url': self.args.proof_url, 'funding_tx_hash': '88' * 32,
            'state_directory': self.root / 'state', 'command_directory': self.root / 'commands',
            'report': self.root / 'report.json', 'total_timeout': 60, 'command_timeout': 10})()
        loaded_profile = lifecycle.read_json(profile_path)
        self.assertEqual(loaded_profile['wallet']['seedFile'], str(seed))
        self.assertEqual(loaded_profile['wallet']['passwordFile'], str(password))
        self.assertEqual(loaded_profile['wallet']['seedFile'], str(lifecycle.private_file(private / 'wallet.seed')))
        self.assertEqual(loaded_profile['wallet']['passwordFile'], str(lifecycle.private_file(private / 'wallet.password')))
        original_read_text = Path.read_text
        original_read_bytes = Path.read_bytes
        def guard_read_text(path, *a, **kw):
            if path in (seed, password):
                self.fail('secret file contents read before owner admission')
            return original_read_text(path, *a, **kw)
        def guard_read_bytes(path, *a, **kw):
            if path in (seed, password):
                self.fail('secret file contents read before owner admission')
            return original_read_bytes(path, *a, **kw)
        with mock.patch.object(lifecycle, 'installed_wrapper'), \
             mock.patch.object(Path, 'read_text', guard_read_text), \
             mock.patch.object(Path, 'read_bytes', guard_read_bytes), \
             mock.patch.object(lifecycle.chain, 'run_cli') as run_cli:
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.run(args)
        self.assertIn('owner-reference-hold-expired-or-unbound', str(raised.exception))
        run_cli.assert_not_called()
        self.hold_path.unlink()
        with mock.patch.object(lifecycle, 'installed_wrapper'), \
             mock.patch.object(lifecycle.chain, 'run_cli') as run_cli:
            with self.assertRaises(lifecycle.chain.DriverError) as raised:
                lifecycle.run(args)
        self.assertIn('owner-reference-hold-missing', str(raised.exception))
        run_cli.assert_not_called()


class BootstrapAdmissionTest(unittest.TestCase):
    def test_public_result_requires_owned_native_funding_and_spendable_dust(self):
        request = {'dustReceiverAddress': 'mn_dust_undeployed1prepared',
                   'nativeNightTokenType': '00' * 32}
        funding = [{'outputIndex': 2}]
        base = {'format': 'cabol-kalxas-dust-bootstrap', 'version': 1,
                'status': 'ready', 'fundingTxHash': '11' * 32,
                'registrationTxHash': '22' * 32, 'blockHash': '33' * 32,
                'blockHeight': 4, 'dustReceiverAddress': request['dustReceiverAddress'],
                'nativeNightTokenType': request['nativeNightTokenType'],
                'readiness': {'fundingOutputIndexes': [2],
                              'nativeNightTokenType': request['nativeNightTokenType'],
                              'nightUnshielded': '10', 'dustCoins': 1,
                              'dustBalance': '1'}}
        for change in ({'nativeNightTokenType': 'ff' * 32},
                       {'readiness': {**base['readiness'], 'fundingOutputIndexes': [3]}},
                       {'readiness': {**base['readiness'], 'dustBalance': '0'}}):
            with self.subTest(change=change), self.assertRaises(lifecycle.chain.DriverError):
                lifecycle.bootstrap_gate({**base, **change}, request, '11' * 32,
                                         funding, 'http://127.0.0.1:1/api/v4/graphql')


class LifecycleSignalTest(unittest.TestCase):
    def test_sigterm_stops_owned_cli_process_group(self):
        with tempfile.TemporaryDirectory(prefix='cabol-kalxas-signal-') as raw:
            directory = Path(raw)
            pid_file = directory / 'cli.pid'
            fake_cli = ("import os,pathlib,subprocess,sys,time;"
                        "child=subprocess.Popen([sys.executable,'-c','import time;time.sleep(30)']);"
                        "target=pathlib.Path(sys.argv[1]);temporary=target.with_suffix('.tmp');"
                        "temporary.write_text(str(os.getpid())+' '+str(child.pid));"
                        "os.replace(temporary,target);"
                        "time.sleep(30)")
            probe = (
                "import sys,time;sys.path.insert(0,sys.argv[1]);"
                "import midnight_kalxas_product_lifecycle as p;"
                "p.parser=lambda:type('P',(),{'parse_args':lambda self:None})();"
                "p.dispatch=lambda unused:p.chain.run_cli('fake-cli',"
                "[sys.executable,'-c',sys.argv[2],sys.argv[3]],"
                "env={'PATH':'/usr/bin:/bin'},cwd=p.ROOT,"
                "deadline=time.monotonic()+20,timeout=20);"
                "p.main()"
            )
            parent = subprocess.Popen([sys.executable, '-c', probe,
                                       str(Path(__file__).parent), fake_cli, str(pid_file)],
                                      stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            leader = None
            try:
                deadline = time.monotonic() + 5
                while not pid_file.exists() and parent.poll() is None and time.monotonic() < deadline:
                    time.sleep(0.02)
                self.assertTrue(pid_file.exists(), 'fake CLI did not start')
                leader = int(pid_file.read_text().split()[0])
                parent.send_signal(signal.SIGTERM)
                parent.communicate(timeout=8)
                self.assertEqual(parent.returncode, 128 + signal.SIGTERM)
                deadline = time.monotonic() + 3
                while time.monotonic() < deadline:
                    try:
                        os.killpg(leader, 0)
                    except ProcessLookupError:
                        break
                    time.sleep(0.02)
                else:
                    self.fail('owned fake CLI process group survived probe SIGTERM')
            finally:
                if parent.poll() is None:
                    parent.kill()
                    parent.communicate(timeout=3)
                if leader is not None:
                    try:
                        os.killpg(leader, signal.SIGKILL)
                    except ProcessLookupError:
                        pass


if __name__ == '__main__':
    unittest.main()
