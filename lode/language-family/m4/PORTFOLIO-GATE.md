# M4 portfolio gate (ADR-030) — decision record

**Date:** 2026-08-06 (refreshed programme residual drive)  
**Status:** **Provisional mid-depth** — product track remains CABOL + PasCard.

## Decisions

| Frontend | Decision |
|----------|----------|
| **PasCard** | Continue product depth: C01 vesting SC residual, **C02 residual multi-sig PLte**, **C03 schema fingerprint + purpose_tag**, C04 bound_coll host inject, **C06 mint SC residual accept+reject** |
| **CABOL** | Compatibility anchor; Class A on dedicated family C00–C06 + C01 reject (**8/8**) |
| **AdaBasic / Karda / CardaLog** | **Still prototypes** — no product promotion at this gate |

## Evidence anchors

- PasCard progression tests: multi_sig C02 residual, schema C03, vesting C01, mint C06
- CABOL: `test/family/cabol/*` + `make test-class-a-family` / `m4/scripts/class-a-family-fixtures.sh`
- Agreement: `m4/scripts/c01-agreement.sh` (executes observational OUnit)
- BE-009 observational accept/reject on exercised classes (`m1/BE-009-CONF.md`)
- M3 gate kept A/C/D as prototypes

## Revisit

- Full C02 ScriptContext multi-sig after SC-decode (NR-SC-DATA-CEK)
- Constr payload field projection (NR-CONSTR-CEK)
- Costed ArrayCore bulk (NR-BULK-UPLC) — only if gate reverses library exit
