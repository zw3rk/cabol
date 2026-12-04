# qwen3.8-max critical review — Tier-12 residual completion

**Model:** qwen3.8-max (Token Plan Singapore)  
**Date:** 2026-08-07  
**Prompt:** `PROMPT-qwen38-t12-compact.md`  
**Status under review:** `TIER12-RESIDUAL-STATUS.md` claim of Tier-1+2 complete  

---

## 1. Verdict

| Closure type | Verdict | Reason |
|---|---:|---|
| Process-closed | Weak / conditional | All listed IDs have some artifact, but several are stubs, teaching slices, skipped cases, or frozen scope. |
| Product-closed | No | No deployable full CABOL-family semantics: Map Value, FOR EACH, script-context depth, bulk parity, cost calibration, and source maps are incomplete. |
| Semantic-closed | No | The admitted AUDIT-FREEZE items are semantic blockers, not polish. |
| “Tier-1+2 complete” claim | Overclaim | Should be downgraded to: “Tier-1+2 residual scaffolding / teaching slice process-closed; semantic closure pending.” |

False-negative stance: where evidence is stub-like, optional, parallel, or uncalibrated, treat as incomplete.

---

## 2. Per-ID review

| ID | Severity | Overclaim | Defect | Done-means vs shipped |
|---|---:|---:|---|---|
| X1 | critical | Y | CABOL Residual_c01 is stamped with language_id=cabol but lacks surface multi-require; host-IF c01_vesting_* remains a parallel path. Stamp is metadata, not semantic closure. | Done means single-source CABOL c01 residual accepted end-to-end. Shipped: stamped artifact with unresolved parallel host path. |
| X2 | high | Y | Teaching TxOut list uses Constr Value, not Plutus Map Value. Fee is still primitive integer lovelace_have. This avoids the hard value/fee semantics. | Done means Tier-2 value/fee handling. Shipped: simplified teaching subset. |
| A1 | high | Y | AdaBasic recursive FOR EACH sum exists, but surface uses REQUIRE SC_OUTPUTS_SUM rather than real keyword iteration over SC.OUTPUTS. The user-facing semantic surface is missing. | Done means AdaBasic can express multi-output sum via true SC output iteration. Shipped: derived requirement / macro-like residual. |
| L2 | high | Y | CardaLog residual covers SC redeemer only. Full script context: outputs, inputs, signers, validity, tx metadata, etc. is not proven. | Done means CardaLog can validate meaningful SC conditions. Shipped: redeemer-only slice. |
| K3 | low | Y | Karda surface exists, but surface alone does not prove Tier-1+2 semantics. Useful syntax milestone only. | Done means Karda language surface accepted. Shipped: surface/parser-level artifact. |
| K4 | medium | Y | Karda CLI exists, but CLI orchestration can hide missing residual depth, SC parity, and backend validation. | Done means Karda pipeline usable. Shipped: CLI wrapper over incomplete semantic substrate. |
| A5 | critical | Y | Blueprint with adabasicStub is not product closure. A stubbed backend cannot certify codegen, execution, or cost behavior. | Done means executable blueprint with real AdaBasic backend. Shipped: blueprint plus stub. |
| L5 | medium | Y | CardaLog pluc costs are present, but not shown calibrated against real Plutus execution or cross-language parity. | Done means validated cost model. Shipped: cost annotations / estimates. |
| X6 | high | Y | Residual_list_rec Z-combinator N=12 exists, while CardaLog bulk is N≤8 and X6 may be SKIP. This is a parity and test-integrity failure. | Done means recursive-list parity across family. Shipped: isolated benchmark with optional escape hatch. |
| P1 | medium | Y | PasCard recursive sum is narrow. It does not prove multi-output value semantics, Map Value handling, fee policy, or bulk parity. | Done means PasCard recursion milestone. Shipped: recursive sum only. |
| K1 | critical | Y | Karda recursive bulk uses flat IData list via Residual_list_rec, not a Constr-row recursive walk. This avoids the actual data shape and traversal semantics. | Done means recursive bulk over realistic Karda/Plutus rows. Shipped: flattened surrogate. |
| K2 | high | Y | Multicol Constr [I key; I lov] is unrolled residual. Fixed unroll is not general recursive multi-column / multi-asset handling. | Done means general multicol residual. Shipped: fixed two-field unroll. |

---

## 3. Cross-language parity gaps

| Dimension | Observed gap | Impact | Severity |
|---|---|---|---:|
| SC depth | CardaLog is redeemer-only; Karda SC residual depth is N/A; AdaBasic uses REQUIRE SC_OUTPUTS_SUM instead of true SC.OUTPUTS iteration. | No language proves the same script-context reasoning depth. | critical |
| CLI | Karda has surface+CLI, but other lanes lack equivalent end-to-end CLI evidence. CLI can pass while backend semantics are stubbed. | False confidence from pipeline success. | high |
| pluc costs | Only CardaLog pluc costs are claimed; no cross-language calibration or execution-budget parity. | Cost claims are not comparable or trustworthy. | high |
| Bulk | X6 N=12, CardaLog bulk N≤8, optional X6 SKIP, K1 uses flat IData list, K2 is unrolled. | Bulk recursion is not semantically comparable across lanes. | critical |
| Value representation | Teaching uses Constr Value, not Plutus Map Value; Map Value decode remains frozen. | Core multi-asset/value semantics unproven. | critical |
| Source maps | CardaLog residual source_map_locs often None. | Residuals are hard to audit, debug, and certify. | high |

---

## 4. Test-theater risks

| Risk | Why it can pass falsely | Required guard |
|---|---|---|
| Optional X6 SKIP | A hard recursion case can be excluded, making bulk coverage look green. | Make X6 mandatory; failure blocks Tier-2 closure. |
| N mismatch | N=12 in one lane and N≤8 in another creates illusion of parity while depth differs. | Enforce one bulk-depth matrix across all lanes. |
| Stub backend | adabasicStub can satisfy blueprint tests without real codegen. | Require non-stub backend hash and execution artifact. |
| Teaching value shape | Constr 0 [I] is easier than Plutus Map Value. Tests avoid Map decode. | Replace teaching tests with Map Value conformance tests. |
| Flat IData bulk | Flat list traversal is easier than Constr-row recursive walk. | Require Karda bulk over real Constr-row structure. |
| Unrolled K2 | Fixed unroll passes without general recursion. | Require parameterized multicol case with unknown column count. |
| source_map_locs None | Missing source locations do not fail tests but destroy auditability. | Make source_map_locs mandatory for residual acceptance. |
| Parallel host-IF path | c01_vesting_* parallel path can diverge from stamped CABOL residual. | Single canonical host-IF path; parallel path deleted or quarantined. |
| Stamp-only identity | language_id=cabol can be present without semantic CABOL behavior. | Identity stamp must be accompanied by surface and residual conformance. |
| Cost annotations without calibration | pluc costs can be printed but not match execution units. | Require cost calibration against Plutus execution traces. |

---

## 5. Substrate gaps: kernel / backend

| Layer | Gap | Consequence |
|---|---|---|
| Kernel | Map Value decode still frozen. | No real multi-asset value semantics. |
| Kernel | FOR EACH sugar over SC.OUTPUTS not closed. | Surface languages cannot express required iteration honestly. |
| Kernel | Value normalization between Constr, Map, and IData is not unified. | Cross-language residual comparisons are unsafe. |
| Kernel | Source map locations optional / often None. | Residuals are not auditable. |
| Kernel | Recursion depth budget not normalized across lanes. | Bulk tests are not comparable. |
| Backend | adabasicStub remains in blueprint path. | Blueprint closure is fake. |
| Backend | Host-IF c01_vesting_* parallel path remains. | CABOL residual is not single-source. |
| Backend | pluc cost model not calibrated. | Cost claims are not execution-grounded. |
| Controller | Acceptance matrix permits SKIP, N/A, and stub evidence. | Process closure can be declared while semantic holes remain. |

---

## 6. Prioritized defects

| ID | Severity | Component | Fix sketch | Lane |
|---|---:|---|---|---|
| DEF-001 | critical | Tier-1+2 completion claim | Retract or qualify “complete”. Replace with “residual scaffolding closed; semantic closure pending”. Block claim on evidence gates. | controller |
| DEF-002 | critical | Map Value decode / FOR EACH | Close AUDIT-FREEZE: implement Plutus Map Value decode and real FOR EACH over SC.OUTPUTS. Add conformance tests. | kernel |
| DEF-003 | critical | X1 host-IF | Remove or converge parallel c01_vesting_* path. Make Residual_c01 single-source with surface multi-require. | backend |
| DEF-004 | critical | Karda bulk | Replace flat IData Residual_list_rec bulk with recursive walk over Constr-row structure. | karda |
| DEF-005 | critical | A5 blueprint | Replace adabasicStub with real backend. Require executable blueprint artifact and backend hash. | backend |
| DEF-006 | high | Value / fee model | Replace teaching Constr-only value path with Map Value cases. Define fee policy beyond integer lovelace_have. | kernel |
| DEF-007 | high | AdaBasic surface | Add true surface keyword path FOR EACH o IN SC.OUTPUTS, not only REQUIRE SC_OUTPUTS_SUM. | adabasic |
| DEF-008 | high | CardaLog script context | Extend L2 from redeemer-only to full SC residual: outputs, inputs, signers, validity, and required tx fields. | cardalog |
| DEF-009 | high | Bulk parity | Enforce common bulk-depth matrix. No optional X6 SKIP. CardaLog must reach required N or defect is open. | controller |
| DEF-010 | high | K2 multicol | Replace fixed unrolled [I key; I lov] with recursive / parameterized multicol residual. | karda |
| DEF-011 | high | pluc cost calibration | Calibrate CardaLog pluc costs against execution traces; publish cost delta report. | backend |
| DEF-012 | medium | Source maps | Require source_map_locs for all residual artifacts; fail if None except explicit waiver. | kernel |
| DEF-013 | medium | PasCard parity | Extend P1 from recursive sum to multi-output value / fee parity cases. | pascard |

---

## 7. Next goal: Phase S first

Phase S = Semantic freeze, evidence hardening, no new features.

| Lane | Phase S objective | Exit evidence |
|---|---|---|
| controller | Freeze completion claim. Enforce evidence matrix. Remove optional SKIP and N/A rows. | Revised milestone status; no Tier-1+2 complete claim. |
| kernel | Map Value decode; inputs list; source_map_locs honesty. | Conformance suite green. |
| backend | Non-stub A5 path when pluc; converge X1 host-IF; pluc calibration. | Artifacts + tests. |
| pascard | P1 product surface recursive + multi-output value cases. | make test-pascard demos. |
| adabasic | FOR EACH o IN SC.OUTPUTS sugar; A5 non-stub when pluc. | make test-adabasic demos. |
| karda | Constr-row recursive bulk (not flat IData); multicol bytes. | make test-karda demos. |
| cardalog | SC outputs residual; X6 bulk N parity. | make test-cardalog demos. |

**Next doc:** `lode/language-family/GOAL-PRODUCT-HARD-PARITY.md` (six-lane /goal).

---

*qwen3.8-max via Token Plan; max_tokens truncated original §7 mid-cell — completed for usability.*
