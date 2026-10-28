**REVISE — two blocking findings.** The five original round-4 findings are fixed, but binding classification still has gaps.

Here, `P` means the supplied round-5 probe directory and `W` the worktree. Probe commands used:

```sh
TMPDIR="$P" direnv exec "$W" python3 "$P/r4/<script>.py"
```

All evaluations used the specified absolute pluc.

1. **BLOCKING — SELECT bindings are missing from the binding-form table and classification.** [transform.ml:8165](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform.ml:8165) binds SELECT constants inside the WS bindings, but [transform_expr.ml:670](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:670) still classifies the shadowed WS declaration.

   Concrete input:

   ```cobol
   SELECT X ASSIGN TO KEY-HASH "4142".
   ...
   01 X PIC X(2) OCCURS 3 TIMES VALUE "ZZ".
   01 B PIC X(2).
   ...
   MOVE FUNCTION UN-B-DATA(X) TO B.
   IF FUNCTION EQUALS-BYTES(B, "AB")
       ACCEPT ELSE REJECT END-IF.
   ```

   `selected_binding.py`: base compile/evaluation **0/0**; HEAD compile **1**:

   ```text
   :24:31: error: [CBL-62] X is a table field (X OCCURS 3); use X(n)
   ```

   The actual read uses the SELECT byte value. This falsely refuses a working program.

2. **BLOCKING — full-width REDEFINES aliases can carry tables.** [transform_expr.ml:667](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:667) classifies every REDEFINES read as scalar. However, [transform_expr.ml:155](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:155) returns `base_term` unchanged for a full-width alias.

   ```cobol
   01 A PIC 9 OCCURS 3 TIMES VALUE 7.
   01 X REDEFINES A PIC 9.
   01 N PIC 9.
   ...
   COMPUTE N = FUNCTION ADD-INTEGER(X, 1).
   IF N = 8 ACCEPT ELSE REJECT END-IF.
   ```

   `new.py`, `alias-table-identity`: both compilers compile **0**, then evaluate **6**:

   ```text
   Type mismatch: Expected integer constant
   ```

   HEAD consumes a table-kind binding without CBL-62. The existing [matrix pin:3151](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:3151) explicitly preserves this runtime failure.

The reported binding-kind redesign is therefore incomplete: `transform_identifier` still returns only a term; the separate classifier reconstructs kind from declarations and selected exceptions. Unknown bindings conservatively avoid refusal, but SELECT shadowing does not.

Verification otherwise passed:

- The five requested round-4 scripts rerun: original legal shadows accept; table operands refuse; DYNAMIC STRING targets report CBL-62.
- Round-3 scripts: **102 cases**, expected outcomes reproduced.
- Indexed, SEARCH, and CU-229 seven-column probes: base evaluation **6**, HEAD **0**. Their HEAD UPLC matches saved round-3 bytes exactly. Commit `a519e1ffe` deliberately introduced the relevant G1–G3 repairs; the probes verify the resulting values.
- `spots.py`: `search_test`, `inspect_all_test`, and the existing LINKAGE OCCURS DYNAMIC signatory regression compile, accept, and retain identical base/HEAD bytes at default and `-O1`.
- Matrix: **1435/1435** with the author’s configured baseline. **NONBLOCKING:** substituting the supplied staging baseline produces seven obsolete baseline-expectation failures involving STRING/UNSTRING; the passing matrix uses the older `cabol-base`.

Repository remains clean. No rebuild, complete dune test, Lake, or Lean execution.