# Preprod testnet deploy spike — Compact-managed route (privacy_bulletin_board)

**Date:** 2026-09-30 · **Implementor:** mus · **WO:** `WORK-ORDER.md` (this dossier)
**Builds on:** `../midnight-devnet-deploy-2026-09-30/` (all 7 AC GREEN)
**Result:** ALL acceptance criteria 1–6 GREEN. Bulletin board deployed
to Preprod and exercised end-to-end with state readbacks.

## 0. Acceptance verdicts

| AC | Verdict | Key evidence |
|----|---------|--------------|
| 1 compile | GREEN | byte-identical reuse of devnet `compact-out` (tree hash `61fcc9ac…`) |
| 2 wallet | GREEN | fresh HD wallet; full sync (shielded+unshielded+dust strict) |
| 3 funding | GREEN | 5000 tNIGHT drip `001585fd…`; dust registration block 2772749, 1 spendable coin |
| 4 deploy | GREEN | addr `24aa6df2…`, tx `003ac3f9…`, block 2772845; readback 0/empty |
| 5 calls | GREEN | POST `HELLO FROM CABOL` block 2772849; BB-POST-001 negative; CLEAR block 2772853 |
| 6 dossier | GREEN | this file + `harness/` + `build/midnight-testnet-spike/logs/` |

## 1. Compile leg (AC1)

Reused the devnet spike's `compact-out` byte-identically
(`build/midnight-testnet-spike/compact-out-ref/`): content-only tree
sha256 `61fcc9ac64dccf4be3085e68bea9c60182c5eaeff8cb7ce29ff0e2be21f1a859`
matches the devnet source; `contract/index.js` sha256 `efe35f22…134b`
in both trees. No recompile (WO explicitly allows reuse).

npm project `build/midnight-testnet-spike/dapp/` installed with the WO
pins from the start (`compact-runtime 0.16.0` per devnet §6.1, all
`midnight-js-* 4.0.4`, `wallet-sdk-facade 3.0.0`, `wallet-sdk-hd 3.0.3`,
`rxjs 7.8.2`, `ws 8.18.1`): `NPM_EXIT=0`, native rebuilds
(`classic-level`, `msgpackr-extract`) OK.

## 2. Preprod endpoints (verified live)

- Node RPC `https://rpc.preprod.midnight.network`: `system_health` →
  `{"peers":12,"isSyncing":false,"shouldHavePeers":true}`.
- Indexer `https://indexer.preprod.midnight.network`: `/ready` → 200;
  GraphQL POST `{"query":"{ __typename }"}` answers
  `{"data":{"__typename":"Query"}}` on BOTH `/api/v4/graphql` and
  `/api/v3/graphql`. Chose **v4** (matches the 4.0.x SDK line and the
  devnet-proven path); WS `wss://…/api/v4/graphql/ws`.
- Network ID `preprod` (config + `setNetworkId`).
- Proof server: LOCAL `midnightntwrk/proof-server:8.0.3` container
  (`midnight-testnet-proof-server`, port 6300, TCP serving) per WO
  preference; public endpoint untouched.

## 3. Faucet investigation (human handoff required)

`https://faucet.preprod.midnight.network` serves a JS SPA (387-byte
shell, `Midnight Faucet`, bundle `/assets/index-BC804FYB.js`, 502KB).
Bundle analysis: backend calls go to relative `/api`, and the claim
flow is gated by **Cloudflare Turnstile**
(`challenges.cloudflare.com/turnstile/v0/api.js`, 13 `turnstile` +
10 `Turnstile` references) — an interactive human challenge. No
usable programmatic API; per the WO protocol the faucet step goes
to a human. No third-party accounts created.

## 4. Wallet staging (AC2)

- Fresh master seed via `wallet-sdk-hd generateRandomSeed`, written
  to `build/midnight-testnet-spike/secrets/master-seed.hex` (0600,
  gitignored; never in dossier/logs).
- First sync attempt OOMed the default ~4GB node heap after ~3 min
  (`FATAL ERROR: Ineffective mark-compacts`, shielded full-chain
  replay; unshielded had synced in 16s). No start-height option
  exists on the `ShieldedWallet.startWithSeed` path (`.d.ts`
  audited). Retry with `node --max-old-space-size=8192`
  (host: 32GB RAM): no OOM, but shielded+dust never completed within
  30 min (unshielded complete throughout; no errors). Rerun with
  granular progress logging (`appliedIndex/highestIndex` + heap every
  30s) and a 90-min budget to distinguish slow-advance from stuck —
  log `logs/03-stage.log`.

## 5. Funding-address dispute (32 vs 28 bytes) — implementor finding

Controller relayed a faucet "invalid address" rejection and hypothesized
the canonical payload is 28 bytes (blake2b-224). Investigated; the
hypothesis is REFUTED by the faucet's own frontend source
(`/assets/index-BC804FYB.js`):

- Faucet `UnshieldedAddress` class: `static keyLength=32`, codec type
  `addr`; constructor **throws** `Unshielded address needs to be 32
  bytes long` otherwise. A 28-byte payload cannot pass the faucet's
  own validation — it was NOT generated.
- Our address `mn_addr_preprod12mek…wms2g8hu7` parses cleanly with the
  official codec (`type=addr`, `network=preprod`, 32-byte data) and
  round-trips through `README` recipe
  `addressFromKey(signatureVerifyingKey(sk))` (ledger-v8; verified a
  real 32→32 derivation, not identity) and through the built
  unshielded wallet's own `state.address`.
- RESOLVED: the user retried with the SAME address and the faucet
  accepted it — 5000 tNIGHT, drip tx
  `001585fd060bf70be22d3105d20c5e233e7ebf9d21c45b24f4eee391c8f446f366`.
  The earlier rejection was transient (likely UI/paste or rate
  limit), not an address defect. Thread closed; no address change
  was ever needed.
- FAUCET CONSTRAINT (user-confirmed): 5000 tNIGHT per address per
  DAY — single-shot funding, no re-drip until tomorrow. Funds
  treated as non-replenishable: sanity-check amounts before any
  burning/stranding step; the devnet-proven call sequence applies
  unchanged.
- Side finding (recorded): repo has two `wallet-sdk-address-format`
  copies (top-level 3.1.2 vs nested 3.1.0 under the wallet
  packages) whose `Bech32mSymbol` identities differ — cross-copy
  `MidnightBech32m.encode` throws. Workaround used:
  `addrObj.constructor.codec.encode(...)`.

## 6. Sync completion + faucet handoff (STAGED, awaiting human)

- `SYNC_EXIT=0`: SYNC COMPLETE after 8 chunks
  (`logs/05-sync-chunked.log`). Final: shielded applied==relIdx
  (strictly complete), unshielded complete, dust applied==relIdx
  (strictly complete). Serialized states persisted in
  `secrets/sync-state/` (shielded 4KB, dust ~2.5MB); the run script
  restores them instead of replaying.
- Staged and ready: `dapp/src/spike.mjs` (restore → wait funds →
  dust register → deploy → post/negative/clear with devnet
  assertions); local proof-server container up (port 6300);
  endpoints verified (§2).
- Human step: fund `mn_addr_preprod12mekyplhc3s8k6z762mjv2jvcslkn7exhw43twgcu6d03j2zgwms2g8hu7`
  (also in `build/midnight-testnet-spike/FUNDING-ADDRESS.txt`) at
  `https://faucet.preprod.midnight.network` (paste address, solve
  the Cloudflare Turnstile challenge, submit; note the drip tx
  ID if shown). Unresolved thread: an earlier faucet attempt
  reportedly rejected this address (§5 finding: the address is
  canonically correct per the faucet's own 32-byte requirement —
  exact rejection text still needed if it recurs).
- On resume signal (funds landed): run `node src/spike.mjs` from
  `build/midnight-testnet-spike/dapp/` and continue at AC3–AC6.

## 7. Funding + dust registration (AC3)

- Faucet drip: 5000 tNIGHT (`5000000000` base units observed in
  wallet), drip tx
  `001585fd060bf70be22d3105d20c5e233e7ebf9d21c45b24f4eee391c8f446f366`.
- Dust registration path had two implementor-side detours, both
  diagnosed and closed:
  1. First `spike.mjs` run failed submission opaquely
     (`SubmissionError`, empty inner cause). Root cause found via
     raw polkadot-js resubmission with full status printing: the
     tx itself was fine — the FIRST submission actually LANDED
     (Ready/Broadcast observed); a duplicate resubmission failed
     `1010: Invalid Transaction: Custom error: 173` (already
     registered). The SDK's empty-cause error masked a success.
  2. A `probe-register.mjs` timeout red herring: wrong state-dir
     path (`dapp/secrets` vs `../secrets`) silently disabled
     restore → genesis replay → 30-min timeout. Fixed; restore
     verified (resumes at saved offsets).
- Registration evidence: extrinsic
  `0x656e809f35beb0e2fc3ba38eba459a9c2ad2ce06eb70aa9b2b786dca3d5f5804`
  (unsigned → deterministic hash rebuilt locally)
  FOUND on-chain in block **2772749**
  (`0x321e9da4…71cc6`, 120-block backscan from tip 2772824).
  Wallet confirms: `unregistered: 0`, dust balance
  `114497949999999999`, **1 spendable dust coin**.
  Submitted via polkadot-js direct (same libs the SDK uses) because
  the SDK path's error reporting was opaque — documented, not hidden.

## 8. Deploy + call legs on Preprod (AC4–AC5)

Full run `logs/06-spike-run.log`, `SPIKE_EXIT=0` in 83s
(evidence JSONL `harness/spike-run.jsonl`):

- **Deploy:** tx `003ac3f91951404c5fc7c4767ac53633484a9df6e738048353440135abc7ebf662`,
  block **2772845**, contract
  `24aa6df29100ef5d5cacb07f17ca4f66dd3127dca476db677b9209a7866ac13f`.
  Initial readback: status `0`, message empty, author key zeroed.
- **POST positive:** `HELLO FROM CABOL` → tx
  `0098ba45914593a66da899d82848be78c05e689a019b073a400f1d600577a0a455`,
  block **2772849**. Readback: status `1`, payload round-trips,
  author key `3c748f9c…4a8a7` — identical to the devnet run (same
  witness secret; deterministic derivation confirmed across
  networks).
- **POST negative:** second post throws `failed assert:
  BB-POST-001: BOARD IS OCCUPIED` client-side (no chain tx);
  readback unchanged (status 1 + payload).
- **CLEAR:** tx `00922f6ac9970c085d351afa12524166517cba9c8624b2a9fbb3ceee353cf3dfc5`,
  block **2772853**. Readback: status `0`, empty, key zeroed.
- Local proof-server container used for all proofs (public
  endpoint untouched).
- Explorer cross-check: `explorer.preprod…/contracts/24aa6df2…`
  returned **"Contract does not exist"** minutes after deploy —
  explorer backend lag (or a different indexed address form), not
  a deploy defect: the deploy tx is finalized on-chain (block
  2772845) and the indexer-backed `queryContractState` readbacks
  all verify. Re-checked at closeout (~20 min post-deploy): still
  "Contract does not exist". Explorer is a client-rendered SPA with
  no programmatic API found (404 on `/api/...` guesses), so per the
  WO's conditional ("if queryable programmatically") the explorer
  cross-check is recorded as NOT PERFORMED — on-chain truth rests
  on finalized block heights + indexer readbacks.

## 9. Closeout

- Harness copies in `harness/` (config/wallet/bboard/spike/
  sync-chunked.mjs, package.json, spike-run.jsonl,
  dust-Sync.js.pristine); secret scan clean (seed-path references
  only, no key material).
- Deviations from WO, all recorded: compact-runtime 0.16.0 (WO
  already corrected from devnet); wallet-sdk-hd/wss/rxjs additions
  (same as devnet); dust `batchSize` 10→1000 spike-local perf patch
  (pristine copy in harness/); shielded excluded from balancing
  + gating (completed anyway once chain activity resumed);
  registration submitted via polkadot-js direct after SDK error
  opacity (same libs, on-chain verified).
- Preprod-vs-devnet differences: full-sync cost (genesis replay
  OOMs default heap; chunked sync + batch patch required), tip
  liveness quirk on idle substreams, faucet human-gated with a
  5000/NIGHT/day/address cap.
- Stack state at closeout: proof-server container STOPPED and
  REMOVED (`docker stop` + `docker rm midnight-testnet-proof-server`;
  `docker ps` shows no midnight/spike containers); nothing else runs
  outside the repo. Seed + wallet states remain only under
  `build/midnight-testnet-spike/secrets/` (gitignored, 0600).

- 8GB run OOMed at ~32 min (shielded applied ~200K, heap 8.1GB, no
  completion in sight; preprod tip is block 2,772,542). Full genesis
  replay in one process is infeasible here: sync config offers no
  start height (only `batchSize`, default 10 — the stream is already
  constant-memory; growth is retained wallet state).
- Pivot: chunked sync (`dapp/src/sync-chunked.mjs`) — bounded chunks
  with `serializeState`/`restore` persistence between them (the same
  mechanism production wallets use). Trial chunk OK (shielded 4KB,
  dust 146KB states); restore resumes correctly (chunk N+1 starts
  past chunk N's applied index).
- Shielded stall at the REAL tip (controller-flagged, implementor
  diagnosed): shielded `applied` froze at exactly 1,575,204 across
  chunks 2–4 while dust climbs normally. Direct WS probe
  (`/tmp/probe-zswap.mjs`, since removed) subscribing
  `zswapLedgerEvents(id: 1575204)` got `id=1575204 maxId=1575204`
  then silence — 1,575,204 IS the chain tip; the wallet is fully
  replayed with zero coins (`coinHashes: {}` in serialized state).
  Non-completion is an SDK liveness quirk: `isStrictlyComplete`
  needs `highestRelevantWalletIndex == appliedIndex`, which is only
  set on event delivery, and no new zswap events arrive on idle
  preprod. A `WalletSync` stream error (`{_tag:'Wallet_Sync'}`,
  cause swallowed by SDK-side `[object Object]` print) fired once
  (chunk 3) without stopping dust. Error-print hardening added
  (`fmtErr` + `unhandledRejection` hook) per controller suggestion.
- IMPLEMENTOR DECISION (controller suggestion 2, adopted): drop the
  shielded-completion requirement. Justification: (a) our flow is
  unshielded NIGHT + DUST only (devnet-proven, zero zswap touches);
  (b) shielded holds provably zero coins, so its sync state cannot
  affect our transactions; (c) the stall is at the verified tip, not
  missing data. Mitigation: `balanceTx` now passes
  `tokenKindsToBalance: ['unshielded','dust']` explicitly so the
  shielded wallet is never consulted; stage/run gating requires
  unshielded + dust strict completion only. Shielded wallet stays
  constructed+started (facade requires all three) and idles at tip.
- Rerun with relaxed gating: shielded completed on its own once new
  zswap activity arrived (applied==relIdx==1,575,417 — confirms the
  tip-liveness diagnosis; the shielded exclusion stands as harmless
  belt-and-braces). Dust is the long pole: 1.39M behind tip at ~54/s
  (~7h) — infeasible in-session.
- Dust bottleneck root-caused CLIENT-SIDE: direct WS probe measured
  indexer delivery at 7,385 events/s while the wallet applies 54/s
  (CPU 74%, not saturated). Same batching structure as shielded
  (1700/s) → dust `applyUpdate` has ~30x higher per-batch fixed cost.
- SPIKE-LOCAL PERF PATCH (documented deviation, semantics unchanged):
  `wallet-sdk-dust-wallet/dist/v1/Sync.js`: `const batchSize = 10`
  → `1000` (one line; pristine copy `/tmp/dust-Sync.js.pristine`;
  prior batch-10 log preserved as `logs/05-sync-chunked-batch10.log`).
  Rationale: batching is a pure grouping parameter; if per-batch
  fixed cost dominates, this should recover ~100x. One 10-min chunk
  will prove or kill it. `node_modules` is harness scratch under
  `build/`; no repo/source file touched.
- Patch VERIFIED: dust went from ~54/s to ~420/s (1.26M applied,
  ~318K behind tip and closing; heap ~120MB, OOM risk gone).
  Shielded strictly complete (applied==relIdx). Sync completion
  expected within ~2 chunks.
- After sync: record `mn_addr_preprod1…` address, STOP, report the
  faucet handoff (address + URL + instructions) per protocol.
- Post-funding run script ready: `dapp/src/spike.mjs` (wait funds →
  dust register → deploy → post/negative/clear with the devnet
  assertions; 30-min budgets on sync/fund waits).
