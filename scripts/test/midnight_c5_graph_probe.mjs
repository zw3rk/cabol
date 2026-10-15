#!/usr/bin/env node
// Mutation probe over an authentic modern C5 ABI/exec product artifact.
// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { readFileSync } from 'node:fs';
import { deriveMapCapability, MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID } from '../../runtime/midnight/map-capability.mjs';

const [abiPath, execPath] = process.argv.slice(2);
if (!abiPath || !execPath || process.argv.length !== 4) {
  process.stderr.write('usage: midnight_c5_graph_probe.mjs ABI.json EXEC.json\n');
  process.exit(2);
}
const abi = JSON.parse(readFileSync(abiPath, 'utf8'));
const exec = JSON.parse(readFileSync(execPath, 'utf8'));
const derive = (value) => deriveMapCapability({ abi, exec: value });
const capability = derive(exec);
if (capability.id !== MAP_CROSS_CELL_TRANSFER_CAPABILITY_ID ||
    JSON.stringify(capability.cells) !== '[0,1]' ||
    capability.circuits.filter((row) => row.queryShape === 'cross-cell-transfer-present-read').length !== 1) {
  throw new Error('Authentic C5 artifact did not derive the exact two-cell transfer');
}
const transferName = capability.circuits.find((row) =>
  row.queryShape === 'cross-cell-transfer-present-read').compactName;
const transferIndex = exec.circuits.findIndex((circuit) => circuit.compactName === transferName);
const body = exec.circuits[transferIndex].body;
const reads = body.flatMap((step, index) => step.step === 'query-map-read' ? [index] : []);
const writes = body.flatMap((step, index) => step.step === 'query-map-insert' ? [index] : []);
const arithmetic = body.flatMap((step, index) => step.step === 'eval' &&
  step.expr?.kind === 'binary-op' && ['add', 'subtract', '+', '-'].includes(
    step.expr.operatorKind ?? step.expr.operator) ? [index] : []);
const result = body.findIndex((step) => step.step === 'return');
if (reads.length !== 3 || writes.length !== 2 || arithmetic.length !== 2 ||
    result !== body.length - 1) throw new Error('Authentic C5 graph is incomplete');
const probes = [
  ['second-read-from-source-cell', (c) => { c.body[reads[1]].cell = 0; }],
  ['source-write-to-target-cell', (c) => { c.body[writes[0]].cell = 1; }],
  ['source-write-amount-only', (c) => { c.body[writes[0]].valueWire = c.publicInputs[1].wire; }],
  ['target-write-source-key', (c) => { c.body[writes[1]].keyWire = c.body[reads[0]].into; }],
  ['target-write-subtract', (c) => {
    c.body[writes[1]].mapWrite.operation = 'subtract';
    c.body[writes[1]].mapWrite.sourceOperation = 'subtract';
    c.body[writes[1]].mapWrite.readModifyOperator = '-';
  }],
  ['return-source-old', (c) => { c.body[result].wire = c.body[reads[0]].into; }],
  ['post-read-before-write', (c) => {
    [c.body[reads[2]], c.body[writes[1]]] = [c.body[writes[1]], c.body[reads[2]]];
  }],
  ['target-arithmetic-after-write', (c) => {
    [c.body[arithmetic[1]], c.body[writes[0]]] = [c.body[writes[0]], c.body[arithmetic[1]]];
  }],
  ['stale-transcript', (c) => { c.transcriptOrder.at(-1).stepIndex = 'body[0]'; }],
];
for (const [name, mutate] of probes) {
  const candidate = structuredClone(exec);
  mutate(candidate.circuits[transferIndex]);
  let rejected = false;
  try { derive(candidate); } catch { rejected = true; }
  if (!rejected) throw new Error(`C5 mutation was admitted: ${name}`);
}
process.stdout.write(JSON.stringify({ format: 'cabol-midnight-c5-graph-probe',
  capabilityId: capability.id, cells: capability.cells, authenticGraphAccepted: true,
  mutationsRejected: probes.map(([name]) => name) }) + '\n');
