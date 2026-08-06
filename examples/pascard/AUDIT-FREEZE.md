# PasCard — AUDIT-FREEZE (PASC-6 freeze candidate)

**Status:** freeze **candidate** (not signed off; not a programme goal-complete claim)  
**Lane:** PasCard (`family/pascard-dev`)  
**Date:** 2026-08-06  
**Proposed language version:** `0.1.0-rc1` (runtime still stamps `language_version = "0.0.0"` until freeze is accepted)  
**Re-run evidence:** `make test-pascard`

This document freezes a **reviewable snapshot** of the product FE for external /
cross-lane audit. It is not a full dossier audit pack, LSP, or CIP-57 product
path.

---

## 1. Version freeze proposal

| Field | Candidate value | Notes |
|-------|-----------------|-------|
| `language_id` | `pascard` | Stable; stamped on `Backend_input` / config |
| `language_version` (code today) | `0.0.0` | Skeleton stamp |
| `language_version` (proposed freeze) | `0.1.0-rc1` | Bump only after review sign-off |
| Surface | Line-oriented + Menhir primary | RD fallback residual for edge forms |
| Lower | Host fold + residual `PEq` / `PLte` / `PAdd` | `No_fields`; no TSelect |
| Purpose default | Spending | All six Plutus V3 purposes parse |

**Freeze means:** no silent surface renames of shipped keywords without a
changelog note; negative corpus must stay green; cost-report stub shape
keys remain stable (`ok`, `uplc_chars`, `unit`, …).

---

## 2. Evidence bullets (current HEAD)

1. **Smoke vertical** — `Pascard.compile_smoke` → UPLC artifacts, no Error diags.
2. **Host-fold requires** — `require-eq` / `require-lt` / `lovelace-leq` / value-leq accept+reject.
3. **Residual PEq / PLte** — `Let` + `require-eq var int`, multi-sig threshold (C02).
4. **PASC-1 Constr inject** — `Host_codec` / `Data_project` Claim(amount) + BE-009.
5. **PASC-3 SC surface** — C01/C06 fixtures + `evaluate_validator_with_data`.
6. **PASC-4 residual sum** — fixed-N `PAdd` chain + threshold accept/reject.
7. **PASC-5 maps** — `source_map_v3 = Some`; CLI `--source-map` writes `.uplc.map`.
8. **PASC-5 stubs** — `cost_report_json` + `blueprint_stub_json` (text sizes / CIP-57 shape).
9. **PASC-0 pretty roundtrip** — multi-stmt program parse → pretty → parse (shape).
10. **PASC-6 negative corpus** — ≥50 located parse errors (`test_parse_error_corpus`).

---

## 3. Negative corpus (freeze bar)

| Bucket | Examples | Guard |
|--------|----------|--------|
| Header / program | missing program, bare accept, bad params | `test_parse_error_corpus` |
| Purpose / redeemer | empty, unknown, duplicate | same |
| Schema / type / function | incomplete headers | same |
| Require / if arity | missing operands, unknown keywords | same |
| Case / control junk | bare when, end-case, trailing junk | same |
| Wave-3 extras | dual purpose tokens, bad bound/list/threshold, nested junk | same (≥10 added) |

**Expansion residual:** property/fuzz token streams; stable `PC-PARSE` codes;
golden first-error line dumps.

---

## 4. Artifact / tooling honesty

| Artifact | Status |
|----------|--------|
| UPLC text | shipped |
| Source map v3 skeleton | shipped (`emit_source_map=true`) |
| Cost report | **stub JSON** (`cost_report_json`) — char lengths, not ledger units |
| CIP-57 blueprint | **PasCard stub** (`blueprint_stub_json`); monorepo `Cabol_common.Cip57` needs CABOL surface AST + double-CBOR hex — **not** wired |
| LSP / manifest | not shipped |
| Ledger cost via `pluc` | deferred |

---

## 5. What is *not* claimed

- Full ISO Pascal / complete dossier surface polish.
- Nested Constr encode, unbounded list fold / HeadList.
- Residual programs that decode live ScriptContext Data on-chain.
- Full Class-A `source_map_locs` tables (map skeleton only).
- External audit sign-off or language-version freeze (this is a **candidate**).

---

## 6. Residual checklist (post-freeze)

- [ ] Accept `0.1.0-rc1` stamp in `language_version` after review.
- [ ] Wire double-CBOR hex into blueprint stub or bridge to monorepo Cip57.
- [ ] Expand negative corpus toward property/fuzz generation.
- [ ] Ledger-era cost units once `pluc` is available.
- [ ] External review pack (K / q / APL / Cardano sections).

---

*Not a goal-complete claim. Progress only.*
