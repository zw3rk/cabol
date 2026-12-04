// s3-c2-guarded-insert-absent: C2 guarded_insert(k2=0xcd*32, 9) on an empty map —
// the member guard sees member=false and proceeds.
// Bodies: c2guarded.* (honest guarded_insert).
// Lie: the member-check popeq claims TRUE while k2 is absent -> c2guarded-lie-member.*.
// Replay: guarded_insert transcript vs absent state (OK) and vs state containing k2 (must THROW);
// additionally the member-block-only prefix (first 5 ops) vs both states.
import * as fs from 'node:fs';
import * as path from 'node:path';
import { Contract as C2 } from '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/contracts/C2-member-guard/out/contract/index.js';
import { OUT_DIRS, key, initialCharged, chargedAfter, mkctx, dumpOps, writeBodies, tryReplay, tryReplayProgram, liePopeq, writeJson } from '../lib.mjs';

const dir = path.dirname(new URL(import.meta.url).pathname);
console.log('== s3-c2-guarded-insert-absent: C2 guarded_insert(k2=0xcd*32, 9) on empty map ==');

const contract = new C2({});
const k2 = key(0xcd);
const charged0 = initialCharged(C2);
console.log('initial state:', charged0.toString(true));

const g = contract.circuits.guarded_insert(mkctx(charged0), k2, 9n);
const charged9 = chargedAfter(g);
console.log('after guarded_insert(k2,9):', charged9.toString(true));
const memberOps = g.proofData.publicTranscript.filter((op) => op.popeq !== undefined);
console.log('member-check popeq ops in transcript:', JSON.stringify(dumpOps(memberOps)));

writeJson(path.join(dir, 'transcript.json'), { guarded_insert: dumpOps(g.proofData.publicTranscript) });

console.log('-- bodies: c2guarded (honest) --');
const honest = writeBodies({ dir, base: 'c2guarded', circuitName: 'guarded_insert', proofData: g.proofData, outDir: OUT_DIRS.C2 });
console.log('c2guarded:', JSON.stringify({ ...honest, ops: `${honest.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

console.log('-- bodies: c2guarded-lie-member (member popeq claims TRUE=1 while k2 absent) --');
const lie = writeBodies({
  dir, base: 'c2guarded-lie-member', circuitName: 'guarded_insert', proofData: g.proofData, outDir: OUT_DIRS.C2,
  doctorOps: liePopeq(1n),
});
console.log('c2guarded-lie-member:', JSON.stringify({ ...lie, ops: `${lie.ops.length} ops`, input: '<aligned>', output: '<aligned>' }));

writeJson(path.join(dir, 'input-output.json'), {
  guarded_insert: { input: honest.input, output: honest.output, key_location: 'guarded_insert' },
  'guarded_insert-lie-member': { input: lie.input, output: lie.output, key_location: 'guarded_insert', note: 'doctored: member-check popeq claims TRUE while k2 absent' },
});

// ---- replay: member transcript (demanded controls) + full-transcript gas observations ----
console.log('-- replay controls (member-check block = first 5 ops; then full transcript) --');
const memberBlock = g.proofData.publicTranscript.slice(0, 5);
console.log('member-block-only ops:', JSON.stringify(dumpOps(memberBlock)));
const x10 = { readTime: g.gasCost.readTime * 10n, computeTime: g.gasCost.computeTime * 10n, bytesWritten: g.gasCost.bytesWritten * 10n, bytesDeleted: g.gasCost.bytesDeleted * 10n };
const lines = [
  tryReplayProgram('replay-member-transcript-vs-absent-state(empty map)', charged0, memberBlock, g.gasCost),
  tryReplayProgram('replay-member-transcript-vs-state-containing-k2', charged9, memberBlock, g.gasCost),
  tryReplay('replay-FULL-transcript-vs-state-containing-k2', charged9, g),
  '// extra observation (outside the demanded controls): the full guarded_insert transcript',
  '// replayed against the absent state at gas=gasCost runs out of budget; at 10x gasCost it replays OK',
  '// (see scenarios/probe-gas.mjs; the read-only transcripts in s1/s2 replay fine at 1x gasCost):',
  tryReplayProgram('replay-FULL-transcript-vs-absent-state(empty map) at gas=gasCost(x1)', charged0, g.proofData.publicTranscript, g.gasCost),
  tryReplayProgram('replay-FULL-transcript-vs-absent-state(empty map) at gas=gasCost(x10)', charged0, g.proofData.publicTranscript, x10),
];
fs.writeFileSync(path.join(dir, 'replay-controls.log'), lines.join('\n') + '\n');
console.log('s3 OK');
