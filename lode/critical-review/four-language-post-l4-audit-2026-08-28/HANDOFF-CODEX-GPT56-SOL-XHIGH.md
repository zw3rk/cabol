# Cursor handoff — GPT-5.6-sol xhigh review processed

**Review route:** cleared Codex subagent · **model:** GPT-5.6-sol ·
**reasoning:** xhigh · **context:** no ZCode, GLM, Qwen, or prior review
context.

**Do not:** edit FE paths in the controller worktree; merge or discard the
PasCard WIP before preserving it; push; invoke ZCode/GLM/Qwen; self-sign L4;
edit `_build_*`; run the old synthetic L4 emitter. Cursor is the approved
alternate executor in isolated FE worktrees for the four exact-binding WOs.

The cleared review rejected parts of the earlier handoff. The main corrections
are now implemented. Continue from the controller commits below. Do not wait
for another external model. Return independent review work to a cleared
GPT-5.6-sol xhigh Codex context.

## Controller commits to retain

| SHA (short) | Subject | Result |
|-------------|---------|--------|
| `4df8a11b2` | Bind family evidence purposes to cell identity. | FC04 is Minting in the production registry and R3/L4 emission path. No L4 rebuild was run. |
| `52b9d4926` | Retire unsafe asynchronous GLM dispatch. | Dispatch is bounded sync only; review failures propagate; automated PASS remains review-pending. |
| `7dce4ca59` | Bind census promotion to explicit source roles. | Correct source bindings; reject borrowed/orphaned evidence; cap incomplete FC05/FC06 at L2; print live counts. |
| `c087eee8e` | Guarantee bounded GLM process-group cleanup. | Future bounded jobs use TERM/KILL escalation and verified group reaping. |
| `d05623927` | Repair PasCard pass-candidate review handoff. | Review prep consumes dispatch metadata and runs tests in the lane cwd. |
| `5fe5ab2af` | Add Codex GPT-5.6-sol xhigh handoff for remediations after PasCard stop. | Reviewed baseline; this file supersedes its original claims. |
| `55df04825` | Fix driver_d3 family-diagnostic stdout/stderr bytes handling. | `@install` typechecks; bytes path still needed executable coverage. |
| `909b4ad9a` | Pin FC03/FC04 four-language accept reds to frozen binding divergence. | Later honesty-downgraded: correlation only. |
| `2c694823e` | Add driver_d3 family-diagnostic byte-path red/green regression. | Executable stdout/stderr bytes + JSON accept/reject coverage. |
| `78dd75b36` | AdaBasic FC03/FC04 exact hex bindings on the public route. | Independently reviewed; all applicable temporary semantic/ABI evidence aligned. |
| `23202c5b3..47ebf5983` | CardaLog FC03/FC04 exact bindings and reviewed follow-ups. | Independently reviewed; nominal typing, diagnostics, unique counting, and all applicable temporary semantic/ABI evidence aligned. |
| `63446b430..243e179c2` | PasCard FC03/FC04 exact bindings and reviewed follow-up. | Independently reviewed; exact decoding, located malformed-literal diagnostics, dynamic FC04 policy, and all applicable temporary semantic/ABI evidence aligned. |
| `674d8246c..a6a62b405` | Karda FC03 exact binding and reviewed scope/diagnostic follow-ups. | FC03 qualifies. FC04 exact authority and residual evidence land, but typed Karda cannot state current-policy mint cardinality, so FC04 remains unqualified. |

CardaLog's current reviewed integration tip is `47ebf5983`; Karda's reviewed
lane tip is `c678e0f16`. FC03 exact bindings now qualify in all four languages.
AdaBasic, CardaLog, and PasCard also qualify FC04. Karda's FC04 retained
artifact aligns with the unchanged frozen vectors, but its source states a
weaker proxy because the typed language lacks current-policy mint selection
and cardinality. It remains unqualified, so no all-language FC04 closure or
promotion is claimed. PasCard's focused controller gate is green. Its broad
`make test-pascard` gate remains red with the same 38 error lines and 13 unique
error IDs as the pinned pre-change baseline; the exact-binding change adds no
error ID.

Branch: `master`. No commit was pushed. Every new commit is trailer-free.
Only the intentional `_build_final/`, `_build_iso/`, `_build_iso2/`, and
`_build_iso3/` directories remain untracked in the controller worktree.

## Verified controller boundary

- Karda integration: `timeout 1200 nix develop -c make test-karda` PASS;
  focused exact-binding suite 9/9 PASS; temporary evidence reproduced at
  SHA-256
  `918ab84da4da1ded724c620c55f74acdd745de2c606d08b7751fb74f1d3b5092`.
- Controller portfolio fixtures now use the approved exact FC03 signer bytes
  and FC04 authority/current-policy bytes (`91d5066a`): family portfolio 27/27
  PASS; native identity 4/4 PASS.
- Current census audit and generated-file check stop at `SOURCE-DIGEST`.
  Current census self-test stops at
  `EVIDENCE-STALE:examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard`.
  This is the honest boundary after the reviewed FE source/artifact root
  changes. Do not replace tracked evidence with the temporary lane emitter.
- Last accepted pre-repair census snapshot: 151 sources, 15 Aiken references,
  40 implementations, 32 cells; declared cells `L0=12,L2=20`;
  implementation distribution `L0=12,L1=0,L2=28,L3=0,L4=0`. These counts are
  historical until exact public D1/D2/D3 evidence is regenerated and reviewed.
- `test_driver_d3` sequential suite: 26/26 PASS, including family-diagnostic
  byte-path accept/reject coverage.
- GLM lane dispatch regression and modified-shell syntax checks: PASS.
- Production purpose test: the 36 enrolled routes are Spending except all
  four FC04 routes, which are Minting.
- Receipt tests: selected production-registry seam PASS; R3 13/13, D3 input
  10/10, and R5 6/6 PASS; `emit_l4_facts.exe` builds.
- Diagnostic protocol evidence remains a schema/test seam. It does not prove
  an exact public CLI route probe.

Known reds outside these focused gates:

- The full `test_receipt_r1a1` suite has one unchanged stale assertion named
  `public empty authority`: it expects zero production authorities while the
  documented production registry contains 36. Project rules require user
  approval before changing a test that appears wrong.

## Corrected frozen-policy boundary

The 28 L2 implementations are not limited to the original Step 4 WO scope:

| Mismatch | Count |
|----------|------:|
| FC01 claim/refund accept | 8 |
| FC02 accept | 4 |
| FC03 accept | 4 |
| FC04 accept | 4 |
| FC07 accept | 4 |
| FC00 malformed ABI fail-open | 3 |
| PasCard FC06 claim accept | 1 |

The existing four `WO-STEP4-*` files cover FC00/FC01/FC02/FC07 only. They omit
all four FC03 cases, all four FC04 cases, and the PasCard FC06 case. Put those
WOs on hold. First diagnose the common input/evaluator/ABI/substrate path for
FC03 and FC04 because all four languages fail the same accepts. Revise the WOs
only after that diagnosis separates controller work from genuine FE defects.

FC05 and FC06 remain incomplete under the frozen topology law:

- AdaBasic FC05 has separate claim/cancel support sources but no shared
  action-dispatch source. CLI validator rejection before source execution is
  not executable unknown-action dispatch.
- PasCard FC06 has a claim source but no refund source. AdaBasic, Karda, and
  CardaLog have separate claim/refund sources. None has the required combined
  action dispatch. A different architecture needs a reviewed decision and
  explicit user acceptance.

`7dce4ca59` makes these gaps load-bearing in census promotion. It does not
claim that FE semantics are repaired.

## Corrected canary record

The two real canaries established a repeated ZCode cancellation and no tip
delta. They did **not** establish clean process-group teardown. Their end
snapshots show orphaned descendants after `timeout` exited:

| Run | Result after timeout |
|-----|----------------------|
| 15:00 (`PG 48979`) | orphaned `zcode-cli` PID 49015 and ZCode child remained |
| 15:32 (`PG 72802`) | orphaned `zcode-cli` PID 72847 and ZCode child remained |

Exact raw logs are preserved under `evidence/glm-pascard-canary-*`.
`evidence/SHA256SUMS` contains 12 file hashes and itself has SHA-256
`339e3d860636c5aa940b2938d632cfec259d5679f1efb1e14e52f0c26ca8292f`.
Commit `c087eee8e` fixes and tests future TERM-resistant process-group cleanup.
The real canaries were not rerun.

## Preserved PasCard WIP — do not commit or merge

Worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard`

- tip: `300b8a71d1f1a2528427a3c42dee96241e967502`
- `test/pascard/dune`: modified, 1158 bytes, SHA-256
  `a406b71c8b429ce54dae110072bbb31ce8cb548f8d5e1a007a390f5865435135`
- `test/pascard/dbg_census.ml`: untracked, 3273 bytes, SHA-256
  `6c175243254db7e5a4de237ce15b6be68c6e85656e04bd5b3cab06050e3f7cc2`

## Cursor continuation order

1. Keep ZCode/GLM/Qwen stopped. Use Cursor only in one isolated FE worktree at
   a time under the approved exact-binding WOs; controller review remains
   mandatory before integration.
2. **Done (controller):** user-approved FC03/FC04 clean-break recorded.
   Substrate (`bb328072b`, strengthened `4500117c8`): `normalize_source_txid`
   + substrate-only Sc_fixture counterfactuals (ledger-shaped other/policy
   bytes). Docs decision `834218c03` ACCEPT. Correlation regression retained;
   **do not claim public-route causation** until FE public routes pass
   unchanged frozen vectors.
3. **FE WOs CLEARED FOR CONDITIONAL DISPATCH (GPT-5.6-sol xhigh):** four
   `WO-FC03-FC04-*-EXACT-BINDINGS.md` strengthened at `a2aa4a7b9`
   (baseline FF + ancestor proof, inline exact hex, TDD/ABI/wrong-purpose,
   lane-local evidence path, public-route-only, PasCard WIP preserve, Karda
   exact FC04 typed ops).
   Each lane must stop if a stated precondition fails. Per the user's earlier
   direction, Cursor may execute these WOs directly in the four isolated
   worktrees without waiting for ZCode/Qwen. This is a scoped execution-route
   exception, not permission for FE edits in the controller worktree and not
   a precedent for later language-family work.
   **AdaBasic is done and integrated at `78dd75b36`:** independent review and
   `timeout 1200 nix develop -c make test-adabasic` passed; lane-local FC03
   and FC04 semantic/ABI evidence is fully aligned (temporary evidence SHA-256
   `24112db318fb2f2e451990262e74f515ff6db6798428f76c6f30216fd20f76a3`).
   **CardaLog is done and integrated at `23202c5b3..47ebf5983`:** independent
   review and `timeout 1200 nix develop -c make test-cardalog` passed; all
   temporary FC03/FC04 semantic and ABI observations align (evidence SHA-256
   `d1241bed6ad060f09bf09615212924a1ec44273b16d6493f16e2edc1772a9275`).
   **PasCard is done and integrated at `63446b430..243e179c2`:** focused
   exact-binding suites and temporary evidence pass; the broad gate retains
   only its pinned pre-existing failures.
   **Karda FC03 and FC04 are done and integrated at
   `674d8246c..a6a62b405` and `349acab49..5dfa9f09b`:** independent
   `make test-karda`, focused 9/9 exact bindings, focused Array-live 17/17,
   portfolio 27/27, and temporary evidence pass. FC04 uses general typed Asset
   projections and generic Array-IR idiom fusion, not an FC04/file recognizer
   or a hardcoded policy. Its 12 semantic + 6 ABI observations align; evidence
   SHA-256 is
   `0447abef5db97a5b2409d3c06c105a1446c6704836ee0c22cafb99917ad731f6`.
4. **Done (controller):** `driver_d3` bytes/string `@install` red fixed and
   covered by family-diagnostic byte-path tests. Do not change the stale
   `public empty authority` test without approval.
5. Execute the four combined FC05/FC06 WOs, one fresh isolated FE worktree at a
   time, beginning with AdaBasic. Keep the frozen action-dispatch and invalid-
   action law; do not accept split source stems as qualification.
6. Then complete purpose, diagnostic API, and topology work before FL-W-1-02…04.
   Run exact public D1/D2/D3 only after those prerequisites. Never rebuild or
   promote L4 from synthetic inputs.
7. Hand each lane tip and the final evidence roots to cleared GPT-5.6-sol xhigh
   review. Do not wait for ZCode, GLM, Qwen, or another external model.

Authority for item status:
`lode/critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md`.
