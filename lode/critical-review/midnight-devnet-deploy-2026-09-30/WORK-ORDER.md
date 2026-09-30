# WORK ORDER — Midnight devnet deploy spike (Compact-managed route)

**Issued:** 2026-09-30 · **Implementor:** mus · **Controller:** this agent
**Dossier:** `lode/critical-review/midnight-devnet-deploy-2026-09-30/`

## Mission

Take `examples/midnight/privacy_bulletin_board.cabol` end-to-end to a live
deployment on a **local Midnight devnet**, using **only official Midnight
tooling** for everything downstream of the CABOL compile. Record evidence in
`EVIDENCE.md` in this dossier, to the same standard as the R12 zkir dossiers
(`../zkir-compact-toolchain-2026-09-29/EVIDENCE.md`,
`../zkir-proof-runner-adapter-2026-09-29/EVIDENCE.md`).

This is a downstream-tooling spike. It closes the last open leg of
`lode/CURRENT-LIMITATIONS.md`: transaction assembly + network submission.

## Mandated route (Compact-managed)

```
CABOL compile ──► contract.compact ──► compactc 0.31.1 ──► official artifacts
                                                              │
              midnight-js 4.0.4 + wallet-sdk 3.0.0 ◄──────────┘
                              │
                              ▼
              local devnet (midnight-node + proof-server + indexer)
                              │
                              ▼
              deploy tx → circuit calls → state readback
```

Do **not** take the direct-ZKIR route (our own `.bzkir` + proof-server
`/prove` with hand-assembled ledger-v8 envelopes). That route is documented
as requiring new work and is out of scope for this spike.

## Verified facts (do not rediscover)

- CABOL compile works today:
  `cabol compile examples/midnight/privacy_bulletin_board.cabol -o <outdir>`
  exits 0 and emits a full artifact set including real `contract.compact`
  (pragma `language_version >= 0.23`). Without a toolchain on PATH it emits a
  non-fatal `MIDNIGHT-TOOLCHAIN-MISSING` warning.
- CABOL honors env var `CABOL_MIDNIGHT_COMPACTC` pointing at a compactc
  binary (`src/midnight/backend.ml:15246`) for the toolchain handoff.
- Managed compactc installs (not on PATH):
  - `build/midnight-tools/compact-0.31.1/compactc` ← use this one
  - `build/midnight-tools/compact-0.30.0/compactc` (fallback)
  R12 Item 3 proved compactc 0.31.1 accepts this contract's Compact output
  (reference fixtures:
  `test/golden/midnight/privacy_bulletin_board/managed-reference-compact-0.31.1-ledger-8.0.2/`).
- `midnightntwrk/proof-server:8.0.3` docker image is already pulled and
  digest-verified (manifest `sha256:8e6c36c3…`). Matches all three live
  networks exactly.
- Host tooling: node v24.21.0, npm 11.19.0, docker 29.8.1, docker-compose
  present.
- Official version pins (COMPATIBILITY.md, midnight-sdk repo):
  `@midnight-ntwrk/midnight-js*` **4.0.4**, `wallet-sdk-facade` **3.0.0**,
  `ledger-v8` **8.0.3**, `onchain-runtime-v3` **3.0.0**, `compact-runtime`
  **0.15.0** (pin exact — pre-1.0), `compact-js` **2.5.0**,
  `node-zk-config-provider` / `http-client-proof-provider` /
  `indexer-public-data-provider` / `level-private-state-provider` all 4.0.4.
- Local devnet docker images: `midnightntwrk/midnight-node:0.22.3`,
  `midnightntwrk/indexer-standalone:4.0.1`, proof-server as above.
  Reference compose: the `midnight-wallet-dapp` repo compose.yml, or the
  `midnight-local-dev` ready-made stack. Local devnet ships pre-funded
  wallets.
- Docs: `docs.midnight.network/getting-started/hello-world` (deploy +
  call flow), `/getting-started/quickstart` (create-mn-app),
  `github.com/midnightntwrk/midnight-js` (README, examples).

## Contract behavior (for test assertions)

`privacy_bulletin_board.cabol` (77 lines): ledger state `BOARD-STATUS`
(0 vacant / 1 occupied) and `CURRENT-MESSAGE` (X(64)). Two entry points:

- `POST-MESSAGE(message)` — fails with `BB-POST-001` "BOARD IS OCCUPIED"
  when status=1; otherwise sets status=1, message=arg (both disclosed).
- `CLEAR-MESSAGE()` — fails "BOARD IS VACANT" when status=0; otherwise
  resets status=0, message=spaces.

## Acceptance criteria (all evidence-recorded)

1. **Compile leg:** CABOL compile exit 0 with
   `CABOL_MIDNIGHT_COMPACTC=build/midnight-tools/compact-0.31.1/compactc`;
   compactc accepts the emitted `contract.compact` with zero errors.
2. **Stack leg:** local devnet up (node + proof-server + indexer), wallet
   synced and funded (pre-funded devnet wallet is fine).
3. **Deploy leg:** deployment transaction confirmed; contract address
   recorded; initial state readback shows `BOARD-STATUS=0`, empty message.
4. **Call leg (positive):** `POST-MESSAGE` with a recognizable payload
   (e.g. `"HELLO FROM CABOL"`); readback shows status=1 and the payload.
5. **Call leg (negative):** second `POST-MESSAGE` while occupied fails with
   the occupied-board semantics; record how the failure surfaces.
6. **Call leg (reset):** `CLEAR-MESSAGE`; readback shows status=0.
7. **EVIDENCE.md:** every step with exact commands, versions, digests,
   logs, and honest failure/blocker analysis where anything did not work.

If a step cannot be made to work, stop at that step, document precisely
what failed, what was tried, and what is needed — a documented blocker is a
valid outcome; a skipped or faked verification is not.

## Boundaries

- **Write only:** `build/midnight-devnet-spike/` (untracked; `/build/` is
  gitignored) and this dossier directory. Keep the whole harness (npm
  project, node_modules, compiled artifacts, chain data) under `build/`.
  Copy the key harness scripts into the dossier for reproducibility.
- **Never touch:** `examples/**/*.uplc`, `corpus-idiomatic/`, `CLAUDE.md`,
  `src/backend/`, `src/kernel/`, `migration-ledger.json`,
  `lode/critical-review/defect-remediation-r1/`, and **no changes to
  `src/midnight/`** — if a CABOL-side defect surfaces, document it in the
  dossier; do not patch the compiler in this spike.
- **Git:** leave all commits to the controller. Do not `git add` / commit
  anything.
- **No attribution trailers** anywhere (`Co-authored-by:` etc.) — hard rule.
- **Load discipline:** check `uptime` before heavyweight steps; if 5-min
  loadavg > 40, wait for it to settle. Any `dune build` with `-j 1`.
  Prefer `make`-free direct invocation of the already-built `cabol` binary
  at `_build/default/src/cabol.exe` (verified present) — only rebuild with
  `dune build -j 1` if it is stale or missing. Stop docker containers when
  idle.
- npm registry access and docker hub pulls are expected; pin versions
  exactly as listed above and record resolved digests in EVIDENCE.md.

## Report back

When done (or blocked), report: final status per acceptance criterion
(1–7), paths to EVIDENCE.md and harness, devnet stack state (up/down),
and any CABOL-side defects observed. Controller reviews, then commits.
