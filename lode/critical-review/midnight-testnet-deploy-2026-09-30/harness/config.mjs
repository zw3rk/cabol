// Preprod spike configuration. Seed is NEVER in this file — it lives in
// ../../secrets/master-seed.hex (gitignored) and is loaded at runtime.
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const SECRETS = path.resolve(HERE, '..', '..', 'secrets');

export const CONFIG = {
  networkId: 'preprod',
  indexer: 'https://indexer.preprod.midnight.network/api/v4/graphql',
  indexerWS: 'wss://indexer.preprod.midnight.network/api/v4/graphql/ws',
  node: 'https://rpc.preprod.midnight.network',
  nodeWS: 'wss://rpc.preprod.midnight.network',
  proofServer: 'http://127.0.0.1:6300',
  secretsDir: SECRETS,
};

export const loadMasterSeed = () =>
  readFileSync(path.join(SECRETS, 'master-seed.hex'), 'utf8').trim();
