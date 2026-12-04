// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { createHash } from 'node:crypto';
import { chmod, mkdtemp, readFile, rm, stat, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { basename, isAbsolute, join, resolve } from 'node:path';
import { spawn } from 'node:child_process';
import { RuntimeError } from './config.mjs';

export const NATIVE_VERIFIER_REVISION = '615be91b079ed8df4026c1fd75352ea6d49de1a4';
const FORMAT = 'cabol-midnight-native-verification';
const MAX_JSON = 64 * 1024;

function environmentFailure() { throw new RuntimeError('ENVIRONMENT'); }
function digest(bytes) { return createHash('sha256').update(bytes).digest('hex'); }

function run(executable, args, { timeoutMs, maxOutput = MAX_JSON }) {
  return new Promise((resolveResult, reject) => {
    const child = spawn(executable, args, { cwd: tmpdir(), windowsHide: true,
      env: { PATH: process.env.PATH ?? '', LANG: 'C' }, stdio: ['ignore', 'pipe', 'ignore'] });
    const chunks = [];
    let size = 0, settled = false, failure;
    const finish = (error, result) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      if (error) reject(error); else resolveResult(result);
    };
    child.stdout.on('data', (chunk) => {
      size += chunk.length;
      if (size > maxOutput) {
        failure = new Error('native verifier output limit');
        child.kill('SIGKILL');
      } else chunks.push(chunk);
    });
    child.once('error', (error) => finish(error));
    child.once('close', (code, signal) => failure
      ? finish(failure)
      : finish(null, { code, signal, stdout: Buffer.concat(chunks).toString('utf8') }));
    const timer = setTimeout(() => {
      failure = new Error('native verifier timeout');
      child.kill('SIGKILL');
    }, timeoutMs);
    timer.unref?.();
  });
}

async function identify(profile, deadlineEpochMs) {
  const pin = profile?.nativeVerifier;
  if (!pin || typeof pin.path !== 'string' || !isAbsolute(pin.path) ||
      typeof pin.sha256 !== 'string' || !/^[0-9a-f]{64}$/.test(pin.sha256) ||
      pin.sourceRevision !== NATIVE_VERIFIER_REVISION) environmentFailure();
  try {
    const realpath = resolve(pin.path);
    const info = await stat(realpath);
    if (!info.isFile() || !(info.mode & 0o111)) environmentFailure();
    const bytes = await readFile(realpath);
    const sha256 = digest(bytes);
    if (sha256 !== pin.sha256) environmentFailure();
    const remaining = deadlineEpochMs - Date.now();
    if (!Number.isSafeInteger(deadlineEpochMs) || remaining <= 0) environmentFailure();
    const versionRun = await run(realpath, ['--version'], { timeoutMs: Math.min(5000, remaining) });
    if (versionRun.code !== 0 || versionRun.signal) environmentFailure();
    const version = JSON.parse(versionRun.stdout);
    if (version?.format !== FORMAT || version.version !== 1 ||
        version.status !== 'identity' || version.sourceRevision !== NATIVE_VERIFIER_REVISION ||
        version.ledgerVersion !== '8.0.3' || version.proofVerifying !== true) environmentFailure();
    return { path: realpath, basename: basename(realpath), sha256,
      sourceRevision: version.sourceRevision, ledgerVersion: version.ledgerVersion,
      proofVerifying: version.proofVerifying };
  } catch (error) {
    if (error instanceof RuntimeError) throw error;
    environmentFailure();
  }
}

/** Run the official feature-enabled verifier against exact SDK serialization.
 * No public inputs are accepted: the verifier derives them from tx and state. */
export async function verifyNativeTransaction({ profile, transaction, state, timestampSeconds,
  deadlineEpochMs = Date.now() + 30000 }) {
  const identity = await identify(profile, deadlineEpochMs);
  if (!transaction || typeof transaction.eraseSignatures !== 'function' ||
      typeof state?.serialize !== 'function' || !Number.isSafeInteger(timestampSeconds) || timestampSeconds < 0)
    environmentFailure();
  let directory;
  try {
    directory = await mkdtemp(join(tmpdir(), 'cabol-midnight-native-verify-'));
    await chmod(directory, 0o700);
    const statePath = join(directory, 'state.bin'), transactionPath = join(directory, 'transaction.bin');
    const bound = transaction.eraseSignatures().bind();
    if (typeof bound?.serialize !== 'function') environmentFailure();
    const stateBytes = Buffer.from(state.serialize()), transactionBytes = Buffer.from(bound.serialize());
    if (stateBytes.length > 128 * 1024 * 1024 || transactionBytes.length > 64 * 1024 * 1024)
      environmentFailure();
    await writeFile(statePath, stateBytes, { flag: 'wx', mode: 0o600 });
    await writeFile(transactionPath, transactionBytes, { flag: 'wx', mode: 0o600 });
    const remaining = deadlineEpochMs - Date.now();
    if (remaining <= 0) environmentFailure();
    const checked = await run(identity.path, [statePath, transactionPath, String(timestampSeconds)],
      { timeoutMs: Math.min(remaining, 30000) });
    let result;
    try { result = JSON.parse(checked.stdout); } catch { environmentFailure(); }
    if (result?.format !== FORMAT || result.version !== 1 ||
        result.sourceRevision !== identity.sourceRevision) environmentFailure();
    if (checked.code === 1 && result.status === 'rejected' && result.reason === 'invalid-proof')
      throw new RuntimeError('REJECT');
    if (checked.code !== 0 || checked.signal || result.status !== 'verified' ||
        !Number.isSafeInteger(result.contractProofsVerified) || result.contractProofsVerified < 1)
      environmentFailure();
    return { ...identity, verifiedContractCalls: result.contractProofsVerified };
  } catch (error) {
    if (error instanceof RuntimeError) throw error;
    environmentFailure();
  } finally {
    if (directory) {
      try { await rm(directory, { recursive: true, force: true }); }
      catch { environmentFailure(); }
    }
  }
}
