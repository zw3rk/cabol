# ACCEPT — lane 44 focused review r4 — Reviewer: gpt-6.1-sol (Codex)

Reviewed HEAD `c94d76d80`, diff `3b2e2a564..c94d76d80`. **No BLOCKING finding introduced by this delta.** Round-3 B1/B2/B3 are fixed. One NONBLOCKING report correction appears below.

`T` is the supplied takeover directory; `D = T/codex/eq/perfctl-probes/r4g`. Frozen executable MD5s: HEAD `1ef0ecc2abb1562b3cd7042d4d122eaf`, R5 `91c52be6f582cab465ce7abda60b8186`, MAIN `60e1b28137c6bdf405e25921385e8ca5`. Only the specified fixed pluc was used (`--timeout 3 --max-mem 128M`).

**Runner results.** Reran all 81 round-3 programs in own/own2/own3/own4/own5 and all 441 r2 programs, with HEAD/R5/MAIN at `-O 1` and default: **3,132 compiler runs**. Added 16 own6 programs: **96 more runs**, **3,228 total**, no compile/evaluator timeouts.

- No new refusal or crash of a MAIN-compiling program. No R5-compiling program is refused by HEAD.
- Original own sets: 20 R5-refusal rows now compile. Eighteen have UPLC identical to MAIN; the other two are handler-eval, discussed below. All restored baseline outcomes match MAIN.
- r2: HEAD/R5 acceptance is identical; all **774** commonly compiling pairs have identical UPLC. The literal claim “no MAIN-compiling program is refused” has **14 inherited exceptions**, e08a–e08f and e12 at both levels, already documented in REVIEW-R2. The **44** MAIN value-difference rows are also unchanged from R5. These are earlier lane behavior, not regressions from this delta. The own2 declared-inner-counter control likewise retains HEAD/R5 **643** versus MAIN **603**.
- Genuine undeclared EVALUATE WHEN / IF / RHS / UNTIL controls exit 1 with `Undefined condition name 'NOPE'`, at `own2/undefined-eval.cabol:30:17`, `undefined-if.cabol:30:4`, `undefined-rhs.cabol:30:4`, and `undefined-until.cabol:30:15`. None contains `BE-CPS-WF`.

**Additional binder probes**, all at both levels; files are under `D/own6/`:

| Input | HEAD / MAIN result |
|---|---|
| nested-handler-matching-performed.cabol: nested NOT ON SIZE ERROR inside MATCHING in a performed paragraph | Both return 1; R5 refuses LOCAL-X |
| search-all-after.cabol: generated NUMS_IDX read after SEARCH ALL | Both return 11; R5 refuses NUMS_IDX |
| search-all-performed.cabol: index read in performed paragraph | Both return 1; R5 refuses NUMS_IDX |
| corr-undeclared-group.cabol | Both refuse `MOVE CORRESPONDING: group 'UNKNOWN-GROUP' not found` |
| call-undeclared-returning.cabol: `CALL "map-value-of-key" USING MP 1 RETURNING RETURN-X`, then IF | Both return 1 |
| map-reused-sibling-paragraphs.cabol; map-sibling-return-control.cabol | Same binders reused across sibling paragraphs; both match MAIN, returning 0 and 2 respectively |

**Excluded forms confirmed.** `excluded-on-size-{add,subtract,compute}.cabol` writes GHOST-X only in ON SIZE ERROR, then compares it outside. MAIN exits 1 with `[BE-CPS-WF] Free variable in CPS (compiler bug): GHOST-X`; HEAD gives the located undefined-name refusal at `31:4`. The original controls with reads entirely inside the dropped handler compile on both. `excluded-string-pointer.cabol`, `excluded-unstring-pointer.cabol`, and `excluded-unstring-tally.cabol` likewise fail on MAIN with free AUX-X; HEAD refuses at `31:4`. Initializing AUX-X with MOVE makes all three compile and return 1 on HEAD/R5/MAIN. Thus these exclusions introduce no demonstrated MAIN-compilation regression. Source confirms dropped ON handlers (`transform.ml:1991`) and auxiliary reads before rebinding (`:3852`, `:4167`, `:4437`).

**Lowering isolation confirmed.** The three new flags default false (`transform_perform.ml:1656`) and are enabled only by the whole-program pre-pass (`transform.ml:9884`). All lowering callers retain defaults. `program_bound_names` has one semantic consumer, the refusal hook (`transform_expr.ml:11172`), which emits no term or fresh identifier. The statement match is exhaustive against `src/common/ast.ml:207`. Explicit byte comparisons of **20 distinct compiling programs**, both levels, found **0 differences in 40 pairs** (`D/byte-comparison-20.json`). Extending the same byte comparison across every commonly compiling runner pair found **0 differences in 888 HEAD/R5 pairs**.

**Tests/protection.** `git diff 3b2e2a564..c94d76d80 -- test/` only adds the 12 cases; existing assertions and helpers are unchanged. The complete changed-path list contains four CPS source/interface files and that test file. Protected paths are unchanged. `git diff --check 3b2e2a564..c94d76d80` passes. Full suites and the tracked-file survey were not independently rerun in this focused review.

**NONBLOCKING N1 — report overstates MAIN equality.** `T/muse/perfctl-r6/report.md:81–83` calls all ten repaired programs MAIN-value-equal. Concrete input `D/own4/handler-eval.cabol:30` contains `MOVE 7 TO LOCAL-X EVALUATE W WHEN LOCAL-X ...` inside NOT ON SIZE ERROR. At both levels MAIN exits 1 with `Undefined condition name 'LOCAL-X'`; HEAD returns `(program 1.1.0 (con integer 1))`. This is an additional repaired acceptance, not MAIN value-equality evidence. Correct the report's count/wording; no compiler change is required.

Reproduction commands:

```sh
TMPDIR="$D" "$T/bin/heavy.sh" review-r4g-all python3 "$D/all.py"
TMPDIR="$D" "$T/bin/heavy.sh" review-r4g-own6-final python3 "$D/run.py" own6
python3 "$D/analyze.py"
```

`D/run.py` records compiler diagnostics, UPLC hashes and evaluator outcomes in each set's `.jsonl`; `analysis.json` lists inherited differences. The N1 command/output is included in the own4 rerun. No repository edits, builds, commits or pushes. Final worktree status is clean. All started processes completed; none remains running.
