# Lane PERF — EVIDENCE: measured direct vs compact-managed route comparison

**Date:** 2026-10-03 · **Controller:** kimi · **Implementor:** mus · **No commits.**
**Dossier:** `lode/critical-review/midnight-route-perf-compare-2026-10-03/`
**Scratch:** `SCRATCH/midnight-perf-2026-10-03/` (scripts, CSVs, TSV, partials)

## 0. Measurement header (applies to every FRESH datum)

- Host: `Darwin MacBook-Air.local 25.5.0 Darwin Kernel Version
  25.5.0: Tue Jun 9 22:28:17 PDT 2026; root:xnu-12377.121.10~1/RELEASE_ARM64_T8142 arm64`
- Binary: `_build/default/src/cabol.exe` (`dune build -j 1`).
  Phase 1 spans THREE binary shas (mid-lane FIX1/2/3 commits; each
  chunk labels its sha in the clean CSV):
  `3ef691da…bd22a` (16,773,800 bytes; bboard 5/5 + until runs
  1,4,5), `a71d5a48…135ab` (FIX1; until runs 6,7),
  `e4c481b3…dabf7d` (FIX1+2+3; varying/if_defer/tally/replacing
  20/20). All three FIX arms are unreachable on these circuits'
  success paths (mapless; no OCCURS tables; no semantic errors —
  error-path-only changes), so cross-sha timing comparison stands;
  per-chunk shas are recorded regardless.
- git HEAD at measurement: `2b6ca1ed0` (branch
  `integration/corpus-idiomatic-translation-20260917`; Lane B
  `486510848` is HEAD~2, in-history; `src/`+`test/` tree clean)
- Fresh binaries invoked directly, never two concurrent dune invocations.

### Environmental facts (recorded, not worked around)

- `compact`/`compactc`: NOT on PATH; `CABOL_MIDNIGHT_COMPACT` and
  `CABOL_MIDNIGHT_COMPACTC` unset. Managed route = IR + Compact
  source emission only (`MIDNIGHT-TOOLCHAIN-MISSING`).
- Direct-route gate tools (`CABOL_MIDNIGHT_OFFICIAL_ZKIR`,
  `..._OFFICIAL_SERIALIZER`, `..._PROOF_RUNNER`,
  `..._SERIALIZER_TOOL`): all unset. Direct compiles FAIL CLOSED
  (exit 1, `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED`); wall times
  below are time-to-fail-closed, and no fresh trusted ZKIR/keys
  could be produced. All trusted-artifact sizes are cited-layout
  measurements (§2).
- Proof server `127.0.0.1:6300/check`: http=000 (down, no docker
  containers). Indexer `127.0.0.1:8088`: http=000. Latency and
  re-query cells are cited (§3, §4).
- Load discipline: batches gated on 5-min load < 40; Phase 1 uses a
  stricter per-cell gate (1-min load at run start < 40, recorded
  per cell). Two full-matrix attempts aborted on mid-batch host
  spikes (bendano-worktrees batches, unrelated project); partials
  preserved in scratch as appendix, excluded from medians.

### Legend

- **[FRESH]** measured 2026-10-03 on this host (command recorded).
- **[CITED]** from the named dossier path + section, or byte counts
  re-measured now over archived `build/` trees (artifact vintage
  cited; bytes + SHA256 re-verified now; both `SHA256SUMS` files
  re-verify OK — §2).

## 1. Compile wall time [FRESH direct-to-fail-closed + probe; CITED managed]

Command shape (direct):
`_build/default/src/cabol.exe compile examples/midnight/<c>.cabol -o <dir>`
Command shape (managed probe): same +
`--midnight-backend compact-managed-zkir`.

### 1a. Direct route, 5 runs x 6 circuits [FRESH — COMPLETE 30/30]

Status: **30/30 clean cells banked** (per-cell load1 < 40 gate).
Medians computed ONLY over clean cells. Full CSV with per-cell
loads, chunk markers, binary shas, and in-place `# dropped`
records:
`SCRATCH/midnight-perf-2026-10-03/phase1-direct-clean.csv`.

| circuit | exit | n clean | min (s) | median (s) | max (s) | load1 range | binary |
|---|---|---|---|---|---|---|---|
| privacy_bulletin_board | 1 (fail-closed) | 5/5 | 0.841 | 1.597 | 2.158 | 23.2–25.6 | 3ef691da |
| r7_dyn_until | 1 (fail-closed) | 5/5 | 72.865 | 99.515 | 157.982 | 18.2–39.1 | 3ef691da + a71d5a48 |
| r7_dyn_varying | 1 (fail-closed) | 5/5 | 184.951 | 203.752 | 289.802 | 20.3–39.1 | e4c481b3 |
| r7_dyn_if_defer | 1 (fail-closed) | 5/5 | 319.580 | 379.962 | 465.218 | 26.6–33.2 | e4c481b3 |
| r7_inspect_tally | 1 (fail-closed) | 5/5 | 1.135 | 1.243 | 2.257 | 26.7–27.3 | e4c481b3 |
| r7_inspect_replacing | 1 (fail-closed) | 5/5 | 1.265 | 1.347 | 1.616 | 26.8–28.2 | e4c481b3 |

Honesty notes:
- All direct exits are 1 (gate fail-closed, §0) — wall time is
  time-to-fail-closed, NOT time-to-trusted-artifacts.
- Load sensitivity is large even sub-gate: `r7_dyn_until` ran
  53–66 s at load ~10 (attempt-1, batch-gated only, appendix) vs
  73–158 s at load ~18–39 (clean cells). The per-cell load column
  carries this; REPORT caveats it. `r7_dyn_varying` spans
  185–290 s across load 20–39 — same effect.
- Appendix (excluded from medians):
  `phase1-direct-attempt1-partial.csv` (13 cells, no per-cell load;
  includes the 1046 s contention-contaminated `r7_dyn_varying/run3`),
  `phase1-direct-attempt2-partial.csv` (13 cells with load1; 5
  salvaged above, 8 contaminated), plus 8 in-place `# dropped`
  chunk cells (load1 41.7–101.4) recorded in the clean CSV itself.
- Three binaries across the matrix (§0 header); all FIX arms
  unreachable on these circuits' timing paths.

### 1b. Managed route availability probe [FRESH datum + ENVIRONMENTAL verdict]

```
_build/default/src/cabol.exe compile \
  examples/midnight/privacy_bulletin_board.cabol \
  --midnight-backend compact-managed-zkir \
  -o SCRATCH/midnight-perf-2026-10-03/phase1-managed-probe/bboard-managed
EXIT=0 WALL=0.567s
warning: [MIDNIGHT-TOOLCHAIN-MISSING] Compact toolchain not found on
PATH; emitted Midnight IR and Compact source only.
```

Verdict: managed COMPILE (compactc invocation) unavailable on this
host — no fresh managed timing matrix. The 0.567 s datum is
CABOL-side IR + Compact emission only, not a managed compile.

### 1c. Managed compile timings [CITED]

Source: `lode/critical-review/midnight-r7-followup2-compact-typing-2026-10-01/EVIDENCE.md`
§4c (corpus sweep, compactc 0.31.1 `--skip-zk`, `timeout`-bounded) + §5
(depth wall). Host/date: see that dossier's header (2026-10-01 run).

| input | compactc result |
|---|---|
| 10 non-loop corpus families incl. privacy_bulletin_board, pure_hash_commitment | exit 0, ~0.25 s each (10/10) |
| r7_dyn_varying, r7_dyn_until, r7_dyn_if_defer (512-unrolled) | **timeout 120 s, no output (3/3)** |
| until-pattern N=10 | exit 0, 0.31 s |
| until-pattern N=20/30/50 | timeout 60–300 s, no output |
| varying-pattern N=10 | exit 0, 63 s |
| R7 until full (512), full compile (no `--skip-zk`) | timeout 150 s, empty output dir |
| R7 until full, casts removed (type-correct control) | timeout 120 s — wall is NOT the casts |

Known wall: `lode/CURRENT-LIMITATIONS.md` §8 (compactc depth wall
OPEN, upstream). Managed compiles of the 512-unrolled R7 families
are EXPECTED to time out; the WO's 120 s cap was not needed (no
compactc to invoke).

## 2. Artifact sizes [CITED trees, bytes+SHA256 re-measured 2026-10-03]

Full inventory (420 rows):
`SCRATCH/midnight-perf-2026-10-03/phase2-inventory.tsv`
(`tree, path, bytes, sha256` + per-tree KB totals).
Generator: `phase2-inventory.sh` (read-only over `build/`).
Checksum re-verification 2026-10-03:
`build/midnight-direct/layout-v2/SHA256SUMS` 9/9 OK;
`build/midnight-direct/layout/SHA256SUMS` 8/8 OK.

**Taint warning (from
`lode/critical-review/zkir-ir20-compat-2026-09-30/EVIDENCE.md`
§Task-2):** `minor0/bboard/{zkir,keys}/` are COMPACTC-MANAGED
artifacts (compactc was on PATH for that run), NOT CABOL-direct.
Verified now: their bytes are identical to
`parity/compact-out/{zkir,keys}/` (prover 2817421/2817680, bzkir
279/242, zkir 4662/3963). Tables below label them managed.

### 2a. Bulletin board per-circuit artifacts, by route (bytes)

| circuit | route/era | zkir JSON | .bzkir | .prover | .verifier | source tree |
|---|---|---|---|---|---|---|
| post_message | managed (compactc 0.31.1) | 3963 | 242 | 2817680 | 2119 | `parity/compact-out` = `minor0/bboard/{zkir,keys}` |
| clear_message | managed (compactc 0.31.1) | 4662 | 279 | 2817421 | 2119 | same |
| post_message | direct, G4-era (transcript) | 5868 | 350 | 2817872 | 2119 | `shape/*.new.*` = `layout-v2` keys/bzkir |
| clear_message | direct, G4-era (transcript) | 7600 | 449 | 2817749 | 2119 | same |
| post_message | direct, minor-1 (default) | 2029 | 159 | — (keys minor-0) | — | `minor1/bboard` |
| clear_message | direct, minor-1 (default) | 2705 | 199 | — | — | `minor1/bboard` |
| post_message | direct, minor-0 (flag) | 2029 | 150 | (see G4 keys) | (see G4 keys) | `minor0/bboard/direct-zkir/official-text` |
| clear_message | direct, minor-0 (flag) | 2705 | 190 | (see G4 keys) | (see G4 keys) | same |

Key cross-checks: layout-v2 verifier shas `defe80d0…`/`91638395…`
match the G5 full-cycle VK pins
(`midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md` §1); G4 proof
shas `6deebe6c…`/`ee86ac26…` match
`midnight-direct-fullcycle-2026-10-01/EVIDENCE.md` §3.

### 2b. Pure-hash-commitment (`commit`) artifacts

| route/era | zkir JSON | .bzkir | .prover | .verifier | source tree |
|---|---|---|---|---|---|---|
| direct, G4-era | 1006 | 82 | 2817097 | 2119 | `shape/` + `layout-v2/phc` |

### 2c. R7 512-unrolled artifacts [CITED, dossier-measured]

Source: `lode/critical-review/midnight-onchain-r7-native-2026-10-02/EVIDENCE.md`
§1 (keys `build/midnight-r7-guard-range/keys/`, controller-verified;
fresh `zkir compile` re-run reproduces all three byte-identically):
`r7_dyn_until`: bzkir **25103 B**, prover **16914526 B** (~16.9 MB),
verifier **1351 B**; k=16, rows=48229. Renamed to `run.*` in
zkconfig: bzkir `95f8a2ce…`, prover `29d6ee40…`, verifier
`483f59e3…`. (Managed R7: no artifacts exist — compactc times out, §1c.)

### 2d. Proof blobs [CITED trees, re-measured]

| proof | bytes | sha256 (short) | source |
|---|---|---|---|
| G4 post_message prove | 4508 | `6deebe6c…` | `build/midnight-direct/g4/evidence/g4-post_message.prove.bin` |
| G4 post_message preimage | 245 | `758b22e3…` | same dir |
| G4 clear_message prove | 4508 | `ee86ac26…` | same dir |
| G4 clear_message preimage | 272 | `7deabe5c…` | same dir |
| G5 post_message prove [CITED dossier] | 4508 | `183ca02d…1b32a` | g5-preprod-direct §2 (blob in `build/midnight-preprod-g5/evidence/`, not inventoried) |
| G5 clear_message prove [CITED dossier] | 4508 | `02cb8007…86ce9` | same |
| Lane P compact prove [CITED dossier] | 4508 | `cc43ced1…` | midnight-direct-proving §2 |

All observed proofs are exactly 4508 bytes with the
`midnight:proof-versioned:` magic, both routes.

### 2e. Full package trees (KB on disk)

| tree | KB | contents |
|---|---|---|
| `pkg-real/privacy_bulletin_board` | 16044 | full direct package (G5: fresh package OFFICIALTEXT-IDENTICAL to pkg-real) |
| `pkg-real/pure_hash_commitment` | 6784 | full direct package |
| `parity/compact-out` | 5576 | managed compactc output (keys+zkir+contract) |
| `parity/direct-pkg` | 16044 | full direct compile tree (= pkg-real bboard size — same shape) |
| `minor0/bboard` | 9844 | direct compile tree (minor-0) + managed zkir/keys subdirs (taint §2) |
| `minor1/bboard` | 4256 | direct compile tree (minor-1) |
| `layout-v2/{bboard,phc}` | 5520 + 2760 | keys + bzkir only (deploy inputs) |

## 3. Proof-server latency [ALL CITED — server down]

Server `midnightntwrk/proof-server:8.0.3`
(`sha256:8e6c36c3…`, port 6300) unreachable 2026-10-03 (http=000,
§0). No fresh `/check` or `/prove` timings.

| circuit | /check | /prove | proof | source |
|---|---|---|---|---|
| bboard post_message (G4, 8.0.3) | 12 nulls, 10 ms | 1992 ms | 4508 B `6deebe6c…` | `midnight-direct-fullcycle-2026-10-01/EVIDENCE.md` §3 |
| bboard clear_message (G4, 8.0.3) | 15 nulls, 30 ms | 2552 ms | 4508 B `ee86ac26…` | same |
| bboard post_message (Lane P, compact bzkir+keys) | 200, 0 failed instrs | 200, 4508 B `cc43ced1…`, **4.0 s** | 4508 B | `midnight-direct-proving-2026-09-30/EVIDENCE.md` §2 |
| bboard post_message (Lane P, re-derived IR + G1 prover) | — | **400** (1.4 s, structural) | — | same (negative datum) |
| bboard full cycle (G5 direct, 8.0.3) | counters only (check 2→2 on negative = zero server contact) | per-circuit prove attributed, no ms | 4508 B ×2 | `midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md` §2; elapsed 83 s wall full run |
| r7_dyn_until call (Lane 3, 8.0.3) | **400** `Public transcript input mismatch` (stateless unprovable) | (gated) | — | `midnight-onchain-r7-native-2026-10-02/EVIDENCE.md` §§2–3 (negative datum) |
| managed full run (testnet spike) | (local container, no per-call ms) | (same) | — | `midnight-testnet-deploy-2026-09-30/EVIDENCE.md` §8; `SPIKE_EXIT=0` in 83 s |

Caveats carried from the sources: G4 wallet-side zswap balancing
issues unattributed extra `/prove`s (fullcycle §3 counters note);
G5 cumulative counters include pre-run wallet proving (g5 §2
counter caveat). Per-circuit keyed rows are the exact data.

## 4. On-chain costs [ALL CITED — no new submissions; indexer unreachable]

Indexer `127.0.0.1:8088` unreachable 2026-10-03 (http=000): no
re-query performed; all cells dossier-cited. Honest finding: **no
dossier records exact per-leg fees or tx byte sizes.** Dust deltas
are upper bounds (accrual exceeds spend); one leg shows a preprod
fee-display quirk (`paidFees 1`).

### 4a. Managed route — testnet-deploy spike (privacy_bulletin_board)

Source: `lode/critical-review/midnight-testnet-deploy-2026-09-30/EVIDENCE.md`
§8 (AC4–AC5 GREEN; full log `logs/06-spike-run.log`, `SPIKE_EXIT=0`
in 83 s; JSONL `harness/spike-run.jsonl`).

| leg | tx | block | readback | fee/size |
|---|---|---|---|---|
| deploy | `003ac3f9…ebf662` | 2772845 | status 0, empty | not recorded |
| POST `HELLO FROM CABOL` | `0098ba45…0a455` | 2772849 | status 1, round-trip, author `3c748f9c…4a8a7` | not recorded |
| POST negative (BB-POST-001) | — (client-side throw, no chain tx) | — | unchanged | 0 (no tx) |
| CLEAR | `00922f6a…3dfc5` | 2772853 | status 0, empty, zeroed | not recorded |

Contract `24aa6df2…6ac13f`. Proofs via local proof-server
container. Full hashes in the dossier.

### 4b. Direct route — G5 preprod full cycle (privacy_bulletin_board)

Source: `lode/critical-review/midnight-g5-preprod-direct-2026-10-02/EVIDENCE.md`
§§0–2 (PASS, `SucceedEntirely` all legs; `g5-run.jsonl` 25 rows;
elapsed 83 s wall; git HEAD `c45461eae`; zero compactc).

| leg | tx | block | readback | fee/size |
|---|---|---|---|---|
| deploy | `0099242a…8c284` | 2796106 | status 0, empty | dust upper bound only (dust after `5900488579999993993`, accrual exceeds fees) |
| POST `HELLO FROM CABOL` | `00895d0b…5072` | 2796110 | status 1, author matches managed+G4 | same upper bound |
| POST negative (BB-POST-001) | — (failed assert, zero server contact: check 2→2, prove 3→3) | — | unchanged | 0 (no tx) |
| CLEAR | `001f1747…0510` | 2796114 | status 0, empty, zeroed | same upper bound |

Contract `6b7b1b6d…46cf`. Both VKs match 3-way
(deploy/indexer/zkconfig). Proofs 4508 B ×2 (§2d).

### 4c. Direct route — R7 512-unrolled native (r7_dyn_until, STOP)

Source: `lode/critical-review/midnight-onchain-r7-native-2026-10-02/EVIDENCE.md`
§§0–2 (deploy green `SucceedEntirely`; call blocked at `/check`
400 — stateless unprovable on 8.0.3; `r7-run.jsonl` 12 rows).

| leg | tx | block | readback | fee/size |
|---|---|---|---|---|
| deploy | `003762e7…a79f73` | 2800696 | visible on indexer; VK 3-way match | `paidFees/estimatedFees 1` (preprod fee-display quirk, same class as G5); dust upper bound (`7065019534999991991`, accrual exceeds 2-deploy spend) |
| orphan deploy-probe (mid-diagnosis) | `00006ba2…f30` | — | — | dust only |
| call | BLOCKED (`/check` 400 `Public transcript input mismatch`) | — | — | not spent (not attempted beyond the 400) |

### 4d. Cost comparison (honest)

| leg | managed (testnet spike) | direct (G5) | direct R7 (Lane 3) |
|---|---|---|---|
| deploy fee | not recorded | dust-upper-bound | quirk `1` + dust-upper-bound |
| POST fee | not recorded | dust-upper-bound | n/a (blocked) |
| CLEAR fee | not recorded | dust-upper-bound | n/a |
| tx byte sizes | not recorded | not recorded | not recorded |
| proofs on the wire | (local proofs, sizes n/r) | 4508 B ×2 | — |

No fee/size advantage can be claimed for either route from existing
evidence. What IS comparable: legs-per-run (3 chain txs each for the
bboard cycle), blocks-to-finality (same-run seconds — both runs
83 s wall end-to-end, coincidence of harness pacing, not a
throughput claim), and proof bytes on the wire (4508 B both routes).

## 5. Route-semantics caveat (read before comparing)

Measured 2026-10-03 from the archived trees (§2 inventory):

| artifact | `version` | `num_inputs` | instructions |
|---|---|---|---|
| managed compactc post_message.zkir | {2, 0} | 3 | 81 |
| direct G4-era post_message ir-source (≈ `shape/*.new`, `parity/direct-pkg`, `layout-v2` keys) | {2, 0} | 3 | 130 |
| direct minor-0 post_message ir-source (`minor0/.../official-text`) | {2, 0} | 6 | 43 |
| direct minor-1 post_message ir-source (`minor1/...`, current default) | {2, 1} | 6 | 43 |

Consequences:
1. **IR minor is not the only axis.** Minor-0-vs-minor-1 direct is
   the version field only (43 vs 43 instructions — matches
   `zkir-ir20-compat` §Task-2). But G4-era direct (transcript path:
   3 inputs, 130 instrs) vs minor-era direct (6 inputs, 43 instrs)
   are DIFFERENT CIRCUIT SHAPES — sizes across eras are not
   comparable, same route or not.
2. **The WO's one-liner needs correcting:** managed emits IR 2.0,
   but direct emits 2.0 under `CABOL_MIDNIGHT_IR_MINOR=0` (G5's
   deployed package: `irMinorVersion 0`) and 2.1 by default
   (r7-native §1). "Direct = v2.1" is true only of the default flag
   state. Every size cell above carries its tree so the minor can
   be re-derived; never compare a 2.0 cell with a 2.1 cell as a
   route claim.
3. **Managed R7 cells do not exist** (compactc times out — §1c),
   so no managed-vs-direct size comparison is possible for the R7
   families at all.
4. Compile-time cells (§1a) are time-to-fail-closed (no gate
   tools), NOT time-to-trusted-artifacts; managed §1c cells are
   compactc-only times on another host/date. Cross-column timing
   comparison is indicative at best — REPORT states this.

## Appendix A. Raw commands

Phase 1 matrix:
`SCRATCH/midnight-perf-2026-10-03/phase1-matrix.sh` (full),
`phase1-chunk.sh <circuit> <n> <startidx>` (chunked top-up).
CSVs: `phase1-direct-clean.csv` (reported),
`phase1-direct-attempt1-partial.csv`,
`phase1-direct-attempt2-partial.csv` (appendix).
Managed probe logs: `phase1-managed-probe/{stdout,stderr}.log`.
Smoke logs: `phase1-smoke/{stdout,stderr}.log`.

Phase 2 inventory: `phase2-inventory.sh` →
`phase2-inventory.tsv` (420 rows). Checksum re-verification
commands in §2 preamble.

Probes (all 2026-10-03, this host):
`command -v compactc` → absent; `command -v compact` → absent;
`curl -m 5 http://127.0.0.1:6300/check` → http=000;
`curl -m 5 http://127.0.0.1:8088/` → http=000;
`docker ps` → no containers.

## Appendix B. Load ledger (Phase 1)

- Phase 0 probe: 31.85 / 37.49 / 24.79 (gate < 40: PASS).
- Attempt-1 batch start: 8.83 / 13.65 / 18.88 (PASS); aborted at
  ~61.98 / 85.94 / 75.60 (13/30 cells).
- Attempt-2 batch start: 23.24 / 25.38 / 40.56 (PASS); aborted at
  ~59.73 / 74.20 / 72.76 (13/30 cells).
- Chunked top-ups (all gated 5-min < 40 at fire, per-cell
  load1 < 40 to bank): until×2 (2/2 clean); varying×5 (4/5, run3
  dropped 54.0) + ×1 shortfall (clean); if_defer×5 (1/5, spike)
  + ×4 shortfall (1/4, spike) + ×3 shortfall (3/3 clean);
  tally×5 (5/5 clean); replacing×5 (5/5 clean). 8 dropped cells
  recorded in place. Resume ledger:
  `SCRATCH/midnight-perf-2026-10-03/RESUME.md`.
