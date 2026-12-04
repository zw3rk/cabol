# REVISE — lane 44 rounds 7–8 — Reviewer: gpt-6.1-sol (Codex)

Reviewed HEAD `e2664f19b`, the specified lane commits after `c94d76d80`, excluding changes imported by merge `936e3ad72`. **Four BLOCKING findings remain.** No repository edits or builds.

`T` denotes the supplied takeover directory; `D = T/codex/eq/perfctl-probes/r5g`. HEAD executable MD5: `4c184ba9721b1887540e7b4b0bf887b4`; round 6: `1ef0ecc2abb1562b3cd7042d4d122eaf`. All findings reproduce at **both `-O 1` and default**, using only the specified pluc (`--timeout 3 --max-mem 128M`).

**BLOCKING B1 — TEST AFTER VARYING tests the incremented counter.** `src/cps/transform_perform.ml:2413` constructs `step (TIf (...))`. COBOL executes the body, tests the current counter, and increments only if the test is false. [IBM explicitly describes this order.](https://www.ibm.com/docs/en/cobol-aix/5.1.0?topic=actions-looping-through-table)

Concrete input `D/own/after-varying-16.cabol:24`:

```cobol
PERFORM WITH TEST AFTER VARYING I FROM 1 BY 1 UNTIL I > 3
  ADD 1 TO N
END-PERFORM.
COMPUTE M = N * 10 + I.
GOBACK RETURNING M.
```

Hand result: four bodies at I=1,2,3,4; N=4, I=4; return **44**. Command `probe own/after-varying-16.cabol` outputs compiler exit 0, pluc exit 0, `(program 1.1.0 (con integer 34))`. With `UNTIL I >= 1`, `probe own/after-varying-17.cabol` returns **12**, expected **11**. With `UNTIL I = 1`, `probe own-final/after-eq-initial.cabol` exhausts the evaluator's 128 MiB limit (exit 4), instead of returning **1**.

CYCLE shares the faulty path: `probe own/cycle-after.cabol` returns **44**, expected **84**; the nested CYCLE/TEST AFTER/TIMES case returns **32**, expected **40**. Correct normal completion and CYCLE. The existing `cycle_test_after` cell (`test/reg_CBL44_perform_control.ml:1585`, expectation at `:2124`) incorrectly pins 4; its COBOL result is **5**.

**BLOCKING B2 — negative literal counts fail out-of-line.** `src/parser/parser.mly:2682` accepts only IDENTIFIER or INTEGER_LITERAL. After the paragraph identifier, `src/parser/lexer.mll:279` tokenizes `-2` as MINUS plus integer. Thus `PERFORM PA -2 TIMES` fails although inline `PERFORM -2 TIMES` works.

`probe own-extra/negative-outline.cabol` outputs compiler exit **1**, `negative-outline.cabol:25:13: Syntax error`. PA only adds 1 to initially zero N; the required result is **0**, with no paragraph execution. Positive/zero literals and negative data-item counts work in both forms. Handle signed literal counts consistently.

**BLOCKING B3 — TIMES loses the count's declared kind.** `src/cps/transform_perform.ml:2966` reads the count, then checks a synthesized comparison against a fresh alias (`:2988`, `:3047`), losing its numeric/alphanumeric distinction.

Concrete input: `01 TXT PIC X(1) VALUE "A".` and `PERFORM TXT TIMES ADD 1 TO N END-PERFORM`. `probe own-extra/times-alnum.cabol` outputs compiler exit **0**, pluc exit **6**, `Type mismatch: Expected integer constant`. Refuse the original nonnumeric count with its source location before introducing the alias. The undeclared count control also reaches an unlocated `BE-CPS-WF` free-variable error (`own-extra/times-missing.cabol`).

**BLOCKING B4 — outside-loop CYCLE refusal is unlocated.** `src/cps/transform.ml:2846` raises `UnsupportedPattern`, despite its comment and the approved contract requiring a located refusal.

`probe own-extra/cycle-direct.cabol`, containing `EXIT PERFORM CYCLE.`, outputs compiler exit **1** and:

```text
CPS transformation error: Unsupported pattern: EXIT PERFORM CYCLE is only supported directly inside an inline PERFORM ... END-PERFORM loop body (PERFORM VARYING / UNTIL / TIMES): an out-of-line PERFORM paragraph body or a PERFORM VARYING ... IN ... (MAP) loop body cannot cycle its caller's loop — restructure with IF
```

There is **no filename, line or column**. The performed-paragraph control has the same defect. Carry the statement location into the error and assert it in tests.

**Other requested checks.**

- Valid TIMES controls pass: literal/data-item counts 3, 0 and negative; WS count changed upward or to zero during execution still runs three times; inline/out-of-line calls; LINKAGE counts 3/0/−2 return 3/0/0. TEST AFTER UNTIL returns hand values 11 and 33. TEST BEFORE CYCLE, CYCLE in TIMES, EXIT in TIMES, and tested post-loop writes pass. Evidence: `own*.jsonl`, `expect.json`.
- Binder repair: **97 earlier probes × both levels** retain round-6 acceptance, with all **140 successful UPLC outputs byte-identical**. Against true main there are no new refusals; the two repaired EVALUATE acceptances and 643-versus-603 declared-counter result are inherited from earlier rounds. Explicit INDEXED BY/VARYING returns 1 with identical bytes on every baseline. Declaration-only INDEXED BY reads preserve true main's free-variable failure rather than the lane's former undefined-name refusal. Genuine undeclared IF/RHS/UNTIL/WHEN controls remain located refusals.
- API: selected `test_search` case 2 and `test_cps_producer_seams` case 3 pass on HEAD and true main. The latter exercises lowering without program context at O0–O3. Commands/output: `api.json`; only selected cases ran.
- Midnight diff touches **only `src/midnight/midnight_ir.ml`**, adding new-constructor recursion/refusal arms. Ten existing Midnight golden programs compile with `--midnight-backend experimental-direct-handoff`; all **340 emitted artifact files per compiler** are byte-identical against both MAIN binaries (`midnight.json`). Production proof gates were not qualified. A preliminary compact-backend dynamic example attempt timed out at 40 seconds.
- N2 false jump hints are removed in the GO-data-name and multiplication/comment controls. Genuine GO TO, STOP RUN, EXIT PARAGRAPH and EXIT SECTION remain located refusals. N3's two EVALUATE FALSE controls exit 1 at `24:8` with `EVALUATE FALSE is not supported: test each negated condition under EVALUATE TRUE instead`. P6 numeric OCCURS cells return 5, −5 and 9; alphanumeric source/destination controls retain located TYPE001 refusals.
- CBL62 selected matrix cell passes (1 selected, 3,243 skipped). `check_located` (`test/reg_CBL62_operand_matrix.ml:474`) retains exact message/file/line/column assertions and requires refusal. The CLI control exits 1 at `own-extra/eval-88.cabol:27:18` with the complete new EVALUATE/88 message. No weakening found.
- All **11 r7 re-pinned golden blobs** equal both `c94d76d80` and main `c211ab6e1` (`goldens.json`). The older `exit_perform_test.uplc` difference from main predates this delta.
- Survey sample: **15 tracked files × both levels**, against round 6, supplied MAIN and true main: **0 RC-DIFF**; all compile. **28/30 outputs byte-identical** on each comparison; only `optimization_test.cabol` changes, from P6's numeric element unwraps. Evidence: `spot-files.txt`, `spot*.jsonl`. The full survey was not independently rerun.

**NONBLOCKING N1 — supplied MAIN is not a pure-main control.** Its MD5 is `5c17d023d0c443ea47d5d5962969f3e9`; it exhibits the lane's EVALUATE/88 and undeclared-comparison changes. I also used the existing executable at `T/perfctl/r8/main-c211ab6e1/_build/default/src/cabol.exe` (MD5 `e5accc2fda7b6b92e16a272eadfaaa55`); that worktree is clean at `c211ab6e1`. Results identify it as TRUE_MAIN. The supplied binary alone cannot substantiate main parity.

Reproduce findings using this helper (`T` as supplied):

```sh
D="$T/codex/eq/perfctl-probes/r5g"
probe() {
  TMPDIR="$D" "$T/bin/heavy.sh" review-r5g-repro \
    python3 "$D/repro.py" "$1"
}
```

Each probe compiles/evaluates at both requested levels; `repro.json` retains seven command/output records. Batch commands used the same heavy wrapper with `python3 "$D/run.py" own`, `own-binders`, `own-extra`, `own-final`, and `spot`; `true.py` adds true-main comparisons; `compat.py` checks Midnight/API behavior.

`git diff --check c94d76d80..e2664f19b` passes. Both worktrees remain clean. All started tool sessions finished; no background jobs were started. Full suites and judge were not independently rerun in this bounded review.
