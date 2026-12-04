# Gemini idiom redesign review — family response

**Date:** 2026-08-07  
**Gemini source (verbatim):** [`../critical-review/gemini-idiom-redesign-2026-08-07.md`](../critical-review/gemini-idiom-redesign-2026-08-07.md)
**Source:** External Gemini design critique (user-forwarded)  
**Baseline today:** residual product-hard + Wave 5 honesty/ergonomics cut  
**Living follow-on:** [`GOAL-WAVE6-IDIOM-SURFACES.md`](./GOAL-WAVE6-IDIOM-SURFACES.md)

---

## 1. Executive response

Gemini is **right on spirit** and **dangerous on residual depth**.

| Gemini claim | Our verdict |
|--------------|-------------|
| Current surfaces under-sell Pascal / BASIC / Datalog / tabular identity | **Agree** — Wave 5 qwen scores already said Karda is a “teaching shell”; PasCard is hybrid |
| Redesign toward Wirth / QBasic / pure Horn / schema+SQL (or K/APL) | **Agree as multi-wave surface program** |
| Vested vault with `GetDatum`, `hasSignedBy`, `TXINFO.PAYOUT_TO`, full Prolog lists/cuts, SQL SELECT | **Disagree as “shipped residual bar now”** — most of that is **host/API theater** until SC predicates + residual lower exist |

**Binding principle (do not break):**

> Idiom sugar is allowed only if every new construct has a **named residual (or host-fold) mode**, and vault demos that need full SC Data walks are gated as **partial / residual-stub** until BE-009 + kernel SC predicates land.

CABOL host remains the COBOL substrate; FE idioms must lower to the **same residual honesty vocabulary** (`lode/language-family/residual/vocabulary.md`).

---

## 2. Per-language: Gemini vs HEAD

### PasCard — “return to Wirthian Pascal”

| Gemini | HEAD | Assessment |
|--------|------|------------|
| `program Name;` `var` `begin…end.` | line-oriented `program` / `let` / `require-*` / `end-case` | Hybrid Lisp/require shell — **spirit shortfall real** |
| `case x of … else … end;` | `case … when … otherwise … end-case` | Close in spirit; **not Wirth punctuation** |
| `:=`, typed enums/records | partial type/schema; no `:=` | Records/variants exist; **assignment/blocks missing** |
| Vault: `GetDatum`, `HasSigned`, `SumOutputsTo` | fixture inject + residual requires | **SC library surface is future** (maps to W5-020/024) |

**Adopt:**
1. Optional **Wirth surface track** (`*.pas` dialect or “strict pascal mode”) alongside residual teaching path.  
2. Desugar to existing Ast (If/Case/Require/Accept/Reject) so residual CEK path stays.  
3. `Accept`/`Reject` keep Pascal keywords with same residual meaning.

**Do not adopt yet as product residual claim:**
- Full `TScriptContext` method suite without residual/host projectors.

### AdaBasic — “QBasic / VB aesthetics”

| Gemini | HEAD | Assessment |
|--------|------|------------|
| `DIM`/`LET`/`END IF`/`NEXT`/`SELECT CASE` | PROGRAM/DIM/REQUIRE/FOR EACH RESIDUAL/IF | Keywords partial; **FOR EACH RESIDUAL ≥ N is residual sugar, not BASIC loop** |
| Line numbers / `SUB Main()` | no SUB, no line numbers | Optional Dartmouth flavor — low priority |
| Vault: `GET_DATUM`, `TXINFO.*` | residual SC outputs + maps | **Needs SC accessor library** |

**Adopt:**
1. Prefer **imperative residual folds**: `FOR EACH Out IN SC.Outputs … NEXT Out` desugars to residual list walk (same UPLC shape as FOR EACH RESIDUAL).  
2. Require `END IF` / `END SELECT` pairs for multi-line blocks.  
3. Keep uppercase verbs; allow `LET` as optional sugar for assign.

**Do not adopt as residual without honesty:**
- Treating `FOR EACH` as host loop that still claims residual.

### CardaLog — “drop FACT/RULE keywords”

| Gemini | HEAD | Assessment |
|--------|------|------------|
| Bare `payment(5).` / `h :- b.` | `FACT`/`RULE`/`THRESHOLD` keywords | **Agree** — FACT/RULE is un-Datalog |
| Goal `:- authorized.` | THRESHOLD / residual sum | Goal form is better spirit |
| Full Prolog `[H\|T]`, cut `!`, unbounded recursion | finite RelCore + residual fold | **Reject as product residual** (reopens unbounded-on-chain / CEK cost) |

**Adopt:**
1. **Parser dual mode:** accept bare Horn *and* legacy FACT/RULE.  
2. Map `:- total(T), T >= N.` to residual threshold path.  
3. Runtime **context facts** (`tx_signed_by/1`, …) only if kernel injects them as finite extensional DB (fixture or residual decode).

**Do not adopt:**
- Unrestricted cut/backtracking as on-chain semantics. Host finite + residual fold remains product bar.

### Karda — “tabular schema / SQL / K-APL”

| Gemini | HEAD | Assessment |
|--------|------|------------|
| Schema + row braces + named CONSTRAINT | TABLE/ROW/THRESHOLD | **Agree** surface is under-specified |
| SQL SELECT/GROUP BY / ASSERT | package Array_core only | SQL is **second surface track** |
| K/APL `+/` vector mask | not present | **Third track** — highest spirit, hardest residual story |

**Adopt (phased):**
1. **Karda-T (tabular):** schema headers + CONSTRAINT SUM(col) ≥ N → residual fold.  
2. **Karda-R (relational sugar):** finite SELECT over **bounded** residual/host tables.  
3. **Karda-K (array):** K-style folds as residual only where each op has primop map + cost bound.

**Do not claim:**
- Full SQL engine or unbounded APL on-chain.

---

## 3. Vested vault demo — honesty matrix

Gemini’s vault is the right **north-star demo**. Map each check to residual readiness:

| Requirement | Residual substrate today | FE surface gap |
|-------------|--------------------------|----------------|
| Datum fields | Constr project partial | typed records (PasCard/AdaBasic) |
| Redeemer action enum | redeemer tag / case | Wirth case / SELECT CASE |
| `hasSignedBy(pkh)` | not residual-complete | SC signatories list residual |
| `validRange.from ≥ deadline` | teaching deadline inject | residual validity interval |
| `valuePaidTo(pkh) ≥ min` | outputs lovelace sum partial | address-filtered residual sum |
| Cancel by custodian only | redeemer+signers | same |

**Demo policy:** ship vault as **staged**:
1. **Teaching host-fold** vault (constants) — all four FEs.  
2. **Fixture-residual** vault (flat inject + residual compares) — warn fixture-residual.  
3. **Residual SC vault** when W6 SC predicates + residual lower land.

Never label stage 1/2 as full Plutus V3 vault product.

---

## 4. Cross-cutting engineering rules

1. **Two-layer FE design:** *Idiom surface* → *Family residual IR* (shared ACCEPT/REJECT/folds/SC predicates) → UPLC.  
2. **Desugar first:** new syntax that only renames existing residual paths is Wave-6; new residual capability is substrate-first.  
3. **Anti-theater checklist** (from Gemini risk):
   - No `GetDatum` without residual/host projector test.  
   - No SQL without boundedness + residual fold evidence.  
   - No Prolog cut as on-chain backtracking claim.  
   - No “idiomatic = product residual” without mode label.  
4. **Migration:** keep current surfaces compiling during dual-parse (no silent break).  
5. **FE law:** worktrees + glm-lane; one grammar change per lane WO.

---

## 5. Recommended program order (Wave 6+)

| Phase | Theme | Why |
|-------|-------|-----|
| **6A** | Shared residual SC predicates (signers, validity, value-to-address) | Unlocks vault honesty for all FEs |
| **6B** | PasCard Wirth dual-parse (blocks, `:=`, `case of`) | Highest product-track spirit ROI |
| **6C** | AdaBasic block pairs + FOR/NEXT residual desugar | Fixes pseudo-SQL residual sugar |
| **6D** | CardaLog bare Horn + goal `:-` | Drops FACT/RULE theater |
| **6E** | Karda schema+CONSTRAINT (tabular); SQL/K later | Fixes text-dump TABLE |
| **6F** | Vested vault staged demos ×4 | Proves comparison table |

Detail: [`GOAL-WAVE6-IDIOM-SURFACES.md`](./GOAL-WAVE6-IDIOM-SURFACES.md).

---

## 6. What we accept from Gemini (summary)

| Accept as design truth | Reject as near-term product residual |
|------------------------|--------------------------------------|
| Surfaces should look like their language families | Full Wirth/SQL/Prolog/K as residual-complete |
| Vault as shared multi-FE showcase | Vault methods without substrate |
| Named constraints / goals over opaque THRESHOLD alone | Unbounded relational/Prolog engines on-chain |
| Explicit types/schemas | Implicit “everything is residual SC” |

---

## 7. Relation to prior work

| Prior | Interaction |
|-------|-------------|
| Product-hard DEF-001…013 | Keep; residual honesty still law |
| Wave 5 residual_mode / fixture warn | **Required** for dual-surface migration |
| Wave 5 W5-027 FE LSP deferral | Idiom surfaces make LSP more valuable later — still deferred |
| qwen spirit scores (PasCard 8, Karda 5) | Gemini agrees; Karda/PasCard punctuation are priority |

---

*This document is the controller answer to the Gemini redesign. Implementation is Wave-6+, not silent HEAD rewrite.*
