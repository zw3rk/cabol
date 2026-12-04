# Midnight Network — Master Research Findings (consolidated 2026-09-16)

Consolidated from 4 research agents (overview, contract development, web frontend, infrastructure/ops).
All facts below were gathered from official sources on 2026-09-16 unless noted. Conflicts are collected in §14.

---

## 1. What Midnight is

- Midnight is a **data protection blockchain**: a proof-of-stake L1 that runs as **Cardano's first partner chain**, built on zero-knowledge proofs and **selective disclosure** (prove facts about data without revealing the data). Built out of **IOG** (Input Output Global, the company behind Cardano). Positioning: "rational privacy" / "programmable privacy" for regulated industries (healthcare, finance, government) where GDPR/CCPA/HIPAA-class rules make fully transparent chains unusable. (https://docs.midnight.network/what-is-midnight, https://midnight.network/)
- **Dual state model**: every contract has a **public state** (proofs, contract code, intentionally public data) and a **private state** (encrypted data held locally by users). Users compute on private data locally and submit **~128-byte zk-SNARK proofs** (millisecond on-chain verification) instead of raw inputs. (docs.midnight.network)
- Official framing today: "protecting user, commercial, and transaction metadata". The older marketing phrase "data protection as an asset" is no longer verbatim on official pages. (https://midnight.network/whitepaper)
- Three disclosure views announced by Charles Hoskinson at Consensus HK 2026: **public / auditor / "god"**. (https://www.coindesk.com/markets/2026/02/12/charles-hoskinson-announces-late-march-debut-for-privacy-focused-midnight-blockchain-and-unveils-privacy-simulation-platform)

## 2. Relationship to Cardano

- **Partner chain, not a classic sidechain**: concept descends from IOG's "Proof-of-Stake Sidechains" work; Midnight inherits security from Cardano while keeping the **"firewall property"** — Midnight's failure must not endanger Cardano. (https://docs.midnight.network/concepts/sidechains-partnerchains)
- **Node stack**: midnight-node is built on **Polkadot SDK/Substrate** primitives: **AURA** (block production) + **GRANDPA** (finality), with a custom validator-set selection that accounts for **stake delegated by Cardano SPOs** — i.e., Cardano stake pool operators can produce Midnight blocks. (https://docs.midnight.network/concepts/network-architecture/consensus)
- **Cross-chain asset flow**: NIGHT launched **2025-12-04 as a Cardano native asset (cNIGHT)**. Cross-chain DUST generation is handled by the **Native Token Observation Pallet** (`pallet_cnight_observation`) — a Cardano mainchain-follower watching cNIGHT UTXO events, mirroring them 1:1 into DUST creation/destruction on Midnight via system transactions. (https://docs.midnight.network/concepts/dust-architecture)
- **"Minotaur" is NOT a bridge** — it's IOG's multi-resource consensus research protocol. Third-party bridges: **Wanchain** (Cardano↔Midnight) and **VIA Labs** messaging. (https://midnight.network/blog/state-of-the-network-august-2026)
- **SPO participation**: 180+ Cardano SPOs ran Testnet-02 validators; mainnet block-production onboarding begins in the **Mōhalu** phase. (https://docs.midnight.network/blog/testnet-02-transition)

## 3. Tokens & fees (NIGHT / DUST)

- **NIGHT**: native utility + **governance** token, unshielded/transferable, **24 billion fixed supply**, atomic unit 1 NIGHT = 10^6 **Stars**. Distributed starting Dec 2025 via Glacier Drop (claimed ~2B NIGHT; midnight.gd claims >3B including Scavenger Mine — different windows, see §14). (https://midnight.network/night, https://docs.midnight.network/concepts/dust-architecture)
- **DUST**: **not a token** — a shielded, non-transferable, **expiring resource** that pays all transaction fees. Registered NIGHT generates DUST linearly toward a cap of **~5 DUST per NIGHT in ~7 days** (`night_dust_ratio = 5e9 Specks/Star`, `generation_decay_rate = 8267`, Δ≈604,800 s), then decays once the backing NIGHT UTXO is spent; 3-hour grace period. **1 DUST = 10^15 Specks** (the whitepaper's older 10^6 figure is explicitly corrected by ledger constants). (https://docs.midnight.network/concepts/dust-architecture)
- **Two-token model**: NIGHT = security/governance; DUST = fees. Grounded in the peer-reviewed Kiayias–Lazos–Penna paper (AFT 2025). (https://docs.midnight.network/concepts/dual-component-tokenomics, https://www.iog.io/papers/single-token-vs-two-token-blockchain-tokenomics)
- **Funding reality**: most NIGHT is held on Cardano as cNIGHT; register your **Cardano reward address + Midnight DUST public key** via the **cNgD DApp** (https://midnight-dust-mainnet.nethermind.io/); registration finalizes on Cardano and reaches Midnight in **~12 hours**. (https://docs.midnight.network/guides/networks-and-environments)
- "KUDOS" (2024-era faucet term) could not be verified in any current official source.
- **DUST sponsorship** (gasless UX): user proves + balances `['shielded','unshielded']`, signs, finalizes, hands a **bound hex `FinalizedTransaction`** to a sponsor backend which calls `addDustFeesAndFinalize` (balances `['dust']`) and submits. Contracts must authenticate by secret-proof, **never `ownPublicKey()`**; contracts cannot hold/spend DUST. Reference implementation: `example-private-party` (`yarn env:up`, `yarn wait:dust`, `yarn test:sponsorship`, `yarn sponsor:serve`). (https://docs.midnight.network/guides/dust-sponsorship)
- **DUST Capacity Exchange** (Sundae Labs): users of supported dApps can settle fees in **USDM** instead of DUST. (https://midnight.network/blog/state-of-the-network-august-2026)
- Fees are collected in the **guaranteed phase** — a fallible-phase failure still consumes the fee. Block time **6 s**. Finality via GRANDPA (provably irreversible). (https://docs.midnight.network/api-reference/overview/usage-limits)
- **Usage limits**: 1 MiB max tx; multi-dimensional block budget (200 KB broadcast bytes, 50 KB persistent writes, 1 MB churned, 1 s read + 1 s compute); per-account throttle **10 MB tx data per rolling 14,400 blocks (~1 day)**. (same source)

## 4. Wallets

- **Lace** (IOG's light wallet; Chrome/Edge extension) is the reference browser wallet: Midnight tab with "Generate tDUST" registration. (https://docs.midnight.network/guides/acquire-tokens, https://www.lace.io/midnight)
- Community wallets (docs overview page, "accurate as of June 2026"): **1AM** (in-browser WASM proving, shielded-by-default), Ctrl/Gero/SubWallet/NuFi (feature-detect), mobile 1AM beta, Kuira (Android SDK, on-device proving). (https://docs.midnight.network/sdks/community/wallets/community-wallets-overview)
- **CLI/agents**: community **`midnight-wallet-cli`** v0.4.1 — self-custody keys in `~/.midnight` (BIP-39/44, Lace-compatible), `midnight serve` exposes a headless DApp Connector over WebSocket (ws://localhost:9932), ships an MCP server (`midnight-wallet-mcp`) exposing commands incl. contract deploy/call/read with two-step spend confirmation. (https://docs.midnight.network/sdks/community/wallets/community-wallets-cli-mcp)
- "Espresso Cash" is a Solana wallet, **unrelated to Midnight**. No WalletConnect-style bridge; the connector is CAIP-372.

## 5. Networks & endpoints (as of 2026-09-16)

Mainnet is **LIVE**: announced 2026-02-12 for "final week of March"; genesis minted ~2026-03-30/31 (minor date conflict, §14). Old devnet → testnet-01 → testnet-02 sequence retired (**testnet-02 sunset 2026-02-28**). Supported network IDs are exactly `'mainnet' | 'preview' | 'preprod' | 'undeployed'`. (https://docs.midnight.network/guides/networks-and-environments, https://docs.midnight.network/blog/testnet-02-transition)

Roadmap phases: **Hilo** (token genesis/Glacier Drop) → **Kūkolu** (federated mainnet — current) → **Mōhalu** (incentivized mainnet, SPO onboarding, est. Q2–Q3 2026, not yet confirmed started) → **Hua** (full decentralization).

| Network | Network ID | Indexer GraphQL (HTTP / WS) | Node RPC | Faucet | Explorer |
|---|---|---|---|---|---|
| Local devnet | `undeployed` | `http://localhost:8088/api/v4/graphql` | `http://localhost:9944` | n/a (pre-funded) | — |
| Preview | `preview` | `https://indexer.preview.midnight.network/api/v4/graphql` (+ `/graphql/ws`) | `https://rpc.preview.midnight.network` | https://midnight-tmnight-preview.nethermind.dev | preview.midnightexplorer.com, midnight-preview.subscan.io, explorer.1am.xyz |
| Preprod | `preprod` | `https://indexer.preprod.midnight.network/api/v4/graphql` (+ `/graphql/ws`) | `https://rpc.preprod.midnight.network` | https://midnight-tmnight-preprod.nethermind.dev | preprod.midnightexplorer.com, midnight-preprod.subscan.io |
| Mainnet | `mainnet` | `https://indexer.mainnet.midnight.network/api/v4/graphql` (+ `/graphql/ws`) | `https://rpc.mainnet.midnight.network` | none — fund via cNIGHT + cNgD DApp | midnightexplorer.com, midnight.subscan.io |

Source: https://docs.midnight.network/relnotes/network (fetched 2026-09-16). Faucet rate limits: preprod ~1,000 tNIGHT/request; preview limited (docs phrasing partially garbled in capture).

Note: dApp code uses lowercase network ids (`'preprod'`); the CLI connector expects `'Preview'`/`'PreProd'` — reconcile via `getConnectionStatus().networkId`. (https://docs.midnight.network/sdks/community/wallets/community-wallets-integration)

## 6. Toolchain & versions (compatibility matrix, official)

Source: https://docs.midnight.network/relnotes/support-matrix (retrieved 2026-09-16); "latest stable" = **Ledger 8.0** on all three networks.

| Component | Preview | Preprod | Mainnet |
|---|---|---|---|
| Midnight Node | 1.0.2 | 1.0.2 | 1.0.2 |
| Ledger | 8.0 (`@midnight-ntwrk/ledger-v8` 8.0.3) | 8.0 | 8.0 |
| Compact devtools / toolchain | 0.5.1 / **0.31.1** | same | same |
| Compact runtime / Compact JS / on-chain runtime | 0.16.0 / 2.5.1 / 3.0.0 | same | same |
| Wallet SDK / Midnight.js / testkit-js | 1.2.0 / 4.1.1 / 4.1.1 | same | same |
| DApp Connector API | 4.0.1 | 4.0.1 | 4.0.1 |
| Indexer | 4.3.5 (API v4) | 4.3.3-hotfix | 4.3.3-hotfix |
| Proof server | 8.1.0 | 8.1.0 | 8.1.0 |

Version-conflict notes in §14 (toolchain 0.34.0 relnotes vs 0.31.1 matrix; node 2.x claim from State-of-the-Network blog vs matrix 1.0.2; proof-server 8.0.3 in bboard repo vs 8.1.0 in docs).

## 7. Building contracts (Compact language)

- **Compact** is Midnight's statically-typed, TypeScript-inspired DSL. The compiler turns `.compact` code into **zk circuits + prover/verifier keys + TypeScript/JS artifacts**. Compact development is being standardized via **LF Decentralized Trust "Minokawa"** project (github.com/midnightntwrk/compact is archived; active dev at LFDT-Minokawa/compact; releases still tagged under midnightntwrk/compact). (https://docs.midnight.network/compact)
- **Language concepts** (https://docs.midnight.network/compact/reference/compact-reference, /compact/reference/writing):
  - `pragma language_version X;` — required version gate.
  - `ledger` section — public on-chain state; container types: bare `Cell<T>`, `Counter` (`.increment()/.decrement()/+=/-=`), `Set<T>`, `Map<K,T>`, `List<T>`, `MerkleTree<n,T>`, `HistoricMerkleTree<n,T>`, `Kernel`; `sealed ledger` restricts writes to the constructor.
  - `constructor` — at most one; runs after ledger defaults; return `[]`.
  - `circuit` — function with compile-time-fixed computational bounds; `export circuit` = transaction entry point. **Pure vs impure**: impure if it touches ledger, emits, calls a witness, or calls an impure circuit; optional `pure` modifier.
  - `witness` — body-less callback implemented in TypeScript; the bridge to private user data.
  - **Privacy**: private state = ledger fields/arguments kept confidential; `disclose(...)` publishes a value; helpers from `CompactStandardLibrary`: `transientHash/transientCommit` (Field), `persistentHash/persistentCommit` (Bytes<32>). (2024-era `new_commitment` syntax is outdated.)
  - `enum`, `struct`, `Opaque<"string"|"Uint8Array">`, `Maybe<T>`, modules, generics; `import CompactStandardLibrary;` is the near-universal first line.
- **Example (bboard.compact, verbatim from example-bboard repo, pragma 0.23)**: see §10/§12 of this file and the HTML report; key circuits `post(newMessage)`, `takeDown()`, helper `publicKey(sk, sequence)` = `persistentHash([pad(32,"bboard:pk:"), sequence, sk])`.
- **Counter example (docs tutorial, pragma 0.20 — partially verified, behind bot-check)**:
  ```compact
  pragma language_version 0.20;
  import CompactStandardLibrary;
  export ledger round: Counter;
  export circuit increment(): [] {
    round.increment(1);
  }
  ```
- **Compiler distribution**: NOT on npm (`@midnight-ntwrk/compact` 404s). Prebuilt native binaries via installer:
  `curl --proto '=https' --tlsv1.2 -LsSf https://github.com/midnightntwrk/compact/releases/latest/download/compact-installer.sh | sh` → `~/.compact/bin`. **`compact` devtool** (v0.5.2, 18 Aug 2026) subcommands: `check|update|format|fixup|list|clean|self|compile`. Install/update a toolchain: `compact update 0.31.1`. Compile: `compact compile [+version] src.compact targetdir`. (https://docs.midnight.network/getting-started/installation, /compact/compilation-and-tooling/dev-tool-usage, /compact/compilation-and-tooling/compiler-usage)
- **Compiler output** (`targetdir/`): `contract/index.d.ts`, `contract/index.js`, `contract/index.js.map`, `contract/contract-info.json`; one `zkir/<circuit>.zkir` per exported circuit; `keys/<circuit>.prover` + `keys/<circuit>.verifier` per circuit. Flags: `--skip-zk` (skip slow keygen while iterating), `--feature-zkir-v3`, `--no-communications-commitment`, `--sourceRoot`, `--compact-path`/`COMPACT_PATH`. `CompactStandardLibrary` is built into the compiler (not on disk).
- **Proof server role**: compilation is purely local (parse → circuits → ZKIR → keys). The proof server generates proofs **at transaction-proving time** (it sees private inputs → must be local/trusted). Docker: `midnightntwrk/proof-server` (⚠️ old `midnightnetwork/` Docker Hub path superseded), e.g. `midnightntwrk/proof-server:8.1.0`, port **6300**, no outbound connections except first-run SRS download from `https://srs.midnight.network/` (`--no-fetch-params` + `MIDNIGHT_PARAM_SOURCE` for mirrors). (https://docs.midnight.network/guides/run-proof-server, /guides/local-proving)
- **VS Code extension**: manual VSIX from `https://raw.githubusercontent.com/midnight-ntwrk/releases/gh-pages/artifacts/vscode-extension/compact-0.2.13/compact-0.2.13.vsix` (note hyphenated releases repo).
- **Scaffolding**: **`create-mn-app`** (unscoped npm, v0.5.1, 2026-09-01; NOT "create-midnight-app"): `npx create-mn-app [project-name]`. Prompts: **Contract** (templates: `hello-world` — default, bundles local devnet + `--network` flag; `battleship`) or **Full DApp** (`bboard` — default; `leaderboard` — React + Lace with in-browser proving; `dex`/`midnight-kitties` "coming soon"). Scaffold layout: `contracts/hello-world.compact`, `src/cli.ts|deploy.ts|check-balance.ts`, `docker-compose.yml` (node+indexer+proof server), `.midnight-state.json` (deployment state, gitignored). Scripts: `npm run setup` (devnet up + compile + deploy; `npm run setup -- --network preview`), `npm run cli`, `npm run test:e2e`. (https://docs.midnight.network/getting-started/quickstart)
- **Example repos** (org is `midnightntwrk`, NOT `Midnight-NTWRK`): `example-hello-world`, `example-bboard` (monorepo `contract/ api/ bboard-cli/ bboard-ui/`, npm workspaces, Compact 0.30/0.31, Node ≥ 24.11.1; README says "use as template, do not fork"), `example-zkloan`, `example-battleship`, `example-private-party` (sponsorship), `midnight-js`, `midnight-local-dev`. `example-counter` is **archived** (2026-08-14); old uni-vote demo predates connector v4 — outdated.
- **Testing**: (1) off-chain unit tests: instantiate compiled `Contract` with witnesses, call `contract.impureCircuits.increment(context)` against synthetic `{privateState, ledgerState}` (Jest/Vitest); (2) e2e on a network: vitest 4 + `@midnight-ntwrk/testkit-js` (`waitForFunds`, `EnvironmentConfiguration`), `setNetworkId`, `deployContract`/`submitCallTx` from `@midnight-ntwrk/midnight-js-contracts`; `MIDNIGHT_NETWORK=local|preview|preprod` selects target. Scripts from hello-world repo: `test: NODE_OPTIONS='--experimental-vm-modules' vitest run`, `test:local: MIDNIGHT_NETWORK=local yarn test`, `env:up: docker compose up -d --wait`. **Removed packages**: `@midnight-ntwrk/compact-js-runtime` and `@midnight-ntwrk/midnight-standalone-provider` now 404 on npm — replaced by `@midnight-ntwrk/compact-js` and `@midnight-ntwrk/testkit-js`. (https://docs.midnight.network/compact/test-and-debug)
- **Hello-world contract (from docs hello-world page / example repo)**:
  ```compact
  pragma language_version 0.23;
  import CompactStandardLibrary;
  export ledger message: Opaque<"string">;
  export circuit storeMessage(newMessage: Opaque<"string">): [] {
    message = disclose(newMessage);
  }
  ```
  Build flow: `cd contracts && compact compile hello-world.compact managed/hello-world` → output "Compiling 1 circuits: circuit storeMessage (k=6, rows=26)" → `yarn env:up` (docker devnet+proof server) → `yarn test:local` (deploys + calls storeMessage; expected: wallet sync, "Creating private state...", "Contract deployed at: bba6579...", 2 passing vitest tests ~18 s each).
- **Verified npm packages** (checked 2026-09-16): `@midnight-ntwrk/compact-runtime` 0.19.0 (runtime emitted contracts depend on); `@midnight-ntwrk/compact-js` 2.5.3 (TS execution env for compiled contracts); `@midnight-ntwrk/midnight-js-*` all 4.1.1 (2026-06-02); `@midnight-ntwrk/testkit-js` 4.1.1; `@midnight-ntwrk/wallet-sdk` 1.1.0–1.2.0 (barrel; conflict §14); legacy `@midnight-ntwrk/wallet` 5.0.0, `@midnight-ntwrk/ledger`/`zswap` 4.0.0 (2025-05-12, may be superseded by ledger-v6/v8-era packages: `@midnight-ntwrk/ledger-v8` 8.0.3, `onchain-runtime-v3`). NOT found / removed: `@midnight-ntwrk/compact`, `compact-js-runtime`, `midnight-standalone-provider`, `dapps-connector` (retired name), `midnight-cactus` (never existed).

## 8. Deploying contracts

- Six **MidnightProviders** required (https://docs.midnight.network/guides/deploy-and-operate): `privateStateProvider`, `publicDataProvider`, `zkConfigProvider`, `proofProvider`, `walletProvider`, `midnightProvider`.
- **Deploy**: `deployContract(providers, {compiledContract, privateStateId, initialPrivateState})` — runs the constructor, proves it, balances the DUST fee, submits, **resolves only once finalized**. Address = `deployed.deployTxData.public.contractAddress`. Reconnect: `findDeployedContract(providers, {contractAddress, compiledContract, privateStateId, initialPrivateState})`. Circuit calls return `txId` + `blockHeight`.
- **Upgradability** is decided at deploy time via the **maintenance authority** — a committee of public keys + signature threshold that can do exactly three things: insert a verifier key at a proof-system version, remove one (network then rejects that circuit), or replace/relinquish itself. No authority in ledger defaults = empty committee, threshold 1 = **permanently non-upgradable**. `deployContract` without `signingKey` installs a fresh single-sig authority stored in your private-state provider. **No contract deletion** — only circuit disabling via `circuitMaintenanceTx` on `DeployedContract`/`FoundContract`.
- Contract address derivation algorithm is not spelled out in docs (unverified detail).
- bboard-cli deploy path (docs tutorial): launchers `npm run standalone|preview-remote|preprod-remote`; config via `@midnight-ntwrk/testkit-js` (`getTestEnvironment`, `PreviewTestEnvironment`, `PreprodTestEnvironment`); `setNetworkId('preview'|'preprod')`; per-network `Config` sets `privateStateStoreName='bboard-private-state'`, `zkConfigPath=../../contract/src/managed/bboard`, `generateDust` (false standalone — genesis wallet already has tDUST; true on preview/preprod). Endpoints come from testkit environment objects.

## 9. Infrastructure & ops

- **Local devnet** (`github.com/midnightntwrk/midnight-local-dev`; Node ≥22, Docker Compose v2): three containers — midnight-node :**9944**, midnight-indexer :**8088** (`/api/v4/graphql`, WS `/api/v4/graphql/ws`), proof-server :**6300** (ports match Lace "Undeployed" defaults). `npm install && npm start` — first run creates `.env`, pulls images, initializes **genesis master wallet from seed 0x00..001**, registers DUST, interactive funding menu. Funding: **50,000 tNIGHT per transfer, max 10 accounts/op**; mode 1 funds from BIP39 mnemonics JSON **and registers NIGHT for DUST** (accounts become tx-ready); mode 2 funds a `mn1q...` address NIGHT-only (no DUST — can't transact). Headless: `npm start -- --fund-config ./accounts.json`. Reset: `npm run clean`. Health: `npm run devnet:health`. Gotchas: port conflicts (change `MN_NODE_PORT` AND `MN_NODE_URL`/`MN_NODE_WS`), "could not balance" DUST errors in first minutes (retries ≤3 min), indexer sync lag. Memory requirements not documented (unverified).
- **Node (preprod/mainnet)** (`midnightntwrk/midnight-node-docker`; needs Docker, Compose, direnv): set `CFG_PRESET` in `.envrc` (ships `.envrc`, `.envrc.qanet`, `.envrc.testnet-02`; **no mainnet envrc on default branch**), `direnv allow` (auto-creates random key file). Node only: `docker compose up -d`; + Cardano node/db-sync (partner-chains mode): `docker compose -f ./compose-partner-chains.yml -f ./compose.yml up -d`; + proof server: append `-f ./proof-server.yml`. Bare-metal full node (docs/nodes/full-node): needs **Cardano-db-sync + PostgreSQL** (`DB_SYNC_POSTGRES_CONNECTION_STRING=...`); run `midnight-node --chain ~/res/{preview|preprod|mainnet}/chain-spec-raw.json --base-path ~/data --pool-limit 35 --name $NODE_NAME --no-private-ip`; full node prunes state older than 256 blocks; P2P port **30333**. Docs binary `node-0.22.5` conflicts with matrix Node 1.0.2 (§14). Hardware: no concrete numbers published (unverified).
- **Consensus**: Substrate AURA (round-robin PoA) + GRANDPA finality; validator selection custom function using Cardano SPO stake delegation; optional permissioned validators (hybrid deployments). (https://docs.midnight.network/concepts/network-architecture/consensus)
- **Indexer** (`midnightntwrk/midnight-indexer`, Rust rewrite): components `chain-indexer`, `wallet-indexer` (viewing-key sessions), `indexer-api` (GraphQL **v4**), `spo-indexer` (committee/epochs/Cardano stake distribution via **Blockfrost**), `indexer-standalone` (single binary, embedded SQLite). No PostgREST/Ocelot (legacy stack). Cloud mode: Postgres + NATS (4222). Images `midnightntwrk/chain-indexer|indexer-api|wallet-indexer|spo-indexer|indexer-standalone`. Key env: `APP__APPLICATION__NETWORK_ID` (default `undeployed`), `APP__INFRA__NODE__URL` (`ws://localhost:9944`), `APP__INFRA__API__PORT` (8088), required `APP__INFRA__SECRET` (hex 32-byte), `_FILE` suffix for secret files, `APP__INFRA__SPO_NODE__BLOCKFROST_ID`. Documented errors: 400 malformed GraphQL, **413 payload too large**, **503 /ready** when syncing; `unknown or expired session ID` → re-auth viewing key. No documented 429 rate-limit numbers. Self-host for wallet-indexer sessions / no rate ceilings / SPO data.
- **Wallet CLI** (`midnight-wallet-cli` v0.4.1, community; NOT the `midnightntwrk/midnight-wallet` SDK monorepo): `midnight wallet generate alice`; `midnight config set network undeployed`; `midnight airdrop 1000 [addr]` (undeployed only); **`midnight dust register`** (REQUIRED before transfer; ~5 min locally else error 138); `midnight transfer mn_addr_undeployed1... 100`; `midnight serve --network preview [--approve-all]`. MCP: `midnight-wallet-mcp`. (docs/sdks/community/wallets/community-wallets-cli-mcp)

## 10. Web frontend (midnight-js + DApp Connector v4)

- **midnight-js** (github.com/midnightntwrk/midnight-js, v4.1.1, 2026-06-02). Packages: `@midnight-ntwrk/midnight-js` (barrel), `-contracts` (`deployContract`, `findDeployedContract`, call circuits), `-types` (`MidnightProviders`), `-indexer-public-data-provider` (GraphQL + subscriptions), `-http-client-proof-provider` (`httpClientProofProvider` → proof server), **`-dapp-connector-proof-provider`** (NEW: `dappConnectorProvingProvider` — delegates proving to the wallet), `-level-private-state-provider` (v4 description: "browser localStorage or Node.js file storage" — old IndexedDB/LevelDB impl gone), `-fetch-zk-config-provider`/`-node-zk-config-provider` (loads keys/ZKIR from URL `/keys`, `/zkir` or FS), `-network-id` (`setNetworkId`), `-utils`, `-protocol`, `-compact`, `-logger-provider`. No `rx.js` package; rxjs comes as dependency. Adjacent: `@midnight-ntwrk/dapp-connector-api` 4.0.1 (17 Feb 2026).
- **DApp Connector v4 (CAIP-372)** — `window.midnight.lace` + `enable()` pattern is **OBSOLETE**. Wallets inject `InitialAPI` under `window.midnight` keyed by UUID (Lace also friendly key `window.midnight.mnLace`; 1AM `window.midnight['1am']`), exposing `{rdns, name, icon, apiVersion, connect(networkId)}`. (https://docs.midnight.network/api-reference/dapp-connector, /guides/react-wallet-connect)
  ```typescript
  import type { InitialAPI } from '@midnight-ntwrk/dapp-connector-api';
  export const listWallets = (): InitialAPI[] => {
    const injected = window.midnight;
    return injected ? Object.values(injected) : [];
  };
  // in a click handler — MUST be synchronous or Lace's popup is blocked:
  const connectedApi = await wallet.connect('preprod');
  const { unshieldedAddress } = await connectedApi.getUnshieldedAddress();
  const serviceUriConfig = await connectedApi.getConfiguration();
  const status = await connectedApi.getConnectionStatus(); // { status: 'connected', networkId }
  ```
  `ConnectedAPI` (feature-detect; coverage varies): `getShieldedAddresses()`, `getUnshieldedAddress()`, `getDustAddress()`, `getShieldedBalances()`/`getUnshieldedBalances()` (Bech32m), `getDustBalance()` → `{balance, cap}`, `makeTransfer(outputs,{payFees})`, `makeIntent(...)`, `balanceUnsealedTransaction(tx)` (what contract calls use) / `balanceSealedTransaction(tx)`, `signData` (NOT on Lace), `submitTransaction(tx)` (wallet relays), `getProvingProvider(keyMaterialProvider)` (not on Lace; yes on 1AM), `getConfiguration()`, `hintUsage()`. All transacting methods accept `payFees` since v4.0.1 (sponsored-fee flows).
- **Where proofs happen**: circuits execute locally; only proof + public transcript go on-chain. PLONK/KZG proving "does not belong in a browser tab" → official pattern: **Dockerized proof server** (`midnightntwrk/proof-server:8.0.3` in bboard repo / `:8.1.0` per docs matrix, port 6300); Lace config points at local server `http://localhost:6300`. Hosted proof servers "defeat the purpose" (see witnesses). In-tab WASM proving exists via 1AM wallet (Halo2 prover → "a few MB of WASM"). (docs/guides/local-proving)
- **Private state in browser**: official examples use `inMemoryPrivateStateProvider`; `level-private-state-provider` v4.1.1 = localStorage (encrypted). Old IndexedDB docs are stale.
- **Official frontend stacks**: **bboard UI** (React 19, Vite, MUI 9, rxjs, `vite-plugin-node-polyfills` + `node-stdlib-browser`, build copies `../contract/src/managed/bboard/{keys,zkir}` into `dist/`; `globals.ts` polyfills `globalThis.process`/`Buffer`; `main.tsx` imports `@midnight-ntwrk/dapp-connector-api`, reads `VITE_NETWORK_ID`, `setNetworkId()`, pino logger, `<React.StrictMode>` ON). **Leaderboard tutorial** (docs/tutorials/leaderboard/browser-dapp, updated 2026-06-11) = canonical full walkthrough incl. `vite.config.ts` with `vite-plugin-wasm`, `vite-plugin-top-level-await`, `build.target: 'esnext'`, `manualChunks: { wasm: ['@midnight-ntwrk/onchain-runtime-v3'] }`, `optimizeDeps.exclude` for wasm, custom wasm-module-resolver plugin, Vercel deploy (Part 4).
- **Provider wiring (verbatim from example-bboard `bboard-ui/src/contexts/BrowserDeployedBoardManager.ts`)**:
  ```typescript
  const COMPATIBLE_CONNECTOR_API_VERSION = '4.x';
  const getFirstCompatibleWallet = (): InitialAPI | undefined => {
    if (!window.midnight) return undefined;
    return Object.values(window.midnight).find((wallet): wallet is InitialAPI =>
      !!wallet && typeof wallet === 'object' && 'apiVersion' in wallet &&
      semver.satisfies(wallet.apiVersion, COMPATIBLE_CONNECTOR_API_VERSION));
  };
  const initializeProviders = async (logger: Logger): Promise<BBoardProviders> => {
    const networkId = import.meta.env.VITE_NETWORK_ID as NetworkId;
    const connectedAPI = await connectToWallet(logger, networkId); // rxjs interval(100) poll, timeouts 1s/5s
    const keyMaterialProvider = new FetchZkConfigProvider<BBoardCircuitKeys>(
      window.location.origin, fetch.bind(window)); // serves /keys + /zkir from dist/
    const config = await connectedAPI.getConfiguration(); // wallet supplies service URIs!
    const shieldedAddresses = await connectedAPI.getShieldedAddresses();
    return {
      privateStateProvider: inMemoryPrivateStateProvider<string, BBoardPrivateState>(),
      zkConfigProvider: keyMaterialProvider,
      proofProvider: httpClientProofProvider(config.proverServerUri!, keyMaterialProvider),
      publicDataProvider: indexerPublicDataProvider(config.indexerUri, config.indexerWsUri),
      walletProvider: {
        getCoinPublicKey: () => shieldedAddresses.shieldedCoinPublicKey,
        getEncryptionPublicKey: () => shieldedAddresses.shieldedEncryptionPublicKey,
        balanceTx: async (tx, ttl?) => {
          const received = await connectedAPI.balanceUnsealedTransaction(toHex(tx.serialize()));
          return Transaction.deserialize<SignatureEnabled, Proof, Binding>('signature','proof','binding', fromHex(received.tx));
        },
      },
      midnightProvider: {
        submitTx: async (tx) => {
          await connectedAPI.submitTransaction(toHex(tx.serialize()));
          return tx.identifiers()[0];
        },
      },
    };
  };
  ```
- **Deploy / join / call / observe (from `api/src/index.ts`)**:
  ```typescript
  import { deployContract, findDeployedContract } from '@midnight-ntwrk/midnight-js-contracts';
  const deployed = await deployContract(providers, {
    compiledContract: CompiledBBoardContractContract,
    privateStateId: bboardPrivateStateKey,
    initialPrivateState: createBBoardPrivateState(utils.randomBytes(32)),
  });
  const address = deployed.deployTxData.public.contractAddress;
  const joined = await findDeployedContract<BBoardContract>(providers, {
    contractAddress, compiledContract: CompiledBBoardContractContract,
    privateStateId: bboardPrivateStateKey, initialPrivateState: /* stored or fresh */ });
  const txData = await deployed.callTx.post(message); // wallet popup appears here
  // observe: combine publicDataProvider.contractStateObservable(address, type) with private state
  ```
- **bboard end-to-end run steps** (repo README): 1) clone + `npm install` (Node ≥ 24.11.1); 2) `cd contract && npm run compact && npm run build`; 3) proof server: `cd bboard-cli && docker compose -f proof-server-local.yml up -d` (127.0.0.1:6300); 4) Lace: new wallet → Network **Preprod** → Proof server **Local (http://localhost:6300)** → fund tNIGHT at preprod faucet → Tokens → **Generate tDUST**; 5) `cd bboard-ui && npm run build:start` (preprod; `build:start:preview` for preview) → http://127.0.0.1:8080 → authorize in Lace popup. Env: `VITE_NETWORK_ID`, `VITE_LOGGING_LEVEL`; leaderboard adds `VITE_INDEXER_URL`, `VITE_INDEXER_WS_URL`, `VITE_DEFAULT_CONTRACT`.
- **UX notes**: `connect()` needs user activation (click) else popup blocked; poll `window.midnight` for late injection; refresh after install. Lace shows per-tx approval for `balanceUnsealedTransaction`/`submitTransaction`; **wallet pays DUST fees and relays**; users need NIGHT registered for DUST (`getDustBalance()`; handle `0n` gracefully; DUST takes ~12 h to generate on Lace preprod/mainnet — ~5 min locally). Display: truncate addresses; never render wallet name/icon unsanitized; map error causes (`e.cause.failure.message`, "User rejected") to friendly text; show txHash + blockHeight; keep circuit secrets client-side (random 32-byte key in localStorage). **Reading public state needs no wallet**: raw GraphQL `contractAction(address){state}` → `ContractState.deserialize(hexToBytes(...))` → compiled contract's `ledger()`.
- **Known issues**: `ECONNREFUSED 127.0.0.1:6300` (Docker off / Brave Shields); `BalanceCheckOverspend` (138) on fresh wallets; `mismatched verifier keys` = contract/ZKIR version skew; peer-dep warnings → `--legacy-peer-deps`; don't JSON-serialize BigInt (hex-encode tx); React StrictMode double-mounts → cache provider Promise (`#initializedProviders`) + `useRef` manager.

## 11. Troubleshooting quick reference

- **Version mismatch** (docs/how-to/fix-version-mismatches): check `compact --version`, `npm list @midnight-ntwrk/compact-runtime @midnight-ntwrk/ledger-v8 @midnight-ntwrk/onchain-runtime-v3`, proof server via `docker logs <id> | head -20`; fix by pinning exact versions (no `^`/`~`), `npm ci`, update proof-server image, then **recompile**: `rm -rf contract/managed/ && compact compile src/contract.compact contract/managed` (stale managed artifacts = mismatched verifier keys). Import ledger only via `@midnight-ntwrk/midnight-js-protocol/ledger` (second ledger copy → type-check fails).
- **Ledger errors** (docs/api-reference/error-reference/ledger-errors): `1010: Invalid Transaction: Custom error: N` codes — **138** `BalanceCheckOverspend` (no DUST → register + wait), **170** `InvalidDustSpendProof` (regenerate proof), **173** `InsufficientDustForRegistrationFee` (wait; SDK `waitForGeneratedDust`), **196** `DustDoubleSpend` (stale wallet view → resync).
- **Indexer**: 503 /ready = syncing; 413 = query too large; expired session = re-auth viewing key; PostgresPool/NATS errors (cloud mode).
- **Docker/node**: local-dev port conflicts; node-docker `rm ~/ipc/node.socket`; db-sync catch-up before block authoring ("No latest block on chain"); firewall port 30333. SRS download failures and clock skew not covered in docs (unverified).

## 12. Step-by-step paths (for the report)

**Path A — first contract locally (create-mn-app hello-world)**:
1. Install prerequisites (Node ≥ 22 — create-mn-app; bboard wants ≥ 24.11.1; Docker; Compact installer).
2. `curl ... compact-installer.sh | sh` → `compact update 0.31.1` (or latest per relnotes).
3. `npx create-mn-app hello-midnight` → Contract → hello-world.
4. `npm run setup` (boots bundled devnet: node+indexer+proof server; compiles; deploys; funds).
5. `npm run cli` to interact; `npm run test:e2e` to read ledger.
(Alternative: clone example-hello-world: `cd contracts && compact compile hello-world.compact managed/hello-world`, `yarn env:up`, `yarn test:local`.)

**Path B — browser dApp on preprod (bboard)**: steps in §10 (clone → compile contract → proof server up → Lace wallet on Preprod + local proof server + faucet tNIGHT + Generate tDUST → build UI → open 127.0.0.1:8080 → connect → post message).
Or scaffold: `npx create-mn-app my-dapp` → Full DApp → bboard/leaderboard.

**Path C — mainnet deployment checklist**:
1. Fund: acquire cNIGHT on Cardano → register via cNgD DApp (https://midnight-dust-mainnet.nethermind.io/) → wait ~12 h → verify `getDustBalance()`.
2. Set `VITE_NETWORK_ID='mainnet'` / `setNetworkId('mainnet')`; use mainnet indexer/RPC endpoints (§5).
3. Compile against the matrix-versions toolchain; re-verify keys (`contract-info.json`, verifier keys).
4. Deploy from a wallet you control; record `contractAddress` + `deployTxData`; decide maintenance authority AT deploy time (default = single-key stored in your private-state provider; empty = non-upgradable).
5. Verify on explorer (midnightexplorer.com / subscan — explorers not mentioned in docs, unverified §14).
6. Consider DUST sponsorship (`payFees`) or Capacity Exchange (USDM) for user onboarding.

## 13. ZK technology

- **Proof system**: `midnight-zk` = **PLONK with KZG commitments over BLS12-381** (+ JubJub for shielded Zswap), forked from halo2 v0.3.0 (PSE), now standalone, with proof aggregation; circuits + zk-stdlib for contract devs; multi-party trusted setup (`midnight-trusted-setup` repo). Docs say the system uses the **Kachina framework** on BLS12-381, having switched from an earlier Pluto-eris system. (github.com/midnightntwrk/midnight-zk, docs.midnight.network/blog/zkp)
- "Zebra" (2024-era claim of a ZK scheme by IOG/Binary Star) could NOT be verified in current sources; BBS+ also not confirmed in current official Midnight code/docs. Treat as outdated/unverified.

## 14. Conflicts & unverified items (must be resolved or flagged in report)

1. **Mainnet genesis date**: Mar 30 (Cardanians) vs Mar 31 (CoinMarketCap), 2026.
2. **Node version**: State-of-the-Network blog (Aug 2026) says mainnet runs "Node 2.x (2.1.0-beta.1), ledger v8→v9 hard fork" vs official support matrix saying Node 1.0.2 / Ledger 8.0 everywhere. Matrix page is the more authoritative/reference-style source but blog is newer; needs a spot-check.
3. **Compact toolchain version**: relnotes list 0.34.0/language 0.26.0 as LATEST (25 Aug 2026); installation page says `compact update 0.31.1`; support matrix says 0.31.1; tutorials pin pragma 0.20/0.23. Mapping: toolchain ≈ language + ~8 minor.
4. **Proof server tag**: docs/matrix 8.1.0 vs bboard repo README 8.0.3 (repo lags docs).
5. **wallet-sdk version pin**: hello-world pins 1.2.0 vs registry 1.1.0.
6. **"~12 h" DUST generation on Lace** (agent 1, from networks-and-environments guide) vs ops agent could not confirm in docs. Medium confidence.
7. **Explorers** (midnightexplorer.com, subscan.io) not mentioned in docs pages fetched — URLs came from the network/endpoints page capture; medium confidence.
8. **Glacier Drop totals** ~2B vs >3B NIGHT (different windows).
9. Unverified: local-dev memory requirements; node hardware specs; public endpoint rate limits; contract address derivation; GRANDPA finality latency; SRS failure handling.
10. Retired/never-existed things (report should warn readers): testnet-02/-03/-04 (dead), `window.midnight.lace`+`enable()` (obsolete), `new_commitment` syntax, `@midnight-ntwrk/compact-js-runtime`, `midnight-standalone-provider`, `dapps-connector` package name, "Minotaur bridge", "Zebra", "KUDOS faucet", Espresso Cash, `create-midnight-app` (it's `create-mn-app`), GitHub org `Midnight-NTWRK` (it's `midnightntwrk`), counter/uni-vote examples (archived/outdated).

## 15. Key links

- Docs home: https://docs.midnight.network/ · Quickstart: https://docs.midnight.network/getting-started/quickstart · Full page index: https://docs.midnight.network/llms.txt
- Networks/endpoints: https://docs.midnight.network/relnotes/network · Support matrix: https://docs.midnight.network/relnotes/support-matrix
- Install: https://docs.midnight.network/getting-started/installation · Proof server: https://docs.midnight.network/guides/run-proof-server · Local proving: https://docs.midnight.network/guides/local-proving
- Deploy & operate: https://docs.midnight.network/guides/deploy-and-operate · DUST: https://docs.midnight.network/concepts/dust-architecture · Sponsorship: https://docs.midnight.network/guides/dust-sponsorship
- DApp connector API reference: https://docs.midnight.network/api-reference/dapp-connector · React wallet-connect guide: https://docs.midnight.network/guides/react-wallet-connect
- Leaderboard browser-dApp tutorial: https://docs.midnight.network/tutorials/leaderboard/browser-dapp · bboard CLI: https://docs.midnight.network/tutorials/bboard/bboard-cli-implementation
- Errors: https://docs.midnight.network/api-reference/error-reference/ledger-errors · Version fixes: https://docs.midnight.network/how-to/fix-version-mismatches
- GitHub: https://github.com/midnightntwrk (repos: midnight-js, midnight-local-dev, midnight-indexer, midnight-node-docker, midnight-wallet, example-bboard, example-hello-world, example-zkloan, example-private-party, create-mn-app, compact [archived], midnight-zk, midnight-docs)
- Community: Discord https://discord.gg/midnightnetwork · X @MidnightNtwrk · Status: network.midnight.network
