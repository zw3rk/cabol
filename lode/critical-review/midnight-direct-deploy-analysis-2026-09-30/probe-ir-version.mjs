// IR-version acceptance probe for @midnight-ntwrk/zkir-v2 (npm 2.1.1).
// Runs against compactc-0.31.1-managed artifacts for post_message.
// Usage: node probe-ir-version.mjs   (from a dir where @midnight-ntwrk/zkir-v2 resolves)
import { Zkir, jsonIrToBinary } from '@midnight-ntwrk/zkir-v2';
import { createHash } from 'node:crypto';
import fs from 'node:fs';

const sha = (b) => createHash('sha256').update(b).digest('hex').slice(0, 16);
const zkirText = fs.readFileSync(process.argv[2] ?? 'post_message.zkir', 'utf8');
const bzkir = fs.readFileSync(process.argv[3] ?? 'post_message.bzkir');

console.log('zkir-v2 npm version:', JSON.parse(fs.readFileSync('node_modules/@midnight-ntwrk/zkir-v2/package.json', 'utf8')).version);

// 1. deserialize compactc's bzkir
try {
  const z = Zkir.deserialize(bzkir);
  const round = z.serialize();
  console.log(`1. Zkir.deserialize(compactc bzkir): OK  k=${z.getK()}  reserialize-byte-equal=${Buffer.compare(Buffer.from(round), Buffer.from(bzkir)) === 0}  bzkir-sha=${sha(bzkir)}`);
} catch (e) { console.log(`1. Zkir.deserialize: FAILED: ${e.message}`); }

// 2. jsonIrToBinary over compactc's .zkir text (IR 2.0)
try {
  const gen = jsonIrToBinary(zkirText);
  console.log(`2. jsonIrToBinary(IR 2.0 text): OK  byte-equal-to-compactc-bzkir=${Buffer.compare(Buffer.from(gen), Buffer.from(bzkir)) === 0}  gen-sha=${sha(gen)}`);
} catch (e) { console.log(`2. jsonIrToBinary: FAILED: ${e.message}`); }

// 3-5. version acceptance sweep: rewrite the version field, attempt fromJson
const parsed = JSON.parse(zkirText);
for (const [maj, min] of [[2, 1], [2, 2], [3, 0]]) {
  const mutated = JSON.parse(JSON.stringify(parsed));
  mutated.version = { major: maj, minor: min };
  try {
    const z = Zkir.fromJson(JSON.stringify(mutated));
    console.log(`3. version {${maj},${min}}: ACCEPTED  k=${z.getK()}`);
  } catch (e) {
    console.log(`3. version {${maj},${min}}: REJECTED: ${e.message.split('\n')[0]}`);
  }
}
