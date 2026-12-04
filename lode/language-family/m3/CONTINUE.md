# M3 handoff — continue here

**Date:** 2026-08-06  
**Branch:** `audit/2026-06-17-findings`

## What works

| Piece | Status |
|-------|--------|
| Gate 2 wire-kernel | Done |
| Gate 3 PasCard | **Product vertical advancing** — host IR + surface + CLI |
| Gate 4 FE packages | Smoke packages adabasic/karda/cardalog |
| Controller layout | This tmux window: Grok top, A–D workers (headless zrun; TUI broken) |
| **pascard CLI** | `dune exec -- pascard compile\|parse FILE` |

### PasCard IR / surface (live)

Accept/Reject/If/Seq/Require/RequireLovelaceLeq/RequireValueLeq/Let/Var/Eq/Lt/Le  
Line surface: multi-require chain, purpose, redeemer tag, let, lovelace-leq, …  
Metadata: purpose, spending_view stub, redeemer tag (not yet in CPS)  
Tests: **`make test-pascard`** (73+ as of last ship)

### CLI

```bash
make pascard
dune exec -- pascard compile examples/pascard/always_accept.pascard -o /tmp/a.uplc
dune exec -- pascard parse examples/pascard/require_chain.pascard
```

## Open gaps (next drive)

1. On-chain Value/Require (not only host-fold) via prims under No_fields  
2. ScriptContext field access via prims (no TSelect)  
3. Attach spending_view/redeemer into CPS/params bridge  
4. Full PasCard syntax from dossier  
5. Upstream fix for `@zcode/tui` (see ZCODE-TUI-DIAGNOSIS.md)

## Ops

- Prefer controller+B for product; A/C/D prototype only  
- ACL: `PROTOTYPE-FE-ACL.md`  
- TUI diagnosis: `ZCODE-TUI-DIAGNOSIS.md`
