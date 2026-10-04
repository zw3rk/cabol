# Lane FIX1 — EVIDENCE: MAP-OF destination classification by value type

**Date:** 2026-10-03 · **Controller:** kimi · **Implementor:** mus · **No commits.**
**Dossier:** `lode/critical-review/midnight-mapof-type-pincer-fix-2026-10-03/`
**Scratch:** `SCRATCH/midnight-mapof-pincer-fix-2026-10-03/`
**ACL:** `src/validation/type_checker.ml`,
`test/test_ox_d03_type_errors.ml`, dossier, scratch. `test_midnight.ml`
and dune files untouched (verified §5).

Implements item 1 of the DEMO proposal (GAPS 2026-10-03 HIGH pincer).

## 0. Measurement header

Host `Darwin MacBook-Air.local 25.5.0 arm64`; binary
`_build/default/src/cabol.exe` rebuilt `-j 1` with the fix (sha in
§3). Git HEAD at authoring `2b6ca1ed0` + uncommitted FIX1 diff
(2 files); **at close HEAD `5c10e0c71`, which contains the Lane
DEMO record `fc2a4c785` and the gap-closure-session sweep
`2a780be7d` that committed the FIX1 diff verbatim (§5c
provenance; NOT user-authored — broad `git add` by the concurrent
session)** — FIX1 is
no longer uncommitted; it is HEAD code reached by the suite runs
below. Direct route = default backend. Gate tools absent
(environmental `MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED` on every
run — omitted from verdicts below).

## 1. The fix (one arm)

`src/validation/type_checker.ml`, `classify_data_desc`: inside the
usage-fallthrough arm, BEFORE the PIC-less fallthrough, when
`desc.map_of = Some { value_type }`, classify by value type:
`MapInteger → Numeric`, `MapData → RawData`, `MapBytestring →
Alphanumeric`. Non-map decls: byte-identical behavior (arm only
fires on `map_of = Some`; MAP-OF decls previously all fell through
to Alphanumeric).

**Placement note (deliberate, within WO scope):** explicit usage
arms above still win, preserving the corpus
`USAGE DATA MAP-OF ...` combos' current RawData classification
(`USAGE DATA MAP-OF BYTESTRING TO DATA` agrees either way;
`USAGE DATA MAP-OF DATA TO INTEGER` in corpus CU files keeps
RawData instead of flipping to Numeric). All WO-required cases are
bare MAP-OF and behave identically under either placement. No
corpus decl combines MAP-OF with PIC (grep-verified 2026-10-03).

## 2. Regression tests (deliverable)

`test/test_ox_d03_type_errors.ml`: MAP-OF fixture (UPLC target,
working-storage maps — checker is target-agnostic) + 2 suite
entries, checker-level only (CPS/UPLC lowering of maps out of
scope; CLI evidence is this dossier's transcripts):

- clean (zero issues): INTEGER-map MOVE literal, MOVE variable,
  ADD; DATA-map MOVE RawData var; BYTESTRING-map MOVE alpha var.
- exact: DATA-map ADD → exactly `TYPE003` (not the pincer's
  TYPE001; arithmetic on raw Data still refuses — backend agrees
  via MIDNIGHT-MAP-002); alpha MOVE into INTEGER-map → exactly
  `TYPE003` (fix classifies, not silences).
- retained: existing `numeric-to-alpha-move` (non-map PIC X →
  TYPE004) untouched and green.

Focused results: `test_ox_d03_type_errors.exe` 8/8 OK (6 existing
+ 2 new); `test/test_validation.exe` 21/21 OK. (WO names
`test/validation/test_validation.exe` — no such path; the real
executable is `test/test_validation.exe`.)

## 3. CLI before/after transcripts (verbatim)

BEFORE = pre-fix binary, same HEAD (Lane DEMO probes 2026-10-03,
`lode/critical-review/midnight-ledger-loop-demo-2026-10-03/EVIDENCE.md`
§1). AFTER = post-fix binary (this lane).

### 3a. `test/golden/midnight/map_insert_abi/map_insert_abi.cabol`

BEFORE (exit 1, no artifacts):
`test/golden/midnight/map_insert_abi/map_insert_abi.cabol:20:4: error: [TYPE004] MOVE: numeric source to alphanumeric destination`

AFTER (exit 1 = environmental gate ONLY; zero other diagnostics;
artifacts written to `SCRATCH/midnight-mapof-pincer-fix-2026-10-03/after-golden/`):
circuit `update_balance`: `officialTextCandidateReady: True`,
`officialIrSourceJsonCandidateReady: True`, scopeBlockers `[]`,
irBlockers `[]`. **The shipped golden fixture now promotes to
Ready** (trusted artifacts still need gate tools — candidacy, not
keygen, is what this fix unblocks).

### 3b. DEMO `literal-probe.cabol` (`MOVE 1 TO BALANCES(ACCOUNT-KEY)`)

BEFORE (exit 1, no artifacts):
`.../literal-probe.cabol:14:4: error: [TYPE004] MOVE: numeric source to alphanumeric destination`

AFTER (exit 1 = gate only; zero other diagnostics):
`officialTextCandidateReady: True`,
`officialIrSourceJsonCandidateReady: True`, both blocker lists `[]`.

### 3c. DEMO `add-probe.cabol` (`ADD 1 TO DATA-MAP(ACCOUNT-KEY)`)

BEFORE (exit 1, no artifacts):
`.../add-probe.cabol:14:4: error: [TYPE001] ADD: operand is alphanumeric, expected numeric`

AFTER (exit 1, verbatim):
`.../add-probe.cabol:14:4: error: [TYPE003] ADD: operand is raw Plutus Data, expected numeric`
— TYPE001 gone as required; the remaining TYPE003 is the honest
refusal (arithmetic on raw Data; backend agrees via
MIDNIGHT-MAP-002).

### 3d. DEMO v1 loop (`MOVE TOTAL TO BALANCES(IDX)` in 1..4 loop)

BEFORE (exit 1, no artifacts):
`.../r7_ledger_map_loop.cabol:20:8: error: [TYPE004] MOVE: numeric source to alphanumeric destination`

AFTER (exit 1; front-end passes; verbatim backend errors ×4, once
per unrolled iteration at 20:8):
`error: [MIDNIGHT-MAP-001] BALANCES lookup: key must be BYTESTRING / Bytes<32>, but found Uint`
— i.e. DEMO v2 state on the INTEGER map, exactly as predicted. The
pincer is broken at the front-end layer; remaining failures are the
DEMO items 2–3 (key typing, duplicate wire), out of this lane's scope.

Post-fix binary sha256:
`a71d5a48182b55b55888eaf1fffdc63a756bfba0d259cb0732cc44a2f95135ab`.

## 4. Cross-line smoke (WO item 4)

Corpus survey 2026-10-03: all 31 MAP-OF declarations in
`examples/corpus-idiomatic/` carry `USAGE DATA` (20×
`MINT-VALUE ... TO DATA`, 4× `WITHDRAWALS ... TO INTEGER`, etc.;
zero bare MAP-OF). By the §1 placement, `Some Data` matches the
usage arm before the new code is reachable — UPLC-line impact is
nil by construction.

Empirical parity: `CU-088-linked-list.cabol` compiled with the
pre-fix binary (`/tmp/fix1-prefix` worktree at HEAD, since
removed) and the post-fix binary: both exit 1 with byte-identical
`error: [CABOL-SYNTAX-ERROR] ...:236:36` (parse precedes checking;
stderr identical modulo the path prefix of my own invocation).
9 corpus MAP-OF files probed, all fail at parse pre-existing —
none reaches the changed code on either binary. Verdict parity
holds.

## 5. Full-suite tabulation + ACL + provenance (close)

### 5a. Suite verdict: FAILED pre-existing, FIX1 exonerated

`dune test -j 1` at HEAD-with-FIX1 (controller tree, sequential):
exit 1. Seven failing suites; six re-run individually, all FAILED,
all pre-existing. Counts below are honest per-exe OUnit tallies
(`Errors` = unexpected exceptions, `Failures` = assertion fails).

| exe | base `fc2a4c785` (no FIX1) | base+FIX1 same path | HEAD ctrl tree |
|---|---|---|---|
| `test_constant_provenance` (10 cases) | 4 Errors | **4 Errors** | 2 Failures |
| `test_cps_producer_seams` (18 cases) | 11 Errors | **11 Errors** | 6 Errors |
| `test_threshold_v2` (19 cases) | 4 Failures | **4 Failures** | 1 Failure |
| `test_flagship_envelope` (16 cases) | 1 Failure | **1 Failure** | 1 Failure |
| `test_a4g_fc05_residual` (20 cases) | 1 Failure | **1 Failure** | 1 Failure |
| `test_blaster_theorem_keywords` (7 cases) | 1 Failure | **1 Failure** | 1 Failure |
| pc03 (`test_midnight` pc03-file, 7th) | not re-run | not re-run | 1 Failure (skip-fail) |

Method: base runs in a clean `fc2a4c785` worktree; same-path runs
in `/tmp/fix1-prefix3` = `fc2a4c785` + the two FIX1 files copied
in, rebuilt `-j 1`, `OUNIT_RUNNER=sequential`, same `dune exec`
invocations. Decision column is base vs base+FIX1 at the SAME
path: **six of six byte-identical tallies — FIX1 flips zero
outcomes.** The controller-tree column differs because these
suites are path/order-sensitive (proven: base and base+FIX1 agree
with each other at one path while both differ from the controller
path); that sensitivity is itself pre-existing, not a FIX1
artifact. Representative failure text (all environmental /
unrelated to `classify_data_desc`): `cabal: executable not found`
(constant_provenance), `Path ... does not exist` (cps_seams),
envelope/proof-revision mismatches — none touches MAP-OF or the
checker. pc03 7th-suite failure is a skip-fail line in the full
run, likewise unreachable from the changed arm (§4 parity).

### 5b. ACL audit

`git status` at close: zero modified tracked files. FIX1's two
files reached HEAD via the sweep (§5c), not via controller commit.
Dossier + scratch new-only (`??` entries). No backend files
touched; STOP conditions never triggered. `test_midnight.ml` and
dune files untouched.

### 5c. Provenance: the `2a780be7d` sweep

Commit `2a780be7d` (15:38 +0900, subject `gap-closure(w1-review):
re-gate findings`) swept the controller's uncommitted FIX1 diff
into HEAD verbatim alongside its W1-review file:
`src/validation/type_checker.ml` (+31/−12, the §1 `desc.map_of`
arm with its FIX1 comment) and `test/test_ox_d03_type_errors.ml`
(+87, the §2 `map-of destinations classify by value type` /
`map-of mismatches refuse precisely` tests). **Correction
(2026-10-03): this sweep was NOT user-authored — it is the
concurrent gap-closure session committing with a broad `git add`
that picked up the lane's uncommitted files (the `Moritz
Angermann` author line is the shared git identity).** Content
verified verbatim via `git show 2a780be7d` (diff text matches the
authored FIX1) and `git merge-base --is-ancestor` (sweep is an
ancestor of close-HEAD `5c10e0c71`). History kept as-is;
provenance noted here. Controller made no commit; the sweep is
the integration event.
