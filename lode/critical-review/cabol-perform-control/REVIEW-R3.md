# REVISE — lane 44 focused review r3 — Reviewer: gpt-6.1-sol (Codex)

Reviewed HEAD `fc32aa6cf`, diff `9c3fa1d01..fc32aa6cf`, both prior reviews, the r5 order and author report. Three BLOCKING F2 binding-coverage defects newly refuse valid programs. F1 passes the focused value checks; no weakened assertion or protected-path change found.

`T` is the takeover directory supplied in the request; `D = T/codex/eq/perfctl-probes/r3g`. Frozen executable MD5s verified: HEAD `91c52be6f582cab465ce7abda60b8186`, HEADR2 `500b3241502a89b8424827b52f5d3703`, MAIN `60e1b28137c6bdf405e25921385e8ca5`. Only the specified fixed pluc was used, with `--timeout 3 --max-mem 128M` for bounded probe evaluations.

**BLOCKING B1 — implicit locals in arithmetic handlers are falsely undefined.** `src/cps/transform.ml:9871` builds `program_bound_names` with the mutation collector. Its ADD/SUBTRACT/COMPUTE cases (`src/cps/transform_perform.ml:1672`, `:1679`, `:1686`) omit handler bodies, so the new check at `src/cps/transform_expr.ml:11168` refuses a name actually bound by MOVE.

Concrete input: `D/own/add-not-on-size-error.cabol`, with declared N/M and undeclared LOCAL-X:

```cobol
ADD 1 TO N
 NOT ON SIZE ERROR
 MOVE 7 TO LOCAL-X
 IF LOCAL-X = 7 ADD 1 TO M END-IF
END-ADD.
GOBACK RETURNING M.
```

At both `-O 1` and default, HEAD exits 1:

```text
add-not-on-size-error.cabol:33:5: Undefined condition name 'LOCAL-X' for variable '<unknown>'
```

MAIN and HEADR2 compile and evaluate to `(program 1.1.0 (con integer 1))`. Replacing ADD with `SUBTRACT 1 FROM N` or `COMPUTE N = 1` gives the same regression. `own4/handler-rhs.cabol` (`7 = LOCAL-X`) and `handler-bool.cabol` (`LOCAL-X = TRUE`, after MOVE TRUE) also return 1 on MAIN/HEADR2 and are newly refused by HEAD. Thus both comparison-hook arms are affected.

**BLOCKING B2 — MATCHING binders used in performed paragraphs are falsely undefined.** The collector walks `arm_stmts` without collecting `arm_binds` (`src/cps/transform_perform.ml:1782`). The paragraph definition lacks the arm's `pattern_binders`; the new whole-program exemption therefore misses this valid binding.

Concrete input: `D/own3/matching-utxo-para.cabol`:

```cobol
EVALUATE MATCHING D WHEN CONSTR 0 (BIND-X)
 PERFORM CHECK-X
WHEN OTHER CONTINUE END-EVALUATE.
GOBACK RETURNING N.
CHECK-X.
 IF BIND-X = CURRENT-SPENDING-UTXO ADD 1 TO N END-IF.
```

Its `.args` supplies the current spending UTXO as the matched field. At both levels, MAIN and HEADR2 return `(program 1.1.0 (con integer 1))`; HEAD exits 1:

```text
matching-utxo-para.cabol:35:5: Undefined condition name 'BIND-X' for variable '<unknown>'
```

The direct-arm control `matching-utxo-direct.cabol` returns 1 on all three. This reproducer uses valid Data equality and succeeds through the production evaluator on both baselines.

**BLOCKING B3 — SEARCH indices used in performed paragraphs are falsely undefined.** The SEARCH collector omits both explicit VARYING binders and generated indices (`src/cps/transform_perform.ml:1797`, `:1802`). Paragraph lowering again lacks the enclosing binder metadata.

Concrete input: `D/own3/search-para.cabol`, with declared NUMS:

```cobol
SEARCH NUMS VARYING SEARCH-X
 AT END CONTINUE
 WHEN SEARCH-X = 1 PERFORM CHECK-X
END-SEARCH.
GOBACK RETURNING N.
CHECK-X.
 IF SEARCH-X = 1 ADD 1 TO N END-IF.
```

MAIN and HEADR2 return `(program 1.1.0 (con integer 1))` at both levels; HEAD exits 1:

```text
search-para.cabol:33:5: Undefined condition name 'SEARCH-X' for variable '<unknown>'
```

Omitting VARYING and using the generated `NUMS_IDX` reproduces the defect (`D/own5/search-auto-para.cabol`, refusal at `33:5`). Direct SEARCH comparisons work.

These three gaps share the new consumer at `transform.ml:9871` and refusal at `transform_expr.ml:11168`. The binding walk must account for these scopes without changing loop accumulator semantics. Add discriminating cells for all three.

Reproduction commands used, with T/D as defined above:

```sh
TMPDIR="$D" "$T/bin/heavy.sh" review-r3g-own python3 "$D/run.py" own
TMPDIR="$D" "$T/bin/heavy.sh" review-r3g-own3 python3 "$D/run.py" own3
TMPDIR="$D" "$T/bin/heavy.sh" review-r3g-own4 python3 "$D/run.py" own4
TMPDIR="$D" "$T/bin/heavy.sh" review-r3g-own5 python3 "$D/run.py" own5
```

The runner records exact compile commands' inputs/output paths, full diagnostics, UPLC hashes and fixed-pluc results in the corresponding `.jsonl` files. `blocking-evidence.txt` extracts the discriminating results above.

**Other requested checks:**

- **F1:** Two-level implicit counters return 18 when summed, 9 when unread, and 21 when read after the inner loop inside the outer body. Three-level counterparts return 54, 27 and 63. HEAD equals MAIN and the hand-calculated COBOL values at both levels; HEADR2 crashes on these shapes. The declared-inner-counter control still returns **643** on HEAD/HEADR2 versus MAIN's 603. Both tracked `loop_test.cabol` copies compile to UPLC byte-identical to MAIN at both levels.
- **F2 coverage:** 81 new exploratory programs across the three compilers and both levels cover enclosing/sibling counters, performed paragraphs, implicit MOVE locals, integer/bytes/Data MAP iteration and FOR EACH, MATCHING, SEARCH, all eight ScriptInfo identity names, LINKAGE, EVALUATE TRUE/88 names, figurative constants, qualified/subscripted operands, RHS-only comparisons, UNTIL, and comparisons following INSPECT/STRING. EVALUATE ALSO is a syntax error on all three. The simple genuinely undeclared EVALUATE WHEN, IF, RHS and UNTIL probes receive located HEAD refusals without BE-CPS-WF. Identity probes establish compilation preservation for all purposes; non-spending evaluations used a spending context and are not value evidence.
- **F3:** Inspected all four callers: `transform.ml:6910` / `:6998` pass `s_term`; `transform_perform.ml:1002` passes `branch`; `:1189` passes `body_term`. The helper uses TLocated or the active-statement fallback. Twelve dynamic runs of w6 and variants confirm located `extend-recurse` refusals, including source-line shifts. The other three sites were source-checked, not dynamically reached; no concrete location defect found.
- **Prior probes:** `heavy.sh review-r3g-r2 python3 "$D/run.py" r2` reran all **441** r2 programs, three compilers, both levels: **2,646 compiles**. HEAD/HEADR2 have identical accept/reject results; all **774** commonly compiling pairs have byte-identical UPLC and matching evaluated outcomes. Exactly six refusal-diagnostic rows differ: v13 and e11 gain F2 diagnostics, w6 gains F3 locations, each at both levels. MAIN differences therefore retain r2's reviewed behavior.
- **Survey:** Independently matched the author's manifest to **765** tracked eligible files. `heavy.sh review-r3g-spot python3 "$D/run.py" spot` checked **15 files** at both levels on all three compilers: no HEAD/MAIN refusal difference; 28/30 HEAD/MAIN pairs byte-identical, with only exit_perform_test structurally changed. The raw author survey contains one RC-DIFF, MAIN's CU-229 default timeout; the report explicitly resolves it with longer runs. I did not independently rerun CU-229 or the entire survey. The clean tracked survey does not cover B1–B3's new inputs.
- **Tests/protection:** `git diff 9c3fa1d01..fc32aa6cf -- test/` adds six CBL44 cases and changes r10's diagnostic expectation. r10 retains nonzero-exit checks at O0–O3 (`test/reg_CBL67_binder_select_data.ml:1373`), expects undefined Q, and additionally prohibits free-variable text. No assertion weakened. The requested protected-path diff is empty. `git diff --check 9c3fa1d01..fc32aa6cf` passes. Existing test executables/full gates were not rerun.

**NONBLOCKING, pre-existing backlog:** Reading an implicit inner counter after the entire outer loop still produces BE-CPS-WF on MAIN and HEAD (`own2/implicit-2-after-all.cabol`, three-level equivalent). Also, reading GHOST-X before its MOVE, or with its only MOVE in an unused paragraph, still crashes on all three (`own5/unbound-write-later.cabol`, `unbound-in-unused-para.cabol`): the flow-insensitive exemption does not establish lexical binding. Neither is introduced by this delta.

Round-6 items remain outside this verdict. No repository edits, builds, commits or pushes; final worktree status clean. All started commands completed; no background processes remain.
