// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile, writeFile, mkdtemp, mkdir, rm, readdir, stat } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { parseRequest, dispatch } from '../../../runtime/midnight/runner.mjs';
import { validateProfile, loadProfile } from '../../../runtime/midnight/config.mjs';
import { registerDeployment, resolveDeployment } from '../../../runtime/midnight/registry.mjs';
import { createOperation, loadOperation, updateOperation, publicReceipt, keyOf } from '../../../runtime/midnight/journal.mjs';
import { prepareWitnesses } from '../../../runtime/midnight/witnesses.mjs';

const cases = JSON.parse(await readFile(new URL('../fixtures/schema-cases-v1.json', import.meta.url), 'utf8'));
const protocol = JSON.parse(await readFile(new URL('../fixtures/protocol-v1.json', import.meta.url), 'utf8'));
const errorCode = (code) => (error) => error.code === code;
const sha256 = (bytes) => createHash('sha256').update(bytes).digest('hex');
async function directory(t) {
  const path = await mkdtemp(join(tmpdir(), 'cabol schema $; '));
  t.after(() => rm(path, { recursive: true, force: true }));
  return path;
}

test('shared examples agree with the frozen v1 public shapes', () => {
  assert.equal(cases.version, 1);
  for (const kind of ['bridge', 'profile', 'registry', 'witness']) {
    assert.equal(cases[kind].positive.format, protocol[kind].format);
    assert.equal(cases[kind].positive.version, protocol[kind].version);
  }
  assert.equal(cases.manifest.positive.expected.format, protocol.manifest.format);
  assert.equal(cases.journal.expected.format, protocol.journal.format);
  assert.deepEqual(cases.profile.positive, protocol.profile);
  for (const kind of ['bridge', 'profile', 'registry', 'witness', 'manifest', 'journal'])
    assert.ok(cases[kind].invalid.length > 0, `${kind} needs invalid examples`);
});

test('bridge: complete request is accepted without opening unresolved references', () => {
  const parsed = parseRequest(JSON.stringify(cases.bridge.positive));
  assert.deepEqual(JSON.parse(JSON.stringify(parsed)), cases.bridge.positive);
});
for (const c of cases.bridge.invalid) {
  test(`bridge: ${c.case} fails before profile, secret or provider startup`, async () => {
    assert.throws(() => parseRequest(JSON.stringify(c.value)), errorCode(c.errorCode));
    // If dispatch proceeded to its nonexistent profile, this would be ENVIRONMENT.
    await assert.rejects(dispatch(c.value), errorCode(c.errorCode));
  });
}

test('profile: schema-only positive permits offline use but is not wallet-ready', async (t) => {
  const profile = structuredClone(cases.profile.positive);
  assert.equal(validateProfile({ profile }).networkId, 'preprod');
  assert.throws(() => validateProfile({ profile, requireWallet: true }),
    errorCode('MIDNIGHT-PRODUCT-ENVIRONMENT'));
  const stateDirectory = await directory(t);
  const profilePath = join(stateDirectory, 'profile.json');
  await writeFile(profilePath, JSON.stringify(profile));
  assert.equal((await loadProfile({ stateDirectory, profilePath, env: {} })).name, profile.name);
});
for (const c of cases.profile.invalid) {
  test(`profile: ${c.case} is rejected by production validation`, () => {
    assert.throws(() => validateProfile({ profile: c.value }), errorCode(c.errorCode));
  });
}

test('registry: complete public record round trips and receipt projection omits private/unknown fields', async (t) => {
  const stateDirectory = await directory(t);
  const deployment = structuredClone(cases.registry.positive);
  Object.assign(deployment.receipt, cases.registry.omittedReceiptFields);
  assert.deepEqual(publicReceipt(deployment.receipt), cases.registry.positive.receipt);
  const record = await registerDeployment({ stateDirectory, deployment });
  assert.deepEqual(record, cases.registry.positive);
  assert.deepEqual(await resolveDeployment({ stateDirectory, ...record }), record);
  const files = await readdir(join(stateDirectory, 'deployments'));
  const stored = await readFile(join(stateDirectory, 'deployments', files[0]), 'utf8');
  assert.ok(!stored.includes('PUBLIC-SCHEMA-SENTINEL'));
});
for (const c of cases.registry.invalid) {
  test(`registry: ${c.case} cannot be persisted`, async (t) => {
    const stateDirectory = await directory(t);
    assert.throws(() => publicReceipt(c.value.receipt), errorCode(c.errorCode));
    await assert.rejects(registerDeployment({ stateDirectory, deployment: c.value }), errorCode(c.errorCode));
    await assert.rejects(stat(join(stateDirectory, 'deployments')), { code: 'ENOENT' });
  });
}
test('registry: unsupported version in a persisted record fails on resolution', async (t) => {
  const stateDirectory = await directory(t);
  const c = cases.registry.invalidPersistedRecord;
  await mkdir(join(stateDirectory, 'deployments'));
  await writeFile(join(stateDirectory, 'deployments', `${keyOf(c.value.networkId, c.value.contractAddress)}.json`), JSON.stringify(c.value));
  await assert.rejects(resolveDeployment({ stateDirectory, ...c.value }), errorCode(c.errorCode));
});

test('journal: constructor creates complete v1 record and valid transition survives reload', async (t) => {
  const stateDirectory = await directory(t);
  const op = await createOperation({ stateDirectory, operation: cases.journal.positiveInput });
  for (const [key, value] of Object.entries(cases.journal.expected)) assert.deepEqual(op[key], value);
  for (const key of protocol.journal.required) assert.ok(Object.hasOwn(op, key), key);
  assert.equal(op.reservationIds.length, 3);
  assert.ok(Number.isFinite(Date.parse(op.createdAt)));
  assert.deepEqual(await loadOperation({ stateDirectory, operationId: op.operationId }), op);
  const next = await updateOperation({ stateDirectory, operationId: op.operationId, patch: cases.journal.validTransition });
  assert.equal(next.phase, 'signed');
  assert.deepEqual(await loadOperation({ stateDirectory, operationId: op.operationId }), next);
});
for (const c of cases.journal.invalid) {
  test(`journal: ${c.case} creates no operation or reservation`, async (t) => {
    const stateDirectory = await directory(t);
    await assert.rejects(createOperation({ stateDirectory, operation: c.value }), errorCode(c.errorCode));
    await assert.rejects(stat(join(stateDirectory, 'operations', 'journal.json')), { code: 'ENOENT' });
  });
}
test('journal: invalid phase transition leaves the persisted prepared record unchanged', async (t) => {
  const stateDirectory = await directory(t);
  const op = await createOperation({ stateDirectory, operation: cases.journal.positiveInput });
  const c = cases.journal.invalidTransition;
  await assert.rejects(updateOperation({ stateDirectory, operationId: op.operationId, patch: c.patch }), errorCode(c.errorCode));
  assert.deepEqual(await loadOperation({ stateDirectory, operationId: op.operationId }), op);
});

const publicBytes = (hex) => new Uint8Array(Buffer.from(hex, 'hex'));
const witnessOptions = () => ({
  abi: cases.witness.abi,
  config: cases.witness.positive,
  randomBytes: (length) => {
    const bytes = publicBytes(cases.witness.publicInitialBytesHex);
    assert.equal(length, bytes.length);
    return bytes;
  },
});
test('witness: exact compact name and zero arguments return copied Bytes<32>', async () => {
  const p = await prepareWitnesses(witnessOptions());
  assert.deepEqual(Object.keys(p.witnesses), ['get_local_witness']);
  const [state, value] = p.witnesses.get_local_witness({ privateState: p.initialPrivateState });
  assert.deepEqual(value, publicBytes(cases.witness.publicInitialBytesHex));
  value[0] = 0;
  assert.equal(state.secretKey[0], 7);
  assert.equal(p.initialPrivateState.secretKey[0], 7);
});
for (const c of cases.witness.invalid) {
  test(`witness: ${c.case} fails before initialization or module loading`, async () => {
    let contacts = 0;
    await assert.rejects(prepareWitnesses({
      abi: cases.witness.abi, config: c.value,
      randomBytes: () => { contacts++; throw Error('unexpected initialization'); },
      moduleLoader: () => { contacts++; throw Error('unexpected module'); },
    }), errorCode(c.errorCode));
    assert.equal(contacts, 0);
  });
}
test('witness: declarative mapping rejects nonzero ABI or supplied arguments', async () => {
  await assert.rejects(prepareWitnesses({ ...witnessOptions(), abi: cases.witness.nonzeroArgumentAbi }),
    errorCode('MIDNIGHT-PRODUCT-WITNESS'));
  const p = await prepareWitnesses(witnessOptions());
  assert.throws(() => p.witnesses.get_local_witness({ privateState: p.initialPrivateState }, 1n),
    errorCode('MIDNIGHT-PRODUCT-WITNESS'));
});
test('witness: 31-byte result and malformed tuple fail without mutating caller state', async () => {
  const p = await prepareWitnesses(witnessOptions());
  const bad = cases.witness.invalidResult;
  const state = { secretKey: publicBytes(bad.bytesHex) };
  const before = structuredClone(state);
  assert.throws(() => p.witnesses.get_local_witness({ privateState: state }), errorCode(bad.errorCode));
  assert.deepEqual(state, before);
  const tuple = cases.witness.malformedTuple;
  const q = await prepareWitnesses({
    abi: cases.witness.abi, config: cases.witness.computed,
    moduleLoader: async () => ({ version: 1, read: (ctx) => {
      ctx.privateState.secretKey[0] = 9;
      return structuredClone(tuple.value);
    } }),
  });
  assert.throws(() => q.witnesses.get_local_witness({ privateState: state }), errorCode(tuple.errorCode));
  assert.deepEqual(state, before);
});
test('witness: explicit local module accepts a synchronous two-element tuple', async () => {
  const tuple = cases.witness.validTuple;
  const p = await prepareWitnesses({
    abi: cases.witness.abi, config: cases.witness.computed,
    moduleLoader: async () => ({ version: 1,
      read: () => [structuredClone(tuple.state), publicBytes(tuple.bytesHex)],
    }),
  });
  assert.deepEqual(p.witnesses.get_local_witness({ privateState: {} }),
    [tuple.state, publicBytes(tuple.bytesHex)]);
});

// The manifest example is materialized once through the existing lifecycle.
// Never substitute a JSON shape validator or invented digest for this gate.
test('manifest: actual canonical pure bundle and fully rehashed invalid examples', async (t) => {
  const root = await directory(t);
  const compiler = resolve(process.env.CABOL_TEST_COMPILER ?? '_build/default/src/cabol.exe');
  const fixture = cases.manifest.positive;
  const source = join(root, 'pure.cabol'), bundle = join(root, 'pure bundle');
  const tool = join(root, 'version-only-zkir'), profilePath = join(root, 'profile.json');
  await writeFile(source, fixture.source);
  await writeFile(tool, fixture.versionOnlyTool, { mode: 0o700 });
  const profile = structuredClone(cases.profile.positive);
  profile.zkir.path = tool;
  profile.zkir.sha256 = sha256(await readFile(tool));
  await writeFile(profilePath, JSON.stringify(profile));
  const invoke = (args, expected) => {
    const result = spawnSync(compiler, args, {
      cwd: root, env: { PATH: process.env.PATH ?? '/usr/bin:/bin', HOME: root },
      encoding: 'utf8', timeout: 20000,
    });
    assert.ifError(result.error);
    assert.equal(result.status, expected, `${args[0]}: ${result.stderr}\n${result.stdout}`);
    return JSON.parse(result.stdout);
  };
  const ready = invoke(['compile', source, '-o', bundle, '--profile', profilePath, '--timeout', '10', '--json'], 0);
  assert.equal(ready.compileSucceeded, true);
  assert.equal(ready.artifactReady, true);
  assert.equal(ready.deploymentReady, false);
  assert.equal(ready.proofVerified, 'not-requested');
  invoke(['check', bundle, '--json'], 0);
  const manifestPath = join(bundle, 'manifest.json');
  const original = await readFile(manifestPath, 'utf8');
  const manifest = JSON.parse(original);
  for (const [key, expected] of Object.entries(fixture.expected)) assert.deepEqual(manifest[key], expected);
  for (const key of protocol.manifest.required) assert.ok(Object.hasOwn(manifest, key), key);
  assert.deepEqual(await readdir(join(bundle, 'keys')), []);
  for (const row of manifest.files) {
    const bytes = await readFile(join(bundle, row.path));
    assert.equal(row.sha256, sha256(bytes));
    assert.equal(row.size, bytes.length);
  }
  for (const c of cases.manifest.invalid) {
    await t.test(c.case, async () => {
      const changed = JSON.parse(original);
      const sentinel = join(root, 'package-code-was-executed');
      if (c.mutation === 'version') changed.version = c.value;
      else {
        assert.equal(c.mutation, 'rehash-executor');
        const path = join(bundle, 'contract/index.js');
        const js = await readFile(path, 'utf8') +
          `\nimport {writeFileSync as schemaWrite} from 'node:fs'; schemaWrite(${JSON.stringify(sentinel)}, 'unexpected');\n`;
        await writeFile(path, js);
        const infoPath = join(bundle, 'compiler/contract-info.json');
        const info = JSON.parse(await readFile(infoPath, 'utf8'));
        info.entrypointDigestSha256 = sha256(js);
        await writeFile(infoPath, JSON.stringify(info) + '\n');
        // Rebind both changed files and the manifest itself. The production
        // check must still reject noncanonical executor code without importing it.
        for (const row of changed.files) {
          const bytes = await readFile(join(bundle, row.path));
          row.sha256 = sha256(bytes);
          row.size = bytes.length;
        }
      }
      await writeFile(manifestPath, JSON.stringify(changed) + '\n');
      invoke(['check', bundle, '--json'], c.exitCode);
      await assert.rejects(stat(sentinel), { code: 'ENOENT' });
      await writeFile(manifestPath, original);
    });
  }
});
