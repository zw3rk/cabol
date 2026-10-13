#!/usr/bin/env node
// Capture public C1 map transcripts using the pinned generated Compact
// contract and installed compact-runtime/ledger-v8 packages. This script does
// not invoke compactc, proving, or a wallet.
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = process.env.MIDNIGHT_CAPTURE_ROOT;
if (!root) {
  throw new Error('Set MIDNIGHT_CAPTURE_ROOT to the existing C1 capture workspace; the script never invents or compiles a Compact contract.');
}
const outputDir = process.env.MIDNIGHT_CAPTURE_OUTPUT ?? path.resolve(
  here, '../../lode/critical-review/midnight-membership-reverse-eng-2026-10-04/captured/asymmetric-c1-2026-10-13');
const contractPath = path.join(root, 'contracts/C1-map-rw/out/contract/index.js');
const nodeModules = path.join(root, 'node_modules');
if (!fs.existsSync(contractPath) || !fs.existsSync(nodeModules)) {
  throw new Error(`Pinned capture inputs are missing under ${root}; set MIDNIGHT_CAPTURE_ROOT to the existing C1 capture workspace.`);
}

const requireFromPinnedRuntime = createRequire(path.join(nodeModules, 'capture-entry.cjs'));
const RT = requireFromPinnedRuntime('@midnight-ntwrk/compact-runtime');
const { Contract } = await import(`file://${contractPath}`);
const compactTypesPath = path.join(nodeModules, '@midnight-ntwrk/compact-runtime/dist/compact-types.js');
const { CompactTypeUnsignedInteger } = await import(`file://${compactTypesPath}`);

const dump = (value) => JSON.parse(JSON.stringify(value, (_, item) => {
  if (typeof item === 'bigint') return item.toString();
  if (item instanceof Uint8Array) return Array.from(item);
  return item;
}));
const initial = () => new Contract({}).initialState({
  initialPrivateState: {},
  initialZswapLocalState: RT.emptyZswapLocalState(),
}).currentContractState.data;
const context = (state) => ({
  currentQueryContext: new RT.QueryContext(state, RT.dummyContractAddress()),
  costModel: RT.CostModel.initialCostModel(),
});
const after = (result) => new RT.ChargedState(result.context.currentQueryContext.state.state);
const key = (start, step) => Uint8Array.from({ length: 32 }, (_, i) => (start + step * i) & 255);

const cases = [
  { name: 'ascending-key-uint64-max', key: key(0, 1), value: (1n << 64n) - 1n },
  { name: 'descending-key-171205', key: key(31, -1), value: 171205n },
];
const captured = [];
for (const item of cases) {
  const contract = new Contract({});
  const before = initial();
  const inserted = contract.circuits.insert(context(before), item.key, item.value);
  const afterInsert = after(inserted);
  const read = contract.circuits.read(context(afterInsert), item.key);
  if (read.result !== item.value) {
    throw new Error(`${item.name}: Compact returned ${read.result}, expected ${item.value}`);
  }
  const uint64 = new CompactTypeUnsignedInteger((1n << 64n) - 1n, 8);
  captured.push({
    name: item.name,
    publicInputs: { keyBytes: Array.from(item.key), valueDecimal: item.value.toString() },
    insert: {
      publicTranscript: dump(inserted.proofData.publicTranscript),
      input: dump(inserted.proofData.input),
      output: dump(inserted.proofData.output),
      returned: dump(inserted.result),
    },
    read: {
      publicTranscript: dump(read.proofData.publicTranscript),
      input: dump(read.proofData.input),
      output: dump(read.proofData.output),
      returned: dump(read.result),
    },
    upstreamUint64Representation: {
      alignment: dump(uint64.alignment()),
      encodedValue: dump(uint64.toValue(item.value)),
    },
  });
}

const packageJson = (name) => {
  const packagePath = path.join(nodeModules, name, 'package.json');
  const packageData = JSON.parse(fs.readFileSync(packagePath, 'utf8'));
  return { name, version: packageData.version, packagePath };
};
const sha256 = (file) => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const compactSource = path.join(root, 'contracts/C1-map-rw/src/c1_map_rw.compact');
fs.mkdirSync(outputDir, { recursive: true });
const out = path.join(outputDir, 'transcript.json');
fs.writeFileSync(out, `${JSON.stringify({
  capture: 'Compact-generated C1 public transcript; no hand-authored field encoding',
  contractSource: compactSource,
  contractSourceSha256: sha256(compactSource),
  generatedContract: contractPath,
  generatedContractSha256: sha256(contractPath),
  runtime: [packageJson('@midnight-ntwrk/compact-runtime'), packageJson('@midnight-ntwrk/ledger-v8')],
  cases: captured,
}, null, 2)}\n`);
console.log(`wrote ${out}`);
console.log(`captured ${captured.length} insert/read pairs using Compact publicTranscript and field objects`);
