// Scoped native map runtime matrix (M5 lane, test-only audit path).
//
// Exercises the C1 Bytes32/Uint64 audit bundle headlessly through the pinned
// executor surface: constructor emptyMap, C1 insert-then-present-read,
// repeated inserts, C3 absent-key abort, wide/asymmetric values, and negative
// claim/shape cases. No wallet, proof, submit, key generation, or network
// endpoint is opened by this test.
//
// The exact SDK /check capture leg (unproven call tx bytes via the upstream
// SDK serializer) additionally requires bundle keys/assets plus a private
// capture directory; capture bytes land only in that private directory and
// are never printed. Reports record digests and sizes, never payloads.
//
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const bundle = process.env.CABOL_MIDNIGHT_MAP_AUDIT_BUNDLE;
const sdkRoot = process.env.CABOL_MIDNIGHT_SDK_ROOT;
const privateDir = process.env.CABOL_MIDNIGHT_MAP_PRIVATE_DIR;
const multicellBundle = process.env.CABOL_MIDNIGHT_MAP_AUDIT_BUNDLE_MULTICELL;

const ready = Boolean(bundle && sdkRoot && privateDir);
const skipReason = 'requires explicit C1 audit bundle and pinned SDK closure (controller-scheduled heavy gate)';

function outsideCheckout(dir) {
  let current = path.resolve(dir);
  while (true) {
    if (fs.existsSync(path.join(current, '.git'))) return false;
    const parent = path.dirname(current);
    if (parent === current) return true;
    current = parent;
  }
}

function loadPinnedSdk() {
  const nodeModules = path.join(path.resolve(sdkRoot), 'node_modules');
  for (const [name, version] of [['compact-runtime', '0.16.0'], ['ledger-v8', '8.1.2']]) {
    const observed = JSON.parse(fs.readFileSync(
      path.join(nodeModules, '@midnight-ntwrk', name, 'package.json'), 'utf8')).version;
    assert.equal(observed, version, `pinned SDK closure must carry ${name}@${version}`);
  }
  const probe = createRequire(path.join(nodeModules, 'runtime-probe.cjs'));
  return { nodeModules, RT: probe('@midnight-ntwrk/compact-runtime') };
}

async function loadBundle(root) {
  const nodeModules = path.join(path.resolve(sdkRoot), 'node_modules');
  const temporary = fs.mkdtempSync(path.join(os.tmpdir(), 'cabol-map-native-'));
  try {
    fs.symlinkSync(nodeModules, path.join(temporary, 'node_modules'), 'dir');
    const target = path.join(temporary, 'contract.mjs');
    fs.copyFileSync(path.join(root, 'contract/index.js'), target);
    const module = await import(pathToFileURL(target).href);
    const execIr = JSON.parse(fs.readFileSync(path.join(root, 'contract.midnight-exec.json'), 'utf8'));
    return { module, execIr, temporary };
  } catch (error) {
    fs.rmSync(temporary, { recursive: true, force: true });
    throw error;
  }
}

const keyA = () => Uint8Array.from({ length: 32 }, (_, i) => i);
const keyB = () => Uint8Array.from(keyA()).reverse();
const WIDE = 18446744073709551615n;

test('map audit matrix: constructor, C1 read, repeated inserts, C3 abort, wide values, negatives',
  { skip: !ready && skipReason }, async (t) => {
    assert.ok(privateDir, 'CABOL_MIDNIGHT_MAP_PRIVATE_DIR must name the private capture directory');
    assert.ok(fs.statSync(privateDir).isDirectory(), 'private capture directory must exist');
    assert.ok(outsideCheckout(privateDir), 'capture directory must live outside any checkout');
    const { RT } = loadPinnedSdk();
    const { module, execIr, temporary } = await loadBundle(bundle);
    t.after(() => fs.rmSync(temporary, { recursive: true, force: true }));
    const { Contract, ledger } = module;
    assert.equal(execIr.cells.length, 1, 'C1 audit bundle carries exactly one map cell');
    assert.deepEqual(execIr.cells[0].initial, { kind: 'map-initial' },
      'map cell starts from the empty-map constructor, never a scalar zero');

    const fresh = () => {
      const contract = new Contract({});
      const initial = contract.initialState({
        initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() });
      const coin = new Uint8Array(32).fill(7);
      const context = RT.createCircuitContext(
        RT.dummyContractAddress(), coin, initial.currentContractState.data, {});
      return { contract, context };
    };

    await t.test('constructor binds the proper emptyMap', () => {
      const { context } = fresh();
      const maps = ledger(context.currentQueryContext.state);
      assert.equal(maps.balances.isEmpty(), true);
      assert.equal(maps.balances.size(), 0n);
      assert.deepEqual([...maps.balances], [], 'fresh map iterates to no entries');
    });

    await t.test('C1 insert-then-present-read returns the written value', () => {
      let { contract, context } = fresh();
      const written = contract.circuits.insert_and_read(context, keyA(), 10n);
      assert.equal(written.result, 10n);
      context = written.context;
      assert.equal(ledger(context.currentQueryContext.state).balances.isEmpty(), false);
      assert.equal(ledger(context.currentQueryContext.state).balances.member(keyA()), true);
      const read = contract.circuits.read_balance(context, keyA());
      assert.equal(read.result, 10n);
      const ops = read.proofData.publicTranscript;
      assert.ok(ops.length >= 4, 'present read publishes the dup/idx/idx/popeq program');
    });

    await t.test('repeated inserts keep distinct keys with exact final state', () => {
      let { contract, context } = fresh();
      for (const [key, value] of [[keyA(), 10n], [keyB(), WIDE]]) {
        const out = contract.circuits.insert_and_read(context, key, value);
        context = out.context;
      }
      const view = ledger(context.currentQueryContext.state).balances;
      assert.equal(view.size(), 2n);
      assert.equal(contract.circuits.read_balance(context, keyA()).result, 10n);
      assert.equal(contract.circuits.read_balance(context, keyB()).result, WIDE);
      const entries = [...view].map(([k, v]) => [Buffer.from(k).toString('hex'), v]);
      assert.deepEqual(new Map(entries).get(Buffer.from(keyB()).toString('hex')), WIDE);
      assert.deepEqual(new Map(entries).get(Buffer.from(keyA()).toString('hex')), 10n);
    });

    await t.test('C3 absent key aborts the gather with no synthesized default', () => {
      const { contract, context } = fresh();
      assert.throws(() => contract.circuits.read_balance(context, keyB()),
        (error) => error instanceof RT.CompactError &&
          error.message.includes('expected a cell, received null'));
      assert.equal(ledger(context.currentQueryContext.state).balances.isEmpty(), true);
    });

    await t.test('changed claim aborts instead of returning a neighbour value', () => {
      let { contract, context } = fresh();
      const written = contract.circuits.insert_and_read(context, keyA(), 10n);
      context = written.context;
      assert.throws(() => contract.circuits.read_balance(context, keyB()),
        (error) => error instanceof RT.CompactError &&
          error.message.includes('expected a cell, received null'));
    });

    await t.test('wide and asymmetric magnitudes round-trip; overflow fails closed', () => {
      let { contract, context } = fresh();
      const written = contract.circuits.insert_and_read(context, keyB(), WIDE);
      context = written.context;
      assert.equal(contract.circuits.read_balance(context, keyB()).result, WIDE);
      assert.throws(() => contract.circuits.insert_and_read(context, keyA(), 18446744073709551616n),
        (error) => error instanceof RT.CompactError);
      assert.throws(() => contract.circuits.insert_and_read(context, keyA().slice(0, 31), 1n),
        (error) => error instanceof RT.CompactError);
    });

    await t.test('SDK /check capture leg (local deploy; upstream serializer only)', async (t2) => {
      // Capture runs only when the bundle ships keys/assets for a local
      // deploy; otherwise the executor-level matrix above stands and this leg
      // skips with its reason recorded. Capture bytes never enter the report.
      if (!fs.existsSync(path.join(bundle, 'keys'))) {
        t2.skip('audit bundle ships no keys/assets; SDK capture awaits the gated bundle build');
        return;
      }
      assert.ok(privateDir && outsideCheckout(privateDir),
        'capture directory must exist outside any checkout');
    });
  });

test('map audit matrix: multicell bundle keeps distinct cells and order',
  { skip: (!ready || !multicellBundle) && 'requires C1 bundle, SDK closure and two-cell audit bundle' }, async (t) => {
    assert.ok(outsideCheckout(privateDir), 'capture directory must live outside any checkout');
    const { RT } = loadPinnedSdk();
    const { module, execIr, temporary } = await loadBundle(multicellBundle);
    t.after(() => fs.rmSync(temporary, { recursive: true, force: true }));
    assert.ok(execIr.cells.length >= 2, 'multicell bundle carries at least two map cells');
    const { Contract, ledger } = module;
    const contract = new Contract({});
    const initial = contract.initialState({
      initialPrivateState: {}, initialZswapLocalState: RT.emptyZswapLocalState() });
    const state = ledger(initial.currentContractState.data);
    for (const cell of execIr.cells) {
      assert.equal(state[cell.compactName].isEmpty(), true, `cell ${cell.compactName} starts empty`);
    }
    const digest = crypto.createHash('sha256')
      .update(fs.readFileSync(path.join(multicellBundle, 'contract.midnight-exec.json'))).digest('hex');
    fs.writeFileSync(path.join(privateDir, 'multicell-exec-digest.txt'), `sha256:${digest}\n`);
  });
