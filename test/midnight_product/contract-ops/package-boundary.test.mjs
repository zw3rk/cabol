import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtemp, mkdir, writeFile, readFile, rm, realpath } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { call } from '../../../runtime/midnight/call.mjs';
import { registerHooks } from 'node:module';
import { pathToFileURL } from 'node:url';
import { loadCheckedContract } from '../../../runtime/midnight/loader.mjs';
import { verifyDeployedIdentity } from '../../../runtime/midnight/read.mjs';
import { describe } from '../../../runtime/midnight/describe.mjs';
const hash = (b) => createHash('sha256').update(b).digest('hex');
async function fixture(t, schema = 3) {
  const root = await realpath(await mkdtemp(join(tmpdir(), 'cabol-ops-package-')));
  t.after(() => rm(root, { recursive: true, force: true }));
  await mkdir(join(root, 'contract')); await mkdir(join(root, 'keys')); await mkdir(join(root, 'zkir'));
  const profile = JSON.parse(await readFile(new URL('../fixtures/profile-preprod-v1.json', import.meta.url)));
  const abi = { format: 'cabol-midnight-abi', version: 1, abiSchemaVersion: schema, contract: 'Fixture',
    declarationAbi: { version: schema, entries: [{ sourceName: 'RUN', compactName: 'run', publicArgs: [], returnType: '[]' }], witnessCallbacks: [], storage: [] } };
  const circuits = [{ compactName: 'run', sourceName: 'RUN', class: 'provable' }], files = [];
  for (const [path, bytes] of [['contract/index.js', 'export const contractName="Fixture"; export class Contract {}'],
    ['contract.midnight-abi.json', JSON.stringify(abi)], ['keys/run.verifier', new Uint8Array([1, 2])], ['keys/run.prover', new Uint8Array([5, 6])], ['zkir/run.bzkir', new Uint8Array([7, 8])]]) {
    await writeFile(join(root, path), bytes); files.push({ path, sha256: hash(bytes), size: Buffer.byteLength(bytes) });
  }
  const manifest = { profile, circuits, files }, bytes = JSON.stringify(manifest);
  await writeFile(join(root, 'manifest.json'), bytes);
  return { profile, stateDirectory: root, contractAddress: 'a'.repeat(64), entrypoint: 'RUN', arguments: [],
    validatedBundle: { format: 'cabol-midnight-validated-bundle', version: 1, root,
      manifest, files, circuits, packageDigest: hash(bytes) } };
}
test('bound valid package describes without profile, wallet or network', async (t) => {
  const f = await fixture(t); const result = await describe({ ...f, profile: undefined });
  assert.equal(result.contract, 'Fixture'); assert.equal(result.entries[0].compactName, 'run');
});
for (const bad of ['tamper', 'missing-key', 'schema']) test(`real checked loader rejects ${bad} before wallet`, async (t) => {
  const f = await fixture(t, bad === 'schema' ? 2 : 3);
  if (bad === 'tamper') await writeFile(join(f.validatedBundle.root, 'contract/index.js'), 'throw new Error("must not execute")');
  if (bad === 'missing-key') await rm(join(f.validatedBundle.root, 'keys/run.verifier'));
  await assert.rejects(call({ ...f, dependencies: {
    createWalletContext: async () => assert.fail('wallet'), resolveDeployment: async () => assert.fail('registry before checked load'),
  } }), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
});


test('deployed identity and SDK asset reads use the loaded byte snapshot after source replacement',
  { skip: !process.env.CABOL_MIDNIGHT_SDK_ROOT && 'requires explicit installed SDK path' }, async (t) => {
    const f = await fixture(t), loaded = await loadCheckedContract(f);
    const anchor = pathToFileURL(join(process.env.CABOL_MIDNIGHT_SDK_ROOT, 'offline-probe.mjs')).href;
    const hook = registerHooks({ resolve(specifier, context, next) {
      if (specifier === '@midnight-ntwrk/compact-runtime')
        return next(new URL('node_modules/@midnight-ntwrk/compact-runtime/dist/index.js', anchor).href, context);
      if (specifier.startsWith('@midnight-ntwrk/')) return next(specifier, { ...context, parentURL: anchor });
      return next(specifier, context);
    } });
    try {
      await import('@midnight-ntwrk/midnight-js-contracts');
      const state = (bytes) => ({ operation: (id) => id === 'run' ? { verifierKey: new Uint8Array(bytes) } : undefined });
      await verifyDeployedIdentity({ loaded, contractState: state([1, 2]) });
      await assert.rejects(verifyDeployedIdentity({ loaded, contractState: state([3, 4]) }), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
      for (const file of ['keys/run.verifier', 'keys/run.prover', 'zkir/run.bzkir'])
        await writeFile(join(loaded.root, file), new Uint8Array([3, 4]));
      // Actual SDK verifyContractState must still compare the original [1,2].
      await verifyDeployedIdentity({ loaded, contractState: state([1, 2]) });
      await assert.rejects(verifyDeployedIdentity({ loaded, contractState: state([3, 4]) }), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
      assert.deepEqual(await loaded.zkConfigProvider.getVerifierKey('run'), new Uint8Array([1, 2]));
      assert.deepEqual(await loaded.zkConfigProvider.getProverKey('run'), new Uint8Array([5, 6]));
      assert.deepEqual(await loaded.zkConfigProvider.getZKIR('run'), new Uint8Array([7, 8]));
      const changed = await loaded.zkConfigProvider.getVerifierKey('run'); changed[0] = 255;
      assert.deepEqual(await loaded.zkConfigProvider.getVerifierKey('run'), new Uint8Array([1, 2]));
      await rm(join(loaded.root, 'keys'), { recursive: true });
      await verifyDeployedIdentity({ loaded, contractState: state([1, 2]) });
      await assert.rejects(loadCheckedContract(f), { code: 'MIDNIGHT-PRODUCT-PACKAGE' });
    } finally { hook.deregister(); }
  });
