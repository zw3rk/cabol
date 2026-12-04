// s6-c3-read-absent-other-seeded: C3 seed(kOther=0x0d*32, 1); read_absent(k3=0x33*32).
// ASKED: read_absent returns "still default" -> bodies c3read2.*.
// OBSERVED (2026-10-04): the seed completes (transcript recorded below), but read_absent(k3)
// on the non-empty map ABORTS with `CompactError: Error: expected a cell, received null` —
// the absent-key read never returns a default. c3read2 bodies are NOT buildable by the
// mandated prototype path (no completed read_absent gather exists).
import * as path from 'node:path';
import { Contract as C3 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/contract/index.js';
import { key, initialCharged, chargedAfter, mkctx, dumpOps, writeJson } from '../lib.mjs';

const dir = path.dirname(new URL(import.meta.url).pathname);
console.log('== s6-c3-read-absent-other-seeded: C3 seed(kOther=0x0d*32, 1); read_absent(k3=0x33*32) ==');
const contract = new C3({});
const k3 = key(0x33);
const kOther = key(0x0d);
const charged0 = initialCharged(C3);
console.log('initial state:', charged0.toString(true));

const seed = contract.circuits.seed(mkctx(charged0), kOther);
const chargedO = chargedAfter(seed);
console.log('after seed(kOther):', chargedO.toString(true), '(seed circuit completed: value=1)');

console.log('calling read_absent(k3) on the non-empty map — the ask expects "still default"; observing what actually happens:');
try {
  const rd = contract.circuits.read_absent(mkctx(chargedO), k3);
  console.log('UNEXPECTED SUCCESS:', rd.result);
  process.exit(2);
} catch (e) {
  console.log('GATHER ABORTED VERBATIM:');
  console.log(String(e.stack ?? e));
}

// transcript.json / input-output.json: the seed gather completed and is recorded honestly;
// the read_absent gather aborted — recorded as such (no transcript, no I/O, no bodies).
writeJson(path.join(dir, 'transcript.json'), {
  seed: dumpOps(seed.proofData.publicTranscript),
  read_absent: '<ABORTED: CompactError: Error: expected a cell, received null — no transcript exists>',
});
writeJson(path.join(dir, 'input-output.json'), {
  seed: {
    input: dumpOps([seed.proofData.input])[0],
    output: dumpOps([seed.proofData.output])[0],
    key_location: 'seed',
  },
  read_absent: '<ABORTED: CompactError: Error: expected a cell, received null — no circuit I/O exists; c3read2 bodies not buildable>',
});
console.log('s6 RESULT: seed OK; read_absent aborts on absent key even in a non-empty map; c3read2 bodies NOT buildable by the prototype path.');
process.exit(1);
