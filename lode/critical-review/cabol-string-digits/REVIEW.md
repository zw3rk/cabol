**REVISE — three BLOCKING findings**, reproduced at `-O1` and default.

1. **Group tables lose supported `LENGTH OF` behavior.** [transform_expr.ml:2925](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:2925) rejects every group before checking `OCCURS`.

   Input: `01 G OCCURS 3 TIMES.` with subordinate `05 A PIC X(2) VALUE "AB".`, then `COMPUTE L = LENGTH OF G`.

   Base: pluc returns `(con integer 3)`. Head: `length-group-table.cabol:15:23: error: [CBL-71] ...`. Table counting must take precedence over the group refusal.

2. **Qualified operands bypass formatting and refusals.** [transform.ml:2773](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2773) and the related classifiers omit `OpQualified`/`OpQualifiedMulti`.

   Input: `01 GRP. 05 N PIC 9(3) VALUE 42.`, then `STRING N OF GRP DELIMITED BY SIZE INTO OUT`.

   Head compiles, but pluc exits **6**, `Type mismatch: Expected bytestring constant`, instead of contributing `"042"`. Qualified signed sources, PIC-less numeric sources, numeric delimiters, and numeric UNSTRING sources likewise bypass **CBL-69/73/70/72** and fault.

3. **Byte-backed REDEFINES aliases acquire new refusals.** [transform.ml:2800](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2800), [transform.ml:2873](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2873) classify aliases solely by their numeric picture.

   Input: `01 RAW PIC X(3) VALUE "A,B". 01 N REDEFINES RAW PIC 9(3).`, then `UNSTRING N DELIMITED BY "," INTO OUT`.

   Base returns `(con bytestring #41)` (`"A"`). Head refuses at `bytes-unstring-alias.cabol:16:11` with **CBL-72**. Using this alias as a delimiter similarly introduces **CBL-70**. This violates the requested alias near-miss preservation.

[Exact reproduction commands and output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r1/reproduce.log) are in the designated scratch directory. The runner is:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/reproduce.py"
```

Here `W` is the supplied worktree and `P` is its designated `strdigits-probes/r1` scratch directory.

Other checks passed:

- All **30** ordinary digit evaluations: widths 1/3/18, zero, short/full values, overflow, and negatives. `1234 → "234"` and `-5 → "005"` match the stated COBOL rule; datum-fed cases also pass.
- Mixed sources, literal delimiters, pointer updates, and overflow rejection pass. `ON OVERFLOW` syntax is rejected by both compilers.
- PIC X lengths after variable MOVEs return **2** and **9**.
- Existing suites: **28/28** and **47/47** pass.
- All three requested corpus programs emit identical UPLC/Flat bytes at both levels. STRING fixture CPU/memory also match.
- Tested Midnight diagnostics match base; successful Midnight execution remains unverified. The full survey was not rerun.

Repository unchanged; no rebuild or Lean execution.