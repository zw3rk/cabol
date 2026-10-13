// Throwaway probe: is C3 read_absent's zkir a plain map read (no null/default path)?
import * as Z from '@midnight-ntwrk/zkir-v2';
import * as fs from 'node:fs';

const S = '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04';
for (const [label, p] of [
  ['C3 read_absent', `${S}/contracts/C3-absent-read/out/zkir/read_absent.bzkir`],
  ['C1 read       ', `${S}/contracts/C1-map-rw/out/zkir/read.bzkir`],
]) {
  const z = Z.Zkir.deserialize(fs.readFileSync(p));
  const doc = JSON.parse(JSON.stringify(z.toJSON ? z.toJSON() : z, (k, v) => (typeof v === 'bigint' ? v.toString() : v)));
  const Counter = {};
  for (const i of doc.instructions ?? []) Counter[i.op] = (Counter[i.op] ?? 0) + 1;
  console.log(label, '| num_inputs:', doc.num_inputs, '| #instr:', (doc.instructions ?? []).length, '| ops:', JSON.stringify(Counter));
}
