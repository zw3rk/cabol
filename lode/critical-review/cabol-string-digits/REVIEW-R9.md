**REVISE — HEAD `909dda3a8`. One blocking defect remains.**

**BLOCKING — a nested alias replaces the declaration resolved for a STRING source.** [transform_expr.ml:6063](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6063) substitutes `first_ws_alias_desc` for the resolved item. [transform.ml:2888](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2888) then rejects that alias’s signed picture.

```cobol
01 G.
   05 BASE PIC 9(3) VALUE 42.
   05 N REDEFINES BASE PIC S9(3).
01 H.
   05 N PIC X(3) VALUE "ABC".
01 OUT PIC X(24) VALUE "------------------------".
...
STRING N OF H DELIMITED BY SIZE INTO OUT END-STRING.
GOBACK RETURNING OUT.
```

At **both `-O 1` and default**:

- HEAD and R12L: hook `N OF H: Bytes`, then compile rc **1**, **CBL-69**, claiming `PIC S9(3)`.
- MAIN: compile rc **0**, evaluation rc **0**, returning `"ABC"` followed by 21 hyphens.
- Bare `N` produces the same disagreement.

The bound source is `H.N`, an alphanumeric item. This violates ONE resolution and successful-MAIN preservation. The declaration scan at [transform_expr.ml:6034](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6034) is therefore a consequential exception missed by the audit’s routing labels.

Reproduce with `W` set to the supplied worktree and `P` to the [R9 probe directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r9):

```sh
direnv exec "$W" env TMPDIR="$P" ONLY_ALIAS=1 python3 "$P/probes.py"
```

The requested rechecks otherwise succeeded:

1. **Both R8 blockers are fixed.** `probes.py` confirms buried arithmetic returns **42** on HEAD/R12L/MAIN; HEAD now answers **Unknown**. The width reproducer returns `#4141414141` on HEAD/MAIN while R12L faults. The UNSTRING source-width reproducer returns `"ABCDEFGHIJKL"` on HEAD/MAIN while R12L refuses CBL-64.

   **The single-item exception is sound in the tested cases.** Two identical top-level `T PIC 9(3) OCCURS 2 TIMES VALUE 42` declarations yield the real list `[I 42, I 42]`; `T(1)` classifies Int and STRING formats `042`. Mixed numeric/alphanumeric duplicates also follow the winning table.

2. **Invariant suite: 135 pass.** My fresh mutation changes `ws_desc_of_decl`’s resolved-leaf fallback to first-match `find_data_desc`: **13 failures, zero errors** (`new_mutation.py`). The suite catches useful check/lowering disagreements, but the unmutated alias counterexample above shows it does not establish preservation generally. Add that regression.

3. **G2 restores verified.** Both width helpers and `transform_evaluate_matching` match MAIN exactly. The reproduced G2 audit reports **no R11-SAME candidates**. The alias substitution above remains an independent read-resolution violation.

4. **Lane 29: 3,244 matrix + 70 table-field tests pass**, zero failures/skips with R13. Direct probes of the three moved cells—STRING delimiter, UNSTRING delimiter/source—compile on HEAD/R13/MAIN and evaluate rc **6**, `Expected list constant`. HEAD answers Unknown.

5. **Other lane-37 suites: 95 / 3 / 59 / 18 pass**, including binder_scope using the explicit HEAD executable. My tracked sample covers **24 programs × two levels: 40 byte-identical UPLC outputs, eight identical refusals, zero differences**. I did not repeat the full 793-program survey.

Suite, mutation, cell and sample commands are respectively `run_suites.py`, `new_mutation.py`, `matrix_cells.py`, and `sample9.py`, using the same `direnv exec "$W" env TMPDIR="$P" python3 "$P/<script>"` invocation. Evaluation used the fixed pluc exclusively.

Protected diff, `git diff -- src`, and repository status are empty. Scratch mutation source was restored byte-for-byte. No Lean or prohibited full suites ran.