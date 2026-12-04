# Ox-alpha full-review remediation checklist

**Source:** `ox-alpha-full-codebase-and-family-review-2026-08-23.md`
**Baseline reviewed:** `5155b712`
**Remediation base:** `03beba68`
**Rule:** a checked item needs current-tree evidence. A deliberate non-goal is
closed only when the governing scope document states it and a test prevents
accidental exposure. A deferred item is not closed.

Status markers:

- `[x]` — fixed and verified, or a tested deliberate scope boundary.
- `[ ]` — implementation, verification, integration, or a user decision is
  still required.

## Post-L4 continuation (2026-08-28)

The critical re-review at
`lode/critical-review/four-language-post-l4-audit-2026-08-28/` is the active
continuation of this checklist. Its Wave -1 reopens OX-A07 because the current
L4 producer does not execute the enrolled routes. The initial duplicate-key,
merge-idempotence, and false-promotion defects are repaired, but exact public
D1/D2/D3 execution and current source/vector roots remain absent. It also
reopens affected qualification claims for FC00/FC05/FC06. Later waves cover
route truth, source truth, bounds/purpose, canonical V3, frozen semantics,
diagnostics, artifact shape, measurement, and census topology. A green count
is not closure until the complete governing requirement audit passes.

The fresh scored GPT-5.6-sol xhigh audit at
`four-language-post-l4-audit-2026-08-28/GPT56-SOL-XHIGH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-30.md`
is also part of this checklist. It does not replace the rows below. It makes
their completion boundary stricter: parser/checker support is not complete
until the accepted construct truthfully lowers, or fails with a stable located
unsupported diagnostic and no artifacts. Its general-language work remains
indexed by OX-I02 and FL-W6-01…11. Its verified PasCard installed-API and
cross-language source-map findings are tracked explicitly by OX-E12 and
OX-I05. A fresh implementation re-audit at controller `521846a4` adds the
PasCard/AdaBasic source-purpose miscompilations, repeated PasCard teaching-leg
loss, CardaLog hardcoded beneficiary, cross-language host-width overflow
class, Karda narrowing correction, and explicit installed-API hygiene row
FL-W6-12. Those findings are integrated into FL-W-1-12…14 and FL-W6-01/12.

## A. Same-day independent-review findings and qualification

- [x] **OX-A01 — no-inline-datum fail-closed bug.**
  `with_datum_field` branches on the `Maybe` tag and rejects `Nothing` without
  evaluating `headList []`. Evidence: `0adf0fb08`; native-family no-datum
  regression; `make test-family-native-identity`.
- [x] **OX-A02 — stale Karda FC05 native fixture.** The earlier repair at
  `0adf0fb08` gave Claim a `Just` datum but kept Cancel at `Nothing`. The
  source-truth repair now validates one four-field FC05 datum envelope before
  branch dispatch, so both Claim and Cancel need that envelope. The Claim
  negative must also separate datum minimum `5` from paid output `4`; the old
  helper used one amount for both and therefore expected the correct `4 >= 4`
  acceptance to reject. KD-01 approved both corrections. `4f8954af8` keeps
  datum minimum `5` independent from paid output `4`; `d300124f8` gives
  Cancel the same four-field datum envelope as Claim. The bounded
  `make test-family-native-identity` gate passes 4/4.
- [ ] **OX-A03 — stale family census.** Eleven source pins and five Aiken
  inventory rows were repaired at `f228ae2a5`, but later frontend integration
  reopened the current-tree requirement. `1e504cab` adds the omitted AdaBasic
  FC05 and CardaLog FC06 dispatch sources, rebinds their source roles, and
  refreshes 14 stale byte/digest facts. The audit now advances through source
  inventory, ownership, and topology, then stops at the separate stale
  semantic-execution root under OX-A07. Keep this row open until exact-route
  evidence is rebuilt and all audit/completeness/generated modes pass; do not
  regenerate evidence with the retired synthetic emitter.
- [x] **OX-A04 — stale sample-parity record (reopened 2026-08-31).** The
  AdaBasic example retirement/rename after the earlier repair reopened live
  discovery. All three sample-parity modes currently fail because the
  recorded AdaBasic `human_sources` differs from discovery; all three coverage
  modes fail `SOURCE-DIGEST`. The exact protected update must replace the two
  retired top-level paths with `always_accept.abas` and
  `legacy/shared_signer_count.abas`, record public-top-level `4 -> 3`, refresh
  the changed four-language shared-source digests, and regenerate
  `SAMPLE-CONTRACT-PARITY.md`. An honest classification also changes AdaBasic
  frontend/showcase counts `15/17 -> 14/18`, so the equal-count policy needs an
  explicit protected-data decision before regeneration. The earlier
  48/19/16/9 primary-source, 12/13/15/13 supplemental-source, and 7/4/5/5
  public-top-level snapshot is historical, not current closure evidence. Keep
  this row open until the approved exact update makes audit, completeness,
  mutation, and generated-byte-identity gates pass.
  **Decision (2026-08-31):** approved as `AB-05` in the consolidated packet.
  Use the honest 14-source AdaBasic frontend count and 59-source portfolio
  total. Do not restore or misclassify a source only to retain equal counts.
  **Closure evidence (`7d54cf8b1`):** AdaBasic retains 19 recursive, 13
  supplemental, and 32 total sources; public top-level is honestly 3. Frontend
  ownership is 14, showcase ownership is 18, and portfolio frontend total is
  59. The inventory remains 153 sorted, uniquely indexed, live-byte-verified
  rows. Sample-parity audit, mutation self-test, and generated-byte identity
  pass. Coverage audit reports 153 sources, 40 implementations, and 32 cells;
  its self-test (including 42 Python tests), generated identity, and portfolio
  27/27 pass. Completeness now reaches only the intentionally demoted product
  boundary; no stale source path or digest blocks it.
- [x] **OX-A05 — stale AdaBasic FC05 Source Map v3 name pin.** Evidence:
  `c28c032f4` and `make test-adabasic`.
- [x] **OX-A06 — independent source review records.** All 40 consulted stems
  have signed `ox-alpha` records. Those records remain valid as source-review
  facts. They do not prove the complete frozen L3 policy: the post-L4 audit
  found incomplete FC00/FC05/FC06 qualification. The later L4 machine-fact
  promotion is reopened under OX-A07 and does not strengthen the reviewer
  verdict by itself. Current changed source/vector roots require a fresh
  cleared review before re-promotion.
- [ ] **OX-A07 — L4 publication.** Honest demotion, strict JSON, idempotent
  merge, route authority, D1/D2/D3 substrate, R5, and diagnostic protocols have
  landed. Normal `emit_l4_facts` still exits 2 because synthetic emission is
  disabled. Its dormant builder does not execute enrolled D1/D2/D3 routes: it uses
  in-process FE calls, label strings instead of retained input/context bytes,
  expected-as-actual outcomes, fallback map/blueprint facts, a hardcoded tool
  identity, and one compiled artifact copied into both alleged R5 runs. The
  production registry now enrolls all 40 routes, and R3 derives the exact 568
  route observations from the current 77 semantic + 54 ABI census law instead
  of the retired short vector lists. Implement public route execution, real
  retained bytes/outcomes, two
  independent generations, complete frozen semantics/ABI, D3 validation,
  serial/parallel/clean-checkout identity, and cleared review before checking
  this row. The 40-route enrollment also exposed three stale public test
  seams that still assert an empty registry: Receipt R1 fails 4/16, focused
  R1A1 fails 1/3, and focused D1 stops at the same count assertion. Production
  authority behavior is already coherent: exact enrolled identities
  authorize; provisional or synthetic routes remain unknown. Protected
  decision `R1-01` in the consolidated post-L4 approval packet changes only
  those expectations and adds the missed positive/mutation matrix.
  Evidence and work order:
  `lode/critical-review/four-language-post-l4-audit-2026-08-28/` Wave -1.

## B. Repository and code-quality findings

- [x] **OX-B01 — module interfaces.** Add or justify the missing public seam
  interfaces noted by the review: backend 16/17, weak coverage in
  `cps`/`uplc`/`common`, and no Midnight interfaces. Verification must include
  installed-package consumers and warning-clean builds; do not add empty
  ceremonial `.mli` files. Common is now 11/11, CPS is 20/20, and UPLC is
  14/14. Their 22 formerly inferred interfaces preserve and document the
  existing APIs. The clean-install gate compiles and links consumers against
  all three packages in bytecode and native modes. `dune build @install`,
  CIP-171, all 355 CIP-57 blueprint cases, Phase 6, backend, CPS transform,
  115 CALL/CPS cases, and all five V3 preamble groups pass. Backend is now
  17/17: the deprecated `Source_map_v3` compatibility module has an explicit
  interface that preserves the reader's type identity, and the clean-install
  gate links that boundary in bytecode and native modes. Midnight is now
  19/19. The 15 new complete interfaces select the non-breaking alternative:
  they retain every installed module and exactly preserve the former inferred
  surfaces. An independent OCaml 5.3 inference comparison matched all 15
  normalized bodies byte-for-byte (14,550 lines/540,669 bytes). No Midnight
  implementation or Dune module list changed, and the generated wrapper still
  has exactly 19 canonical aliases. The private clean-install gate references
  all 19 modules from external bytecode and native consumers; its poisoned
  META negative fails as required. `dune build @install`,
  `make test-common-findlib-link`, `make test-property-midnight`, and
  `dune build @test/lsp/runtest` pass. The property gate replayed 118 proof
  artifacts, 18 direct comparisons, and 122 invalid-model artifacts. Evidence:
  `a0b61932`.
- [x] **OX-B02 — process-global name supplies.** Backend compilation of an
  already-built CPS program is serialized and has concurrent determinism
  coverage, but source AST-to-CPS transformation happens before that mutex and
  still resets shared state. Add a concurrent full source-to-UPLC regression,
  then either serialize the complete public source pipeline or replace the
  globals with compilation-local state. Document the public thread-safety
  contract. The AST transform and backend now use one shared compiler-state
  lock, source-map callers receive an owned location snapshot, and an
  eight-Domain source-to-UPLC/map/fingerprint identity test passes together
  with the full backend, V3 preamble, and LSP compile-helper suites
  (`30ecb5cc`). The same regression then exposed the parser lexer's own
  module-global token/PIC state. Public parses are now serialized too, and the
  eight-Domain full pipeline passed ten additional isolated repetitions
  (`dd4b001c`).
- [ ] **OX-B03 — `blaster_gen.ml` monolith.** Split the 15,756-line generator
  behind a reviewed interface without changing generated proof projects.
  Verify focused generator goldens plus the bounded full Blaster gate. The
  implementation is now eight private modules behind a three-line public
  compatibility facade. A 24-project byte-identity gate matches the clean
  pre-split baseline; 473 focused tests, install build, manifest validation,
  status validation, and all 234 shell-generation checks pass. The first
  cold bounded Lean run reached 248/302 before the 1,200-second outer limit.
  After repairing the residual-lemma patch boundary, the formerly failing
  dependency/Spec build passed 302/302. A fresh full gate then passed all 234
  shell checks and 18 Lake project calls before CTF-01 `Prepared` stayed
  active without a new line for 15 minutes; it was stopped under the project
  stall rule, with no CABOL error. That stop exposed an orphaned Lake process
  group and empty shared-cache lock. `7accc9ae` adds owner-aware stale-lock
  recovery and lock cleanup. A clean focused CTF-01 retry then reached 245/303
  dependency jobs at its 900-second bound and proved that foreground timeout
  still orphaned a compiler grandchild. `a67042a3` gives each Lake invocation
  an owned watchdog process group; regressions now prove both inner timeout
  and outer `SIGTERM` kill a long-lived grandchild and release the lock. The
  warmed bounded retry with `BLASTER_LAKE_PREP_CEK=1` completed Prepared in
  8.5s, Obligations in 7.9s, Theorems in 126s with two `✅ Valid` results, and
  Diagnostics in 8.8s. The successful log SHA-256 is
  `56da9c71aa5c7ba8fd95324e4ec27139de30a135fbe18907db0d76081320d0cb`.
  A post-watchdog default full retry passed all 234 fixture/manifest checks and
  18 Lake product stages (36 Spec/Obligations builds) before default CTF-01
  `Prepared` again emitted no line for 10.5 minutes. It was stopped under the
  mandatory stall rule with no test failure; the supervised cleanup left no
  owned process. Its log SHA-256 is
  `b25146038251a38a01118430ad76b45916002c162db8d53d3fcc1031528c2277`.
  Closing this row therefore needs a reviewed decision on qualifying the
  opt-in prepared-CEK path (or another semantic-preserving performance fix) as
  the bounded product gate, plus approval to narrow the installed inferred
  API. The measured repository API is one abstract proof-profile type plus 20
  generator/scaffold functions; the proposed `.mli` hides the hundreds of
  inferred lowering helpers while preserving every in-repository caller. The
  original `BLASTER_LAKE_PREP_CEK=1` result was performance/proof-closure
  evidence only: it had no independent differential from direct upstream
  `cekExecuteProgram`/`runSteps`, and
  `scripts/test_blaster_prep_cek_patch.sh` checked worklist structure only.
  Keep PREP_CEK experimental and non-default. Qualification requires a green
  upstream-oracle differential, killed semantic mutants, and the exact
  bounded 24-case profile/cap matrix. Those finite tests are not a universal
  equivalence proof, so explicit user approval is still required. Installed-
  API narrowing approval is separate. `527b1047`, `4597858e`, and `e45b22bf`
  supply the reviewed qualification substrate: an exact generated
  24-source census (25 builtins, eight term forms, 34 coverage cells), 34 base
  upstream-CEK exec/prop differentials, 12 live legacy-list profile cells,
  13 named semantic-mutant families, and a sealed 24-row product matrix. A
  cleared trust review confirms that the public gates cannot be bypassed with
  a spoofed recursive `MAKE`, all legacy-profile consumers share one
  non-vacuous production transformer, the census derives each fixture row
  from generated UPLC, and mutation accepts only exit 1 with the exact first
  named Lean theorem failure. The no-Lake qualification, matrix, and census
  gates pass. The 43,200-second product watchdog is an independent
  fail-closed global bound; the matrix's 1,200/3,600-second values remain
  per-Lake-command limits. The direct semantic build reached green content
  for all 34+12 cells and a direct replay killed all 13 mutants, but the first
  official semantic Make run timed out in Nix setup before Lean. A later clean
  run of the exact `make test-blaster-prep-cek-semantics-nix` target at
  `2bede74c` passed in about 48.5 seconds and proved 34 base, seven
  symbolic-data, and 12 legacy-profile cells against the independent upstream
  CEK oracle. The official mutation gate and real 24-project product matrix
  have not yet passed and are not claimed. `546263a2`, `ce203686`, and
  `2bede74c` then added independently reviewed symbolic-data specialization.
  The focused semantic gate proves the same 34+7+12 boundary. The
  arbitrary-tail and continuation-sharing mutants are killed. `ebb6821c` and
  `7b7156e5`
  separately make Valid proof receipts bind canonical live artifacts,
  dependency trees, the current flake proof tool, and the proof log; the old
  149-second CTF-02 receipt is therefore legacy-unsealed and is not a current
  source/configuration baseline.

  A fresh current-source CTF-02 run now generates and builds Prepared, but
  Theorems remains active without a result past the stall window. Exact
  inspection finds one prepared `cabolRunDataListOpResidual` whose 13,351-node
  raw CEK stack implements the signer-count/nonempty guard. The full prepared
  proposition has 13,441 raw expression nodes but only 926 unique DAG nodes.
  Six generated goals (two redeemer-list shapes times three nonempty signer
  shapes) are structurally valid. Each bounded optimizer-only probe exhausts
  its transition budget before SMT, so raising the 10-second solver timeout
  or the 1,200-second product cap is not an accepted fix. Three bounded
  prototypes were rejected: whole-expression simplification was a no-op; a
  guarded-branch shortcut reduced the proposition to 2,703 raw nodes but
  still timed out; and a narrow nonempty-list residual hook was not reached
  before the optimizer exhausted its budget. Moving the existing
  success-state simplifier to the application root and then to a telescoped
  pre-`Optimize.main` root also left the same six cases at exactly 5,000
  transitions; neither hook reached the nested state. The next discriminating
  seam is a focused CTF-02-shaped regression that bounds raw prepared shape
  and optimizer transitions, followed by a compact, semantic-preserving
  representation of the shared signer guard. This row remains open.
- [x] **OX-B04 — UPLC binder discipline (`DEBT-SUB1`).** Generate real binder
  uniques and add arity/capture validation. Regenerate and review all affected
  UPLC and sourcemap goldens. Codegen now resolves source names through an
  exact binder environment, every generated/helper/optimizer/CSE binder owns
  a program-global unique, continuation substitution alpha-freshens copied
  binders, optimizers compare exact names, and both validators reject free
  unique mismatches and duplicate binder uniques. The semantic validator also
  rejects over-applied builtins. Focused shadowing, alpha-equivalence,
  capture, recursive-helper, printer, and arity regressions pass in the
  18-case Phase 6 suite (`dd4b001c`). All 83 example pairs and all 86 compact
  and pretty sourcemap goldens were regenerated and reviewed (`7ab4c4d9`),
  the 22 integration-owned UPLC artifacts were refreshed (`7ab0d8a5`), and
  all 169 candidate UPLC files parse in `pluc`. The full backend, 686-case
  PluC integration, 52-case O3 gate, O1/O3 686-case differential, and 15-case
  cross-language equivalence gates pass.
- [ ] **OX-B05 — CPS/source spans (`DEBT-SUB2`).** Carry locations through
  `Cps_ast` and `cps_builder`; replace synthetic frontend spans with real
  source spans. Verify every frontend sourcemap route. The reviewed compatible
  representation is an additive transparent
  `TLocated of Cabol_common.Ast.loc * term`; raw constructors remain explicitly
  unlocated, optimizers preserve or inherit locations, and semantic
  equality/CSE ignore the wrapper. A global physical-term side table is not
  acceptable. The core migration must update every CPS walker, make BE-E010
  use the nearest span, and derive the existing per-call name/location snapshot
  from located CPS. A fresh audit found that the four previously claimed work
  orders did not exist. `m8/WO-OX-CPS-LOCATED-SUBSTRATE.md` now freezes a
  semantically inert controller preparation, and four
  `m8/WO-OX-{PASCARD,ADABASIC,KARDA,CARDALOG}-CPS-SPANS.md` packets identify
  the audited real, synthetic, fabricated, and disabled module routes. Phase B
  of the controller packet freezes the builder, BE-E010, optimized-snapshot,
  CABOL/batch, merge-policy, and final integration work that FE ACLs cannot
  own. This cannot land
  as a green controller-only flip: the installed exhaustive-match source
  change needs approval, then all four frontend builder consumers and their
  CPS-shape/map tests must migrate in the same integration window. Explicit
  frontend tables win per name; derived locations fill only missing names and
  qualify only when their filename matches an input source path. Synthetic
  spans never qualify as map evidence. Published map byte changes receive a
  separate review before golden or example refresh.
- [ ] **OX-B06 — PasCard post-S1 ceilings.** Re-measure FC01 and restore
  within-ceiling assertions without relaxing a cap by guesswork. Every numeric
  packet recorded before the current v2, canonical-V3, binder, and family-port
  changes is stale. Current tests observe pretty/compact/raw-Flat/double-CBOR
  at 215,662/102,122/1,707/1,713 while still comparing against historical
  30,000/5,000/600/620 caps. Do not adopt either set as the final policy.
  Complete OX-E05, route retirement, canonical-V3 migration, and source-driven
  lowering first. Then measure the final installed route, record exact map and
  PluC facts, apply the reviewed non-arbitrary cap policy, and pin boundary and
  over-cap behavior. Rewrite the stale
  `m8/WO-OX-PASCARD-FC01-CEILINGS.md` before dispatch.
- [x] **OX-B07 — AdaBasic dead teaching wedges (`DEBT-ABAS-1`).** Re-home live
  semantic coverage, then remove the dead installed teaching library in the
  same AdaBasic-lane change. Approval is no longer missing: D-A in
  `SURFACE-RETIREMENT-POLICY.md` was approved on 2026-08-27 and explicitly
  retires the dead teaching wedges. The current footprint is about 1,984 lines
  across `Basic_signer_residual`, `Basic_vesting_residual`, and
  `Basic_signer_envelope`; they remain in `src/adabasic/dune` and are
  re-exported by `adabasic.ml`/`.mli`. Preserve live checker, membership,
  FC01/FC03/FC05, map, determinism, and cost-parser coverage before deletion.
  The TDD lane at original `4137c767a`/`e9127621a`, integrated as
  `e9797eb1d`/`330d13639`, proves the three approved modules are absent from
  installed clients while the live private `Basic_signer_runtime` retains six
  consumers. The review traced every removed suite to live replacement
  coverage. Focused gates, four examples, native identity 4/4, portfolio
  27/27, and `@install` pass. Full AdaBasic has only the exact protected A4h
  baseline failure. Independent GPT-5.6-sol xhigh review returned APPROVE with
  no findings; its fixed packet is
  `four-language-post-l4-audit-2026-08-28/ADABASIC-DEAD-WEDGES-CLEARED-REVIEW-2026-08-31.md`.
- [x] **OX-B08 — NFT minting equivalence.** Fix both pre-existing
  `test/equivalence` failures. Pin an accept and each reject gate against the
  same current Aiken and CABOL policy; do not weaken or bless the drift.
  `513ec587` makes cached projections honor `FIELD-INDEX`, but a fresh compile
  audit proved that was not the full closure: textual codegen still collapsed
  distinct binder uniques onto the same printed name. Exact binder rendering
  and resolution in `dd4b001c` removes that collision. The fresh Aiken-style
  PluC case now accepts, its missing-authority/wrong-quantity/two-asset
  negatives reject, and all 15 CABOL/Aiken equivalence tests pass in 372.27s.

## C. Git safety and worktree hygiene

- [ ] **OX-C01 — off-machine remote.** No remote is configured. Obtain the
  remote URL and explicit push permission, add it, push all required refs, and
  verify fetchability. The verified local bundle is a safety net, not an
  off-machine remote. The current complete local checkpoint is
  `../cabol-full-backup-20260829-b2c6ec6c.bundle` (37,785,892 bytes, SHA-256
  `321521f3e97320d0247e22144efcf8f0918ee9da47688228b634ab050834200c`).
  `git bundle verify` reports complete history and pins `master` at
  `b2c6ec6c`, all current task/default family lane refs, the four preserved
  Midnight heads, the other local compatibility branches, all five tags, and
  the local stash. A fetch into an empty bare repository reconstructed all 34
  published refs exactly; `git fsck --full` returned 0 and a final object check
  found the pinned controller commit. This refreshed local safety net still
  does not satisfy off-machine recovery.
- [x] **OX-C02 — Midnight branch disposition.** Review the four unmerged
  `feature/midnight-zkir-*` histories, choose the authoritative lineage, and
  integrate or archive the others with verified recoverability. Do not merge
  507 commits on ancestry count alone. A commit-by-commit audit recommends
  `feature/midnight-zkir-field-vector-index` at `cc1c81a6`: its coverage is
  equivalent to or stronger than the direct line and every one of the 21
  integrated-only commits, so none is a port candidate. `2fc58162` ports the
  exact `dune-project` blob from `f757e94f` to that field line. The warm
  fresh-checkout `timeout 1200 make test-property-midnight` then passes 118
  proof replays, 18 direct comparisons, and 343 invalid-profile replays with
  zero invalid, skipped, unsupported, or generic results. Immutable annotated
  archive tags now preserve the support (`742fd742`), direct (`5a6c9ab2`), and
  integrated (`dfc32506`) tips; a qualification tag pins the authoritative
  field tip (`2fc58162`). The original branch names remain as compatibility
  refs and no divergent history was merged. The fresh complete
  `../cabol-full-backup-20260823.bundle` passes `git bundle verify`; an empty
  bare repository fetched its heads/tags, matched all four pinned tips and
  then-current `master`, and passed object-connectivity verification.
  Off-machine recovery remains separately open under OX-C01.
- [ ] **OX-C03 — frontend worktree isolation.** The missing
  `family/{pascard,adabasic,karda,cardalog}-dev` branches and four documented
  worktrees were restored with `m3/scripts/setup-fe-worktrees.sh`. All four
  clean lane branches were later fast-forwarded from `03beba68` to the
  reviewed integration tip `f1153f91` before new work-order dispatch. This
  current-tree invariant has reopened: none of the four default lane tips
  contains current controller HEAD, and the PasCard default lane has protected
  `test/pascard/dune` plus untracked `test/pascard/dbg_census.ml` WIP. Preserve
  that WIP. Use fresh controller-based task worktrees, as OX-E05 now does, and
  reconcile every retained lane before the final integration audit.
- [x] **OX-C04 — generated `examples/**/*.uplc.map` dirt.** Establish and
  test the artifact policy, then ignore or publish generated maps
  consistently without hiding tracked goldens. Published examples are now
  exactly the 83 tracked adjacent `.uplc`/`.uplc.map` pairs. The update target
  regenerates that complete set, and `test-example-sourcemaps` proves every
  map is tracked, names its artifact, parses as JSON, and is byte/structure
  identical to a clean rebuild. All 93 example sources compile. Golden maps
  remain a separate immutable contract and pass all 86 layout variants.
- [x] **OX-C05 — `implementer/` dirt.** Preserve any cited evidence, move
  durable records to tracked dossiers if required, and ignore or remove only
  disposable logs. The 33 logs cited by Wave 8–11 status records now live in
  `lode/critical-review/family-waves-8-11-evidence-2026-08-08/`, and every
  citation points there. The later W16 Karda review citation was absent from
  the worktree, all refs, and repository object history. Both the living
  status and its frozen package copy now cite the durable implementation TIP
  `c2091a2e` and controller promotion `ae9e3d46b`, remove the unrecoverable
  quotation, and state that the missing review does not strengthen the
  historical claim. Unrelated scratch remains untouched.
- [x] **OX-C06 — stale `tiny.uplc.desc.golden`.** Prove it is redundant, then
  remove it or add it to the generating/checking golden contract.
  The untracked file was byte-identical to tracked `tiny.uplc.desc` (SHA-256
  prefix `0296a63b`), had no references, and was outside the golden harness;
  it has been removed from the working tree.
- [x] **OX-C07 — other pre-existing dirt.** Classify every other untracked
  path before the final clean-tree audit. Do not delete unrelated user work.
  The Midnight `.midnight/` directory is reproducible multi-file compiler
  output and is now ignored. The untracked goal prompt and external-review /
  failed-dispatch records under `lode/` are durable project evidence and are
  preserved verbatim as tracked files. No unrelated content was deleted.
  The current `_build_final/` and `_build_iso*` directories are protected user
  state, not evidence of a clean final tree; preserve and explicitly classify
  them in OX-I04.
- [ ] **OX-C08 — stale generated readiness claims.** Update the coverage
  generator first, then regenerate status/spec documents that still say all
  cells are L0 or lack source review. Correct the stale Karda FC00 description
  at the same source. Verify generated-file identity and require a search for
  contradictory `L0`/`0/32`/`no source review` claims to return only dated
  history. The earlier evidence-derived block and Karda metadata repair were
  valid, but this row remains downstream of OX-A03/A07. At controller
  `1c5fe944`, family `--audit`, `--completeness`, and `--check-generated`
  advance through the repaired source inventory and stop at the first stale
  execution fact, `EVIDENCE-SEMANTIC-ROOT:FC00/PasCard/port`. The old
  `SOURCE-ROWS` and 44-versus-48 PasCard failures no longer describe the live
  tree. In Nix, sample-parity `--audit` and `--check-generated` pass;
  `--completeness` is honestly red for exactly 16 test-only product cells.
  `LANGUAGE-READINESS.md` and `FOUR-COMPLETE-STATUS.md` still contain stale
  route/level prose. Close only after OX-A07 rebuilds exact public-route
  semantic roots, the generator inputs settle, stale readiness prose is
  regenerated, and every audit/generated-identity gate passes.

## D. CABOL core boundaries

- [x] **OX-D01 — linear `SEARCH ALL`.** Accepted and documented because UPLC
  lists have no random access; tests pin the iterative scan.
- [x] **OX-D02 — cosmetic PIC edit characters.** Accepted and documented:
  on-chain execution has no formatted-output surface.
- [ ] **OX-D03 — warnings-only type checker.** Decide and document the stable
  error boundary, then promote unsafe cases to located errors without turning
  valid compatibility warnings into breaking failures without approval. A
  bounded public-compiler audit proved that seven current warning paths emit
  ill-typed UPLC while returning success: alpha/group/raw-Data arithmetic,
  both numeric/alpha `MOVE` directions, `COMPUTE` into `PIC X`, and `SET` with
  a `PIC X` index. Examples include `addInteger 1 #41424344` and integer/data
  operands passed to `equalsByteString`/`equalsInteger`. None of 448 tracked
  CABOL sources emits a `TYPE*` warning, but external warning-accepted sources
  would break. Approval is required before the shared compile/run/CPS/
  blueprint/batch/LSP boundary makes these located errors. Naming, data-style,
  procedure, and linkage compatibility diagnostics remain warnings.
- [x] **OX-D04 — live-chain conformance corpus.** Add Cardano-serialized V3
  ScriptContext fixtures for every field shape used by CABOL and the four
  frontend residual routes. Cross-check decode and verdict behavior with an
  independent ledger implementation. The synthetic prerequisite is repaired
  in `83a2c668`: TxInfo fields 4/6/9/10/12 use Map containers, the transaction
  id and optional treasury/donation fields use their canonical outer shapes,
  malformed fixture decodes fail closed, and both the fixture API and tests
  identify the corpus as synthetic. The ledger descriptor now records
  canonical interval bounds and two-field TxInInfo. The 9-case ledger suite,
  69-case kernel gate, three backend suites, and all four frontend library
  builds pass. This does not qualify as live-chain evidence: a Conway
  transaction does not embed ScriptContext. Closure still needs an authorized
  named transaction, its resolved input/reference UTxOs and time/protocol
  trace, official ledger derivation, and an independent decoder. A current
  official-source audit confirms that the Conway
  [translation golden](https://github.com/IntersectMBO/cardano-ledger/blob/bbf77221512003c3ed45ce409d47356aefe325df/eras/conway/impl/golden/translations.cbor)
  is generated from QuickCheck `TranslatableGen` values, while the official
  [Plutus V3 node tests](https://github.com/IntersectMBO/cardano-node-tests/blob/e1275f9d4efac35a6ac4ea8f50189bf329c9c769/cardano_node_tests/tests/tests_plutus_v3/test_mint_build.py)
  construct and submit transactions against an active cluster. Neither source
  supplies a checked-in live raw-transaction/resolved-UTxO/protocol trace
  bundle, so using either alone would not close this row. **Implemented
  2026-09-02; independently approved and integrated 2026-09-08:**
  `lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/` preserves
  two named preprod Conway transactions and all seven transactions that supply
  their regular/reference UTxOs. The official Mithril v2 client certified all
  nine transaction ids and their signed block/slot inclusions. All nine
  transported transaction bodies are bound to those identities by
  BLAKE2b-256. The two target transactions are also reconstructed byte for
  byte from official-node ChainDB blocks whose header and body hashes match
  their certified inclusions. An exact official
  `cardano-ledger` 6176e413 extractor, the official hybrid Byron/Shelley clock,
  and epoch-310 protocol parameters derive five V3 `ScriptContext` values.
  CABOL's independent decoder projects the exact live signer, interval,
  TxInfo, nested-Map Value, and Spending/Minting/Rewarding shapes. Compiled
  residual signer, validity, and value predicates agree on positive and
  one-boundary-negative verdicts; corrupted serialized values fail closed.
  Fresh official-ledger rebuild and exact five-context replay passed. The
  repaired candidate `833dba0d5` has independent
  [R2 approval](four-language-post-l4-audit-2026-08-28/OX-D04-R2-CLEARED-APPROVE-2026-09-08.md)
  and is integrated at `b2d3d71bf`. Its integrated D04 gate passes. The broader
  family run has one separate PasCard CMI digest assertion pending; D04 does
  not promote family artifact qualification.
- [ ] **OX-D05 — per-language editor tooling.** Define the shared LSP seam and
  deliver language-aware diagnostics/navigation for the frontend routes, or
  obtain explicit acceptance of the multi-year deferment. CABOL-only LSP
  coverage does not close this row. A cleared API audit rejects an unqualified
  controller-only implementation today: PasCard v1 has no located AST;
  Karda's located canonical checker omits product routes while its product
  compiler collapses some failures to column 1; CardaLog's located Horn
  grammar is distinct from its default line route; and AdaBasic's located
  checker does not match every CLI route. The existing CABOL server also
  discards `didOpen.languageId` and must not advertise CABOL hover, rename,
  formatting, semantic tokens, or compilation for other languages. A safe
  additive beachhead is a separate shared core plus four thin binaries that
  advertise only diagnostics, document symbols, document-local references,
  and definition for adapter-issued symbol identities. Full semantic parity
  needs frontend-owned located, route-aware analysis APIs. Choose that FE
  work, explicitly accept the conservative beachhead, or reaffirm deferment;
  none is assumed here. Current source extensions are `.pascard`, `.abas`,
  `.karda`, and `.clog` (also `.cardalog` in the CLI), not the dossier's
  provisional `.adab`.
- [x] **OX-D06 — honest focused LSP gate.** The prior `make test-lsp` ran the
  repository-wide `@runtest`, piped output through `grep | head`, and ended in
  `|| true`; a missing `dune` therefore returned success. The target now runs
  `dune build @test/lsp/runtest --force` directly. The same missing-tool probe
  returns 2, and the real bounded target passes all 10 LSP suites / 35 tests.

## E. PasCard findings

- [ ] **OX-E01 — truthful v2 purpose boundary.** The old blanket
  “Spending-only v2” statement is false. V2 parses Spending and Minting;
  general residual lowering still refuses non-Spending with `PASC-P5-E013`,
  while a special canonical route implements Minting. Replace the blanket
  claim with an executable capability-by-purpose ledger. Require wrong-purpose
  tests for every enrolled route and claim a purpose only when retained UPLC
  executes it.
- [x] **OX-E02 — immutable assignment semantics.** Tested deliberate
  lowering; mutable Pascal state is not claimed.
- [ ] **OX-E03 — remove public fallback routing.** The old vault invariant and
  residual stamp remain characterized, but the public compiler still silently
  tries script-argument, canonical-v2, Menhir, and residual routes. Approved
  D-P requires one v2 parser/checker/lowerer public path. Move any retained
  compatibility API outside the product route and add mutants proving malformed
  v2 cannot compile through a fallback.
- [x] **OX-E04 — signer+mint mix.** Deliberate fail-closed product policy with
  located diagnostics; no signer requirement is silently dropped. This closes
  the retired mixed-residual negative only, not current v2 FC04 purpose or
  composability support.
- [x] **OX-E05 — legacy teaching-Value walk.** `21a822e22` adds a red
  same-artifact suite for real Map-Ada acceptance, amount/policy/token opposite
  verdicts, empty and malformed maps, duplicate-key aggregation, negative
  quantities, and teaching-shape rejection. `5ccb8e762` replaces the PasCard
  T12 walk with the real nested `Map CurrencySymbol (Map TokenName Integer)`
  decoder. The focused suite passes 1/1 and the full PasCard gate passes its
  407-test main suite plus all focused executables. A fresh GPT-5.6-sol xhigh
  review approved the range with no material findings; its durable record is
  `lode/critical-review/ox-e05-pascard-real-value-review-2026-08-29.md`.
- [ ] **OX-E06 — FC01 size ceiling.** Same closure as OX-B06, owned by the
  PasCard lane. The old packet and its 50,769/10,321/1,035/1,041 measurements
  are stale; current tests observe 215,662/102,122/1,707/1,713 against still
  older caps. Re-measure only after OX-E05, D-P retirement, canonical V3, and
  source-truth work settle. Rewrite the work order before dispatch.
- [ ] **OX-E07 — property/fuzz negative corpus.** Exercise the shipped public
  parser/checker/compiler with malformed variants, bounds, mixed purposes,
  and runtime opposite-verdict mutations. Persist deterministic seeds. The
  current `test_parse_error_corpus` is a useful static list of at least 50
  strings, but it is not generated property/fuzz coverage. The existing work
  order targets retired Wirth/v1 paths; rewrite it for canonical v2, real V3
  Data, typed generators, fixed seeds, shrinking, and independently killed
  source/runtime mutants.
- [ ] **OX-E08 — external audit pack.** Finish the PasCard audit freeze with
  reproducible commands, exact source/artifact roots, reviewed residual
  boundaries, and independent sign-off. The current W5 freeze is explicitly
  not an external audit, describes a retired surface, and still contains
  stale/copied `K / q / APL` wording. Rewrite the pack for v2-only after
  OX-E05/E06/E07/E10 and route consolidation. Closure still requires a named
  reviewer outside the author workstream.
- [ ] **OX-E09 — surface/default sprawl.** Prepare the measured default-v2
  compatibility packet, then execute the approved decision. D-P was approved
  on 2026-08-27: v2 is the default and only public source/CLI surface; v1,
  Wirth teaching, residual line DSL, and RD fallback are retired. The no-flag
  v2 switch and flag removal have landed, but public `compile_file` and
  installed fallback/V1 seams remain. Finish product-route retirement and
  archive migrated examples. Review installed API removal separately where it
  affects external OCaml consumers.

- [x] **OX-E10 — required PasCard subranges.** The source review incorrectly
  claimed that subranges were a declared non-goal. The governing PasCard plan
  requires `type Threshold = 1..16`, a decoder that rejects values outside
  the range, and PASC-1 schema integration. Closure required located parsing,
  nominal/type checks, public-decode bounds, lowering, source-map coverage,
  and one retained artifact proving 1/16 accept while 0/17 reject. The
  arbitrary-precision backend and
  PasCard RED/GREEN sequence landed in `71c204fbf`, `ce225f408`, and
  `bffb8eb5a`; compatibility/protected follow-ups landed in `751ddd589`,
  `b58df1d55`, and `33fd8ae21`. The cleared OX-E10 review approved the
  implementation with no follow-up, and the full PasCard gate passes.
- [x] **OX-E11 — Pascal general-purpose exclusions.** Pointers, file types,
  objects, exceptions, unrestricted recursion, and generic ISO Pascal
  completeness remain explicit non-goals of the pragmatic contract language.
  Exact located `PASC-E2401`…`PASC-E2405` refusals now run through public V1,
  Wirth, V2, `compile_file`, and CLI routes. Adjacent valid syntax, exact-word
  binders/callees, earliest-source-hit selection, CLI cleanup, and no-artifact
  failure are pinned. Subranges remain excluded from this row and tracked by
  OX-E10.
  **Evidence (`3ec112452`, `ca55172e0`):** implementation plus 28-case focused
  suite. `timeout 300 nix develop -c dune exec
  test/pascard/test_ox_e11_nongoal_negatives.exe` passes 28/28; after the
  OX-I03 harness/parser/routing repair, `timeout 1200 nix develop -c make
  test-pascard` passes every PasCard stanza, including the 407-case main suite.

- [x] **OX-E12 — scalar constant API compatibility and checked authority
  indices.** Scalar `PaymentKeyHash` constants and exact opaque-byte behavior
  were integrated through `2c7c50816`, but the scored full-language audit
  found that the installed dispatch-base
  `v2_const_decl.elements : expr list` record field had been replaced by
  `init : v2_const_init`. The focused compatibility test protected a
  lane-local constructor, not the actual old record API. Restore the exact
  public record shape and carry scalar/set classification plus aggregate
  `set(...)` spans through private per-parse metadata. Add a real external
  installed-package client. In the same TDD slice, stop an oversized positive
  or negative authority index after exact located `PASC-P5-E010`; never call
  `Z.to_int` after the failed bound check.
  **Closure (`df2ee09a3`, 2026-08-30):** trailer-free RED/GREEN history
  `db2a747eb`…`d85adc1dd` restores the exact `elements : expr list` record,
  keeps `v2_const_init` additive, validates forward Named set constants
  against the final set table, retains aggregate `set(...)` provenance in a
  per-parse sidecar, and stops non-fitting authority indices before
  `Z.to_int`. Two clients compile and run against only the installed package.
  Controller post-merge gates pass: API 2/2, installed clients 2/2, overflow
  6/6, named refusal 2/2, forward declarations 3/3, scalar PKH 29/29,
  portfolio 27/27, native identity 4/4, and `dune build @install`. A fresh
  GPT-5.6-sol xhigh review returned **APPROVE** with no findings and matched
  the integrated FE patch to the lane by stable patch ID
  `1f664cb664bbfd0865c99618a8dd0693c47abf28`. The only full PasCard failure
  is the separately tracked source-map size pin `40357` to `40202`; the
  reviewer reproduced it unchanged at lane base `8885d16b`, so it is not an
  OX-E12 regression. The verbatim final review is retained in
  `lode/critical-review/ox-pascard-scalar-pkh-const-review-2026-08-29.md`.

- [x] **OX-E13 — PasCard source-purpose, repeated-leg, and atomic-artifact
  truth.** The fresh implementation re-audit proved that teaching compilation
  could ignore the declared purpose, collapse repeated legs through
  `List.find_map`, report imprecise E022 sites, throw on malformed SHA input,
  leak private implementation modules through the installed package, and
  publish UPLC before its map was safely staged. Merge `3659f32e8` integrates
  the trailer-free PasCard TDD lane through `5ec8debce`: checked source purpose
  now owns the backend purpose and runtime guard; all supported legs compose
  in source order; invalid, duplicate, and incompatible legs fail at exact
  sites; malformed SHA-256 input is a located refusal; UPLC/map publication is
  one rollback-safe transaction; and diagnostic failures keep stdout and the
  artifact set empty. `V2_teaching` retains its full dispatch-base installed
  API while `Datum_bound_core`, `V2_teaching_core`, CLI support, and atomic
  publication internals are source-sealed. Controller commits
  `a67e00f94`…`86fab29b3` similarly source-seal `Purpose_gate_names`, and
  `6b7d8e3d` refreshes the intentionally tripped FC00 artifact census.
  Independent GPT-5.6-sol xhigh review returned **APPROVE**. Integrated gates:
  purpose-leg 27/27, installed client/boundary 4/4, native identity 4/4,
  portfolio 27/27, backend residual 70/70, examples, `@install`, and the fresh
  byte/native findlib consumer all pass. Full `make test-pascard` has only the
  separately approval-gated OX-I05 FC05 map-size pin `40357` to `40202`.
  Verbatim review:
  `four-language-post-l4-audit-2026-08-28/GPT56-SOL-XHIGH-PASCARD-PURPOSE-ATOMIC-FINAL-REVIEW-2026-08-30.md`.
  A later census found that the public `Family_diagnostic_emit` addition had
  reopened this row. `533dca155`/`278023d30` add the missing meaningful
  interface and installed-client census. Cleared review then found and drove
  a real selection-contract repair: `d3df1b7f3`/`beaaf13c8` require the first
  protocol-encodable located Error after any non-error, unlocated Error, or
  invalid protocol value. Installed bytecode/native clients, all 209 backend
  tests, and `@install` pass. The final independent xhigh verdict is APPROVE;
  all rounds are preserved in
  `four-language-post-l4-audit-2026-08-28/BACKEND-DIAGNOSTIC-INTERFACE-CLEARED-REVIEW-2026-08-31.md`.

## F. AdaBasic findings

- [x] **OX-F01 — bounded/host teaching scope.** The two compilation stories
  are explicitly stamped and tested; host-fold output is not described as a
  live residual.
- [ ] **OX-F02 — separate deliberate exclusions from required reuse.** IEEE
  floats and unbounded loops remain tested non-goals. Imports/packages are no
  longer a blanket exclusion: the language plan and FL-W6-07 require static,
  acyclic, target-neutral modules/imports. Keep dynamic loading and ambient
  state out; implement the bounded static subset with cycle/export tests.
- [x] **OX-F03 — dead teaching wedges.** Same decision and implementation as
  OX-B07, owned by the AdaBasic lane. The compatibility packet accounts for
  all code callers and preserves the live `Basic_signer_runtime` and
  `Basic_fc01/03/05_residual` surfaces. D-A already approves removal; re-home
  coverage, remove the dead exports/modules, and run installed-consumer tests.
  Closed with OX-B07 by integrated commits `e9797eb1d` and `330d13639`; see
  the cleared review packet cited there.
- [ ] **OX-F04 — canonical default.** Prepare the exact affected-source,
  command, diagnostic, and artifact compatibility packet, then execute the
  approved D-A decision. Generic commands now select canonical contracts, but
  the `adabasic program ...` alias remains and `contract parse` is missing.
  First remove the P0 contract-name/body-ignoring semantics under
  `m8/WO-OX-ADABASIC-SOURCE-TRUTH-P0.md`; command cleanup must not preserve or
  rename that miscompile. Then integrate the reviewed Step4 namespace
  retirement, add the complete
  `contract {compile,check,eval,cost,format,explain,parse}` namespace, and
  remove name-based/legacy dispatch rather than adding program aliases.
- [x] **OX-F05 — mandatory `END IF`.** Prepare a separate compatibility
  packet and execute the approved D-A rule. Multi-line omission already
  rejects, but the canonical parser still accepts an inline conditional
  without `END IF`, and the README still teaches optional `[END IF]`. Add the
  failing inline case, require the terminator everywhere, update examples and
  formatter behavior, and preserve exact located diagnostics. Integrated TDD
  commits `fcbcd4288`/`84a7612f2` and review-repair commits
  `8d705a891`/`902ee81c7` require a real `END IF` for concise and structured
  forms. Exact `ENDIF` and `END-IF` attempts reject with located `ABAS-E2101`
  naming `END IF`; lookalike identifiers remain valid. The formatter emits one
  terminator per `If` and is byte-idempotent. Focused 13/13, BasicEval 13/13,
  membership 18/18, examples 4, portfolio 27/27, native identity 4/4,
  installed API 4/4, and `@install` pass. Full AdaBasic has only the exact A4h
  baseline failure. Independent GPT-5.6-sol xhigh rereview returned APPROVE;
  both rounds are preserved in
  `four-language-post-l4-audit-2026-08-28/ADABASIC-OX-F05-CLEARED-REVIEW-2026-08-31.md`.
- [x] **OX-F06 — VB-style query surface.** The reviewed bounded array/query
  subset remains an explicitly accepted deferred design, not an AdaBasic v1
  product claim. The governing note records the user's 2026-08-08 direction
  to keep it out of Waves 8, 9, and 10; the Wave 8, Wave 9, and Wave 10 goals
  repeat that boundary and route current AdaBasic products through the shipped
  bounded `FOR EACH`/residual forms instead. No parser, typed-IR, or residual
  capability is inferred from the illustrative LINQ syntax. Reopening
  `ABAS-LINQ-001` through `ABAS-LINQ-005` is a separately scheduled future
  product decision, with the existing linear-only/refused-form contract as its
  starting point.
- [x] **OX-F07 — retro BASIC control flow.** `GOTO`, numbered-line control
  flow, `ON ERROR RESUME NEXT`, implicit Variant semantics, runtime I/O, and
  unbounded loops remain deliberate non-goals of the structured, typed,
  bounded AdaBasic identity. `5204df778` adds a private statement-boundary
  classifier and stable `ABAS-E2301` through `ABAS-E2306` diagnostics;
  `2838204dc` pins separate numbered-statement, `GOTO`, `ON ERROR RESUME
  NEXT`, explicit/implicit Variant, `PRINT`, and unbounded `DO`/`LOOP`
  sources through `Syntax_parser.parse`, `Basic_check.check_source`, legacy
  `Surface.parse_and_compile`, and the public `check`/`compile` CLI. The tests
  require exact useful spans, one error, empty failure stdout, no UPLC/map/
  Flat/double-CBOR artifact, adjacent structured positives, and whole-word
  identifier non-false-positives. `100353d4b` separately restores the
  pre-existing `shared_signer.abas` Dune dependency needed by the full gate.
  Independent verification: `timeout 300 nix develop -c dune exec --
  test/adabasic/test_ox_f07_nongoal_negatives.exe` (12/12) and `timeout 1200
  nix develop -c make test-adabasic` (exit 0). Work order:
  `m8/WO-OX-ADABASIC-NONGOAL-NEGATIVES.md`.

## G. Karda findings

- [x] **OX-G01 — migration guard false positives.** The code fix exists in
  `9296b7963`, but close this only after exact regressions cover legal
  `row:`/`constraint:` bindings and a digit-leading credential such as
  `ASSERT 0011ff IN SIGNERS` through the public routes.
  `25a625944` adds shipped `Surface.compile_auto` positives for both legal
  binding names and the digit-leading ASSERT form, including retained unit
  evaluation with signatory `0011ff`. The focused migration suite runs all
  three cases successfully; `timeout 1200 nix develop -c make test-karda`
  exits 0.
- [x] **OX-G02 — consistent `KARD-E1008`.** The shared gate exists in
  `bbe1dc332`, but exact public CLI regressions must still pin the tabular
  diagnostic for `compile --flagship`, `plan`, and `audit-normalize`, in
  addition to `compile`, `eval`, and `cost`.
  `25a625944` pins all three missing source-consuming routes: each exits
  nonzero with exact `KARD-E1008`, the temporary source path and `1:1`, empty
  stdout, and no requested UPLC artifact. Existing `compile`/`eval`/`cost`
  coverage remains intact. The 31-case focused suite and full Karda gate pass.
- [x] **OX-G03 — canonical FC00 source.** The family cell now has an idiomatic
  array source through the public typed route (`39a4f5206`); the empty
  reduction route also has direct positive/negative tests.
- [ ] **OX-G04 — generic canonical expression lowering.** Replace the exact
  FC specializations plus separate family-policy recognizers with typed
  lowering for the declared canonical expression grammar. Preserve exact
  specializations only as optimizations after semantic lowering. This is not
  an ordinary lane fix:
  the accepted K-P2 plan requires a product decision between today's exact-
  specialization scope and the 12–24 week keyed-array programme before large
  implementation. Today `Generic_each`, `Scan`, and `Alignment` fail typed
  checking; lookup has reference semantics but no Array IR; SHA-256/Boolean
  reductions fail IR; and whole-program lowering is tied to FC03 names. If the
  keyed-array scope is approved, start with one non-specialized checked
  Boolean-binding DAG and an independent reference/generic differential; then
  separately compare reference/generic/specialized behavior on existing FC
  programs. Do not claim the whole row closed from that first slice.
  **Product direction (2026-09-01):** the user's governing language-family
  requirement resolves this identity choice in favor of bounded, retained
  generic keyed-array semantics. Karda must remain as ergonomic as its array-
  language ancestor wherever a finite UPLC cost boundary is available. Exact
  FC recognizers may remain optimizations, but they must not be the admission
  path. Wave-6 implementation remains frozen until the current post-L4
  boundary closes. The first implementation slice and its retained ABI/bound
  still require independent review before dispatch.
- [ ] **OX-G05 — apply-at-depth `.`.** Specify, then implement, the reserved
  `.` operation in parsing, typed shape checks, lowering, source maps, and
  opposite-verdict tests. `.` is only a reserved spelling today;
  no AST node, depth/rank semantics, supported-function set, precedence,
  relationship to `'`, bounds, cost rule, or `.z`/`.Q` policy is frozen. Keep
  contiguous `a.b` rejected by default; changing it needs separate breaking
  approval. A reviewed semantic design must precede implementation, and GLM
  must not infer full q semantics.
- [ ] **OX-G06 — bulk array cost path.** Close the recorded KARD-2 library
  exit with retained on-chain array residuals and actual PluC CPU/memory facts;
  host-prepared tables do not qualify. Current public array builders close
  OCaml lists/rows into the artifact, including the row-shaped W15 path; they
  are not runtime-retained arrays. `KARD-2-LIBRARY-EXIT.md` says the bar is met
  while readiness says costed bulk kernels are absent. Reconcile that contract
  and approve the runtime ABI/maximum bound/keyed-array scope first. The
  smallest honest product slice is one live ScriptContext output-Value sum,
  one artifact over multiple array lengths, reference/IR/UPLC agreement, real
  PluC CPU/memory at 0/1/max, and controlled pre-PluC rejection at max+1.
  The 2026-09-01 product direction rejects a host-baked-only closure. Start
  with a retained length bound of eight over arrays decoded from live Plutus
  V3 `ScriptContext` data; reject nine before evaluation. The gate must prove
  reference evaluator = array IR interpreter = retained UPLC on identical
  bytes and must record real `pluc` CPU/memory at 0/1/8. This is the proposed
  first bound, not approval to raise it or change `compile_auto`'s API.
- [ ] **OX-G07 — serializer/CLI follow-ons.** Unify the serializer process
  boundary, truthful live-context eval/cost, package naming/cleanup, and map
  output policy under bounded argv execution. Split this dependency chain:
  shell-free supervised process/cost parsing; locked staged publication with
  reported-failure rollback and two-producer coherence (not crash atomicity);
  logical output/map provenance; additive `eval|cost --fixture`; then a
  separate naming/version/default decision. Existing tooling drops stderr and
  descendants, permits a raised timeout, while Array Core still uses
  `Sys.command`; UPLC/map publication can mix generations; no-output UPLC is
  contaminated by a status stamp; live maps name `source.uplc` rather than the
  real `-o`; legacy eval/cost apply dummy Unit and missing PluC exits zero.
  Compatible process/rollback work may proceed. Stamp stream placement, map-
  byte changes, package/executable/version/default changes require approval.
  The current OCaml spawn and file APIs cannot implement those guarantees:
  [G07S](../language-family/m8/WO-OX-KARDA-G07S-OS-SUBSTRATE.md) first extracts
  the reviewed controller OS primitives and adds contained-process and secure-
  publication facades. The safe lane sequence is then frozen in
  [G07A](../language-family/m8/WO-OX-KARDA-G07A-PROCESS.md) and
  [G07B](../language-family/m8/WO-OX-KARDA-G07B-PUBLICATION.md). The existing
  [K2C](../language-family/m6/WO-KARDA-K2C-LIVE-EVAL-COST-LUNA.md) fixture work
  is explicitly downstream of accepted G07A and G07B, also waits for an
  accepted S-02 canonical-Spending substrate, and remains a separate additive
  slice. Two-producer coherence here means two cooperating producers for the
  same canonical UPLC/map pair; it does not claim single-versus-pair or
  overlapping-pair coherence. The controller G07S substrate landed in
  `01061243` and its cleared-review hardening in `ebcc2d5b`. It provides one
  shared C11 implementation behind `Secure_os`, shell-free contained argv
  execution, and descriptor-pinned publication primitives; D2 and D3 now use
  that same implementation. The hardened focused suites pass 10/10, 12/12,
  and 12/12; D1 passes 58/58, D2 45/45, D3 23/23, the backend and install
  gates pass, and fresh bytecode/native clients plus non-vacuous installed
  object scans expose no private core, test factory, or duplicate legacy C
  symbol. Strict C11 syntax and Clang analysis pass. A cleared security review
  verifies lock-inode validation before mutation, no-follow/nonblocking FIFO
  handling, post-lock identity, typed cleanup-fault propagation, and the
  raw-NUL versus publication-canonical path split. One G07S contract issue
  remains: the implementation supervises the initial process group, while the
  work order and public API exclude only `setsid`. Explicit approval is needed
  to state the exact boundary: a descendant that deliberately calls
  `setpgid`, `setpgrp`, `setsid`, daemonizes, or otherwise leaves the initial
  process group is outside the containment claim. G07A/G07B must not start
  until that wording is accepted and the G07S tip is re-pinned.
- [ ] **OX-G08 — FC00 honesty stamp.** Give the no-decision FC00 route a stamp
  that distinguishes a real purpose-gated residual from policies with
  business decisions; update CLI, receipts, and census evidence together.
  FC00's 0-of-1 meaning is already approved and tested. Keep the shared
  exhaustive backend mode as `Residual`; do not add a fourth constructor.
  Recommended Karda-specific class/spelling is `No_business_decision` and
  `stamp=[RESIDUAL-SC:NO-BUSINESS-DECISION] ok`, derived only from the checked
  zero-threshold plan. The exact public spelling and stream need approval.
  FE classification, controller census/cell evidence, and later enrolled route
  receipts are separate slices; production receipt authority is still empty,
  and this row cannot close until an accepted route receipt is enrolled.
- [x] **OX-G09 — ASCII v1 and no tacit trains.** Explicit Karda v1 scope,
  tested without claiming APL glyph or full q compatibility.
- [x] **OX-G10 — no CardaSQL.** The retired tabular language is a separate
  future project and is outside this review remediation.

## H. CardaLog findings

- [x] **OX-H01 — typed Horn multi-goal syntax and checks.** The normal parser
  already accepts multi-goal rules, the checker enforces variable/mode flow,
  and `lc2_bounded_auth.clog` is a three-goal typed-Horn example with an `Out`
  head. The remaining product limit is generic retained lowering beyond the
  documented bounded specializations; track that under OX-I02.
- [x] **OX-H02 — bounded recursion contract.** Bounded reachability/closure
  already returns distinct `Converged` and `HitBound` outcomes. Generic
  recursive retained typed-Horn lowering remains outside the declared
  no-on-chain-engine architecture.
- [ ] **OX-H03 — aggregate retained lowering.** `Count` and `Sum` already
  parse and type-check, but generic retained lowering is absent. The user
  direction now selects a directly specialized, generic finite checked-Horn
  compiler rather than an exact-template-only refusal. The first honest slice
  is acyclic atomic rules, planner-scheduled positive goals, ground
  lower-stratum NAF, H05 operators, source/derived Set, extensional source Bag,
  and the current exact bounded Count/Sum forms, rooted at one `entry/0` query.
  It refuses positive recursion, compound terms, derived Bag, and arbitrary
  enumeration. Bounds are additive external inputs through
  `compile_finite_structured` and `cardalog compile --finite`; inline source
  bounds and default-route replacement remain separate approval-gated
  follow-ups. The one-argument canonical V3 ABI, real Spending gate, complete
  runtime cardinality preflight, H11 structured ownership, atomic five-output
  publication, and anti-template mutants are mandatory. H03 needs no separate
  approval, but implementation remains frozen until the corrected D123/L4
  boundary. Work order:
  `m8/WO-OX-CARDALOG-BOUNDED-SPECIALIZATION.md`.
- [x] **OX-H04 — output modes.** Checked `Out` modes and their determinism
  rules already have direct typed-Horn coverage. Preserve those tests.
- [ ] **OX-H05 — comparisons.** Add the reviewed comparison family beyond
  `>=`/`<=` as two distinct families: typed atomic unification `=` and ground
  atomic disequality `\=`, plus integer arithmetic comparisons `=:=`, `=\=`,
  `<`, `>`, `=<`, and `>=`. Preserve installed `<=` as a deprecated exact
  compatibility alias. Reject `<>` and other aliases. Unification needs its
  own Syntax, Checked, scheduled-goal, planner-evidence, and reference-evidence
  representation; do not encode it as arithmetic comparison. Existing
  `>=`/`<=` parse/span/check/schedule/runtime/evidence coverage passes 11/11,
  including huge and negative `Z.t`, unground, wrong-type, and forged-evidence
  cases. The installed API expansion is gated by `CL-H05-01` and must land
  before H03 after the Wave 6 freeze lifts. Work order:
  `m8/WO-OX-CARDALOG-COMPARISONS.md`.
- [x] **OX-H06 — no multi-stratum on-chain engine.** This is a deliberate
  totality boundary. Direct specialization of finite checked rule sets, not a
  runtime rule engine, is the declared retained architecture.
- [x] **OX-H07 — bounded-closure cap.** `Relcore.bounded_closure` reports
  distinct `Converged` and `HitBound` outcomes; retained tests distinguish
  both. Do not use the separate raising saturation helper as evidence for
  this claim, and do not describe host-only bounded closure as generic UPLC
  recursion support.
- [x] **OX-H08 — L-C3D property closure.** Start from the two rejected
  attempts' evidence, use a materially different bounded property design,
  and pass independent review. The corrected design must pattern-match exact
  outcomes, require reference = expected = retained for every witness, and
  require independent mutant sensitivity on both paths rather than accepting
  `reference_changed || retained_changed`. It retains alpha/permutation/NAF/
  bound/duplicate/determinism coverage. The current 11-case bounded-auth suite
  passes, but this property and its required fresh independent review do not
  exist yet. The prepared `m6/WO-CARDALOG-LC3D-PROPERTY-CLOSURE-LUNA.md`
  follows the live policy: input tables are not universally capped at eight;
  the derived eligible relation and runtime signers are. Nine total allow
  facts with one denied overlap and eight eligible rows is an admitted
  positive, while more than eight eligible rows rejects with `CLOG-E2615`.
  It also requires separate reference and retained mutant sensitivity with
  explicit mutant expectations; `reference_changed || retained_changed` is
  forbidden. Integrated TDD commits `eb46aa784`/`6f053ef3c` and review-repair
  commits `ce04d4185`/`6750bacf8` close that exact boundary. The two defects
  fail independently at RED. The final oracle requires exact retained Failure,
  explicit reference outcomes, the stable E2615 message and structural
  rule-head span, and the validated plan-owned runtime bound. Focused 15/15,
  CardaLog 570/570, examples 5/5, native identity 4/4, portfolio 27/27,
  `@install`, and installed-client compile pass. Independent GPT-5.6-sol xhigh
  rereview returned APPROVE with no blocking findings. Both review rounds are
  preserved in
  `four-language-post-l4-audit-2026-08-28/CARDALOG-LC3D-CLEARED-REVIEW-2026-08-31.md`.
- [ ] **OX-H09 — CardaLog LSP.** Complete CLOG-6 beyond CLI-only behavior, or
  obtain explicit acceptance of the deferment under OX-D05. The current audit
  confirms there is no CardaLog LSP integration and that readiness already
  records a multi-year frontend-LSP deferment. Rejecting that deferment makes
  the shared OX-D05 LSP seam a prerequisite; this is not a lane-only slice.
- [ ] **OX-H10 — CLOG-7 external sign-off.** Complete every empty external
  review checkbox in `test/cardalog/AUDIT-FREEZE.md` with reproducible
  evidence and an independent reviewer. All eight boxes remain empty. GLM
  cannot self-sign them. Closure first needs a named independent reviewer and
  a frozen evidence protocol for written semantics, each retained path's
  PluC cost/join cardinality, fuzz/adversarial cases, and observational versus
  enforced cost policy. The audit freeze's 114-case count and old surface
  claims are stale and must be recomputed rather than copied; the embedded
  version must be re-derived and may honestly remain `0.0.0`. The static
  layout is now 20 suites and 12 examples. Evidence preparation is frozen in
  `m8/WO-OX-CARDALOG-AUDIT-EVIDENCE.md`, but all eight boxes remain external-
  reviewer work.
- [x] **OX-H11 — prohibited Prolog features.** Cut, assert/retract, call/1,
  cyclic terms, and unbounded DFS are architecturally excluded, but the
  retained repair is not yet safe. Four GPT-5.6-sol xhigh reviews rejected
  the isolated `cabol-cardalog-ox-h11` branch. The fourth review of the full
  `b2c6ec6ca..7575104ad` range confirms the historical recursion and inventory
  miscompiles are fixed, but finds that shipped standalone FC05 cancel no
  longer compiles, comment text can change routing through string reparsing,
  exact large integers can escape as `Z.Overflow`, and the emitted diagnostic
  object violates the approved closed v1 schema. Fallback maps also fabricate
  a line-one generated anchor and accept basename-only provenance. Keep this
  row open until the exact shipped portfolio is green, route choice uses only
  structured errors, every source integer conversion is checked and located,
  machine output conforms exactly to `Family_diagnostic_v1`, and successful
  artifacts carry real semantic Source Map v3 output with exact provenance.
  Every public failure must have empty success output and no artifacts, and a
  fresh cleared review must approve the result.
  The exact counterexamples and repair invariant are frozen in
  `m8/WO-OX-CARDALOG-PROLOG-NONGOALS.md`; all review verdicts are preserved in
  `ox-h11-cardalog-prolog-nongoals-review-2026-08-29.md`.
  **Status 2026-08-30:** a fifth review rejected `c9cacc625` because its map
  describes discarded `Span_final_complete` text, not the emitted `Uplc_pp`
  document. The corrective test-only RED `ca164e458` exposes that mismatch,
  and controller `5c02e676` repairs the shared writer ordering. Cursor stopped
  and reverted an invalid draft that changed the fixture text and pinned
  unrelated predicate names to discovered builtin tokens. The branch is clean
  at merge `89ad3dde8`. Three RED source-span expectations are themselves
  factually wrong because OCaml line continuation removes their apparent
  indentation; their approval-gated correction is recorded under OX-I05.
  A sixth review of the next uncommitted repair rejected the branch again:
  FC05 cancel and signer-count now compile their UPLC and maps coherently in
  one backend call, but every other accepted route can still pass through
  `ensure_residual_source_map`, which discards the generated UPLC and attaches
  its mappings to different published bytes. The exact retained custodian
  route has 242 out-of-bounds generated coordinates. The new head mappings
  also use whole atom spans instead of exact predicate-identifier spans.
  Controller RED `e8ef9b5e` preserves the custodian mismatch. Keep the row
  open until post-hoc map replacement and retitling are removed, every
  admitted route compiles lowering-owned UPLC plus map once (or refuses), all
  accepted routes have coordinate/provenance/semantic-site coverage, the
  factual coordinate corrections are approved, and a seventh cleared review
  approves the exact clean branch.
  **Closed 2026-09-01:** semantic repair `bc48a2d56`, fixed-suite census
  `975aae9ce`, preserved cleared review `e488d7534`, and reviewed public-profile
  integration `f8a1efd81` are all ancestors of controller `e86d609fb`.
  `CARDALOG-H11-CLEARED-REVIEW-2026-08-31.md` records the independent approval.
  A fresh controller audit ran `make test-cardalog` (667/667 plus five
  examples), portfolio (27/27), native identity (4/4), route runner (12/12),
  and the installed public compile profile successfully. The retained H11
  tests enforce exact public failure with empty stdout/no artifacts, coherent
  successful UPLC and Source Map v3 output, strict diagnostics, and installed
  API preservation. No further H11 code change is required.
- [ ] **OX-H12 — canonical V3 Value/ABI repair.** Correct the exported
  `Cabol_cardalog.Relcore` outputs-sum functions before the corrected D123
  retry. Add optional `?max_outputs` to both exported paths, but produce no
  artifact when it is omitted or negative. Enforce exact ScriptContext/TxInfo/
  TxOut shapes, the real Spending purpose, and a full-list bound preflight
  before any sufficient-prefix success. Decode only canonical nested
  `Map CurrencySymbol (Map TokenName Integer)` Value. Empty symbol/name is ADA;
  matching duplicates and duplicate outputs keep Bag/list sum semantics.
  Refuse the former teaching `Constr` shape and every malformed inspected
  branch while skipping malformed data under unrelated currency/token keys.
  The test matrix includes `N`/`N+1`, sufficient-prefix plus over-bound tail,
  and all five non-Spending mutants. This is pre-D123 canonical/ABI repair,
  not Wave 6 expansion. `CL-H12-01` approval is required for the exported
  behavior correction. Work order:
  `m8/WO-OX-CARDALOG-REAL-VALUE-WALK.md`.

  The required CardaLog GLM lane attempt on 2026-08-23 produced no commit:
  the provider reported limit error 1310 until 2026-08-26 16:38:30. The
  unchanged lane passes `timeout 1200 make test-cardalog`; this row remains
  open.

## I. Cross-cutting risks and completion audit

- [ ] **OX-I01 — surface-generation compatibility tax.** D-P, D-A, D-C, and
  D-K are approved. Finish the four source/CLI retirements, remove only code
  made unreachable by those decisions, archive historical examples outside
  public routes, and separately review installed API removals. PasCard fallback
  and AdaBasic dead exports/`program` remain active work.
- [ ] **OX-I02 — fixture-bound perception gap.** General lowering must cover
  every syntax/typed-IR capability the public docs call supported. The H03
  direction now requires a first generic finite checked-Horn retained slice:
  arbitrary admitted names and rule shapes must lower through the checked
  planner, while unsupported recursion, compound terms, derived Bag, and
  enumeration fail with stable located diagnostics. Exact recognizers remain
  labeled specializations, but they cannot define the admitted generic
  language. The first H03 route is additive and explicit; it does not replace
  the enrolled or bounded-auth route. Treat
  FL-W-1-12 through FL-W-1-15 and FL-W6-01/06/08/09/11 as part of this row:
  singular routes, source-derived semantics, enforced bounds/purpose,
  canonical V3, shared binding/schema and cryptographic-intrinsic laws,
  structured diagnostics, and an executable D/P/C/H/L/E/T capability ledger
  are all required.
- [ ] **OX-I03 — all suite failures.** The final supported test matrix has no
  unexplained or accepted-red product test. Expected-red self-tests must be
  wrappers that prove the underlying detector, not listed as product
  failures. The corrected fresh-compile V3 corpus passes all 686 PluC cases at
  both O1 and O3, with identical verdicts, and the bounded O3 wrapper passes
  its exact 52-case scope. The former PasCard blocker is closed: project-root
  discovery works from Dune build directories, the committed Menhir conflict
  set is regenerated separately, P3 requires valid non-empty source maps, and
  public V2 FC03 uses the V2 bridge. `timeout 1200 nix develop -c make
  test-pascard` passes all ten PasCard suite groups (`0d2826cc9`…`dd222fce6`).
  This cross-cutting row remains open until the complete supported repository,
  four-lane, family, equivalence, and Blaster matrix in OX-I04 runs clean.
- [ ] **OX-I04 — final requirement audit.** Re-read the source review and this
  checklist against live HEAD. For every row record the exact command, exit,
  artifact/review evidence, and commit. Run `git diff --check`, the full
  bounded `make test`, all four lane gates, equivalence, L4 completeness,
  Blaster integrity, and clean-tree/remote-fetch audits before declaring no
  items left. Preserve and classify `_build_final/`, `_build_iso/`,
  `_build_iso2/`, and `_build_iso3/`; do not delete them to manufacture a
  clean-tree claim.

- [x] **OX-I05 — Source Map v3 must describe the exact emitted UPLC.** The
  fifth CardaLog H11 review proved that one route generated mappings for
  `Span_final_complete` text, discarded that text, and attached the map to a
  different `Uplc_pp` document. Controller RED `d59b6505` exposed a separate
  shared writer-order defect; GREEN `5c02e676` now emits each line's segments
  left-to-right. Controller RED `cfdbf60c` and GREEN `013bb15a` add the
  installed `Source_map_v3_reader.validate_generated_text` boundary with
  stable missing-line/column codes `SMAP-E020/E021`; focused 40/40, full
  backend, and `dune build @install` pass. The backend compile boundary itself
  now calls that validator for exact `uplc_text` (`521846a4`). This is
  necessary but not complete.
  CardaLog H11 still needs lowering-owned semantic mappings for the exact text
  it publishes. The cross-language gate after the writer repair has only
  source-map assertion fallout: PasCard one size pin and AdaBasic two
  size/golden pins. A fresh direct Karda run reports nine `SMAP-E016 original
  line became negative` failures; reconcile this current result with the
  earlier five prefix/golden failures before rebaselining. CardaLog passes its
  main suite. Controller gate `audit-golden-sourcemap-candidates` at
  `727beb74a` now performs strict-JSON/VLQ validation and proves that all 43
  pretty candidates change only `mappings`, retain all 48,825 original
  source/name provenance records, keep exact pretty UPLC bytes, and use
  monotone in-bounds generated coordinates. The old maps contain 5,642
  non-monotone generated lines. Its built-in mutants reject non-mapping-field,
  provenance, and generated-order drift. This justifies a source-map-only
  rebaseline after approval; it does not itself grant that approval. Replace
  raw VLQ-prefix assertions with decoded
  invariants, and deliberately rebaseline only changed map bytes and derived
  sizes. Then require the shared emitted-text validator on every published
  frontend map route and run all language, family, example-map, golden-map,
  and install gates. A changed golden is not evidence by itself.

  **Closure (`b31924916`, 2026-09-01):** coherent RED/GREEN commits preserve
  both physical sides of every preprocessed byte boundary. Lexer starts are
  right-biased and ends are left-biased, so COPY, REPLACE, SUPPRESS,
  zero-length, collision, multibyte, and EOF spans map to the exact physical
  source. All 608 CABOL inputs retain byte-identical preprocessed text; no
  UPLC, Flat, or CBOR bytes changed. The approved 43-map rebaseline retains
  all 48,825 source/name provenance records and repairs 5,642 non-monotone
  generated lines. Focused 6/6, checker mutants, golden 86/86, 93 examples
  and 83 tracked map pairs, backend, all four frontend gates, `@install`,
  clean archive, and `git diff --check` pass. A fresh GPT-5.6-sol xhigh review
  found no HIGH or MEDIUM issue and returned **APPROVE**; see
  `four-language-post-l4-audit-2026-08-28/SOURCE-MAP-ORIGIN-FINAL-CLEARED-APPROVE-2026-09-01.md`.

## Decisions that require the user

These rows cannot be implemented by assumption. The code and compatibility
packets can be prepared first.

- [ ] Remote URL and explicit permission to push the required refs (OX-C01).
- [x] R5 comparison contract. **Approved 2026-08-27 (D-R5).** Compare two
  complete same-route runs, require exactly one accepted R4 fact per retained
  R3 vector, compare all facts except the across-run generation, return opaque
  `Reproducible.t`, and keep publication/cross-language equality out of R5
  (OX-A07). Substrate: `Reproducibility_r5` in `cabol_family_evidence`.
- [x] Family invalid-diagnostic observation protocol. **Approved 2026-08-27
  (D-DIAG).** Machine-output mode: invalid-route stdout empty; stderr exactly
  one bounded `cabol.family.diagnostic/v1` JSON record plus LF, closed schema
  for code and full start/end span. Substrate: `Family_diagnostic_v1`; FE
  route binding and D3 comparison remain open (OX-A07).
- [x] Live-chain corpus authority: two named preprod Conway transactions and
  provide or authorize capture of its raw transaction, resolved input and
  reference UTxOs, slot/time, protocol parameters, and official-ledger
  derivation trace are preserved in
  `lode/critical-review/ox-d04-live-chain-conformance-2026-09-02/` (OX-D04).
- [x] AdaBasic dead teaching-library removal is approved by D-A in
  `SURFACE-RETIREMENT-POLICY.md` (2026-08-27). Re-home live semantic coverage,
  then remove the dead installed modules and exports (OX-B07/OX-F03).
- [x] PasCard v2-only product routing is approved by D-P in
  `SURFACE-RETIREMENT-POLICY.md` (2026-08-27). Finish removing silent v1,
  Wirth, residual-line, and RD fallback product paths; review installed OCaml
  API removals separately where necessary (OX-E03/OX-E09).
- [x] AdaBasic canonical-only routing and mandatory `END IF` are approved by
  D-A in `SURFACE-RETIREMENT-POLICY.md` (2026-08-27). Finish the contract
  namespace, remove `program`, and reject inline unterminated IF forms
  (OX-F04/OX-F05).
- [x] Blaster installed API narrowing to a small explicit `.mli` is approved
  as `OX-B03-API` on 2026-09-01. Implementation and review remain tracked by
  the open OX-B03 finding.
- [ ] Blaster proof qualification: approve a trust review of the green
  `BLASTER_LAKE_PREP_CEK=1` path for use as the bounded product gate, or
  require another semantic-preserving fix for the default CTF-01 `Prepared`
  stall (OX-B03). Approval follows, not replaces, the upstream differential,
  killed mutant, and exact 24-case bounded matrix.
- [ ] Located CPS compatibility: approve the additive installed
  `Cps_ast.TLocated` constructor and the resulting source update for external
  exhaustive matches. Keep `Cps_builder.span` and
  `Backend_input.source_map_locs` types unchanged; explicit frontend tables
  win per name; derived entries fill only missing names; only filenames that
  match an input source qualify; synthetic spans never qualify; empty and
  disabled map states stay unchanged. Review every published map-byte change
  before refreshing artifacts (OX-B05).
- [ ] Correct the CardaLog H11 RED's verified fixture-coordinate error and
  rebaseline source-map-only evidence after semantic validation (OX-I05).
  The OCaml `\n\` continuation removes the apparent indentation, so the actual
  predicate identifier spans are `7:1–11`, `9:1–7`, and `10:1–13`, not the
  committed `7:4–14`, `9:4–10`, and `10:4–16`. Preserve the fixture bytes; do
  not insert indentation to satisfy the old assertion. Approval also covers
  updating exact map-byte/size goldens caused solely by the corrected
  left-to-right writer, after decoded source/text invariants pass.
- [x] Midnight API migration was avoided through the documented non-breaking
  alternative: exact complete interfaces now preserve all 15 formerly
  inferred surfaces, and no installed alias was removed (OX-B01,
  `a0b61932`).
- [ ] Fail closed on the seven verified ill-typed core CABOL warning paths
  while retaining intentional compatibility warnings (OX-D03).
- [ ] CardaLog H03 direction is resolved: build the additive external-bounds
  generic finite checked-Horn slice in the revised work order, not an
  exact-template-only boundary. No separate H03 approval is pending. Wave 6
  implementation remains frozen (OX-H03/OX-I02).
- [x] `CL-H05-01` approved on 2026-09-01: typed atomic `=`/`\=` plus
  arithmetic `=:=`/`=\=`/`<`/`>`/`=<`/`>=`, with exact deprecated `<=`
  compatibility and no `<>` alias (OX-H05). Implementation remains frozen
  until the corrected D123/L4 boundary.
- [x] `CL-H12-01` approved on 2026-09-01: canonical nested-Map Value, exact V3
  shapes, Spending, and explicit `max_outputs`; intentionally remove
  teaching-Value acceptance and unbounded artifact production. Land before
  corrected D123 (OX-H12).
- [x] Karda product identity (`OX-G04G06-IDENTITY`): the user's 2026-09-01
  language-family direction selects the bounded retained keyed-array
  programme. Exact specialization remains an optimization, not the admitted
  language. Implementation stays frozen until the post-L4 boundary closes.
- [ ] Freeze the first Karda generic retained ABI and bound (`OX-G06-ABI`).
  Current proposal: live Plutus V3 `ScriptContext` arrays, maximum length
  eight, pre-PluC rejection at nine, and reference/IR/UPLC plus real 0/1/8
  cost evidence. This is separate from the resolved product identity.
- [ ] Freeze Karda apply-at-depth syntax, precedence, rank/depth semantics,
  supported functions, bounds/costs, relationship to `'`, `.z`/`.Q`, and
  contiguous `a.b` compatibility before implementation (OX-G05).
- [ ] Approve Karda's exact no-business-decision public stamp and stream.
  Recommendation: keep backend mode `Residual` and add the Karda-specific
  `stamp=[RESIDUAL-SC:NO-BUSINESS-DECISION] ok` (OX-G08).
- [ ] Freeze Karda CLI/artifact compatibility choices: status stream
  placement; actual-`-o` source-map provenance and its map-byte change; and
  package/executable/version/default policy. Process containment, reported-
  failure rollback, and additive `--fixture` routes do not need this approval
  (OX-G07).
- [ ] Confirm the exact G07 contained-process threat boundary: ordinary
  descendants stay in and are supervised through the initial private process
  group; deliberate `setpgid`, `setpgrp`, `setsid`, daemonization, or any
  equivalent escape from that process group is outside the containment claim.
  Cross-platform whole-session containment is not claimed (OX-G07).
- [ ] For frontend LSPs, choose: (1) a conservative four-binary document-local
  beachhead, (2) FE-owned located route-aware semantic APIs and full parity,
  or (3) the documented multi-year deferment. Recommendation for an
  unqualified closure: option 2 (OX-D05/OX-H09).
- [ ] Name an independent PasCard reviewer outside the author workstream after
  its final correctness/property slices (OX-E08).
- [ ] Name an independent CardaLog reviewer and approve the external evidence
  protocol before CLOG-7 sign-off (OX-H10).
- [ ] Any explicit acceptance that a report-listed missing capability remains
  outside the final product boundary instead of being implemented.
