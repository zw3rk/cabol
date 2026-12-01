// Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import { createHash } from 'node:crypto';
import { lstat, realpath, open } from 'node:fs/promises';
import { constants } from 'node:fs';
import { isAbsolute, join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { registerHooks } from 'node:module';
import { isDeepStrictEqual } from 'node:util';
import { loadAbi } from './abi.mjs';
import { fail, RuntimeError } from './config.mjs';
import { assertManifestCapability, deriveMapCapability, isMapStorageRow, mapReadsOptIn } from './map-capability.mjs';

const hash = (bytes) => createHash('sha256').update(bytes).digest('hex');
const sources = new Map();
let registered = false;
/** One runtime identity across generated modules and all transitive SDK users.
 * Resolve from this installed module, never from the bundle or NODE_PATH. */
export function installRuntimeResolver() {
  if (registered) return;
  registerHooks({
    resolve(specifier, context, nextResolve) {
      if (specifier === '@midnight-ntwrk/compact-runtime')
        return nextResolve(specifier, { ...context, parentURL: import.meta.url });
      return nextResolve(specifier, context);
    },
    load(url, context, nextLoad) {
      if (sources.has(url)) return { format: 'module', source: sources.get(url), shortCircuit: true };
      return nextLoad(url, context);
    },
  });
  registered = true;
}

async function boundBytes(root, path) {
  if (typeof path !== 'string' || /[\\\x00]/.test(path) || isAbsolute(path)) fail('PACKAGE');
  const parts = path.split('/');
  if (parts.some((part) => !part || part === '.' || part === '..')) fail('PACKAGE');
  let current = root;
  for (const [index, part] of parts.entries()) {
    current = join(current, part);
    const stat = await lstat(current);
    if (index < parts.length - 1 ? !stat.isDirectory() : !stat.isFile()) fail('PACKAGE');
  }
  if (await realpath(current) !== current) fail('PACKAGE');
  const before = await lstat(current);
  const file = await open(current, constants.O_RDONLY | constants.O_NOFOLLOW);
  try {
    const stat = await file.stat();
    if (!stat.isFile() || stat.dev !== before.dev || stat.ino !== before.ino) fail('PACKAGE');
    const bytes = await file.readFile();
    if (await realpath(current) !== current) fail('PACKAGE');
    return bytes;
  } finally { await file.close(); }
}

/** SDK-compatible structural provider. The SDK's createProverKey,
 * createVerifierKey and createZKIR are identity functions over Uint8Array;
 * keeping this provider structural avoids loading SDKs for offline metadata. */
function boundZkProvider(bytes, circuits) {
  const allowed = new Set(circuits.filter((c) => c.class === 'provable').map((c) => c.compactName));
  const copy = (circuitId, directory, extension) => {
    if (typeof circuitId !== 'string' || !allowed.has(circuitId)) fail('PACKAGE');
    const value = bytes.get(`${directory}/${circuitId}.${extension}`);
    if (!value) fail('PACKAGE');
    return new Uint8Array(value);
  };
  const provider = Object.freeze({
    async getProverKey(id) { return copy(id, 'keys', 'prover'); },
    async getVerifierKey(id) { return copy(id, 'keys', 'verifier'); },
    async getZKIR(id) { return copy(id, 'zkir', 'bzkir'); },
    async get(id) {
      return { circuitId: id, proverKey: await provider.getProverKey(id),
        verifierKey: await provider.getVerifierKey(id), zkir: await provider.getZKIR(id) };
    },
    async getVerifierKeys(ids) {
      if (!Array.isArray(ids)) fail('PACKAGE');
      return Promise.all(ids.map(async (id) => [id, await provider.getVerifierKey(id)]));
    },
    asKeyMaterialProvider() { return provider; },
  });
  return provider;
}
function freeze(value) {
  if (value && typeof value === 'object') { Object.values(value).forEach(freeze); Object.freeze(value); }
  return value;
}

/** Only rebind the authoritative OCaml descriptor to exact bytes. The OCaml
 * checker owns semantic acceptance and executor reproduction before this call.
 * Map bundles additionally require the current CABOL_MIDNIGHT_MAP_READS=1
 * opt-in plus exact manifest/capability/ABI/exec agreement before any
 * provider or module import; scalar manifests omit the field. */
export async function loadCheckedContract({ validatedBundle, env = process.env }) {
  try {
    const b = structuredClone(validatedBundle);
    if (b?.format !== 'cabol-midnight-validated-bundle' || b.version !== 1 ||
        typeof b.root !== 'string' || !isAbsolute(b.root) ||
        !/^[a-f0-9]{64}$/.test(b.packageDigest) || !Array.isArray(b.files) || !Array.isArray(b.circuits)) fail('PACKAGE');
    const root = await realpath(b.root);
    if (root !== b.root || !(await lstat(root)).isDirectory()) fail('PACKAGE');
    const manifestBytes = await boundBytes(root, 'manifest.json');
    if (hash(manifestBytes) !== b.packageDigest) fail('PACKAGE');
    const manifest = JSON.parse(manifestBytes);
    if (!isDeepStrictEqual(manifest, b.manifest) || !isDeepStrictEqual(manifest.files, b.files) ||
        !isDeepStrictEqual(manifest.circuits, b.circuits)) fail('PACKAGE');
    const bytes = new Map();
    for (const row of b.files) {
      if (bytes.has(row.path) || row.path === 'manifest.json' ||
          !Number.isSafeInteger(row.size) || row.size <= 0 || !/^[a-f0-9]{64}$/.test(row.sha256)) fail('PACKAGE');
      const content = await boundBytes(root, row.path);
      if (content.length !== row.size || hash(content) !== row.sha256) fail('PACKAGE');
      bytes.set(row.path, content);
    }
    if (!bytes.has('contract/index.js') || !bytes.has('contract.midnight-abi.json')) fail('PACKAGE');
    const abiJson = JSON.parse(bytes.get('contract.midnight-abi.json'));
    const hasMapAbi = (abiJson?.declarationAbi?.storage ?? []).some((row) => isMapStorageRow(row));
    const claimed = b.manifest?.mapCapability;
    const execBytes = bytes.get('contract.midnight-exec.json');
    let mapCapability = null;
    if (hasMapAbi || claimed !== undefined || execBytes !== undefined) {
      let execJson = null;
      if (execBytes !== undefined) {
        try {
          execJson = JSON.parse(execBytes);
        } catch {
          if (hasMapAbi || claimed !== undefined) fail('PACKAGE');
          execJson = null;
        }
        const hasMapExec = (execJson?.descriptors ?? []).some((d) =>
          d?.kind === 'map' || (typeof d?.compactType === 'string' && d.compactType.startsWith('Map<')));
        if (!hasMapAbi && claimed === undefined && !hasMapExec) {
          execJson = null;
        }
      }
      if (hasMapAbi || claimed !== undefined || execJson !== null) {
        if (!mapReadsOptIn({ env })) throw new RuntimeError('INPUT');
        if (execJson === null) fail('PACKAGE');
        try {
          mapCapability = deriveMapCapability({ abi: abiJson, exec: execJson });
        } catch { fail('PACKAGE'); }
        try {
          assertManifestCapability({ manifest: b.manifest, capability: mapCapability });
        } catch { fail('PACKAGE'); }
      }
    }
    const abi = await loadAbi({ abi: abiJson, env, mapCapability });
    const circuits = freeze(b.circuits), zkConfigProvider = boundZkProvider(bytes, circuits);
    installRuntimeResolver();
    const url = pathToFileURL(join(root, 'contract/index.js'));
    url.searchParams.set('cabolPackage', b.packageDigest);
    // The synchronous load hook uses the verified snapshot, so mutation between
    // the read and import cannot execute unverified bytes.
    sources.set(url.href, bytes.get('contract/index.js'));
    let module;
    try { module = await import(url.href); } finally { sources.delete(url.href); }
    return Object.freeze({ module, abi, root, packageDigest: b.packageDigest, circuits,
      zkConfigProvider, manifest: freeze(b.manifest), mapCapability: freeze(mapCapability) });
  } catch (error) {
    if (error instanceof RuntimeError) throw error;
    fail('PACKAGE');
  }
}
