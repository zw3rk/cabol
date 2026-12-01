import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash, randomUUID } from 'node:crypto';
import { chmod, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { RuntimeError, validateProfile } from '../../../runtime/midnight/config.mjs';
import { NATIVE_VERIFIER_REVISION, verifyNativeTransaction } from '../../../runtime/midnight/native-verification.mjs';

const version = { format: 'cabol-midnight-native-verification', version: 1,
  sourceRevision: NATIVE_VERIFIER_REVISION, status: 'identity', ledgerVersion: '8.0.3', proofVerifying: true };
const hash = (bytes) => createHash('sha256').update(bytes).digest('hex');

async function fixture(mode = 'verified') {
  const root = await mkdtemp(join(tmpdir(), 'native-verifier-test-'));
  const marker = join(root, `marker-${randomUUID()}`);
  const source = `#!/usr/bin/env node\nimport fs from 'node:fs'; import path from 'node:path';\n` +
    `const args=process.argv.slice(2);\n` +
    `if(args.length===1&&args[0]==='--version'){process.stdout.write(${JSON.stringify(JSON.stringify(version))}+'\\n');process.exit(0);}\n` +
    `fs.writeFileSync(${JSON.stringify(marker)}, path.dirname(args[0]));\n` +
    `if((fs.statSync(args[0]).mode&0o777)!==0o600||(fs.statSync(args[1]).mode&0o777)!==0o600||` +
    `(fs.statSync(path.dirname(args[0])).mode&0o777)!==0o700||` +
    `fs.readFileSync(args[0]).toString()!=='ledger-state'||fs.readFileSync(args[1]).toString()!=='bound-tx'||args[2]!=='123')process.exit(2);\n` +
    (mode === 'invalid-proof'
      ? `process.stdout.write(JSON.stringify({format:${JSON.stringify(version.format)},version:1,sourceRevision:${JSON.stringify(NATIVE_VERIFIER_REVISION)},status:'rejected',reason:'invalid-proof'}));process.exit(1);\n`
      : mode === 'setup-error'
        ? `process.stdout.write(JSON.stringify({format:${JSON.stringify(version.format)},version:1,sourceRevision:${JSON.stringify(NATIVE_VERIFIER_REVISION)},status:'error',reason:'state-deserialization'}));process.exit(2);\n`
        : `process.stdout.write(JSON.stringify({format:${JSON.stringify(version.format)},version:1,sourceRevision:${JSON.stringify(NATIVE_VERIFIER_REVISION)},status:'verified',contractProofsVerified:1}));process.exit(0);\n`);
  const executable = join(root, 'verifier.mjs');
  await writeFile(executable, source, { mode: 0o700 }); await chmod(executable, 0o700);
  const bytes = await readFile(executable);
  const profile = { nativeVerifier: { path: executable, sha256: hash(bytes),
    sourceRevision: NATIVE_VERIFIER_REVISION } };
  const transaction = { eraseSignatures: () => ({ bind: () => ({ serialize: () => Buffer.from('bound-tx') }) }) };
  const state = { serialize: () => Buffer.from('ledger-state') };
  return { root, marker, executable, profile, transaction, state };
}

test('native verifier requires an explicit pin and refuses a changed binary', async (t) => {
  await assert.rejects(verifyNativeTransaction({ profile: {}, transaction: {}, state: {}, timestampSeconds: 1 }),
    (error) => error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-ENVIRONMENT');
  const f = await fixture(); t.after(() => rm(f.root, { recursive: true, force: true }));
  f.profile.nativeVerifier.sha256 = '0'.repeat(64);
  await assert.rejects(verifyNativeTransaction({ profile: f.profile, transaction: f.transaction,
    state: f.state, timestampSeconds: 1 }),
    (error) => error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-ENVIRONMENT');
  await assert.rejects(readFile(f.marker));
});

test('profile schema accepts the optional native verifier pin only in the exact source shape', async () => {
  const profile = JSON.parse(await readFile(new URL('../fixtures/profile-preprod-v1.json', import.meta.url), 'utf8'));
  assert.equal(validateProfile({ profile }).networkId, 'preprod');
  profile.nativeVerifier = { path: '/nix/store/native-verifier/bin/cabol-midnight-native-verifier',
    sha256: 'a'.repeat(64), sourceRevision: NATIVE_VERIFIER_REVISION };
  assert.equal(validateProfile({ profile }).nativeVerifier.sourceRevision, NATIVE_VERIFIER_REVISION);
  profile.nativeVerifier.sourceRevision = 'unlocked';
  assert.throws(() => validateProfile({ profile }),
    (error) => error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-ENVIRONMENT');
});

test('only the official invalid-proof result becomes a product rejection', async (t) => {
  const invalid = await fixture('invalid-proof'); t.after(() => rm(invalid.root, { recursive: true, force: true }));
  await assert.rejects(verifyNativeTransaction({ profile: invalid.profile, transaction: invalid.transaction,
    state: invalid.state, timestampSeconds: 123 }),
    (error) => error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-REJECT');
  const setup = await fixture('setup-error'); t.after(() => rm(setup.root, { recursive: true, force: true }));
  await assert.rejects(verifyNativeTransaction({ profile: setup.profile, transaction: setup.transaction,
    state: setup.state, timestampSeconds: 123 }),
    (error) => error instanceof RuntimeError && error.code === 'MIDNIGHT-PRODUCT-ENVIRONMENT');
});

test('verified result uses bound SDK bytes, private input modes, and removes temporary payloads', async (t) => {
  const f = await fixture(); t.after(() => rm(f.root, { recursive: true, force: true }));
  const identity = await verifyNativeTransaction({ profile: f.profile, transaction: f.transaction,
    state: f.state, timestampSeconds: 123 });
  assert.equal(identity.verifiedContractCalls, 1);
  assert.equal(identity.sourceRevision, NATIVE_VERIFIER_REVISION);
  const privateDir = (await readFile(f.marker, 'utf8')).trim();
  await assert.rejects(import('node:fs/promises').then(({ stat }) => stat(privateDir)), { code: 'ENOENT' });
});
