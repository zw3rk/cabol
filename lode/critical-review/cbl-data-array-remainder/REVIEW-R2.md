**REVISE — five blocking findings.** Repository unchanged; no rebuild, complete test suite, Lake or Lean run.

Here, `W` is the supplied worktree and `P` the supplied `data-array2-probes/r2` directory. Evidence scripts ran as:

```sh
TMPDIR="$P" direnv exec "$W" python3 "$P/<script>.py"
```

They use the specified cb47f3f91/base and HEAD compilers and fixed absolute `pluc`.

1. **BLOCKING — loop accumulators bypass CBL-62.** [transform_expr.ml:374](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:374) exempts every `local_overrides` binding, including mutated table fields.

   ```cobol
   01 G OCCURS 3 TIMES.
   05 X PIC 9 VALUE 7.
   01 I PIC 9 VALUE 0.
   ...
   PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1
       ADD 1 TO X
   END-PERFORM.
   ACCEPT.
   ```

   `review.py`, `perform-body`: both compile; base evaluates **0**, HEAD **6**, `Type mismatch: Expected integer constant`. The original runtime regression survives inside PERFORM. Accumulator plumbing must preserve table-field classification.

2. **BLOCKING — qualified references check the wrong declaration or escape checking.** [transform_expr.ml:1303](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1303) classifies the bare field name; resolved LINKAGE branches skip CBL-62 entirely.

   `extra.py` demonstrates both directions:

   - `G OCCURS 3; X VALUE 7`, followed by scalar `H.X VALUE 8`; `IF X OF G = 7 ...`: both compile, base evaluates **0**, HEAD **6**.
   - Reverse those declarations; `IF X OF H = 8 ...`: base accepts; HEAD incorrectly refuses the **scalar** with `[CBL-62] X ... (G OCCURS 3)`.

   `review.py`, `lk-qualified-read`: `MOVE LK-I OF INPUT-DATA TO N` compiles byte-identically at both versions and faults on the supplied list datum. HEAD should refuse this element read.

3. **BLOCKING — legal whole-list FUNCTION arguments are refused.** [transform_expr.ml:1601](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:1601) sends list arguments through the element check.

   With LINKAGE `LK-I PIC 9 OCCURS 3` containing `[7,7,7]`:

   ```cobol
   IF FUNCTION NULL-LIST(LK-I)
       REJECT
   ELSE ACCEPT END-IF.
   ```

   `lists.py`, `whole-null-list`: base compile/evaluation **0/0**; HEAD compile **1**, `[CBL-62] LK-I ...`. `last.py` also confirms base **0/0 → HEAD compile 1** for `DISPLAY FUNCTION HEAD-LIST(LK-I)` and `TAIL-LIST`. These are whole-table positions explicitly preserved by the order.

4. **BLOCKING — SET and VARYING destinations lack checks.** [transform.ml:2664](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:2664), [transform_perform.ml:585](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_perform.ml:585).

   Using the table declaration above, `SET X TO 9` and `SET READY TO TRUE` for an 88 under X both compile and evaluate **0** at HEAD (`review.py`). `extra.py`, `varying-counter-missed`, likewise accepts:

   ```cobol
   PERFORM VARYING X FROM 1 BY 1 UNTIL I > 0
       MOVE 1 TO I
   END-PERFORM.
   ```

   Each is an unsubscripted table-element write requiring CBL-62 after the applicable CBL-57 check.

5. **BLOCKING — CBL-62 points at statements, not references.** [transform_expr.ml:396](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:396), [diagnostics.ml:279](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/lsp/diagnostics.ml:279).

   `review.py`, `multiline`: X occurs at **24:11**, but the diagnostic reports **23:7**, where IF begins. `lsp.py` confirms the range starts at zero-based **22:7**, covering the enclosing statement. The regressions explicitly pin column 7, so they preserve this defect.

**NONBLOCKING — wording ambiguity:** at [transform_expr.ml:398](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:398), `write LK-I(n)` can imply assignment to read-only LINKAGE storage. This is a wording defect, although it follows the requested template. `use LK-I(n)` would be clearer.

The requested positive checks passed:

| Probe | Base / HEAD |
|---|---|
| `SEARCH A WHEN A(A_IDX) = 7 ...` | Compile/evaluate 0; byte-identical |
| `COMPUTE N = LENGTH OF A`, assert 3 | Same |
| `IF A CONTAINS 7 ...` | Same |
| `DISPLAY A` | Same |
| `INSPECT A TALLYING N FOR ALL NEEDLE`, assert 3 | Same |

`review.py` and `finish2.py` establish these results, including identical budgets.

The four original refusal shapes now produce CBL-62, subject to finding 5. Supported indexed G1–G4 probes still pass or fix base faults; existing indexed arithmetic, multidimensional and qualified-WS failures remain at both versions.

The merge preserves the specified rule order. Additional MOVE, ADD and INSPECT overlap probes each produce exactly one CBL-57 at **22:17**, **22:16**, and **22:26**; declaration clashes produce CBL-61 first. Live LSP locations for CBL-57/61 are correct. Empty-match MOVE CORRESPONDING remains a no-op.

The Cardano gate is shared with CBL-57. Midnight CPS probes pass both; Midnight compilation preserves the same `MIDNIGHT-WORKING-OCCURS-UNSUPPORTED` refusal without CBL-62.

`suites.py`: **CBL-62 31/31, G1–G4 10/10, LSP parity 3/3**. Fresh `cu229.py` compilations reproduce the round-1 hashes exactly. Its seven-column, 256-row write/read/CONS probe changes from base evaluation **6** to HEAD **0**. That artifact change is sound at the affected seams; whole-validator acceptance remains unproven.