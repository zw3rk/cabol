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
12. **Residual SC field tests (W6–W9)** — on-chain residuals that decode live
    ScriptContext Data in CEK via `evaluate_validator_with_data`, each named
    and guarded in the suite:
    - `test_residual_project_redeemer_accept` / `…_reject` (W6, redeemer==0)
    - `test_residual_project_deadline_accept` / `…_reject` (W7, 500<deadline)
    - `test_residual_project_redeemer_and_deadline_accept` /
      `…_reject_redeemer` / `…_reject_deadline` (W8, redeemer∧deadline).
    - `test_residual_project_lovelace_accept` /
      `…_reject_lovelace` (W9, need≤have via TxInfo fee field; teaching
      convention: fee = `I lovelace_have`, not a real chain fee).
    - `test_residual_project_three_axes_accept` /
      `…_reject_redeemer` / `…_reject_deadline` / `…_reject_lovelace`
      (W9, redeemer∧deadline∧lovelace combined over one SC Data blob).
    Same compiled residual, distinct SC Data blobs → opposite outcomes
    (anti-theater bar for field-dependent CEK).
    - **W12 C06 minting residual (NR-SC-DATA-CEK, product rung)**:
      `test_c06_residual_sc_data_accept` /
      `…_reject_redeemer` / `…_reject_lovelace` project the redeemer and
      lovelace_have (TxInfo fee) integer axes from a **Minting-shaped** SC
      Data blob (stamped `purpose = Minting`) and accept iff
      `redeemer == 0 ∧ lovelace_need ≤ have`. Same BE-009 CEK fragment; the
      minting SC shares the `[txInfo; redeemer; scriptInfo]` prefix with
      Spending. The currency-symbol field (a Plutus `ByteString`) is **not**
      decoded — BE-009 CEK lacks `UnBData`/`equalsByteString` — so the
      residual gates on the two integer axes only. Three-way accept /
      reject-redeemer / reject-lovelace anti-theater bar on C06 fixtures.
13. **W10 Constr-product Data field residual (NR-CONSTR-CEK)** —
    `test_residual_project_constr_field_accept` / `…_reject` take a bare
    product Data arg `Constr 0 [B beneficiary; I deadline]`
    (`Sc_fixture.data_vesting_datum`) and project field 1 (deadline)
    directly, accepting iff `500 < deadline`. Shallower than the W6–W9
    ScriptContext walks (program param is the product Data, not a full
    SC blob); same BE-009 CEK fragment. Same residual, two product Data
    blobs (deadline 1000 / 400) → opposite outcomes.
14. **PASC-5 honesty (W10)** — blueprint `compiledCode` (double-CBOR hex
    via `pluc` flat-encode) and `pascardStub:false` are asserted only when
    `pluc` is on PATH (`test_blueprint_real_compiled_code_hex` skips the
    hex assertion, asserts the honest stub, otherwise). Cost report keeps
    explicit `unit:"text-chars-not-ledger"` and advertises no budget/cpu_mem
    field (`test_cost_report_non_ledger_honesty`). No ledger-cost claim
    without a wired `pluc` cost path.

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
golden first-error line dumps. Corpus currently 79 cases (bar ≥50).
golden first-error line dumps.

---

## 4. Artifact / tooling honesty

| Artifact | Status |
|----------|--------|
| UPLC text | shipped |
| Source map v3 skeleton | shipped (`emit_source_map=true`) |
| Cost report | **`cost_report_json`** — when `pluc` is on PATH it emits ledger-era costs from `pluc --costs-stdout` (`unit:"pluc-exunits"`, real `cpu`/`mem` asserted by `test_cost_report_pluc_ledger_costs`); otherwise it falls back to the honest non-ledger `unit:"text-chars-not-ledger"` (char lengths only, no fake cpu/mem). No silent ledger-cost claim without `pluc`. |
| CIP-57 blueprint | `blueprint_stub_json` emits a real double-CBOR `compiledCode` (`pascardStub:false`) when `pluc` is on PATH; an honest empty `compiledCode` / `pascardStub:true` stub otherwise. Monorepo `Cabol_common.Cip57` CABOL-surface linkage path is **not** wired. |
| LSP / manifest | not shipped |
| Ledger cost via `pluc` | **wired** (`pluc_costs` → `cost_report_json` `cpu`/`mem`/`unit:"pluc-exunits"` when `pluc` on PATH; pluc-guarded `test_cost_report_pluc_ledger_costs`). |

---

## 5. What is *not* claimed

- Full ISO Pascal / complete dossier surface polish.
- On-chain residual that **decodes** live ScriptContext Data in CEK —
  **shipped in W6–W8** (redeemer / deadline / redeemer∧deadline residuals
  walk `UnConstrData`→`SndPair`→`TailList`/`HeadList`→`UnIData`→`PEq`/`PLt`
  over the applied arg via `evaluate_validator_with_data`; see §2 bullet 12).
  The earlier W5 host `Data_project` inject path remains for flat fields.
- Residual `HeadList`/`NullList` list fold (blocked: no CPS list constant +
  BE-009 lacks `mkNilData`/`iData`/`unIData`).
- Full Class-A `source_map_locs` tables (map skeleton only).
- External third-party audit sign-off.

---

## 6. Residual checklist (post-freeze)

- [x] Stamp `0.1.0-rc1` in `language_version` (W5).
- [x] Residual SC field decoding in CEK — W6 redeemer, W7 deadline,
      W8 redeemer∧deadline, W9 lovelace + three-axes (anti-theater per
      §2 bullet 12); W10 Constr-product field (§2 bullet 13); W12 C06
      minting residual (redeemer∧lovelace on Minting SC Data, §2 bullet 12).
- [x] Wire double-CBOR hex into blueprint stub when `pluc` on PATH;
      honest `pascardStub` flag + pluc-guarded test (W10, §2 bullet 14).
      Monorepo Cip57 CABOL-surface linkage still **not** wired.
- [x] Ledger-era cost units wired into the cost report (W11): `pluc_costs`
      feeds `cpu`/`mem`/`unit:"pluc-exunits"` when `pluc` is on PATH, with
      the honest `text-chars-not-ledger` fallback otherwise
      (`test_cost_report_pluc_ledger_costs`, §4).
- [ ] Expand negative corpus toward property/fuzz generation.
- [ ] External review pack (K / q / APL / Cardano sections).
- [ ] CPS list constant or BE-009 Data-list build → residual HeadList fold.

---

*W5 lane freeze final. Not a multi-language goal-complete claim.*
