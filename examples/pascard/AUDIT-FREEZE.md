# PasCard — AUDIT-FREEZE (PASC-6 W5 freeze)

**Status:** **final for lane W5 bar** (not external/third-party audit sign-off;
not a multi-language goal-complete claim)
**Lane:** PasCard (`family/pascard-dev`)
**Date:** 2026-08-06
**Language version:** `0.1.0-rc1` (stamped in `Pascard.language_version`)
**Re-run evidence:** `make test-pascard`

This document freezes a **reviewable snapshot** of the product FE for cross-lane
audit prep. It is not a full dossier audit pack, LSP, or production CIP-57 path.

---

## 1. Version freeze

| Field | Freeze value | Notes |
|-------|--------------|-------|
| `language_id` | `pascard` | Stable; stamped on `Backend_input` / config |
| `language_version` | `0.1.0-rc1` | Code stamp matches this freeze |
| Surface | Line-oriented + Menhir primary | RD fallback residual for edge forms |
| Lower | Host fold + residual `PEq` / `PLte` / `PAdd` | `No_fields`; no TSelect |
| Purpose default | Spending | All six Plutus V3 purposes parse |

**Freeze means:** no silent surface renames of shipped keywords without a
changelog note; negative corpus must stay green; cost-report stub shape
keys remain stable (`ok`, `uplc_chars`, `unit`, …); `language_version` bump
requires a freeze doc update.

---

## 2. Evidence bullets (W5)

1. **Smoke vertical** — `Pascard.compile_smoke` → UPLC artifacts, no Error diags.
2. **Host-fold requires** — `require-eq` / `require-lt` / `lovelace-leq` / value-leq accept+reject.
3. **Residual PEq / PLte / PAdd** — Let+require, multi-sig, fixed-N sum threshold.
4. **PASC-1 Constr inject** — flat + **nested** Constr via `Data_project` / path inject + BE-009.
5. **PASC-3 SC surface** — C01/C06 flat inject; **SC Data_project inject** + `evaluate_validator_with_data`.
6. **PASC-4 residual sum** — fixed-N `PAdd` chain (list-walk fold blocked; see `list_fold_unblock_note`).
7. **PASC-5 maps** — `source_map_v3 = Some`; CLI `--source-map` writes `.uplc.map`.
8. **PASC-5 stubs** — `cost_report_json` + `blueprint_stub_json`; CLI `--cost-report` / `--blueprint`.
9. **PASC-0 pretty roundtrip** — multi-stmt program parse → pretty → parse (shape).
10. **PASC-6 negative corpus** — ≥50 located parse errors (`test_parse_error_corpus`).
11. **PASC-6 freeze acceptance** — this file exists + version string asserted in suite.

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
- On-chain residual that **decodes** live ScriptContext Data in CEK (host
  `Data_project` inject is the W5 path; residual still ignores the applied arg).
- Residual `HeadList`/`NullList` list fold (blocked: no CPS list constant +
  BE-009 lacks `mkNilData`/`iData`/`unIData`).
- Full Class-A `source_map_locs` tables (map skeleton only).
- External third-party audit sign-off.

---

## 6. Residual checklist (post-freeze)

- [x] Stamp `0.1.0-rc1` in `language_version` (W5).
- [ ] Wire double-CBOR hex into blueprint stub or bridge to monorepo Cip57.
- [ ] Expand negative corpus toward property/fuzz generation.
- [ ] Ledger-era cost units once `pluc` is available.
- [ ] External review pack (K / q / APL / Cardano sections).
- [ ] CPS list constant or BE-009 Data-list build → residual HeadList fold.

---

*W5 lane freeze final. Not a multi-language goal-complete claim.*
