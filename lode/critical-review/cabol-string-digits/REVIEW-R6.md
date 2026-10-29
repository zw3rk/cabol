**REVISE — reviewed HEAD `64f77b11d`. Four blockers remain.** All counterexamples reproduce at `-O 1` and default.

Here `W` is the supplied worktree and `P` is the [round-6 evidence directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r6). Probe commands use:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/<script>.py"
```

1. **BLOCKING — LENGTH OF ignores Unknown and changes a successful MAIN result.** [transform_expr.ml:6611](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6611), [6644](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6644).

   Declare `T PIC X(3) OCCURS 2 TIMES VALUE "ABC"` under each of two groups, plus scalar `X PIC X(3)`. Then:

   ```cobol
   MOVE T TO X.
   COMPUTE L = LENGTH OF X.
   GOBACK RETURNING L.
   ```

   `list_moves.py`: **MAIN and BASE return integer 2; HEAD exits 6**, `Type mismatch: Expected bytestring constant`. The hook correctly answers **`X: Unknown`**, but LENGTH selects byte length from PIC alone. Returning X directly confirms all three compilers stored the same native list. Threaded paragraphs reproduce this at budget 0 and default.

2. **BLOCKING — inherited G1 columns receive false scalar proofs.** [transform_expr.ml:6458](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6458), [6011](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:6011).

   ```cobol
   01 G OCCURS 2 TIMES.
      05 N PIC 9(3) VALUE 42.
   ...
   COMPUTE L = LENGTH OF N.
   GOBACK RETURNING L.
   ```

   `probes.py`: HEAD reports **`N: Int`**, although G1 initializes N as a list. HEAD and MAIN return **2** through LENGTH; `FUNCTION NULL-LIST(N)` also succeeds and reports nonempty. PIC X columns incorrectly answer **Bytes**.

   Resolution finds `[G; N]`, then classification discards G and checks only N’s own OCCURS. The allow-list therefore does not describe the merged storage representation.

3. **BLOCKING — valid LINKAGE operands bypass decided refusals.** [transform.ml:3008](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:3008), [3087](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:3087), [2932](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2932).

   With one unambiguous `INPUT-N PIC 9(3)` beneath DATUM:

   - `STRING "A,B" DELIMITED BY INPUT-N OF DATUM ...`
   - `UNSTRING INPUT-N OF DATUM DELIMITED BY "," ...`

   `link_qualified.py`: both **compile successfully, then exit 6**, rather than CBL-70/72. `link_controls.py` confirms the bare forms correctly refuse. Qualified UNSTRING delimiters have the same gap.

   Changing the declaration to **S9(3)** makes STRING produce **`"042"`**, through both bare and qualified reads, instead of CBL-69. These are single-level, unique references.

4. **BLOCKING — the check-only path still resolves different storage.** [transform_expr.ml:1167](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:1167).

   Declare a WS table X, while LINKAGE DATUM contains Q but no X. Use `X OF DATUM` as a STRING source.

   `probes.py`, `missing-qual-string-src`: the shared resolver/hook answers **Unknown** for the qualification fault; MAIN reports **`Field not found in linkage records: X OF DATUM`**. HEAD’s separate `refuse_operand_element` lookup instead selects the bare WS table and emits **CBL-62, `use X(n)`**.

   Thus the “ONE resolution” requirement is not fulfilled. `override_holding_of` centralizes the new consumers, but older `bare_decl_chain` also retains independent override peeling.

**NONBLOCKING — evidence correction:** [repin_list.txt:17](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/strdigits/r10/repin_list.txt:17) incorrectly describes the two `r12-sg-{cond88,dup-sub}-string-src` cells as `ibytes=true` and HEAD/R13-identical. Both flags were already false on MAIN; fresh outputs differ.

The remaining checks passed:

- `suites.py`: length **95**, parity **3**, API **54**, binder **18**, CBL-63 **47**; lane-29 matrix **3244**, table-field **70**, remainder **10**, builtin-args **21**, D9 **27**. Matrix used **R13**, with **zero failures and skips**.
- Original R5 scope/LINKAGE probes now follow the revised contract; flat-table writes and converted/raw MATCHING checks pass.
- Interplay produces `"007"`/`"042"`, preserves CBL-62 precedence, and counts tables correctly.
- The **190 restored assertions**, **18 retained exceptions**, and **residual three refusal arms** are justified. A scratch-only byte mutation fails the restored `cond88` assertion.
- Conformance observes the real compiler and rejects a mutated covered answer. However, it has **zero positive List observations**, missing finding 2.
- **32 tracked programs** are byte-identical HEAD/MAIN at both settings, with identical emitted bytes when the hook is enabled. Protected diff is empty; repository status remains clean.

The full 793-program survey was not repeated. No Lean or prohibited full suites ran.