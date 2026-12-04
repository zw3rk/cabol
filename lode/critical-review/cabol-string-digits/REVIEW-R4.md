**REVISE — five BLOCKING findings.** Reviewed HEAD `69848e6c9`; runtime findings reproduce at `-O1` and default.

1. **The pre-pass misses byte-backed sources, changing successful base results.** [transform_expr.ml:3609](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3609), [3775](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3775).

   ```cobol
   01 RAW PIC X(5) VALUE "A,BXY".
   01 SRC REDEFINES RAW PIC 9(5).
   01 N PIC 9(3).
   ...
   MOVE SRC TO N.
   STRING N DELIMITED BY SIZE INTO OUT END-STRING.
   ```

   Base returns `"A,BXY"` plus padding. HEAD exits **6**, `Type mismatch: Expected integer constant`. UNSTRING changes base `"A"` into **CBL-72**; delimiter use introduces **CBL-70**. COMPUTE, SET, MOVE chains, and PERFORM THRU reproduce the missed taint.

   Two further accepted paths reproduce it: copying a BYTESTRING map iteration key into numeric `N`, and `SET N TO SRC OF G2` where the pre-pass finds an earlier numeric `SRC`. Thus the census’s “no taint” map-binder claim misses subsequent copies.

2. **The source locator changes acceptance based on comments and file availability.** [transform_expr.ml:3388](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3388), [3200](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3200).

   ```cobol
   01 N PIC 9 VALUE 1.
      88 MATCHED VALUE 1
   *> VALUE "a"
      .
   ```

   Base returns integer **1**. HEAD wrongly refuses **CBL-76**, quoting `"a"` from the comment. Conversely, placing `*> VALUE 1` between an 88’s VALUE keyword and actual `"a"` makes HEAD accept the illegal declaration.

   Item diagnostics likewise silently point into comments. Parsing `88 MATCHED VALUE "1"` and then renaming its source file changes CBL-76 into **`LOWERED WITHOUT CBL-76`**. No crash occurred in these probes.

3. **`operand_runtime_kind` violates its documented representation guarantees.** [transform_expr.ml:3862](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3862).

   Direct API calls followed by authentic compilation/evaluation show:

   | Operand declaration | Answer | Evaluated representation |
   |---|---|---|
   | PIC 9 alias over PIC X `"A,B"` | `Int` | ByteString |
   | `PIC 9(3) OCCURS 2 VALUE 42` | `Int` | List of Data |
   | `PIC X(3) OCCURS 2 VALUE "A,B"` | `Bytes` | List of Data |

   The alias branch classifies the alias’s default instead of its storage; table declarations lack a guard. These answers are unsafe for lanes 36/38. The parity matrix cannot detect API drift: this entry point has no callers or tests.

4. **A legal level-88 child makes an elementary scalar look like a group.** [transform.ml:2776](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:2776), [transform_expr.ml:3908](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3908).

   With `01 N PIC 9(3) VALUE 42. 88 MATCHED VALUE 42.`, STRING still exits **6**, `Expected bytestring constant`, instead of producing `"042"`. LENGTH OF receives **CBL-71** instead of **3**. A PIC X scalar with a legal 88 also receives CBL-71. Condition names do not make these items groups.

5. **The requested F3 LINKAGE-cache result remains unfixed.** [transform_expr.ml:3843](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform_expr.ml:3843).

   With LINKAGE `INPUT-N PIC 9(3)`, datum integer 42:

   ```cobol
   CALL "sum-output-value-at-script"
       USING INPUT-N "" "" RETURNING UNUSED.
   IF UNUSED < 0 REJECT END-IF.
   STRING INPUT-N DELIMITED BY SIZE INTO OUT END-STRING.
   ```

   Generated UPLC contains `link_cached_input_n_…`, confirming the cache path. HEAD still exits **6**, `Expected bytestring constant`; LENGTH OF instead fails compilation with **`[BE-CPS-WF] Free variable … INPUT-N`**. Base has the same failures; the requested `"042"`/3 outcomes are absent.

**NONBLOCKING — CBL-76 diagnostic coverage is overstated.** [transform.ml:6663](/Users/angerman/Projects/zw3rk/cabol-strdigits/src/cps/transform.ml:6663) checks width first: `PIC 9(3) VALUE "A"` produces the old uncoded `Unsupported pattern` at the item, not CBL-76 at the literal. HIGH-VALUE(S), QUOTE(S), ALL, and 88 THRU/SPACES remain earlier syntax errors in both compilers; they do not exercise CBL-76.

Exact compiler/evaluator commands and outputs are in the [round-4 evidence directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/strdigits-probes/r4): `final-findings-commands.log`, `census_probes-commands.log`, `qualified-set-commands.log`, `api_run-results.log`, and `cache-commands.log`. Reproduction runners use:

```sh
direnv exec "$W" env TMPDIR="$P" python3 "$P/final_findings.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/census_probes.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/api_run.py"
direnv exec "$W" env TMPDIR="$P" python3 "$P/cache_probe.py"
```

Here `W` and `P` are the supplied worktree and round-4 scratch directory.

Other requested checks:

- **r1:** all 16 case/settings unchanged. **r2:** only B3 and both B4 programs change, each to decided CBL-76. **r3:** F1/F4 become decided CBL-76; F2 preserves base values; F3 loop/function cases produce `"042"`/3. Function parameters pass at default budget and budget 0; PIC X accumulator length returns 6.
- Supported CBL-76 VALUE kinds, nested 88 literals, copybook/continuation locations, and legal near-misses pass. Quoted `"VALUE"` does not confuse the locator. Actual Midnight CLI diagnostics match base.
- Bounded HEAD rebuild passed. Sequential suites: **77/77**, parity **2/2**, **47/47**. The matrix pins exact outcomes and refusal locations; **61 sampled cells × two settings** match fresh base runs.
- Seven sampled programs, including `string_unstring_test.cabol`, emit byte-identical UPLC at both settings. Protected diff is empty.

Repository unchanged. No Lean or prohibited full suites ran.