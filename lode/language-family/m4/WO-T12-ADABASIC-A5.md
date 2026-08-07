# WO T12 AdaBasic — A5 CIP-57-shaped blueprint path

**Lane:** adabasic  
**ACL:** `src/adabasic` `test/adabasic`  
**Test:** `make test-adabasic`  
**Depends:** none (can land now)

## Goal ID

**A5** — AdaBasic blueprint / CIP-57-shaped artifact path

## Deliverable

1. Public API (mirror PasCard pattern in `smoke.ml` / `pascard.mli`):
   - `blueprint_stub_json ~title outcome` (or `blueprint_json`)
   - CIP-57-shaped JSON: preamble + validators[0].compiledCode
   - When `pluc` available: real hex when possible; else honest stub flag
     (`adabasicStub: true` / `compiledCodeNote`)
2. CLI: `adabasic compile FILE --blueprint` (or subcommand) emits JSON
3. Tests call **shipped** API/CLI:
   - compile residual or surface → blueprint JSON contains `"plutusVersion"`
     and `"validators"`
   - dune deps so CLI tests do not Skip
4. AUDIT-FREEZE one-line note

## Non-goals

Full commercial CIP-57 multi-validator product; LSP.

## Commit

`adabasic(T12): CIP-57-shaped blueprint path (A5)`

## Report

IDS_ADVANCED: A5 · GLM_MODEL: …
