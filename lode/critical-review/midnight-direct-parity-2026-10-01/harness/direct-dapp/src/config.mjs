// Spike configuration: local devnet endpoints + seeds.
export const CONFIG = {
  networkId: 'undeployed',
  indexer: 'http://127.0.0.1:8088/api/v4/graphql',
  indexerWS: 'ws://127.0.0.1:8088/api/v4/graphql/ws',
  node: 'http://127.0.0.1:9944',
  nodeWS: 'ws://127.0.0.1:9944',
  proofServer: 'http://127.0.0.1:6300',
  // Genesis mint wallet seed (midnight-local-dev GENESIS_MINT_WALLET_SEED).
  masterSeed: '0000000000000000000000000000000000000000000000000000000000000001',
  // Fresh test-wallet master seed (fixed for reproducibility).
  testSeed: 'cabad00dcabad00dcabad00dcabad00dcabad00dcabad00dcabad00dcabad00d',
  // G4 deviation from Lane D: 1B NIGHT (10x) — dust generation scales with
  // registered NIGHT, and 100M left deploy balancing starved on this run.
  fundAmount: 1_000_000_000n,
};
