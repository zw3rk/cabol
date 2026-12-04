# M6 assurance preview pack (outline)

> **Dispatch status:** Historical record only; not dispatchable. Any shared
> lane identity below records the preview state and is not current setup.

**Updated:** 2026-08-06  
**Status:** Preview outline — not independent senior review complete.

## Per-language evidence (product track)

### PasCard

1. Package tests (`make test-pascard`, `make check-pascard`)
2. BE-009 observational accept/reject (C00 + residual peq + mint showcase)
3. Examples: always_accept, vesting_refund (C01-shaped), minting_policy_c06
4. CLI entry: `pascard compile|check|parse|version`
5. Uncosted labeling: see `m5/TOOLING-STATUS.md`
6. Source maps: optional emit; path policy vs Class A maps
7. Purpose metadata + spending_view/redeemer host bridges
8. No TSelect / No_fields discipline
9. Worktree isolation: `family/pascard-dev`
10. Open: SC-decode, full C02 observational, CIP-57 packaging

### CABOL

1. Class A UPLC identity on representative contracts (`always_accept`)
2. Shared `compile_from_cps` path
3. Golden / Blaster residual inventoried under M0 (known fails)
4–10. Existing monorepo assurance (Blaster, CIP) — see `lode/` STATUS docs

### Prototypes (AdaBasic / Karda / CardaLog)

Spike notes: `adabasic/M3-SPIKE.md`, `karda/S5-FEASIBILITY.md`, `cardalog/S4-WITNESS-PLACEMENT.md`. Not product evidence.

## Programme-level

| Item | Location |
|------|----------|
| ADR-032 delta | Class A report + `m2` Class A batch; this residual recheck always_accept |
| ADR-031 backend contract | `m1/BACKEND-CONTRACT.md` |
| SBOM / license | Apache-2.0 freeze policy M0.4; SBOM generation deferred |
| Purpose matrix | Kernel Script_context + Purpose_view |
| ADR list | PROGRAMME-PLAN §11 |
| Independent reviewers | **To book** before any external release; not engaged this residual |
| Maintenance cost | Small team 2–4; product track PasCard-only through M4 (plan honesty) |

## Independent review path

1. Freeze integration tip tag  
2. Provide this pack + PROGRAMME-STATUS  
3. Engage reviewers named at M3 (still open — capacity risk registered)  
