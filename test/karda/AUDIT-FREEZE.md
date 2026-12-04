# Karda — Audit Freeze (KARD-6, W14)

This is the **freeze manifest** for the Karda ArrayCore/table frontend. It
exists to be an honest, greppable index of what is actually shipped under
`src/karda` + `test/karda` at the W14 freeze, with the residual accept/reject
paths named by their OUnit case labels and the open work called out plainly.
It is a manifest, not a finished external audit report (the W4 narrative
lives outside this worktree's ACL in
`lode/language-family/karda/AUDIT-PREVIEW.md`; this file is the ACL-scoped
mirror under `test/karda/` that sits next to the OUnit corpus backing every
bullet, so an FE worktree always has the evidence map at hand).

**Lane:** karda · ACL `src/karda` `test/karda` · `make test-karda`
· **W14 baseline:** 117 cases, all green.

**Freeze version:** `karda 0.0.0` (the `language_version` embedded by every
compiled residual — see `language_version = "0.0.0"` in
`Array_core.compile_*`). This is the version string an external reviewer
should quote against the artifact. It is `0.0.0` because Karda is a prototype,
not a product release; bumping it is gated on closing the §4 open items.

```
FREEZE-CANDIDATE: karda residual path W6–W14 (test-karda = 117;
                  KARD-1 keyed Value + mint/payout; KARD-3 treasury + pluc
                  cost; KARD-2 measured residual; KARD-4 filter+map fusion
                  evidence; KARD-5 scan-then-threshold residual; full table
                  fusion UPLC OPEN).
```

This is **not** goal-complete. KARD-2/4/5 remain **partial** — see the open
escalate table in §4.

## 1. The model in one paragraph

A Karda policy is reduced **host-side** over keyed rows carrying
`Cabol_kernel.Value.t`. The host does the finite table algebra
(map/filter/reduce/group_by/sum_lovelace/sum_values, keyed lookup, bounded
join). The on-chain residual is always one of:

- a plain `halt unit` / `error` decision program (host-decided boolean, via
  `compile_decision` under conservation/obligation proofs); or
- a **bounded list-walk fold** (`mkNilData`/`iData`/`mkCons`/`headList`/
  `tailList`/`unIData`/`addInteger` + `lessThanEqualsInteger`, unrolled for
  N ≤ 8) that decides accept/reject **on-chain** — the outcome is the runtime
  result of the fold, never a host constant; or
- a **multi-step integer chain** (`PAdd` + `PLte` under `TIf`) — the older
  bounded residual form retained for compatibility.

There is **no recursive on-chain fold, no unbounded table UPLC, no real row
`Constr` Data decode, no multi-column schema fusion, and no on-chain
join/group kernel**. The host prepares a flat `int list` (lovelace per row, or
per-pool total, or per-join-match contribution); the residual folds that list.
That is the central honesty claim of this freeze — the open table-fusion
escalate is §4.

## 2. Residual paths — shipped test anchors

OUnit case labels in `test/karda/test_karda.ml` (the strings in the `suite`
list). Grep these verbatim. Each residual path is covered by an accept/reject
pair plus anti-theater, empty, bound, and (where applicable) Minting-purpose
cases, verified observationally with `Eval_reference`.

### 2.1 W13 — KARD-1 keyed Value lookup host + mint/payout residual

Keyed lookup extended beyond lovelace to the full multi-asset `Value.t`
(`lookup_value` / `lookup_token_amount`), plus a self-contained mint/payout
example residual (`compile_mint_payout_residual`) that reads the keyed due via
`lookup_lovelace` and residual-folds the paid amounts. Threads
`Script_context.purpose` so the example models a Minting-policy payout.

- `"W13 keyed Value lookup (multi-asset bag + token)"` — full `Value.t` at a
  key + per-asset-class read (host keyed Value lookup).
- `"W13 mint/payout residual accept (keyed due)"` — 2 ADA + 1 ADA ≥ 3 ADA
  keyed due ⇒ unit (residual `PAdd` + `PLte`).
- `"W13 mint/payout residual reject (short)"` — 1.5 ADA < 3 ADA due ⇒ Failure.
- `"W13 mint/payout residual Minting purpose"` — `purpose = Minting` stamped.
- `"W13 mint/payout missing key raises"` — absent key ⇒ `Invalid_argument`
  (no ambient null).

### 2.2 W13 — KARD-3 group treasury residual + pluc cost report

The treasury payout residual (`compile_treasury_residual`): a payment table
grouped by recipient; each pool's lovelace host-summed (`group_pool_totals`);
the per-pool totals residual-folded into a treasury-wide sum and accepted iff
it covers the treasury obligation. Distinct from a single-pool group residual:
folds across **all** pools. Plus the KARD-3 pluc cost report
(`pluc_cost_of_group_residual` + `string_of_pluc_cost`).

- `"W13 treasury residual accept (cross-pool fold)"` — pools [2M;2M;1M] ≥ 4M
  obligation ⇒ unit (residual `PAdd` + `PLte`).
- `"W13 treasury residual reject (obligation miss)"` — pools 3M < 4M ⇒ Failure.
- `"W13 treasury residual Minting purpose"` — `purpose = Minting` (vesting).
- `"W13 string_of_pluc_cost rendering"` — `"cpu=N mem=N"` / partial /
  `"unmeasured"` (pure formatter).
- `"W13 group residual pluc cost report (measured bar)"` — group-sum
  list-walk residual ⇒ real `pluc` cpu>0 mem>0 (skips without pluc).

### 2.3 KARD-1/KARD-3 — keyed lookup + payout residual (pre-W13)

- `"keyed lookup first/all/missing"` — `lookup`/`lookup_all`/`lookup_lovelace`
  (lovelace-only host keyed lookup; W13 adds the Value variant).
- `"payout residual accept (lookup+group)"` / `"payout residual reject
  (lookup+group)"` — keyed due + `group_pool_amounts` + residual fold.
- `"C05 lovelace conservation ok"` / `"C05 lovelace conservation minted
  reject"` — mint residual (Eval_reference Failure on minted lovelace).
- `"C05 full value conservation ok"` / `"C05 full value conservation token
  miss"` — multi-asset conservation.
- `"C02 obligation covering accept"` / `"C02 obligation short reject"` —
  host-decided `Value.contains`.

### 2.4 W6–W11 — bounded list-walk bulk/group/join/filter/map/fusion residuals

All N ≤ `max_bulk_residual_n` (8); each is a real `List Data` walk decided
on-chain under `Eval_reference`. Shared by KARD-2 (bulk), KARD-3 (group),
KARD-4 (join), KARD-5 (matrix), W7 (filter), W8 (tagged select), W9 (map),
W10 (filter+map fusion), W11 (table→list-walk bridge).

- bulk: `"list-walk bulk sum accept/reject/empty"`, `"list-walk cost grows
  with N"`.
- group: `"group list-walk residual accept/reject"`.
- join: `"join list-walk residual accept"`.
- matrix: `"matrix list-walk residual accept"`.
- filter: `"filter-sum list walk accept/reject/all dropped/cost grows/empty/
  bound enforced"`, `"filter-sum stronger than plain sum"`.
- tagged select: `"tagged list walk accept/reject/tag selectivity/empty/bound"`.
- map: `"map-sum list walk double/delta accept/reject"`, `"map-sum transforms
  elements"`, `"map-sum list walk empty/cost grows/bound enforced"`.
- filter+map fusion: `"filter-map-sum list walk double/delta accept/reject"`,
  `"filter-map-sum fusion is real"`, `"…empty/cost grows/bound enforced"`.
- table bridge: `"table→list-walk bridge accept/reject/empty/cost grows/==
  W6 list-walk/bound enforced"`.

### 2.5 W12 — KARD-2 measured residual cost (pluc)

The KARD-2 measured-residual-emission bar: the bulk list-walk residual is
measurable in real Cardano execution units via `pluc --costs-stdout`
(`pluc_cost_of_residual` / `parse_pluc_cost` / `pluc_on_path`).

- `"W12: parse_pluc_cost both axes"` / `"large numbers"` / `"garbage line"`
  — pure parser (unconditional).
- `"W12: pluc cost of N=2 table residual (measured bar)"` — real `pluc`
  cpu>0 mem>0 (skips without pluc).
- `"W12: measured cost grows with N"` — cpu(N=4) > cpu(N=2) (real ledger units).

### 2.5b W14 — KARD-5 scan-then-threshold list-walk residual (scan rung)

A new residual path distinct from the W6 list-walk bulk sum: walk amounts
left-to-right maintaining a running **prefix sum**, and accept as soon as
**some non-empty prefix sum** reaches the threshold (short-circuits on the
first hit). Genuinely different from W6 (final-only) — with negative amounts
a mid-list prefix can hit while the final sum falls short
(`bulk_scan_sum_list_walk_residual_program` / `compile_bulk_scan_sum_list_walk_residual`).

- `"scan list-walk residual accept"` — `[5;5;5]` @ thr 8 → prefix 10≥8 ⇒ unit
  (Eval_reference).
- `"scan list-walk residual reject"` — `[5;5]` @ thr 12 → prefixes [5;10]
  all <12 ⇒ Failure.
- `"scan list-walk residual empty"` — `[]` → empty `List Data` built, zero
  walk steps, no per-step `PLte`, direct `TError` ⇒ Failure.
- `"scan list-walk cost grows with N"` — uplc_text length grows N=1→4.
- `"scan N bound enforced"` — 9-element amounts ⇒ `Invalid_argument`.
- `"scan prefix-threshold accept (mid-list hit)"` — `[10;-8;3]` @ thr 9 →
  prefix 10≥9 ⇒ unit under W14, while the W6 final-only residual (final 5<9)
  rejects as the control (scan differs from bulk sum).

### 2.6 KARD-6 — axis/key diagnostic (seed)

Pure-string diagnostics over a `group_by` axis (missing key, duplicate key,
empty axis). Seed only — not a compiler `Diagnostic` list, not a plan viewer.

- `"axis key diagnostic clean ok"` / `"duplicate"` / `"missing"` /
  `"empty axis"` / `"axis key findings structured"`.

### 2.7 KARD-0 — host surface + pretty round-trip

- `"array_core pretty table/decision seed"`, `"table pretty surface seed"`.
- `"KARD-0 pretty round-trip (string_of_table ↔ table_of_string)"` —
  lovelace-only schema round-trips; malformed cells rejected.

## 3. KARD WP bar map (W14 evidence snapshot)

Which KARD work-package bars are met by the corpus (named tests), and the
honest residual that keeps each from full dossier `done`. A WP is **partial**
unless every residual it names is closed; "meets the evidence bar" means the
named evidence exists, not that the WP is full DoD.

| WP | Bar (full done means) | Evidence (test ids) | Residual (why not full `done`) |
|----|-----------------------|---------------------|--------------------------------|
| **KARD-0** | Array/table host + surface/formatter | `test_array_*`, `test_array_pretty_table`, `test_table_pretty_seed`, `test_array_pretty_round_trip` | Host ArrayCore only (no real on-chain table kernel); pretty is lovelace-only single-line |
| **KARD-1** | Value + keyed lookup; mint/payout example | `test_keyed_lookup`, `test_w13_keyed_value_lookup`, `test_payout_residual_*`, `test_conservation_lovelace_*`, `test_w13_mint_payout_residual_*`, `test_contains_*`, `test_obligation_*` | Residual walks a host-prepared lovelace list, not a decoded on-chain `Value` map; keyed due read is host-side |
| **KARD-2** | ArrayCore → CPS bulk or measured residual + cost measurement | `test_bulk_sum_residual_*`, `test_bulk_sum_list_walk_*`, `test_residual_cost_size_grows`, `test_w12_parse_pluc_cost_*`, `test_w12_pluc_cost_*`, `test_bulk_scan_sum_list_walk_*` | **No unbounded UPLC fold** (unrolled N ≤ 8); **no on-chain table rows as Data**; pluc cost is provisional 0.2.0, not a budget model — **measured residual bar met (W12); full recursive table-kernel UPLC still escalate** |
| **KARD-3** | Group/keyed tables; treasury payout; cost report | `test_group_sum_residual_*`, `test_group_sum_list_walk_*`, `test_w13_treasury_residual_*`, `test_w13_pluc_cost_of_group_residual`, `test_payout_residual_*` | Host `group_by` + host per-pool summation; residual folds a flat per-pool-total list, not on-chain group/table fusion |
| **KARD-4** | Bounded joins + fusion; audit-normal; source maps for fusion | `test_join_sum_residual_*`, `test_join_sum_list_walk_*`, `test_bulk_filter_map_sum_*`, `test_filter_map_fusion_is_real` (W10 filter+map fusion = **bounded fusion evidence**; see `W14-FUSION-EVIDENCE.md`) | Host inner equi-join; on-chain join/group/table **fusion UPLC OPEN**; empty source-map location tables |
| **KARD-5** | Scans/higher-rank only with cost evidence | `test_matrix_row_sum_residual_*`, `test_matrix_sum_list_walk_*`, `test_matrix_bound_enforced`, `test_bulk_scan_sum_list_walk_*` (W14 scan-then-threshold residual = **scan rung**; see `W14-SCAN-RESIDUAL.md`) | Dense matrix seed only (N/M ≤ 4); scan **rung** landed (some-prefix walk, N ≤ 8) but no higher-rank ArrayCore scan kernels / unbounded scan / scan over row `Constr` Data |
| **KARD-6** | Tooling + audit preview | this file + `AUDIT-PREVIEW.md` + `test_diagnostic_axis_key_*` + `test_axis_findings_structured` | External review not done; no product plan viewer / CLI cost suite; axis diagnostics are pure-string seed |

## 4. Open gaps (the escalate table fusion — NOT claimed by this freeze)

This is **not** goal completion. The decisive open item is the **on-chain
table fusion UPLC** that the controller's escalate decision
(`FOUR-COMPLETE-STATUS.md` §Escalation) gates KARD-2/4/5 `done` on. Until the
user escalates, KARD-2/4/5 stay **partial**.

### 4.1 Escalate table fusion (KARD-2/4/5 — the central open item)

Full recursive ArrayCore table-kernel UPLC is **not landed**:

1. **No unbounded UPLC fold.** Every list-walk residual is unrolled to
   N ≤ `max_bulk_residual_n` (8). A recursive on-chain fold
   (`PChooseList` / recursive `letcont`) is still open. **W14 ships a scan
   residual** (`bulk_scan_sum_list_walk_residual_program`, the KARD-5 scan
   rung) but it is likewise unrolled N ≤ 8; the unbounded scan/fold is still
   open.
2. **No table-fusion UPLC kernels.** The measured/walked residuals walk a
   **host-prepared flat lovelace list** (per-row, per-pool-total, or
   per-join-match). Full on-chain ArrayCore map/filter/group/reduce over
   table rows (real row `Constr` Data, multi-column schema, table-level
   fusion) is not landed. W13's treasury residual host-sums each pool and
   residual-folds the per-pool totals — it does not walk table rows as Data
   on chain. **W14's scan residual walks a host-prepared flat `int` list,
   not row `Constr` Data; the W10 filter+map fusion is the bounded fusion
   stand-in, not a full table-fusion kernel.**
3. **No on-chain join/group kernel.** `join_on` is a host inner equi-join;
   the residual folds a flat per-match amount list. On-chain join/group
   fusion UPLC is open (KARD-4).
4. **`pluc` cost model is provisional.** `pluc` 0.2.0 units are recorded and
   asserted directionally (cpu>0, mem>0, cost grows with N), but are not a
   final cost model and are not asserted at absolute thresholds. A production
   cost gate (fixed-unit budgets) remains open. **The W14 scan residual cost
   is asserted by `uplc_text` length growth, not yet by `pluc` real ledger
   units.**

### 4.2 Other open items

5. **`Value` map not walked on chain.** KARD-1's keyed Value lookup is a
   host read; the residual folds lovelace ints, not a decoded on-chain
   `Value` (multi-asset) map. A real on-chain multi-asset sum is open.
6. **No product CLI/LSP / plan viewer.** Karda ships a host IR
   (`Array_core` + `Table`) + smoke facade, not a product binary. The axis
   diagnostics are pure-string seed, not a plan viewer.
7. **Class-A `source_map_locs`.** FE emits a valid (empty table) source map;
   full location tables are not yet supplied by the FE.
8. **Multi-session goal-complete / `FOUR-COMPLETE-STATUS` edits are out of
   ACL** (coordinator-owned).

## 5. Do NOT claim

- Do **not** claim KARD-2/4/5 fully done — only evidence bars are met; the
  escalate table fusion (§4.1) is open and awaits the user escalate decision.
  W14 lands the KARD-5 scan rung and cites the W10 filter+map fusion as
  bounded KARD-4 fusion evidence, but neither closes the escalate.
- Do **not** claim the library exit is full complete.
- Do **not** claim on-chain table/join/group fusion or recursive table fold
  shipped.
- Do **not** mark the four-language-completion goal complete. This is one
  wave of KARD-5 scan-residual advancement + KARD-4 fusion evidence; the
  goal remains open.

## 6. Re-run

`make test-karda` — 117 OUnit cases at HEAD, all green. `pluc` 0.2.0 is on
PATH in the W13/W14 environment, so the pluc-dependent cost tests
(`test_w12_pluc_cost_*`, `test_w13_pluc_cost_of_group_residual`) **measure**
(not skip); they skip (not fail) on machines without `pluc`. The W14 scan
residual cost is asserted by `uplc_text` length growth, not by `pluc`.
