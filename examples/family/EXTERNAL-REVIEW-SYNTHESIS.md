# External review synthesis — Gemini + ChatGPT (expose package)

**Date:** 2026-08-08  
**Inputs:** Gemini review + ChatGPT review of `family-expose-2026-08-08`  
**Package:** `lode/language-family/packages/family-expose-2026-08-08.zip`  
**Authority for next work:** this synthesis + existing WAVE10/DEFECTS (updated)

---

## 0. Controller verdict (agree / disagree)

| Reviewer claim | Verdict | Notes |
|----------------|---------|-------|
| Architecture (per-language AST → shared Cardano/UPLC) is strong | **Agree** | Both reviewers; matches dossier intent |
| Portfolio green cells mostly exercise 3 residual predicates | **Agree** | FC01/FC05/FC07 path is residual SC legs |
| Residual **line scanners** bypass normal parse/typecheck | **Agree (P0)** | Verified in tree — see §1 |
| Multi-signer / mint / hash gaps are real product gaps | **Agree** | Already W10-D001–D004 |
| “Four languages full completion” overstates maturity | **Agree (docs honesty)** | Readiness still says prototype for several FEs; FOUR-COMPLETE is residual-bar language |
| AdaBasic “uses LINQ” / LINQ ExUnit overhead | **Disagree / misread** | **LINQ is deferred not implemented**; host-fold and residual FOR EACH exist — Gemini conflates |
| CardaLog unbounded NAF risk as product residual | **Partially agree** | Residual NAF is bounded stand-in; forbid path is residual-not-unbounded-Prolog (docs already say) |
| Composite wrapper “rollback / spent UTXO” risk | **Misframed** | On-chain validators don’t partial-commit; issue is **short-circuit of conditions** (semantic), not ledger rollback |
| Karda rigid matrix vs variable UTXO lists | **Partially agree** | SCHEMA/TABLE residual is bounded teaching; vector residual SC is the W8–9 product identity |
| Next milestone ≠ paint N/A cells green | **Strongly agree** | ChatGPT final assessment is the right bar |

**Bottom line (both reviews converge):**  
Keep the architecture. **Do not claim five product-grade languages.**  
**P0 is residual-path integrity through normal FE pipelines**, not more keyword wrappers.

---

## 1. Verified P0 — residual surface scanners (ChatGPT; code-backed)

### Evidence in tree

| File | Hazard |
|------|--------|
| `src/*/residual_sc_surface.ml` | Line-oriented dual parser; early-out before full grammar |
| AdaBasic `ACCEPT`/`REJECT` match arms | **Both ignored** — `REJECT` does not force reject |
| `List.find_map` over legs | **At most one** signer, one deadline, one paid |
| `compile_residual_sc_legs` | Demo API: optional triple of scalar predicates |
| Karda `parse_vector_sc_legs` | Later line **overwrites** earlier same-category leg |

### Concrete miscompilation shapes

```text
REQUIRE HAS_SIGNER alice
REQUIRE HAS_SIGNER bob
REJECT
```

Residual route may compile as **single** `signed_by(alice)` (or bob) and **ignore REJECT**.

```text
require-tx-signed-by alice
require-tx-signed-by bob
```

Cannot mean conjunction of both signers under current `find_map`.

### Required pipeline (ChatGPT — adopt as Wave 11 law)

```text
source
  → normal language parser
  → normal type/mode/shape checker
  → language-typed AST
  → language domain IR
  → shared typed Cardano predicate IR
  → UPLC
```

**Forbidden as product residual path:** second “magic line” parser that bypasses language semantics.

Demo residual scanners may remain **teaching-only** with explicit labels if not deleted immediately — but portfolio “product residual” claims must move off them.

---

## 2. Gemini — useful vs noise

### Keep (aligned with portfolio truth)

- FC03/FC04/FC06 FE drop-out is real.
- Need residual **count / hash / mint purpose** for parity — *after* path integrity.
- Nested case → UPLC size/ExUnits is a real PasCard cost concern.
- CardaLog fact-in-script bloat vs context inject is a real honesty/size topic.

### Discount or correct

| Gemini claim | Correction |
|--------------|------------|
| AdaBasic LINQ host fold | LINQ **not shipped**; residual FOR EACH / VALUE_PAID_TO is the product path; host-fold is teaching |
| Residual IR “cannot express” list walks | Backend **can** (paid fold, vault composite); **FE surface** and **predicate IR** are the bottleneck |
| Composite “rollback spent UTXOs” | Wrong Cardano model; reframe as **incomplete ∧ of legs** / redeemer dispatch |
| Unify surface+core AST as first fix | Secondary to **routing law** and typed predicate IR |

---

## 3. Maturity honesty (ChatGPT)

Rephrase product claims as:

> **CABOL + four experimental frontend views over a shared residual Cardano backend; PasCard furthest; AdaBasic/CardaLog/Karda still proving distinctive semantics.**

Avoid in public review materials:

- “Five completed product languages”
- “Full completion” without residual-bar footnote

`FOUR-COMPLETE-STATUS.md` remains historically true under **residual bars**, not commercial product maturity — annotate when cited in expose packages.

---

## 4. Recommended next milestone (Wave 11 thesis)

**Not:** turn FC03/FC04/FC06 green with more residual_sc_surface keywords.  
**Yes (ChatGPT + controller):**

### W11-A — Residual path integrity (P0)

1. Residual product routes **only** after full FE parse + check.  
2. Reject unknown lines in residual-only demos **or** refuse residual early-out when non-residual keywords present.  
3. `REJECT` / multi-signer / malformed nums → hard errors.  
4. Extend predicate API beyond single optional triple: at least `And` of N `SignedBy`, plus reject terminal.  
5. Permanent −/+ tests for silent-drop cases (ChatGPT examples).

### W11-B — One flagship through normal pipelines (P0/P1)

One **schema-driven, branch-complete** validator (prefer **full vesting claim/refund** or **N-of-M treasury**):

- datum + redeemer dispatch  
- dynamic credentials (not only string literals in residual scanners)  
- all four FEs via **normal** pipelines  
- reproducible vectors, residual_mode honesty, size/cost notes  

### W11-C — Capability unlocks (P1, ordered)

1. Multi-signer **count ≥ N** residual (unlocks FC03 + language differentiation)  
2. Redeemer **bytes/message** residual (unlocks FC02 full)  
3. Hash residual (unlocks FC06) — after ABI decode stable  
4. Mint purpose residual (unlocks FC04) — after purpose semantics  

### W11-D — Cost gates (P1)

Envelopes for size / CPU / memory on residual portfolio — not only “~22KB honesty”.

### Explicitly still deferred

- AdaBasic LINQ product  
- CardaSQL package  
- FE LSP (unless elevated)  
- Painting N/A cells without W11-A  

---

## 5. Answer to Gemini’s focus question

> Which frontend / wave for deeper refactoring?

**Primary focus: residual routing integrity (all FEs), not AdaBasic LINQ and not PasCard case-lowering alone.**

Rationale:

1. ChatGPT’s silent-miscompilation risk is **security-shaped** and **code-verified**.  
2. LINQ is deferred by policy and not the current product residual path.  
3. PasCard case ExUnits matter, but second to correct ∧ of requirements.  
4. Multisig/hash/mint unlocks only after predicates are real IR, not scanners.

**Secondary focus (after W11-A):** N-of-M residual fold (best differentiator across languages), then full vesting claim/refund flagship.

---

## 6. Defect ID mapping (update DEFECTS)

| New ID | Sev | Source | Summary |
|--------|-----|--------|---------|
| **W10-D009** | **CRITICAL** | ChatGPT P0 | Residual surface scanners ignore unknown/malformed lines; may still compile |
| **W10-D010** | **CRITICAL** | ChatGPT P0 | AdaBasic residual path ignores `REJECT` |
| **W10-D011** | **CRITICAL** | ChatGPT P0 | Multi `SignedBy` collapsed by `find_map` / overwrite |
| **W10-D012** | HIGH | ChatGPT | CardaLog residual route without requiring `:- residual_sc` / ignoring rules |
| W10-D001–D004 | HIGH | W10 + both | Message / multisig / mint / hash portfolio gaps |
| W10-D008 | MED | W10 | Datum residual still teaching constants |

Gemini-only “LINQ fusion” → track as **future AdaBasic residual-list fusion** only when LINQ is scheduled; not W11 gate.

---

## 7. What we tell external reviewers next package

1. Acknowledge ChatGPT P0 as accepted engineering debt with D009–D012.  
2. Narrow claim language in EXPOSE/STATUS.  
3. Ship Wave 11-A tests that **fail today** then turn green.  
4. One flagship multi-lang validator through full pipelines.  

---

## 8. Session action items (when user says execute W11)

1. Add −/+ tests for D009–D011 (red).  
2. Fix residual_sc_surface + karda vector legs + residual_sc_pred multi-signer And.  
3. Require residual routes only after parse success or delete early-out for multi-line programs with mixed syntax.  
4. Draft WAVE11-PLAN from §4.  
5. Refresh expose zip after fixes.  

---

*Synthesis by controller after dual external review of Wave 10 expose package.*
