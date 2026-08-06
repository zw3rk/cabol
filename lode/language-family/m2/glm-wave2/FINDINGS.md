# GLM wave2 integrated findings

**Date:** 2026-08-05  
**Branch:** `family/m2-kernel`

## Jobs

| ID | Result |
|----|--------|
| W2-T8 Value matrix OUnit | **skipped/empty** (zcode T8 log empty; covered by implement job instead) |
| W2-D9 FE how-to | **done** → `../FE-HOWTO-compile_from_cps.md` (`07f41aa3`) |
| W2-C10 Class A | **done** → `CLASS-A-REPORT.md` (`b5babcea` + this update) |
| W2-I11 Value observation | **done** → `to_list`/`fold`/`pp` (`8349c176`) |
| W2-I12 Spending is_stub | **done** (`cf30cb57`) |

## Tests

`make test-kernel` → **37 OK** after wave2 implements.

## Still open (next waves)

1. Backend **per-call name supply** (High, M1 debt)
2. Broader Class A corpus
3. ScriptContext real Data decode
4. Wire `cabol.kernel` into CABOL/PasCard FE path

## GLM usage note

Wave2 again: **docs/reports** from GLM excel; **API implementation** from Grok subagents; T8 pure-test job flaked (empty log) — prefer implement+test in one Grok job for OCaml.
