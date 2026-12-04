# V-C lane review — gap-closure w1 (cabol value/multi-asset CALL catalogue)

- worktree: `cabol-vc-gap01`, branch `family/vc-gap01`
- diff reviewed: `0de2afb39b6ebe75eaf2eae2b4253ea33d41fb19..HEAD` (4 commits,
  6 files, +2516/−0)
- reviewer: GLM-5.3 (gap-closure w1 lane review, fresh context)

## Verdict: REJECT

Five of the eleven new CALL probes are **compile-broken in their unbounded
configuration** (no declared OCCURS / value-map bounds — the default for a
fresh contract and the configuration the lane's own tests showcase), failing
with `[BE-CPS-WF] Free variable in CPS (compiler bug)`. The report does not
disclose this anywhere: its §2 semantics table asserts the unbounded census
lowerings work, and §6 (Uncertainties) lists six items, none of which is
this. Under the review contract, a defect found in the diff and not reported
is REJECT-grade. The defect itself is small and mechanically fixable (bind
the loop constants before the `fix` term, following the pre-existing idiom)
— the next round can land it; but the merge gate cannot pass on a report
that presents 5/11 broken forms as shipped, on the campaign's #1 gap class,
with four FE lanes building predicates on these targets.

## Findings

### F1 (blocking, REJECT-grade) — five new probes fail end-to-end compilation in the unbounded branch; not disclosed in the report

Reproduce (worktree at HEAD, build green):

```
DUNE_CACHE=enabled direnv exec . dune exec cabol -- compile <prog> --output out.uplc
```

with a minimal SPENDING contract whose LINKAGE declares no bounds and whose
MAIN calls the probe. Results (all run by this reviewer):

| Probe (no bounds declared) | exit | error |
|---|---|---|
| `count-output-assets` | 1 | `error: [BE-CPS-WF] Free variable in CPS (compiler bug): cao_pol_zero_20` + `cao_tok_one_7` |
| `count-input-assets` | 1 | same shape: `cai_pol_zero_20`, `cai_tok_one_7` |
| `count-mint-assets` | 1 | same shape: `cam_pol_zero_20`, `cam_tok_one_7` |
| `count-tx-outputs-at-script-with-asset` | 1 | `error: [BE-CPS-WF] Free variable in CPS (compiler bug): cwa_zero_7` |
| `count-tx-inputs-at-script-with-asset` | 1 | `error: [BE-CPS-WF] Free variable in CPS (compiler bug): cwi_zero_7` |
| the six sums / nth probes | 0 | compile clean |

The same five probes compile clean (exit 0) when the matching
`SCR-{OUTPUT,INPUT,MINT}-VALUE-{POLICIES,TOKENS}` or side `OCCURS` bounds
are declared — the defect is exactly the `None` branch of
`txinfo_occurs_bound` / `vc_count_value_assets_bounded_aware`.

Root causes, all in `src/cps/transform_v3_helpers.ml` (new code):

1. `inner_one` is declared (`:5394`) and used in the inner token walker's
   accumulator addition (`:5410`, `TPrimApp (PAdd, [TVar inner_acc; TVar
   inner_one], k_inner_add)`) but **never bound by any TLet** — a genuinely
   free variable (`*_tok_one_*` above).
2. `outer_zero` is referenced inside the outer `fix` body
   (`vc_count_value_assets`, `:5445`, `TApp (TVar inner_walker, [TVar
   inner_pairs; TVar outer_zero])`) but bound only at `:5467`, *after*
   `TLet (outer_walker, outer_fix, …)` — lexically outside the reference's
   scope (`*_pol_zero_*`).
3. `zero_v` in `vc_count_side_at_script_with_asset` (def at `:5173`) is
   referenced inside the walker's `fix` body (`:5239`, `TPrimApp (PLt,
   [TVar zero_v; TVar amount], k_pos)`) but bound only at `:5289`, after
   `TLet (walker_fn, fix_term, …)` at `:5288` (`cwa_zero_7` / `cwi_zero_7`).

The pre-existing unbounded walker in the same file
(`count_outputs_at_script_lookup`, `:2921–3010`) binds its loop constant
`one_v` **before** the `fix` term (`TLet (one_v, mk_value (VInt 1), … (TLet
(walker_fn, fix_term, …`), which is the established idiom the new code
deviates from. The working new walkers confirm the diagnosis from the other
side: `vc_nth_side_asset_lookup` binds `idx_zero` before `walker_fn` and
compiles clean.

Report angle (why this is REJECT and not REVISE): VC-REPORT.md §2 row
`count-output-assets` states "…two `fix` walkers otherwise" as the shipped
lowering, §5 claims the census classes retired/narrowed on the strength of
these probes, and §3's gate evidence (`make test-golden-uplc`,
`make compile-examples`) is presented as demonstrating no compile delta —
true only because no example or golden exercises any new name (no new
contract files, not in the ACL). Nothing in the 359-line report discloses
that five probes fail the compiler's own well-formedness gate in a default
configuration. Hidden defect per the return contract.

### F2 (blocking) — lane tests cannot see F1: all new-probe tests are transform-shape-only; no test compiles any new probe to UPLC

`test/test_call_cps.ml:7855–8745` (14 new tests) assert counts/presence of
`fix`, `PAdd`, `PLt`, `PEqualsData`, `TError` on `Transform.transform_program`
output only. That is why the broken unbounded walkers **pass**: e.g.
`test_vc_count_output_assets_unbounded_cps` asserts exactly `2` `fix`
builtins — the two ill-formed walkers exist, so the test is green while the
backend rejects the program. This reviewer ran the lane-scoped suites:

```
dune exec -j 1 test/test_call_cps.exe        → Ran: 129 tests … OK (exit 0)
dune exec -j 1 test/test_call_statement.exe  → Ran: 4 tests … OK (exit 0)
```

matching the report's §3 numbers. The COMMON-LAWS value-level law ("tests
that assert real semantics through the compiler, not just 'it parses'")
and WO-VC's definition of done are formally satisfied (concrete primop
assertions in the named exemplar style) but a single end-to-end `compile`
of each of the 11 spellings — the same `dune exec cabol -- compile` the
lane used for the fixture pins — would have caught all five failures
before the report claimed the catalogue landed. The next round must add a
compile-level test per new CALL name (one contract per probe through the
full pipeline, or goldens).

### F3 (minor) — corpus record drift outside the lane: CU-045 baseline predates the artifact

Spot-checks of 5 cabol corpus units against their `VERIFICATION.md`
recorded baselines (parse exit + diagnostic location):

- CU-001: recorded `74:36` — got `74:36`, exit 1 ✓
- CU-005: recorded `75:36` — got `75:36`, exit 1 ✓
- CU-016: recorded `208:36` — got `208:36`, exit 1 ✓
- CU-043: recorded `451:36` — got `451:36`, exit 1 ✓
- CU-045: recorded `295:36` — got `300:36`, exit 1 ✗ — **identical at the
  lane's base commit** `0de2afb39` (verified in a temp worktree, since
  removed): the drift is between the campaign record and the artifact, not
  caused by this lane (which touches no parser code). Controller-side
  corpus-record issue; no lane action.

### F4 (minor) — located-diagnostic tests pin file+line but not column

`vc_expect_located_error` (test_call_cps.ml, new helper) asserts the exact
message, `line_start`, and `filename` of the `Located` diagnostic but not
`col_start`, although the WO/Common-law demands exact `file:line:col`
positions and the raise path (`Error.raise_located !Utils.current_stmt_loc`)
carries the column. The 11 malformed-use assertions are otherwise exact and
valuable.

## Law-compliance checks (all passed — the lane's process is clean)

- **ACL**: diff touches exactly
  `src/cps/transform.ml`, `src/cps/transform_v3_helpers.{ml,mli}`,
  `test/test_call_cps.ml`, `test/test_call_statement.ml`,
  `lanes/VC-REPORT.md` — all inside WO-VC's ACL. No amendment needed; none
  claimed; WO-VC verified byte-identical between the worktree and the
  integration branch (`git show integration/corpus-idiomatic-translation-20260917:…/WO-VC.md` → diff empty).
  Ledgers, `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix` untouched (diff --name-only).
- **Additive-only**: +2516/−0 across all six files (`git diff --numstat`);
  no parser/grammar file touched; dispatch table rows are pure additions
  (`transform.ml:3861–3878`); no existing name, arity, or lowering modified.
  Corpus parse behavior identical to base (5-unit spot-check above; the one
  mismatch is pre-existing at base, F3). The report's §6.3 dynamic-CALL
  disclosure is accurate: no `CALL <identifier>` (unquoted) exists in
  `test/contracts/*.cabol` or `examples/**` (grep), so no existing program's
  codegen moves.
- **Fixture pins** (run by this reviewer at HEAD): digests
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (cabol),
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (pascard),
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (abas),
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (karda),
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (clog) —
  identical to the report's §4 pins; all five route commands exit 1, cabol
  diagnostic tail `10 | 01 SCRIPT-CONTEXT USAGE DATA TAG 0.` matches §4
  verbatim.
- **Commits**: 4 commits, plain messages, no `Co-authored-by:`/attribution
  trailers (full `%b` bodies inspected); branch `family/vc-gap01` has **no
  upstream** (`git rev-parse --abbrev-ref @{upstream}` → fatal) — never
  pushed; working tree clean.
- **No weakened tests**: zero deletions in test files (numstat 915+79
  insertions, 0 deletions).

## Correctness notes on the six working probes (checked, no findings)

`sum-output-value-of-asset`, `sum-reference-input-value-of-asset`,
`sum-input-lovelace`, `sum-output-lovelace`, `value-of-nth-input-asset`,
`value-of-nth-output-asset` all compile clean in both bounded and unbounded
configurations (each variant compiled end-to-end by this reviewer, exits 0).
Their fail-closed paths are real: out-of-range/negative runtime index lowers
to `TError "…index out of range"` (asserted via `vc_contains_terror`);
malformed value shapes error through `PUnMapData`/`PUnConstrData` at
runtime rather than returning 0; absent map keys contribute 0, matching the
established probe semantics. The empty-literal lovelace convention reuses
the pre-existing `is_empty_literal_operand` (36 occurrences at base). The
naming-decision section of the report (no alias `sum-input-value-of-asset` /
`sum-mint-value-of-asset`; existing names kept) is sound and honestly
argued. The report's §6.5 (Located diagnostics only for new names) and
§6.2 (reference-input per-slot map walkers) disclosures were verified
accurate against the code.

## Checks run (summary; commands and tails above)

1. `git log --oneline 0de2afb39..HEAD` → 4 commits; full bodies → no trailers.
2. `git diff --name-only/--numstat` → 6 ACL files, pure additions.
3. `git rev-parse --abbrev-ref family/vc-gap01@{upstream}` → fatal (local only).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` → 5 digests, match report.
5. Five route commands (`dune exec cabol/pascard/adabasic/karda/cardalog`) → all exit 1, diagnostic matches.
6. `dune build -j 1` (worktree) → green, exit 0.
7. End-to-end `dune exec cabol -- compile` of all 11 probes unbounded + the 5 failing probes bounded → 5 unbounded fail with `[BE-CPS-WF] Free variable` (F1); all bounded + 6 other probes exit 0.
8. Lane-scoped tests `dune exec -j 1 test/test_call_cps.exe` (Ran: 129 OK) and `test_call_statement.exe` (Ran: 4 OK) → green, matching report §3.
9. Corpus spot-check of 5 cabol units vs `VERIFICATION.md` (F3), including base-commit attribution run in a temp worktree (removed after).
10. `WO-VC.md` worktree vs integration-branch copy → identical (no amendments).
11. Dynamic-CALL grep over `test/contracts/*.cabol` + `examples` → none (report §6.3 accurate).

Not run by this reviewer: the full-repo serialized `dune test -j 1` and
`make test-golden-uplc` / `make compile-examples` (controller runs the full
suite at merge; the author's §3 pre-existing-failure table is quoted, not
reproduced).

## Recommendation to the controller

REJECT this round. The fix is small and well-localized (bind `inner_one`
and hoist `outer_zero` / `zero_v` bindings before their `fix` terms in
`vc_count_value_assets` and `vc_count_side_at_script_with_asset`, following
`count_outputs_at_script_lookup`), plus a compile-level test per new CALL
name so the unbounded branch can never again ship unverified. Everything
else in the lane — ACL discipline, fixture pins, additive-only, diagnostics,
the six working probes — is genuinely solid and should be kept as-is for the
next round.
