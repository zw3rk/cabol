**REVISE — two blocking findings.** Repository unchanged.

Commands below ran from the worktree through `direnv exec .`, with `TMPDIR="$R"` and the fixed pluc. `$R` is the supplied [round-9 scratch directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/data-array2-probes/r9).

1. **BLOCKING — pre-existing integer unwrap is still gated.** [transform_expr.ml:2758](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_expr.ml:2758), also `:2763` and `:2768`.

   `unwrap_integer_arg_if_linkage` already exists at base `:1432`, serving COUNT builtins at base `:1904`, `:2038`, and `:2053`. This is **B behavior**, incorrectly classified as A in the audit.

   Concrete input: `gated-helper/count-sigs.cabol` declares `P` under two LINKAGE groups and executes:
   ```cobol
   COMPUTE N = FUNCTION COUNT-SIGNATURES-IN(P, SIGNERS).
   IF N = 0 ACCEPT ELSE REJECT END-IF.
   ```
   Datum: `Constr 0 [Constr 0 [I 0], Constr 0 [I 0], B #00]`.

   Command: `direnv exec . python3 "$R/gated_helper.py"`

   Result at **both optimization levels and both budgets**:
   ```text
   base: compile 0, eval 0
   head: compile 0, eval 6
   Type mismatch: Expected integer constant
   ```
   The duplicate-name output/input minimum-count probes also violate byte identity at both levels. Preserve the existing helper behavior; gate G4’s new CONSTR-tag use at that site.

2. **BLOCKING — matrix cells count evaluator setup failures as runtime evidence.** [reg_CBL62_operand_matrix.ml:6851](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:6851), with pins at [11464](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:11464).

   `r12_datum_matchb` contains invalid `B #"4142"`. Six matching cells pin evaluation exit **2**.

   Command: `direnv exec . python3 "$R/matrix_checks.py"`

   Rebuilt base and HEAD, both levels:
   ```text
   matrix 2 Error parsing argument 1: ... Expected data constructor name
   valid 6 Type mismatch: Expected list constant
   ```
   Correcting the argument to `B #4142` reaches execution. Repair these fixtures/pins and reject argument-parsing failures in the harness.

3. **NONBLOCKING — a dropped matrix combination is supported.** [reg_CBL62_operand_matrix.ml:6844](/Users/angerman/Projects/zw3rk/cabol-data-array2/test/reg_CBL62_operand_matrix.ml:6844).

   `adversarial/dropped-match-constr.cabol` uses separate MATCH-D, fields, and expected-result datum fields. `direnv exec . python3 "$R/adversarial.py"` reports compile/eval **0/0**, byte-identical base/HEAD at both levels. Thus “match + CONSTR” is not a base grammar rejection.

4. **NONBLOCKING — pre-existing LINKAGE budget mismatch.** [transform_perform.ml:2044](/Users/angerman/Projects/zw3rk/cabol-data-array2/src/cps/transform_perform.ml:2044).

   `adversarial/link-leaf-single-plain.cabol`: LINKAGE `X PIC 9 OCCURS 3`, with a twice-performed helper serialising X. The same command gives **eval 0 at default budget, 6 at budget 0**, at both levels, on **both base and HEAD**. Duplicate LINKAGE variants reproduce it. This is not a lane regression.

The remaining requested checks passed:

- Round-8 F1–F3 reproducers now behave correctly. Earlier copied scripts’ differences are explained by intended CBL-62 refusals, G1 repairs/emission changes, or preserved base refusals.
- Nested/dynamic OCCURS, SEARCH ALL, CORRESPONDING, REDEFINES, and COPY REPLACING samples preserved base behavior. DEPENDING is refused by base.
- Rebuilt suites: matrix **3239**, remainder **10**, builtin arguments **21**, CBL-62 **70**, PERFORM **27**, LSP parity **3** — all passed.
- Eight fresh survey samples were byte-identical at both levels, including CU-145, CU-230, and LINKAGE `array_test`; its valid accept/reject inputs also matched.
- CU-229 matched all four reported hashes and base evaluation outcomes.
- The controller’s survey correction is confirmed: the compared manifests differ only for CU-229 and the intended LSP refusal.
- The listed mutations have discriminating assertions by inspection; I did not apply mutations during this read-only review.