#!/usr/bin/env node
// Capture public C1 map transcripts using the pinned generated Compact
// contract and installed compact-runtime/ledger-v8 packages. This script does
// not invoke compactc, proving, or a wallet.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, '../..');
const contractRoot = path.join(repoRoot,
  'lode/critical-review/midnight-membership-reverse-eng-2026-10-04/captured/contracts/C1-map-rw');
const contractPath = path.join(contractRoot, 'out/contract/index.js');
const compactSource = path.join(contractRoot, 'src/c1_map_rw.compact');
const runtimeRoot = process.env.MIDNIGHT_RUNTIME_ROOT;
if (!runtimeRoot) {
  throw new Error('Set MIDNIGHT_RUNTIME_ROOT to a pinned runtime installation containing node_modules; the tracked C1 contract is used from this checkout.');
}
const nodeModules = path.join(path.resolve(runtimeRoot), 'node_modules');
const outputPath = process.env.MIDNIGHT_CAPTURE_OUTPUT;
if (!outputPath) {
  throw new Error('Set MIDNIGHT_CAPTURE_OUTPUT to a new transcript path so the historical capture and its provenance remain unchanged.');
}
if (!fs.existsSync(contractPath) || !fs.existsSync(compactSource) || !fs.existsSync(nodeModules)) {
  throw new Error(`Tracked C1 contract or pinned runtime inputs are missing (runtime root: ${runtimeRoot}).`);
}

const requireFromPinnedRuntime = createRequire(path.join(nodeModules, 'capture-entry.cjs'));
const packageJson = (name) => {
  const packagePath = path.join(nodeModules, name, 'package.json');
  const packageData = JSON.parse(fs.readFileSync(packagePath, 'utf8'));
  return { name, version: packageData.version, packagePath };
};
const runtime = [packageJson('@midnight-ntwrk/compact-runtime'), packageJson('@midnight-ntwrk/ledger-v8')];
const expectedRuntime = ['0.16.0', '8.1.2'];
for (const [index, expected] of expectedRuntime.entries()) {
  if (runtime[index].version !== expected) {
    throw new Error(`${runtime[index].name} must be ${expected}; found ${runtime[index].version}`);
  }
}
const RT = requireFromPinnedRuntime('@midnight-ntwrk/compact-runtime');
// ESM resolves bare package imports relative to the importing file. Load a
// byte-for-byte copy from a temporary directory beside the explicit runtime
// dependency link, leaving the tracked generated contract untouched.
const importRoot = fs.mkdtempSync(path.join(os.tmpdir(), 'c1-capture-'));
fs.symlinkSync(nodeModules, path.join(importRoot, 'node_modules'), 'dir');
const importPath = path.join(importRoot, 'contract.mjs');
fs.copyFileSync(contractPath, importPath);
const { Contract } = await import(pathToFileURL(importPath).href);
fs.rmSync(importRoot, { recursive: true, force: true });
const compactTypesPath = path.join(nodeModules, '@midnight-ntwrk/compact-runtime/dist/compact-types.js');
const { CompactTypeUnsignedInteger } = await import(pathToFileURL(compactTypesPath).href);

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

const sha256 = (file) => createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const outputDir = path.dirname(path.resolve(outputPath));
fs.mkdirSync(outputDir, { recursive: true });
const out = path.resolve(outputPath);
fs.writeFileSync(out, `${JSON.stringify({
  capture: 'Compact-generated C1 public transcript; no hand-authored field encoding',
  contractSource: compactSource,
  contractSourceSha256: sha256(compactSource),
  generatedContract: contractPath,
  generatedContractSha256: sha256(contractPath),
  runtime,
  cases: captured,
}, null, 2)}\n`);
console.log(`wrote ${out}`);
console.log(`captured ${captured.length} insert/read pairs using Compact publicTranscript and field objects`);
