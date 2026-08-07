# AdaBasic AUDIT-FREEZE — W14 freeze-candidate (not goal-complete)

**Status:** freeze-**candidate** evidence pack. This is **not** a goal-complete /
freeze audit — the residual items below remain open. Canonical lode audit lives
outside this worktree's ACL (`lode/language-family/adabasic/AUDIT-FREEZE.md`);
this file is the ACL-scoped mirror (`test/adabasic/`) that sits next to the
OUnit corpus backing every bullet, so an FE worktree always has the evidence
map at hand.

**Freeze candidate (W15+T12/A1):** the residual path (list-walk sum, bounded FOR,
SC-Data lovelace, **the C01 product residual**, **FOR EACH RESIDUAL** surface
alias, the **MAP surface** residual values walk, the **W15 Tx.Outputs stand-in**,
and the **T12/A1 real Tx.Outputs residual** from SC Data via
`evaluate_validator_with_data`) plus the **W13 tooling/surface close**
(`explain` + `format` CLI; `CONST`; widened comparisons `<`/`<=`/`<>`) is
freeze-candidate for the teaching prototype once the controller harvests
`make test-adabasic` green at HEAD (144 OUnit cases). Still **not** product
freeze (no LSP/blueprint cost suite; the teaching invoke path only). Tag line
for coordinator:

`FREEZE-CANDIDATE: adabasic residual path W6–W15+T12/A1 (test-adabasic = 144; C01 product residual + pluc cost + FOR EACH RESIDUAL alias + MAP + W15 TX_OUTPUTS stand-in + T12 SC-Data Tx.Outputs residual (UnListData) + explain/format CLI + CONST + widened comparisons; multi-output FOR EACH fold, full BASIC, ledger costs open).`

**A5 (T12) wired:** CIP-57-shaped blueprint path is now live —
`Adabasic.blueprint_stub_json`/`blueprint_json` (smoke.ml) +
`adabasic compile FILE --blueprint` CLI (real double-CBOR `compiledCode` via
pluc flat-encode; `adabasicStub:false` when pluc present, `true` + empty code
+ honest note otherwise) + 4 OUnit cases (`test_a5_*`, suite now 148).

**Version freeze string (ABAS-4/5):** the `adabasic version` CLI reports the
frontend language version stamped into every `Backend_input`:

```
adabasic 0.0.0 (language_id=adabasic)
```

This is the freeze string an external reviewer reproduces — it pins the FE
package version + language id of the emitted artifacts. It is a freeze
**string**, not a freeze verdict: the version is still pre-1.0 (teaching
prototype), consistent with the open gaps below.

**Re-run everything here:** `make test-adabasic` (144 OUnit cases at HEAD).

---

## Residual test inventory (freeze-candidate)

All residual OUnit ids, registered at HEAD, grouped by wave. Each is real
BE-009 observational evidence (compile → `Eval_reference` accept/reject on the
on-chain decision term), not a host-folded constant.

### W6 / W7 — residual list-walk sum (`Residual_sum`)

The host-folded `Basic_ir` FOR folds the sum at compile time, so its UPLC
carries no list arithmetic. W6/W7 ship a residual path that builds a `List Data`
in CPS (`mkNilData`/`iData`/`mkCons`) and unrolls an N≤8 walk
(`headList`/`tailList`/`unIData`/`addInteger`/`lessThanEqualsInteger`) decided
at UPLC runtime.

- `test_abas5_residual_sum_accept_eval` — `[10;20;5]` (sum 35) ≥ 30 ⇒ unit.
- `test_abas5_residual_sum_reject_eval` — same list, threshold 100 ⇒ Failure.
- `test_abas5_residual_uplc_has_list_builtins` — UPLC mentions
  headList/mkCons/mkNilData/iData/unIData/addInteger/lessThanEqualsInteger.
- `test_abas5_residual_bound_exceed` — N=9 > `max_n` (8) rejected by `make`.
- `test_abas5_residual_empty_list` — empty list (sum 0): thr 0 accept, thr 1 reject.
- `test_w7_ir_residual_sum_accept_eval` — IR `[1;2;3]` ≥ 6 ⇒ unit + builtins.
- `test_w7_ir_residual_sum_reject_eval` — threshold 100 ⇒ Failure.
- `test_w7_ir_residual_sum_bound_exceed` — 9 items ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w7_ir_residual_sum_custom_message` — custom reject threads through.
- `test_w7_ir_residual_sum_explain` — explain emits `RESIDUAL SUM` accept/reject.
- `test_w7_surface_residual_sum_accept` — `REQUIRE SUM [1,2,3] >= 6` ⇒ unit.
- `test_w7_surface_residual_sum_reject` — threshold 100 ⇒ Failure.
- `test_w7_surface_residual_sum_negatives` — 6 malformed `REQUIRE SUM` errors.
- `test_w7_surface_residual_sum_pretty` — pretty round-trips the residual sum.

### W9 / NR-SC-DATA-CEK — residual lovelace from ScriptContext Data

Projects the teaching `lovelace_have` integer out of the TxInfo `fee` field and
accepts iff `need ≤ have` via `PLte`. Every primop reduced at UPLC runtime.

- `test_w9_residual_lovelace_spending_accept` — need 5 ≤ have 10 ⇒ unit.
- `test_w9_residual_lovelace_spending_reject` — need 5 > have 3 ⇒ Failure.
- `test_w9_residual_lovelace_minting_accept` — Minting fixture, need 5 ⇒ unit.
- `test_w9_residual_lovelace_minting_reject` — Minting, have 3 ⇒ Failure.
- `test_w9_residual_lovelace_uplc_has_sc_builtins` — unConstrData/sndPair/
  headList/tailList/unIData/lessThanEqualsInteger.
- `test_w9_residual_lovelace_cps_has_chain` — CPS projection chain primops.
- `test_w9_residual_lovelace_custom_message` — custom reject threads through.

### W10 — residual bounded FOR stand-in (`Residual_for`)

`FOR RESIDUAL i = lo TO hi >= N`: the inclusive range becomes the residual
integer list, summed at UPLC runtime. Reuses the W6/W7 list walk.

- `test_w10_residual_range` — `Residual.range` inclusive/empty/single.
- `test_w10_ir_residual_for_accept_eval` — `FOR i = 1 TO 3` sum 6 ≥ 6 ⇒ unit.
- `test_w10_ir_residual_for_reject_eval` — threshold 100 ⇒ Failure.
- `test_w10_ir_residual_for_bound_exceed` — range 1..9 ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w10_ir_residual_for_custom_message` — custom reject threads through.
- `test_w10_ir_residual_for_explain` — explain emits `RESIDUAL FOR` accept/reject.
- `test_w10_cps_has_for_chain` — CPS carries the list-walk primops.
- `test_w10_surface_residual_for_accept` — `FOR RESIDUAL i = 1 TO 3 >= 6` ⇒ unit.
- `test_w10_surface_residual_for_reject` — threshold 100 ⇒ Failure.
- `test_w10_surface_residual_for_negatives` — 7 malformed `FOR RESIDUAL` errors.
- `test_w10_surface_residual_for_pretty` — pretty round-trips the residual FOR.
- `test_w10_host_fold_for_not_residual` — host-fold `FOR … UP TO … NEXT`
  still routes to `For_each`, not `Residual_for` (regression guard).

### W11 / NR-SC-DATA-CEK product — C01 residual: redeemer AND lovelace axes

The C01 product path: projects **both** the redeemer integer (SC field 1) and
`lovelace_have` (TxInfo fee field) off the ScriptContext Data blob at UPLC
runtime and accepts iff **both** hold. This is the anti-theater upgrade over
the host-folded `Surface.c01_from_sc_fixture` (which injects concrete ints as
DIMs). The redeemer axis (`PEq`/`equalsInteger`) gates a nested `ifThenElse`;
only on redeemer-accept does the lovelace walk (`PLte`/
`lessThanEqualsInteger`) run.

- `test_w11_c01_residual_accept` — accept (redeemer 0, need 5 ≤ have 10) ⇒ unit.
- `test_w11_c01_residual_reject_redeemer` — bad redeemer (9 ≠ 0) ⇒ Failure
  (redeemer axis fails before the lovelace walk runs).
- `test_w11_c01_residual_reject_lovelace` — bad lovelace (need 5 > have 3,
  redeemer 0 ok) ⇒ Failure (proves the lovelace walk really runs after the
  redeemer check).
- `test_w11_c01_residual_minting_accept` — Minting fixture accept (cross-purpose;
  the walk only touches TxInfo + redeemer).
- `test_w11_c01_residual_uplc_has_builtins` — UPLC mentions unConstrData/sndPair/
  headList/tailList/unIData/lessThanEqualsInteger/equalsInteger/ifThenElse —
  both axes' builtins present.
- `test_w11_c01_residual_cps_has_both_axes` — CPS carries redeemer axis (PEq)
  and lovelace axis (PLte).
- `test_w11_c01_residual_custom_message` — custom reject threads through.
- `test_w11_c01_residual_redeemer_need_param` — `redeemer_need` parameterised:
  accepts a redeemer-9 fixture when `redeemer_need=9`, rejects it under the
  default 0.

### W11 (optional) — pluc ledger-cost measurement on residual UPLC

`pluc` (Plutus Evaluator in C) reports Cardano execution units (CPU steps +
memory units) via `--costs-stdout`. W11 wires this into AdaBasic as a `cost`
CLI subcommand and `Residual.pluc_cost_*` helpers. The cost output format is
`({cpu: N | mem: N})`; the bracket UPLC the backend emits parses + reduces
under pluc (real UPLC, not just text). pluc-dependent tests skip (not fail)
when pluc is absent (PasCard `pluc_on_path` honesty convention).

- `test_w11_parse_pluc_cost_both` — `({cpu: 16100 | mem: 200})` → `{Some 16100;
  Some 200}` (pure parser, unconditional).
- `test_w11_parse_pluc_cost_large` — large values parse correctly.
- `test_w11_parse_pluc_cost_garbage` — non-matching line → `{None; None}`.
- `test_w11_pluc_cost_residual_sum` — residual-sum UPLC → real `{Some cpu; Some
  mem}` under pluc (skips without pluc).
- `test_w11_pluc_cost_c01_residual` — C01 product residual UPLC → real cost too.

CLI: `adabasic cost FILE.abas` prints `cost: cpu=N mem=N (residual|host-fold)`,
exit 0 on a measured cost, 1 on compile error or missing pluc.

### W12 / ABAS-3 — FOR EACH RESIDUAL surface alias + bounded-loops bar

The residual bounded FOR is reachable from {e two} surface forms, both routing
to the same `Residual_for` node (the on-chain list walk over the inclusive
range). The alias is purely syntactic — the emitted UPLC is byte-identical to
the canonical `FOR RESIDUAL` form.

- `FOR RESIDUAL i = lo TO hi >= N` (canonical, W10)
- `FOR EACH RESIDUAL i = lo TO hi >= N` (ABAS-3 W12 alias)

- `test_w12_for_each_residual_alias` — the alias parses to a `Residual_for`
  node, emits a UPLC carrying the list builtins, reaches Eval_reference unit
  on `1..3 >= 6`, and emits **byte-identical UPLC** to the canonical form; the
  reject path (`>= 100`) ⇒ Failure parity.
- `test_w12_for_each_residual_negatives` — six malformed `FOR EACH RESIDUAL`
  inputs each fail with a non-empty located message.

**Bounded-loops evidence (ABAS-3):** AdaBasic has two bounded-loop surfaces,
both with a hard bound, documented as the ABAS-3 "bounded loops" bar:

- Host-fold bounded FOR: `FOR [EACH] i = lo TO hi UP TO n … NEXT` —
  `For_each` node; `up_to` is a hard bound; exceed ⇒ `ABAS-BOUND`. The range
  sum is folded at compile time. (See W10/W11 inventory + `for_each_*` IR
  fixtures.)
- Residual bounded FOR: `FOR [EACH] RESIDUAL i = lo TO hi >= N` —
  `Residual_for` node; range length must be ≤ `Residual.max_n` (8), else
  `ABAS-RESIDUAL-BOUND`; the sum is decided at UPLC runtime by the on-chain
  list walk (`REQUIRE SUM [...] >= N` is the list-literal twin).

Both are **bounded** (hard `UP TO N` / `max_n` caps); neither lowers an
unbounded fold. This is honest bounded-loop evidence, not the dossier's real
`Tx.Outputs` FOR EACH (still open — see open gaps).

### W13 / ABAS-0+ABAS-4 — tooling CLI close + CONST + widened comparisons

W13 closes the two dossier-listed tooling subcommands that existed as library
functions but were not wired to the CLI, and widens the keyword surface with
`CONST` and the `<`/`<=`/`<>` comparison operators. These are teaching-surface
completeness slices, not new on-chain paths — the host fold still commits the
branch.

- `adabasic explain FILE` — prose BasicIR walk (dossier §18/§23: explain is a
  central product feature). Lists purpose, declared FUNCTIONs and CONSTs, and
  the statement-by-statement accept/reject. Operates on the checked program.
- `adabasic format FILE` — pretty-print parsed surface to canonical keyword
  form (ABAS-0 formatter); round-trips through the parser.
- `CONST name = n` — top-level compile-time/global integer constant (dossier
  §9). Folds into env so `REQUIRE x >= Threshold` resolves the named constant.
- `REQUIRE`/`IF` RHS now accepts a bare identifier (a `Var` folding against
  DIM/CONST) in addition to an int literal, so a CONST can name a threshold.

Named tests (10 new OUnit cases, 108 → 118):

- `test_w13_cli_explain` — CLI `explain` emits program header, FUNCTION,
  PURPOSE, Call fold result (7), ACCEPT.
- `test_w13_cli_format` — CLI `format` pretty-prints canonical keyword surface.
- `test_w13_cli_format_roundtrip` — pretty output re-parses (idempotence).
- `test_w13_cli_explain_residual` — `explain` over a residual-sum top-level
  reports RESIDUAL SUM accept.
- `test_w13_comparison_ops_eval` — all six operators (`>`/`>=`/`=`/`<`/`<=`/
  `<>`) fold to expected accept/reject on `x=5` vs `5`.
- `test_w13_comparison_ops_if` — `<` in an IF selects the right branch; pretty
  renders `IF x < 3`.
- `test_w13_unknown_op_rejected` — unsupported `~` is a located parse error.
- `test_w13_const_require` — `CONST Threshold=6`; `x=10` accept, `x=5` reject;
  program carries the const in `p.consts`.
- `test_w13_const_if_and_pretty` — CONST in IF; pretty renders
  `CONST Threshold = 6` + `IF x >= Threshold`; explain lists CONST.
- `test_w13_const_negatives` — four malformed `CONST` forms each fail located.

### W14 / ABAS-2 MAP surface + ABAS-3 residual map values walk

Host STRING→INT map declaration + residual on-chain walk over the map's
**value list** (reuses the W6/W7 list walk — not a new residual engine). Map is
a host-side container (`program.maps` / `Map_dim`); `MAP_LOOKUP` resolves at
fold time; `MAP_SUM` / `FOR EACH RESIDUAL v IN map` compile to
`Residual_map_sum` → `Residual.make` over `map_values`.

Surface (minimal, dossier-shaped):

```text
DIM m AS MAP OF STRING TO INT = { "a" = 1, "b" = 5 }
REQUIRE MAP_SUM m >= 6
REM or: FOR EACH RESIDUAL v IN m >= 6
REQUIRE MAP_LOOKUP(m, "a") = 1
```

Named tests (10 new OUnit cases, 118 → 128):

- `test_w14_map_parse` — `Map_dim` + `Residual_map_sum`; map lands in `p.maps`.
- `test_w14_map_residual_accept_eval` — values `[1;5]` sum 6 ≥ 6 ⇒ unit + list
  builtins in UPLC; `parse_and_eval` parity.
- `test_w14_map_residual_reject_eval` — threshold 100 ⇒ Failure (genuine residual).
- `test_w14_map_residual_bound_exceed` — 9 entries ⇒ `ABAS-RESIDUAL-BOUND`.
- `test_w14_map_lookup_eval` — host `MAP_LOOKUP` accept + reject.
- `test_w14_map_lookup_negatives` — missing map/key/op/bad RHS → located errors.
- `test_w14_map_for_each_residual_alias` — `FOR EACH RESIDUAL v IN m >= N`
  byte-identical UPLC to `REQUIRE MAP_SUM`.
- `test_w14_map_pretty` — pretty + round-trip.
- `test_w14_map_explain` — explain reports `RESIDUAL MAP accept`.
- `test_w14_map_negatives` — malformed MAP_SUM / FOR EACH / DIM forms located.

**ABAS WP honesty after W14:**

| WP | Bar | Status after W14 |
|----|-----|------------------|
| ABAS-0 | keyword surface + formatter + located errors | **met** (teaching dialect; MAP + CONST + six ops + CLI format) |
| ABAS-1 | type/explain path | **met** for teaching (explain covers MAP residual; enums/DIM coerce) |
| ABAS-2 | vesting C01 UPLC + **maps** + BE-009 | **met** for teaching MAP surface + residual values walk; C01 vesting already on residual path. Not a Plutus `Map` builtin product surface. |
| ABAS-3 | choices, functions, **bounded loops** | **advanced (A1)**: residual FOR / FOR EACH / MAP / W15 stand-in + **T12 SC-Data Tx.Outputs residual** (head TxOut Value via UnListData); multi-output FOR EACH fold still open |
| ABAS-4 | purpose / tooling CLI | **met** for teaching CLI (`eval`/`compile`/`check`/`parse`/`explain`/`format`/`cost`/`version`) |
| ABAS-5 | audit freeze | **freeze-candidate** only (this file); not product freeze |

### W15 / ABAS-3 — Tx.Outputs stand-in residual outputs walk

Host-prepared named list of output lovelace ints (`DIM outs AS TX_OUTPUTS =
[..]`); residual path walks that list at UPLC runtime. **Deprecated as sole A1
evidence** after T12 — keep for surface/syntax demos; real SC-Data residual is
`eval_tx_outputs_residual` (see T12/A1 below).

Surface (minimal, dossier-shaped):

```text
DIM outs AS TX_OUTPUTS = [ 1, 5 ]
REQUIRE TX_OUTPUT_SUM outs >= 6
REM or: FOR EACH RESIDUAL o IN outs >= 6
```

The `FOR EACH RESIDUAL v IN <name>` form resolves its container kind at build
time (a declared `TX_OUTPUTS` stand-in → `Residual_tx_outputs`; a declared
`MAP` → `Residual_map_sum`); a name that is neither is a located parse error.

Named tests (10 new OUnit cases, 128 → 138):

- `test_w15_tx_outputs_parse` — `Tx_output_dim` + `Residual_tx_outputs`;
  stand-in lands in `p.tx_outputs`.
- `test_w15_tx_outputs_residual_accept_eval` — amounts `[1;5]` sum 6 ≥ 6 ⇒ unit
  + list builtins in UPLC; `parse_and_eval` parity.
- `test_w15_tx_outputs_residual_reject_eval` — threshold 100 ⇒ Failure
  (genuine residual).
- `test_w15_tx_outputs_residual_bound_exceed` — 9 amounts ⇒
  `ABAS-RESIDUAL-BOUND`.
- `test_w15_tx_outputs_for_each_residual_alias` — `FOR EACH RESIDUAL o IN outs
  >= N` byte-identical UPLC to `REQUIRE TX_OUTPUT_SUM`.
- `test_w15_for_each_map_kind_regression` — `FOR EACH RESIDUAL v IN <map>` still
  routes to `Residual_map_sum` (guard for the kind-resolving parser).
- `test_w15_for_each_undeclared_container` — `FOR EACH RESIDUAL v IN <undeclared>`
  ⇒ located error.
- `test_w15_tx_outputs_pretty` — pretty + round-trip.
- `test_w15_tx_outputs_explain` — explain reports `RESIDUAL TX_OUTPUTS accept`.
- `test_w15_tx_outputs_negatives` — malformed `TX_OUTPUT_SUM` / `DIM … AS
  TX_OUTPUTS` / `FOR EACH RESIDUAL o IN outs` forms located.

**ABAS WP honesty after W15:** the table above is updated — ABAS-3 covers the
Tx.Outputs stand-in walk. **T12/A1 supersedes the stand-in as sole evidence**
for a real SC-Data outputs residual (see next section).

### T12 / A1 — real Tx.Outputs residual from SC Data (BE-009 CEK)

**W15 host `DIM outs AS TX_OUTPUTS = [..]` is deprecated as sole A1 evidence.**
The A1 residual is `Residual.compile_tx_outputs_residual_cps` /
`eval_tx_outputs_residual`: UPLC walks ScriptContext → TxInfo field 2
(outputs DataList) → **unListData** → head teaching TxOut → Value
`Constr 0 [I lovelace]` → `need ≤ have` via `PLte`, evaluated with
`Eval_reference.evaluate_validator_with_data` on `Sc_fixture` blobs.

Named tests (6 OUnit cases; suite 138 → 144):

- `test_t12_tx_outputs_residual_accept` — accept fixture head lovelace 10,
  need 5 → unit (CEK).
- `test_t12_tx_outputs_residual_reject` — reject fixture head lovelace 3,
  need 5 → Failure (CEK anti-theater).
- `test_t12_tx_outputs_uplc_has_builtins` — UPLC has unListData + projection
  chain.
- `test_t12_tx_outputs_cps_has_walk` — CPS has PUnListData + PLte chain.
- `test_t12_tx_outputs_host_projection_matches` — host
  `project_output_lovelaces_from_ctx` = [10] / [3].
- `test_t12_tx_outputs_custom_message` — custom reject path still Failure +
  unListData evidence.

Depends on substrate: X2 outputs list materialization + BE-009 UnListData
reducer. **A1 full FOR EACH** over multi-output list is shipped (see next
section); head residual remains the simpler teaching axis.

---

## A1 — real SC Tx.Outputs FOR EACH (multi-output sum fold)

**Closed** for the Tier-12 product-hard bar: residual FOR EACH walks **every**
teaching TxOut in TxInfo.outputs (not head-only, not host `DIM TX_OUTPUTS`
alone).

| API / surface | Role |
|---------------|------|
| `Residual.eval_tx_outputs_foreach_sum` | CEK on raw SC Data blob |
| `Residual.eval_tx_outputs_foreach_sum_fx` | fixture + `~output_lovelaces` |
| `Residual_sc_outputs_foreach` IR | compile path from surface |
| `REQUIRE SC_OUTPUTS_SUM >= N` | surface/IR FOR EACH entry |

Substrate multi-output fixtures: `Sc_fixture.a1_multi_output_{accept,reject}_ctx`
(`[6;4]` sum 10 / `[2;1]` sum 3).

Named tests:

- `test_a1_sc_outputs_foreach_accept` / `_reject`
- `test_a1_sc_outputs_foreach_blob_differs`
- `test_a1_surface_sc_outputs_sum_parse`
- `test_a1_surface_sc_outputs_sum_eval` — same residual UPLC, multi-output Data → opposite CEK

---

## Stable host message contracts (cross-referenced by tests)

- `ABAS-REQUIRE: <user message>` — failed `Require` (`require_fail_message`).
- `ABAS-COERCE: DIM declared <T> but init is <K> — no implicit coercion` —
  type mismatch (`Basic_types.check_init`), surfaced from both IR and surface.
- `ABAS-BOUND: FOR exceeds UP TO N (range length M)` — FOR range exceeds bound.
- `ABAS-RESIDUAL-BOUND: …` — residual list/range/map-values/outputs exceeds `Residual.max_n` (8).
- `ABAS-RESIDUAL: …` — residual reject (sum/lovelace/C01 product error term).
- `ABAS-RESIDUAL-MAP: …` — residual map named but not declared (defensive lower guard).
- `ABAS-RESIDUAL-TX_OUTPUTS: …` — residual Tx.Outputs stand-in named but not declared (defensive lower guard, W15).

---

## Open gaps (not claimed by this freeze)

This is **not** goal completion. Honest open items carried forward:

1. **Tx.Outputs multi-output FOR EACH / sum fold** — **A1 closed** for
   residual FOR EACH sum over SC Data outputs list + surface
   `REQUIRE SC_OUTPUTS_SUM >= N` (see A1 section above). Still open
   (non-blocking / Tier-3 polish): multi-asset Map Value decode per TxOut,
   surface keyword `FOR EACH o IN SC.OUTPUTS` sugar (alias of SC_OUTPUTS_SUM),
   W15 host `TX_OUTPUTS` stand-in remains for teaching demos only.

2. **Full BASIC** — the AdaBasic surface is a teaching dialect (host-folded
   `REQUIRE`/`IF`/`EVALUATE`/`FOR`, residual `REQUIRE SUM` / `FOR RESIDUAL` /
   `MAP_SUM` / `TX_OUTPUT_SUM`). It is not a full COBOL/BASIC language (no file
   section, no working-storage, no full arithmetic expressions beyond
   host-folded `Add`/`Gt`/`Ge`/`Eq`; no runtime `SET m(k) = v` mutation).

3. **Ledger costs** — `pluc`-based cost measurement now exists as a W11
   **optional** slice (`adabasic cost FILE.abas` CLI + `Residual.pluc_cost_*`
   helpers + 5 OUnit cases), but it is **not** a full ledger-era conformance
   report: it measures the bare-program cost (the residual-sum program ignores
   `ctx`, so its cost is a fixed constant), not an applied-to-script-context
   validation cost, and it is not a budget/ex-budget model. See the
   *W11 (optional) — pluc ledger-cost* inventory below.

4. **No product CLI/LSP** — W8 ships a product-**ish** teaching invoke path
   (`adabasic` binary: `eval`/`compile`/`check`/`parse`), not a full product
   binary (no LSP, no cost report). The CIP-57 blueprint emit (A5) is now
   wired (`compile --blueprint`); it is a single-validator CIP-57-shaped
   stub, not a full commercial multi-validator product.

5. **Class-A `source_map_locs`** — FE emits a valid (empty table) source map;
   full location tables are not yet supplied by the FE.

6. Multi-session goal-complete / `FOUR-COMPLETE-STATUS` edits are out of ACL
   (coordinator-owned).

---

## Evidence bullets (≥10, non-residual surface/IR coverage)

Each bullet names a real registered OUnit test id and what it proves.

1. **`test_compile_smoke_artifacts`** — the `cabol.adabasic` package produces
   non-empty UPLC text from the smoke program with no `Error` diagnostics.
2. **`test_basic_ir_require_positive_ok` / `..._fail`** — host-folded `REQUIRE`
   compiles to UPLC for both accept (`x=5`) and reject (`x=0`) paths.
3. **`test_basic_types_int_kernel` / `test_basic_types_enum_table`** — INT
   surface maps to `Kernel.Types.Lovelace` and the Status ENUM tag table
   accepts known tags / rejects unknown tags.
4. **`test_m3_if_true_accepts` / `test_m3_if_false_rejects`** — Ada-style IF
   host-folds the `Gt` condition and commits the THEN/ELSE branch.
5. **`test_m3_evaluate_ok_branches` / `..._rejects` / `test_m3_c01_compile`** —
   EVALUATE (SELECT CASE) over a Status enum scrutinee: accept/reject branches.
6. **`test_m3_coerce_reject` + surface typing rejects** — no implicit coercion:
   INT←BOOL / BOOL←INT rejected with a stable `ABAS-COERCE` message.
7. **`test_m3_explain_control_flow` + `test_abas3_nested_for_explain`** — the
   teaching `explain` path emits IF/EVALUATE/nested-FOR step lines.
8. **`test_abas3_for_accept_eval` / `..._reject_eval` / `..._bound_exceed`** —
   ABAS-3 bounded FOR host-folds accept/reject + bound check.
9. **`test_abas3_nested_for_accept_eval` / `..._reject_eval`** — nested FOR
   exposes the outer index to the inner REQUIRE.
10. **`test_abas3_surface_for_eval` / `test_abas3_surface_nested_for_*`** —
    surface FOR and nested FOR (`FOR … NEXT` with depth-aware pairing).
11. **`test_c01_sc_fixture_accept_reject` + `test_c01_evaluate_be009_observational`
    + `test_surface_c01_evaluate_be009`** — C01 from `Sc_fixture` → UPLC +
    non-empty `source_map_v3`, observationally evaluated.
12. **`test_abas4_purpose_minting` + `test_abas4_multi_purpose_source_map`** —
    all six Plutus V3 purposes (IR fixture + surface `PURPOSE` parse).
13. **`test_surface_error_corpus`** — ≥25 (currently ~56) distinct bad sources
    each fail with a non-empty **located** message.
14. **`test_abas0_pretty_roundtrip_for_function_purpose`** — one program with
    PURPOSE + FUNCTION + FOR pretty-prints and round-trips.
15. **`test_abas1_explain_for_and_function`** — `Basic_ir.explain` lists
    FUNCTION, emits CALL/FOR lines.
16. **`test_w12_for_each_residual_alias`** (W12) — `FOR EACH RESIDUAL` surface
    alias parses to the same `Residual_for` node, emits byte-identical UPLC to
    the canonical `FOR RESIDUAL` form, accept/reject parity.
17. **`test_w12_for_each_residual_negatives`** (W12) — six malformed `FOR EACH
    RESIDUAL` inputs each fail with a non-empty located message.
18. **`test_w13_cli_explain` / `test_w13_cli_format`** (W13) — the dossier §18/§23
    `explain` + `format` CLI subcommands emit the prose BasicIR walk and the
    canonical keyword surface; `format` round-trips through the parser
    (`test_w13_cli_format_roundtrip`).
19. **`test_w13_const_require` / `test_w13_const_if_and_pretty`** (W13) —
    `CONST` (dossier §9) folds into env: `x=10 >= Threshold=6` accept, `x=5`
    reject; pretty renders `CONST Threshold = 6` + `IF x >= Threshold`;
    explain lists the CONST.
20. **`test_w13_comparison_ops_eval`** (W13) — all six comparison operators
    (`>`/`>=`/`=`/`<`/`<=`/`<>`) host-fold to expected accept/reject on `x=5`
    vs `5` (dossier §11 plain readable comparison surface).

---

## ABAS WP bar map (W13 evidence snapshot)

Which ABAS work-package bars are met by the corpus (named tests), and the
honest residual that keeps each from full dossier `done`. A WP is **partial**
unless every residual it names is closed; "meets the evidence bar" means the
named evidence exists, not that the WP is full DoD.

| WP | Bar (full done means) | Evidence (test ids) | Residual (why not full `done`) |
|----|-----------------------|---------------------|--------------------------------|
| **ABAS-0** | Full keyword surface + formatter + located errors | `test_surface_error_corpus` (~56 located cases), `test_abas0_pretty_roundtrip_for_function_purpose`, `test_surface_pretty`, `test_surface_evaluate_pretty`, **`test_w13_const_*`** (CONST dossier §9), **`test_w13_comparison_ops_eval`** (`<`/`<=`/`<>` dossier §11) | Not a full COBOL/BASIC keyword surface (teaching dialect); no record/CHOICE/`END TYPE` block forms; empty source-map location tables |
| **ABAS-1** | Nominal typing, no implicits, BasicCore, explain from IR | `test_abas1_explain_for_and_function`, `test_m3_explain_control_flow`, `test_m3_coerce_reject`, `test_basic_types_*`, explain covers all 9 IR constructors + lists CONST (W13) | No nominal typing beyond INT/BOOL/ENUM host kinds; explain is host-fold teaching, not a typed IR |
| **ABAS-3** | Choices, functions, bounded loops | `test_abas3_for_*`, `test_abas3_nested_for_*`, `test_abas3_surface_function_eval`, `test_w7_*_residual_sum_*`, `test_w10_*_residual_for_*`, `test_w12_for_each_residual_alias`, `test_w14_map_*` (MAP values walk), **`test_w15_tx_outputs_*`** (W15 Tx.Outputs stand-in walk) | No real decoded `Tx.Outputs` FOR EACH; bounded loops are host-fold / residual stand-in (incl. W15 outputs stand-in), not on-chain outputs walk |
| **ABAS-4** | Purposes + tooling (CLI/diagnostics) | `test_abas4_purpose_minting`, `test_abas4_multi_purpose_source_map`, `adabasic` CLI (**version/compile/eval/cost/check/parse/explain/format**; **`test_w13_cli_*`**), **`test_a5_*`** (`compile --blueprint` CIP-57 stub, A5) | No LSP, no full cost report (pluc teaching path only); blueprint emit is now wired (A5, single-validator CIP-57 stub); `explain`+`format` were the missing dossier-listed tooling subcommands, now wired |
| **ABAS-5** | Audit preview pack | this file + `AUDIT-PREVIEW.md` + freeze string `adabasic version` | External review not done; not goal-complete (see open gaps) |
