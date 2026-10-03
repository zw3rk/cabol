import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { mkdtemp, mkdir, writeFile, readFile, rm, realpath } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { call } from '../../../runtime/midnight/call.mjs';
import { describe } from '../../../runtime/midnight/describe.mjs';
const hash = (b) => createHash('sha256').update(b).digest('hex');
async function fixture(t, schema = 3) {
  const root = await realpath(await mkdtemp(join(tmpdir(), 'cabol-ops-package-')));
  t.after(() => rm(root, { recursive: true, force: true }));
  await mkdir(join(root, 'contract')); await mkdir(join(root, 'keys'));
  const profile = JSON.parse(await readFile(new URL('../fixtures/profile-preprod-v1.json', import.meta.url)));
  const abi = { format: 'cabol-midnight-abi', version: 1, abiSchemaVersion: schema, contract: 'Fixture',
    declarationAbi: { version: schema, entries: [{ sourceName: 'RUN', compactName: 'run', publicArgs: [], returnType: '[]' }], witnessCallbacks: [], storage: [] } };
  const circuits = [{ compactName: 'run', sourceName: 'RUN', class: 'provable' }], files = [];
  for (const [path, bytes] of [['contract/index.js', 'export const contractName="Fixture"; export class Contract {}'],
    ['contract.midnight-abi.json', JSON.stringify(abi)], ['keys/run.verifier', 'bound verifier']]) {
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
