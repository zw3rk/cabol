# M4 portfolio gate (ADR-030) — decision record

**Date:** 2026-08-06  
**Status:** **Provisional mid-depth** — product track remains CABOL + PasCard.

## Decisions

| Frontend | Decision |
|----------|----------|
| **PasCard** | Continue product depth: host multi-sig C02-shaped fixture + C01/C06 retained; full dossier grammar deferred |
| **CABOL** | Remain compatibility anchor; Class A on representative contracts |
| **AdaBasic / Karda / CardaLog** | **Still prototypes** — no product promotion at this gate |

## Evidence anchors

- PasCard multi-contract progression: C01 vesting, **C02 residual PLte multi-sig** (`Let n_signers` + `Require Le`), **C03 schema fingerprint + purpose_tag PEq**, C06 mint
- CABOL family Class A set (7 thematic fixtures) via `make test-class-a-family` — see `CABOL-FAMILY-FIXTURES.md`
- BE-009 observational accept/reject on exercised classes
- M3 gate kept A/C/D as prototypes

## Revisit

Full C02 ScriptContext multi-sig observational eval after SC-decode; dedicated CABOL C01–C06 ports (current set is thematic stand-ins).
