// Explicit offline integration gate. Supply the pinned installed SDK closure and
// an existing generated scalar package/assets; never contacts a wallet or prover.
import test from 'node:test';
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';
import { pathToFileURL } from 'node:url';
import { join } from 'node:path';
import { readFile } from 'node:fs/promises';
import { loadAbi } from '../../../runtime/midnight/abi.mjs';
import { createProofSession } from '../../../runtime/midnight/prove.mjs';
import { read } from '../../../runtime/midnight/read.mjs';
import { checkedCall, prepareSdkCall } from '../../../runtime/midnight/call.mjs';

const sdkRoot = process.env.CABOL_MIDNIGHT_SDK_ROOT;
const bundleRoot = process.env.CABOL_MIDNIGHT_SCALAR_BUNDLE;
const assetsRoot = process.env.CABOL_MIDNIGHT_SCALAR_ASSETS ?? bundleRoot;
test('real pinned SDK constructs an isolated ledger and prepares a scalar call without private providers',
  { skip: !(sdkRoot && bundleRoot) && 'requires explicit pinned SDK and generated fixture paths' }, async () => {
    const anchor = pathToFileURL(join(sdkRoot, 'offline-probe.mjs')).href;
    const hook = registerHooks({ resolve(specifier, context, next) {
      if (specifier === '@midnight-ntwrk/compact-runtime' ||
          (specifier.startsWith('@midnight-ntwrk/') && !context.parentURL?.includes('/node_modules/')))
        return next(specifier, { ...context, parentURL: anchor });
      return next(specifier, context);
    } });
    try {
      for (const [name, version] of [['compact-runtime', '0.16.0'], ['compact-js', '2.5.0'], ['midnight-js-contracts', '4.0.4']]) {
        const metadata = JSON.parse(await readFile(join(sdkRoot, 'node_modules/@midnight-ntwrk', name, 'package.json')));
        assert.equal(metadata.version, version);
      }
      const { NodeZkConfigProvider } = await import('@midnight-ntwrk/midnight-js-node-zk-config-provider');
      const { setNetworkId } = await import('@midnight-ntwrk/midnight-js-network-id');
      setNetworkId('preprod');
      const abi = await loadAbi({ path: join(bundleRoot, 'contract.midnight-abi.json') });
      const loaded = { root: assetsRoot, abi, module: await import(pathToFileURL(join(bundleRoot, 'contract/index.js'))),
        circuits: [{ compactName: 'set_counter', class: 'provable' }] };
      const session = await createProofSession({ loaded, witnesses: {}, initialPrivateState: {},
        providers: { zkConfigProvider: new NodeZkConfigProvider(assetsRoot) }, profile: { networkId: 'preprod' } });
      const invocation = checkedCall({ loaded, entrypoint: 'SET-COUNTER', arguments: [{ kind: 'uint', decimal: '17' }] });
      const prepared = await session.prepare(invocation);
      assert(prepared.private.unprovenTx.serialize().length > 0);
      assert.deepEqual(prepared.private.nextPrivateState, {});
      // Mock proving a contract call must be refused by the real ledger. No
      // fake proof is accepted in this offline preparation check.
      assert.throws(() => prepared.private.unprovenTx.mockProve());
      await assert.rejects(session.accept({ prepared, transaction: prepared.private.unprovenTx.eraseProofs() }),
        { code: 'MIDNIGHT-PRODUCT-ENVIRONMENT' });
    } finally { hook.deregister(); }
  });

const boardRoot = process.env.CABOL_MIDNIGHT_BOARD_BUNDLE;
const boardAssets = process.env.CABOL_MIDNIGHT_BOARD_ASSETS ?? boardRoot;
test('real board SDK replay rejects vacant clear, occupied post and wrong secret; accepts post and owner clear',
  { skip: !(sdkRoot && boardRoot) && 'requires explicit pinned SDK and generated board fixture paths' }, async () => {
    const anchor = pathToFileURL(join(sdkRoot, 'offline-probe.mjs')).href;
    const hook = registerHooks({ resolve(specifier, context, next) {
      if (specifier === '@midnight-ntwrk/compact-runtime' ||
          (specifier.startsWith('@midnight-ntwrk/') && !context.parentURL?.includes('/node_modules/')))
        return next(specifier, { ...context, parentURL: anchor });
      return next(specifier, context);
    } });
    try {
      const { NodeZkConfigProvider } = await import('@midnight-ntwrk/midnight-js-node-zk-config-provider');
      const { setNetworkId } = await import('@midnight-ntwrk/midnight-js-network-id');
      const { createUnprovenDeployTxFromVerifierKeys } = await import('@midnight-ntwrk/midnight-js-contracts');
      const { ZswapChainState, LedgerParameters } = await import('@midnight-ntwrk/ledger-v8');
      const { ChargedState } = await import('@midnight-ntwrk/compact-runtime');
      const { compileContract } = await import('../../../runtime/midnight/call.mjs');
      setNetworkId('preprod');
      const abi = await loadAbi({ path: join(boardRoot, 'contract.midnight-abi.json') });
      const loaded = { root: boardAssets, zkConfigProvider: new NodeZkConfigProvider(boardAssets), abi, module: await import(pathToFileURL(join(boardRoot, 'contract/index.js'))),
        circuits: ['post_message', 'clear_message'].map((compactName) => ({ compactName, class: 'provable' })) };
      const witnesses = { get_local_witness: ({ privateState }) => [privateState, privateState.secret] };
      const compiledContract = await compileContract({ loaded, witnesses });
      const zkConfigProvider = new NodeZkConfigProvider(boardAssets);
      let privateState = { secret: new Uint8Array(32).fill(1) };
      const deployed = await createUnprovenDeployTxFromVerifierKeys(zkConfigProvider, '00'.repeat(32),
        { compiledContract, initialPrivateState: privateState }, '00'.repeat(32));
      const contractState = deployed.public.initialContractState;
      const profile = JSON.parse(await readFile(new URL('../fixtures/profile-preprod-v1.json', import.meta.url)));
      const publicRead = () => read({ profile, validatedBundle: { manifest: { profile } },
        contractAddress: deployed.public.contractAddress, deadlineEpochMs: Date.now() + 10000,
        dependencies: { loadCheckedContract: async () => loaded,
          createPublicDataProvider: async () => ({ queryContractState: async () => contractState }) } });
      const initial = await publicRead();
      assert.deepEqual(initial.ledger.map((row) => row.compactName), ['board_status', 'current_message', 'author_public_key']);
      assert.equal(initial.ledger[0].value.decimal, '0');
      const providers = { zkConfigProvider,
        walletProvider: { getCoinPublicKey: () => '00'.repeat(32), getEncryptionPublicKey: () => '00'.repeat(32) },
        publicDataProvider: { queryZSwapAndContractState: async () => [new ZswapChainState(), contractState, LedgerParameters.initialParameters()] },
        privateStateProvider: { get: async () => structuredClone(privateState) } };
      const prepare = (entrypoint, args) => prepareSdkCall({ loaded, witnesses, providers,
        contractAddress: deployed.public.contractAddress, privateStateId: 'isolated',
        ...checkedCall({ loaded, entrypoint, arguments: args }) });
      const postArgs = [{ kind: 'bytes', hex: '41'.padEnd(128, '0') }];
      await assert.rejects(prepare('CLEAR-MESSAGE', []));
      const post = await prepare('POST-MESSAGE', postArgs);
      assert(post.transaction.serialize().length > 0);
      // Explicit local replay only: reproduce the SDK's state transition, never
      // claim this is chain acceptance or proof verification.
      const { createUnprovenCallTx } = await import('@midnight-ntwrk/midnight-js-contracts');
      const replay = await createUnprovenCallTx(providers, { compiledContract,
        contractAddress: deployed.public.contractAddress, privateStateId: 'isolated', circuitId: 'post_message',
        args: [new Uint8Array(Buffer.from(postArgs[0].hex, 'hex'))] });
      contractState.data = new ChargedState(replay.public.nextContractState);
      privateState = replay.private.nextPrivateState;
      const occupied = await publicRead();
      assert.equal(occupied.ledger[0].value.decimal, '1');
      assert.equal(occupied.ledger[1].value.hex, postArgs[0].hex);
      await assert.rejects(prepare('POST-MESSAGE', postArgs));
      privateState = { ...privateState, secret: new Uint8Array(32).fill(2) };
      await assert.rejects(prepare('CLEAR-MESSAGE', []));
      privateState = { ...privateState, secret: new Uint8Array(32).fill(1) };
      const clear = await prepare('CLEAR-MESSAGE', []);
      assert(clear.transaction.serialize().length > 0);
    } finally { hook.deregister(); }
  });

test('real scalar SDK preparation uses a checked snapshot after original executor and assets are removed',
  { skip: !(sdkRoot && bundleRoot) && 'requires explicit pinned SDK and generated fixture paths' }, async (t) => {
    const { mkdtemp, mkdir, writeFile, rm, realpath } = await import('node:fs/promises');
    const { tmpdir } = await import('node:os');
    const { createHash } = await import('node:crypto');
    const root = await realpath(await mkdtemp(join(tmpdir(), 'cabol-snapshot-sdk-')));
    t.after(() => rm(root, { recursive: true, force: true }));
    const circuits = [{ sourceName: 'SET-COUNTER', compactName: 'set_counter', class: 'provable' }], files = [];
    const hash = (bytes) => createHash('sha256').update(bytes).digest('hex');
    for (const path of ['contract/index.js', 'contract.midnight-abi.json', 'keys/set_counter.verifier',
      'keys/set_counter.prover', 'zkir/set_counter.bzkir']) {
      const bytes = await readFile(join(path.startsWith('keys/') || path.startsWith('zkir/') ? assetsRoot : bundleRoot, path));
      await mkdir(join(root, path, '..'), { recursive: true }); await writeFile(join(root, path), bytes);
      files.push({ path, sha256: hash(bytes), size: bytes.length });
    }
    const manifest = { files, circuits }, bytes = JSON.stringify(manifest);
    await writeFile(join(root, 'manifest.json'), bytes);
    const validatedBundle = { format: 'cabol-midnight-validated-bundle', version: 1, root,
      files, circuits, manifest, packageDigest: hash(bytes) };
    const anchor = pathToFileURL(join(sdkRoot, 'offline-probe.mjs')).href;
    const hook = registerHooks({ resolve(specifier, context, next) {
      if (specifier === '@midnight-ntwrk/compact-runtime')
        return next(new URL('node_modules/@midnight-ntwrk/compact-runtime/dist/index.js', anchor).href, context);
      if (specifier.startsWith('@midnight-ntwrk/')) return next(specifier, { ...context, parentURL: anchor });
      return next(specifier, context);
    } });
    try {
      const { loadCheckedContract } = await import('../../../runtime/midnight/loader.mjs');
      const loaded = await loadCheckedContract({ validatedBundle });
      await rm(join(root, 'keys'), { recursive: true }); await rm(join(root, 'zkir'), { recursive: true });
      await rm(join(root, 'contract'), { recursive: true });
      const { setNetworkId } = await import('@midnight-ntwrk/midnight-js-network-id'); setNetworkId('preprod');
      const session = await createProofSession({ loaded, witnesses: {}, initialPrivateState: {},
        providers: { zkConfigProvider: loaded.zkConfigProvider }, profile: { networkId: 'preprod' } });
      const prepared = await session.prepare(checkedCall({ loaded, entrypoint: 'SET-COUNTER',
        arguments: [{ kind: 'uint', decimal: '17' }] }));
      assert(prepared.private.unprovenTx.serialize().length > 0);
      const proving = await loaded.zkConfigProvider.get('set_counter');
      assert.equal(hash(proving.proverKey), files.find((f) => f.path === 'keys/set_counter.prover').sha256);
      assert.equal(hash(proving.zkir), files.find((f) => f.path === 'zkir/set_counter.bzkir').sha256);
    } finally { hook.deregister(); }
  });

test('real SDK dry constructors and replay map devnet to undeployed, preserve preprod and reject a mismatched network',
  { skip: !(sdkRoot && bundleRoot) && 'requires explicit pinned SDK and generated fixture paths' }, async () => {
    const anchor = pathToFileURL(join(sdkRoot, 'offline-probe.mjs')).href;
    const hook = registerHooks({ resolve(specifier, context, next) {
      if (specifier === '@midnight-ntwrk/compact-runtime')
        return next(new URL('node_modules/@midnight-ntwrk/compact-runtime/dist/index.js', anchor).href, context);
      if (specifier.startsWith('@midnight-ntwrk/')) return next(specifier, { ...context, parentURL: anchor });
      return next(specifier, context);
    } });
    try {
      const { NodeZkConfigProvider } = await import('@midnight-ntwrk/midnight-js-node-zk-config-provider');
      const { setNetworkId } = await import('@midnight-ntwrk/midnight-js-network-id');
      const abi = await loadAbi({ path: join(bundleRoot, 'contract.midnight-abi.json') });
      const loaded = { root: assetsRoot, abi, module: await import(pathToFileURL(join(bundleRoot, 'contract/index.js'))),
        circuits: [{ compactName: 'set_counter', class: 'provable' }] };
      const providers = { zkConfigProvider: new NodeZkConfigProvider(assetsRoot) };
      const invocation = checkedCall({ loaded, entrypoint: 'SET-COUNTER', arguments: [{ kind: 'uint', decimal: '17' }] });
      for (const [productNetwork, actualNetwork] of [['devnet', 'undeployed'], ['preprod', 'preprod']]) {
        setNetworkId(actualNetwork);
        const profile = { networkId: productNetwork };
        // createProofSession executes the constructor transaction through the
        // real ledger's wellFormed + apply before exposing replay preparation.
        const session = await createProofSession({ loaded, witnesses: {}, initialPrivateState: {}, providers, profile });
        const prepared = await session.prepare(invocation);
        assert(prepared.private.unprovenTx.serialize().length > 0);
        assert.equal(profile.networkId, productNetwork);
      }
      setNetworkId('preprod');
      await assert.rejects(createProofSession({ loaded, witnesses: {}, initialPrivateState: {}, providers,
        profile: { networkId: 'devnet' } }), /invalid network ID/);
      setNetworkId('devnet');
      await assert.rejects(createProofSession({ loaded, witnesses: {}, initialPrivateState: {}, providers,
        profile: { networkId: 'devnet' } }), /invalid network ID/);
    } finally { hook.deregister(); }
  });
