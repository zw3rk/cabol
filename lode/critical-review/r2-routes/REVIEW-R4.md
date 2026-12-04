Reviewer: codex gpt-6.1-sol, lane 77 review r4 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11

## Verdict: REVISE

**One BLOCKING regression:** restricting `lower_si` to entry-head lowering removes the only ScriptInfo kind check on supported whole-context-variable routes whose helpers destructure the context. Five independently compiled helper/library routes change from rejection at `ce729eb1e` to acceptance at `6c6122ed0`, for all four non-Constr Data kinds at both default and `-O1` (40 reject-to-accept cells). BASE `af229f683` accepts these inputs too; returning to BASE behavior does not preserve the accepted lane's rejection contract.

The headroom repair and the specifically claimed artifact identities reproduce. They do not establish that every removed helper check was redundant.

Reviewed `git diff ce729eb1e 6c6122ed0` on branch `family/r2-routes-20261112`, HEAD `6c6122ed0ed76c4720fc3fde6384ef8730509aed`. Read the order, author report, measurement and survey scripts/results, and the earlier review including its superseding round-2b acceptance and corrected envelope-only specification. No source fixes or tracked-worktree writes. Evidence paths below are relative to this review directory.

## BLOCKING

### B1. A helper can be the first and only ScriptContext destructuring site

Minimal complete program (`whole-helper.clog`):

```prolog
:- module(review_probe, [main/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(main/1).
:- predicate(helper/1).
:- argument(helper/1, 1, script_context, in).
:- determinism(helper/1, semidet).
helper(script_context(_Tx, _R, _Info)).
main(Ctx) :- helper(Ctx).
```

Use a valid spending ScriptContext, then replace only its third field with `I 0`. The TxInfo remains Constr 0 with exactly 16 fields. `whole-helper.contexts.json` records the complete positive control and each mutation; `minimal-contexts.json` also supplies a smaller valid-envelope argument with `I 0` for reproduction.

| Input | BASE default / -O1 | ce729eb1e default | ce729eb1e -O1 | 6c6122ed0 default / -O1 |
|---|---|---|---|---|
| Valid spending context | accept / accept | accept | accept | accept / accept |
| ScriptInfo = `I 0` | accept / accept | reject, builtin fault | reject, error term | **accept / accept** |
| ScriptInfo = `B #00` | accept / accept | reject, builtin fault | reject, error term | **accept / accept** |
| ScriptInfo = `List []` | accept / accept | reject, builtin fault | reject, error term | **accept / accept** |
| ScriptInfo = `Map []` | accept / accept | reject, builtin fault | reject, error term | **accept / accept** |
| ScriptInfo = `Constr 99 [I 7, B #78, List []]` | accept / accept | accept | accept | accept / accept |

Accept means evaluator exit 0 and unit; rejects have exit 6. These are executions of production CLI output with the pinned pluc, not compile failures counted as rejects. The `-O0` supplementary probe also changes `I 0` from an explicit error term to acceptance (`O0-results.json`).

**Changed location:** `src/cardalog/locked_lower_common.ml:1071`, the new `&& head_si_check` condition. The flag defaults to false at `:967`. `inline_clause` calls `lower_pattern` without the flag at `src/cardalog/locked_lower.ml:814`; only `lower_entry_clause` passes true at `:828`. For `main(Ctx)`, the entry pattern is a raw `P_var`, so setting the flag there performs no ScriptInfo check. That head has `Purpose_none` (`src/cardalog/locked_heads.ml:389`), and `backend_purpose` returns no gate for it (`src/cardalog/locked_lower.ml:857`). The inlined helper therefore has neither of the dominating checks asserted in the new comment at `src/cardalog/locked_lower_common.ml:1058`.

The same behavior reproduces through these routes, each with valid-context acceptance on all three revisions and all four non-Constr reject-to-accept changes at default and `-O1`:

| Probe | Route that first destructures the context |
|---|---|
| `whole-helper` | Entry variable → typed helper matching `script_context(_,_,_)` |
| `whole-layers` | Entry variable → layer1 → layer2 → that helper |
| `whole-library-redeemer-layers` | Entry variable → layer1 → layer2 → library `context_redeemer/2`, then `redeemer_constr_tag/2` |
| `whole-library-tx-layers` | Entry variable → layer1 → layer2 → library `context_tx_info/2`, then a successful `tx_signer/2` read |
| `whole-library-datum-layers` | Entry variable → layer1 → layer2 → `context_redeemer/2` and a successful library `tx_output_datum_integer/4` read |

The last route reads an actual inline output datum, tag 5 / field 0 = 42, from a pubkey output. The datum positive control succeeds; the malformed ScriptInfo alone causes the prior rejection. Reading the redeemer, transaction or datum does not imply that the ScriptInfo was already checked.

Preserve the kind check when no dominating check of the same value has been established. The CU-125 checks can be redundant without every inlined context match being redundant. Pin the helper-only routes through actual evaluator inputs when repairing this. The bare R1 accept-any contract need not change.

Evidence: `probe.py`, all five `.clog` sources and their `.contexts.json` files, `BASE/results.json`, `PRE/results.json`, `HEAD/results.json`, generated UPLC, and `comparison.json`. The comparison records exactly 40 verdict/rejection-kind differences between PRE and HEAD; every one is the acceptance regression above.

## Other verified behavior

- **R2 variable heads, with and without a transaction read:** `R2-var` and `R2-tx` retain valid-context acceptance and reject Integer/Bytes/List/Map ScriptInfo on PRE and HEAD. Default rejects by builtin fault; `-O1` by error term. `R2-var` additionally retains the error term at `-O0`. Arbitrary Constr tag/payload stays raw. Both R2 programs' UPLC text and Flat bytes are identical PRE→HEAD at default and `-O1`: Flat sizes 225/645 bytes for no-read and 350/891 for signer-read.
- **R2 body library reads:** `R2-body-redeemer` and `R2-body-datum` retain those same rejection results. Their constructor entry heads supply the surviving SI check.
- **Named purpose heads:** all six unused-purpose fixtures, all six with an added successful `tx_redeemer_constr(0)` body, and the spending head with a successful datum-library body accept their matching valid context and reject each non-Constr ScriptInfo on BASE, PRE and HEAD, at default and `-O1`. No new acceptance or rejection-kind difference in these cells.
- **R1:** both `main(_).` and `main(Ctx).` remain accept-any for the six supplied inputs, with identical PRE/HEAD UPLC and Flat artifacts at both levels.
- **Static refusals are separate:** directly calling `context_redeemer/2`, `context_tx_info/2`, `tx_redeemer_constr/1`, or the implicit datum reader from a whole-variable entry, and calling the redeemer reader from `main(_)`, produces `CLOG-E3101` on all three revisions. These five programs are excluded from runtime verdict counts. That direct-call restriction does not prevent the typed-helper counterexamples above. Its transitive enforcement is a baseline matter, not a second new finding in this diff.

`probe.py` covers 29 source programs at two levels on each revision: 24 compile successfully per revision, producing **864 completed pluc evaluations**. The supplementary `-O0` probe adds 12 evaluations. Every runtime row has a valid evaluator result; experiment errors are not counted as rejection.

## Headroom and artifact measurements

`measure.py` freshly compiled CU-125, the locked fixture and owner_wins using all three built revisions. For every CU-125 cell, wrapping by the reported maximum succeeds, and wrapping by maximum + 1 exits 2 with `Term nesting too deep in flat encode`. Thus these are checked boundaries, not just successful floor probes.

| Level | BASE headroom | PRE headroom | HEAD headroom | Unchanged floor | Flat bytes BASE / PRE / HEAD |
|---|---:|---:|---:|---:|---|
| default | 327 | 326 | 327 | 327 | 1850 / 1865 / 1850 |
| -O0 | 11 | 6 | 11 | 11 | 4852 / 4939 / 4852 |
| -O1 | 19 | 14 | 19 | 19 | 4816 / 4903 / 4816 |
| -O2 | 171 | 168 | 171 | 171 | 4108 / 4185 / 4108 |

CU-125's UPLC text and pinned-pluc Flat bytes are byte-identical BASE→HEAD at all four levels. The fixture and owner_wins also have identical BASE/HEAD text and Flat bytes at every level: **12/12 artifact pairs**, each checked in both representations. Evidence: `measure-results.json` and the corresponding artifacts and wrap probes.

`test_guard_blueprint` passes **4/4**, including its envelope/headroom case. The file and floors are unchanged between BASE, PRE and HEAD; source bytes were compared against each Git revision. `git diff --check ce729eb1e 6c6122ed0` passes.

The author's r4 survey JSON is exactly equal to its r3 counterpart (`r3/work/results-r3.json` versus `r4/work/survey/results-r4.json`). This is an inspection of retained survey evidence, not a new execution of that survey. It covers the R2 constructor-entry programs, not the helper-only routes in B1.

## Nonblocking notes and limits

1. The author's retained `measure/results-main.json` contains a Python fee-calculation error for each rejecting CU-125 row, with no measured CPU/memory. `results-fixed.json` records null costs for those rejecting rows. The independent byte identity establishes the unchanged artifact; no numerical rejecting-path execution-cost measurement is claimed here.
2. The extra `named-datum-spending` probe at PRE/-O1 cannot Flat-encode because it exceeds pluc's nesting limit. Its text program still evaluates successfully on the valid control and rejects malformed ScriptInfo. BASE and HEAD Flat-encode that probe. This is another instance of the repaired nesting cost, not an experiment error or a reason to ignore B1.
3. No additional blocker was found in the two-file diff. The requested headroom and entry-artifact checks pass, but the unconditional removal of helper checks needs revision. No full suite or family-wide requalification was run for this focused review.

## Commands and provenance

- HEAD: `DUNE_CACHE=disabled timeout 900 direnv exec . dune build -j 1 @install` — exit 0.
- BASE/PRE: extracted `git archive af229f683` and `git archive ce729eb1e` into `BASE-src/` and `PRE-src/` under this review directory. Built sequentially from each directory with `DUNE_CACHE=disabled timeout 900 direnv exec /Users/angerman/Projects/zw3rk/cabol-r2routes dune build -j 1 @install` — both exit 0. Logs: `BASE-build.log`, `PRE-build.log`. Relevant source bytes were verified against Git; compiler digests and full revision IDs are in `comparison.json`.
- Focused executable build: `DUNE_CACHE=disabled timeout 180 direnv exec . dune build -j 1 test/cardalog/test_guard_blueprint.exe` — exit 0.
- Focused run: `timeout 240 <worktree>/_build/default/test/cardalog/test_guard_blueprint.exe`, from this scratch directory, with `OUNIT_RUNNER=sequential`, scratch `TMPDIR` and the pinned pluc directory first on PATH — 4 tests OK; `guard-blueprint.log`.
- `PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 <review-dir>/probe.py BASE` and likewise `PRE`, `HEAD` — completed comparisons above. The first PRE pass stopped on the additional named-datum Flat nesting failure; the rerun records that failure separately and completes its actual text evaluations. Final results contain no runtime setup failures.
- `PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 <review-dir>/measure.py` — exit 0; all asserted headroom boundaries and artifact identities hold. Each individual CLI compile has a 120-second timeout; each pluc invocation is bounded to 30 or 60 seconds.
- All evaluations use only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. No reference evaluator, full `dune test`, pushes, stash operations, commits, or source fixes. Worktree status remains clean. Scratch and this review are confined to the requested review directory.
