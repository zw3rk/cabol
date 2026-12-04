**REVISE — three blocking defects.** Confirmed with the base and HEAD compilers, the fixed pluc, and the repository reference evaluator at O1 and O3.

1. **BLOCKING — UNSTRING checks the declared width instead of the current source length.** [transform.ml:3030](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:3030)

   - `SRC PIC X(6); MOVE "AB" TO SRC; P=4; UNSTRING SRC ... WITH POINTER P`: base and HEAD **ACCEPT**; expected script rejection.
   - `SRC PIC X(2); MOVE "ABCDEF" TO SRC; P=4; UNSTRING SRC ... INTO X`: base returns `"ABCDEF"`; HEAD rejects; expected `X="DEF"`.

   The guard must use the runtime byte length, consistent with MOVE’s representation.

2. **BLOCKING — CBL-64/65 accept noninteger PIC-less items.** [transform.ml:2553](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:2553)

   - `01 P VALUE "3". STRING "A" DELIMITED BY SIZE INTO OUT WITH POINTER P`: base accepts; HEAD compiles, then faults with **`Type mismatch: Expected integer constant`**. Reference: `lessThanInteger: non-integer args`.
   - `01 T VALUE "5". UNSTRING "A,B" ... TALLYING IN T. GOBACK RETURNING T`: base returns bytes `"5"`; HEAD faults with the same type mismatch. Reference: `addInteger: non-integer args`.

   Expected located CBL-64/65 refusals. `Ok None` currently conflates PIC-less alphanumeric items with integer items.

3. **BLOCKING — valid large STRING gaps fault in a builtin.** [transform.ml:2886](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:2886)

   Input: `OUT PIC X(9000)`, `P PIC 9(5) VALUE 8500`, then `MOVE "A" TO OUT; STRING "B" DELIMITED BY SIZE INTO OUT WITH POINTER P`.

   Base accepts. HEAD fails with **`replicateByte: count exceeds maximum of 8192`**, rather than completing normally. Expected `"A"` + 8,498 spaces + `"B"`, with `P=8501`; this fits the declared target.

4. **NONBLOCKING — O3 repeats length calculations inside the STRING scanner.** [transform.ml:2773](/Users/angerman/Projects/zw3rk/cabol-string-cobol/src/cps/transform.ml:2773)

   For 64 `"A"` bytes, delimiter `"|"` absent, both versions return identical bytes. The reference observer records **3 `lengthOfByteString` calls at O1 versus 196 at O3**. Fixed-pluc O3 CPU/memory: base **6,209,167 / 32,988**, HEAD **81,015,248 / 350,538**. That total cost includes the newly required scan; it does not isolate the repeated lengths’ cost.

   Finder recursion itself is bounded: each unsuccessful step advances one byte and checks the source end. Multiple delimiters/receivers can rescan suffixes.

5. **NONBLOCKING — the register’s representation claim is false.** [cabol.md:2135](/Users/angerman/Projects/zw3rk/cabol-string-cobol/lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:2135)

   “Space-padded/truncated to `n`” contradicts execution. `MOVE "ABCDEF" TO X` with `X PIC X(2)` returns all six bytes at base and HEAD; HEAD UNSTRING does likewise. Short fields remain short. The implemented verbatim assignment matches MOVE.

Reproduction files are in [r1](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/string-cobol-probes/r1). With `WT` set to the reviewed worktree and `R` to that directory, the commands used were:

```sh
direnv exec "$WT" env TMPDIR="$R" python3 "$R/recheck.py" \
  u_short_source u_long_source p_picless t_picless_used s_large_gap

direnv exec "$WT" env TMPDIR="$R" python3 "$R/recheck.py" \
  cost_string_64 move_long u_longfield_value
```

The remaining requested value cases passed: grouping and trailing SIZE, multibyte/absent/position-one delimiters, short-target gap filling, adjacent fields, delimiter ties/overlap, pointer updates, additive tallying, and receiver widths. Ordinary overflow probes reached the script error term without truncation. The existing suite passed **35/35**.

Located CBL-63/64/65 examples, capacity boundaries for STRING and literal/declared UNSTRING sources, and CBL-61 → CBL-57 → new-rule precedence checked correctly. PIC-less receivers and oversized integer pointers were accepted.

The re-pin commit changes only the nine permitted STRING/UNSTRING artifacts. The O1 range fixture is untouched. `arithmetic_check.cabol` and `bytestring_eq_test.cabol` compiled byte-identically against base at O1/O3. Repository status remains clean; no rebuild or Lean execution was needed.