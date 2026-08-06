# WO Karda W16 — KARD-4 real fusion source_map_locs + KARD-5 pluc (CLOSING)

**Lane:** karda · ACL: `src/karda` `test/karda` only · `make test-karda`  
**Process:** Implement under ACL in this worktree. Prefer GLM; if hang, middle-manager implement under ACL is OK if logged.

## Goal

Close KARD-4 and KARD-5 under residual bar with **real** fusion maps — not empty skeleton.

## KARD-4 (required)

1. Add helper e.g. `fusion_source_map_locs ~name` building
   `Backend_input.source_map_locs` with **non-empty**:
   - `loc_map`: at least 2 named sites (e.g. `filter_keep`, `map_apply`, `acc_add`) with real `Cabol_common.Ast.loc` records (filename like `karda:fusion:<name>`, line/col distinct)
   - `use_locs`: same or overlapping names as use-sites
2. In **`compile_bulk_filter_map_sum_list_walk_residual` only**:
   - `emit_source_map = true` (config)
   - `source_map_locs = Some (fusion_source_map_locs ~name)` — **not** `None`
3. Test **must fail** empty skeleton:
   - Assert `source_map_v3` is `Some s` and `s` contains mapping content (e.g. substring `loc_map` / `mappings` / named site names like `filter_keep` or `map_apply`)
   - Assert `loc_map` length concept via map JSON content length and name mentions — **not** only `String.length s > 10`
4. Optional: `pluc_cost_of_fusion_residual` if not already on this tip; test cpu>0 when pluc on PATH.

## KARD-5 (required if missing on tip)

- `pluc_cost_of_scan_residual` + test cpu/mem > 0 when pluc on PATH (scan residual program already exists from W14).

## Review must say

```
KARD-4: done under residual bar (real fusion source_map_locs)
KARD-5: done under residual bar (scan + pluc cost)
```

## Non-goals

- Controller edits; full recursive table kernels; goal-complete flag.

## Verify

`make test-karda` green. Commit `karda(W16): real fusion source_map_locs + scan pluc`.
