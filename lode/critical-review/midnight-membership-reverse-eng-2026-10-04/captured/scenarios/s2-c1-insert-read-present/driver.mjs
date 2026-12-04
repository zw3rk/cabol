// s2-c1-insert-read-present: C1 insert(k,42); read(k) -> 42.
// Bodies: c1read.* (read), c1insert.* (from the insert gather itself),
// c1read-lie.* (popeq claims 43 AND output claims 43; state holds 42).
// Replay controls (captured verbatim in replay-controls.log):
//   read transcript vs correct state        -> replay OK
//   read transcript vs wrong-value k=43     -> must THROW (mismatch)
//   read transcript vs absent-key state     -> must THROW
import * as fs from 'node:fs';
import * as path from 'node:path';
import { Contract as C1 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C1-map-rw/out/contract/index.js';
import { OUT_DIRS, key, initialCharged, chargedAfter, mkctx, dumpOps, writeBodies, tryReplay, liePopeq, lieOutput, writeJson } from '../lib.mjs';

const dir = path.dirname(new URL(import.meta.url).pathname);
console.log('== s2-c1-insert-read-present: C1 insert(k=0xab*32, 42); read(k) ==');

const contract = new C1({});
const k = key(0xab);
const charged0 = initialCharged(C1);
console.log('initial state:', charged0.toString(true));

const ins = contract.circuits.insert(mkctx(charged0), k, 42n);
const charged42 = chargedAfter(ins);
console.log('after insert(k,42):', charged42.toString(true));

const rd = contract.circuits.read(mkctx(charged42), k);
console.log('read result:', rd.result, '(expect 42n)');
if (rd.result !== 42n) throw new Error(`s2 FAIL: read returned ${rd.result}, expected 42n`);

writeJson(path.join(dir, 'transcript.json'), {
  insert: dumpOps(ins.proofData.publicTranscript),
  read: dumpOps(rd.proofData.publicTranscript),
});

console.log('-- bodies: c1insert (from the insert gather itself) --');
const insertBodies = writeBodies({ dir, base: 'c1insert', circuitName: 'insert', proofData: ins.proofData, outDir: OUT_DIRS.C1 });
console.log('c1insert:', JSON.stringify({ ...insertBodies, ops: `${insertBodies.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

console.log('-- bodies: c1read (honest) --');
const honest = writeBodies({ dir, base: 'c1read', circuitName: 'read', proofData: rd.proofData, outDir: OUT_DIRS.C1 });
console.log('c1read:', JSON.stringify({ ...honest, ops: `${honest.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

console.log('-- bodies: c1read-lie (popeq=43 AND output=43; state holds 42) --');
const lie = writeBodies({
  dir, base: 'c1read-lie', circuitName: 'read', proofData: rd.proofData, outDir: OUT_DIRS.C1,
  doctorOps: liePopeq(43n), doctorOutput: lieOutput(43n),
});
console.log('c1read-lie:', JSON.stringify({ ...lie, ops: `${lie.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

writeJson(path.join(dir, 'input-output.json'), {
  insert: { input: insertBodies.input, output: insertBodies.output, key_location: 'insert' },
  read: { input: honest.input, output: honest.output, key_location: 'read' },
  'read-lie': { input: lie.input, output: lie.output, key_location: 'read', note: 'doctored: popeq AND output claim 43; state holds 42' },
});

// ---- replay controls ----
console.log('-- replay controls (read(k)->42 transcript) --');
const wrong = contract.circuits.insert(mkctx(charged0), k, 43n);
const charged43 = chargedAfter(wrong);
const chargedEmpty = initialCharged(C1);
const lines = [
  tryReplay('replay-vs-correct-state(k=42)', charged42, rd),
  tryReplay('replay-vs-wrong-value-state(k=43)', charged43, rd),
  tryReplay('replay-vs-absent-key-state(empty map)', chargedEmpty, rd),
];
fs.writeFileSync(path.join(dir, 'replay-controls.log'), lines.join('\n') + '\n');
console.log('s2 OK');
