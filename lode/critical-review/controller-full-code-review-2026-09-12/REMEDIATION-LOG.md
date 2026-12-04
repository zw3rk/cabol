# Remediation log — 2026-09-12 defect campaign

Append-only campaign log per `lode/GOAL-DEFECT-REMEDIATION-2026-09-12.md` §5.
One entry per phase; per item: ID → commit hash → test names → gate result.
The checklist file remains the single source of truth for item state.

## Phase 0 — Preflight (2026-09-13)

Discovery at campaign start: the P0 fixes, the H1–H4 CPS fixes, and the
H6/H9/H10/H14 gate wiring were **already landed** on
`integration/four-language-completion-20260908` immediately before the
checklist was committed (same review day, pre-campaign session). This log
records them as *verified-and-ticked*, not as new work.

Baseline:

- HEAD: `e57b844b4` (docs: GOAL defect-remediation campaign).
- Build: `nix develop -c dune build -j1` — result recorded below.
- Worker worktrees created fresh from HEAD: `cabol-{pascard,adabasic,karda,cardalog}-defects`,
  branches `family/{pascard,adabasic,karda,cardalog}-defects`.

Pre-campaign landings (verified by source inspection + committed tests):

| IDs | Commit | Tests landed with the fix |
|-----|--------|---------------------------|
| C1 | `48b420577` fix(preprocessor): COPY expansion failures fail closed | `test/test_preprocess_copy_fail.ml` (typed exception + CLI nonzero + circular COPY + real copybook expands), dune `(test)` stanza |
| C2, H1–H4 | `f9b7816ce` fix(cps): REDEFINES binder/offset, SET-88, CALL bytes, PERFORM mutations | `test/test_cps_review_c2_h4.ml` (free-var validator, base-offset map, VString absence, VByteString compare, PERFORM EVALUATE/SET-88 threading + CLI + eval), dune `(test)` stanza |
| C3 | `2070c9994` fix(uplc): fold divideInteger with floor division | `test/backend/test_divide_floor_fold.ml` ((-7)/2 → -4 at O0/O2/O3, 6/2 → 3, 7/(-2) → -4), dune `(test)` stanza |
| H14, H6, H9, H10 | `4da9135cc` fix(gates): unbreak warning-50 build; wire golden UPLC and family_driver | `scripts/check_golden_uplc.sh` + `make test-golden-uplc` (in `make test` + CI), family_driver `(test)` stanzas, CI census/parity/identity blocking steps, refreshed 96 goldens |

Known deviation to retrofit: the `+`/`−` tests above exist and are gated, but
the R tests do not yet carry the mandated `reg_<ID>_*` file names. Retrofit
planned as the first campaign commit; checklist ticks for C1–C3/H1–H4 wait for
it.

Baseline build result: **green** — `nix develop -c dune build -j1` exit 0
(2026-09-13, incremental on existing `_build`; no warnings-as-errors hits).

## Campaign start commit

- `5f38e188a` test(reg): per-ID reg_<ID>_* canaries for C1-C3 and H1-H4
  (test-law retrofit; all seven reg tests run green sequentially, none
  skipped; every assertion from the dissolved combined files preserved).
- Checklist ticks for H14, C1, C2, C3, H1, H2, H3, H4, H6, H9, H10, H12
  recorded with their pre-campaign fix hashes and test names.

## Phase 2 — HIGH wave (2026-09-13, in progress)

- **H5** (controller): all seven previously-unreachable UPLC builtins now
  have a CALL surface — decision: EXPOSE, not carve-out (the expose-every-
  builtin rule; no new surface syntax needed since the CALL dispatch table
  is the canonical extension point).
  - `PAppendString/PEqualsString/PEncodeUtf8/PDecodeUtf8/PChooseData/
    PChooseUnit/PMkNilPairData` in the CPS AST + printer + codegen
    (chooseData lowers to the builtin with each eager branch wrapped in a
    trivial lambda; UPLC chooseData applies the selected branch to unit).
  - CALL rows: `append-string`, `equals-string`, `encode-utf8`,
    `decode-utf8`, `choose-data` (data + 6 eager branches), `choose-unit`
    (compiler supplies the unit), `mk-nil-pair-data` (nullary).
  - **Evaluator bugs surfaced by exposure (dormant until now):**
    `eval_reference.ml` had chooseUnit at arity 3 (Plutus: 2), chooseData
    at arity 6 with NO string branch (Plutus: 7 — constr/map/list/int/
    bytestring/string), and neither applied the selected branch thunk to
    unit. Fixed to Plutus semantics. NOTE: this backend's Data model has
    no String variant, so the string branch cannot be selected by any
    scrutinee today; accepted at arity for spec conformance. Also noted
    (latent, no in-tree producer, NOT fixed here): `chooseList` returns
    the selected branch unapplied.
  - Tests: `test/reg_H5_seven_builtins_exposed.ml` — 16 cases (structural
    exposure pins at O0 — at O>=1 the optimizer legitimately DCEs unused
    CALL results; chooseUnit value-passthrough REJECT-guarded semantic
    eval; 7 wrong-usage refusals naming the op; all-seven repro).
- **H7** (controller): `check_operand` now threads the enclosing node's
  real location; dummy-loc operand references are gone. Capability stays
  advertised (README table refresh is L23, Phase 7).
  - Tests: `test/reg_H7_lsp_references_real_locs.ml` (real lines, spread
    across statements, no dummy locs).
- **H8** (controller): `analyze_document` catches per stage, accumulates,
  and converts unexpected exceptions into `cabol-internal` diagnostics;
  nothing can erase earlier stages' output.
  - Tests: `test/reg_H8_diagnostics_never_wiped.ml` (multi-stage
    accumulation, CPS refusal keeps its source, parse failures never
    wiped, clean stays clean). Caveat recorded in the file header: the
    unhandled-exception arm cannot be triggered end-to-end without
    injecting a production bug — reachable user mistakes are all typed
    errors today.
- **Runtest note:** the first full `@runtest --force` after these edits
  overlapped in-flight file edits and is INCONCLUSIVE per campaign
  scheduling rules; clean rerun follows the karda fingerprint attribution
  below.
- **Open attribution:** `karda-public-compile-profile` canonical FC01
  fingerprint pin (94e5e4e2…) mismatched in that run. Cause isolation in
  progress: same gate re-run at the pristine campaign base in the karda
  defects worktree.

### Baseline `@runtest --force` (clean, 2026-09-13)

Result: one root failure — `karda-public-compile-profile:15` canonical FC01
fingerprint pin (94e5e4e2… vs actual 48667f98…) — plus the L4 gate cascade
(expected 0 got 1). ATTRIBUTED PRE-CAMPAIGN: the identical mismatch
reproduces at the pristine base `e57b844b4` with zero campaign changes
(controller re-run in the karda defects worktree). Re-pin assigned to the
KAR worker as PRE-CAMPAIGN-DRIFT in WO-KAR. Everything else green.

## Phase 3/7 progress (2026-09-13, later)

### ABA lane — MERGED
- Worker: 18 commits over 25579727c, lane suite fully green (65 test
  blocks + examples gate). Controller merge review: 0 ACL violations,
  0 attribution trailers, assertions strengthened (MENV precise codes
  replace the ABAS-CHECK envelope pins; RT-A1 Not_adabasic verdict).
- Merged into the controller branch (merge commit + follow-up
  5f179119d adding the Not_adabasic arm to the family portfolio census —
  substrate/lane coupling resolved controller-side).
- PRE-CAMPAIGN-DRIFT addendum: three stale lane pins (a4g-fc03/fc05
  help text, typed-immutable-const line pin) — verified to reproduce at
  pristine base e57b844b4, NOT campaign-caused; worker reconciled the
  help pins onto the GEN-9 honesty contract (accepted) and re-pinned
  the line pin with a Source_map_v3_reader probe as evidence.

### Controller substrate batch 3 (partial)
- M12 `0ab6dd005`: stale test/sourcemaps orphan + dead
  add_linkage_section.sh removed.
- L1/L4 `dd427af0d`: dead syntax_helper functions + stub ast_printer
  removed; error_report.get_error_help verified LIVE (test consumer).
- L15 `71a78627d`: dead Position_tracker runtime removed; types kept.
- L18/L19/L20 `2ba9add8f`: no-op branch, mangled comment, sanitize_name
  comment honesty.
- L2: verified STALE ANCHORS — the flagged debug/color code does not
  exist in current cps_pp.ml (166 lines); tick will note n/a.

### Family gate status after ABA merge
- test-family-native-identity: green (0 failures).
- test-language-sample-parity-audit: FAILS at base too (cardalog FC01
  exact_source drift) → assigned to CAR worker as PRE-CAMPAIGN-DRIFT.

### Controller substrate batch 3 (continued, 2026-09-13)

- M18 `ce2a816e4`: deleted the unconsulted capability plumbing (stored
  client_capabilities + set_client_capabilities + client_supports) and
  slimmed Lsp_protocol to its only live export (~300 lines of dead
  capability factories, symbol-kind maps, response builders removed from
  ml+mli). Behavior-neutral.
- M17/M19 `bd6175b41`; M47 `e13b58fdf`; M15/M16 `6dc4c4437` (above).
- M61 PLAN: flagship_envelope forks live in the PAS and KAR worker ACLs.
  After both lanes merge, the controller lands a shared parameterised
  module in cabol.common and each lane consumes it (one follow-up commit
  per lane). Deferred until lanes merge to avoid rebase churn.

### CAR lane — worker complete, follow-ups dispatched
17 commits over 25579727c; all WO items done with +/−/R trios; lane
suite green except 13 failures across 4 suites — controller re-verified
the two representatives (fc03 mapped_site_count, FC06 dispatch E2772)
at pristine base e57b844b4: PRE-CAMPAIGN. Two authorized addenda
dispatched: (1) fix is_claim_like to admit the validity-comparison
claim rule its own diagnostic promises (validation-positive), (2)
authorized re-pin of fc03 mapped_site_count 81→84. CAR's mechanical
karda port.karda exact_source re-pin provisionally accepted; will be
cross-checked against the KAR lane's drift item at merge.

### CAR lane — MERGED
20 commits over 25579727c; make test-cardalog EXIT 0 (6/6 examples).
The single out-of-ACL write (test/family/language_sample_parity.json)
was controller-directed re-pinning; its karda port.karda row is
provisional pending the KAR merge cross-check. ADDENDUM resolution
accepted: the FC06 E2772 fix is a Family_ports priority reorder
(Fc06_dispatch_family claims its marked programs before the generic
FC05 discovery; fail-closed when markers absent) — the worker proved
the literal is_claim_like widening would mis-route fc06_refund into a
validator that refuses it. fc03 map pin 81/77 → 84/79 re-pinned
(base-reproduced drift). Drive-by: ox-h11/ox-h12 installed-API
baselines updated enumerating their campaign items (L51/L46/L47/L53/
L48/M45), plus two more base-reproduced stale mli digests.

### Parity audit status after CAR merge
Cardalog checks pass; audit now stops at the PasCard stderr inventory
(pascard-human-source compile-1.stderr BE-UPLC-STRUCT-W drift).
Dispatched to the PAS lane with an M11-attribution test: the PAS base
predates the controller's M11, so the worker can distinguish pre-campaign
drift (re-pin with rationale) from M11-caused warnings (controller
fixes).

### KAR lane — MERGED
20 commits over e57b844b4; 66/66 lane test executables green. Merge
review clean (ACL, trailers, subjects). PRE-CAMPAIGN-DRIFT fingerprint
re-pin landed as 7d2d8fff2 with the controller's base-reproduction as
rationale. M36's new E2219, M37's typed KARD-E2019, M38-M40 contained
runner + cause propagation, RT-K1/LD-K4 source-literal fixtures with
exit-3 fidelity refusals, RT-K2 documented-loudly deviation (GEN-8 pins
exit-0 for the K22 shape — accepted). Cross-checks: CAR's provisional
karda port.karda parity pin VERIFIED correct against the live file
(218 bytes / 4eb26ee8...); karda parity rows pass; the audit's only
remaining failure is the PasCard stderr inventory (PAS follow-up
running, with the M11-attribution test).
L39: controller approved the test-support seam (karda_test_support,
PAS M27 precedent); worker follow-up in flight.
M32 controller half applied: LANGUAGE-READINESS.md AdaBasic row
(b0d9e5abc).
L5 `75fa80580`: early-'*' comment-cliff rule surfaced in parse
suggestions (suggestions_for_line extracted for testability; reg_L5).

### All four lanes merged (2026-09-13, later)

- PAS follow-up merge: 9bb88a1ce fixes the malformed case-arm fail-open
  (GEN-1's try_general_case_fragment rescue no longer rescues FC05-gated
  skeletons; located PASC-P5-E019 at the case keyword; existing
  test_malformed_source_located_diagnostic green + new
  reg_fail_closed_malformed_case_arm) and 35584f278 re-pins the
  pascard-human-source stderr inventory (worker proved the stale side:
  drift numbers identical in both trees, unused-binding warning present
  at its base — NOT M11-caused). PC-03 verified digest-neutral and green.
- KAR L39 merge: 712fd1707 (test-support seam deviation accepted —
  dune forbids installed→non-installed deps; PAS -I precedent used).
- Family inventories re-pinned controller-side `233e4386c` after the
  four-way merge: coverage manifest +L45 source row (sids renumbered,
  implementation refs remapped), 4 compose-era pascard fixture digests,
  karda-human-source stderr 52/57→57/64 + artifact record (base
  byte-identical — pre-campaign), regenerated parity Markdown.
  coverage-audit, parity-audit, native-identity all green.

### Phase 4 complete; Phase 7 nearly complete (2026-09-13, late)

Phase 4 validation verdicts: CAR 19/19 VALID; ABA 17/17 VALID;
PAS ALL VALID; KAR PASS-with-repairs (all applied, fafdc9b31);
substrate 40/44 VALID with four bookkeeping repairs applied
(4510ff1b9: L60 re-landed, M11 re-annotated as verified-already-correct
at the cps anchor + reg pin, M49/M22 ticked with rationales, H12/M53
attribution corrections). No semantic gate weakened anywhere.

Phase 7 landings this stretch: M48/M53 e7c9cfd4d, M49 5b0c0ab0d,
M20 824fa01c1, M21 500f6d8ee, M23 801680bc4 (partial derivation, seam
documented), M22 acb523dea, L13 b01cd99ab, L8 96d7aeaf7, L12/L14
cd517bfcb, L5 75fa80580, L22 c325a0e18, L54/L55 b321ff7cd, L11
004e5957f, L61 labels 7461be44c. M3 deferral recorded in GAPS
(938628983). L26 GAPS note added (7431e2250).

In flight: M51/M52 midnight test-lib agent (uncommitted edits in
src/midnight + test/test_midnight.ml in the shared tree). Queued after
it: M59 (typed-error sweep of the 66 asserts), M61 (flagship_envelope
substrate module + two lane swaps), L56/L57 (tracked with the M51/M52
test-lib work). Then Phase 5 verification and Phase 6 regression audit.

### Phase 5 — VERIFICATION COMPLETE (2026-09-13)

`verify_rerun.py` (committed) re-executed every invocation recorded in
the language-idiomaticity review's verification logs against the fixed
tree: **91 invocations — 84 exact matches, 7 campaign-predicted deltas,
0 unexplained.**

Predicted deltas, each mapping to a landed checklist item:
- A6 → M30 (eval legacy refusal exits 1)
- A16 → RT-A1 (not-AdaBasic verdict)
- C13/C14 → RT-D1 (narrowing-route refusal)
- K19/K20 → RT-K1/LD-K4 (exit-3 fidelity refusals)
- K16 → pre-campaign Constr-case hardening ce4ee1efb (E2015→E2511)

Method notes: CLIs resolved from the local dune install; comparison is
exit-code equality plus recorded-line presence with excerpt-truncation
tolerance (the archived logs are curated excerpts, not full captures);
devshell banner lines filtered. Full report:
PHASE5-VERIFICATION-REPORT.txt. Phase 6 regression auditor dispatched.

### M61 — parameterised flagship envelope (2026-09-13)

Deep diff of `src/pascard/flagship_envelope.ml` (533L) vs
`src/karda/flagship_envelope.ml` (618L) after both lanes merged. The
review's ~1001/1151 diff-line estimate is mostly *vocabulary and pinned
codecs*, not copy-paste logic: since DEBT-SURF1 the pluc envelope core
(subprocess/timeout/argv/cost-line/size metrics) already lives in
`Cabol_backend.Pluc_process`, and both files say so in their headers.
Per-item classification:

- **Shared → landed in the new `Cabol_backend.Flagship_envelope_core`**
  (cabol.backend — the substrate both lanes depend on; cabol.common
  cannot host it because the core needs `Source_map_v3_reader` and
  `Pluc_process.size`): canonical `size`/`exunits` vocabulary, ceiling
  verdict arithmetic (`check_ceiling`, `check_optional_ceiling`), and the
  canonical strict Source Map v3 metrics decoder
  (`validate_source_map`, `mapped_source_map_names`) over
  `Source_map_v3_reader`.  PasCard delegates source-map validation and
  ceiling checks to the core; Karda aliases `artifact_size = Core.size`
  and `exunits = Core.exunits` and delegates ceiling arithmetic.
  Both lanes' `flagship_envelope.mli` files are **byte-identical to
  before** (Karda's is MD5-pinned by
  `test/karda/installed_api_baseline.json`
  `33c08aca22dab894c8bf8e55bd4f772e`), so no re-pin was needed.
- **Parameterised lane-side values (unchanged by design):** flagship
  spellings (`Fc01`/`FC01`), ceiling tables, fixture tables, report
  record shapes, JSON/text codecs (different pinned output schemas),
  orchestration (PasCard compiles canonical sources; Karda consumes
  artifacts), and per-FE pluc transports (PasCard `Flagship_process`
  separate-stream vs Karda merged-stream cost capture — both already
  share argv/cost parsing through `Pluc_process`).
- **Semantic divergences found — NOT silently resolved:** Karda's
  hand-rolled Source Map v3 metrics decoder vs the canonical
  `Source_map_v3_reader`: (1) Karda tolerates empty mapping segments
  (`"AAAA,;A"` must decode `Present` with 2 segments — pinned by
  `test/karda/test_flagship_envelope.ml`
  `source map decoder rejects malformed maps`); the reader rejects them
  (SMAP-E010).  (2) Karda requires the `file` field; the reader does
  not (the repo writer always emits `file`).  (3) Diagnostic vocabulary
  is pinned per-lane (Karda needles "unterminated VLQ" / "invalid field
  arity"; reader says "VLQ continuation is unterminated" / "mapping
  segment has N fields; expected 1, 4, or 5").  Unifying means picking a
  side on pinned accept/reject behavior — left to a supervisor decision
  (either the reader grows an explicit lenient policy or Karda adopts
  strict validation with a re-pinned test; until then the decoder stays
  Karda-side with a pointer comment).
- **Smoke fork karda/cardalog (same M61 row):** `src/karda/smoke.ml`
  documents itself as an accepted near-copy (L41 sync note; identity
  constants per language).  Cardalog is outside this task's edit scope
  (PAS/KAR only).  One behavioral delta to verify with the CAR lane:
  Karda strips CPS locations from the smoke program
  (`Cps_ast.strip_locations`), CardaLog does not.

Gates: both `test_flagship_envelope` suites, karda API-drift test
(`test_fl_w2_installed_client`), and
`make test-language-sample-parity-audit` — results recorded in the
commit message.

### Phase 6 — REGRESSION AUDIT COMPLETE (2026-09-13)

Coverage: **128 ticked IDs — nominal coverage 128/128**. 68 IDs carry a
named reg_<ID> test wired into a dune/Makefile/CI gate (confirmed for
each); 60 carry explicit n/a/known/build-level dispositions recorded in
their ticks. Spot-checks (scratch worktrees at 6948ac7c5, never pushed):
C3, H2, H3, M19, M1 all **failed-as-expected** with the fix reverted and
pass restored.

Audit findings, all addressed:
1. **L13 CRITICAL (live red gate)** — b01cd99ab (compile-time unknown-
   CALL refusal) invalidated the pre-existing test_call_unknown_function
   pin of the OLD runtime-TError behavior. Fixed controller-side: the
   test now asserts the typed located InvalidCallUsage raise (a
   documented semantic-consequence pin update, the same pattern the
   RT-P1 follow-up used), pending rebuild behind the concurrent agents'
   dune lock. A dedicated reg_L13 canary is the same assert_raises case.
2. L7 contingent tick — noted; closes when the in-flight M59 agent lands.
3. L5 bookkeeping — disposition row added to the checklist (it was
   remediated with a wired reg test; only the tick was missing).
4. Weak/unnamed carriers (L52/L54/L55/M15/M47/M36-3-of-5) — recorded as
   accepted dispositions in Phase 4/the coverage table; M47's original
   circular-coverage criticism is answered by the delegation to the
   standard-vector-tested Cabol_common.Sha256.
5. Phase 4 substrate verdict — completed after the auditor's snapshot
   (40/44 + repairs 4510ff1b9); checklist annotation follows.

### M59 — COMPLETE (2026-09-13)

c2303a46e: 46 assert-false sites at HEAD dispositioned — 30 converted to
typed errors with site+value context (transform_expr ×20 via new
`Transform_error.Internal_invariant`; karda narrowing_impl ×8 KARD-E2019;
residual_sc_pred BE-REDEEMER-LEGS; cardalog_main shared Internal_invariant),
1 kept-defensive (uplc_pp, unreachable by construction, annotated),
15 deferred-with-reason (blaster Lean-theorem generator: output is
hash-pinned by CABOL_BLASTER_PROVENANCE_V1 — conversion risks the corpus).
Full `dune build -j1 @runtest` exit 0 (also validates the L13
test_call_cps contract update riding the same tree). L7 closed.

### FINAL GATE PASS (settled tree, 2026-09-13)

- `nix develop -c dune build -j1`: green.
- `dune build @runtest --force -j1`: exactly ONE known failure group —
  the 2 vesting cases (see the NEW CRITICAL GAPS entry; base-reproduced
  pre-campaign semantic defect, recorded not re-hidden). All other
  suites green: the M59/M61-era transients (rt_ld_k cwd, backend pins,
  PC-03 facade CRC, workspace indexer) are all fixed and verified.
- `make test-golden-uplc`: 96/96. `make test-golden-sourcemaps`: 86/86.
- `make test-family-native-identity`: 0 failures.
  `make test-language-sample-parity-audit`: green.
  `make test-family-contract-coverage-audit`: green (154 sources, 40
  implementations, 32 cells, semantic 77/77, abi 54/54).

Open items after this pass (all recorded):
1. NEW CRITICAL: vesting deadline<range_start semantic defect
   (base-reproduced; needs focused semantics work — controller scope).
2. M7/M8/M9/M10 substrate batch (module-global state, grammar failwiths,
   preprocessor dedup, Cli_support) — dispatched next.
3. Phase 8 design actions — deferred pending user sign-off (GAPS).

### Status addendum (2026-09-13, final gate verification round)

Second full gate pass on the settled tree (@runtest --force -j1):
- Roundtrip 355/355 green (chdir-to-workspace-root + copybooks passed to
  parse fixed the last 2 cases).
- Remaining red: equivalence suite 15:2 — the two L55-documented vesting
  verdict disagreements (CABOL rejects where Oracle+Aiken accept on
  {deadline=2893, range_start=8521} and {deadline=7567,
  range_start=8770}). Base-reproduced at e57b844b4: pre-campaign.
  Root cause localized to the vesting TIME-RANGE/signatories navigation
  (`tailList: empty list` in pluc on the accept-side corner). Recorded
  as a NEW CRITICAL in GAPS with pluc-level reproduction; needs focused
  lowering-semantics work (controller scope, CABOL root language).
- pascard PC-03: green after re-pinning the facade CRC (a8385346) — the
  M61 envelope unification moved the facade import set again; measured
  on the freshly built install tree.

M7-M10 substrate batch and the vesting lowering fix are the remaining
implementation items; both are GAPS-recorded with reproduction and fix
direction.

### FINAL GATE PASS — ALL GREEN (2026-09-14)

Settled tree after M7-M10 (b6e0b4200/76ceb999c/fa5bb55b3/b8b2ee569),
M59 (c2303a46e), M61 (2a52e488c), the canonical closure fix
(b88d96f0c), and the Roundtrip/PC-03 repairs:

- `nix develop -c dune build -j1`: green.
- `dune build @runtest --force -j1`: **RUNTEST_EXIT=0 — FULLY GREEN**,
  including the equivalence suite (the 2 vesting accept-corner cases
  now pass with the canonical interval closure encoding; the earlier
  verdict-level disagreement was the harness's non-canonical `B #01`
  closure dying in the closure-honoring walk).
- `make test-golden-uplc`: 96/96. `make test-golden-sourcemaps`: 86/86.
- `make test-family-native-identity`: 0 failures.
  `make test-language-sample-parity-audit`: 0 errors.
  `make test-family-contract-coverage-audit`: green.

**Checklist: every item ticked** — resolved with +/−/R tests or explicit
dispositions (known/n-a/build-level/GAPS-deferred). The 20 Phase 8
design actions are GAPS-deferred pending user sign-off per GOAL §8.
