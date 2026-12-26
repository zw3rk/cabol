# v0.2.0 Open-World Goals & Post-v0.2.0 Performance Roadmap

> This file is the approved goals list and performance roadmap for the
> `v0.2.0` open-world release, not a scratch list of leftovers. Sections 1–5
> are approved engineering items. Section 6 records the v0.3.0 optimizer
> measurements and the next performance targets.
> Current shipped status lives in [`lode/STATE.md`](lode/STATE.md).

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

## 4. Language Server Protocol (LSP) across the thirteen-language family — DONE

`src/lsp` (`cabol-lsp`) and `editors/vscode/` now cover all thirteen languages
(`cabol`, `pascard`, `adabasic`, `cardalog`, `karda`, `uplc-c`, `cardaql`,
`spada`, `forthano`, `lamada`, `linada`, `adatalk`, `obj-uplc`) with
diagnostics, hover/type info, go-to-definition, completions, copybook/import
resolution, Midnight target diagnostics, and `cabol-dap` debugging shipped in
the static release tarballs.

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

## 6a. Midnight direct-ZKIR: branch-scoped SSA muxing for VALUE-seeded working items (0.9.3/0.9.4 backlog, Owner Ruling 2B)

Owner Ruling 2A (0.9.2, hardened 0.9.3 R1-C3) made the direct-ZKIR
draft `blocked` list a binding fail-closed refusal, scoped per
branch node: a `VALUE`-seeded Working name refuses (`draftReady =
false`, parked in the wire program) exactly when its branch-nested
writes COLLIDE — two write sites at distinct choice paths that no
single branch node separates into alternative arms (sequential
partials, merged-then-partial, and nested sequential partials all
collide; a merged write in one construct never exempts a different
partial construct). Single total IF/ELSE merges, single partial
writes, and EVALUATE seed-preserving chains (WHEN arms are
alternatives along the nested else-chain) do not collide and stay
ready. Correct but incomplete: the colliding shapes are legal CABOL
and should compile.

Done means (0.9.3/0.9.4): full branch-scoped SSA muxing/versioning for
`VALUE`-seeded working items inside `IF`/`EVALUATE` in direct-ZKIR —
seed/dominating version at branch entry, per-arm versions for
branch writes, and a phi/mux merge version after the join (including
`EVALUATE` arms and nested branches) — so branch-written names take the
versioned path instead of the 2A refusal, with value-level tests
pinning each arm's produced value (not just the marker JSON). The 2A
fail-closed refusal stays in force for every colliding shape the
muxing does not yet cover (inventoried per branch node in
`direct_zkir_draft.ml`); lifting it must be per-shape and
test-backed, never a blanket relaxation of the draft `blocked` list.

## 6. Post-v0.2.0 Performance

The standings below record Round 1. See the [Round 2 results](lode/STATE.md#v030-round-2-ledger-scans-2026-12-14)
for policy filters, signer costs and the current comparison.

The first v0.3.0 optimizer build is `4d9e4bd0a`. All five languages
matched 62/62 vectors at both O1 and O3 (620/620). Aiken 1.1.24 and
Pebble 0.7.1 each matched 62/62 on the same pinned evaluator. The
[12-compiler comparison](comparison/v3-bench/results/wave4e/COMPARISON.md)
retains the other five external runs. The table shows fee ranks at O3.
Vesting places 4–7 tie on every metric and appear alphabetically.

| Contract | Fee leader (lovelace) | CABOL | PasCard | AdaBasic | CardaLog | Karda |
|---|---|---:|---:|---:|---:|---:|
| Auction | Pebble 59,686 | 6 | 4 | 3 | 2 | 5 |
| Vesting | Scalus 9,729 | 8 | 7 | 4 | 5 | 6 |
| Escrow | AdaBasic 18,064 | 4 | 2 | 1 | 6 | 3 |
| Minting | Scalus 12,131 | 7 | 2 | 4 | 6 | 3 |

Round 4 re-measured both check tracks at `--runs 3` from `782a46773`
(`after-o3.json`, `after-o1.json`, `after-o3-unchecked.json`); every family
language matched 62/62 in both modes, the checked UPLC hashes are identical
to Round 3 (40/40 cells) and the checked ranks above are unchanged. With
the short-circuiting `unBData` + `equalsByteString` signer loop and the
envelope/width elisions actually taken when each class is off, the
`--unchecked` track (full nine-class list, family only) now pays on this
battery: total family Flat falls 11,976 B (checked) → 10,329 B
(`--unchecked`, from 12,501 B in Round 3), and all 20 first-accept fees
fall (total 600,705 → 520,591 lovelace), with no cell worse on CPU or
memory. See [STATE Round 4](lode/STATE.md)
for the per-cell Flat/CPU/memory/fee table. Checked stays the default.

The corpus-wide dual-mode sweep (`scripts/test/family/sweep_corpus_unchecked.py`,
all 735 deployments at `-O3` in both modes) is recorded in
[CORPUS-735-UNCHECKED.md](comparison/v3-bench/results/wave4e/CORPUS-735-UNCHECKED.md)
and [corpus-735-unchecked.json](comparison/v3-bench/results/wave4e/corpus-735-unchecked.json).
All 735 deployments exit 0 and stay below 16,384 Flat bytes in both modes
(735/735 checked, 735/735 `--unchecked`); total Flat falls 1,474,829 B →
1,422,780 B (saved 52,049 B, 3.53%), medians 1,325 B → 1,203 B, maxima
15,051 B (CardaLog CU-176, checked) and 15,184 B (same unit,
`--unchecked`). Per language: CABOL 12,885 B saved, PasCard 13,599 B,
AdaBasic 13,618 B, CardaLog 17,946 B — but Karda grew net by 5,999 B
(−1.42%) and 41 deployments grew in total (none was byte-identical; the
largest is Karda CU-040, 2,303 → 14,756 B). No flagship unit reaches the
top 15 reductions (closest: Karda CU-176, rank 16); CardaLog CU-176 grew
by 133 B. Representative value-level parity over 26 selections (every
flagship deployment where compiled, plus CU-001/CU-005/CU-012/CU-062
samples across all five compilers) agrees on 1,397/1,397 business-logic
vectors (431 accept, 966 reject) between checked and `--unchecked`.
See [STATE corpus 735](lode/STATE.md#v030-corpus-735-checked-vs---unchecked--o3-2026-12-15).

### Implemented and measured

- **A and E** pack exactly saturated calls of three or more arguments,
  coalesce independent single-branch cases in evaluation order, rebuild
  scopes, weight de Bruijn references and alias repeated indices ≥128.
- **B and C** share multi-byte constants and fold closed literal calls
  within an exact Flat budget. Folding runs before factoring.
- **D and F** lift invariant partial builtins within the operand's scope,
  canonicalize commutative operands, specialize helpers whose results are
  always discarded, and move proven pure scalar bindings past guards.

Against v0.2.0, the 20 O3 builds fell from 12,093 to 12,041 Flat bytes
in total. The largest benchmark reduction was AdaBasic Minting (368 → 332).
Of 70 accepting cases, 30 had lower fee scores and 40 were unchanged.
Eight Auction paths used up to 48,000 more CPU and 300 more memory.
All 20 O1 scripts stayed byte-identical.

The CABOL replay matched all 9,310 outcomes. All 735 compiled O3
deployments fit below 16 KiB. The largest script was 15,051 bytes.
The [corpus results](lode/STATE.md#v030-optimizer-2026-12-14)
show where smaller scripts increased execution costs.
The [dashboard](docs/benchmark-dashboard.html)
separates the external refresh from the optimizer change. The
[shootout](docs/language-shootout.html) pairs each script with its source.

### Remaining work

- **Auction** — CardaLog beats Pebble on CPU and memory but trails by
  189 bytes and 7,234 lovelace. Karda and CABOL remain 100 and 259 bytes
  above CardaLog. Investigate binding overhead on short paths.
- **Vesting** — The four 252-byte builds exceed Moist by 53 bytes and
  Scalus by 71. Their fee is 647 lovelace above Pebble.
- **Minting** — PasCard trails Scalus by 86 bytes and 4,474 lovelace.
  Keep full-mint folds distinct from first-match policy lookups when
  profiling large foreign maps.
- **Karda `--unchecked` growth** — Karda grew net by 5,999 B across the
  corpus sweep despite a falling median; CU-040 (2,303 → 14,756 B),
  CU-011 (3,660 → 9,250 B) and CU-053 (4,412 → 6,617 B) drive it. Find
  why elision changes sharing/layout adversely on those shapes before
  recommending `--unchecked` for Karda deployments.

Retain the [malformed-input probes](comparison/v3-bench/README.md#validation-outside-the-scored-vectors).
All five reject the four malformed Vesting tags and field counts accepted
by Pebble, Moist and Aiken. All five and Pebble reject both noncanonical
Escrow outputs accepted by Moist and Aiken. The probes do not isolate the
cost of validation.

## Done — `Obj-uplC` (`.m`) — Waves A+B

The thirteenth frontend, inspired by Objective-C 1984 / NeXTSTEP:
Plutus UPLC validators written as message-passing object implementations.

- `@record Name { Type field; ... }` and
  `@variant Name { Case(Type field) = tag, ... }`
  declare Plutus `Data` schemas (Constr tags/arities) directly.
- `@validator(purpose) Name` opens a validator interface; `@implementation Name ... @end`
  provides the method bodies, one per Plutus purpose
  (`spending`, `minting`, `certifying`, `rewarding`, `voting`, `proposing`).
- Message sends use Objective-C bracket syntax, e.g.
  `[tx isSignedBy:datum.beneficiary]`, `[tx paidLovelaceTo:datum.seller]`,
  with keyword-colon selectors lowering to the shared CPS/`compile_from_cps`
  substrate like every other frontend — no SQL, no bespoke recognizer.
- Ownership stays in the substrate: capabilities such as the own
  input and mint authority are consumed exactly once by construction.

Status: DONE. Wave A landed the compositional `.m` compiler (`objuplc`:
parser, checker, CPS lowering, Midnight ZKIR Boolean Checked route,
`@test`/`blaster` verbs, LSP/DAP support, browser/WASM worker, VS Code
grammar and Nix packaging) with the shootout ABI examples in
`examples/obj_uplc/` (`vesting`, `escrow`, `mint_policy`,
`treasury_split`, `auction`, plus `midnight_counter.m`). Wave B presents
it as the thirteenth language on cabol.dev (13 floppies, measured
13×5 checked/`--unchecked` -O3 HI-SCORES under pinned `pluc` 0.2.0),
turbo.cabol.dev (`TurboObjUplC`) and uplc.dev Stage 02, all in the
non-colliding brand accent `#ff4d6d`.
