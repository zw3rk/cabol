// decode-check.mjs — after the proof phase: parse every proof-server check response.
// Iterates over every *.check-resp file under SCRATCH/midnight-membership-re-2026-10-04/proofs/
// (recursively) and prints '<file>: parseCheckResult(...)'.
import * as L from '@midnight-ntwrk/ledger-v8';
import * as fs from 'node:fs';
import * as path from 'node:path';

const proofsDir = '/Users/angerman/Projects/zw3rk/cabol/SCRATCH/midnight-membership-re-2026-10-04/proofs';

const walk = (dir) => {
  let out = [];
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, ent.name);
    if (ent.isDirectory()) out = out.concat(walk(p));
    else if (ent.name.endsWith('.check-resp')) out.push(p);
  }
  return out;
};

const files = fs.existsSync(proofsDir) ? walk(proofsDir) : [];
if (files.length === 0) console.log('(no *.check-resp files under ' + proofsDir + ')');
for (const f of files.sort()) {
  const res = L.parseCheckResult(fs.readFileSync(f));
  const printable = JSON.stringify(res, (_, v) => (typeof v === 'bigint' ? v.toString() : v));
  console.log(`${f}: ${printable}`);
}
