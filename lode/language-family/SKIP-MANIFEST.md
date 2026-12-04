# Skip / conditional-test manifest (DEF-026)

**Updated:** 2026-08-07  
**Purpose:** green suites must not hide silent skips. This file lists **known**
skip / conditional paths so CI readers can audit them.

Legend: **env** = requires external binary/path · **fixture** = intentionally
not bare-CLI · **policy** = documented residual/product policy

---

## Makefile / examples CLI

| Path | Kind | Reason |
|------|------|--------|
| `examples-pascard` skips `c01_deadline_alias.pascard` | fixture | SC-residual bound by `with_sc_fixture`, not bare CLI compile |
| `examples-adabasic` | — | compiles all `*.abas` (no skip) |
| `examples-karda` | — | compiles all `*.karda` (no skip) |
| `examples-cardalog` | — | compiles all `*.clog` (no skip) |

## OUnit `skip_if` (FE)

| Suite | Trigger | Reason |
|-------|---------|--------|
| adabasic pluc cost / blueprint non-stub | `pluc` not on PATH | **env** — DEF-013 path; skip not fail |
| adabasic CLI binary tests | `adabasic_main.exe` missing | **env** — build not present |
| cardalog pluc L5 costs | `pluc` not on PATH | **env** |
| cardalog CLI binary tests | `cardalog_main.exe` missing | **env** |
| karda `cost` | `pluc` not on PATH | **env** (optional) |
| pascard pluc / blueprint | `pluc` not on PATH | **env** when present |

## Blaster residual banks (DEF-019 / G2)

| Bank | `bugInResidual` | Product claim |
|------|-----------------|---------------|
| 01, 04, 05, 07, 08 | **partial** (hybrid) | **non-product residual bar** — theorem hyps carry attack; residual CEK partial |
| 09 | **yes** (full residual) | product residual bank |
| 10 | **partial** | non-product residual bar |

See `scripts/blaster_status.py` / `BLASTER_STATUS.md`. Hybrid banks are
**explicitly gated non-product** for residual-attack claims until full residual
strengthening.

## Policy skips (not OUnit)

| Claim | Status |
|-------|--------|
| Full CABOL surface multi-require → residual IR | **wontfix** — product path is `Residual_c01` (DEF-018) |
| FE LSP for pascard/adabasic/karda/cardalog | **deferred** multi-year (DEF-022 / G5) |
| Multi-validator commercial blueprint compose | **wontfix** residual bar (DEF-023) |

## How to re-audit

```bash
rg -n 'skip_if|Skip \(' test/src --glob '*.ml' | head -50
rg -n 'SKIP|skip_if' Makefile examples
```
