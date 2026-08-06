# M3 handoff — continue here

**Date:** 2026-08-06  
**Branch context:** `audit/2026-06-17-findings` (+ family FE work)

## What works

| Piece | Status |
|-------|--------|
| Gate 2 wire-kernel | Done — typed purpose, `cabol.kernel` → backend |
| Gate 3 PasCard smoke | **Advanced** — host hand AST → `Lower.to_cps` → `compile_from_cps`; multi-line Seq; `purpose` / **`redeemer` tag** on program; **`spending_view`** metadata; surface **`let <id> = <int>`**; **CLI `pascard`** |
| Gate 4 FE packages | **Exist** — `src/{pascard,adabasic,karda,cardalog}/` smokes; `make test-frontends` |
| Controller + B tmux | `scripts/tmux-controller-pascard.sh` + `zcode-pascard-tui.sh` |
| Four FE zcode wrappers | `zcode-{adabasic,karda,cardalog}-tui.sh` (cwd = main repo; `CABOL_FE_PANE`) |
| Four-pane tmux | **Experimental only** — `tmux-controller-four-fe.sh` (gate warning; smoke prototypes) |

## What is not ready

- **Full 5-pane product layout** — Gate 3 not fully “boring”; Gate 5 role policy not operational. Do not treat A/C/D as product peers of B.
- **Real ScriptContext decode** — purpose / redeemer / spending_view are still **metadata only** (no Plutus Data field access).
- Dedicated A/C/D worktrees — optional; smokes run on main checkout.

## Next focus (recommended)

1. **Real ScriptContext decode** still later — stay on host-fold / No_fields product path until C01 decode is designed.
2. Keep A/C/D at smoke / narrow prototype spikes only.
3. Prefer `tmux-controller-pascard.sh` over four-FE until Gate 3 is boring-green.

## CLI + install

```bash
make pascard   # builds public_name pascard → _build/default/src/pascard/pascard_main.exe
# make install  # dune install: cabol package includes public binary "pascard"

dune exec -- pascard version
dune exec -- pascard parse test/pascard/fixtures/accept.pascard
dune exec -- pascard compile test/pascard/fixtures/accept.pascard
dune exec -- pascard compile examples/pascard/require_chain.pascard -o /tmp/rc.uplc
dune exec -- pascard parse test/pascard/fixtures/redeemer_unit.pascard
dune exec -- pascard compile test/pascard/fixtures/let_bind.pascard
```

## Verify

```bash
make build
make test-pascard
make test-frontends
make test-backend
make test-kernel
```

## Authority

- Gates & layout: `TMUX-CONTROLLER-LAYOUT.md`
- Scripts: `scripts/README.md`
- Write ACL: `PROTOTYPE-FE-ACL.md`
- Roadmap: `PASCARD-C01-ROADMAP.md`

**Update 2026-08-06:** PasCard IR now includes Seq/Require/RequireLovelaceLeq (17 tests). See PASCARD-C01-ROADMAP.md.

**Update:** C01 roadmap steps **1–3 shipped** (`3060be0a`): Spending stamp, Eq/Lt/Le host-fold, multi-asset `RequireValueLeq`. Pascard tests **33**. Next: step 4 param binding / step 5 surface syntax.

**Update:** C01 steps **1–5 shipped** (`753bf18b`): Var/Let params + line-oriented `.pascard` surface. PasCard tests **44**.

**Update:** **CLI + multi-line + purpose on program** shipped: `pascard` executable; body lines fold to `Seq`; `Ast.program.purpose` + `purpose <name>` header; examples under `examples/pascard/`.

**Update:** **CLI + spending_view + redeemer tag metadata** — `Ast.redeemer_tag` (`unit|true|false|<int>|opaque`); surface `let <id> = <int>` → `Ast.Let`; examples CLI compile integration; `make pascard` / `make install` public_name note. Real ScriptContext decode still later.
