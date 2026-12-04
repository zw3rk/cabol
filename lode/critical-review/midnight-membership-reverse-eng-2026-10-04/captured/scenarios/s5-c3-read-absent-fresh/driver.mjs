// s5-c3-read-absent-fresh: C3 read_absent(k3=0x33*32) on an EMPTY map.
// ASKED: note the exact popeq result shape (null vs cell) in the transcript dump; bodies c3read.*;
// replay control vs a state where k3 was seeded.
// OBSERVED (2026-10-04): the gather itself ABORTS — read_absent on an absent key throws
// `CompactError: Error: expected a cell, received null` inside the circuit's queryLedgerState,
// BEFORE any transcript/proofData exists. No popeq result is ever produced (null or cell),
// so c3read bodies cannot be built by the mandated prototype path. This driver records the
// verbatim abort; the generality of the throw (empty C3 map, non-empty C3 map, non-empty C1
// map) is shown by probe-absent.mjs in the parent directory.
import { Contract as C3 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C3-absent-read/out/contract/index.js';
import { key, initialCharged, mkctx } from '../lib.mjs';

console.log('== s5-c3-read-absent-fresh: C3 read_absent(k3=0x33*32) on empty map ==');
const contract = new C3({});
const k3 = key(0x33);
const charged0 = initialCharged(C3);
console.log('initial state:', charged0.toString(true));

console.log('calling read_absent(k3) — the ask anticipates a null-vs-cell popeq result; observing what actually happens:');
let aborted = null;
try {
  const rd = contract.circuits.read_absent(mkctx(charged0), k3);
  console.log('UNEXPECTED SUCCESS:', rd.result);
} catch (e) {
  aborted = e;
  console.log('GATHER ABORTED VERBATIM:');
  console.log(String(e.stack ?? e));
}
if (!aborted) {
  console.error('s5: read_absent unexpectedly completed — scenario semantics changed; investigate before building bodies.');
  process.exit(2);
}
console.log('s5 RESULT: gather aborts; no transcript, no proofData, c3read bodies NOT buildable by the prototype path.');
process.exit(1);
