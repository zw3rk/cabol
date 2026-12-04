# Four-language post-L4 review writeup

**Date:** 2026-08-28
**Baseline commit:** `70fb4c89`
**Languages:** PasCard, AdaBasic, Karda, CardaLog
**Scope:** Family FC00–FC07 ports, public compile surfaces, diagnostics,
publication metadata, census topology, and living documentation.
**Non-scope:** Midnight/ZKIR, Blaster, CABOL host-only work (except where
shared residual/backend fragments drive FE artifact shape).

**Hard premise for remediation:** no external product release has occurred.
The internal L4 promotion at `70fb4c89` is in scope for correction. Public API
breaks, artifact-shape changes, route-profile purpose corrections, and census
variant reshuffles are allowed when they make the product honest. Do not invent
compat shims “just in case.”

**Controlling authority:**
`lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`.
Its frozen policies and L1–L4 definitions override the current census labels.
It also forbids cost-driven lowering until the corrected coverage boundary is
accepted, unless the user accepts a separate reviewed decision packet.

---

## 1. What L4 did and did not buy

### 1.1 Verified foundations (not a level closure)

- Independent signed source-review records exist for all **36** declared
  implementations and **32** cells. They do not prove the complete frozen
  policy or public-route execution by themselves.
- Typed R2→R5, D1→D3, diagnostic, and L4 substrate exists. All four FE CLIs
  expose `--family-diagnostic`. The current L4 emitter does not yet execute
  those enrolled routes, so substrate availability is not L4 publication
  evidence.
- Located parser and checker probes for all four languages (AdaBasic checker
  probe repaired in the L4 closeout).
- Shared ScriptContext vector suite: **no cross-language accept/reject
  disagreements** on the measured family ports.

### 1.2 Still open (honest reading)

The census currently says L4. A source-level trust audit shows that this is not
yet an earned publication claim. At HEAD:

1. The L4 emitter creates synthetic retained payloads and duplicates one
   in-memory compile instead of executing the accepted route twice.
2. `cell_review.json` is non-canonical: repeated emission has accumulated
   duplicate `l4_facts` keys.
3. Pretty-printed UPLC size for the same policy differs by **~10–70×**. This is
   compiler-shape evidence, not a measured on-chain cost ratio.
4. **Lowering independence** (L3-D001) is only partial: FC01 claim still shares
   one backend artifact across all four FEs.
5. **Publication identity** still hardcodes **Spending** purpose for routes that
   the semantic law and (for PasCard) the source declare as **Minting** (FC04).
6. The frozen L3 policy boundary is incomplete: Karda FC00 is a forbidden
   threshold surrogate; FC05 has separate claim/cancel programmes with no
   common action dispatch; FC06 has only the claim path and no refund.
7. **Karda and CardaLog public compile APIs** still raise
   `Invalid_argument` on controlled rejection paths. The evidence emitter
   catches CardaLog exceptions and invents a `CLOG-CHECK` diagnostic at `1:1`.
8. **Living docs and parity manifests** describe inconsistent pre-L4 and
   L4-complete worlds. The generated-doc gate and sample-parity gate both fail.

---

## 2. Evidence methods

| Method | Source |
|--------|--------|
| Frozen level/policy law | `GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal` |
| Vector outcome matrix | `test/family/cell_evidence.json` (12 shared vectors × implementations) |
| Artifact sizes / digests | same file (`artifact_bytes`, `artifact_digest`) |
| L4 invalid-route diagnostics | `test/family/l4_facts_overlay.json` |
| Portfolio / grammar / distinct-artifact pins | `test/family/test_portfolio.ml` |
| Open defect ledger | `examples/family/DEFECTS.md` (L2-D003, L3-D001, L3-D002) |
| Census law | `scripts/test/family/check_family_contract_coverage.py` |
| Sample parity drift | `scripts/test/family/check_language_sample_parity.py` |
| Route purpose | `src/family_evidence/cabol_family_evidence.ml` (`compile_profile` hardcodes `"spending"`) |
| L4 producer trust boundary | `test/family/emit_l4_facts.ml`; R3/R5 contracts in `src/family_evidence/cabol_family_evidence.mli` |
| Duplicate-key audit | `cell_review.json`: 40 entries; key counts `{1:20, 6:20}`; five last-wins facts differ from overlay |
| Generated-doc gate | `check_family_contract_coverage.py --check-generated` → `GENERATED-MANUAL` |

---

## 3. Finding catalogue

Severity is relative to **product honesty and on-chain usability**, not to
census red/green. Everything below is fail-closed on portfolio vectors unless
noted.

Do not double-count catalogue views. FL-H00 widens existing L2-D003; FL-H02 is
L3-D001; FL-M01 is L3-D002; and FL-M06 restates existing residual-audit edges.
FL-H01, FL-M02, FL-M05, and FL-L02 are one artifact-shape/idiom cluster at
different action levels.

### CRITICAL

#### FL-C00 — L4 facts do not attest real production-route executions

**Authority:** the public R3 contract binds retained input/context bytes and an
actual tool outcome; R5 compares two independent runs of one route. The frozen
architecture requires the qualified driver and exact raw receipt bytes.

**Evidence:** `test/family/emit_l4_facts.ml`:

- calls FE libraries in-process, not the enrolled D1/D2/D3 argv route;
- substitutes `"input:" ^ id` and `"context:" ^ id` for retained bytes;
- hardcodes tool name/version/support without observing a tool;
- sets `actual` equal to the hardcoded expected result without executing the
  retained vector;
- inserts fallback source-map JSON and a language-specific blueprint stub;
- compiles once, then seals both R5 generations from the same in-memory
  artifact and constructed observations;
- observes diagnostics through library/test seams rather than the exact
  `--family-diagnostic` stdout/stderr protocol.

**Impact:** R2–R5 types validate internal consistency, but the roots do not
prove that the registered CLI produced the artifacts, diagnostic, contexts, or
outcomes. The consumer has the same trust flaw:
`validate_l4_facts` checks only schema shape and opaque 64-hex roots, and
`derive_level` grants L4 when `route_enrolled=true`. A synthetic fact with
arbitrary roots therefore derives `("L4", "published")`.
`EXPECTED-COMPLETE: L4=36` is a false-green census claim.

**Required correction:** demote the current L4 claim; run each accepted D1
profile twice through D2 in separate generations; consume exact D2 snapshots;
bind real retained input/context bytes and evaluator results; publish/validate
with D3; compare the two independent D3 inputs with R5; then obtain a cleared
review before restoring L4. The census must validate the sealed roots and route
provenance, not only their JSON spelling.

#### FL-C01 — L4 merge is non-idempotent and emits duplicate JSON keys

`merge_review` prepends `l4_facts` without removing an existing field. Current
`cell_review.json` has 140 `l4_facts` keys across 40 accepted entries: 20
entries contain one key and 20 contain six. The file comment still says that
`l4_facts` is absent everywhere.

Different JSON parsers choose different duplicate values. The Python census
silently keeps the last one, so the green audit does not validate a canonical
record. Five decoded AdaBasic ledger facts differ from the current overlay.
The overlay has 44 facts for 36 production authorities; its four undeclared
FC01 `port` entries borrow the claim authority. Fix the merge, reject duplicate
keys at every evidence boundary, bind ledger = overlay = unique authority,
normalize the current file to exactly one key per entry, and add a two-run
byte-idempotence regression before any further evidence regeneration.

#### FL-C02 — Frozen L3 policy coverage is incomplete

The authoritative goal freezes complete policies, not a convenient subset of
vectors:

- FC00 must be unconditional success without a teaching threshold surrogate.
  Karda currently implements a `0-of-1` threshold pipeline.
- FC05 requires claim/cancel action dispatch and executable invalid-action
  rejection. The current claim and cancel stems are independent programmes;
  only FC01 explicitly permits that split.
- FC06 requires claim and refund branches, including deadline/seller checks and
  invalid-action rejection. All four current ports are claim-only.

`CELL_EXPECTATIONS` mirrors the reduced implementation rather than the frozen
law. The reported 76 semantic and 54 ABI cases are not implementation
observations: the 76-case Python oracle is checked against itself, while only
the generic 12-vector suite is run against FE artifacts. Therefore affected
cells are below L3 even before the L4 defects are considered.

**Required correction:** demote first; repair the frozen policies through the
normal FE routes; execute every applicable frozen semantic/ABI case against the
retained artifacts; then rebuild publication evidence.

### HIGH

#### FL-H00 — Karda and CardaLog public compile paths raise

**Authority:** `examples/family/DEFECTS.md` §L2-D003 (OPEN).
**Evidence:** `src/karda/surface.ml` rejection paths raise `Invalid_argument`;
`compile_located` recovers spans from message text. CardaLog
`Surface.compile` also calls `invalid_arg` on controlled typed, parse, and
route failures. `emit_l4_facts.cardalog_compile` catches that exception and
constructs `CLOG-CHECK` at `1:1`.
**Cross-language gap:** PasCard and AdaBasic public routes return
`Compile.compile_outcome` with `Diagnostic.t`.
**Impact:** Callers that forget to catch die; IDEs get no code/severity/span
without salvage.
**Publication note:** Breaking both public compile seams to return diagnostics
is allowed; update pinned exception call sites instead of preserving raises.

#### FL-H01 — Pretty-UPLC shape skew for equivalent policies

Same portfolio vectors, different bytes:

| Programme | PasCard | AdaBasic | CardaLog | Karda |
|-----------|---------|----------|----------|-------|
| FC00 port | 805 | 805 | 805 | **56,182** |
| FC01 refund | 2,960 | 2,960 | 2,960 | **56,184** |
| FC05 cancel | 2,960 | 2,960 | 2,960 | **56,184** |
| FC05 claim | **215,662** | 50,769 | 50,769 | 50,769 |
| FC03 port | **58,789** | 6,416 | 6,416 | 60,816 |
| FC07 port | 2,958 | 2,958 | **56,071** | **56,182** |

**Patterns:**

- **Karda** spells simple signer / always-accept policies as full threshold
  pipelines (`authorized` + membership + `+/ flags` + `count >= N`). See
  `FC00-always-accept/karda/port.karda`, `FC01-vesting/karda/refund.karda`,
  `FC05-vault-claim-cancel/karda/cancel.karda`, `FC07-gift-simple/karda/port.karda`.
- **CardaLog** FC07 uses typed Horn membership rather than a single residual
  signer leg (`FC07-gift-simple/cardalog/port.clog`).
- **PasCard** FC03/FC05 claim go through Canonical v2 / flagship typed routes
  rather than the shared residual leg builder used by AdaBasic/CardaLog.

**Why HIGH:** the table proves a large compiler-output shape difference and can
expose unnecessary lowering machinery. It does **not** prove a 70× on-chain
cost ratio. Cardano charges serialized script bytes and execution units, not the
length of pretty-printed UPLC. Measure Flat/double-CBOR sizes and PluC CPU/memory
on the same retained contexts before choosing or accepting a lowering change.
The current coverage goal permits this baseline measurement, but freezes the
cost-driven lowering change itself.

#### FL-H02 — Lowering independence still partial (L3-D001)

`test_family_cells_share_one_backend_artifact` pins seven contracts as
emitting **different** normalized UPLC across languages. **FC01 is excluded.**

`FC01/*/claim` shares digest `36197883c80a` on all four languages. That proves
no output-level independence for this vector; source inspection suggests the
shared residual template, but digest equality alone does not prove identical
control flow through the compilers. Either bind route/lowering provenance or
state only the output-level fact.

#### FL-H03 — FC04 minting purpose vs Spending-hardcoded publication

| Layer | FC04 purpose |
|-------|--------------|
| Semantic law / SPEC | minting |
| PasCard source | `purpose minting` |
| Karda source | minting (comment + mint legs) |
| AdaBasic / CardaLog | residual mint legs; no explicit purpose keyword |
| Production registry + `emit_l4_facts` R3 seal | **spending** (hardcoded in `compile_profile` / `purpose_spending`) |

Portfolio mint vectors still agree. Publication metadata does **not** record
the policy’s purpose. Fixing this is a registry/emitter change, not a source
rewrite for every language.

#### FL-H04 — Diagnostic `origin` mislabel

`emit_cell_evidence.ml` documents that three surfaces report most rejections as
`Parser` regardless of stage. Checker probes deliberately ignore `origin`.
Tooling that branches on origin will mis-route checker/semantic errors.

#### FL-H05 — CardaLog Horn invalid-source spans are coarse

In `l4_facts_overlay.json`, **7/44** invalid-route diagnostics are `1:1`
spans — all CardaLog typed/Horn ports (`CLOG-CHECK`). Residual CardaLog paths
use `CLOG-RESIDUAL-SC` with better spans. PasCard/AdaBasic/Karda garbage probes
are line-accurate.

### MEDIUM

#### FL-M01 — FC01 census topology (L3-D002)

FC01 ships `claim`, `refund`, and `port` per language. Census declares only
`claim` + `refund`. The datum-bound `port` is measured in evidence but claimed
by no declared implementation. Fix by declaring a third variant (inventory
totals move) or deliberately folding `port` into `claim` with an honesty note.

#### FL-M02 — Idiom vs policy simplicity

Even where vectors agree, source idioms teach different “cost of saying X”:

| Policy | Lightweight (PasCard/AdaBasic) | Heavy (Karda / some CardaLog) |
|--------|--------------------------------|-------------------------------|
| Always-accept | unit residual / `ACCEPT` | 0-of-1 threshold count |
| Gift | single `SignedBy` / `HAS_SIGNER` | threshold or Horn membership |
| Refund / cancel | single signer leg | 1-of-1 threshold |

This is a **language-design** debt, not a vector bug. Prefer lightweight
lowerings that still traverse grammar + checker (do not regress to scanners).

#### FL-M03 — Stale living documentation

| Document | Stale claim at baseline |
|----------|-------------------------|
| `examples/family/EXPOSE.md` | FC02/FC04/FC06 blocked; W10-D001–D004 open |
| `examples/family/DEFECTS.md` C32 block | `L3×32`, “L4 blocked on publication” |
| `test/family/test_portfolio.ml` comments | FC02/FC04/FC06 still “unsupported” while grammar list is 32/32 |
| `lode/GAPS.md` ox-alpha section | “promoted L0→L3; L4 blocked” |
| `test/family/cell_review.json` comment | says `l4_facts` is absent while every accepted entry contains it |
| `lode/language-family/LANGUAGE-READINESS.md` / `FAMILY-CONTRACT-COVERAGE.md` | central level narrative conflicts with live qualification |
| generated family SPEC/STATUS blocks and manual PORTFOLIO prose | mixed L3-blocked and false L4-complete claims |

`--check-generated` currently stops at `GENERATED-MANUAL` for
`examples/family/DEFECTS.md`. The generator also hardcodes “L4 remains blocked”
instead of rendering the live derived level. Review the manual hash before
regeneration; then fix the generator and regenerate all owned targets.

#### FL-M04 — Sample-parity manifest drift

The first error is `recursive_count=44` vs live `48`, but the drift is larger:
public top-level `43` vs live `7`, total `55` vs live `59`, 41 live paths absent
from `human_sources`, and 37 stale paths after examples moved under `legacy/`.
The retained inventory probe and omitted-path records also name moved files.

#### FL-M05 — Karda FC03 cost honesty not generalized

FC03 Karda source/test comments cite stale pretty-UPLC values
(`61,848` vs `5,722`; current evidence is `60,816` vs `6,416`). FC00,
FC01-refund, FC05-cancel, and FC07 have the same artifact-shape pattern without
STATUS notes. These are text-shape facts, not measured cost facts.

#### FL-M06 — Edge diagnostic consistency

- Karda malformed `ASSERT … IN SIGNERS` may report table- vs vector-surface
  diagnostics inconsistently.
- CardaLog whitespace-only signer-count token can hit backend
  `Invalid_argument` instead of `CLOG-RESIDUAL-SC`.

Both fail closed; polish only.

#### FL-M07 — FE worktrees are not based on the post-L4 baseline

All four worktrees are clean, but PasCard/Karda/CardaLog are 57 commits behind
`master`. AdaBasic has 59 master-only commits and two branch-only surface-
retirement commits (`1a9d4310`, `f168619a`). Running new work orders on those
tips would test or merge stale product state; resetting AdaBasic blindly would
lose unintegrated work. Reconcile each lane explicitly before dispatch.

#### FL-M08 — Baseline commit has a forbidden attribution trailer

Commit `70fb4c89` ends with `Co-authored-by: Cursor
<cursoragent@cursor.com>`, contrary to the repository's hard Git rule. Do not
add another trailer. Because removing it rewrites existing history, obtain
explicit approval before rewriting that commit and never force-push it.

### LOW

#### FL-L01 — Per-language invalid-route diagnostic codes

L4 seals different codes (`PASC-P5-E010`, `ABAS-E-UNSUPPORTED-CHAR`,
`KARD-E0000`, `CLOG-CHECK` / `CLOG-RESIDUAL-SC`). Harmonization is optional;
document the closed vocabulary if left intentional.

#### FL-L02 — PasCard FC05 claim shape matches AdaBasic but is ~4× larger

Same three residual-looking requires; flagship/canonical lowering inflates
pretty UPLC. Document deliberate flagship text shape or route claim through the
compact residual builder.

#### FL-L03 — Shared native corpus ≠ family ports

`test_shared_examples_agree_on_vectors` is a separate corpus. Do not cite it as
proof of family-port product parity.

---

## 4. Cross-language discrepancy matrix

| Category | Status at `70fb4c89` |
|----------|----------------------|
| Portfolio accept/reject (12 vectors × policies) | Aligned |
| Complete frozen policies / executable vectors | Not aligned with goal: FC00 Karda, FC05, and FC06 incomplete |
| Pretty UPLC bytes / lowering shape | Divergent (often large); serialized size and ExUnits not measured portfolio-wide |
| Source idiom for simple policies | Divergent |
| Explicit minting purpose (FC04) | Source/law vs registry mismatch |
| Public diagnostic API | Karda and CardaLog raise on controlled rejections |
| Invalid-route span quality | CardaLog wrapper forces Horn failures to `1:1` |
| Diagnostic origin labels | Route-specific mislabelling; emitter wrappers obscure it |
| Census variant coverage (FC01 port) | Measured, undeclared |
| Living docs / sample parity | Stale |

---

## 5. Programme shape (recommended waves)

Breaking changes are allowed. Evidence integrity and frozen-policy correctness
come first. Do not seal roots before the inputs to those roots are correct.

### Wave -1 — Demote and make the records fail-closed (controller)

1. Ignore/retire the current `l4_facts` for level derivation and demote every
   affected cell to its earned level.
2. Make `cell_review.json` canonical and byte-idempotent. Require exactly one
   ledger fact equal to its overlay fact and unique enrolled authority.
3. Make the census reject synthetic roots, borrowed route authorities, and
   duplicate JSON keys.
4. Reconcile the four clean FE worktrees with `master`; preserve and review the
   two AdaBasic-only commits before changing that branch.

### Wave 0 — Repair frozen qualification (FE lanes + controller harness)

1. Replace Karda FC00's 0-of-1 teaching surrogate with normal-route
   unconditional success.
2. Implement the frozen FC05 action dispatch and unknown-action rejection in
   all four languages. Separate claim/cancel stems cannot substitute unless the
   user accepts a reviewed change to the goal.
3. Complete FC06 claim/refund dispatch, deadline/seller checks, and invalid
   action in all four languages.
4. Run every applicable frozen semantic and ABI vector against each retained
   FE artifact. Do not cite a Python oracle's self-test as FE evidence.

### Wave 1 — Fix identity, topology, and diagnostic routes before sealing

1. Set per-cell route purpose (FC04 → minting) and test every cell's purpose.
2. Resolve FC01 `port` without borrowing the claim route authority.
3. Make Karda and CardaLog controlled public compile failures return structured,
   located diagnostics. Remove emitter-invented diagnostic facts.
4. Correct route-specific diagnostic origins.

### Wave 2 — Build real L4 evidence (controller)

1. Execute the enrolled D1→D2→D3 public parse/check/compile/eval route for
   exact checked-in bytes. Capture the atomic artifact bundle and exact
   stdout/stderr.
2. Bind actual retained input/context bytes, tool/environment identity, and
   observed results. Join expected outcomes only after execution.
3. Run two distinct clean generations and the required serial, 8-worker
   parallel, and clean-checkout identity gates. Feed independently observed D3
   inputs to R5.
4. Obtain a fresh cleared review bound to the exact new roots. Only then restore
   L4.

### Wave 3 — Refresh the record (controller)

Refresh DEFECTS/EXPOSE/PORTFOLIO, the central coverage/readiness documents, all
generated SPEC/STATUS blocks, portfolio comments, and the full PasCard parity
inventory. Generated text must state the derived live level, not a hardcoded L3
or L4 claim.

### Wave 4 — Baseline measurement only (controller)

After exact retained contexts exist, record comparable pretty, compact,
validated Flat, double-CBOR, CPU, and memory facts with tool, ledger era, and
cost-model identity. Mark an unavailable axis as unavailable. Do not infer
on-chain cost from pretty text.

The pretty-text skew remains a candidate list for a later optimization goal.
Cost-driven route/lowering changes are **not part of this remediation**. Start
them only after the corrected coverage boundary is accepted or the user accepts
a separate reviewed exception packet.

**Constraint:** keep grammar-first routes (do not reopen L2-D001 / W10-D009
scanner regressions). Any future lowering work must preserve the public grammar
and invalidate/review/re-seal its evidence roots.

---

## 6. Role split (do not regress controller law)

| Work | Owner cwd |
|------|-----------|
| Registry purpose, emitters, census, docs, harness | Controller (`…/cabol`) |
| Karda FC00 policy + compile API | Karda worktree / GLM lane |
| FC05/FC06 semantics | all four isolated worktrees / GLM lanes |
| CardaLog compile API + real spans | CardaLog worktree / GLM lane |
| AdaBasic branch-only surface-retirement commits | audit before lane rebase or recreation |

Default remains: FE package edits in isolated worktrees. User may authorize
controller DIY FE when offload is dead; record the exception.

---

## 7. Acceptance for “post-L4 hardening complete”

Not required for every item, but the programme is complete when:

1. Karda FC00 implements the frozen unconditional policy. FC05 implements real
   action dispatch. FC06 implements claim and refund. All required negative and
   malformed cases execute against retained FE artifacts.
2. FC04 purpose is minting end-to-end. FC01 `port` has an honest topology and
   unique authority.
3. Karda and CardaLog public compile routes return structured diagnostics on
   controlled failures; emitter wrappers do not invent facts.
4. L4 facts come from two real accepted route executions, contain exact
   retained bytes/outcomes, publish through D3, compare through R5, have one
   canonical JSON field per object, and pass a cleared independent review.
5. Serial, 8-worker parallel, and clean-checkout identity gates pass for the
   public routes and atomic artifacts.
6. Docs/parity gates match HEAD and render the derived live level.
7. Comparable Flat/double-CBOR/ExUnit baselines are measured where available,
   with explicit unavailable states elsewhere. No cost optimization is claimed.
8. L3-D001 is honestly narrowed or stamped; L3-D002 is resolved.
9. Family portfolio, complete semantic/ABI execution, census completeness, and
   all touched lane gates remain green.

---

## 8. Related documents

- `examples/family/DEFECTS.md` — L2-D003, L3-D001, L3-D002
- `lode/critical-review/ox-alpha-remediation-checklist-2026-08-23.md` — OX-A07 reopened
- `lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal` — controlling policy and optimization freeze
- `lode/language-family/GOAL-FOUR-LANGUAGES-COMPLETE.md` — programme goal
- `test/family/cell_evidence.json` — machine facts at baseline
- Checklist: [`CHECKLIST.md`](./CHECKLIST.md)
