import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { registerHooks } from 'node:module';
import { isDeepStrictEqual } from 'node:util';
import { prepareSdkDeployment } from '../../../runtime/midnight/deploy.mjs';

const runtimeRoot = process.env.CABOL_TEST_RUNTIME_ROOT;
const fixtureRoot = process.env.CABOL_TEST_DEPLOY_FIXTURE;

// Explicitly selected legacy public fixture: this tests the real SDK preparation
// adapter, not OCaml package acceptance, proving, wallet setup, or submission.
test('pinned SDK prepares a legacy public board fixture offline with synthetic keys',
  { skip: !runtimeRoot || !fixtureRoot, timeout: 60000 }, async (t) => {
    const runtimeAnchor = pathToFileURL(join(runtimeRoot, 'loader.mjs')).href;
    const { installRuntimeResolver } = await import(runtimeAnchor);
    installRuntimeResolver();
    const hook = registerHooks({
      resolve(specifier, context, nextResolve) {
        if (specifier.startsWith('@midnight-ntwrk/'))
          return nextResolve(specifier, { ...context, parentURL: runtimeAnchor });
        return nextResolve(specifier, context);
      },
    });
    t.after(() => hook.deregister());
    const importModule = (name) => import(name);
    const [ledger, network, module] = await Promise.all([
      importModule('@midnight-ntwrk/ledger-v8'),
      importModule('@midnight-ntwrk/midnight-js-network-id'),
      import(pathToFileURL(join(fixtureRoot, 'contract/index.js')).href),
    ]);
    network.setNetworkId('devnet');
    // These SDK-generated public keys have no wallet behind them.
    const coinPublicKey = ledger.sampleCoinPublicKey();
    const encryptionPublicKey = ledger.sampleEncryptionPublicKey();
    const keys = new Map(await Promise.all(['post_message', 'clear_message'].map(async (id) =>
      [id, new Uint8Array(await readFile(join(fixtureRoot, 'keys', `${id}.verifier`)))])));
    const requested = [];
    const zkConfigProvider = Object.freeze({
      async getVerifierKey(id) {
        requested.push(id);
        assert.ok(keys.has(id), 'initializer requested an unexpected verifier');
        return keys.get(id).slice();
      },
      async getProverKey() { assert.fail('offline initialization must not request proving keys'); },
      async getZKIR() { assert.fail('offline initialization must not request circuit IR'); },
    });
    const initialPrivateState = { secretKey: new Uint8Array(32).fill(17) };
    const providers = {
      zkConfigProvider,
      walletProvider: {
        getCoinPublicKey: () => coinPublicKey,
        getEncryptionPublicKey: () => encryptionPublicKey,
      },
    };
    let prepared;
    try {
      prepared = await prepareSdkDeployment({
        loaded: { module, root: '/deliberately-unavailable-after-binding' },
        witnesses: { get_local_witness: () => assert.fail('deployment must not call a board witness') },
        initialPrivateState, providers, importModule,
      });
    } catch {
      // Never let an upstream error dump private constructor/signing material.
      assert.fail('Pinned SDK offline deployment preparation failed');
    }
    assert.match(prepared.contractAddress, /^[0-9a-f]{64}$/i);
    assert.equal(typeof prepared.recovery.maintenanceKey, 'string');
    assert.ok(prepared.recovery.maintenanceKey.length > 0);
    assert.ok(isDeepStrictEqual(prepared.recovery.nextPrivateState, initialPrivateState));
    assert.ok(prepared.transaction.serialize().length > 0);
    assert.deepEqual(requested.sort(), ['clear_message', 'post_message']);

    await assert.rejects(prepareSdkDeployment({
      loaded: { module, root: '/deliberately-unavailable-after-binding' },
      witnesses: { get_local_witness: () => assert.fail('deployment must not call a board witness') },
      initialPrivateState,
      providers: { ...providers, zkConfigProvider: {
        ...zkConfigProvider,
        getVerifierKey: async () => new Uint8Array([0]),
      } },
      importModule,
    }), 'malformed verifier must fail offline preparation');
  });
