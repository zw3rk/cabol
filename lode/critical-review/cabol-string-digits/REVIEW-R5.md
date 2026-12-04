**REVISE — reviewed HEAD `e6953161c`. Three representation/correctness blockers and one binding-policy mismatch remain.** Runtime counterexamples reproduce at `-O 1` and default.

Here `W` is the supplied worktree and `P` is the [round-5 evidence directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r5). It contains complete inputs, commands, and evaluator output.

1. **BLOCKING — scope proofs conflate different bindings, changing successful base results.** [transform_expr.ml:3855](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3855), [4109](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:4109).

   ```cobol
   01 RAW PIC X(3) VALUE "A,B".
   01 K REDEFINES RAW PIC 9(3).
   01 N PIC 9(3) VALUE 42.
   01 T PIC 9 OCCURS 1 TIMES VALUE 1.
   01 OUT PIC X(24) VALUE "------------------------".
   ...
   SEARCH T VARYING k
       AT END CONTINUE
       WHEN 1 = 1 MOVE K TO N
   END-SEARCH.
   STRING N DELIMITED BY SIZE INTO OUT END-STRING.
   GOBACK RETURNING OUT.
   ```

   The lowering distinguishes lowercase binder `k` from uppercase `K`; the pre-pass uppercases both. It therefore proves `N` integer although the write stores bytes.

   Command: `direnv exec "$W" env TMPDIR="$P" python3 "$P/scopes.py"`.

   Output: `search-case`: base **eval 0**, `"A,B"` plus padding; HEAD **eval 6**, `Type mismatch: Expected integer constant`. Returning `N` directly evaluates to `#412c42`, while the API answers **Int**.

   `followups.py` reproduces this with ordinary PERFORM VARYING. It also reproduces a qualification error: inside SEARCH VARYING K, MOVE CORRESPONDING reads qualified `K OF SRCG`, but the proof walker treats that source as the index. Base succeeds; HEAD faults. `last_checks.py` shows the first program also changes successful UNSTRING into **CBL-72** and delimiter use into **CBL-70**, both at `23:11`.

2. **BLOCKING — LINKAGE PIC declarations do not prove native representations or datum shapes.** [transform_expr.ml:4277](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:4277).

   With LINKAGE `15 INPUT-N PIC 9(3).` and `GOBACK RETURNING INPUT-N`, the API answers **Int**, but evaluation returns **`(con data (I 42))`**. Supplying bytes or a list instead returns **`(con data (B #412c42))`** or **`(con data (List [I 1, I 2]))`**, still classified Int. S9 behaves likewise. PIC X answers **Bytes** while returning Data, including wrongly shaped integer/list datums.

   Command: `direnv exec "$W" env TMPDIR="$P" python3 "$P/focus.py"`.

   Comparisons and arithmetic unwrap and reject wrong shapes; that use-site behavior does not establish the API’s promised representation “without any use-site unwrap.”

   **The API conformance test masks this defect:** [reg_CBL37_api_conformance.ml:309](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_api_conformance.ml:309) explicitly accepts Data-wrapped integers as Int. Its [api_context](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_api_conformance.ml:218) also reconstructs a context rather than observing the actual lowering context; the tested operand is authored separately from `operand_src`. Covered ordinary Int/Bytes/List mismatches would fail, but this is not the requested mechanical, live-context guarantee.

3. **BLOCKING — tables answer List regardless of writes.** [transform_expr.ml:4356](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:4356).

   ```cobol
   01 N PIC 9(3) OCCURS 2 TIMES.
   ...
   MOVE 42 TO N.
   GOBACK RETURNING N.
   ```

   `focus.py`: API **List**; both compilers evaluate **`(con integer 42)`**. `MOVE TRUE TO N` yields Bool. A PIC X table followed by `MOVE "ABC" TO N` yields ByteString while answering List.

   `scopes.py` additionally demonstrates a PIC-directed MATCHING table bind: API List, evaluated integer 42. The declaration alone cannot establish a list-valued binding after these stores.

4. **BLOCKING — pattern binders still receive proofs despite the binding Unknown decision.** [transform_expr.ml:4162](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:4162).

   `followups.py`, `match-scalar-return`: declare `N PIC 9(3)`, then `EVALUATE MATCHING M WHEN CONSTR 0 (N) GOBACK RETURNING N`. The API answers **Int**. This particular value is correctly unwrapped to integer 42, but the controller explicitly requires pattern binders to remain Unknown; downstream refusals would violate that policy.

The requested rechecks otherwise pass:

- **r1:** 6 identical observations; 10 differences are the decided `"042"` or CBL-69/70/72/73 outcomes. **r2:** only six decided CBL-76 differences.
- **r3:** numeric text declarations become CBL-76; shadowed reads remain identical; accumulator/function cases produce `"042"`/3. Function paragraphs pass at default budget and budget 0.
- **r4:** alias copies and qualified SET preserve base values/faults. Comment acceptance and literal locations are corrected. Numeric+88 produces `"042"`/3; PIC X+88 returns byte length; real groups retain CBL-71. Cached LINKAGE produces `"042"`/3 without the free-variable fault.
- CBL-76 comment, continuation, copybook, unreadable-source fallback, near-miss, and precedence checks pass. Midnight CLI diagnostics match base.
- Rebuilt sequential suites pass: **length 92/92, parity 3/3, API 41/41, CBL-63 47/47**.
- **61 sampled matrix cells × two settings** match fresh base pins. The matrix checks exact refusal positions and behavior for covered cells, but remains green despite the classifier counterexamples above.
- Seven sampled programs, including `string_unstring_test.cabol`, emit byte-identical UPLC at both settings. Protected diff is empty.

**NONBLOCKING — report correction:** [the matrix row list](/Users/angerman/Projects/zw3rk/cabol-strdigits/test/reg_CBL37_string_digits_parity.ml:2262) references all **259** row definitions, plus five datum rows. The reported 36 dead definitions are referenced and executed; the “223 rows” count is stale.

Repository sources remain unchanged. No Lean or prohibited full suites ran. The 663-program survey was not independently repeated.