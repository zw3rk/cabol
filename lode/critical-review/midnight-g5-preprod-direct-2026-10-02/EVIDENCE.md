# G5: preprod full cycle, DIRECT route — EVIDENCE

Date: 2026-10-02. Lane 1 of the two-lane sequential order. No commits
(controller commits after hard verification).

Verdict: **PASS** — deploy + POST + BB-POST-001 negative + CLEAR all
confirmed on preprod (`SucceedEntirely`), indexer readbacks match, both
embedded VKs match zkconfig deploy-side and indexer-side, both calls
produced real `midnight:proof-versioned` proofs from the local
proof-server. Zero compactc anywhere (binary not on PATH; only
child_process use is `docker logs | grep -c` counters).

## 0. Funding gate (PASS — no shortfall)

`build/midnight-preprod-g5/balance-check.mjs` (2026-09-30 harness
recipe: restored shielded+dust state, `waitForUnshieldedAndDust`,
`registerNightForDust` no-op check), raw output in
`build/midnight-preprod-g5/evidence/step0-balance.json`:

- NIGHT (unshielded+shielded): 5000000000 (5000 NIGHT)
- dust: 5857417509999996996 (~5.857e18), 1 coin
- dust registration: no-op (`registered: 0`)

Deploy + 2 calls need dust fees only; balance exceeds any plausible
fee by ~15 orders of magnitude. Gate PASSED, run authorized.

## 1. Inputs and pins

- Contract source: `examples/midnight/privacy_bulletin_board.cabol`
  sha256 `cf03713dd50d196aac6dfbe90e47cf662dfcdb560e4122243a1304e30fea6ac2`
- Compiler: cabol-0.1.0, `--midnight-backend official-direct-zkir`,
  `CABOL_MIDNIGHT_IR_MINOR=0` + serializer-pin. Fresh package is
  OFFICIALTEXT-IDENTICAL to pkg-real and EXEC-IS-GOLDEN
  (`contract-info.json`: `execIrDigestSha256 f745ea55…fe98f`,
  `irMinorVersion 0`).
- zkconfig: G4 layout-v2 bboard keys copied with sha-pinned keys
  (trial keygen determinism check; no unproven regenerated artifacts).
- Proof server: `midnightntwrk/proof-server:8.0.3`, digest
  `sha256:8e6c36c3c175ef6e1b337952155b30470f252af79a20c3f65153a86a983e17ab`,
  container `midnight-testnet-proof-server`, `/check`+`/prove` serving.
- Wallet/endpoints/state: 2026-09-30 harness read-only
  (`build/midnight-testnet-spike/dapp/src/{config,wallet}.mjs`,
  restored secrets). Node v24.21.0.
- git HEAD at run: `c45461eae` (no commits by this lane).

VK/bzkir pins (also logged in `g5-run.jsonl` row `g5-input`):

| artifact | sha256 |
|---|---|
| post_message.bzkir | 403d4648…58a03b |
| clear_message.bzkir | 88097b3f…50b832 |
| post_message.prover | b14771b3…82ea92 |
| clear_message.prover | 1a66b822…21acc3 |
| post_message.verifier | defe80d0…a096158 |
| clear_message.verifier | 91638395…03dcd0 |
| contract.midnight-exec.json | f745ea55…fe98f |

## 2. Run transcript (all steps first-attempt OK)

Full machine log: `build/midnight-preprod-g5/evidence/g5-run.jsonl`
(25 rows). Elapsed 83s wall.

- `deploy` — contract
  `6b7b1b6db92851625fa33b4968196a56aca9ffd084b0e15d9460231a5b6e46cf`,
  tx `0099242a81e41fb07991f9064c9af5f9570853884f3b5343ca9c23e3f060e8c284`,
  block 2796106, status `SucceedEntirely`.
- `readback-initial` — status 0, message empty, author key 32 zero bytes.
- `vk-compare` — post_message + clear_message: deploy-side sha ==
  indexer-side sha == zkconfig sha (all `true`); `commit` N/A (not a
  contract operation, no embedded VK on-chain).
- `post-tx` — tx `00895d0bb7348b9550a1d8ee3d89459a32688e9ddf4b1d25af1e499d4b5dda5072`,
  block 2796110, `SucceedEntirely`. Proof: 1× post_message prove,
  4508 bytes, sha `183ca02d…1b32a`, magic `midnight:proof-versioned`,
  preimage 261 bytes sha `132841bf…8e3e9`.
- `readback-post` — status 1, message `HELLO FROM CABOL`, author key
  `3c748f9c7c567a204754efa438759e97fdfa789afc95b59b558c317b9754a8a7`
  (matches 2026-09-30 managed + G4 runs).
- `negative-post` — second post failed with
  `failed assert: BB-POST-001: BOARD IS OCCUPIED`; proof-server
  counters unchanged (check 2→2, prove 3→3): **zero server contact**.
  State readback unchanged (status 1, payload + author intact).
- `clear-tx` — tx `001f1747b1f49fd1b57128e668cb047200ec85d263feb50b2fbbedb2a2601ea510`,
  block 2796114, `SucceedEntirely`. Proof: 1× clear_message prove,
  4508 bytes, sha `02cb8007…86ce9`, magic `midnight:proof-versioned`,
  preimage 272 bytes sha `c9951fa7…4afb22`.
- `readback-clear` — status 0, message empty, author key zeroed.
- Dust after: 5900488579999993993 (accrual exceeds fees; delta is an
  upper bound on spend, not exact fees).

Persisted proof blobs (`build/midnight-preprod-g5/evidence/`):

- `g5-post_message.prove.bin` (4508 B) + `.preimage.bin` (261 B)
- `g5-clear_message.prove.bin` (4508 B) + `.preimage.bin` (272 B)

Counter caveat: cumulative docker-log counts already read check:1
prove:1 before the first contract proof — wallet-internal proving
during deploy balancing. Per-circuit proof rows (keyed by
`keyLocation`) are exact and are the basis of the proof assertions.

## 3. Dual-instance incident (first deploy attempt, recovered)

The first deploy attempt aborted before any spend with
`expected instance of ContractMaintenanceAuthority`. Root cause:
`board.mjs` imported the Lane E executor from its upstream path
`build/midnight-direct/executor/cabol-compact-executor/src/`, whose
bare `@midnight-ntwrk/compact-runtime` resolves via
`midnight-direct/executor/node_modules -> ../deploy/dapp/node_modules`
-> the **devnet-spike** tree, while `deployContract`/`CompiledContract`
came from the **testnet-spike** tree — two wasm class identities for
`onchain-runtime-v3@3.1.1` (both trees carry compact-runtime 0.16.0 /
compact-js 2.5.0, same versions, distinct module instances).

Fix (writes confined to this lane's dir; the upstream symlink belongs
to another campaign and was not touched): vendored the 4 executor
sources byte-identical (`cmp` clean) under
`build/midnight-preprod-g5/dapp/src/executor/` and imported
`./executor/index.mjs`, forcing one testnet-spike module instance
(verified with `require.resolve`). Executor vendored shas:

- contract.mjs `1c0ca41c…bd9e2`, descriptors.mjs `d58e1d21…ec4e1`,
  index.mjs `54648b5e…2a8ef3`, runner.mjs `7cd38de2…831c315a`

The failing attempt spent nothing (asserted client-side before
balance/submit) and is preserved as the run's only non-OK row class;
the rerun log above is the clean full cycle.

## 4. Closeout

- Proof-server container stopped AND removed
  (`docker stop` + `docker rm midnight-testnet-proof-server`;
  `docker ps -a --filter` shows no such container). Image retained.
- Wallet stopped; no background processes left by this lane.
- `grep -rnw compactc build/midnight-preprod-g5/`: hits are prose
  comments only (`zero compactc`, `compactc's …` in vendored executor
  comments); the sole child_process use is the docker-log counters.
  `command -v compactc` → absent.
- Writes: `build/midnight-preprod-g5/` + this dossier only. No dune
  invocations in this lane. `migration-ledger.json` untouched by this
  lane (the `M` flag in `git status` predates it — other session).
- No commits (per order).

## 5. File inventory (this lane)

- `build/midnight-preprod-g5/balance-check.mjs` — funding gate
- `build/midnight-preprod-g5/dapp/src/{run,board}.mjs` — cycle driver
- `build/midnight-preprod-g5/dapp/src/executor/*.mjs` — vendored Lane E
  executor, byte-identical to upstream (see §3)
- `build/midnight-preprod-g5/dapp/{node_modules,package.json}` —
  symlinks into the 2026-09-30 harness tree (read-only reuse)
- `build/midnight-preprod-g5/{pkg,zkconfig}/` — fresh direct package +
  sha-pinned layout-v2 keys
- `build/midnight-preprod-g5/evidence/` — step0-balance.json,
  g5-run.jsonl, 4 proof/preimage blobs
- `lode/critical-review/midnight-g5-preprod-direct-2026-10-02/` —
  WORK-ORDER.md (input) + this EVIDENCE.md
