# CABOL Implementation State

> **Living snapshot — 2026-08-22 re-trim (DEBT AUDIT-M2 relapse fixed).**
> This file carries the feature/status matrix, the corpus/suite snapshot,
> conventions, and recently-shipped highlights only. It had regrown to
> ~10,000 lines of dated Blaster/Midnight narrative since the 2026-06-17
> AUDIT-M2 trim; that narrative duplicates `git log` and buries the status,
> so it was removed again. For per-commit detail use `git log` and the
> `lode/SESSION-*.md` handoff docs; `lode/ROADMAP.md` tracks deferred work;
> `lode/GAPS.md` / `lode/DEBT.md` track open items; family readiness lives
> in `lode/language-family/LANGUAGE-READINESS.md`.

## Current state (2026-08-23)

- **Compiler pipeline:** CABOL source → parser → AST → CPS transformation →
  `compile_from_cps` → UPLC + `uplc.map` sourcemap. **Single lowering path**
  (the `CABOL_LEGACY_COMPILE=1` parallel pipeline was removed 2026-08-21);
  backend diagnostics run on every compile.
- **All six Plutus V3 script purposes** are wired end-to-end: SPENDING,
  MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING.
- **Language surface:** MAP-OF declarations / MAP-NAME(KEY) lookup /
  PERFORM VARYING K,V IN MAP iteration, Constr pattern matching
  (`EVALUATE MATCHING WHEN CONSTR N … WHEN OTHER`), the generic Data
  destructuring CALL family (`data-constr-tag`,
  `data-constr-field-{int,bytes,data}`), and BLS12-381 / ed25519 / secp256k1
  signature primitives via FUNCTION syntax. See the matrix below for the
  full feature inventory.
- **Interval semantics are Plutus-correct (2026-08-21):** upper bounds are
  exclusive in `before`, and the Interval closure booleans are honored
  end-to-end (kernel, CPS, residual walks).
- **Reference evaluator (`eval_reference`):** full builtin arity table plus
  the division family with Haskell `div`/`mod` semantics
  (floor + sign-of-divisor, matching UPLC `DivideInteger`/`ModInteger`) and
  bitwise/bytes/hash builtins; unsupported crypto builtins are named, not
  silent `-1`.
- **Purpose gating:** `Backend_input.purpose` is load-bearing — `residual_c01`
  is gated and `purpose_gate` fails closed (2026-08-21).
- **Source maps:** unambiguous module names after the 2026-08-21 rename
  (writer in `uplc/`, reader in `backend/`); the dead `common/` map systems
  and the orphan `named_debruijn.mli` were deleted (binder-discipline gap
  recorded as DEBT-SUB1).
- **Scratch dirs:** `SCRATCH/` is gitignored (2026-08-21); no product receipt
  in `lode/` depends on untracked scratch paths.
- **Language family:** PasCard / AdaBasic / Karda / CardaLog all lower
  through the same substrate (`cabol.kernel` + `cabol.backend`); current
  readiness, claim boundaries, and suite counts live in
  `lode/language-family/LANGUAGE-READINESS.md`.
- **Blaster formal corpus:** 0/24 currently product-closed. All 24 prior proof
  receipts bind older CABOL source hashes and predate the sealed v2 proof-log
  provenance boundary. The machine registry classifies them as stale historical
  evidence. Editing a legacy top-level `cabolHash` cannot make one current; only
  a fresh stamped proof run can create a current receipt. A current v2 receipt
  also requires a fresh Theorems object and the eligible runner's terminal
  completion record from the same bounded log. It seals every manifest proof
  input and each post-patch dependency source tree. Failed attempts are archived
  separately and never overwrite the canonical Valid receipt. Evidence accepts
  only the exact current-flake Nix proof-tools output. Nix vendor path locks are
  sealed as final source trees bound to the manifest-declared pins.
- **Midnight/ZKIR:** second compiler target; S7 release-readiness inventory
  all-Green as of 2026-09-30 (R12/R13; condensed status + readiness record
  below).

## Midnight product integration (2026-10-03)

The new captured `678d6bbb2` compiler now builds successfully as
`wq1vhb4khiwjgfbx2nlpz190a74hf6rk`. Its exact wrapper and compiler digests
are recorded. It passes 11 installed runtime checks, 12 automatic compile/bundle steps,
six SDK composition checks and 18 replay steps with three real proofs.
Its fresh devnet cycle passes 42 steps, five distinct confirmed transactions,
nine reads and three later status/resume observations. Older results keep
their compiler identity.



The product workflow is being assembled on
`midnight/product-controller-20261003`; the installed build and offline
compile/check gates pass. Real local proofs also pass for the board and scalar
contracts. The isolated devnet gate passes; preprod remains unqualified. The detailed current record is
`lode/MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json`. Earlier spike receipts below
retain their original scope and names.

The canonical default backend is `direct-zkir`. The old selector
`official-direct-zkir` and serializer flag remain deprecated input aliases.
Ordinary product compilation publishes an immutable checked bundle and reports
`proofVerified: not-requested`; the explicit legacy audit route retains its
strong proof-success gate. Source and bundle checks are offline. Deploy,
contract call/read/describe, and operation status/resume are implemented.

Fresh independent source review accepts the runtime, deployment, contract
operations, and installed runner at `e41915b33` (138 tests, no skips, plus
SDK network-composition probes). Final compiler validation and CLI fixes at
`12d6006aa` pass focused paired tests and independent source review. Native
dependency builds resume only under the recorded host-load threshold. The final
runtime and compiler now pass their bounded Nix builds. Installed runtime tests
pass 11/11, plus the SDK singleton and polling cleanup smoke check. The
outside-checkout compile/check gate now passes all 12 steps and the mandatory
six-test SDK composition gate passes without skips. The explicit local proof
gate passes all 18 steps and verifies three proofs. The installed devnet gate
passes all 42 steps, five confirmed transactions, nine reads and three
later-process status/resume observations. Preprod remains unqualified. Mainnet remains unqualified
and the product profile rejects it.

The six shared schema example families passed independent review (30 tests,
no skips). The installed acceptance driver and Make argument transport also
passed review at `2851281b8` (21 tests). Its shared report validator now rejects
all 12 incomplete reports found in the first review. The author's earlier
full-suite test failure remains unexplained; the independent full suite passed
with unchanged deadlines. These are source and mock checks, not installed,
proof, or live-chain acceptance.

A later full integration review (`REVIEW-INTEGRATION-1.json`) found two
source gaps: native circuit eligibility was absent from source checking, and
local transaction failures could become chain-failure claims on status/resume.
Fresh independent reviews accept both fixes at `865ffbd99`. Source eligibility
passes 6/6, the public CLI script, and a separate 15-command matrix that checks
the legacy trust gate and preserved output. Transaction review passes 93 Node
tests, 16 bridge tests, and a paired failure-identity probe without skips. The
user approved the five existing-test corrections before they were applied.
Real chain failures retain exit 6; unsent cancellation and transport failures
use exit 4 without a fabricated chain receipt.

The acceptance report is now version 2. Its driver covers bare deployment
stdout, later-process status/repeated resume, relocation, failed rebuild,
exact-byte reads, post-proof bundle checking and nonempty rejection. A mandatory
six-test SDK gate is wired after installed bundle creation. Review passed all
35 existing mocks, then reproduced an outer-timeout cleanup defect. Its raw
REVISE dossier is preserved. The signal fix and six new guards pass the author's
58-case snapshot with unchanged deadlines. The controller also adds a fifth
Make check that rejects an ambient synthetic token while retaining public
OCaml paths and sequential execution. The integrated 59-case source snapshot
passes fresh review execution with no skips in 163.441 seconds under the same
180-second deadline. The reviewer separately reproduced child survival in the
older acceptance driver's signal path. Its raw REVISE is preserved. The separate
fix at `291b94aeb` protects registration, cleanup, and publication and restores
handlers; its original 59 tests and combined 67 author tests pass unchanged.
A sixth controller Make guard brings the suite to 68 tests. The second fresh
review accepts child cleanup and SDK paths. Its single full-suite attempt
timed out after 185.073 seconds; 41 tests completed. The timing cause is
unknown. Separate probes expose GATES-FINAL-02: a final-newline write error
can leave valid passing JSON after the invocation fails. The raw REVISE is
preserved before a bounded publication-ownership fix in a new worktree.

Focused managed, replay, serializer, Cardano compilation and asserted LSP gates
are now wired with single-job Dune and bounded sequential runs. Their 17 mock
guards pass; actual compatibility execution remains pending. Both wallet
references are prepared outside the checkout and pass static validation.
Preprod funding and synchronization remain unverified. The final runtime closure is
`vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0`; its native
`fs-ext` import and Classic Level put/get/close install checks pass. The compiler
closure is `abyva6yi8yw9s29b3kkdiazfr6paxciv-ocaml5.3.0-cabol-0.1.0-midnight-product`.
OCaml/CLI/toolchain/lifecycle checks, 30 schema tests, and 12 walkthrough tests
pass. The runtime unit gate initially skipped one SDK snapshot case; the
controller fixes its explicit installed SDK path at `a64a1fc54`. The rerun
passes 146/146 without skips; all six Make guards pass. These unit seams do not
qualify proof or chain acceptance. The installed outside-checkout board/scalar
compile/check gate separately passes all 12 steps in 121.475 seconds, including
rebuild, relocation, tamper rejection and preservation after failed compilation.
Its normal run had no interruption or write error; GATES-FINAL-02 remains a
source defect now has an independently accepted fix at `97be4861e`. The fresh
72-test suite passes once in 159.476 seconds under the unchanged deadline;
36 independent paired publication expectations also pass. The earlier failed
72-test run remains preserved. An existing PID-file publication race is verified
separately. The user approved its exact producer correction; the author
passes 74/74 under the unchanged deadline. Fresh independent review accepts the
exact producer correction and independently passes all 74 tests. Four new Make
guards for default-off wallet measurements pass with the six existing Make
guards; the enlarged full acceptance suite has not yet run.
The actual SDK composition gate passes 6/6 with checked
installed bundles and no wallet, proof or submission. The first real proof run
stopped because the task-owned acceptance password failed the SDK character-class
policy. The corrected environment passes encrypted authentication, and the
second report verifies board POST/CLEAR and scalar SET-COUNTER proofs in 53.73
seconds, with no transactions. Both reports retain their exact outcomes. A third
exact 109-item audit at `20c27a678` records 75 scoped-evidence items, 2 late
process deviations, 9 pending source reviews, 19 pending execution, 2 deferred
documentation items, and 2 conditional items. It establishes no new source
defect. Each audit retains its original pin and does not accept later results
retroactively. Earlier mock failures remain in
their raw handoffs; no timeout root cause is asserted.

Preprod funding remains unverified. A bounded read-only observation reached
unshielded sync, then Node hit its default heap limit before shielded and DUST
sync completed. It submitted no transaction and produced no completed funding
report. The owned Node process is absent. The allocation source is unknown;
default-off instrumentation and measurement precede any performance fix.
No heap increase, token-kind/readiness reduction, or warm spike-state repair
qualifies this workflow.

The clean combined candidate includes the captured original branch at
`488ce2c7d`, including its type-checker, parser and Compact emitter changes.
Its compiler source fileset differs from the qualified product compiler.
The new Nix build at candidate `cd9c65c6e` reached its 900-second timeout
without a qualified output. Its cause is unknown and the raw log is retained.
The unchanged bounded retry succeeds, with an 8-minute 43-second build phase,
producing installed compiler `09gd4m95h780nk06rncmzidxa0fz50wy`. This qualifies
the native build only. Fresh installed prerequisite evidence must bind this
compiler before proof or chain qualification.
The new installed compiler passes its own outside-checkout 12-step offline
gate in 34.595 seconds, all 11 runtime checks, singleton/polling cleanup and
all six mandatory SDK composition checks with zero skips. New current packages
and exact compiler identity are recorded separately. The current compiler
then passes its own 18-step replay gate in 80.243 seconds, verifying three
real proofs across the board and scalar packages with zero transactions.
Its raw v2 report passes the production validator. Reviewed developer helpers
and evidence are merged into candidate `6b6c1d25b`; compiler, runtime, Nix and
replay inputs are byte-identical to the qualified `cd9c65c6e` scope. Devnet, source compatibility and preprod qualification remained pending at
that cutoff. The original campaign then advanced to captured `678d6bbb2`;
candidate `a83b9c44c` includes those changes, with 12 compiler-fileset paths
changed and a linked parser diagnostic-location correction. It needs a new
native compiler and prerequisite chain at that cutoff. The new exact `wq`
compiler now passes its native build, 11 installed checks, 12 offline steps,
six SDK composition checks, 18 replay steps with three proofs, and the fresh
42-step devnet cycle with five distinct confirmed transactions, nine reads
and three later status/resume observations. C07 now has 17 registered cases;
OX-D03 remains 10. Runtime, tools and protocol inputs are unchanged. The
existing `09gd` results retain their `cd9`/captured-`488` scope.

The refresh also verified an inherited AdaBasic merge regression: the Dune
file dropped 66 prior test registrations and support stanzas. An isolated
writer restored all prior stanzas and retained RA. The independently accepted
Dune restoration is integrated in `8b5066dfd`; all 175 existing source, test
and example files remain unchanged. The quoted-name guard repair has fresh
independent acceptance and is integrated. The root Make target passes all 24
source checks. Root and AdaBasic test drivers invoke this guard. Full restored
AdaBasic gates remain pending. Original work and untracked files are untouched.

The four-step WALKTHROUGH now uses compile/check, deploy, POST/read and
CLEAR/read commands after captured installed devnet acceptance. It retains
full highlighted source, level-88 and defaults explanations, exact callback
naming, and the privacy graph. A missing describe-profile flag found by fresh
review is corrected in all three guides. Fresh review accepts the correction
with 17 static tests and three independent omitted-profile controls. The
source and historical REPORT remain byte-identical. Visual QA is unavailable.

Default-off wallet phase/progress measurements are committed separately from
runtime behavior. Fresh review accepts the cancellation and phase-accounting
corrections: 25 pinned-Node mock tests, 20 independent probes and 10 Make guards
pass. These tests do not measure live wallet performance or identify the
preprod allocation cause. The first actual measurement now preserves 85 numeric records (60 samples).
Unshielded first strict sync completes at 10.811 seconds; shielded and dust
remain incomplete at the last sample, 181.327 seconds. Sampled JavaScript heap
reaches 3,978,127,520 bytes. The observation ends without a completion record
and with Make exit 2 after 220.967 seconds. No native OOM signature is recorded
in this run. These whole-process metrics do not identify allocation ownership
or receive/decode/apply backlog. Funding and preprod acceptance remain
unverified. The prior native OOM remains a separate preserved result.
The deeper pipeline probes and both requested corrections are committed.
Fresh independent review accepts provisional stream completion with a final
CLI authority, and exact decoder factory/getter evaluation order. All 49 Node
source/mock tests and 13 Make guards pass, with separate fault, order, source
and epoch probes. The original tests remain unchanged. The actual fresh
read-only pipeline observation now preserves 176 numeric records and 70
paired samples. Wallet sync is incomplete: Make exit 2 after 215.103 seconds,
no native OOM signature, and owned processes cleaned up. Receive counts
exceed decode counts in both lanes. Exact queue occupancy and allocation
ownership remain unmeasured. Independent review accepts this interpretation.
The default-off inner helper timers pass 62 Node source/mock checks and 13
Make guards. Independent review found one invalid final-clock duration case;
the additive fix has fresh acceptance with 71 Node and 13 Make checks.
The new Make transport has independent acceptance with 3 new and 13 unchanged
guards. The integrated central target passes 22 Node and 3 Make checks.
The capture wrapper has independent acceptance with 254 pure checks.
The first live helper observation has accepted interpretation; wallet sync
remains incomplete. No performance fix is qualified. No performance fix or
remeasurement has occurred. The fresh inner-helper observation retains 271 numeric records and 78
paired samples. Wallet sync remains incomplete: Make exit 2 after 188.355
seconds, no native OOM signature, and owned processes cleaned up. First-to-last
paired delta windows place more than 99.95% of outer apply time inside the
original replay/apply helpers in both lanes. Counts and one active epoch match
throughout. Independent review accepts the observed-window interpretation.
These nested elapsed
spans do not identify CPU or allocation ownership. No performance change or
cross-run improvement is claimed. The full 81-method acceptance suite passes in 140.321 seconds with no
failures, errors or skips. The 195-test Node aggregate also passes with zero
failures, cancellations or skips. The current compiled C07 source-location checks pass all 17 cases; OX
type-error checks pass all 10 cases. All 30 frozen schema checks pass through
the current compiled CLI. The remaining OCaml/CLI, compatibility and legacy/
property gates are pending. The public Nix environment transport correction
has independent acceptance. Its integrated pure Make target passes 13 checks;
remaining heavyweight jobs await the required host-load limit.

## Blaster dual-path vocabulary and registry

> - **product-closed** — Make/product gates prove generated
>   `CabolBlaster.Theorems` (or an emitted deep path wired into those gates)
>   from the CABOL `VERIFICATION DIVISION` obligation path.
> - **pattern-closed** — hand deep-pin under `test/blaster_*_deep_pin/`
>   proves residual ↔ model + pattern TheoremsDeep; **not** the generated
>   product obligation unless a refinement theorem is wired.

**Honest registry: productClosedCount = 0/24** (2026-08-23). The former
24/24 result remains valid only for the source hashes named by its 2026-08-06
legacy receipts. Later source edits changed every corpus fixture, and those
receipts have no sealed post-generation provenance, so none can close the
current sources. The seven residual-bank deep proofs
remain pattern evidence, but their product rows are stale too. The status
registry is **machine-derived** — `lode/BLASTER_STATUS.{json,md}` via
`make blaster-status`; `make test-blaster-status` checks it without rewriting
tracked files. Do not hand-edit status tables. Anti-fake-close rules remain:
residual without `universal_lift` cannot product-close; pure-ACCEPT bank
residuals cannot product-close; vacuous models cannot close. Rebuild fresh
proof receipts before restoring any product-closed row.

## Recently shipped

### 2026-08-21/22 — adversarial-review fix wave (branch `fix/adv0821`)

Six-agent adversarial review (`lode/critical-review/adversarial-deep-review-2026-08-21.md`,
baseline `44348396`); all S1–S8 findings fixed:

- **S1 (CRITICAL) — real Plutus V3 residual walks.** Residual ScriptContext
  fragment walks (outputs/Address/Credential/Value, inputs/TxInInfo/TxOutRef,
  valid_range with closure booleans) migrated from the teaching ABI to real
  ledger shapes; `src/kernel/sc_fixture.ml` emits ledger-shaped fixtures
  built from canonical `Plutus_v3` tags; all walks fail closed; signatories
  derived via canonical `Plutus_v3.TxInfo` indices everywhere (no raw
  `~n:8/7/2`).
- **S2 (CRITICAL) — no silent signer drop.** PasCard fixture/residual route
  refuses signer+require-mints-one with a located error naming both
  requirements (comment/directive/neither variants pinned); the
  `Invalid_argument` crash on always-accept+signer became a located
  diagnostic.
- **S3 — route honesty.** PasCard general compiler gets first refusal
  (fixture-value dispatch deleted, ~270 lines); vault route only after
  general refusal. Karda live FC01/FC05 residuals read the deadline from
  the datum (CLI baked values cross-validated + loud warnings). AdaBasic
  FC01 sources can state Beneficiary/Deadline literals which must agree
  with CLI (mismatch = located refusal). CardaLog canonical-source refusal
  located+explanatory; `tx_output` Set-vs-bag resolved (Set semantics;
  residual dedups identical outputs; limitation now `supported` in plan
  JSON).
- **S4 — comments inert everywhere.** All comment-substring mode sniffing
  removed: Karda MODE directive + `--mode` flag; CardaLog `MODE HOST-FOLD.`
  pragma + dispatch by parsed state; AdaBasic/PasCard MODE directives via
  the shared `src/backend/residual_line_dsl.ml`.
- **S5 — dedup.** Residual line-DSL core deduplicated into
  `src/backend/residual_line_dsl.ml` (3 forks → thin wrappers); AdaBasic
  pluc harness deduplicated in-FE (765→584 lines). Deferred with migration
  sketches in `lode/DEBT.md`: DEBT-SURF1 (flagship envelope pascard↔karda),
  DEBT-SURF2 (cross-FE pluc harness), DEBT-ABAS-1 (AdaBasic dead teaching
  wedges ~2,072 lines; deletion is a user-approval breaking change).
- **S6 — all reproduced crashes fixed:** Karda hex `Failure` + missing-file
  `Sys_error`; PasCard `compile_program` hex raise + E999 collapse;
  CardaLog `Option.get` + int overflow + legacy missing-file; AdaBasic
  `invalid_arg` routes wrapped.
- **S7 — honest exit codes/CI signals.** `cabol batch` exits 1 on any
  failure; `karda eval` exits 3 on Unsupported (documented); PasCard 5.0s
  timeout clamp retired (20s default flows); `CABOL_REQUIRE_PLUC=1` on
  pascard+adabasic cost tests makes pluc skips FAIL (CI-enforceable);
  residual O3 forcing disclosed (BE-OPT-FORCE info +
  `effective_optimization` stamp).
- **Substrate follow-ups:** `CABOL_LEGACY_COMPILE` removed; interval
  semantics Plutus-correct; `eval_reference` division family + full arity
  table; `Backend_input.purpose` load-bearing; source-map modules renamed
  unambiguously; `named_debruijn.mli` deleted (DEBT-SUB1 records the
  binder-discipline gap); `adabasic eval` routes through the compiled
  artifact; AdaBasic explain honest (cannot-determine, no fabricated
  ACCEPT); AdaBasic keyhashes hex-decode on every route; `SCRATCH/`
  gitignored.

### Earlier 2026-08 highlights (condensed; detail in git log / SESSION-*)

- 2026-08-16: Karda R5 tabular-dialect removal landed (`d184243a`;
  user-authorized controller exception after both GLM offload routes were
  dead — evidence `lode/critical-review/karda-no-table-r5-controller-2026-08-16/`).
- 2026-08-07: `STATE_OF_PLAY-2026-08-07.md` snapshot (24/24 product-closed
  claim boundary, Qwen 3.8-max review, next moves); `BLASTER_NEXT.md` /
  `BLASTER_CORPUS_WRITEUP.md` / `BLASTER_STATUS.{json,md}` landed.
- 2026-08-06: ambitious four-language MVP closed; 2026-08-06 regression
  (in-controller PasCard DIY) recorded and fenced in `Agents.md`.

## Midnight/ZKIR implementation status (condensed 2026-08-22)

In-progress second compiler target, unchanged in shape since the 2026-06/07
work (per-commit MZK-* history in git log):

- Required `COMPILER-TARGET` dispatch; canonical target names
  (`CARDANO-UPLC-V3`, `MIDNIGHT-ZKIR-V1`; `PLUTUS-UPLC-V3` is not an alias).
- CABOL-owned Midnight IR, Compact source generation, machine-readable
  artifact manifest, optional Compact toolchain invocation.
- Supported Midnight contract shape: `LEDGER-STORAGE`, `WITNESS-STORAGE`,
  `ENTRY-POINT`, structured `REJECT-TRANSACTION CODE`,
  `FUNCTION PERSISTENT-HASH(...)`, `MOVE … WITH DISCLOSURE` /
  `DISCLOSE source TO target`, byte-vector vs field-element type families,
  `LOW-VALUES` init, local `COMPUTE`/`ADD`/`SUBTRACT`/`SET`, `EVALUATE`/
  `WHEN` control flow with explicit disclosure.
- `MAP-OF` lowers to Compact `Map<K,V>` for BYTESTRING/INTEGER/DATA keys and
  values; `MAP-NAME(KEY)` → `map.lookup`; disclosed map insert and integer
  read-modify-write; ledger maps are the only mutable map storage; linkage
  maps are read-only entry inputs. Map/`OCCURS` reads lower through
  range-checked finite selection (no raw Compact array access).
- Loops: static `PERFORM VARYING` fully unrolled when bounds are
  compile-time; public-runtime bounds lower as bounded dynamic unrolls with
  snapshot `FROM`/`BY`, `BY = 0` rejection, and active guards; witness-
  tainted `DISPLAY` is a privacy diagnostic.
- Working-storage and witness `MAP-OF` declarations remain diagnostics until
  local/default map values and private map ABI semantics are specified.

## Midnight/ZKIR S7 readiness record (transcribed 2026-09-29)

User-facing residual summary with exact blockers + unblock conditions:
`lode/CURRENT-LIMITATIONS.md`.

Machine-checkable source: `src/midnight/mzkr_readiness_inventory.ml`
(`state_data`; pinned in-suite, zero unknowns). Readiness matrix at R13
close: **11 GREEN / 0 BLOCKED / 1 CONTROLLER** (all S2–S6 slices GREEN with
commit/gate evidence; S7 gates `g-baseline-guard`, `g-tool-suites`,
`g-comparison-fixtures` GREEN; `g-state-transcription` is controller-owned
and closes with this transcription + the inventory flip). R12 (2026-09-29)
resolved the last BLOCKED gates: `g-tool-suites` — zkir 2.1.0 rebuilt from
the pinned ledger-8 rev `b3551952…` (binary sha256 `ad0ab522…`), official
audit re-run clean at HEAD with artifacts byte-identical to 2026-08-26
(dossier `zkir-real-tool-audit-2026-09-29`); serializer/proof-tool/
proof-runner evidence rows all audited-executed with digests (R12 Items
1/2/4); the proof-runner leg executes for real via the Route A in-process
adapter 0.7.0 (binary sha256 `4cca6d37…`; full audit exit 0,
`officialZkir:true` promotion-decided — dossier
`zkir-proof-runner-adapter-2026-09-29`); `g-comparison-fixtures` —
compactc 0.31.1 managed reference fixtures landed (Item 3, dossier
`zkir-compact-toolchain-2026-09-29`), comparison executes advisory
`byte-mismatch-present` (managed IR v2.0 vs CABOL direct v2.1 — structural
divergence recorded, not massaged). R13 (2026-09-29/30) repaired the
coupled replay goldens the R12 evidence flips invalidated (controller
bisect: `cfabc0eae` PASS → `849d7e95b` FAIL via
`propertyReplay.stableFields` binding; fixes `1eda51d4e`, `0f5984cd1`).
Gate: full suite 709/709 (group-31 lifecycle 600s in-suite timeout =
conventional INCONCLUSIVE; solo rerun GREEN, exit 0, 1183s);
`midnight_cli_machine_tokens.sh` 6/6 PASS; `midnight_unlowered_guard.sh`
PASS (39 sources); property exit codes proven both directions
(green→0, tampered→1, empty→1).

Post-S7 deployment spike (2026-09-30, dossier
`midnight-devnet-deploy-2026-09-30`): `privacy_bulletin_board.cabol`
taken end-to-end through the Compact-managed route to a live local
devnet — CABOL compile with `CABOL_MIDNIGHT_COMPACTC` handoff →
compactc 0.31.1 → midnight-js 4.0.4 + wallet-sdk 3.0.0 → docker devnet
(node 0.22.3 / indexer 4.0.1 / proof-server 8.0.3). Deploy block 107,
POST-MESSAGE positive (block 111) + negative (`BB-POST-001`, state
unchanged), CLEAR-MESSAGE (block 115), full state readbacks. Documented
deviations: compact-runtime 0.16.0 hard requirement, wallet-sdk-hd
addition. Details: `lode/CURRENT-LIMITATIONS.md` §0.

Preprod testnet spike (2026-09-30, dossier
`midnight-testnet-deploy-2026-09-30`, all 6 AC GREEN): the same
bulletin board (byte-identical compact artifacts) deployed to the
public Preprod network — fresh HD wallet synced to strict completion
(chunked sync + documented dust `batchSize` perf patch), 5000 tNIGHT
faucet drip `001585fd…`, dust registration in block 2772749, deploy tx
`003ac3f9…` block 2772845 (contract `24aa6df2…13f`), POST
`HELLO FROM CABOL` block 2772849 (author key identical to devnet —
deterministic cross-network), BB-POST-001 negative client-side, CLEAR
block 2772853, indexer readbacks after each step. Proofs via local
proof-server 8.0.3 container; faucet is Cloudflare-Turnstile human-gated
(5000 tNIGHT/address/day). Educational walkthrough: `REPORT.html` in
the same dossier.

Direct-deploy (compactc-free) programme Lane K (2026-09-30, dossier
`zkir-ir20-compat-2026-09-30`, gates G0+G1 GREEN): the direct-ZKIR
backend now emits IR 2.0 behind `CABOL_MIDNIGHT_IR_MINOR=0`
(default 1 unchanged); V0 op-set equivalence proven (no delta for
CABOL's op inventory); proof-server 8.0.3 accepts the direct minor-0
artifacts on both `/check` and `/prove` (real 4508-byte proofs,
twice, reproducible with recorded secret); digest-recorded
compactc-free `zkir/`+`keys/` layout for bulletin-board + commit
(`build/midnight-direct/layout/`). Deviation recorded: single distinct
zkir binary on host (planned second binary absent); compensated by the
stronger proof-server acceptance. Lane D (2026-09-30, dossier
`midnight-direct-deploy-2026-09-30`, gate G2 GREEN): first compactc-free
**deployment** — 182-line hand-written Contract-class shim (initialState
+ VK embedding, no executors) + G1 artifacts → devnet block 84,
contract `be85e3e7…cdcbb`, indexer readback verified, VK bytes
byte-identical 4/4 on-chain. Lane R (2026-09-30, dossier
`midnight-exec-ir-2026-09-30`): backend exec-IR emitter shipped —
`src/midnight/exec_ir_emit.ml` emits `contract.midnight-exec.json`
(schema v1: descriptor tables, cell layout, per-circuit op programs,
witness points, transcript ordering, queryLedgerState-only cost model)
from the same AST/wire program as the ZKIR emitter; 13 golden families
ready (map_insert_abi honestly partial); soundness fix for shared
ledger-reference rows (per-encounter duplication). Suite 711/712 (1
known pre-existing timeout). Lane E (2026-09-30, dossier
`midnight-direct-executor-2026-09-30`, gate G3 GREEN): generic JS
executor `cabol-compact-executor` shipped — 7/7 conformance cases match
the compactc oracle (transcripts + gasCost, negatives included);
controller independently re-ran the differential GREEN. Lane P
(2026-09-30, dossier `midnight-direct-proving-2026-09-30`): proof
plumbing fully proven through wired providers (real 4508-B
`midnight:proof-versioned:` proof in 4.0s; Lane E preimages
server-valid; BB-POST-001 negative short-circuits client-side with zero
server contact) — and found G1's bboard key material unprovable
(circuit-shape mismatch vs compactc; recorded as CURRENT-LIMITATIONS
§7). Lane S (2026-10-01, dossier
`midnight-circuit-shape-2026-09-30`, §7 RESOLVED): direct emitter
reshaped to compactc's transcript-binding discipline (source-cited:
`ir_vm.rs:221`, `ir.rs:430/439/194`, `ops.rs:427-430`, `fab.rs`); the
transcript skeleton now matches compactc 0.31.1 exactly and all three
circuits (`post_message`, `clear_message`, `commit`) prove PER CIRCUIT
against real proof-server 8.0.3 (/check 200 with all-null pi_skip
vectors + /prove 200 4508-B versioned proofs, verbatim bytes on disk).
Fresh `layout-v2/` key material delivered (SHA256SUMS 9/9). Suite
712/712 (test-31 WO-excepted timeout, solo-green); Lane R cross-check
green. **Gate G4 GREEN** (2026-10-01, dossier
`midnight-direct-fullcycle-2026-10-01`): the first on-chain acceptance
test of direct-produced keys/proofs — a contract produced entirely by
the CABOL direct backend (exec-IR + Lane E executor + layout-v2 keys,
zero compactc anywhere; producer chain CABOL exec-IR → executor +
layout-v2 → zkir CLI keys) deployed to fresh docker devnet (contract
`e3861e61…0ca0`, block 75) and exercised end-to-end in 107s: POST
`HELLO G4` with real 4508-B proof (block 79, sha `6deebe6c…5b62238`),
BB-POST-001 negative short-circuiting client-side with server counters
unchanged (check 1→1, prove 5→5, no tx submitted), CLEAR with real
proof (block 83, sha `ee86ac26…4a3fb3ac`); indexer readbacks verified
at every step; VK bytes byte-identical to layout-v2 from both
deploy-side and indexer-side. Controller hard-verified proof bytes,
run-log rows, digests, and docker cleanup. Lane X (2026-10-01, dossier
`midnight-direct-packaging-2026-10-01/`): OCaml bzkir serializer
byte-equal to `jsonIrToBinary`; honest serializer/tool output split;
backend emits the midnight-js-consumable package (generated
`contract/index.js` + `zkir/` + `keys/` + CABOL-valued
`compiler/contract-info.json`), smoke-loaded through real compact-js
machinery GREEN A–D against the package's own real keys; and
`official-direct-zkir` promoted to selectable (controller-approved;
default stays `compact-managed-zkir`; fail-closed per-compile gate
unchanged; supported subset = transcript-path circuits proven through
proof-server 8.0.3, legacy carve-outs per CURRENT-LIMITATIONS §7, MZK-K
+ R7 loops open). Suite 718/718 OK under both default (1472 s) and
`CABOL_MIDNIGHT_IR_MINOR=0` (1628 s), test-31 green in-run. Lane V
(2026-10-01, dossier `midnight-direct-parity-2026-10-01/`): PARITY
HOLDS on every equivalence-basis row — same source through both routes
on one devnet (direct leg via the backend-emitted Lane X package,
managed leg via compactc 0.31.1), 6/6 txs SucceedEntirely with
readbacks, identical state transitions and reject shape, byte-identical
derived author key, proofs accepted on-chain both routes, fees exact-
match on deploy+post with a 0.012% clear delta analyzed and dwarfed by
demonstrated same-route noise (3.3%). Advisory-gate flip proposal:
DO NOT flip the default yet — gated on the R7 loop fix and a second
parity-proven family (decision: controller + user). Lane R7 (2026-10-01,
dossier `midnight-r7-unroller-2026-10-01/`): RESOLVED exec-side — two
midnight-local defects (D1 `direct_zkir_plan.ml` expression identity now
per-generation via a program-point clock for expressions mentioning
multi-assigned names; D2 `exec_ir_emit.ml` `emitted_exprs` reuse now
gated on assignment-point staleness), unroller and shared CPS/wire
substrate exonerated. Convergence matrix 9/9 across all three loop
families (zero-iteration, normal, guard-as-guard, UNTIL/IF-defer
equivalents, trap cases); fix also cured a second miscompile in
`r7_inspect_replacing`. Only the 4 `r7_*` exec goldens changed; suite
725/725 both configs; controller independently re-ran the R7 group
19/19. Follow-ups OPEN (CURRENT-LIMITATIONS §8): R7-FOLLOWUP
(direct-path value wires collapse for reassigned names — blocks
R7-on-direct) and R7-FOLLOWUP-2 (compact emitter `Uint<64>`
over-ascription — blocks ZKIR-side convergence evidence and ZKIR-side
closure of flip gate a). Lane FU2 (2026-10-01, dossier
`midnight-r7-followup2-compact-typing-2026-10-01/`): R7-FOLLOWUP-2
RESOLVED — parallel `compact_checked` rendering carries upstream-cited
checked `as Uint<64>` casts on Uint `+`/`*` (exact-or-abort, matched to
UPLC exactness and MIDNIGHT-ARITH-001/TYPE-007); plan/exec/ABI/bzkir
byte-identical by construction (zero golden churn); 10/10 non-loop
corpus families now compactc-accept (previously exit 255 on any Uint
arithmetic). Honest negative: pinned compactc 0.31.1 hits an
exponential depth wall on 512-deep unrolled const chains (N=10 → 0.3 s,
N=20 → timeout; cast-free control spins identically — controller
re-confirmed), so R7 ZKIR-side evidence is blocked symmetrically on
BOTH routes — not a differential parity risk for the flip; M4 ladder
doubly inapplicable (no layouts + `proof:false` for stateless
circuits). Suite 731/731 both configs (mus) + controller re-ran full
suite 731/731 (2489 s) and targeted FU2/R7 groups 25/25; controller
integration fix: `test/property/test_generated_properties.ml` record
literals (WO boundary hid it from mus's per-exe runs). Controller
control run proved the `generated-model-positive-renderers` property
failure pre-existing at HEAD (recorded in GAPS.md, root cause
unassigned). Also recorded: lexer `*`-before-column-20 comment quirk
(GAPS.md, shared substrate), emitter `Divide → /` unparseable in
Compact 0.23 (CURRENT-LIMITATIONS §8). Lane FU1 (2026-10-01, dossier
`midnight-r7-followup-value-wires-2026-10-01/`): R7-FOLLOWUP RESOLVED —
direct-ZKIR candidate value wires are SSA-versioned for reassigned
Working names (`<name>@v<N>`, v0 seed; straight-line writes only;
branch/public/map-handle/non-working/undeclared fail-closed with
explicit reasons; single-assignment invariant stated + tested;
non-reassigning circuits byte-identical at plan/draft/wire/exec).
M3 decision: refusal KEPT for all three R7 loop families — wires no
longer among the reasons; refusal rests on exactly {guard-trap has no
IrSource lowering, Uint-add range policy unpinned}. Side-effect catch:
a pre-fix silent miscompile (observed-pointer returned constant 6 for
every input, Ready=true, zero blockers — controller re-confirmed via
stash-isolated control compile) now refuses loudly. Suite 745/745 both
configs (mus, load-gated); controller re-ran FU1 14/14 + R7 19/19 and
audited the re-blessed until golden structurally (+512 wires exact,
5130 steps identical). Lane G5 (2026-10-02, dossier
`midnight-g5-preprod-direct-2026-10-02/`): PASS — direct-route
(`official-direct-zkir`) full cycle on PREPROD, compactc-free:
funding gate passed (5000 tNIGHT + dust, read-only balance check),
deploy + post + BB-POST-001 negative (client-side assert, zero
server contact) + clear all `SucceedEntirely`; controller
independently verified all three legs on the preprod indexer at
blocks 2796106 (ContractDeploy), 2796110 (`post_message`), 2796114
(`clear_message`) for contract `6b7b1b6d…46cf`, VK shas match
deploy-side/indexer-side/zkconfig, 2× 4508-B real
`midnight:proof-versioned` proofs persisted, proof-server container
stopped+removed. Caveats recorded: SDK txId ≠ indexer tx-hash
representation (explorer links keyed on SDK ids 404 — verify by
block height + contract address instead); dust accrual makes fee
deltas upper-bound-only. R7-on-direct lane (guard-trap IrSource
lowering + Uint exact-or-abort range policy, dossier
`midnight-r7-irsource-guard-range-2026-10-02/`) RESOLVED 2026-10-02:
the guard trap promotes to genuine `Assert(!cond)` (upstream-cited
idiom, ledger-8 `b355195` / zkir 2.1.0 — no Abort opcode exists) via a
promotion predicate that keeps the FU1 blockers fail-closed unless the
assert actually emitted; Uint `+`/`*` pinned exact-or-abort (field
arith + adjacent `constrain_bits`, add w≤252/mul w≤126;
subtract/divide/mixed-width stay refused honestly); all three loop
families now IrSource Ready with zero blockers, guard asserts present
with inverted conditions + guard-branch map provenance (never elided),
every add's 64-bit abort mechanically adjacent (1024/511/1022
controller-audited); declaration seeds bound at init (never-blocking);
official `jsonIrToBinary` + `zkir compile` accept all three (two
serializer implementations byte-agree; controller re-ran `zkir
compile` → byte-identical keys); exec-IR byte-identical ×3 (9/9
convergence authority stands); `r7_inspect_tally` flipped Ready as a
bonus; suite 750/750 both configs (mus) + controller re-ran the
GR/FU1/FU2/R7 groups green and audited probe artifacts independently.
(Superseded the same day by Lane A: the stateless R7 families are
platform-unprovable, so the backend now reports them
`ir_source_ready=false` + blocker instead of Ready — the R7 lowering
work itself stands; only the Ready verdict changed.)
FLIP (2026-10-02, user-directed "Flip; then verify/confirm!", dossier
`midnight-flip-default-direct-2026-10-02/`): default Midnight backend
is now `official-direct-zkir` (`backend.ml:87`); `compact-managed-zkir`
stays selectable and unchanged as the reference route; fail-closed
per-compile gate unchanged. Second-family parity (flip gate b) ran
post-flip as the verify/confirm leg (dossier
`midnight-gateb-parity2-2026-10-02/`, controller-verified): PARITY
HOLDS on `disclosed_scalar_ledger_write` through the full devnet
protocol, direct leg compiled with no flag (flipped default exercised
end-to-end); 0.092% set-42 fee delta fully reduced to tx-size variance
(exact size→fee mapping, stronger than Lane V's bound); reject/witness
rows honestly N/A (family admits none, Lane V coverage cited).
R7-on-preprod native leg (dossier `midnight-onchain-r7-native-2026-10-02/`,
controller-verified incl. indexer re-query): honest STOP — deploy of
the 512-unrolled `r7_dyn_until` package SUCCEEDED on preprod (contract
`d5e2efe6…9106`, block 2800696, VKs 3-way match) but the call can
never prove: stateless circuits are platform-unprovable (zkir public
inputs require transcript entries that only ledger ops produce;
compactc 0.31.1 agrees — `"pure": true, "proof": false`, no keys).
Recorded as a current limitation; the controller-owned backend
soundness gap (emit proving artifacts only for provable circuits)
was RESOLVED 2026-10-02 by Lane A (fail-closed at compile time:
`ir_source_ready=false` + stable blocker, compactc-parity package
partition; dossier `midnight-pure-circuit-fail-closed-2026-10-02/`).

- **Supported source shapes** (golden families):
  `disclosed_scalar_ledger_write`, `field_public_return`,
  `ledger_group_leaf_read`, `ledger_read_abi`, `map_insert_abi`,
  `privacy_bulletin_board`, `pure_hash_commitment`, `scalar_public_return`,
  `vector_boundary`. R7 loop-temp families (2026-09-29):
  `r7_dyn_if_defer` (named deferral witness), `r7_dyn_until`,
  `r7_dyn_varying`, `r7_inspect_replacing`, `r7_inspect_tally`.
  Blocked: map-lookup-selected-value membership (MZK-K
  ABSENT), map read-modify output promotion
  (`blocked-map-output-semantics-not-lowered`). Deferred: S5-undeclared
  `LENGTH OF` (DEFER-NAMED); S2 `__dynamic_*_condition_*` subshape
  (parenthesized-atom + IrSource retry-loop convergence — needs
  topological lowering, controller-owned follow-up).
- **Commands:** `cabol compile [--midnight-summary-json] FILE`
  (`COMPILER-TARGET MIDNIGHT-ZKIR-V1`); `cabol replay [--replay-json] PATH`
  (invalid-profile / proof-runner / direct-comparison artifacts).
- **Artifact names:** `contract.midnight-ir.json`,
  `contract.midnight-abi.json`, `contract.compact`,
  `contract.direct-zkir-plan.json`, `contract.direct-zkir-draft.json`,
  `contract.direct-zkir-wire-program.json`,
  `contract.direct-zkir-encoder-input.json`,
  `contract.direct-zkir-official-emitter.json`,
  `contract.direct-zkir-official-emitter.map.json`,
  `contract.direct-zkir-official-text.json`,
  `contract.direct-zkir-raw-preview.json`,
  `contract.direct-zkir-raw-encoder.json`,
  `contract.direct-zkir-raw-text.json`,
  `contract.direct-zkir-comparison.json`, `contract.proof-artifacts.json`,
  `contract.midnight-artifacts.json`. Lane X package emission adds
  `contract/index.js`, `compiler/contract-info.json`,
  `zkir/<circuit>.bzkir`, `keys/<circuit>.{prover,verifier}` (emitted per
  compile by the Lane X packager; key/zkir rows honestly absent when the
  lifecycle did not produce them).
- **Tool versions:** `@midnight-ntwrk/ledger-v8@8.0.3` (ref
  `ledger-8:b3551952593f44e82308ca4802bfb849453ea199`);
  `midnight-zkir@2.1.0`; serializer contract `midnight-zkir-ir-json-v2`
  (`midnight-zkir-2.1.0-ledger-8-b355195`); proof-tool contract
  `midnight-zkir-proof-artifact-compile-v1`; proof-runner contract
  `midnight-zkir-proof-runner-replay-v1` (`ledger-v8-8.0.3-zkir-2.1.0`);
  binaries `zkir` (serializer + proof tool) and `midnight-proof-runner`;
  IrSource format `serde-json-ir-source-v2-generic`; instruction set
  `ir-source-v2.1`. Audited tool instances (R12): zkir 2.1.0 binary sha256
  `ad0ab522…` (nix-built from pinned rev `b3551952…`); proof-runner adapter
  `cabol-midnight-proof-adapter@0.7.0` in-process Route A (binary sha256
  `4cca6d37…`, source + `Cargo.lock` committed at
  `src/midnight_audit/proof_adapter/`); `compactc@0.31.1` (language 0.23.0,
  ledger-8.0.2, runtime 0.16.0; managed reference fixtures); proof-server
  container `midnightntwrk/proof-server:8.0.3` digest-verified as
  provenance (arm64 `sha256:0ba5c3fe…`), not used at prove time.
- **Verification commands:** `dune build --build-dir=_build_midnight -j 1
  test/test_midnight.exe src/cabol.exe`;
  `_build_midnight/default/test/test_midnight.exe` (sequential OUnit; the
  lifecycle group needs ~1300s, no shorter timeout — positional group
  index: 22 at R5, 26 at R6, 27 at R7; matrix string tracks the current
  index, name-based reference is a follow-up); `bash
  scripts/test/midnight_unlowered_guard.sh`;
  `_build_midnight/default/src/cabol.exe replay
  test/golden/midnight/mzk_p_replay/<family>.json`;
  `make test-midnight-unlowered-guard`; `make test-midnight-cli-tokens`.
- **Known gaps:** MZK-K ABSENT (no official map membership schema upstream;
  blocked-state pinned, upstream-watch filed with decision-flip condition);
  S6 target-evolution buffer deferred (needs IR v3 / ledger evolution;
  MZK-Q CLI/LSP fully closed R8 + `aa838abc9`); the Compact/direct
  comparison gate stays advisory — the required-flip is controller-owned;
  ledger-v9 / ZKIR 2.2 retarget remains policy-frozen
  (observed-not-selected, `official_external_contract.ml:32-37`); MZK-P
  read-modify scenarios + shrink integration shipped R11 (`a3af3e423`,
  `4c0e3dd9a`) — the residual is the 6 identity payload families deferred
  as beyond the minimal contract (enumerated in `MIDNIGHT_NEXT.md` S6).

## Feature Status Legend

- **DONE** — Fully implemented and tested
- **PARTIAL** — Implemented but incomplete or simplified
- **STUB** — Placeholder that compiles but produces wrong results
- **MISSING** — Not implemented

## Parser & Frontend

| Feature | Status | Notes |
|---------|--------|-------|
| IDENTIFICATION DIVISION | DONE | Contract name, author, script purpose |
| ENVIRONMENT DIVISION | DONE | SELECT UTXO-REFERENCE, SCRIPT-HASH (parse only) |
| DATA DIVISION | DONE | WORKING-STORAGE section with level hierarchy |
| LINKAGE SECTION | DONE | Multiple 01-level records for Plutus parameters |
| PROCEDURE DIVISION | DONE | Paragraph-based structure |
| Level numbers 01–49 | DONE | Hierarchical data grouping |
| Level 77 | DONE | Independent items |
| Level 88 | DONE | Condition names |
| PIC clauses | DONE | Numeric (9, S9, V), alphanumeric (X, A), edit chars (Z, *, $, +, -, comma, period, /, B, 0, P) — edit chars are documentation-only at runtime (UPLC has no formatted output). |
| OCCURS | DONE | Fixed-size arrays with INDEXED BY |
| REDEFINES | DONE | Alternate interpretation of same storage |
| FIELD-INDEX | DONE | Explicit txInfo field position override (named or integer) |
| Blockchain types | DONE | PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc. |
| COPY directive | DONE | Via preprocessor with -I search paths |
| REPLACE directive | DONE | Preprocessor text substitution |
| Error reporting | DONE | Location-aware with fuzzy keyword suggestions |

## Statements

| Statement | Status | Notes |
|-----------|--------|-------|
| MOVE | DONE | Simple and CORRESPONDING |
| MOVE CORRESPONDING | DONE | Group-to-group field transfer by matching leaf field names |
| ADD | DONE | TO form, ON SIZE ERROR / NOT ON SIZE ERROR / END-ADD |
| SUBTRACT | DONE | FROM form, ON SIZE ERROR / NOT ON SIZE ERROR / END-SUBTRACT |
| COMPUTE | DONE | Arithmetic expressions, ON SIZE ERROR / END-COMPUTE |
| IF / ELSE | DONE | Nested conditionals |
| EVALUATE / WHEN | DONE | Multi-way branching, WHEN OTHER, WHEN THRU ranges |
| PERFORM paragraph | DONE | Simple paragraph invocation |
| PERFORM VARYING | DONE | Static loop unrolling plus bounded public-runtime FROM / BY / UNTIL unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM UNTIL | DONE | Static loop unrolling plus bounded public-runtime condition unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM THRU | DONE | Execute range of paragraphs in declaration order |
| SEARCH (basic) | DONE | Sequential search through table |
| SEARCH ALL | DONE | Iterative list scan via fix combinator (linear — lists don't support random access) |
| SET | DONE | Variable assignment, index manipulation |
| STRING | DONE | Concatenation with DELIMITED BY |
| UNSTRING | DONE | Delimiter splitting via byte-level scan with SliceByteString |
| CALL literal | DONE | Maps to builtins: SHA256, Blake2b, get-current-time |
| CALL identifier | DONE | Compile-time dispatch via equalsByteString comparison chain |
| DISPLAY | DONE | Debug output |
| ACCEPT | DONE | Transaction acceptance (preferred idiom for validator success) |
| REJECT | DONE | Transaction rejection |
| GOBACK | DONE | Return to caller; supports RETURNING clause for explicit values |
| VALIDATE SIGNATURE | DONE | Bounded NullList/HeadList/EqualsData scan when txInfo.signatories is declared with `FIELD-INDEX SIGNATORIES OCCURS n TIMES`; recursive `PListContains` fallback otherwise; V3 txInfo field 8 |
| VALIDATE TIME | DONE | V3 POSIXTimeRange destructuring from txInfo field 7 |
| ASSERT | DONE | OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE |
| INSPECT (TALLYING) | DONE | Occurrence counting via recursive list traversal |
| INSPECT REPLACING | DONE | Byte-level replacement via fix combinator (ALL/FIRST/LEADING modes) |
| INSPECT ALL | DONE | Recursive occurrence counting via fix combinator with EqualsData |
| INSPECT ANY ASSET | DONE | Inspects txInfo.mint (V3 field 4) via recursive list scan |

## Environment Division

| Feature | Status | Notes |
|---------|--------|-------|
| SELECT UTXO-REFERENCE | DONE | Creates TxOutRef Data constant (Constr 0 [B hash, I index]); Blaster selected-UTxO helpers use the same decoded binary hash bytes. |
| SELECT SCRIPT-HASH | DONE | Binds the named identifier to `B hash_bytes` Data; comparable via PEqualsData against script hashes (GAP-M10) |
| LENGTH OF / LENGTH-OF | DONE | Arithmetic atom; lowers to PListLength on a list-valued identifier via `transform_v3_helpers.with_iter_list` (GAP-M11) |
| CALL "value-of-output-asset" | DONE | Indexed output Value lookup: N, policy, name → Integer amount. Literal `"" ""` uses the direct lovelace lookup; other assets use declared output `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index (GAP-M12, AMM Stage-2). |
| CALL "value-of-input-asset" | DONE | Indexed resolved-input Value lookup: N, policy, name → Integer amount over `txInfo.inputs[N].resolved.value`. Literal `"" ""` uses the direct lovelace lookup; other assets use declared input `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index. |
| ASSERT OUTPUT N AT SCRIPT-HASH | DONE | Verifies output's payment credential is a ScriptCredential hashing to the SELECT SCRIPT-HASH binding (GAP-M13, AMM Stage-2). |
| ASSERT OUTPUT N HAS-DATUM FROM record REPLACING ... | DONE | Expands record leaves, applies explicit replacements, builds the corresponding Constr inline, and compares against the output's inline datum (GAP-M14 follow-up, AMM Stage-2). Syntax decision recorded 2026-06-05: this is the settled datum-replacement spelling. Update 2026-06-14: bare `REPLACING FIELD` is accepted as shorthand for `REPLACING FIELD BY FIELD` across assertions and Blaster theorem datum-from predicates. |

## CPS Transformation

| Feature | Status | Notes |
|---------|--------|-------|
| Core transform | DONE | All DONE statements above transform correctly |
| Field position tracking | DONE | Via field_analysis.ml |
| REDEFINES support | DONE | Numeric extraction from PIC X |
| Location tracking | DONE | Via `add_locations_enhanced.ml`. `build_split_loc_map` returns (decl, use) maps so the source-map layer can prefer use-site positions over declarations (GAP-L10, 2026-05-17/18) |
| CPS well-formedness validator | DONE | `cps_validator.ml` runs between optimize and codegen. Catches free TVars (with the original CABOL identifier still in scope) AND free continuations (default-on as of 2026-05-19, after CondCompare / CondContains / CondIn / CondIdentifier / PERFORM VARYING transforms were closed under the cont-binding invariant). Codegen TPrimApp fallback removed — unbound conts now fail loudly. |
| Transform error handling | DONE | Descriptive error messages |
| Loop accumulator threading | DONE | Mutated vars threaded through fix combinator |
| Array element assignment | DONE | Static + dynamic index via ListUpdate / fix combinator (GAP-H9) |

## UPLC Code Generation

| Feature | Status | Notes |
|---------|--------|-------|
| Integer constants | DONE | Via Zarith |
| Boolean constants | DONE | Native UPLC Bool constants |
| String/ByteString constants | DONE | Including VByteString for raw bytes |
| Arithmetic builtins | DONE | AddInteger, SubtractInteger, MultiplyInteger, DivideInteger, ModInteger |
| Comparison builtins | DONE | EqualsInteger, LessThanInteger, LessThanEqualsInteger |
| PNeq / PGt / PGte | DONE | Removed from primop type — desugared in CPS transform |
| String builtins | DONE | AppendByteString, LengthOfByteString, EqualsByteString |
| List builtins | DONE | HeadList, TailList, NullList, MkCons, MkNilData |
| Data builtins | DONE | ConstrData, UnConstrData, FstPair, SndPair, ListData, IData, BData |
| Crypto builtins | DONE | Sha2_256, Blake2b_256, VerifyEd25519Signature |
| IfThenElse | DONE | Force/Delay pattern |
| Lambda / Apply | DONE | — |
| Let bindings | DONE | — |
| Continuations | DONE | Compiled as lambda + apply |
| Record field access | DONE | Via HeadList/TailList chains |
| Linkage data access | DONE | Via UnConstrData + SndPair + positional access |
| List operations | DONE | Contains, Length, Nth — special-cased in generate_term |
| V3 ScriptContext destructuring | DONE | Single-param validator with positional role fallback |
| Spending validator preamble | DONE | Extracts datum, redeemer, txInfo from V3 ScriptContext |
| Minting policy preamble | DONE | Extracts CurrencySymbol from V3 ScriptInfo |

## Optimization

| Feature | Status | Notes |
|---------|--------|-------|
| CPS dead code elimination | DONE | O1+ |
| CPS constant folding | DONE | O1+ |
| CPS field access optimization | DONE | O2 |
| CPS array access optimization | DONE | O2 |
| UPLC Force-Delay reduction | DONE | O1+ |
| UPLC beta reduction | DONE | O2 |
| UPLC unused binding removal | DONE | O2 |

## Source Maps

| Feature | Status | Notes |
|---------|--------|-------|
| V3 format generation | DONE | VLQ encoded |
| Span tracking | DONE | Via span_final_complete.ml |
| Position tracking | DONE | Line/column for UPLC output |
| Golden tests | DONE | 43 test cases with reference maps |
| Use-site precision | DONE | Procedure-level identifier uses resolve to use-site (GAP-L10, 2026-05-17). V3-preamble-only LINKAGE bindings now attribute to the entry paragraph (2026-05-18 follow-up). |

## Tooling

| Tool | Status | Notes |
|------|--------|-------|
| LSP server | DONE | Diagnostics, folding, hover, symbols |
| VSCode extension | DONE | Syntax highlighting, LSP integration |
| Source map visualizer | DONE | Single consolidated variant |
| Watch mode | DONE | `cabol watch` via find + entr for auto-recompilation |
| `cabol run` | DONE | Compile + evaluate via pluc with `--` arg forwarding |
| `cabol batch` | DONE | Batch compilation; exits 1 when any file fails (2026-08-21, S7) |
| `cabol cip171` | DONE | Emits CIP-0171 source-verification manifest JSON for uplx metadata encoding |
| Type checker | DONE | PIC-type classification, MOVE/arithmetic type warnings |
| Makefile | DONE | Self-documenting with build/test/dev targets |

## Test Coverage

Corpus file counts refreshed 2026-08-22 (filesystem count, no build needed);
test-case rows are from their last measured run (not re-run this session).

| Category | Count | Type |
|----------|-------|------|
| Contract samples | 355 | .cabol source files in test/contracts/ (all compile) |
| Golden UPLC | 114 | Reference output files in test/golden/ |
| Golden source maps | 390 files | Per-contract reference .uplc.map trees in test/golden/sourcemaps/ |
| Example contracts | 93 | examples/*/*.cabol — all compile |
| Integration tests | 3 | Compilation pipeline tests |
| Roundtrip tests | 27 | Parse → pretty-print → reparse |
| pluc integration tests | 49 | End-to-end UPLC evaluation via pluc (ASSERTs, AMM Stage-1/2 swap math, multi-asset value lookup, script-hash address check) |
| O3 correctness tests | 49 | Optimized contracts accept/reject parity (includes overflow-safe fold check) |
| CIP-57 blueprint tests | 53 | Blueprint generation + CBOR round-trip per contract |
| CIP-0171 manifest test | 1 | Manifest JSON validation + optional uplx encode/inspect compatibility |
| Cross-language equivalence | 15 | CABOL-vs-Aiken via QCheck + `aiken uplc eval` (non-blocking in CI), including targeted vesting, multisig, and NFT minting accept/reject regimes |
| Property-based tests | 5 | QCheck over the corpus: determinism, optimized-compilation determinism (O1/O2/O3), totality |
| Cost-profile baseline | 28 | bench/baseline.txt scenarios |
| LSP tests | 22 | 12 build-only smoke + 10 OUnit2 assertion-based regression suites |
| Unit tests | 55 | OUnit2 test cases across modules |
| Family FE suites | see LANGUAGE-READINESS | test/{kernel,backend,pascard,adabasic,karda,cardalog,family}; counts and readiness in `lode/language-family/LANGUAGE-READINESS.md` |
