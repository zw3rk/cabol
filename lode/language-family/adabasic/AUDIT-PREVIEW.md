# AdaBasic — AUDIT-PREVIEW (ABAS-5 seed)

**Status:** outline / seed (not full audit pack)  
**Lane:** AdaBasic (`family/adabasic-dev`)  
**Date:** 2026-08-06  
**Scope:** evidence checklist for external review of the teaching FE vs dossier DoD.

This is a **preview outline**, not a freeze candidate. Full ABAS-5 still needs
user-comprehension notes, broader fuzz, and a language-version proposal.

---

## 1. Ten evidence bullets (current HEAD)

1. **Smoke vertical** — `Adabasic.compile_smoke` → UPLC artifacts, no Error
   diagnostics (`test_compile_smoke_artifacts`).
2. **BasicIR REQUIRE** — host-fold accept (`x=5`) and reject (`x=0`) with
   stable `ABAS-REQUIRE:` message (`test_basic_ir_require_*`,
   `test_basic_ir_require_fail_stable_message`).
3. **No implicit coercion** — `DIM flag AS BOOL = 1` → `ABAS-COERCE` +
   `artifacts = None` (`test_m3_coerce_reject`).
4. **IF / EVALUATE surface** — multi-line IF + EVALUATE WHEN/OTHER parse,
   pretty round-trip, host-fold accept/reject (`test_surface_if_*`,
   `test_surface_evaluate_*`).
5. **ABAS-2 C01 + BE-009** — Sc_fixture C01 compile with `source_map_v3 =
   Some`; `Eval_reference.evaluate_validator` accept unit + reject Failure
   (`test_c01_sc_fixture_accept_reject`, `test_c01_evaluate_be009_observational`).
6. **ABAS-3 bounded FOR** — `FOR i = lo TO hi UP TO n` host-fold +
   `Eval_reference`; bound exceed → `ABAS-BOUND` (`test_abas3_for_*`).
7. **ABAS-3 multi-arg FUNCTION** — `FUNCTION Add2(a,b) = a + b` surface + IR
   accept/reject via Eval_reference (`test_abas3_function_*`,
   `test_abas3_surface_function_eval`).
8. **ABAS-4 multi-purpose** — all six Plutus V3 purposes parse (`PURPOSE
   SPENDING|MINTING|…`), pretty, compile to UPLC with non-empty
   `source_map_v3` (`test_abas4_multi_purpose_source_map`).
9. **ABAS-4 observational** — SPENDING + MINTING paths pass
   `Eval_reference` unit success (IR + surface SPENDING)
   (`test_abas4_multi_purpose_source_map`, `test_abas4_purpose_minting`).
10. **Negative corpus** — located parse errors ≥20 cases including PURPOSE
    short-forms (`SPEND`/`MINT`), unknown purpose, missing PROGRAM, malformed
    EVALUATE/IF (`test_surface_error_corpus`).

## 2. Negative / fuzz corpus (seed)

| Bucket | Examples | Test |
|--------|----------|------|
| Missing PROGRAM | bare ACCEPT, empty source | `test_surface_error_corpus` |
| DIM / REQUIRE shape | missing AS, bad literal, bad relop | same |
| IF / EVALUATE structure | missing ELSE/END, bare WHEN | same |
| ENUM hygiene | unknown type, bad tag | same |
| PURPOSE (ABAS-4/5) | `SPEND`/`MINT` aliases rejected; empty PURPOSE; dual tokens; PURPOSE before PROGRAM | same (≥7 PURPOSE-related) |

**Expansion target (residual):** property/fuzz generation of token streams;
diagnostic code stability (`ABAS-PARSE` / `ABAS-COERCE` / `ABAS-BOUND`);
golden dump of first-error line numbers.

## 3. What is *not* claimed yet

- Full Class-A `source_map_locs` tables (map skeleton only).
- Real minting policy / purpose-specific ScriptContext decoding.
- Product CLI, LSP, blueprint/manifest (ABAS-4 tooling residual).
- User comprehension study (ABAS-5 dossier item).
- Language version freeze proposal.

## 4. How to re-run evidence

```bash
make test-adabasic
# or: dune build @src/adabasic/all @test/adabasic/all && dune exec test/adabasic/test_adabasic.exe
```

## 5. Residual ABAS-5 checklist

- [ ] Expand negative corpus toward ≥40 located cases (parity with PASC-6 bar).
- [ ] One short “teaching walkthrough” of C01 EVALUATE + PURPOSE MINTING.
- [ ] Draft `language_version` string + changelog for freeze candidate.
- [ ] External review sign-off that AdaBasic is not merely thinner PasCard.
