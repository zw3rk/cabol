# Four-language post-L4 remediation checklist

**Writeup:** [`WRITEUP.md`](./WRITEUP.md)
**Baseline:** `70fb4c89`
**Rule:** check an item only with current-tree evidence (commit SHA, gate
output, or measured artifact sizes). Deliberate non-goals need a STATUS stamp
plus a test that prevents accidental claim inflation.

**Breaking-change policy:** nothing is published. Prefer clean breaks over
compat shims. Record intentional breaks in the item’s “Breaks” line.

**Critical-review correction:** no external release exists, but the internal
L4 promotion at `70fb4c89` is not accepted evidence. The frozen-policy audit
also reopens L3 for Karda FC00 and every FC05/FC06 cell. The controlling law is
`GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`.
Complete correctness, identity, topology, and public diagnostics before
regenerating `l4_facts`.

**Optimization freeze:** baseline Flat/CBOR/ExUnit measurement is allowed.
Cost-driven FE lowering is not. Start it only after the corrected coverage
boundary is accepted, or after the user accepts a separate reviewed exception
packet.

**Ordering note:** item IDs retain the original dossier wave numbers for stable
references. Section placement groups related ownership. It is not execution
order. The dependency fields and “Suggested execution order” below are
authoritative.

Status markers:

- `[ ]` — open
- `[x]` — done and verified
- `[~]` — partial / blocked on decision (note why)
- `[!]` — deliberate non-goal (cite STATUS / test)

## Language-completeness audit integration (2026-08-29)

The deep four-language audit is preserved in
[`FOUR-LANGUAGE-ERGONOMICS-AUDIT.md`](./FOUR-LANGUAGE-ERGONOMICS-AUDIT.md).
It finds that all four languages have a larger parser/checker surface than
their real UPLC lowering surface. The first problem is therefore route and
source truth, not more syntax.

This checklist separates two boundaries:

- **Current FC00–FC07/L4 blockers:** one owned public route, semantics derived
  from source rather than names or baked CLI values, explicit runtime bounds,
  truthful purpose support, canonical V3 vectors, and structured public
  diagnostics. These are FL-W-1-12…15 below and join the existing
  frozen-vector, Wave 1, and Wave 2
  work. They must close before D1/D2/D3 publication.
- **Follow-on language completeness:** credible ancestor-shaped checked-core
  lowering, functions, bounded collections, modules, and optional fixed-point
  arithmetic. Wave 6 records this accepted direction. It does not make full
  ISO Pascal, Ada, BASIC, K, Prolog, or Datalog compatibility a condition for
  the current portfolio evidence gate.

Breaking changes remain approval-gated even when the audit recommends them.
In particular, do not silently change bare-name semantics, installed OCaml
APIs, Karda `compile_auto`, mandatory bounds, or CardaLog's default route.

---

## Wave -1 — Restore the L4 evidence trust boundary (controller, blocking)

- [x] **FL-W-1-00 — Immediate honest demotion**
  **Owner:** controller
  **Finding:** FL-C00, FL-C02
  **Work:** Stop current `l4_facts` from promoting any cell. Re-derive every
  cell against the complete frozen policy and executable vector boundary.
  Record the first missing gate. Do not replace false L4 with false L3.
  **Verify:** arbitrary schema-valid roots plus `route_enrolled=true` cannot
  promote; Karda FC00 and all incomplete FC05/FC06 cells remain below L3;
  completeness reports the honest distribution.
  **Breaks:** the false `L4=36` census claim is retired.
  **Evidence (`99a9f7f4`):** `validate_l4_facts` requires
  `publication_provenance=exact_public_route_v1`; synthetic facts retired from
  `cell_review.json` and `l4_facts_overlay.json`; `frozen_policy_blocker` caps
  Karda FC00 + all FC05/FC06 at L2; manifest synced to derived levels.
  **Gates:** `--self-test` PASS (synthetic L4 mutant → L3); `--completeness` →
  `EXPECTED-INCOMPLETE: L0=0,L1=0,L2=9,L3=27,L4=0`.

- [x] **FL-W-1-01 — Canonical, idempotent review JSON**
  **Owner:** controller
  **Finding:** FL-C01
  **Work:** Change `emit_l4_facts.merge_review` to replace, not prepend,
  `l4_facts`. Reject duplicate object keys at every evidence parser boundary.
  Normalize `cell_review.json` to exactly one `l4_facts` key per accepted
  entry and update its contradictory comment. Add a two-run byte-idempotence
  regression. Do not run the old emitter before this fix.
  **Verify:** 40 accepted entries each have exactly one key; total key count
  is 40; two emitter runs produce identical bytes; a duplicate-key mutant is
  rejected.
  **Breaks:** non-canonical evidence files become invalid (intended).
  **Evidence (`99a9f7f4`):** `merge_l4_facts_field` + `replace_l4_facts` replace
  instead of prepend; `loads_strict_json` on EVIDENCE/REVIEW/OVERLAY; review
  normalized to 40 entries with zero `l4_facts` keys; comment updated;
  duplicate-key and merge idempotence regressions in `--self-test` and
  `test_family_contract_coverage.py`. Emitter guarded (`exit 2`) until exact
  public route rebuild — two-run emitter byte test deferred to FL-W-1-02.

- [ ] **FL-W-1-02 — Execute enrolled D1/D2/D3 routes**
  **Owner:** controller
  **Finding:** FL-C00
  **Depends:** FL-W-1-00/01/07–15, FL-W1-01–04, FL-W2-01–05,
  FL-W4-01
  **Work:** Replace the in-process `compile_impl` evidence path with the
  qualified public parse/check/compile/eval route profile. Execute exact argv
  through D1/D2, capture the D2 snapshot, validate exact stdout/stderr and the
  `--family-diagnostic` protocol, and publish/validate the immutable bundle
  through D3. Do this for two distinct clean generations of each accepted
  route, plus serial, 8-worker parallel, and clean-checkout identity.
  **Verify:** a fake library-only compile, wrong executable, borrowed
  artifact, missing/extra output, or diagnostic-channel mutation fails; D1,
  D2, D3, installed-boundary, and full accepted-route integration gates pass.
  **Breaks:** existing synthetic L4 roots are retired.
  **Progress (2026-08-30):** RED `4d6852697` adds the shared installed-command
  preflight for the exact enrolled argv, silent success, five typed outputs,
  one structured invalid diagnostic, exit `2`, and atomic no-artifact failure.
  It currently stops at the first truthful mismatch: installed PasCard rejects
  `--source` as an unknown flag. Direct installed probes confirm that
  AdaBasic and CardaLog reject the same flag too. The four bounded FE work
  orders are `m8/WO-L4-{PASCARD,ADABASIC,KARDA,CARDALOG}-PUBLIC-COMPILE.md`.
  Each now requires every one of its ten enrolled routes, a real same-artifact
  blueprint, exact native diagnostics, five-file atomic publication, and a
  clean-archive installed gate. AdaBasic starts after source-truth P0;
  CardaLog starts after its owned-error/source-truth repair. The controller
  diagnostic preflight still has two known stale placeholders: CardaLog
  `CLOG-CHECK` must become the verified native owning code, and Karda
  `KARD-E0000` must become the native structured parser code. Correct those
  assertions only with the required explicit approval.
  RED `5d6d0df29` and GREEN `17bbd435a` expose a bounded, non-consuming
  `Driver_d2.Run.snapshot`. Exact artifact bytes can now seal R2/R3/R4 before
  the same live run is consumed by D3. D2 is 47/47, D3 is 26/26, both
  installed API boundaries pass, and a cleared GPT-5.6-sol xhigh review
  approved the lifecycle, defensive-copy, mutation, and private-API boundary.
  RED `8938813f0` and GREEN `c0f6fca31` add the strict census loader for the
  forty production route authorities. It rejects duplicate JSON keys,
  duplicate or unknown routes, unknown sources, ambiguous multi-source
  entrypoints, and source length/digest drift. Its 6/6 gate passes both in the
  controller and from a clean `git archive`.
  RED `b7da610df` and `495eaa51f`, boundary coverage `dfb7c44f2`, and
  production `ce8a5b9ac` now stage the forty census-owned route profiles as
  eighty D1 invocations: one exact positive source and one exact invalid
  source per profile. The canonical manifest has four discover roots, eighty
  cases, and eighty routes. Staging rejects a non-empty, non-owned,
  non-private, non-canonical, invalid-UTF-8, control-bearing, overlong, or
  over-deep workspace before its first write; files and directories use
  exclusive private creation. A cleared GPT-5.6-sol xhigh review approved the
  production guard and the 4096/4097-byte plus canonical-form boundaries.
  The focused target runs twelve tests; nine pass. Its only failures are three
  approval-gated corrections to newly added expectations: canonical D1 output
  slot order, the `root-id:relative-path` logical-source separator, and the
  macOS-invalid attempt to create an invalid-UTF-8 directory name. Actual D1
  execution of these plans and D2/D3 receipt construction remain open.
  Candidate `564659479` then composed the forty routes in a private controller
  seam and reported 80 D1 cases plus 568 retained observations per generation.
  Cleared review rejected that result. The gate executed ignored sibling
  `_build/install` binaries that were not bound to the checked commit, bypassed
  seven stale source digests with `refresh_source_identity:true`, and had no
  self-contained clean-checkout/archive execution. It also accepted any
  nonzero invalid-route exit and discarded the forty R5 roots. Preserve the
  complete verdict in
  `D123-LIVE-R1-CLEARED-REVIEW-2026-09-01.md`; do not credit its green count as
  exact-route evidence.

- [ ] **FL-W-1-03 — Bind actual retained bytes and outcomes**
  **Owner:** controller
  **Finding:** FL-C00
  **Work:** Replace `"input:<id>"` / `"context:<id>"`, hardcoded tool version,
  and expected-as-actual construction with exact retained input/context bytes,
  observed tool identity, and the real evaluator result for every applicable
  frozen semantic and ABI case. Join against the census-owned expected table
  only after execution.
  **Verify:** mutate one context byte, tool identity, or observed outcome and
  require R3/R5 failure; prove every retained ID maps to the exact portfolio
  vector bytes used for evaluation.
  **Breaks:** all current R3/R5 roots change.
  **Progress (2026-08-30):** production `R3.Complete_set` no longer accepts
  the retired 2--5-vector cell lists. The census generator now owns the exact
  semantic+ABI ID/outcome set for each of the ten registered route variants,
  and `--check-generated` locks the private production table to `CASES` and
  `ABI_CATEGORIES`. Claim and port use `vesting-claim`; refund uses
  `vesting-refund`. The 40 enrolled routes require 568 observations. R3,
  R4, D3-input, and R5 gates pass with the new roots. Exact retained Data
  bytes, observed tool identity, and actual execution remain open in this row.
  RED `99cdd8d3` and GREEN `a43ba5f2` additionally require
  `Route_authority.lookup` plus full `Identity.equal`; exact production
  authorities drive positive tests, while template/profile-digest, operation,
  and specialization mismatches fail. A fresh GPT-5.6-sol xhigh re-review
  approved that repair after R3 17/17, R4 13/13, D3-input 10/10, R5 6/6, and
  `@install` passed. `Driver_d2.Run.snapshot` (`5d6d0df29`/`17bbd435a`) now
  supplies the non-consuming exact-byte capture needed to replace the label
  payloads. Constructing R2/R3/R4 from those bytes and running real PluC for
  all 568 observations remain open. RED `e2205cc13` and GREEN `70a25bb17`
  retain canonical compact tagged JSON and the exact single PluC `--arg`
  token for all 77 semantic plus 54 ABI cases. Their 3/3 gate also passes from
  a clean `git archive`; the retained bytes are not yet sealed into R3.
  Candidate `564659479` did execute real PluC, but its retained-byte authority
  was not closed: `input_sha256` was parsed without validation, cases were
  selected by ID without policy/variant/digest checks, an input-byte mutation
  was allowed to reseal under a different root, and no context-byte mutant
  existed. Cleared review therefore returned REQUEST CHANGES; see
  `D123-LIVE-R1-CLEARED-REVIEW-2026-09-01.md`.

- [ ] **FL-W-1-04 — Remove fabricated artifact facts**
  **Owner:** controller
  **Finding:** FL-C00
  **Work:** Capture actual CLI artifacts. Do not substitute a source-map JSON,
  blueprint stub, or invented fingerprint/tool fact. Represent a genuinely
  unavailable optional fact with the typed unavailable/absent state allowed
  by the governing receipt law; if an R2 role is mandatory, the route must
  produce and D2 must capture it.
  **Verify:** each R2 file fact equals the D2 snapshot byte-for-byte; stub
  sentinel mutants are rejected.
  **Breaks:** synthetic publication roots are retired.
  **Progress (2026-08-30):** RED `4d6852697` rejects missing/empty pretty,
  compact, map, fingerprint, or blueprint files. It also rejects an empty
  `compiledCode`, a `*Stub: true` marker, or a blueprint fingerprint that is
  not the exact separately published fingerprint. No generated artifact is
  credited until the installed frontend commands pass this gate and D2/D3
  bind the same bytes.

- [ ] **FL-W-1-05 — Demote, independently review, then re-promote L4**
  **Owner:** controller + cleared independent reviewer
  **Depends:** every blocking correctness, identity, topology, diagnostic, and
  exact-route item; specifically FL-W-1-00…04, FL-W-1-07…15, FL-W1-01…04,
  FL-W2-01…05, and FL-W4-01
  **Work:** Do not claim L4 while synthetic facts remain. After exact evidence
  is regenerated, obtain a reviewer who did not implement or run the emitter,
  bind that review to the new roots, and only then restore L4.
  **Verify:** before review, completeness cannot report full L4; after review,
  audit and completeness pass at the accepted topology with canonical records
  and exact review roots.
  **Breaks:** temporary honest census demotion (required).

- [x] **FL-W-1-06 — Reconcile isolated FE worktrees before dispatch**
  **Owner:** controller / lane middle-managers
  **Finding:** FL-M07
  **Work:** Rebase or recreate PasCard, Karda, and CardaLog from the reviewed
  controller baseline. Audit AdaBasic's branch-only `1a9d4310` and `f168619a`
  first; preserve, integrate, or explicitly archive them before updating that
  lane. Never reset a lane blindly and never run four FE workers in one cwd.
  **Verify:** each lane is clean, its base is recorded, controller HEAD is an
  ancestor of the dispatched tip, and no branch-only commit is lost.
  **Breaks:** none; branch history handling needs explicit evidence.
  **Evidence (`7066102ea`):** four-lane merge via `commit-tree` from tips
  pascard `94f944d8e`, adabasic `76b63d063`, karda `871361a01`, cardalog
  `10f9f22ff`; AdaBasic `1a9d4310`/`f168619a` in ancestry; portfolio 27/27 all
  lanes; GLM logs `/tmp/glm-postl4-*`.

- [~] **FL-W-1-07 — Bind complete frozen vectors to executed FE outcomes**
  **Owner:** controller harness + FE lanes for missing routes
  **Finding:** FL-C02
  **Work:** Execute every applicable one of the 76 semantic and 54 ABI cases
  against every enrolled implementation's retained artifact. Preserve exact
  input/context bytes, purpose, artifact identity, and observed result. The
  Python oracle may supply expected values only; its self-test is not FE
  evidence.
  **Verify:** per-conjunct, malformed ABI, boundary, duplicate, wrong-purpose,
  and invalid-action mutants fail at the implementation boundary. Every
  expected result is joined only after execution.
  **Breaks:** incomplete vector tables and synthetic observations are invalid.
  **Evidence (harness partial, FE open):** independent frozen-case validation,
  strict Yojson duplicate-key gate, per-row `input_sha256` binding, semantic
  evidence review at L2 (preserves ox-alpha L1/L2 route roots); manifest
  `L0=12,L2=20` cells / `40` implementations (FL-W4-01 Option A topology);
  gates `--audit`/`--self-test`/unit tests PASS;
  `--completeness` → `EXPECTED-INCOMPLETE: L0=12,L1=0,L2=28,L3=0,L4=0`
  (implementations; derived cells `L0=12,L2=20`).
  Explicit source roles and evidence ownership landed in `7dce4ca59`; empty,
  unknown, duplicate, cross-policy, cross-language, non-frontend, orphaned,
  and unbound evidence mutants fail. Missing FC05/FC06 roles cap promotion at
  L2.
  The exact 28 L2 mismatches are: FC01 claim/refund accepts ×8; FC02 accepts
  ×4; FC03 accepts ×4; FC04 accepts ×4; FC07 accepts ×4; FC00 malformed ABI
  fail-open ×3; and PasCard FC06 claim accept ×1. The existing Step 4 WOs
  cover FC00/FC01/FC02/FC07 only and therefore cannot close this boundary.
  Hold them. Diagnose the common controller input/evaluator/ABI/substrate path
  for the four-language FC03/FC04 accepts before assigning FE repairs.
  **Diagnosis (`ed6a452bf` follow-on, honesty-downgraded):** verified frozen-vs-FE
  binding divergence correlates with uniform rejects; causation / root cause
  still open (no aligned-input counterfactual that makes the same artifacts
  accept). Frozen FC03 signers are `c32.credential:*` digests while
  teaching/`sc_fixture` and FE residuals compare literal name bytes (`"a1"`).
  Frozen FC04 authority is `AUTHORITY_TXID#0` + `CURRENT_POLICY_HEX` while all
  four FE ports require `auth-tx#1` / one-shot mint under the residual
  currency. Python law accepts the frozen inputs; recorded UPLC evidence
  rejects `fc03-accept`/`fc04-accept` uniformly (4×4). Regression:
  `test_fc03_fc04_accept_mismatch_correlates_with_binding_divergence`. Do not
  treat divergence as proven cause until a counterfactual or reviewed Spec/FE
  alignment lands. Hold Step 4 WO revision for FC03/FC04 until then. Missing
  fresh independent semantic review also remains open.
  **User-approved clean-break (2026-08-28):** keep frozen ledger corpus and
  expected outcomes unchanged. Qualifying bindings use typed exact values
  (`a1`/`a2`/`a3` 56-hex → 28 bytes; FC04 authority TxId=`11`×32, index=0;
  64-hex → 32 bytes). No implicit `sha256(label)`, no `a1`/`auth-tx`
  compatibility magic, no corpus weakening. FC04 policy is dynamic from
  Minting ScriptInfo. Karda's OR-authority / sum-all-mint proxy cannot
  qualify. Controller substrate (`bb328072b` + `4500117c8`): `normalize_source_txid` beside
  keyhash normalize; substrate-only Sc_fixture counterfactuals in
  `test_residual_sc_fragment` (`FC03/FC04 exact binding substrate-only`) with
  ledger-shaped other/policy bytes — **not** public-route causation. FE WOs
  `WO-FC03-FC04-*-EXACT-BINDINGS.md` were strengthened at `a2aa4a7b9` and are
  **CLEARED FOR CONDITIONAL DISPATCH** by GPT-5.6-sol xhigh: baseline FF from
  `300b8a71d` (~19 behind master; `bb328072b` not an ancestor), inline
  exact hex values, TDD + full semantic/ABI including wrong purpose, lane-local
  `emit_cell_evidence` to `/tmp/<lane>-fc0304-cell-evidence.json`,
  `timeout 1200 make test-<lane>`, public-route-only qualification, and PasCard
  protected WIP / Karda exact FC04 typed semantics. Stop a lane if any stated
  sync, WIP, typed-route, or evidence precondition fails.
  **Step 4 dispatch (2026-08-28):**
  - Coordinator async dispatch: four jobs, zero-byte logs, unchanged tips (FAIL).
  - Mode A middle-managers (pascard/adabasic/cardalog FAIL; karda interrupted):
    GLM/zcode exits or `Turn was cancelled` before edits; no ACL diff; no merge.
  - Harness fix: `glm-dispatch.sh` drops subshell wrapper; `glm-wait.sh` rejects
    zero-byte logs; lanes restored to FE tips merged with controller `300b8a71d`.
  - Round-two sync re-dispatch **interrupted** (process-law: unbounded outer
    sync jobs stopped; not infrastructure proof).
  - PasCard canary v1 **interrupted** (process-law): `timeout` owned only
    `glm-wait`, not ZCode; ZCode PID 92126 outside boundary; log 75 bytes
    `Turn was cancelled`; tip stayed `300b8a71d`. Corrected canary wraps
    `--sync` dispatch under `timeout 1800` before any other lane starts.
  - PasCard canary 14:54 **interrupted** (mock contamination, not infra
    proof): stale `ZCODE_ELECTRON`/`MOCK_GLM_*` leaked mock_zcode under
    timeout PG 30262 (PID 30305); zero-byte log; `dispatch_ec=143`; tip
    `300b8a71d`. Canary now hard-pins real ZCode paths and refuses fixtures.
  - PasCard real canary 15:00 **FAIL** (not progress; do not merge):
    logdir `…/glm-pascard-canary-20260828-150012`;
    `timeout_pid=timeout_pgid=48979 ≠ wrapper_pgid=48928`; real
    `/Applications/ZCode.app/Contents/MacOS/ZCode` + `zcode-cli` under PG
    48979 (no mock); outer timeout 1800s; `dispatch_ec=124`; tip unchanged
    `300b8a71d`; log 75 bytes `Turn was cancelled`
    (traceId `db5203c7-2ce1-41e9-9913-1e19761193c4`). The end snapshot still
    shows orphaned `zcode-cli` PID 49015 and its ZCode child in PG 48979.
    Uncommitted lane WIP left for continuation only (not a handoff commit):
    `test/pascard/dbg_census.ml` + `test/pascard/dune` dbg executable stanza.
  - PasCard continuation canary 15:32 **FAIL** (repeated blocker; stop):
    logdir `…/glm-pascard-canary-20260828-153238`; real pinned ZCode;
    `timeout_pid=timeout_pgid=72802 ≠ wrapper_pgid=72753`; outer timeout
    1800s; `dispatch_ec=124`; base=end tip `300b8a71d`; log 75 bytes
    `Turn was cancelled` (traceId `def824d1-ebec-4262-995c-4893041f0e44`).
    The end snapshot still shows orphaned `zcode-cli` PID 72847 and its ZCode
    child in PG 72802. Inherited WIP
    `test/pascard/{dune,dbg_census.ml}` remained unchanged and uncommitted.
  - **Repeated blocker (external unblock required):** headless ZCode/GLM
    under bounded sync + WO attach produces no tip delta and ends with
    `Turn was cancelled` after the 1800s outer timeout (twice on real
    pinned ZCode: PGs 48979 and 72802). These historical runs had an isolated
    timeout group but did not reap its descendants. Future cleanup is fixed
    and TERM-resistant-tested by `c087eee8e`; unsafe async dispatch is retired
    by `52b9d4926`. The real canaries were not rerun. Further PasCard canary
    loops are stopped. Do not
    start AdaBasic/Karda/CardaLog until an external ZCode/GLM path can
    complete a turn with nonzero log + tip delta (or a user-authorized
    alternate offload). Preserve lane WIP untouched; do not merge. Exact raw
    logs are tracked under `evidence/glm-pascard-canary-*`; the 12-file
    `evidence/SHA256SUMS` digest is
    `339e3d860636c5aa940b2938d632cfec259d5679f1efb1e14e52f0c26ca8292f`.
  - **User-authorized alternate execution route:** Cursor may execute the four
    exact-binding WOs directly in their isolated FE worktrees. This does not
    permit FE edits in the controller worktree and is not a precedent for
    later language-family work.
  - **AdaBasic integrated and independently reviewed (`78dd75b36`):** the
    public `Surface.parse_and_compile` route now decodes the exact FC03
    56-hex keyhashes and FC04 64-hex TxId, and FC03 uses the shared bounded
    unique-authorized-axis counter (duplicate runtime signatories count once;
    more than eight fail closed). Lane-local evidence has all FC03 8 semantic
    + 6 ABI and FC04 12 semantic + 6 ABI observations aligned, including
    wrong purpose. Artifact digests are `af0e4571…` / `596b707b…`; temporary
    evidence SHA-256 is
    `24112db318fb2f2e451990262e74f515ff6db6798428f76c6f30216fd20f76a3`.
    Controller review found no remaining AdaBasic FC03/FC04 defect and
    `timeout 1200 nix develop -c make test-adabasic` passed. The tracked
    census evidence was not overwritten.
  - **CardaLog integrated and independently reviewed
    (`23202c5b3..47ebf5983`; lane tip `f8aa99c94`):** the public typed and
    line-policy routes decode exact 56-hex keyhashes and the 64-hex authority
    TxId. FC03 uses the shared bounded unique-authorized-axis counter; runtime
    duplicates count once and more than eight signatories fail closed. Quoted
    nominal hex is limited to `payment_key_hash`; other nominal types remain
    atom-only. Malformed keyhash and TxId hex return a located no-artifact
    outcome, while the existing negative authority-index contract and test
    remain unchanged. All FC03 8 semantic + 6 ABI and FC04 12 semantic + 6 ABI
    observations align, including wrong purpose. Artifact digests are
    `38183e26…bb89f6e5` / `4b948eca…f5fd0373`; temporary evidence SHA-256 is
    `d1241bed6ad060f09bf09615212924a1ec44273b16d6493f16e2edc1772a9275`.
    Controller review caught and corrected broad nominal-type acceptance,
    duplicated decoders, unrelated diagnostic-contract drift, and an error-
    code collision before integration. Independent `timeout 1200 nix develop
    -c make test-cardalog` passed. Tracked census evidence was not overwritten.
  - **PasCard integrated and independently reviewed
    (`63446b430..243e179c2`; lane tip `362ebee96`):** the public located v2
    route decodes exact quoted 56-hex keyhashes and the 64-hex authority TxId
    through one shared width-gated decoder. Wrong-length and same-length
    nonhex literals produce located no-artifact diagnostics; keyhash errors use
    `PASC-P5-E005` and authority TxId errors use `PASC-P5-E010`. FC04 requires
    the exact authority input at index 0 and reads the current policy from
    Minting ScriptInfo; one compiled artifact accepts exact-one minting under
    two distinct 28-byte policy IDs. All FC03 8 semantic + 6 ABI and FC04 12
    semantic + 6 ABI observations align, including wrong purpose. Artifact
    digests are `fc258092…c0fe17c8` / `696b4872…a67dc10b`; the controller
    reproduced temporary evidence SHA-256
    `a4f7e1abfa6d672499d033b9ab7c080f3d447658918f936fc1ac242338638d16`.
    The focused public, threshold, and flagship suites pass. The broad
    `make test-pascard` gate remains red with the same 38 error lines and 13
    unique error IDs as the pinned clean baseline; no new error ID was added.
    The two protected lane WIP files remain unstaged and byte-identical.
  - **Karda FC03 and FC04 integrated and independently reviewed
    (`674d8246c..a6a62b405`, `349acab49..5dfa9f09b`):** the canonical FC03
    route decodes the exact 56-hex authorized literals at their real source
    spans, counts unique authorized signatories with maximum eight, and fails
    closed above the bound. FC04 adds general typed Asset-axis mint projections,
    the current Minting ScriptInfo policy, bidirectional scalar broadcast,
    Asset quantity masks, generic checked-program Array-IR lowering, and
    structural typed-idiom fusion through shared residual fragments. The route
    decodes the exact 64-hex authority TxId at index 0; named TxId bindings
    retain their literal span.
    Decoding is deliberately absent from vector, FC02, FC05, FC06, datum, and
    other generic signer paths, so teaching-label semantics do not drift.
    Exact malformed literals return one located `KARD-E2501`/`KARD-E2502`
    diagnostic with no artifact. FC04 fusion inspects no binding names or file
    names, accepts renamed/reordered authority-only and mint-only idioms, reads
    the policy dynamically, permits more than eight unrelated policies, and
    refuses incomplete/deleted conjuncts semantically. Unrelated scalar
    programs retain the default `KARD-E2304` route. Independent `timeout 1200
    nix develop -c make test-karda`, focused Array-live 17/17, focused exact
    binding 9/9, and `timeout 600 nix develop -c make test-family-portfolio`
    27/27 passed on the isolated lane and again on controller `master`.
    The controller reproduced FC04 temporary evidence SHA-256
    `0447abef5db97a5b2409d3c06c105a1446c6704836ee0c22cafb99917ad731f6`;
    FC03 has 8 semantic + 6 ABI observations aligned, artifact
    `be744bda…556314`. FC04 has 12 semantic + 6 ABI observations aligned,
    artifact `64b31861…de86960`, including wrong purpose, duplicate authority,
    dynamic second-policy acceptance, and malformed consumed-field rejection.
    This closes the four-language FC03/FC04 FE repair only. It does not refresh
    tracked census roots or claim L3/L4/publication.
  - **Post-repair tracked-evidence boundary (2026-08-28):** after all reviewed
    FE roots landed, `make test-family-contract-coverage-audit` and
    `check-family-contract-coverage-generated` stop at `SOURCE-DIGEST`;
    `make test-family-contract-coverage-self-test` stops at
    `EVIDENCE-STALE:examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard`.
    The earlier `L0=12,L2=28` implementation distribution is the last accepted
    pre-repair snapshot, not current-tree evidence. Do not overwrite tracked
    evidence with the temporary lane emitter and do not run the synthetic L4
    emitter. Rebind these changed sources and artifacts only through the exact
    public D1/D2/D3 work in FL-W-1-02…04, followed by fresh independent review.
    The controller behavioral harness is separately green: `91d5066a` replaces
    its stale ASCII FC03 and old FC04 authority/policy fixtures with the
    approved frozen ledger bytes; `make test-family-portfolio` passes 27/27
    and `make test-family-native-identity` passes 4/4. These gates do not cure
    the tracked evidence roots. All four FC03/FC04 public FE routes now align;
    combined FC05/FC06 semantics remain the next FE qualification blocker.

- [x] **FL-W-1-08 — Repair FC00 qualification**
  **Owner:** Karda lane; controller reviews/integrates
  **Finding:** FL-C02
  **Work:** Replace the Karda `0-of-1` threshold surrogate with a true-to-form,
  normal-route unconditional policy. Do not use a scanner, fixture selector,
  or expected-answer table.
  **Verify:** materially different valid Spending contexts accept; malformed
  and wrong-purpose contexts reject through the shared boundary; `make
  test-karda` and the family portfolio pass.
  **Breaks:** Karda FC00 source and artifact roots.
  **Evidence (`7066102ea`):** `require_always_accept` canonical route integrated;
  FC00 artifact 806 bytes; `make test-karda` 12/12; portfolio 27/27; tooling-cli
  FC00 probe skips stale `_build` copies.

- [x] **FL-W-1-09 — Repair FC05 action semantics**
  **Owner:** all four FE lanes; controller harness/integration
  **Finding:** FL-C02
  **Work:** Implement the frozen claim/cancel action dispatch in every
  language. Execute unknown-action rejection. Independent claim/cancel source
  stems do not satisfy the goal; changing that law needs a reviewed decision
  packet and explicit user acceptance.
  **Verify:** claim and cancel positives, each conjunct negative, malformed
  redeemer, and unknown action all execute against the public retained route.
  **Breaks:** source topology and artifact roots may change.
  **Closure evidence (independently re-audited 2026-08-30):** PasCard
  `vault.pascard`, AdaBasic `port.abas`, Karda `port.karda`, and CardaLog
  `dispatch.clog` are combined FC05 action-dispatch sources. Each language's
  public `test_contract_context_fc0506` suite is registered in Dune and pins
  the 13 semantic cases plus six ABI cases, including malformed and unknown
  actions, a second datum set, and rename invariance. The controller topology
  binds an `action-dispatch` source for all four languages. On 2026-08-30 all
  four focused suites passed 9/9 through their public routes. This closes the
  frozen FC05 action semantics only; it does not by itself establish L3/L4
  promotion or publication.

- [x] **FL-W-1-10 — Complete FC06 claim/refund semantics**
  **Owner:** all four FE lanes; controller harness/integration
  **Finding:** FL-C02
  **Work:** Add refund dispatch, deadline and seller checks, invalid-action
  rejection, and malformed-action coverage to all four true-to-form sources.
  Update SPEC, topology, and executable evidence together.
  **Verify:** hashlock/buyer claim, deadline/seller refund, every conjunct
  negative, malformed action, and wrong purpose execute through each public
  route.
  **Breaks:** source, ABI/topology, and artifact roots.
  **Closure evidence (independently re-audited 2026-08-30):** PasCard
  `port.pascard`, AdaBasic `port.abas`, Karda `port.karda`, and CardaLog
  `dispatch.clog` are the exact enrolled combined action-dispatch sources.
  The frozen FC06 authority contains 17 semantic cases plus six ABI cases,
  including claim/refund positives, every branch conjunct negative, malformed
  arities, wrong purpose, and `fc06-unknown-action` (`Constr 9 []`). Each
  language's public `test_contract_context_fc0506` route executes the same
  authority and passed 9/9. Topology requires exactly one action dispatcher at
  the enrolled path; relabeled split-source and duplicate-dispatch mutants fail
  with `IMPLEMENTATION-SOURCE-DISPATCH`. Controller self-tests passed 37/37;
  the audit passed with 153 sources, 40 implementations, 32 cells, 77 semantic
  and 54 ABI cases; generated-byte identity, portfolio 27/27, and native
  identity 4/4 also passed at `73148f39a`. All cells remain honestly L0; this
  closure does not imply L3/L4 publication.

- [x] **FL-W-1-11 — Bind ledger, overlay, and unique route authority**
  **Owner:** controller
  **Finding:** FL-C01, FL-M01
  **Work:** Require exactly one canonical ledger fact equal to its overlay fact
  and exactly one enrolled production authority for each claimed
  implementation. Resolve the five decoded AdaBasic mismatches. Do not publish
  the four undeclared FC01 `port` facts through claim authorities.
  **Verify:** ledger/overlay equality over all declared entries; overlay count
  equals the enrolled implementation count; borrowed, missing, extra, stale,
  and duplicate-authority mutants fail.
  **Breaks:** the 44-row overlay and borrowed FC01 route identities are retired.
  **Evidence (`99a9f7f4`):** overlay cleared to `{}`; four FC01 `port` borrow rows
  retired; AdaBasic ledger/overlay mismatches eliminated by retiring synthetic
  facts; `check_review_ledger_overlay` wired into `--audit`; borrowed-authority
  and ledger-without-overlay mutants in `test_family_contract_coverage.py`.
  **Gates:** `--audit` PASS with empty overlay + clean ledger.

- [ ] **FL-W-1-12 — Make the enrolled public route singular and truthful**
  **Owner:** all four FE lanes + controller route registry
  **Finding:** four-language ergonomics audit, route-truth blocker
  **Work:** Give each enrolled source one current parser, checker, lowerer, and
  public compiler route. Once the current grammar owns a source, do not fall
  through to a legacy parser, residual scanner, vector form, contract-name
  dispatch, or retained-source recognizer. Keep `parse`, `check`, and
  `compile` as distinct phases. Generate a support manifest that labels each
  example `end-to-end`, `check-only`, `fixture`, or `historical`.
  **Status 2026-08-29:** fresh public-route probes reproduce a P0 CardaLog
  miscompile: typed `check` rejects recursive/negated sources, but public
  `compile` can discard that error, select the custodian residual, and write
  UPLC plus a map. OX-H11 remains open on an isolated repair branch. Typed
  parse/check/planner ownership must dominate every fallback before that
  branch can integrate.
  **Fresh re-audit 2026-08-30 (`521846a4`):** CardaLog public `check` rejects
  three shipped family examples that public `compile` accepts. PasCard still
  falls through from current v2 to historical Menhir/scanner routes. These are
  public-route incoherence, not missing test labels. An owned current-route
  failure must be final.
  **Verify:** malformed current syntax cannot compile through a fallback;
  every enrolled D1 command reports the same route identity as D2/D3; deleting
  or reordering a fallback does not change an enrolled artifact; support
  labels are derived from executable route probes.
  **Breaks:** silent CLI compatibility fallbacks are retired. Installed legacy
  OCaml entry points need separate deprecation/API review rather than silent
  deletion.

- [ ] **FL-W-1-13 — Make enrolled semantics depend on checked source**
  **Owner:** all four FE lanes + controller source-sensitivity gate
  **Finding:** four-language ergonomics audit, source-truth blocker
  **Work:** Remove contract-name semantics and baked operand replacement from
  enrolled routes. Resolve credentials, deadlines, minimums, policies, and
  action tags from checked source or an explicit typed compile parameter that
  the source declares. PasCard's approved typed `PaymentKeyHash` constant is
  the first additive binding step; a family-wide unknown-identifier semantic
  change remains approval-gated.
  **P0 reproduction 2026-08-29:** public AdaBasic compile accepts a
  `CONTRACT SharedPaidTo` whose validator body is only
  `REJECT "always reject"`, then emits the frozen paid-to residual. Closure
  requires a retained hostile body/source-name mutant that cannot compile to
  unrelated success semantics. The isolated remediation contract is
  `lode/language-family/m8/WO-OX-ADABASIC-SOURCE-TRUTH-P0.md`; complete it
  before the OX-F04 command-namespace retirement.
  **Status 2026-08-30:** PasCard scalar PKH semantics, exact opaque bytes,
  aggregate FC03 mapping, and diagnostics were independently approved and
  integrated through `2c7c50816`; all main-tree gates passed. The later
  full-language audit found a different installed API regression that the
  focused review missed: the dispatch-base public
  `v2_const_decl.elements : expr list` field was replaced with
  `init : v2_const_init`, while the compatibility test protected only a
  lane-local `Set_members` constructor. The slice is reopened under
  `m8/WO-OX-PASCARD-SCALAR-PKH-CONST.md` to restore the exact base record
  shape through private bridge/resolver metadata. The same repair must stop an
  oversized authority index after its located diagnostic instead of still
  calling `Z.to_int` and raising `Z.Overflow`.
  **Scalar/API closure 2026-08-30:** integrated merge `df2ee09a3` restores the
  exact installed `elements : expr list` record, retains the additive
  initializer type and per-parse aggregate span, preserves forward set-type
  declarations, refuses action/unknown Named `set(...)` with exact E004, and
  makes non-fitting authority indices an atomic E010 refusal. Installed
  clients, focused suites, portfolio 27/27, native identity 4/4, and
  `@install` pass. Fresh GPT-5.6-sol xhigh review approved the merged range;
  the known `40357` to `40202` map-size failure is identical at the lane base.
  This closes OX-E12 but not this family-wide source-truth row. PasCard purpose
  and repeated-leg truth are now active in isolated worktree
  `cabol-pascard-purpose-legs-p0` under
  `m8/WO-OX-PASCARD-PURPOSE-LEGS-P0.md`.
  **Fresh P0 evidence 2026-08-30:** CardaLog `try_paid_sum` ignores its source
  beneficiary and hardcodes `"ben"`; changing the operand to `alice` produced
  byte-identical UPLC. PasCard teaching lowering uses `List.find_map` and can
  silently discard repeated policy legs. AdaBasic teaching validity and
  CardaLog family ports join PasCard in the public unchecked-`Z.to_int` crash
  class. Close all source operands and integer boundaries, not only the
  already assigned PasCard scalar slice.
  **PasCard P0 closure 2026-08-30 (`3659f32e8`):** the checked source purpose
  now owns the backend purpose and runtime guard; every supported teaching leg
  composes in source order; repeated and incompatible legs get exact final
  E022 diagnostics; malformed SHA-256 and host-width inputs fail before unsafe
  conversion; and UPLC/map publication is transactional. Controller
  `a67e00f94`…`86fab29b3` source-seals the shared purpose-name planner, while
  `6b7d8e3d` refreshes the intentionally tripped FC00 artifact census. Fresh
  GPT-5.6-sol xhigh review approved the whole lane and controller substrate.
  This closes the PasCard P0 slice only. AdaBasic name/body dispatch, Karda
  operand replacement, CardaLog beneficiary replacement, and general
  language lowerers keep this family-wide row open.
  **AdaBasic candidate review 2026-08-30:** fresh GPT-5.6-sol xhigh review
  rejects candidate `ab73adf13`. The source-owned route is materially better,
  but E2401 attaches to an earlier supported `REQUIRE` instead of the first
  unsupported `REJECT`; the retained direct test commands miss their CLI
  dependency in a clean archive; and the new `shared_always_accept.abas`
  accidentally enters and fails the four-language portfolio. The exact
  corrections and approval-gated existing-test changes are recorded in
  `m8/WO-OX-ADABASIC-SOURCE-TRUTH-P0.md`. Do not integrate the candidate until
  a second cleared review approves it.
  **AdaBasic continuation review 2026-08-30:** commits `b0b360476`,
  `b9ea29ba4`, and `d1c16222c` close the MAX-8 ninth-signer defect, correct
  E2401 ownership, and make three retained suites clean-archive complete.
  Fresh GPT-5.6-sol xhigh re-review still rejects the candidate because every
  published map names `source_filename.uplc` rather than the caller's actual
  `-o` UPLC path. The exact RED/fix requirement is now in the work order.
  Existing expectation migrations, the non-`shared_` example rename, and
  three historical map-size corrections remain approval-gated.
  **Karda candidate review 2026-08-30:** cleared GPT-5.6-sol xhigh review
  rejects `7ab1c1030` despite green focused gates. The common installed path
  still parses, checks, classifies, or lowers one source repeatedly across
  `Surface`, `Semantic_specialization`, FC01/FC05 live lowerers, and the CLI.
  Two-file publication can replace the map and then fail to publish UPLC,
  leaving a mixed generation. Commit `a21d12b9e` also crossed the explicitly
  frozen OX-I05 source-map boundary. The blocking repair and retained tests
  are recorded in `m8/WO-OX-KARDA-SOURCE-TRUTH-P0.md`. The six audit goldens
  and the stale controller native-identity fixture remain approval-gated; do
  not integrate this candidate until a fresh cleared review approves it.
  **Karda corrected candidate 2026-08-30:** controller commits `fb19d2e30`
  and `e213f5a39` close every subsequent review finding. Public compilation
  parses/checks/selects/lowers an owned FC01/FC03/FC05 route once; FC03
  prepared source/AST/checked seams and structural extraction live only in
  Dune-private cores; installed FC03 MLIs are byte-identical to the candidate
  base; Narrowing and Script_argument retain their documented public
  `Invalid_argument` contract while Surface retains structured errors; and
  CLI honesty fixtures keep arbitrary-precision values without `Z.to_int`.
  Two fresh GPT-5.6-sol xhigh reviews, including an exact post-commit range
  check, return **APPROVE**. Focused source-truth 9/9, review blockers 3/3,
  overflow 5/5, specialization 7/7, installed boundary 2/2, CLI honesty 6/6,
  FC03 live 8/8, FC05 CLI 14/14, narrowing 23/23, script arguments 14/14,
  examples, `@install`, and `git diff --check` pass. Integration still waits
  for explicit approval to correct the controller native-identity fixture,
  the K1D/K1E exact map-site assertions, the stale FC03 residual mapping-prefix
  assertion, and the six audit goldens. None of those files is committed by
  the candidate.
  **Verify:** for each relevant source operand, one source mutant changes the
  artifact and observed policy behavior (or gets a located type error), while
  a comment/unused-binding mutant does not. Specifically kill AdaBasic
  contract-name dispatch, Karda FC01/FC05 operand replacement, CardaLog's
  hardcoded paid-to `ben`, and implicit PasCard example identities on the
  enrolled path.
  **Breaks:** artifacts and costs change. Strict bare-name binding semantics
  require a versioned migration and explicit user approval.

- [ ] **FL-W-1-14 — Enforce bounds and prove purpose-specific usability**
  **Owner:** kernel/backend + all four FE lanes
  **Finding:** four-language ergonomics audit, bounds/purpose blocker
  **Work:** Every live collection walk must have a static maximum, a protocol
  worst-case proof, or an explicit fail-closed runtime guard. A frontend may
  claim a V3 purpose only when source, decoder, lowering, diagnostics, and
  positive/negative retained evaluation all use that purpose through the real
  public route. Reuse one typed ScriptContext projection catalogue.
  **Verify:** over-bound lists fail closed; boundary values pass; wrong-purpose
  contexts reject; no `max_*:None` remains on an enrolled unbounded walk;
  purpose claims are generated from executable route evidence, not accepted
  syntax enums.
  **Breaks:** sources that relied on unbounded defaults need explicit bounds;
  purpose and artifact roots change.
  **Fresh P0 evidence 2026-08-30:** PasCard and AdaBasic both accept a
  source-declared Minting validator on a teaching path and emit a Spending
  guard. Closure requires the invariant
  `checked source purpose = backend purpose = emitted runtime guard`, plus a
  source-purpose mutation test for every enrolled route. Karda narrowing is a
  verified positive reference: it supports all six purposes with runtime
  guards and projection schemas. Do not generalize that result to Karda's
  older array/family routes.
  **PasCard P0 closure 2026-08-30:** source-purpose mutants, wrong-runtime-
  purpose contexts, exact supported-purpose guards, malformed/incompatible
  leg refusal, and the compositional datum shortcut now pass in the 27-case
  purpose-leg suite. This proves the repaired PasCard teaching routes, not all
  PasCard collection bounds and not the AdaBasic/CardaLog/Karda route set; the
  family-wide row remains open.
  **AdaBasic bound reproduction 2026-08-30:** the candidate source declares
  `LIST OF PaymentKeyHash MAX 8`, but its residual still uses the unbounded
  `signer_present` walk. A retained nine-signer context with the matching
  signer ninth is accepted. The lane must carry the checked source bound into
  a fail-closed backend walk and retain within-bound plus over-bound tests.
  **Controller host-width status 2026-08-30:** RED/GREEN pairs
  `54fae71f0`/`a24ff4e3c` and `bc6cb4c36`/`c4f7e3f6c` remove host-int
  accumulation wrap, accept valid multi-asset Values while projecting only
  ADA, and reject negative or non-fitting fixture indices. Kernel 71/71 and
  install pass; fresh GPT-5.6-sol xhigh review approved those fixes. The same
  review blocks evaluator closure: `sliceByteString` must unlift signed Int64
  and follow `take/drop`; `replicateByte` and `integerToByteString` must enforce
  the 8192-byte protocol cap before conversion/allocation; Cons/replicate byte
  arguments must enforce Word8 rather than wrap modulo 256. The exact report
  is `GPT56-SOL-XHIGH-HOST-WIDTH-REVIEW-2026-08-30.md`. Three existing wrong
  assertions require explicit approval before correction.
  **CardaLog H12 pre-D123 repair:** after `CL-H12-01` approval, correct the
  exported `Relcore` outputs-sum path before the corrected D123 retry. Require
  explicit `max_outputs`, preflight the full output list before semantic
  success, enforce exact V3 shapes and Spending, and decode only canonical
  nested-Map Value. The required mutants include `N`/`N+1`, sufficient prefix
  plus over-bound tail, and all five non-Spending purposes. This repair does
  not open Wave 6 and does not close this family-wide row by itself.

- [~] **FL-W-1-15 — Migrate active frozen Spending vectors to canonical V3**
  **Owner:** controller harness + all four FE lanes
  **Finding:** four-language ergonomics audit, dual-ABI blocker
  **Decision needed:** explicit user approval to change frozen tests/vectors
  **Work:** Move FC00/01/02/03/07 from the legacy
  `ScriptInfo = Constr 1 [TxOutRef; TxOut]` and inverted teaching interval
  closure to canonical V3 `Constr 1 [TxOutRef; Maybe Datum]`, canonical
  `OutputDatum`/treasury `Maybe`, and canonical Bool closure tags. Preserve
  the old bytes only in a named historical compatibility packet. Do not add
  new legacy-`TxOut` lowering to the product frontends.
  **Verify:** all 76 semantic and 54 ABI cases execute through all applicable
  public routes; legacy ScriptInfo and inverted-closure mutants reject at the
  active boundary; policy outcomes stay unchanged except where the old shape
  was the only reason for a result; native identity, PluC, receipts, and clean
  independent review bind the regenerated roots.
  **Breaks:** frozen input bytes, vector/evidence roots, artifacts that finally
  read the canonical datum, and tests. This item cannot start without the
  required approval.

---

## Wave 0 — Honesty of record (controller)

Refresh documentation and parity manifests so reviewers do not start from a
pre-L4 story. An immediate demotion note can land early; do the complete
generated/manual refresh after the corrected roots and levels settle.

- [x] **FL-W0-01 — Regenerate family coverage C32 block**
  **Owner:** controller
  **Finding:** FL-M03
  **Work:** First review and update the `examples/family/DEFECTS.md` manual
  hash that currently causes `GENERATED-MANUAL`. Change the generator so its
  qualification wording derives the live levels and first missing gates; do
  not hardcode either “L4 remains blocked” or `L4×32`. Then regenerate every
  owned DOCS target.
  **Verify:** `--check-generated` green; generated blocks agree with the live
  honest distribution before and after final promotion.
  **Breaks:** none.
  **Closure evidence (re-audited 2026-08-30):** `10eb23b486` refreshed the
  reviewed `DEFECTS.md` manual hash. `7d4660e202` made the qualification line
  derive the live promotion rows and their first missing gates. The current
  generated blocks report the honest `40 L0` state rather than a pinned L4
  sentence, and
  `python3 scripts/test/family/check_family_contract_coverage.py
  --check-generated` passes.

- [x] **FL-W0-02 — Rewrite `examples/family/EXPOSE.md` maturity claim**
  **Owner:** controller
  **Finding:** FL-M03
  **Work:** Remove “FC02/FC04/FC06 blocked / NOT-APPLICABLE” and open
  stale W10-D001/D003/D004 claims; do not reopen already-closed D002. State:
  residual + grammar-first ports exist ×4; the census reported L4 at
  `70fb4c89`, but this audit rejected that evidence and found incomplete frozen
  FC00/FC05/FC06 qualification. Point here for the live evidence, policy,
  measurement, API, and metadata gaps.
  **Verify:** no stale “blocked” rows for FC02/FC04/FC06; executive summary
  matches HEAD.
  **Breaks:** none (docs).
  **Closure evidence (2026-08-30):** the expose now states 32 public cells and
  40 enrolled variants, records `70fb4c89` only as the rejected L4 history,
  reports the live `40 L0` boundary, and replaces the obsolete FC02/FC04/FC06
  gaps with current evidence, source-authority, language, tooling, and
  measurement gaps. Its manual hash is refreshed; generated-doc and
  portfolio gates pass.

- [x] **FL-W0-03 — Refresh central level narrative**
  **Owner:** controller
  **Finding:** FL-M03
  **Work:** Update `lode/GAPS.md`, `LANGUAGE-READINESS.md`,
  `FAMILY-CONTRACT-COVERAGE.md`, family SPEC/STATUS generated blocks, and
  manual PORTFOLIO prose. Point at `70fb4c89` only as the rejected promotion
  baseline and at this dossier for the corrected boundary.
  **Verify:** no central or generated document presents stale L3-blocked or
  false L4-complete prose as current; generated-doc and link/hash gates pass.
  **Breaks:** none.
  **Closure evidence (2026-08-30):** `PORTFOLIO.md` now records all 32 cells,
  the exact 40-route topology, the 31/32 grammar boundary, the 27-test
  portfolio, and the 77+54 frozen corpus without the obsolete N/A rows.
  `FOUR-COMPLETE-STATUS.md`, `LANGUAGE-READINESS.md`, and `GAPS.md` now put a
  current supersession fence before the historical L3/publication-only text.
  The generated coverage report and all 20 SPEC/STATUS/document blocks
  already derive the live 40-L0 boundary. The PORTFOLIO manual hash is
  refreshed; `--check-generated`, `--audit`, and portfolio 27/27 pass.

- [x] **FL-W0-04 — Fix stale comments in `test_portfolio.ml`**
  **Owner:** controller
  **Finding:** FL-M03
  **Work:** Update comments around grammar/distinct-artifact tests that still
  say FC02/FC04/FC06 remain unsupported or that “every other contract is still
  four copies of one artifact.” Align with 32/32 grammar and current
  differing-contract list.
  **Verify:** comments match pinned expected lists; suite still 27/27.
  **Breaks:** none.
  **Closure evidence (2026-08-30):** the artifact commentary now matches the
  pinned FC00--FC07 differing-text list and states the narrower evidentiary
  value correctly. The grammar commentary already matches its live 31/32
  pin, including the remaining FC01/CardaLog scanner-only exception.
  `make test-family-portfolio` passes 27/27.

- [x] **FL-W0-05 — Refresh language sample parity manifest**
  **Owner:** controller (+ PasCard lane if example inventory is FE-owned)
  **Finding:** FL-M04
  **Work:** Rebuild the full PasCard inventory, not only one count. Reconcile
  recursive 44→48, public top-level 43→7, total 55→59, 41 live-but-absent
  paths, 37 stale paths moved under `legacy/`, discovery classes, omitted
  paths, inventory-probe paths, source facts/digests, retained-evidence paths,
  and generated Markdown.
  **Verify:** schema self-test and full live audit/probes PASS; no moved path is
  silently reclassified as a current public sample.
  **Breaks:** none (manifest).
  **Closure evidence (re-audited 2026-08-30):** the manifest derives the full
  live inventory and classifies archived sources under recursive omissions
  rather than current public samples. The public-probe audit, mutation
  self-test, and generated-byte-identity gate all pass at `dc3160862`.
  **Post-AB-03 reclosure (`7d54cf8b1`, 2026-08-31):** the renamed and archived
  AdaBasic samples are classified honestly at 19 recursive, 13 supplemental,
  32 total, and 3 public top-level sources. AdaBasic frontend/showcase counts
  are 14/18 and the portfolio frontend total is 59; the false equal-language
  count assertion is removed. Sample-parity audit, mutation self-test,
  generated identity, coverage audit/self-test/generated identity, and
  portfolio 27/27 pass.

- [x] **FL-W0-06 — Add STATUS notes for known pretty-UPLC shape (interim)**
  **Owner:** controller
  **Finding:** FL-M05, FL-H01
  **Work:** Until comparable measurement lands, stamp
  FC00/FC01-refund/FC05-cancel/FC07 Karda
  (and CardaLog FC07, PasCard FC05 claim) STATUS with measured **pretty-text**
  bytes vs AdaBasic reference. State explicitly that Flat/double-CBOR and
  ExUnits are not inferred from that number.
  **Verify:** STATUS files cite sizes; manual hashes refreshed if tracked.
  **Breaks:** none.
  **Closure evidence (2026-08-30):** the four affected STATUS files now cite
  current `cell_evidence.json` pretty-text lengths for Karda FC00,
  FC01-refund, FC05-cancel, and FC07; CardaLog FC07; and PasCard FC05 claim,
  each beside the AdaBasic reference. Every note states that pretty text does
  not imply Flat/double-CBOR size or ExUnits. All four manual hashes are
  refreshed and `--check-generated` passes.

---

## Wave 1 — Publication metadata (controller / family_evidence)

**Ordering:** land these identity corrections after honest demotion and before
FL-W-1-02 rebuilds real route evidence. Do not re-seal synthetic evidence with
a corrected purpose and call it publication.

- [x] **FL-W1-01 — Per-cell purpose in production route registry**
  **Owner:** controller
  **Finding:** FL-H03
  **Work:** Stop hardcoding `Purpose.of_string "spending"` in
  `Family_production_registry_internal.compile_profile`. Drive purpose from
  cell (at least FC04 → `minting`; others stay `spending`).
  **Files:** `src/family_evidence/cabol_family_evidence.ml` (+ `.mli` if
  surface changes).
  **Verify:** route identity purpose for `*.fc04.*.compile` is minting;
  receipt/R1 tests updated; `Route_authority.lookup` enrolls exactly the honest
  implementation total after FL-W4-01.
  **Breaks:** any consumer assuming all family routes are Spending.
  **Evidence (`4df8a11b2`):** one production cell-purpose registry assigns
  Minting to FC04 and Spending to all other frozen cells. The production seam
  checks all 36 enrolled route identities.

- [x] **FL-W1-02 — `emit_l4_facts` seals R3 with route purpose**
  **Owner:** controller
  **Finding:** FL-H03
  **Work:** Replace `purpose_spending` constant with purpose from the enrolled
  route identity (or cell table). FC04 vectors must seal as minting.
  **Files:** `test/family/emit_l4_facts.ml`
  **Verify:** the R3 seam rejects Spending for FC04 and accepts Minting; do not
  run the old production emitter.
  **Breaks:** none externally; regenerates fact digests.
  **Evidence (`4df8a11b2`):** vector sealing takes purpose from the accepted
  route receipt. `emit_l4_facts.exe` builds. No L4 facts were rebuilt.

- [x] **FL-W1-03 — Align required_purpose / frozen R3 purpose checks**
  **Owner:** controller
  **Finding:** FL-H03
  **Work:** Replace the partial purpose table with a complete per-cell
  requirement: FC04 requires minting and every other FC00–FC07 cell requires
  spending. Update `receipt_r3_test_seam.ml.inc` purpose tests for all cells.
  **Verify:** `dune exec test/family/test_receipt_r3.exe` green.
  **Breaks:** tests that assumed FC04 Spending.
  **Evidence (`4df8a11b2`):** R3 uses the production cell-purpose registry for
  every frozen cell; all correct complete sets pass; FC01 Minting and FC04
  Spending mutants fail with `Purpose_mismatch`. R3 13/13, D3 input 10/10,
  and R5 6/6 pass.

- [ ] **FL-W1-04 — AdaBasic / CardaLog FC04 purpose surface honesty**
  **Owner:** AdaBasic + CardaLog lanes
  **Finding:** FL-H03
  **Work:** If the language has an explicit purpose keyword (or WITH SCRIPT AS
  MINTING / equivalent), state minting in the FC04 port. If not, STATUS must
  say “purpose implied by residual mint legs + backend Minting gate.”
  **Verify:** portfolio mint vectors still green; STATUS accurate.
  **Breaks:** source text only.

- [ ] **FL-W1-05 — Carry corrected purpose into the real L4 rebuild**
  **Owner:** controller
  **Depends:** FL-W1-01 … FL-W1-03
  **Work:** Complete FL-W-1-02…05 using the corrected enrolled identity. Never
  run the old synthetic path as an intermediate “refresh.”
  **Verify:** after exact independent route runs and cleared review, FC04 facts
  bind Minting and the other cells bind their required purposes; only then may
  completeness report the accepted L4 distribution.
  **Breaks:** review digests change (expected).

---

## Wave 2 — Diagnostic APIs (FE + harness)

- [ ] **FL-W2-01 — Make Karda `compile_located` natively structured**
  **Owner:** Karda lane
  **Finding:** FL-H00 / L2-D003
  **Work:** Carry filename, codes, phases, and spans structurally from Syntax,
  Typed, migration, narrowing, and residual paths into the existing additive
  `compile_located : compile_outcome` API. Keep the established
  `compile_auto` return/exception contract for installed callers and deprecate
  it for new diagnostic consumers; do not change its type in place.
  **Verify:** `make test-karda`; family portfolio; `compile_located` no longer
  recovers spans from strings; DEFECTS L2-D003 marked closed with evidence.
  **Breaks:** none in this step. A later removal or type change for
  `compile_auto` needs separate explicit approval.

- [ ] **FL-W2-02 — Delete Karda span-from-message salvage**
  **Owner:** Karda lane
  **Depends:** FL-W2-01
  **Work:** Remove string parsing in `compile_located` once spans are native.
  **Verify:** located garbage/checker probes still Located; no regex/span
  recovery helpers remain for success path.
  **Breaks:** none beyond FL-W2-01.

- [ ] **FL-W2-03 — Make CardaLog public `compile` total and structured**
  **Owner:** CardaLog lane
  **Finding:** FL-H00
  **Work:** Preserve the existing `compile_outcome` return type, but replace
  every controlled `invalid_arg` parse/type/route escape with structured
  `Diagnostic.t` outcomes carrying native codes, origins, and spans. Delete
  the emitter wrapper that catches the exception and invents `CLOG-CHECK` at
  `1:1`.
  **Verify:** `make test-cardalog`; malformed typed and residual sources return
  no artifacts plus located diagnostics; CLI exact stderr agrees with the
  library outcome; family portfolio remains green.
  **Breaks:** no type break; controlled-error exception behavior and exact
  diagnostics change intentionally.

- [ ] **FL-W2-04 — CardaLog Horn primary spans**
  **Owner:** CardaLog lane
  **Finding:** FL-H05
  **Work:** Typed Horn invalid / semantic failures must attach real
  line/column primaries (not forced `1:1`). Ensure `--family-diagnostic` and
  `emit_l4_facts` invalid probes pick them up.
  **Verify:** re-emit L4 facts; CardaLog typed ports no longer dominate the
  coarse `1:1` span set; portfolio green.
  **Breaks:** diagnostic JSON spans change (L4 re-seal).

- [ ] **FL-W2-05 — Diagnostic `origin` honesty by route**
  **Owner:** all FE lanes + controller harness note
  **Finding:** FL-H04
  **Work:** Audit each route instead of assuming one four-language defect.
  Preserve PasCard's Parser/Typing/Lowering distinctions. Fix AdaBasic checker
  errors mislabeled Parser, Karda's inconsistent Typing/Parser mapping, and
  any CardaLog wrapper-obscured origin. Keep parser probes filtered by Parser.
  Update `emit_cell_evidence.ml` comments with the exact remaining boundary.
  **Verify:** checker probe with origin filter still Located; optional new
  probe asserts origin ≠ Parser for semantic cases.
  **Breaks:** any tool depending on mislabelled Parser origins.

- [ ] **FL-W2-06 — CardaLog residual whitespace diagnostic polish**
  **Owner:** CardaLog lane
  **Finding:** FL-M06
  **Work:** Whitespace-only signer-count token → located `CLOG-RESIDUAL-SC`
  (or equivalent), not bare backend `Invalid_argument`.
  **Verify:** focused residual negative; fail-closed unchanged.
  **Breaks:** none.

- [ ] **FL-W2-07 — Karda ASSERT edge diagnostic surface**
  **Owner:** Karda lane
  **Finding:** FL-M06
  **Work:** Malformed `ASSERT … IN SIGNERS` reports vector-surface (or
  unified) diagnostics consistently after table retirement.
  **Verify:** focused negatives; no table-dialect revival.
  **Breaks:** message/code text only.

---

## Wave 3 — Baseline measurement and shape honesty

- [ ] **FL-W3-00 — Measure comparable serialized size and execution cost**
  **Owner:** controller harness; FE lanes only for route-specific adapters
  **Finding:** correction to FL-H01
  **Work:** For every programme in the table, capture pretty and compact text,
  raw and validated Flat, double-CBOR, and PluC CPU/memory against the exact same
  retained context, tool version, ledger era, and cost-model digest. Use typed
  unavailable states when an axis cannot be observed. Do not rank product
  work by pretty text alone.
  **Verify:** cross-language table has provenance-complete facts; changing a
  context/tool/cost-model identity fails the comparison; at least one killed
  mutant proves each measured axis is read.
  **Breaks:** evidence schema/roots may change.

**Future optimization candidate classes only:** these are not current targets.
Replace text proxies with FL-W3-00 measurements before preparing a separate
optimization goal or reviewed exception packet.

| Programme class | AdaBasic reference (baseline) | Soft target for all four |
|-----------------|-------------------------------|---------------------------|
| Always-accept / single-signer gift / refund / cancel | ~800–3,000 pretty | within ~2× of AdaBasic unless STATUS stamps flagship |
| Multi-leg vault claim | ~50k | within ~2× of AdaBasic or stamped |
| Multisig threshold | ~6.4k residual vs ~58–61k flagship | STATUS must say which route is product |

Grammar-first constraint: **do not** reopen scanner-only compile for family
ports (L2-D001 / W10-D009).

- [!] **FL-W3-01 — Karda lightweight lowering for FC00 (deferred)**
  **Owner:** Karda lane
  **Finding:** FL-H01
  **Work:** Do not implement under the current coverage goal. After acceptance,
  consider a true-to-form compact lowering using measured Flat/CBOR/ExUnits.
  **Verify:** future separate goal, portfolio vectors, and reviewed roots.
  **Breaks:** artifact bytes / digests.

- [!] **FL-W3-02 — Karda lightweight lowering for FC01 refund (deferred)**
  **Owner:** Karda lane
  **Finding:** FL-H01
  **Work:** Future measured optimization candidate; no current FE edit.
  **Verify:** future separate goal and reviewed retained vectors.
  **Breaks:** artifacts.

- [!] **FL-W3-03 — Karda lightweight lowering for FC05 cancel (deferred)**
  **Owner:** Karda lane
  **Finding:** FL-H01
  **Work:** Future measured optimization candidate; no current FE edit.
  **Verify:** future separate goal and reviewed retained vectors.
  **Breaks:** artifacts.

- [!] **FL-W3-04 — Karda lightweight lowering for FC07 gift (deferred)**
  **Owner:** Karda lane
  **Finding:** FL-H01
  **Work:** Future measured optimization candidate; no current FE edit.
  **Verify:** future separate goal and reviewed retained vectors.
  **Breaks:** artifacts.

- [!] **FL-W3-05 — CardaLog compact FC07 gift route (deferred)**
  **Owner:** CardaLog lane
  **Finding:** FL-H01 / FL-M02
  **Work:** Stamp current pretty-UPLC shape now. Defer route changes until the
  measured optimization boundary is authorized.
  **Verify:** current STATUS honesty; future separate-goal vectors and review.
  **Breaks:** source + artifacts.

- [!] **FL-W3-06 — PasCard FC05 claim lowering decision (deferred)**
  **Owner:** PasCard lane
  **Finding:** FL-H01 / FL-L02
  **Work:** Stamp the current pretty-UPLC shape now. Defer any route change
  until comparable on-chain measurements and a separate accepted goal exist.
  **Verify:** current STATUS honesty; future separate-goal vectors and review.
  **Breaks:** possible artifact change if (a).

- [ ] **FL-W3-07 — PasCard / Karda FC03 flagship vs residual STATUS**
  **Owner:** PasCard + Karda lanes
  **Finding:** FL-H01
  **Work:** Document pretty-UPLC shape: current AdaBasic/CardaLog residual
  (~6.4k) vs PasCard/Karda typed routes (~58–61k). Correct stale Karda comments
  that cite 61,848 vs 5,722. Do not call this measured cost.
  **Verify:** STATUS + portfolio; no false “optimized” claim.
  **Breaks:** none if docs-only.

- [ ] **FL-W3-08 — Close or stamp L3-D001 for FC01 claim**
  **Owner:** all FE lanes + controller test pin
  **Finding:** FL-H02
  **Work:** Stamp the output-level fact that all four normalized artifacts are
  identical. Do not infer identical internal control flow from the digest.
  Independent lowering is a deferred optimization/design task.
  **Verify:** pin list and STATUS match reality; DEFECTS L3-D001 is narrowed
  without a false independence claim.
  **Breaks:** documentation/test description only.

- [ ] **FL-W3-09 — Measurement provenance and baseline pins**
  **Owner:** controller
  **Depends:** FL-W3-00
  **Work:** Pin the exact measurement provenance and current baselines. Pretty
  text can be a compiler-shape guard but cannot stand in for serialized size or
  ExUnits. Do not introduce optimization ceilings in this goal.
  **Verify:** a changed context, tool, cost model, or measured artifact fails
  or forces explicit evidence regeneration.
  **Breaks:** none.

- [ ] **FL-W3-10 — Independent re-review after FE/artifact changes**
  **Owner:** cleared reviewer outside the implementation/emitter workstream
  **Depends:** all landed frozen-policy, purpose, topology, diagnostic, and
  artifact changes
  **Work:** Re-read changed sources against SPEC, rerun exact retained vectors,
  review artifact and measurement roots, and sign only the reviewed bytes.
  Cursor/GLM/controller must not self-sign or mechanically carry old verdicts.
  **Verify:** changed roots remain below L4 until the new review is present;
  stale-review and borrowed-review mutants fail.
  **Breaks:** none; this preserves the qualification law.

---

## Wave 4 — Census topology (controller)

Complete FL-W4-01 before FL-W-1-02 emits any publication fact.

- [~] **FL-W4-01 — Resolve FC01 `port` (L3-D002)**
  **Owner:** controller (+ FE if sources rename)
  **Finding:** FL-M01
  **Decision:** **(A)** Declare third variant `port` (inventory 36→40 implementations;
  cell count stays 32; FC01 cells demoted to L0 until port source review exists).
  **Work:** topology manifest + checker gates landed; port implementation rows
  honest at L0 (`no accepted source review`); claim/refund semantic mismatches
  preserved. FE lane work still required for port evidence and semantic fixes.
  **Verify:** no “measured but undeclared” notes; `--audit` green; 40 impl set.
  **Breaks:** census shape (expected).
  **Evidence (controller partial):** manifest FC01 claim/refund/port source stems
  no longer borrow FC00/showcase paths; `implementation_total=40`; audit PASS
  with derived cell boundary `L0=12,L2=20`. Commit `7dce4ca59` replaces stale
  positional claims with checked `[source_id, role]` bindings and requires
  unique canonical ownership plus bound evidence for all 40 implementations.

- [x] **FL-W4-02 — Do not substitute FC05 source stems for action dispatch**
  **Owner:** controller
  **Finding:** related to L3-D002 note on FC05
  **Work:** After FL-W-1-09, make the topology describe the real frozen
  claim/cancel action dispatch. Two independently compiled stems are not an
  accepted substitute. A different architecture requires an explicit reviewed
  change to the governing goal.
  **Verify:** executable unknown-action rejection is load-bearing in promotion;
  deleting either branch or dispatch test demotes the cell.
  **Breaks:** old two-stem qualification logic is retired.
  **Closure evidence (independently re-audited 2026-08-30):** promotion selects
  only the exact enrolled `action-dispatch` path and requires exactly one such
  role. PasCard `vault.pascard`, AdaBasic `port.abas`, Karda `port.karda`, and
  CardaLog `dispatch.clog` execute all 13 FC05 semantic cases plus six ABI
  cases, including unknown-action rejection, through the public combined
  route. Relabeled split-source and duplicate-dispatch mutants fail with
  `IMPLEMENTATION-SOURCE-DISPATCH`. All four exact suites pass 9/9; this
  closes topology substitution only and does not promote any cell above L0.

---

## Wave 5 — Polish / optional

- [x] **FL-W5-01 — Optional family diagnostic code vocabulary table**
  **Owner:** controller
  **Finding:** FL-L01
  **Work:** Document closed per-language invalid-route codes in FAMILY docs,
  or harmonize to one family-wide code with language_id field (breaking).
  **Verify:** docs or tests pin vocabulary.
  **Breaks:** only if codes are unified.
  **Closure evidence (2026-08-30):** `EXPOSE.md` preserves the four native
  invalid-source code vocabularies instead of performing a breaking rename.
  It also identifies `CLOG-CHECK` as wrapper-generated debt under Wave 2 and
  distinguishes the schema seam from executable CLI parity.

- [x] **FL-W5-02 — EXPOSE “how to read L4” section**
  **Owner:** controller
  **Work:** Short section: L4 is an internal evidence level earned only from
  exact route-bound publication facts; it is not an external product release
  and does not imply equal serialized size, ExUnits, or IR. Point here.
  **Verify:** EXPOSE links this dossier.
  **Breaks:** none.
  **Closure evidence (2026-08-30):** the expose defines L4 as internal,
  exact-route-bound D1/D2/D3 publication evidence and states that it is not a
  release, equal IR/size/ExUnits claim, or general language-completeness claim.
  It links this checklist as the acceptance authority.

- [x] **FL-W5-03 — Shared-example vs family-port disclaimer**
  **Owner:** controller
  **Finding:** FL-L03
  **Work:** One sentence in PORTFOLIO or EXPOSE.
  **Verify:** present.
  **Breaks:** none.
  **Closure evidence (2026-08-30):** `EXPOSE.md` now states that shared
  examples and showcases are discovery/regression inputs and cannot
  substitute for one of the 40 enrolled family routes.

- [~] **FL-W5-04 — Remove forbidden trailer from baseline history**
  **Owner:** controller, only with explicit user approval
  **Finding:** FL-M08
  **Work:** `70fb4c89` contains a forbidden `Co-authored-by: Cursor` trailer.
  Do not add any new attribution trailer. Rewriting the old commit is
  destructive history work, so request explicit approval before doing it and
  never force-push.
  **Verify:** approved rewritten history has no attribution trailer; otherwise
  record the unresolved historical exception without changing history.
  **Breaks:** commit IDs if approved.

---

## Wave 6 — Credible language completeness and ancestor ergonomics

Start this wave after the corrected FC00–FC07/L4 boundary, except for the
route, binding, diagnostic, bound, purpose, and canonical-ABI work already
promoted to FL-W-1-12…15. H12 is one such pre-D123 CardaLog canonical/ABI
repair after `CL-H12-01` approval. It does not lift the Wave 6 freeze. H03 and
H05 implementation remain frozen until the corrected boundary. “Complete”
here means a coherent smart-contract language whose supported checked
constructs lower to UPLC. It does not mean unrestricted or ISO-complete
host-language compatibility.

- [ ] **FL-W6-01 — Adopt shared binding, literal, and numeric laws**
  **Owner:** language-family design + all four FE lanes
  **Work:** Identifiers denote declared bindings; quoted literals denote
  values; unknown identifiers are located errors. Use arbitrary-precision
  `Integer` through checked lowering. Make `Lovelace`, `PosixTime`, and
  `Quantity` nominal integer types. Do not add binary floating point. If a
  real contract use-case requires decimals, specify deterministic
  `Decimal<scale>`/`Fixed<scale>` over scaled integers with explicit rounding
  and conversion.
  Define `Text` and `ByteString` as distinct checked types. Chain hashes,
  keys, policy IDs, transaction IDs, and opaque digests are nominal
  ByteString-backed types. No implicit Text/bytes conversion is permitted;
  UTF-8 encode/decode must be explicit and target-supported.
  **Verify:** cross-language type-law tests, exact-width chain-literal tests,
  overflow/range diagnostics before host conversion, and source migrations.
  **Breaks:** strict unknown-name behavior and mandatory nominal conversions
  require approved versioned migration.

- [ ] **FL-W6-02 — Make PasCard a credible bounded Pascal**
  **Owner:** PasCard lane
  **Work:** Finish general scalar constants, lexical bindings, local immutable
  values, `if`/exhaustive `case`, pure typed nonrecursive functions, bounded
  List/Set/Map, Option/variants/records, and bounded `for`. Add pure
  procedures with explicit `in`/`out` modes only after functions, with no
  aliasing or hidden state. Remove active reliance on the retired legacy
  parser/compiler.
  **Verify:** every advertised construct has parse, check, lower, retained
  positive/negative evaluation, map, and bound evidence through one current
  route.
  **Breaks:** default language-version and bare-name migration need approval.

- [ ] **FL-W6-03 — Lower AdaBasic's existing checked core**
  **Owner:** AdaBasic lane
  **Work:** Compile checked constants, functions, records, enums, Constr,
  bounded lists, local `DIM` bindings/rebinding, `IF`, `SELECT`, `FOR EACH`,
  `WITH`, and `MATCH` without exact-shape or contract-name dispatch. Preserve
  its readable Ada/BASIC spirit and existing bans on jumps, implicit
  conversion, global state, float, and unbounded loops. First close the
  current semantic contradiction: `Basic_check` permits a second assignment
  to `DIM`, while `Basic_eval` rejects it with
  `ABAS-EVAL-SECOND-ASSIGNMENT`. The authoritative dossier specifies pure
  functions with source-level local rebinding lowered to SSA
  (`dossier/08-ADABASIC-LANGUAGE-PLAN.md:249-263,370-391`). Implement that
  design unless the user explicitly approves the alternative breaking
  single-assignment language rule. Track definite assignment separately from
  compiler-internal SSA versions.
  Require `END IF` for inline and block conditionals; the approved source rule
  has no optional terminator form.
  **Verify:** checked-core feature matrix is generated from end-to-end tests;
  reference evaluator and retained UPLC agree on positive and negative cases,
  including use-before-assignment, mutually exclusive branches, loop-carried
  rebinding, and source-rebinding-to-SSA behavior selected by the approved
  decision.
  **Breaks:** general lowering changes artifact bytes and costs even when the
  source API stays compatible.

- [ ] **FL-W6-04 — Complete Karda's immutable array core**
  **Owner:** Karda lane
  **Work:** Lower all operations already accepted by the checker, starting
  with keyed lookup/Option and Boolean reductions, then bounded scan,
  alignment, grouping, joins, keyed axes, and sparse `Value` algebra. Keep
  canonical array syntax; do not revive the retired SQL/table dialect. Use
  named array expressions instead of procedures and explicit nominal chain
  constructors instead of context-sensitive strings.
  **Verify:** checker/Array-IR/lowering capability sets match; shape and bound
  errors are located; no CLI specialization replaces source operands.
  **Breaks:** add a result-returning API and deprecate `compile_auto`; do not
  change its installed return type in place without approval.

- [ ] **FL-W6-05 — Generalize CardaLog to finite typed Datalog**
  **Owner:** CardaLog lane
  **Direction:** user-resolved. Build a generic directly specialized finite
  checked-Horn compiler, not an on-chain rule engine and not an exact-template
  recognizer. No separate H03 approval is required. Implementation stays
  frozen until the corrected D123/L4 boundary.
  **First slice:** through the existing Syntax/Checked/Planner pipeline, lower
  arbitrary admitted names, multiple acyclic atomic rules, planner-scheduled
  positive goals, ground lower-stratum NAF, source/derived Set, extensional
  source Bag, H05 operators, and the current exact bounded Count/Sum forms.
  Root one Set `det`/`semidet` program at `?- entry().`. Refuse compound terms,
  positive recursion, derived Bag, and arbitrary query enumeration. Require an
  additive external nonnegative bound for every relation through
  `compile_finite_structured` and explicit `cardalog compile --finite`. Reuse
  H11 structured ownership, one CPS/backend call, atomic five-output
  publication, canonical V3 Spending ABI, and used-only reserved relations.
  Keep generic `tx_output` Set/deduplication semantics distinct from H12's
  Bag/list outputs sum.
  **Later slices:** derived Bag materialization and explicit bounded closure
  remain open after the first slice. Inline source-bound syntax is a separate
  ergonomic change, not part of the first external-bounds route.
  **Verify:** reference and the same compiled artifact agree; source constants,
  names, and rule layouts are not template selectors; all relations pass
  `N`/`N+1` and sufficient-prefix-plus-over-bound-tail tests; malformed V3
  shapes, all five wrong purposes, forged evidence, and no-write-on-failure
  mutants pass.
  **Breaks:** `CL-H05-01` approves the installed operator/unification API that
  must land first. Inline bound fields and replacement of a default compile
  route each require later explicit approval. The additive external-bounds
  H03 route itself does not.

- [ ] **FL-W6-06 — Add locked Data schemas and bounded collections**
  **Owner:** kernel/backend + all four FE lanes
  **Work:** Define target-neutral checked schemas for records, variants,
  Option, lists, maps/sets, and Plutus `Data`/`Constr`, with exact constructor
  tags, field order, decoder errors, and size bounds. Share semantic laws but
  keep ancestor-appropriate syntax. Prefer named records to positional tuples
  in audit-facing contract data.
  **Verify:** round-trip/schema mutants, wrong-tag/arity/type negatives,
  boundary/overflow tests, same-artifact evaluation across data values, and
  blueprint/source-map evidence.
  **Breaks:** locked layouts and mandatory bounds are reviewed artifact/ABI
  changes.

- [ ] **FL-W6-07 — Add static modules and target-neutral pure reuse**
  **Owner:** language-family design + all FE lanes
  **Work:** Specify deterministic compile-time modules/imports, qualified
  names, acyclic dependency checking, and static linking/inlining. Do not add
  dynamic loading, runtime reflection, filesystem access, or target-dependent
  ambient state. Keep the checked core target-neutral so a later Midnight
  backend can reuse it without weakening the current UPLC V3 contract.
  **Verify:** import-cycle, duplicate/export, determinism, and clean-build
  identity tests; imported pure functions lower like local definitions.
  **Breaks:** new additive surface; package identity becomes part of artifact
  provenance.

- [ ] **FL-W6-08 — Unify structured diagnostics and command ergonomics**
  **Owner:** all FE lanes + shared tooling
  **Work:** Return stable code, severity, filename, exact span, phase/origin,
  related spans, and optional fix-it from parser, checker, lowerer, and
  backend. Provide truthful `parse`, `check`, `compile`, `eval`, `format`,
  `explain`, and `plan` boundaries where they make sense. General `eval` must
  run a retained artifact against the caller-supplied serialized
  `ScriptContext`/purpose arguments; fixed teaching fixtures are not the
  product boundary. Add a small editor protocol only after the structured
  result exists.
  **Verify:** cross-language protocol tests, no span recovery from exception
  text, no compile work hidden in `check`, and CLI/library diagnostic parity.
  **Breaks:** diagnostic text and exit-code consumers may need migration;
  preserve stable machine codes where possible.

- [ ] **FL-W6-09 — Publish an executable capability ledger**
  **Owner:** controller + all FE lanes
  **Work:** Generate per-language parse/check/lower/eval capability matrices
  from tests and route manifests. Record documented, parsed, checked,
  host/reference-only, lowered, executable, and public-route-tested status
  separately. Each supported construct needs positive and negative
  public-route evaluation, source-sensitivity mutants, deterministic
  artifact/map evidence, and cost/bound provenance. Mark check-only,
  historical, and deliberate non-goals explicitly. The 76 semantic and 54 ABI
  cases define expected behavior; they count as current four-frontend evidence
  only when the ledger links them to retained artifacts from each enrolled
  public route. Use the per-language acceptance gates in
  `FRESH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md`: no feature reaches
  supported status until parser, checker, language IR, lowerer, public route,
  retained evaluation, maps, malformed-input negatives, and bound/cost
  evidence agree.
  **Verify:** deleting a lowerer or changing a route demotes the corresponding
  capability automatically; prose cannot claim more than the ledger.
  **Breaks:** stale manual capability claims become invalid.

- [!] **FL-W6-10 — Preserve the sensible target boundary**
  **Owner:** language-family design
  **Work:** Keep unrestricted I/O, files, pointers, unsafe reflection,
  dynamic eval/loading, global mutable ledger state, exceptions as non-local
  control flow, binary floating point, unrestricted recursion/search,
  implicit Karda alignment/null, and full ancestor-standard compatibility as
  explicit non-goals. Midnight remains a future backend programme, not an
  excuse to weaken UPLC V3 correctness now.
  **Verify:** STATUS text and negative conformance tests prevent accidental
  claim inflation.
  **Breaks:** none; this defines the product boundary.

- [ ] **FL-W6-11 — Expose one shared cryptographic intrinsic catalogue**
  **Owner:** kernel/backend + all four FE lanes
  **Work:** Define target/version-gated checked intrinsics for SHA2-256,
  SHA3-256, Blake2b-224/256, Ed25519 verification, secp256k1 ECDSA and
  Schnorr verification, supported BLS12-381 operations, and `serialiseData`
  where the selected target provides them. Share types, exact input-length
  laws, failure behavior, availability, and cost provenance while keeping
  ancestor-appropriate source syntax. Lower to existing UPLC builtins; do
  not hand-roll cryptography or replace source operands with host-computed
  constants.
  **Verify:** one positive, wrong-key/signature/digest/point negatives,
  compile-time length diagnostics for static inputs, fail-closed runtime
  malformed inputs, source-sensitivity mutants, public-route retained
  evaluation, and cross-language capability-ledger entries for each exposed
  target intrinsic.
  **Breaks:** additive source surface; target/version availability and any
  emitted artifact/cost changes require normal ABI and evidence review.
  **Fresh target-conformance finding 2026-08-30:** the current AST/text layer
  names official `ReadBit`/`WriteBits` as `testBitByteString` and
  `writeBitByteString`, and models the write operation with one Integer instead
  of the official list of Integer indices. Decide whether to add exact target
  names beside compatibility aliases or perform a versioned migration. Until
  exact arity and retained behavior are tested, do not count this pair as
  exposed UPLC builtin coverage.

- [ ] **FL-W6-12 — Stabilize installed APIs and retire prototype surfaces**
  **Owner:** controller API policy + all four FE lanes
  **Work:** Define one versioned installed facade per language. Preserve an
  existing public record or constructor shape unless the user approves a
  documented break. Move historical parsers, scanner routes, and prototype
  internals out of the product facade before calling a language complete. The
  immediate regression is PasCard `v2_const_decl.elements` becoming `init`.
  Karda and CardaLog also install broad historical/prototype module sets.
  **Verify:** compile and link external clients against only the installed
  packages after `dune build @install`; API-diff tests detect field,
  constructor, module, and result-type drift; deprecated routes cannot own
  current product examples.
  **Breaks:** removing or changing an installed symbol needs explicit user
  approval and a versioned migration packet.
  **PasCard/backend status 2026-08-30:** the dispatch-base `V2_teaching` and
  `Datum_bound` APIs are preserved. Fresh installed-package tests and
  case-insensitive manifest/tree scans prove that `Datum_bound_core`,
  `V2_teaching_core`, `Purpose_gate_names`, PasCard CLI support, and the atomic
  publisher are not installed. Karda, CardaLog, AdaBasic retirement, and the
  versioned four-facade policy remain open, so this row is not closed.

---

## Verification matrix (run after each wave)

| Gate | Command / note |
|------|----------------|
| Census audit | `python3 scripts/test/family/check_family_contract_coverage.py --audit` |
| Census complete | before final review: honest non-L4 distribution; after review: accepted L4 total (36 or updated topology) |
| Portfolio | `make test-family-portfolio` |
| Complete policy vectors | every applicable 76 semantic + 54 ABI case executed against retained FE artifacts |
| Sample parity | `python3 scripts/test/family/check_language_sample_parity.py` |
| Receipt R3 | `dune exec test/family/test_receipt_r3.exe -- -runner sequential` |
| Receipt R5 | `dune exec test/family/test_receipt_r5.exe -- -runner sequential` |
| Evidence canonicality | duplicate-key negative + two-run byte-idempotence |
| Route execution | public parse/check/compile/eval; D1/D2/D3 full route integration; serial/8-worker/clean-checkout identity |
| Route truth | one current owner per enrolled source; malformed-current input cannot compile through fallback; generated support manifest |
| Source truth | relevant operand mutants change behavior/artifact or get a located error; comments and unused bindings do not |
| ABI and bounds | canonical V3 ScriptInfo/Maybe/Bool cases; legacy-shape negatives; boundary and over-bound fail-closed cases |
| Measurement evidence | same context/tool/cost-model raw+validated Flat, double-CBOR, CPU, memory table |
| Lane suites | `make test-{pascard,adabasic,karda,cardalog}` as touched |
| Evidence refresh | use only the corrected exact-route producer; never run the old synthetic emitter |

---

## Suggested execution order (compressed)

1. FL-W-1-00/01/11 — demote, canonicalize, and bind ledger/overlay/authority.
2. FL-W-1-06/08/09/10 — reconcile lanes; repair FC00/FC05/FC06.
3. FL-W-1-07/12…15 — execute the complete frozen semantic/ABI set and close
   route truth, source truth, bounds/purpose, and the approved canonical-V3
   migration.
4. Wave 1, blocking Wave 2 API items, and FL-W4-01 — fix purpose, public
   diagnostics, and topology.
5. FL-W-1-02…04 — execute real public D1→D3 twice and seal exact R3→R5 facts.
6. FL-W-1-05/W3-10 — cleared independent review, then honest L4 promotion.
7. Wave 0 — refresh all manual/generated docs and full sample parity.
8. FL-W3-00/07…09 — record comparable baselines and shape honesty.
9. Wave 5 polish. Keep FL-W3-01…06 deferred to a later accepted optimization
   goal.
10. Wave 6 — complete the ancestor-shaped checked languages after the honest
    portfolio gate; keep its explicit target non-goals.

---

## Tracking

| Field | Value |
|-------|-------|
| Opened | 2026-08-28 |
| Baseline | `70fb4c89` |
| Closed when | WRITEUP §7 acceptance met |
| Related defects | L2-D003, L3-D001, L3-D002, dual Spending ABI, route/source truth, and frozen FC00/FC05/FC06 qualification gaps |
