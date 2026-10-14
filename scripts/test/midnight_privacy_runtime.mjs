// Replay one generated privacy contract through the pinned Midnight SDK. This
// is a headless local SDK check: it opens no wallet, prover, network, or chain.
//
// Usage:
//   node scripts/test/midnight_privacy_runtime.mjs BUNDLE RUNTIME_ROOT PRIVATE_WORK_DIR [MAPPING.json]
//
// MAPPING.json names the source entrypoints and the three public ledger cells.
// CABOL's source names are the default; other frontends should pass names read
// from their explicit fixture mapping. Secret hex comes only from the process
// environment and is never printed or persisted.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { registerHooks } from 'node:module';
import { chmod, copyFile, mkdir, readFile, rm, symlink } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const [bundleArg, runtimeArg, privateArg, mappingArg] = process.argv.slice(2);
if (!bundleArg || !runtimeArg || !privateArg || process.argv.length > 6)
  throw new Error('usage: midnight_privacy_runtime.mjs BUNDLE RUNTIME_ROOT PRIVATE_WORK_DIR [MAPPING.json]');
const bundle = resolve(bundleArg), runtimeRoot = resolve(runtimeArg), privateWork = resolve(privateArg);
const sdkRoot = join(runtimeRoot, 'node_modules');
const mapping = mappingArg ? JSON.parse(await readFile(resolve(mappingArg), 'utf8')) : {
  entrypoints: { post: 'POST-MESSAGE', clear: 'CLEAR-MESSAGE' },
  cells: { status: 'BOARD-STATUS', message: 'CURRENT-MESSAGE', author: 'AUTHOR-PUBLIC-KEY' },
  status: { vacant: { kind: 'uint', decimal: '0' }, occupied: { kind: 'uint', decimal: '1' } },
};
const secretHex = process.env.CABOL_PRIVACY_AUTHOR_SECRET_HEX;
const wrongHex = process.env.CABOL_PRIVACY_WRONG_SECRET_HEX;
if (!/^[0-9a-fA-F]{64}$/.test(secretHex ?? '') || !/^[0-9a-fA-F]{64}$/.test(wrongHex ?? '') || secretHex === wrongHex)
  throw new Error('privacy runtime requires two distinct 32-byte witness secrets in the environment');
const secret = Uint8Array.from(Buffer.from(secretHex, 'hex'));
const wrongSecret = Uint8Array.from(Buffer.from(wrongHex, 'hex'));
const privateState = { secret };
const counts = { witnessCalls: 0, acceptedCalls: 0, refusedCalls: 0 };
let activeWitness = secret;
const privateStat = await import('node:fs/promises').then((fs) => fs.stat(privateWork).catch(() => undefined));
if (privateStat && (privateStat.mode & 0o777) !== 0o700) throw new Error('private work directory must have mode 0700');
await mkdir(privateWork, { recursive: true, mode: 0o700 });
await chmod(privateWork, 0o700);
const scratch = join(privateWork, 'midnight-privacy-sdk');
await rm(scratch, { recursive: true, force: true });
await mkdir(scratch, { mode: 0o700 });
await symlink(sdkRoot, join(scratch, 'node_modules'), 'dir');
const executor = join(bundle, 'contract', 'index.js');
const localExecutor = join(scratch, 'contract.mjs');
await copyFile(executor, localExecutor);

const anchor = pathToFileURL(join(sdkRoot, 'offline-probe.mjs')).href;
const hook = registerHooks({ resolve(specifier, context, next) {
  if (specifier === '@midnight-ntwrk/compact-runtime' ||
      (specifier.startsWith('@midnight-ntwrk/') && !context.parentURL?.includes('/node_modules/')))
    return next(specifier, { ...context, parentURL: anchor });
  return next(specifier, context);
} });
const privateBytes = (value) => Buffer.from(value).toString('hex');
const digest = (value) => createHash('sha256').update(value).digest('hex');
const samePublic = (left, right) => assert.deepEqual(left, right, 'refusal must not change any public cell');

try {
  const versions = [['compact-runtime', '0.16.0'], ['compact-js', '2.5.0'], ['midnight-js-contracts', '4.0.4'], ['ledger-v8', '8.1.2']];
  for (const [name, version] of versions) {
    const metadata = JSON.parse(await readFile(join(sdkRoot, '@midnight-ntwrk', name, 'package.json'), 'utf8'));
    assert.equal(metadata.version, version, `unexpected pinned SDK version for ${name}`);
  }
  const abi = JSON.parse(await readFile(join(bundle, 'contract.midnight-abi.json'), 'utf8'));
  assert.equal(abi.format, 'cabol-midnight-abi');
  const storage = abi.declarationAbi?.storage;
  const entries = abi.declarationAbi?.entries;
  assert(Array.isArray(storage) && Array.isArray(entries), 'bundle ABI must provide storage and entry metadata');
  const resolveCell = (name) => {
    const rows = storage.filter((row) => row.sourceName === name || row.compactName === name.toLowerCase().replaceAll('-', '_'));
    assert.equal(rows.length, 1, `mapping must identify one ABI cell: ${name}`);
    assert.equal(rows[0].storage, 'ledger', `${name} must be a public ledger cell`);
    return rows[0];
  };
  const statusCell = resolveCell(mapping.cells.status), messageCell = resolveCell(mapping.cells.message), authorCell = resolveCell(mapping.cells.author);
  assert.equal(new Set([statusCell.compactName, messageCell.compactName, authorCell.compactName]).size, 3);
  const resolveEntry = (name) => {
    const rows = entries.filter((row) => row.sourceName === name || row.compactName === name.toLowerCase().replaceAll('-', '_'));
    assert.equal(rows.length, 1, `mapping must identify one ABI entrypoint: ${name}`);
    return rows[0];
  };
  const postEntry = resolveEntry(mapping.entrypoints.post), clearEntry = resolveEntry(mapping.entrypoints.clear);
  assert.equal(postEntry.publicArgs.length, 1, 'post must take one message argument');
  assert.equal(clearEntry.publicArgs.length, 0, 'clear must take no arguments');
  assert.equal(abi.declarationAbi.witnessCallbacks.some((row) => row.sourceName === 'GET-LOCAL-WITNESS' || row.compactName === 'get_local_witness'), true,
    'generated ABI must expose GET-LOCAL-WITNESS');

  const { NodeZkConfigProvider } = await import('@midnight-ntwrk/midnight-js-node-zk-config-provider');
  const { setNetworkId } = await import('@midnight-ntwrk/midnight-js-network-id');
  const { createUnprovenDeployTxFromVerifierKeys, createUnprovenCallTx } = await import('@midnight-ntwrk/midnight-js-contracts');
  const { ZswapChainState, LedgerParameters } = await import('@midnight-ntwrk/ledger-v8');
  const { ChargedState } = await import('@midnight-ntwrk/compact-runtime');
  const contractModule = await import(pathToFileURL(localExecutor).href);
  const { Contract, ledger } = contractModule;
  setNetworkId('preprod');
  const witnesses = { get_local_witness: ({ privateState: state }) => {
    counts.witnessCalls++;
    assert(state?.secret instanceof Uint8Array && state.secret.length === 32, 'runtime witness must be exact Bytes<32>');
    assert.deepEqual(state.secret, activeWitness, 'SDK callback must receive the current private state for this call');
    return [state, state.secret];
  } };
  const { CompiledContract } = await import('@midnight-ntwrk/compact-js');
  const compiledContract = CompiledContract.make(contractModule.contractName, Contract)
    .pipe(CompiledContract.withWitnesses(witnesses), CompiledContract.withCompiledFileAssets(bundle));
  const zkConfigProvider = new NodeZkConfigProvider(bundle);
  const zero = '00'.repeat(32);
  const deployed = await createUnprovenDeployTxFromVerifierKeys(zkConfigProvider, zero,
    { compiledContract, initialPrivateState: privateState }, zero);
  const contractAddress = deployed.public.contractAddress;
  const contractState = deployed.public.initialContractState;
  const providers = { zkConfigProvider,
    walletProvider: { getCoinPublicKey: () => zero, getEncryptionPublicKey: () => zero },
    publicDataProvider: { queryZSwapAndContractState: async () => [new ZswapChainState(), contractState, LedgerParameters.initialParameters()] },
    privateStateProvider: { get: async (id) => {
      assert.equal(id, 'privacy-runtime');
      return structuredClone(privateState);
    } } };
  const snapshot = () => {
    const current = ledger(contractState.data);
    const rows = [statusCell, messageCell, authorCell].map((cell) => {
      assert(Object.hasOwn(current, cell.compactName), `SDK ledger lacks mapped cell ${cell.sourceName}`);
      const value = current[cell.compactName];
      if (value instanceof Uint8Array) return { name: cell.sourceName, kind: 'bytes', hex: privateBytes(value) };
      if (typeof value === 'bigint') return { name: cell.sourceName, kind: 'uint', decimal: value.toString() };
      if (typeof value === 'boolean') return { name: cell.sourceName, kind: 'bool', value };
      throw new Error(`unsupported mapped public cell type: ${cell.sourceName}`);
    });
    return rows;
  };
  const initial = snapshot();
  const initialMessage = initial.find((row) => row.name === messageCell.sourceName);
  const initialAuthor = initial.find((row) => row.name === authorCell.sourceName);
  assert.deepEqual(initial.find((row) => row.name === statusCell.sourceName), { name: statusCell.sourceName, ...mapping.status.vacant });
  assert.equal(initialMessage.kind, 'bytes'); assert.equal(initialMessage.hex, '00'.repeat(64));
  assert.equal(initialAuthor.kind, 'bytes'); assert.equal(initialAuthor.hex, '00'.repeat(32));
  const call = async (entry, args, witness) => {
    activeWitness = witness;
    return createUnprovenCallTx({ ...providers,
      privateStateProvider: { get: async (id) => {
        assert.equal(id, 'privacy-runtime');
        return { secret: Uint8Array.from(witness) };
      } } }, {
      compiledContract, contractAddress, privateStateId: 'privacy-runtime', circuitId: entry.compactName, args,
    });
  };
  const refuse = async (label, action) => {
    const before = snapshot();
    await assert.rejects(action, undefined, `${label} must be refused by the generated contract`);
    samePublic(snapshot(), before);
    counts.refusedCalls++;
  };
  await refuse('vacant clear', () => call(clearEntry, [], secret));
  const message = new Uint8Array(64); message.set(Buffer.from('HELLO FROM CABOL'));
  const posted = await call(postEntry, [message], secret);
  assert(posted.private.unprovenTx.serialize().length > 0);
  contractState.data = new ChargedState(posted.public.nextContractState);
  counts.acceptedCalls++;
  let occupied = snapshot();
  assert.deepEqual(occupied.find((row) => row.name === statusCell.sourceName), { name: statusCell.sourceName, ...mapping.status.occupied });
  assert.equal(occupied.find((row) => row.name === messageCell.sourceName).hex, privateBytes(message));
  const author = occupied.find((row) => row.name === authorCell.sourceName);
  assert.equal(author.kind, 'bytes'); assert.equal(author.hex.length, 64); assert.notEqual(author.hex, '00'.repeat(32));
  const authorDigest = digest(Buffer.from(author.hex, 'hex'));
  await refuse('duplicate post', () => call(postEntry, [message], secret));
  await refuse('wrong-author clear', () => call(clearEntry, [], wrongSecret));
  assert.deepEqual(snapshot(), occupied, 'wrong-author refusal must preserve all three cells');
  const cleared = await call(clearEntry, [], secret);
  assert(cleared.private.unprovenTx.serialize().length > 0);
  contractState.data = new ChargedState(cleared.public.nextContractState);
  counts.acceptedCalls++;
  const final = snapshot();
  assert.deepEqual(final.find((row) => row.name === statusCell.sourceName), { name: statusCell.sourceName, ...mapping.status.vacant });
  assert.equal(final.find((row) => row.name === messageCell.sourceName).hex, '00'.repeat(64));
  assert.equal(final.find((row) => row.name === authorCell.sourceName).hex, '00'.repeat(32));
  assert.equal(counts.witnessCalls, 3, 'vacant clear and duplicate post must refuse before invoking the callback');
  assert.deepEqual(counts, { witnessCalls: 3, acceptedCalls: 2, refusedCalls: 3 });
  console.log(JSON.stringify({ format: 'cabol-midnight-privacy-sdk-cycle', version: 1,
    sdk: Object.fromEntries(versions), provenance: { contract: abi.contract, entries: [postEntry.sourceName, clearEntry.sourceName],
      cells: [statusCell.sourceName, messageCell.sourceName, authorCell.sourceName], contractAddressDigest: digest(contractAddress) },
    outcomes: ['vacant-clear-refused', 'post-accepted', 'duplicate-post-refused', 'wrong-author-clear-refused', 'owner-clear-accepted'],
    state: { initial, occupied: occupied.map((row) => row.name === authorCell.sourceName ? { ...row, hex: undefined, sha256: authorDigest } : row), final },
    counts, proofVerified: false, chainSubmitted: false }));
} catch {
  // SDK and witness exceptions can contain secrets or transaction material.
  // Keep diagnostics private; the failing phase is still visible via nonzero exit.
  process.stderr.write('privacy runtime SDK cycle failed; details withheld to protect witness material\n');
  process.exitCode = 1;
} finally {
  hook.deregister();
  secret.fill(0); wrongSecret.fill(0);
  await rm(scratch, { recursive: true, force: true });
}
