# Lane D EVIDENCE — compactc-free devnet deploy (gate G2)

**Date:** 2026-09-30 · **Implementor:** mus · **Work order:** `WORK-ORDER.md` (this dir)
**Plan of record:** `lode/MIDNIGHT-DIRECT-DEPLOY-PLAN.md` v2, Lane D.
**Requires:** Lane K dossier (G0/G1 GREEN, committed `1c73ff163`).
**G1 inputs:** `build/midnight-direct/layout/bboard/` — SHA256SUMS re-verified
9/9 OK at lane start; g1-input digests re-recorded in `deploy-run.jsonl` row 1.
**No `src/**` changes this lane. No commits (controller reviews).**
**Scratch:** `build/midnight-direct/deploy/` (compose.yml + data/, dapp/, evidence/).
**Harness copies:** `harness/` (this dir) — secret-scanned (see §8).

## 1. Task 1 — Devnet up: DONE

Fresh local devnet from the spike compose (container names re-prefixed
`midnight-laned-*`): `midnightntwrk/midnight-node:0.22.3` (9944),
`midnightntwrk/indexer-standalone:4.0.1` (8088), `midnightntwrk/proof-server:8.0.3`
(6300). All three `healthy` + indexer GraphQL 200 before the run.
Master wallet from devnet genesis seed `0x01…01` synced 5e14 NIGHT + dust;
test wallet (`cabad00d…`, spike-fixed seed) funded 100M NIGHT ×2 runs.
Containers stopped + removed at closeout (`docker compose down`).

## 2. Task 2 — Minimal Contract shim: DONE (182 lines, no executors)

`harness/shim.mjs` (`Contract` + `ledger`, 182 lines) against
`@midnight-ntwrk/compact-runtime@0.16.0` public APIs only:

- `initialState(constructorContext)` mirrors compactc 0.31.1's executor
  (`compact-out-ref/contract/index.js:153-252`) exactly: 3-cell null array,
  `setOperation` for `post_message` + `clear_message`, the same six
  push/`ins` init programs with identical descriptors
  (status = UInteger(u64max,8); author = Bytes(32); message = Bytes(64);
  index = UInteger(255,1)), same constructor validation.
- `provableCircuits = {post_message, clear_message}` — keys only; bodies are
  stubs that throw. Deploy path reads just the keys
  (`compact-js Contract.getProvableCircuitIds = Object.keys(provableCircuits)`,
  `Contract.js:20`); VKs are embedded by `ContractExecutable.initialize`
  (`ContractExecutable.js:73-92`: `operation.verifierKey = …` per id) from
  `NodeZkConfigProvider`, which reads `<dir>/keys/<id>.verifier` — exactly
  the G1 layout shape, zero adaptation.
- `ledger(state)` readback decoder mirrors compactc's getters.
- Omitted: `_post_message_0`/`_clear_message_0`, witness helpers,
  tuple/Either/address descriptors. **Safe because a deploy tx carries no
  proofs**: `deployContract → submitDeployTx → createUnprovenDeployTx →
  createUnprovenDeployTxFromVerifierKeys` invokes only `initialState`; the
  `circuit()` bodies run solely on `callTx`, which this lane never issues.
  Off-chain preflight confirmed: IDs `[post_message, clear_message]`,
  status 0, 64-B message, 32-B author, both operations registered.

## 3. Task 3 — Assemble/balance/sign/submit: DONE

`harness/deploy.mjs`: devnet-proven plumbing copied from the spike
(`wallet.mjs` identical; providers identical incl. `NodeZkConfigProvider`
over the G1 dir + `withCompiledFileAssets(ZKDIR)`), `deployContract` with
`CompiledContract.make('BulletinBoard', Contract)` + vacant witnesses.
Deploy tx `003c8182…55229` assembled, DUST-balanced, signed, submitted —
**status `SucceedEntirely`, block 84**.

Episode (recorded, resolved): attempt 1's test-wallet dust registration was
rejected `1010: Invalid Transaction: Custom error: 138` (node log:
`MalformedError::BalanceCheckOverspend`), built ~1 s after funds observed —
a race against the just-confirmed fund coin. Fix: 15 s settle after
`waitForFunds` + idempotent retry (4×, 20 s apart, fresh coin view each).
Attempt 2 registered both fund coins first try. A transient indexer
`Internal Server Error` during test sync (wallet-sdk console trace) also
self-recovered. Both episodes are environment timing, not shim/G1 defects.

## 4. Task 4 — Verify on-chain: DONE

Contract `be85e3e719e81bb6417f9da79c26fac15d8b2340e17b5fc0cc2e83f2a65cdcbb`,
deploy tx `003c818285564df2ab126393f3828dfd01e292055d0822666458fb2f6778355229`,
block 84.

Indexer `queryContractState` readback (`readback-initial` row): status `0`,
message empty (64 zero bytes), author key zeroed (32 zero bytes) — all asserted.

VK byte comparison (`vk-compare` row) — layout file vs deploy-side
(`initialContractState.operation(id).verifierKey`) vs indexer-side
(`queryContractState(...).operation(id).verifierKey`):

| Circuit | layout sha256 | deploy-side | indexer-side |
|---|---|---|---|
| clear_message | `6cd0e1ea…1473c` | MATCH | MATCH |
| post_message | `aa0d3051…1c974` | MATCH | MATCH |

Our VK bytes are embedded on-chain, byte-identical from both vantage points.

## 5. Honesty note (required)

G2 proves deploy assembly + submission + confirmation + readback with our VK
bytes embedded. **It does NOT exercise key/proof verification on-chain —
no circuit was called, no proof was generated or verified against these VKs.
That is G4.** A byte-correct VK embedding that fails to verify a real proof
would still pass G2.

## 6. Gate verdict (G2)

| Criterion (plan quote) | Result |
|---|---|
| deploy assembles, submits, confirms | GREEN: `SucceedEntirely`, block 84 |
| indexer readback shows our initial state | GREEN: status 0, empty message, zeroed author |
| …with our VK bytes embedded | GREEN: 4/4 sha matches (2 circuits × 2 sides) |
| no compactc anywhere | GREEN: no `compactc` binary/pkg/source/out (§7) |
| key/proof verification NOT exercised (G4) | stated (§5) |

**Lane verdict: GREEN.**

## 7. No-compactc statement

`grep` over the Lane D dapp: the only "compactc" hits are the prose words
"compactc-free"/"compactc's" in comments; no `compactc` binary, npm package,
`.compact` source, or `compact-out` directory anywhere in the lane path.
Used SDK libs (`compact-js`, `compact-runtime`, `midnight-js-*`,
`wallet-sdk-*`, pinned per spike `package.json`, symlinked
`deploy/dapp/node_modules → build/midnight-devnet-spike/dapp/node_modules`)
are runtime/deploy libraries, not the Compact compiler. G1 bytes:
CABOL direct texts → zkir CLI keys + zkir-v2 `jsonIrToBinary` (Lane K).

## 8. Dossier copies + secret scan

`harness/`: compose.yml, package.json, config/wallet/shim/deploy.mjs,
deploy-run-attempt1.jsonl, deploy-run.jsonl. Scanned: the only 64-hex
secrets are the well-known devnet genesis seed (`0x01…01`, public by
design), the spike-fixed test seed (already committed in the spike
harness), and the fixed test witness secret (ditto). No wallet files, no
level-db stores, no private keys copied. Evidence rows contain only
digests/addresses/tx ids.

## 9. Reproduction (from repo root; devnet required)

```bash
cd build/midnight-direct/deploy && docker compose up -d   # node/indexer/proof-server
cd dapp && node src/deploy.mjs                            # fund → deploy → readback → vk-compare
# expect: [deploy] status SucceedEntirely; [vk-compare] 4× true; [done]
cd .. && docker compose down                              # closeout
```

## 10. Lane E (executor) must know

- The shim's circuit stubs throw; Lane E replaces `circuits`/`provableCircuits`
  bodies with real executors (`_post_message_0`/`_clear_message_0` +
  `_get_local_witness_0` + tuple/Either/address descriptors) mirroring
  `compact-out-ref/contract/index.js:84-143,253-410`.
- `post_message` takes `Bytes<64>` (validated `length === 64`); witness
  `get_local_witness` returns `[privateState, secretKeyBytes]`; private state
  shape `{secretKey: <64-hex>}` is already wired end-to-end by this lane.
- Dust registration races fresh coins (1010/138) — keep the settle+retry.
- G4 (real proof verification against these VKs) is the next semantic gate;
  this lane's `post_message`/`clear_message` circuits + keys are its inputs.
