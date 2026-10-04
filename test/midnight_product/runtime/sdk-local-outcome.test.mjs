// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
// Explicit public fixture + immutable pinned dependency closure only. No wallet,
// proof, submit, key generation or network endpoint is opened by this test.
import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import { pathToFileURL } from 'node:url';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { loadAbi } from '../../../runtime/midnight/abi.mjs';
import { checkedCall, compileContract, prepareSdkCall } from '../../../runtime/midnight/call.mjs';
import { localTransactionError } from '../../../runtime/midnight/config.mjs';
import { runTransaction } from '../../../runtime/midnight/transactions.mjs';
import { loadOperation } from '../../../runtime/midnight/journal.mjs';
import { operationResult } from '../../../runtime/midnight/deploy.mjs';

const sdkRoot = process.env.CABOL_MIDNIGHT_SDK_ROOT;
const boardRoot = process.env.CABOL_MIDNIGHT_BOARD_BUNDLE;
test('pinned SDK distinguishes fresh-query transport, genuine contract assertion and accepted circuit',
  { skip: !(sdkRoot && boardRoot) && 'requires explicit pinned SDK closure and public generated board fixture' }, async (t) => {
    const anchor = pathToFileURL(join(sdkRoot, 'offline-probe.mjs')).href;
    const hook = registerHooks({ resolve(specifier, context, next) {
      if (specifier === '@midnight-ntwrk/compact-runtime' ||
          (specifier.startsWith('@midnight-ntwrk/') && !context.parentURL?.includes('/node_modules/')))
        return next(specifier, { ...context, parentURL: anchor });
      return next(specifier, context);
    } });
    t.after(() => hook.deregister());
    for (const [name, version] of [['compact-runtime', '0.16.0'], ['compact-js', '2.5.0'], ['midnight-js-contracts', '4.0.4']])
      assert.equal(JSON.parse(await readFile(join(sdkRoot, 'node_modules/@midnight-ntwrk', name, 'package.json'))).version, version);
    const { NodeZkConfigProvider } = await import('@midnight-ntwrk/midnight-js-node-zk-config-provider');
    const { setNetworkId } = await import('@midnight-ntwrk/midnight-js-network-id');
    const { createUnprovenDeployTxFromVerifierKeys } = await import('@midnight-ntwrk/midnight-js-contracts');
    const { ZswapChainState, LedgerParameters } = await import('@midnight-ntwrk/ledger-v8');
    const { CompactError } = await import('@midnight-ntwrk/compact-runtime');
    const { ContractRuntimeError } = await import('@midnight-ntwrk/compact-js/effect/ContractRuntimeError');
    setNetworkId('preprod');
    const assets = process.env.CABOL_MIDNIGHT_BOARD_ASSETS ?? boardRoot;
    const loaded = { root: assets, abi: await loadAbi({ path: join(boardRoot, 'contract.midnight-abi.json') }),
      module: await import(pathToFileURL(join(boardRoot, 'contract/index.js'))),
      circuits: ['post_message', 'clear_message'].map((compactName) => ({ compactName, class: 'provable' })) };
    const witnesses = { get_local_witness: ({ privateState }) => [privateState, privateState.secret] };
    const compiledContract = await compileContract({ loaded, witnesses });
    const zkConfigProvider = new NodeZkConfigProvider(assets);
    const privateState = { secret: new Uint8Array(32).fill(1) };
    const deployed = await createUnprovenDeployTxFromVerifierKeys(zkConfigProvider, '00'.repeat(32),
      { compiledContract, initialPrivateState: privateState }, '00'.repeat(32));
    for (const scenario of ['transport', 'assertion', 'success']) {
      const stateDirectory = await mkdtemp(join(tmpdir(), 'cabol-sdk-local-'));
      t.after(() => rm(stateDirectory, { recursive: true, force: true }));
      const counts = { queries: 0, proofs: 0, sends: 0 };
      const providers = { zkConfigProvider,
        walletProvider: { getCoinPublicKey: () => '00'.repeat(32), getEncryptionPublicKey: () => '00'.repeat(32) },
        publicDataProvider: { queryZSwapAndContractState: async () => {
          counts.queries++;
          if (scenario === 'transport') throw Object.assign(Error('PRIVATE_TRANSPORT_SENTINEL'), { code: 'ECONNRESET' });
          return [new ZswapChainState(), deployed.public.initialContractState, LedgerParameters.initialParameters()];
        } }, privateStateProvider: { get: async () => structuredClone(privateState) } };
      const prepare = () => prepareSdkCall({ loaded, witnesses, providers,
        contractAddress: deployed.public.contractAddress, privateStateId: 'isolated',
        ...checkedCall({ loaded, entrypoint: scenario === 'assertion' ? 'CLEAR-MESSAGE' : 'POST-MESSAGE',
          arguments: scenario === 'assertion' ? [] : [{ kind: 'bytes', hex: '41'.padEnd(128, '0') }] }) });
      const operation = { kind: 'call', operationId: `sdk-${scenario}`, networkId: 'preprod', accountId: 'test-account',
        contractAddress: deployed.public.contractAddress, privateStateId: 'isolated', packageDigest: 'b'.repeat(64), expectedStateRevision: 0 };
      let raw;
      if (scenario === 'success') {
        const prepared = await prepare();
        assert(prepared.transaction.serialize().length > 0);
        assert.deepEqual(prepared.recovery.nextPrivateState, privateState);
        assert.deepEqual(counts, { queries: 1, proofs: 0, sends: 0 });
        continue;
      }
      await assert.rejects(runTransaction({ stateDirectory, operation, deadlineEpochMs: Date.now() + 30000,
        privateStore: { networkId: 'preprod', accountId: 'test-account', read: async () => ({ revision: 0 }),
          stageRecovery: async () => assert.fail('failed preparation must not stage recovery') },
        prepare: async () => { try { return await prepare(); } catch (error) { raw = error; throw error; } },
        prove: async () => { counts.proofs++; assert.fail('no proof allowed'); },
        submit: async () => { counts.sends++; assert.fail('no submit allowed'); },
      }), { code: scenario === 'assertion' ? 'MIDNIGHT-PRODUCT-REJECT' : 'MIDNIGHT-PRODUCT-ENVIRONMENT' });
      if (scenario === 'assertion') {
        assert(raw.cause instanceof ContractRuntimeError); assert(raw.cause.cause instanceof CompactError);
        assert(raw.cause.cause.message.startsWith('failed assert: '));
      } else assert.equal(raw.code, 'ECONNRESET');
      const op = await loadOperation({ stateDirectory, operationId: operation.operationId });
      assert.equal(operationResult({ operation: op }).exitCode, scenario === 'assertion' ? 5 : 4);
      assert.equal(op.receipt, undefined); assert.equal(op.txId, undefined);
      assert.deepEqual(counts, { queries: 1, proofs: 0, sends: 0 });
      assert(!(await readFile(join(stateDirectory, 'operations/journal.json'), 'utf8')).includes('PRIVATE_TRANSPORT_SENTINEL'));
    }
    // The class alone and forged names/messages are not assertion evidence.
    for (const error of [new CompactError('type error: PRIVATE'), Error('failed assert: PRIVATE'),
      Object.assign(Error('failed assert: PRIVATE'), { cause: { _tag: 'ContractRuntimeError', cause: { name: 'CompactError', message: 'failed assert: PRIVATE' } } })])
      assert.equal((await localTransactionError(error, { preparing: true })).exitCode, 4);
    const assertion = new CompactError('failed assert: PRIVATE');
    assert.equal((await localTransactionError(assertion, { preparing: true })).exitCode, 5);
    assert.equal((await localTransactionError(assertion, { preparing: false })).exitCode, 4);
  });
