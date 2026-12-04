// s1-c0-write-read: C0 scalar control — write(k-free, 7); read -> 7.
// Bodies: c0read.* (honest read). Lie: popeq claims 8 AND output claims 8
// (fully-consistent lie, doctor2 style) while state holds 7 -> c0read-lie.*.
import * as path from 'node:path';
import { Contract as C0 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C0-scalar-control/out/contract/index.js';
import { OUT_DIRS, initialCharged, chargedAfter, mkctx, dumpOps, writeBodies, liePopeq, lieOutput, writeJson } from '../lib.mjs';

const dir = path.dirname(new URL(import.meta.url).pathname);
console.log('== s1-c0-write-read: C0 write(7); read() ==');

const contract = new C0({});
const charged0 = initialCharged(C0);
console.log('initial state:', charged0.toString(true));

const w = contract.circuits.write(mkctx(charged0), 7n);
const charged7 = chargedAfter(w);
console.log('after write(7):', charged7.toString(true));

const rd = contract.circuits.read(mkctx(charged7));
console.log('read result:', rd.result, '(expect 7n)');
if (rd.result !== 7n) throw new Error(`s1 FAIL: read returned ${rd.result}, expected 7n`);

writeJson(path.join(dir, 'transcript.json'), {
  write: dumpOps(w.proofData.publicTranscript),
  read: dumpOps(rd.proofData.publicTranscript),
});

console.log('-- bodies: c0read (honest) --');
const honest = writeBodies({ dir, base: 'c0read', circuitName: 'read', proofData: rd.proofData, outDir: OUT_DIRS.C0 });
console.log('c0read:', JSON.stringify({ ...honest, ops: `${honest.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

console.log('-- bodies: c0read-lie (popeq=8 AND output=8; state holds 7) --');
const lie = writeBodies({
  dir, base: 'c0read-lie', circuitName: 'read', proofData: rd.proofData, outDir: OUT_DIRS.C0,
  doctorOps: liePopeq(8n), doctorOutput: lieOutput(8n),
});
console.log('c0read-lie:', JSON.stringify({ ...lie, ops: `${lie.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

writeJson(path.join(dir, 'input-output.json'), {
  write: { input: dumpOps([w.proofData.input])[0], output: dumpOps([w.proofData.output])[0], key_location: 'write' },
  read: { input: honest.input, output: honest.output, key_location: 'read' },
  'read-lie': { input: lie.input, output: lie.output, key_location: 'read', note: 'doctored: popeq AND output claim 8; state holds 7' },
});
console.log('s1 OK');
