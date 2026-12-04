# Four languages — frozen historical residual completion record

**Updated:** 2026-08-09 (identity implementation + skeptic wave; W6–W16 frozen)

**Goal:** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)

> **Current qualification boundary (2026-08-30):** this file preserves a
> frozen historical completion record. It is not the live FC00--FC07 status.
> The post-L4 audit rejected the promotion reported at `70fb4c89`. The current
> generated census records **40 L0 implementations**: 29 have a root mismatch
> and 11 have no accepted current source review. Publication is not the only
> remaining gate. Use
> [`FAMILY-CONTRACT-COVERAGE.md`](./FAMILY-CONTRACT-COVERAGE.md),
> [`LANGUAGE-READINESS.md`](./LANGUAGE-READINESS.md), and the
> [post-L4 checklist](../critical-review/four-language-post-l4-audit-2026-08-28/CHECKLIST.md)
> for current evidence.

> **2026-08-14 superseding readiness boundary:** the newer
> [`GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal`](./GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal)
> is open. Its approved breaking decision removes Karda's public tabular
> dialect and requires native array-language replacements before Karda contract
> cells can advance.
>
> **2026-08-16:** that removal is now **implemented and gate-verified**. The
> public Karda route rejects the tabular dialect with the located `KARD-E1008`,
> and no table parser, compiler, or `Table` API remains callable. It was done
> in-controller under explicit user authorization after both offload routes
> failed, so R5's process clauses — independent manager reproduction and a
> fresh Sol xhigh review — remain open. See
> [`karda-no-table-r5-controller-2026-08-16`](../critical-review/karda-no-table-r5-controller-2026-08-16/README.md)
> and the earlier
> [`karda-no-table-r5-2026-08-14`](../critical-review/karda-no-table-r5-2026-08-14/README.md).
>
> **Superseded 2026-08-17/23:** FC00 × Karda has a canonical array-language
> source, and the independent review has promoted all 32 cells to L3. This
> paragraph records the short post-R5 gap; it is not the current state.
>
> Therefore the historical `done` rows below do not claim current 32-cell
> contract coverage.

> **Two completion boundaries:** the historical `GOAL-FOUR-LANGUAGES-COMPLETE.md`
> residual/full-WP boundary remains frozen and closed on its recorded W6–W16
> evidence. The active
> [2026-08-08 source-language identity programme](./GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md)
> is a separate, stricter goal and is **complete at the bounded canonical
> routes recorded below in all four languages**. The
> historical “Goal complete?” answer below applies only to the frozen
> residual/full-WP boundary, not to source-language identity.

## Coverage snapshot — 2026-08-18, recomputed from live HEAD

> **2026-08-23 addendum:** the L0 promotion blocker recorded below has been
> resolved. An independent source review (reviewer `ox-alpha`, entries in
> `test/family/cell_review.json`, method and findings in
> [`../critical-review/ox-alpha-full-codebase-and-family-review-2026-08-23.md`](../critical-review/ox-alpha-full-codebase-and-family-review-2026-08-23.md))
> signed all 40 consulted source stems; all **32 cells now derive L3**
> (declared and machine-derived), capped below L4 only by publication facts.
> The review also fixed a real substrate defect the snapshot's tests had
> missed (`with_datum_field` Maybe-tag branch) and refreshed the stale
> census/parity pins listed in that document.

The 2026-08-14 goal's opening inventory is stale; these are the live numbers.
Corrections first, so the stale text is not read as current:

- "no frontend ports: FC04 one-shot NFT mint and FC06 HTLC" — **both now
  exist in all four languages.** Every FC00–FC07 × 4 cell has a source.
- "partial four-language signer-only ports: FC02, missing message equality" —
  **message equality is implemented**; FC02 is exercised across all four.

Measured today:

| Property | Status | Where enforced |
|----------|--------|----------------|
| Canonical cells with a source | 32/32 | census `source_rows` |
| Cells compiling through their own public `compile` | 32/32 | `test_every_cell_compiles_through_its_own_route` |
| Cells accepted by their own language **grammar** | **32/32** — all four languages complete | `test_cells_accepted_by_the_language_grammar` |
| Contracts where all 4 languages return the same verdict | 8/8 | `test_every_cell_agrees_across_languages` |
| …of which the 4 artifacts are **byte-identical** | **4/8** | `test_family_cells_share_one_backend_artifact` |
| Contracts the vector suite actually discriminates | 8/8 | pinned list in the same test |
| Shared corpus per language | 18/18/18/18 | census, `SHARED-CORPUS-UNEQUAL` |
| Language showcases (legitimately unequal) | 37/10/5/2 | census `showcase_by_language` |
| Cells promoted above L0 | **32/32 at L3** (0/32 in the 2026-08-18 snapshot) | `derive_level` |

The gap between the third row and the last is the whole remaining story. The
substance of L2 (owned route) and L3 (shared semantics) is machine-checked for
every cell. Promotion is blocked on one thing: `derive_level` returns L0
whenever `review_verdict` is absent or `reviewer` is `None`/`"worker"`/`"self"`,
and the controller cannot be its own independent reviewer. No amount of
further controller work moves a cell off L0.

**Corrected 2026-08-18 after independent review.** Two claims in the first
version of this table were overstated, and both corrections make the position
worse rather than better:

1. "32/32 compile through their own public route" is true of the *function*
   and misleading about the *route*. Every public `compile` reaches a residual
   line scanner, before the grammar in AdaBasic and CardaLog and as a fallback
   in PasCard and Karda. Only **4 of 32** cells are accepted by their own
   language grammar, and all four are PasCard. L2-D001 was first recorded as a
   two-cell PasCard defect; the real figure is 28, an under-report by a factor
   of seven, and it now sits at CRIT.
2. "8/8 semantically equivalent across four languages" is vacuous. The four
   frontends lower through the same backend builders and emit **byte-identical**
   UPLC (FC03: sha `74a42ff1ecef1365`, 5722 bytes, ×4). The agreement test
   evaluates one program four times and cannot fail. It is worth keeping as a
   parser-table check — the four keyword tables map to the same backend leg —
   but it is not evidence of semantic equivalence, and I had quoted it as
   though it were. Recorded as L3-D001.

Both are now pinned by tests, so the gap is visible and shrinking it is
measurable rather than assertable.

Two further caveats that belong next to those numbers rather than in a footnote:

1. **`canonical_cells` takes only the alphabetically first source per cell**,
   so FC01 `refund`, FC05 `claim` and the other multi-source contracts sit
   outside the "32/32" figure — 12 of the 44 shared-corpus family files.
2. **Karda's migration guard has two false-positive classes** (independent
   review): a canonical binding named `row` or `constraint` is rejected as
   tabular, and `ASSERT 0011ff IN SIGNERS` is rejected while
   `ASSERT ab11ff IN SIGNERS` is accepted — so the dossier line "valid for any
   credential" is false for the roughly 6-in-16 of hex PKHs that start with a
   digit. Three of five source-consuming Karda CLI routes (`--flagship`,
   `plan`, `audit-normalize`) reach a different error instead of KARD-E1008.

## Current identity-programme status — complete at the bounded canonical boundary

The active identity goal requires each flagship to use its normal located
parser, typed domain representation, and shared backend. The current verified
controller matrix snapshot is: PasCard **430 tests** plus examples (one documented
SC-fixture skip); AdaBasic **408 tests** plus **9 examples**; CardaLog **439
tests** plus **8 examples**; Karda **403 tests** plus **10 examples**; backend
**36** shared source-map decoder, **46** legacy backend, and **20**
residual-SC-fragment tests (**102 total**); family portfolio **13 tests**;
native family identity **4 tests**. These totals are active-programme counts,
not the historical W6–W16 evidence snapshot.

| Language | Status | Active evidence / next blocker |
|----------|--------|--------------------------------|
| **PasCard** | **done** (Gate 2 additive v2 route) | Explicit `--language-version 2` canonical FC01/FC03 enters through the located, case-insensitive Pascal-shaped token/parser route, typed PasCore with `Z.t` integers, and shared residual/backend fragments; default and explicit v1 remain byte-identical. FC03 has user-authored `set of PaymentKeyHash max 3`, `const ... = set(...)`, duplicate normalization, `CountUnique(... bounded 8 in ...)`, real maps, same-artifact +/- evaluation, and eight-worker public determinism. FC03 is **51,436** / **35,206** / map **18,956** / flat **561** / double-CBOR **567**, accept CPU **25,702,708**, memory **109,846**; FC01 is **49,469** / **33,949** / map **19,550** / **562** / **568**, accept CPU **16,906,834**, memory **67,755**. Representative rejecting PluC runs are honestly `Uncosted` after exit 1. FC05 remains the established default-v1 located Menhir -> typed PasCore -> RecoveryVault/shared-backend route, with real maps and retained-artifact Claim/Cancel evidence: **73,991** / **53,731** / map **29,138** / **739** / **745**. Its teaching ScriptContext ABI still represents Claim/Cancel as integer redeemer tags. V2 is intentionally Spending-only (`PASC-P5-E013` otherwise); ISO/general-purpose Pascal completeness is a non-goal and default-v2 migration is approval-gated. |
| **AdaBasic** | **done** (bounded canonical route) | Canonical `compile-contract` FC01/FC03/FC05 uses located case-insensitive BASIC, `Basic_check`, typed BasicCore, and real maps. Same-artifact +/- and eight-worker determinism for all three flagships are pinned. FC01 is **26,063** / **19,255** / map **11,968** / **372** / **378**, CPU **11,591,080**, memory **45,431**; FC03 is **53,186** / **33,366** / map **18,880** / **599** / **605**, CPU **27,172,012**, memory **115,202**. FC05 Claim remains **46,645** / **31,125** / map **18,371** / **578** / **584**; Cancel remains **21,605** / **16,443** / map **10,306** / **312** / **318**. Ordinary `compile/check/eval/cost` remains the characterized legacy route, with actionable canonical routing and byte-identical genuine `PROGRAM` behavior. Canonical-default migration and mandatory `END IF` remain approval-gated compatibility changes, not gate gaps. |
| **CardaLog** | **done** (Gate 4 finite specialization) | Explicit `compile --flagship fc01|fc03|fc05` traverses located Horn syntax, checked finite planning, native FC CPS, and shared backend; CLI/direct maps, same-artifact +/- evidence, and a 24-domain public UPLC/map/mode determinism proof are pinned. FC01 is **38,894** / **28,750** / map **16,473**; Claim **54,229** / **39,435** / map **21,969**; FC05 **72,328** / **52,794** / map **28,808** / **718** / **724**; FC03 **54,448** / **34,628** / map **19,409** / **609** / **615**. Fresh skeptic verdict: satisfied for the explicit bounded routes. A general on-chain stratified Datalog engine is a non-goal; no-flag migration is approval-gated and map-filename policy is a follow-on. |
| **Karda** | **done** (Gate 5 exact specialization) | Typed Array IR drives canonical FC01 projection/mask/reduce, FC03 membership/map/reduce, and FC05 action dispatch. CLI preserves legacy/FC01/FC03 behavior, adds strict `--flagship fc05`, and exposes exact real maps through opt-in `--map-output` with alias/sentinel protection. A 24-domain public proof compares every backend artifact field and decoded named map location. FC01 is **35,394** / **25,250** / map **14,969**; FC03 **55,279** / **35,459** / map **19,690**; FC05 **116,903** / **75,383** / map **38,334**. Fresh skeptic verdict: satisfied for public `Surface.compile_auto` -> validated typed Array IR -> exact specialized residual builders, with no host precompute and same-artifact/maps/bounds/cost/determinism evidence. Generic K/q/SQL is a non-goal; serializer/CLI/package cleanup are follow-ons and legacy-default migration is approval-gated. |

The final bounded controller matrix passed backend **102**, PasCard **430**,
AdaBasic **408**, CardaLog **439**, Karda **403**, family portfolio **13**,
native identity **4**, and every four-language examples target in one run.

The exact active measured envelopes are recorded in the detailed
[language-readiness matrix](./LANGUAGE-READINESS.md). In particular, no active
test total, Class A result, or C01 agreement result above should be read as a
rerun of the historical W6–W16 gates.

Shared substrate through `c24bd95b` provides a fail-closed total Source Map v3
decoder, bounded outer ScriptContext/TxInfo guards, validity-range tag checking,
and an opaque owner-scoped decode-once context. Typed field decoding stays
branch-local. Exact inner validity-range arity remains open because the direct
prototype raised compact A4g-S1 from **49,860** to **51,111**, beyond the
unchanged hard **50,000** ceiling; it was reverted rather than weakening the
gate. Six legacy fixture manifests remain byte-identical.

Orchestration: W6–W16 four-lane glm-lane. The durable W16 implementation is
TIP `c2091a2e`; controller promotion is recorded by `ae9e3d46b`. The
originally cited untracked middle-manager review was not preserved and cannot
be independently audited, so its quoted verdict does not strengthen this
frozen historical record.

---

## Frozen historical W6–W16 residual/full-WP completion record

Evidence: pascard **230** / adabasic **138** / cardalog **106** / karda **128**;
Class A **8/8**; c01-agreement **pass=5**. These figures and claims remain
historical evidence for the frozen residual/full-WP boundary only.

## Phase S — Substrate — **done**

| ID | Status | Evidence |
|----|--------|----------|
| S1–S5 | **done** | Residual SC Data CEK; Constr projection; BE-009+ConstrData; KERN-010 v0; Class A 8/8 |

## PasCard PASC-0…6 — **all done**

W15 surface when-bind + multipath residual; C01/C06 residual SC; list-walk; pluc art; AUDIT-FREEZE.

## AdaBasic ABAS-0…5 — **all done**

Surface+MAP+CLI+C01 residual SC+FOR/Tx.Outputs stand-in residual; AUDIT-FREEZE.

## CardaLog CLOG-0…7 — **all done**

RelCore residual; residual NAF; CLI binary tests; AUDIT-FREEZE.

## Karda KARD-0…6 — **all done**

| WP | Status | Evidence |
|----|--------|----------|
| KARD-0…3 | **done** | Prior waves (surface, lookup, measured residual Constr-row, treasury) |
| KARD-4 | **done** | **W16 worktree** `c2091a2e`: `fusion_source_map_locs` + `compile_bulk_filter_map_*` has `source_map_locs = Some …` (named `filter_keep`/`map_apply`/`acc_add`); test asserts non-skeleton map content; pluc fusion cost |
| KARD-5 | **done** | **W16 worktree** `c2091a2e`: scan residual + `pluc_cost_of_scan_residual` retained in the implementation commit |
| KARD-6 | **done** | AUDIT-FREEZE |

**Recoverable W16 gates:** (a) tip `c2091a2e` was merged; (b) the fusion path
uses `Some (fusion_source_map_locs ~name)`. The former third gate cited an
untracked review that is no longer available; do not represent that review as
durable evidence.

**Honesty:** unbounded recursive multi-column ArrayCore kernels not claimed; residual N≤8 + real fusion locs + pluc costs = GOAL §3.4 residual bar.

## Cross-language — **done**

C01 residual SC suite; Class A 8/8; glm-lane orchestration W6–W16.

## Goal complete? — frozen residual/full-WP boundary only

| Check | State |
|-------|-------|
| All §3 WPs `done` | **yes** |
| Process AC4 (FE via worktree+MM) | **partial durable evidence** — worktree implementation is preserved at `c2091a2e`; the cited MM review is unavailable |
| Anti-theater fusion maps | **yes** (named locs, not length-only skeleton) |
