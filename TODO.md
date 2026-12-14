# v0.2.0 Open-World Goals & Post-v0.2.0 Performance Roadmap

> This file is the approved goals list and performance roadmap for the
> `v0.2.0` open-world release, not a scratch list of leftovers. Sections 1–5
> are approved engineering items; "Post-v0.2.0 Performance" at the end records
> the Wave 4e benchmark standing and the next performance targets. Current
> shipped status lives in [`lode/STATE.md`](lode/STATE.md).

> **Primary Architectural Goal — Open-World Compositional Compilation & Authentic Language Lineage:**
> See **[`lode/language-family/OPEN-WORLD-AUTHENTIC-LINEAGE.goal`](lode/language-family/OPEN-WORLD-AUTHENTIC-LINEAGE.goal)**,
> the four-language golden target & paradigm guardrail matrix in
> **[`lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md`](lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md)**,
> and the executable per-wave `/goal` prompts in
> **[`lode/language-family/waves/README.md`](lode/language-family/waves/README.md)**
> (standing invariants also codified in [`CLAUDE.md`](CLAUDE.md) / [`AGENTS.md`](AGENTS.md)).
> Lift the closed-world recognizer restrictions across PasCard (Wirthian Pascal, repealing `LD-P1`),
> AdaBasic (Structured BASIC, permanently rejecting LINQ), CardaLog (Prolog Horn clauses, lifting
> `CLOG-LOCKED-ROUTE`), and Karda (pure APL/K3–K4 vector algebra, banning `q`/SQL) over a shared
> compositional lowering core (`src/kernel/` + `src/backend/`).

---

Ruling (USER RULING D2 follow-ups): `compile-examples` exemptions for CU-063, CU-085, CU-229 and
`examples/midnight/r7_ledger_loop.cabol` are intentional and sealed
(see `Makefile` `compile-examples` comment). The three items below are
the approved engineering work that removes the need for them. Nothing
here changes the sealed corpus ledger rows; each item lands as compiler
or product work plus re-verification.

## 1. Lift CBL-82: subscripted reads through `OCCURS DYNAMIC` groups

Unblocks CU-063 (`CU-063-zklogin-aiken`, `:208`, subscripted read through
`DYNAMIC` group `PROOFS`) and CU-085 (`CU-085-merkleized-validator`,
`:245`, subscripted read through `DYNAMIC` group `DELEGATED-REDEEMERS`).
Both rows are sealed `uncompilable` naming CBL-82 with `batteries: []`;
the ledger and the locked-surface refusal agree, so this is a language
change, not a fixture fix.

Done means: the locked route accepts the two subscripted-read sites,
both units compile, their battery rows are restored (not empty), and
`records.jsonl` re-records them with `uncompilable: null`. Then drop
both units from the dynamic exemption set by virtue of the ledger —
no `Makefile` edit needed.

## 2. Optimizer work: CU-229 UPLC AST depth `<= 1024` (and compile speed)

`CU-229-scalus-merkle-patricia-forestry` is sealed `uncompilable` with
`BE-UPLC-DEPTH`: measured program nesting depth 1330 exceeds the pinned
evaluator limit 1024 after O3 + rescue shaping, at every `-O` level
(the ladder's final rung already is full O3; the CLI has no bypass
flag). Independent second defect: wall time — a clean run takes
14m51s, so the 300 s/file gate cap always trips first.

Done means: optimizer/rescue-shaping changes bring the emitted depth
at or under 1024 *and* the compile inside the gate budget, the unit
compiles and executes its batteries, and the row is re-recorded
compilable. Open question to settle on the way: whether the
`Apply`-counting depth metric over-refuses loadable terms. Until then
the refusal stays fail-closed and genuine.

## 3. Promote Midnight Boolean scalar inputs beyond `CABOL_MIDNIGHT_MAP_READS=1`

`examples/midnight/r7_ledger_loop.cabol` carries a Boolean scalar
outside the promoted input subset and fails `cabol check` even with
`CABOL_MIDNIGHT_MAP_READS=1`. It is explicitly exempted in
`compile-examples`; coverage lives in `test/test_midnight_ledger_loop.ml`
(17/17).

Done means: the promoted Midnight product input subset covers the
contract's Boolean scalar, `cabol check` passes on the file with no
exemption, and the 17/17 suite still passes. This is a product-surface
change — promote the subset, do not weaken the check. Then delete the
explicit exemption (the corpus-dynamic path is unaffected).

## 4. Language Server Protocol (LSP) across the five-language family

`src/lsp` and `editors/` provide an initial CABOL-only LSP surface, but it is
not yet promoted into the standalone static release artifacts or extended to
the rest of the compiler family.

Done means:
- Promote and harden `src/lsp` (diagnostics, hover/type info, go-to-definition,
  completions, copybook/import resolution, and Midnight target diagnostics)
  with end-to-end LSP protocol tests.
- Extend LSP coverage across all five languages (`cabol`, `pascard`, `karda`,
  `cardalog`, `adabasic`) through the shared frontend/driver seams.
- Ship the LSP server in the static macOS/Linux release tarballs (standalone
  binary or `lsp` subcommand) alongside updated editor integrations under
  `editors/`.

## 5. Debug Adapter Protocol (DAP) for source-level contract debugging

The compiler pipeline already emits `.uplc.map` source maps alongside generated
UPLC, and `pluc`/CEK evaluation provides execution traces and cost budgets, but
there is no Debug Adapter Protocol (DAP) server yet.

Done means:
- Implement a DAP server backed by `.uplc.map` source maps and CEK/`pluc`
  evaluation traces supporting source-level breakpoints, step in/over/out,
  scope/variable inspection (including Plutus `Data`/redeemer/datum/context),
  and per-step CPU/memory budget inspection.
- Support all five languages (`cabol`, `pascard`, `karda`, `cardalog`,
  `adabasic`) through the shared `.uplc.map` contract, with automated DAP
  session tests.
- Ship the DAP server in the static release artifacts and wire launch/attach
  configurations in `editors/`.

## Post-v0.2.0 Performance

Wave 4e at `ccf720a50` closed with 620/620 V3 verdicts at O1 and O3
and 735/735 compiled O3 deployments below 16 KiB. The
[12-compiler standings](comparison/v3-bench/results/wave4e/COMPARISON.md)
rank the five O3 builds and seven external compilers by fee score.

| Contract | Fee leader (lovelace) | CABOL | PasCard | AdaBasic | CardaLog | Karda |
|---|---|---:|---:|---:|---:|---:|
| Auction | Pebble 61,603 | 6 | 4 | 3 | 2 | 5 |
| Vesting | Scalus 9,729 | 8 | 7 | 4 | 5 | 6 |
| Escrow | PasCard 18,080 | 4 | 1 | 2 | 6 | 3 |
| Minting | Scalus 12,131 | 6 | 2 | 8 | 5 | 3 |

Vesting places 4–7 tie on all metrics and appear alphabetically.
Across 20 O3 builds, the family matched or beat
both Pebble and Moist on CPU in 19, memory in 12, fee in 8 and Flat size
in 7. Future work should target the [remaining gaps](lode/STATE.md#calls-and-reductions).

- **Auction** — CardaLog beats Pebble on CPU and memory but costs 150 extra
  Flat bytes and 5,348 more lovelace. Karda and CABOL remain 100 and 272
  bytes above CardaLog. AdaBasic leads all 12 on both CPU and memory.
- **Vesting** — The four 252-byte scripts exceed Moist by 53 bytes and
  Scalus by 71. Their fee is just 22 lovelace above Pebble.
- **Minting** — PasCard trails Scalus by 86 bytes and 4,474 lovelace.
  Profile large foreign maps separately. Preserve full-fold validation
  where the source reads every entry and first-match semantics for
  policy-scoped lookups.

Keep the [fail-closed checks](comparison/v3-bench/README.md#validation-outside-the-scored-vectors).
All five reject all four malformed Vesting tags and field counts that
Pebble and Moist accept. All five and Pebble reject both noncanonical
Escrow outputs that Moist accepts. These probes do not isolate the cost
of validation.
