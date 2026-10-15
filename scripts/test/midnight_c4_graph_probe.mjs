#!/usr/bin/env node
// Probe the production C4 capability classifier against an authentic compiled
// ABI/exec pair. Mutations must fail without changing the frozen C1–C3 rules.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFileSync } from 'node:fs';
import { deriveMapCapability, MAP_TRANSFER_CAPABILITY_ID } from '../../runtime/midnight/map-capability.mjs';

const [abiPath, execPath] = process.argv.slice(2);
if (!abiPath || !execPath || process.argv.length !== 4) {
  process.stderr.write('usage: midnight_c4_graph_probe.mjs ABI.json EXEC.json\n');
  process.exit(2);
}
const abi = JSON.parse(readFileSync(abiPath, 'utf8'));
const exec = JSON.parse(readFileSync(execPath, 'utf8'));
const clone = (value) => structuredClone(value);
const classify = (candidate) => deriveMapCapability({ abi, exec: candidate });
const capability = classify(exec);
if (capability.id !== MAP_TRANSFER_CAPABILITY_ID ||
    capability.circuits.filter((row) => row.queryShape === 'transfer-present-read').length !== 1) {
  throw new Error('Authentic C4 artifact did not derive exactly one transfer circuit');
}
const transferIndex = exec.circuits.findIndex((circuit) =>
  circuit.compactName === capability.circuits.find((row) => row.queryShape === 'transfer-present-read').compactName);
const body = exec.circuits[transferIndex].body;
const indexes = {
  guard: body.findIndex((step) => step.step === 'if'),
  reads: body.flatMap((step, index) => step.step === 'query-map-read' ? [index] : []),
  inserts: body.flatMap((step, index) => step.step === 'query-map-insert' ? [index] : []),
  arithmetic: body.flatMap((step, index) => step.step === 'eval' &&
    step.expr?.kind === 'binary-op' && ['add', 'subtract', '+', '-'].includes(
      step.expr.operatorKind ?? step.expr.operator) ? [index] : []),
  result: body.findIndex((step) => step.step === 'return'),
};
if (indexes.guard < 0 || indexes.reads.length !== 3 || indexes.inserts.length !== 2 ||
    indexes.arithmetic.length !== 2 || indexes.result !== body.length - 1) {
  throw new Error('Authentic C4 graph is missing required steps');
}
const probes = [
  ['remove-equal-key-guard', (c) => { c.body[indexes.guard].then = []; }],
  ['source-insert-target-key', (c) => {
    c.body[indexes.inserts[0]].keyWire = c.body[indexes.inserts[1]].keyWire;
  }],
  ['source-insert-amount', (c) => {
    c.body[indexes.inserts[0]].valueWire = c.publicInputs[2].wire;
  }],
  ['return-old-target', (c) => { c.body[indexes.result].wire = c.body[indexes.reads[1]].into; }],
  ['add-instead-of-subtract', (c) => {
    const step = c.body[indexes.arithmetic.find((index) =>
      ['subtract', '-'].includes(c.body[index].expr.operatorKind ?? c.body[index].expr.operator))];
    step.expr.operatorKind = 'add'; step.expr.operator = '+';
  }],
  ['target-read-before-write', (c) => {
    [c.body[indexes.reads[2]], c.body[indexes.inserts[1]]] =
      [c.body[indexes.inserts[1]], c.body[indexes.reads[2]]];
  }],
  ['wrong-target-cell', (c) => { c.body[indexes.inserts[1]].cell = 1; }],
  ['stale-transcript', (c) => { c.transcriptOrder.at(-1).stepIndex = 'body[0]'; }],
];
for (const [name, mutate] of probes) {
  const candidate = clone(exec);
  mutate(candidate.circuits[transferIndex]);
  let rejected = false;
  try { classify(candidate); } catch { rejected = true; }
  if (!rejected) throw new Error(`C4 graph mutation was admitted: ${name}`);
}
process.stdout.write(JSON.stringify({ format: 'cabol-midnight-c4-graph-probe',
  capabilityId: capability.id, queryShape: 'transfer-present-read',
  authenticGraphAccepted: true, mutationsRejected: probes.map(([name]) => name) }) + '\n');
