Reviewer: codex gpt-6.1-sol, lane 86 review r1 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-13

Verdict: **REVISE**.

Five blocking findings remain: two representation failures in the checked paths, a no-clause byte/fee regression through the shared splicer, incorrect PIC repeat counting, and missing division-by-zero handling for unbounded receivers. The ordinary native-integer fit/overflow cases and the focused suites pass; those results do not justify the new fault pins.

Reviewed `669fbce92..dbe220def4b98812083e7bff0b189c603f7300de`, branch `family/cabol-size-error-20261113`. Read the supplied order, author report, generic review rules, and relevant lane-76 r10/r11 evidence. No source fixes, commits, pushes, stash operations, or author-evidence edits were made. All new files are under this review directory. Worktree status was clean before and after review. Paths below are relative to this directory unless a repository path or `T/` is specified. `T` is the takeover directory in the request.

BASE was freshly built from a detached `669fbce92` checkout here. The initial `git worktree add` was denied access to the shared Git metadata, so I used the permitted bare-clone fallback (`base.git`, then its detached `base/` worktree). Both compiler versions were exercised through their public `compile` command. All evaluation used exactly `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

**BLOCKING B1 — the ON handler is compiled against entry representations even when fitting receivers have already stored.**

Locations: `src/cps/transform.ml:3435–3443` lowers `on_zero` on the entry state; `:3540–3558` subsequently installs and conditionally stores receivers; `:3585–3587` reuses that same handler after these stores. That handler is appropriate to the zero-divisor path, where nothing stored, but not necessarily to the partial-overflow path.

Minimal program, `probes/partial-minimal.cabol`:

```cobol
IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 9 VALUE 0.
       01 M PIC 9(3) VALUE 7.
       01 A USAGE DATA OCCURS 1 TIMES.
       PROCEDURE DIVISION.
       MAIN.
           MOVE FUNCTION I-DATA(7) TO M.
           COMPUTE N M = 100 ON SIZE ERROR MOVE M TO A(1) END-COMPUTE.
           GOBACK RETURNING A(1).

       END CONTRACT PROBE.
```

At default, `-O0`, and budget zero: BASE compile 0 / pluc 0 / `(program 1.1.0 (con data (B #)))`; HEAD compile 0 / pluc 6 / `Type mismatch: in mkCons: element type does not match list element type`.

The decided result is Data I100: N overflows and stays 0; M fits and becomes native integer 100; the ON body copies M into A(1). The handler was compiled while M was Data I7, so it omits the required iData wrapping when storing the now-native 100. Changing the initializer to `MOVE 7 TO M` makes HEAD return Data I100, confirming that the initial representation selects the wrong handler code. This is a new lowering defect, not just the old post-loop Unknown-representation hole. BASE's old output is not the requested new value, but the approved change requires successful I100, not a new fault.

Evidence: `minimal-results.json` and the `partial-0` / `partial-1` controls in `extra-results.jsonl`. Handler representation facts must describe the values visible on each actual entry, including partial stores, rather than reusing the pre-store facts.

**BLOCKING B2 — the r10 table re-pin hides a BASE-success → HEAD fault.**

Locations: `src/cps/transform.ml:2300–2303` joins checked-statement representations; the unchanged table-store consumer at `:2914` onward cannot store this Unknown-reaching Data value correctly. The addressing test change is `test/reg_CBL85_move_data_to_group.ml:15094–15097`, replacing both successful-value assertions with fault assertions.

The author's small `vtab.cabol` witness, freshly compiled as `author-vtab.*`, is:

```cobol
IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 WT USAGE DATA OCCURS 1 TIMES.
       01 MV PIC 9(4) VALUE 0.
       01 J PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           PERFORM WITH TEST AFTER UNTIL 1 = 1 SUBTRACT 1 FROM J NOT ON SIZE ERROR MOVE 42 TO MV END-SUBTRACT END-PERFORM.
           MOVE MV TO WT(1).
           GOBACK RETURNING WT(1).
       END CONTRACT PROBE.
```

With the valid spending argument retained in `valid-author-evals.json`, at default / `-O0` / b0:

- BASE: compile 0, pluc 0, `(program 1.1.0 (con data (I 42)))`.
- HEAD: compile 0, pluc 6, `Type mismatch: Expected integer constant`.
- Required by the user decision: compile 0, pluc 0, Data I7.

Skipping the NOT body on unsigned underflow is correct. Failing to store the preserved Data I7 is not. I also verified that the author's user-IF twin faults on BASE and HEAD. That establishes an older related representation hole, but it does not turn this formerly successful source into fault parity. The same-source BASE-success → HEAD fault is expressly blocking under the review rules. Lane ownership does not change that requirement. Repair the exposed path before replacing the successful assertions; the correct new assertion is Data I7.

The direct re-pin is correct: fresh `r10-direct` returns BASE native42 → HEAD Data I7 at all three modes. CBL44's unsigned subtract re-pin is also correct, BASE integer1 → HEAD integer0. The r7 minting witnesses give ADD 1 → 1 and SUBTRACT -1 → 0, with the proper minting argument. Evidence: `repin-results.json`, `valid-author-evals.json`. The tracked all-fit golden is consistent with its fresh successful unit result and equal default evaluator costs; I found no independent value defect in that re-pin.

**BLOCKING B3 — the two-self splicer changes a successful no-clause program's actual bytes and raises its O0 fee.**

Location: `src/cps/transform_perform.ml:1120–1143`, especially the new recursive descent at `:1134–1135` in commit `5ed2462e9`.

Reduced from the lane-76 r11 SEARCH compositions, `probes/no-clause-minimal-byte-change.cabol`:

```cobol
IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 MV PIC 9(4) VALUE 0.
       01 GD.
          05 GA PIC 9 VALUE 7.
       01 TAB PIC 9 OCCURS 2 TIMES INDEXED BY IX.
       01 IX PIC 9 VALUE 1.
       PROCEDURE DIVISION.
       MAIN-LOGIC.
           MOVE FUNCTION I-DATA(7) TO MV.
           
           PERFORM WITH TEST AFTER UNTIL 1 = 1 PERFORM 1 TIMES PERFORM WITH TEST AFTER UNTIL 1 = 1 SEARCH ALL TAB WHEN IX = 1 MOVE 42 TO MV END-SEARCH END-PERFORM END-PERFORM END-PERFORM.
           MOVE MV TO GD.
           GOBACK RETURNING GA.
       END CONTRACT PROBE.
```

Both versions compile and successfully return `(program 1.1.0 (con integer 7))` in all modes. The emitted programs differ beyond alpha naming: required-pluc `--echo --output-format flat` conversions succeed and produce different byte arrays.

| Mode | BASE FLAT bytes | HEAD FLAT bytes | BASE CPU / memory | HEAD CPU / memory |
|---|---:|---:|---:|---:|
| default | 76 | 75 | 1,711,187 / 9,536 | 1,663,187 / 9,236 |
| `-O0` | 351 | 381 | 5,311,697 / 27,772 | 5,263,697 / 27,472 |
| b0 | 76 | 75 | 1,711,187 / 9,536 | 1,663,187 / 9,236 |

At O0 the required formula gives a fee rise of `30*44 - 300*0.0577 - 48000*0.0000721 = 1299.2292` lovelace. Default is cheaper, but that still violates the explicit no-clause byte requirement. There is no changed or faulty observable BASE result repaired in this witness. This cannot be justified merely as the necessary check cost of a clause that the program does not contain.

Evidence: `reduced-results.json`, `reduce.py`, `reduce.log`; the stored FLAT hashes differ. The original map SEARCH witness also returns 7 on both versions and changes actual bytes (default 329 → 328; O0 1343 → 1354).

The splice change does also repair real BASE defects, which should be acknowledged separately. `probes/no-clause-fixed-continuation.cabol` has two outer iterations, each with two inner TEST AFTER iterations incrementing F through an IF. The correct result is 4; BASE returns 0, HEAD returns 4 at default / O0 / b0. Other generated nests similarly repair lost updates or arena exhaustion. Those changes fit the question's BASE-fault exception. They do not prove byte preservation for already-correct programs such as the witness above. The blanket statement in USAGE.md that all no-clause statements retain their bytes is therefore false on the integrated HEAD.

**BLOCKING B4 — PIC repetition multiplies the whole preceding run.**

Location: `src/cps/transform.ml:2119–2120` in `size_int_digits`.

`PIC 99(3)` has four digit positions, the same capacity as `PIC 9(4)`. The new scanner counts `run * reps`, yielding six positions instead. This rule is consistent with the existing `pic_length` helper's mistake, but it is still incorrect for the newly promised PIC overflow check. Parenthesized repetition describes the preceding symbol; see the [GnuCOBOL PICTURE reference](https://gnucobol.sourceforge.io/HTML/gnucobpg.html#PICTURE).

Minimal executable witness, `probes/pic-993-10000.cabol`:

```cobol
IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 N PIC 99(3) VALUE 5.
       01 F PIC 9 VALUE 0.
       01 Z PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           COMPUTE N = 10000 ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.
           GOBACK RETURNING F.

       END CONTRACT PROBE.
```

At default / O0 / b0, BASE returns integer1 (the old dropped-handler behavior); HEAD also returns integer1. The required new result is integer7, with N left at 5. Replacing only `PIC 99(3)` with the equivalent `PIC 9(4)` makes HEAD correctly return integer7 in all three modes. `PIC 99(2)` similarly incorrectly accepts 1000. The 9999 boundary for the four-digit form is accepted as expected; the failure is the first no-fit value, not just formatting.

Evidence: `results.jsonl` rows `pic-993-10000`, `pic-993-9999`, `pic-992-1000`; `minimal-results.json` row `pic-expanded-twin`. Resolve repeat capacity in the new check without changing no-clause lowering to compensate for it.

**BLOCKING B5 — COMPUTE with only USAGE DATA receivers never installs zero-divisor guards.**

Location: `src/cps/transform.ml:3432–3433` drops the complete size plan when every receiver has no PIC bound. The divisor guards at `:3596–3600` are inside that plan, so the PIC exemption also disables the independent division-by-zero rule. The validator now permits literal zero division whenever a clause exists (`src/validation/validator.ml:187–189`), making the missing runtime handling particularly misleading.

`probes/data-zero-D.cabol`:

```cobol
IDENTIFICATION DIVISION.
       CONTRACT-ID. PROBE.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 D USAGE DATA.
       01 E USAGE DATA.
       01 F PIC 9 VALUE 0.
       01 Z PIC 9 VALUE 0.
       PROCEDURE DIVISION.
       MAIN.
           COMPUTE D = 7 / Z ON SIZE ERROR MOVE 7 TO F NOT ON SIZE ERROR MOVE 1 TO F END-COMPUTE.
           GOBACK RETURNING F.

       END CONTRACT PROBE.
```

At default / O0 / b0: BASE compile 0 / pluc 6, HEAD compile 0 / pluc 6, both `Evaluation error: Division by zero`. The required new result is integer7, with D unchanged. A twin with two USAGE DATA receivers (`COMPUTE D E = 7 / Z`) fails identically. Lack of a PIC bound exempts the capacity comparison; it does not exempt `/ 0` from the user's statement-wide size-error decision. Separate zero-divisor handling from numeric-bound availability.

Evidence: `results.jsonl` rows `data-zero-D` and `data-zero-D-E`. The new suite's USAGE DATA receiver test contains no division and therefore misses this path.

**Other verification and limits.**

The fresh main matrix (`probe.py --replay`, `results.jsonl`) attempted 177 sources / 531 BASE–HEAD mode pairs, always default, O0, and default with `CABOL_DEBUG_PERFORM_CALL_BUDGET=0`. One inherited literal-subject EVALUATE source is invalid on both compilers; its three rows are not runtime evidence. Of the remaining rows, 522 pairs compile on both sides, one valid source refuses identically in three modes, and one valid outer-CYCLE/SEARCH source changes from BASE lowering refusal to successful HEAD integer7 in three modes. That last change appears to repair an unsupported splicing shape, not to accept a malformed transaction.

The main matrix includes 54 independently generated no-clause loop/paragraph compositions and 78 sampled no-clause lane-76 r10/r11 sources (77 valid). It covers nested TIMES/VARYING/UNTIL, TEST AFTER, both-arm IF and EVALUATE progress, EXIT PERFORM, CYCLE, ordinary and shared paragraphs, SEARCH, MAP, and direct/table/group representation consumers. There are 351 byte-identical no-clause compiled pairs and 42 textual differences; most differences repair BASE lost updates or nontermination, while B3 supplies a successful same-value actual-FLAT counterexample. The inherited triple-SEARCH group witness also has textual differences with equal value and evaluator costs; I do not assert those particular differences are more than alpha naming.

Native-integer checked arithmetic behaves correctly in the exercised ordinary cases: fit/no-fit, signed and unsigned boundaries, PIC 9(3)V99 integer capacity, nested divisor zero, partial receiver stores, NOT-only clauses, nested checked handler computations, and handler EXIT/GOBACK. The new 45-cell suite adds O1 and wider PIC coverage, including 36/72-digit chunking and array receivers. The paragraph probe returns N=605 and F=8 after a fitting and then overflowing addition at default / O0 / b0. The real shared path is also covered by the author's suite and its forced-budget child compiles. The author's `vnest` and `vnest2` retain BASE's integer42 after the splicer repair; `nestin` retains BASE's empty-bytes default result and integer42 at b0. I have not treated its default empty-bytes quirk as a new fix.

The grammar has ADD/SUBTRACT/COMPUTE, not standalone MULTIPLY/DIVIDE or GIVING; `/` is the relevant division path. ROUNDED is not a supported phrase. The decimal tests exercise the existing integer representation and V capacity, not an unimplemented fractional runtime. B4 shows that picture coverage is still incomplete.

Author-witness rows in the main matrix initially used the generic empty argument and hit the script-purpose envelope. Those are superseded by `valid-author-evals.json`, which uses valid spending/minting contexts and contains full return codes, values, and costs. The table findings and r7 conclusions above use only these corrected executions. `extra-results.jsonl` also retains two malformed nested-COMPUTE attempts; those compile failures are not evidence for the partial-store finding, which is independently reproduced by the valid minimal witness.

Fresh no-clause sampling in `fee-sample.json` includes eight tracked arithmetic/PERFORM/COMPUTE/EXIT sources at default/O0/O1, plus four bare fee controls. All 36 pairs have byte-identical UPLC. Several tracked arithmetic fixtures reject the supplied context/conditions on both sides, so their bytes, not successful runtime semantics, are the evidence supplied by those particular rows. Successful loop/PERFORM controls retain their values and costs.

I independently inspected the author's 3,572-row sweep. Its four DIFF rows are exactly the two tracked clause-containing sources at default/O1, as reported. But 1,070 SAME rows contain `NO-OUT`, not equal emitted bytes; only 2,498 SAME rows contain matching artifact hashes. CABOL alone has 1,328 matching artifact rows, 266 no-output rows, and four DIFF rows. `T/l86-sizeerr/sweep.sh:23–26` takes `$?` after a pipeline ending in `tr`, without pipefail, so its compiler status is actually the final filter's status. Matching truncated error hashes do not establish matching compiler exit codes or distinguish timeouts from refusals. This is an evidence limitation and an overstatement in the report, not another independently demonstrated compiler defect. The tracked-source sweep also does not include the embedded loop sources that expose B3.

**Costs.**

Fresh bounded compile/evaluation of the author's bare/checked twins reproduces the reported CPU and memory deltas. `fee-sample.json` retains all compiler/evaluator statuses and actual FLAT sizes.

| Checked statement / path | Extra CPU | Extra memory | Extra FLAT bytes |
|---|---:|---:|---:|
| ADD, O0 | 898,678 | 4,104 | 42 |
| SUBTRACT, O0 | 898,678 | 4,104 | 42 |
| COMPUTE including one `/`, O0 | 1,867,158 | 8,408 | 106 |
| five-iteration loop, O0 | 4,493,390 | 20,520 | 56 |
| five-iteration loop, default | 2,593,145 | 11,015 | 33 |

Default constant-fit straight-line twins have zero CPU/memory/FLAT delta. Bare controls are byte-identical to BASE. Two range comparisons and a branch are a reasonable simple capacity check, but the broad claim that the implementation is minimal is not established. `size_zero_test` re-lowers each full divisor subtree, while `expr_term` evaluates that subtree again; nested divisions can repeat larger subexpressions several times. Thus the report's “expression evaluated once” wording does not literally describe the hoisted guards. I made no optimization changes. The concrete no-clause fee violation is B3.

Commands/checks run:

- `timeout 600 env DUNE_CACHE=disabled direnv exec . dune build -j 1 @install`: exit 0 on HEAD.
- Same build with `--root <review-r1>/base`: exit 0; `base-build.log`.
- `timeout 900 python3 -u <review-r1>/probe.py --replay`: exit 0; every individual compiler subprocess bounded at 65 seconds, each pluc evaluation at `--timeout 5` plus the subprocess bound. The process exit is completion of the evidence runner, not an assertion that every row passes.
- Review-local `extra.py`, `reduce.py`, `fees-sample.py` and the minimal/re-pin probes: bounded subprocesses; artifacts and complete results retained here.
- `timeout 300 .../reg_CBL86_on_size_error.exe -runner sequential -output-file <scratch>`: 45/45, exit 0.
- `timeout 300 .../reg_CBL85_move_data_to_group.exe -runner sequential -output-file <scratch>`: 544/544, exit 0. This includes the disputed fault pins; passing them does not establish the required new success behavior.
- `test/cps/test_located_cps.exe`: 45/45; `test/backend/test_cps_producer_seams.exe` from `test/backend`: 18/18, both sequential with 180-second bounds and scratch logs.
- `git diff --check 669fbce92 dbe220def`: exit 0. Final `git status --short`: clean.

No full `dune test`, lake/Lean job, fresh complete tracked-source sweep, or independent rerun of every author-reported family gate was performed. Source-map preservation has focused located-CPS/seam evidence, not a new exhaustive map proof. This review is bounded to lane 86 and the changed loop seam.

Nonblocking test maintenance: replacing r7 byte assertions is necessary for a clause, but compilation-only pins do not retain the demonstrated 1/1 and -1/0 value contract. Preserve those values as executable assertions when addressing this lane. Also update the stale `splice_kernel` doc comment at `transform_perform.ml:1043` that still says both-self arms and everything below them are left alone, and the `transform.ml` overview claiming a `~divzero` expression-lowering argument that this patch does not implement.

Verdict: **REVISE**. Fix B1–B5 and retain explicit regression evidence for the no-clause splicing boundary; do not accept the new table faults as the completed COBOL behavior.
