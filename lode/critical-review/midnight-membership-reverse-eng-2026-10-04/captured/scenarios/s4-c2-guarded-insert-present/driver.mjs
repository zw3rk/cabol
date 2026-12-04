// s4-c2-guarded-insert-present: C2 guarded_insert on a key already seeded —
// the in-gather assert must ABORT (uncaught CompactError: failed assert: key exists).
// No bodies expected. The verbatim error lands in gather.log via `2>&1 | tee`.
// The state is seeded exactly like s3: one successful guarded_insert(k2,9) first.
import * as path from 'node:path';
import { Contract as C2 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C2-member-guard/out/contract/index.js';
import { key, initialCharged, chargedAfter, mkctx } from '../lib.mjs';

const dir = path.dirname(new URL(import.meta.url).pathname);
console.log('== s4-c2-guarded-insert-present: C2 guarded_insert(k2=0xcd*32, 9) on a state that already holds k2 ==');

const contract = new C2({});
const k2 = key(0xcd);
const charged0 = initialCharged(C2);
console.log('initial state:', charged0.toString(true));

const seed = contract.circuits.guarded_insert(mkctx(charged0), k2, 9n);
const charged9 = chargedAfter(seed);
console.log('seeded state (guarded_insert(k2,9) succeeded):', charged9.toString(true));

console.log('now calling guarded_insert(k2,9) AGAIN — expecting the member-guard assert to abort the gather:');
// Intentionally NOT caught: the abort is the expected outcome of this scenario.
const boom = contract.circuits.guarded_insert(mkctx(charged9), k2, 9n);
// unreachable if the assert fires:
console.log('UNEXPECTED: second guarded_insert returned', boom, '— s4 FAILED (no abort)');
