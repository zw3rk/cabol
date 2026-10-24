reviewer: gpt-6.1-sol (codex CLI), round 2, verdict REVISE
**REVISE.** The original probes are fixed, but three blocking variants remain.

All probes used `direnv exec /Users/angerman/Projects/zw3rk/cabol-backlog12`, compiling with `_build/default/src/cabol.exe compile FILE -O 1 -o OUTPUT` and evaluating with `pluc --timeout 5 OUTPUT '(con data (Constr 0 []))'`. Links below contain exact programs, argv, and output.

1. **BLOCKING — `COMPUTE` skips its successful-size handler**, [type_checker.ml:802](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:802).

   [Exact program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r2/compute-not-size-kind.cabol):
   ```cobol
   COMPUTE WS-N = 1
   NOT ON SIZE ERROR
    MOVE FUNCTION SHA-256(42) TO WS-X
   END-COMPUTE.
   GOBACK RETURNING WS-X.
   ```
   Compilation exits **0** without TYPE007; `pluc` exits **6**:
   ```text
   Type mismatch: Expected bytestring constant
   ```
   Wrong arity in the same handler instead reaches an unlocated CPS error. Walk `not_on_size_error` too. [Command/output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r2/compute-not-size-kind.head.json).

2. **BLOCKING — identical calls share the first location**, [type_checker.ml:715](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:715).

   [Exact program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r2/duplicate-args.cabol):
   ```cobol
   GOBACK RETURNING FUNCTION APPEND-BYTES(
    FUNCTION SHA-256(42),
    FUNCTION SHA-256(42)).
   ```
   Compilation exits **1**, reporting both diagnostics at **16:1**; the second call is **17:1**. Structural equality plus `List.find_opt` repeatedly selects the first occurrence. Same-line duplicates reproduce it. A spanless MOD desugar also borrows an earlier explicit call’s location through the fallback at line 718. [Command/output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r2/duplicate-args.head.json).

3. **BLOCKING — nested bytes results incorrectly pass Data positions**, [type_checker.ml:592](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:592).

   [Exact program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r2/nested-bytes-at-data.cabol):
   ```cobol
   GOBACK RETURNING FUNCTION SERIALISE-DATA(FUNCTION SHA-256("x")).
   ```
   Compilation exits **0**; `pluc` exits **6**:
   ```text
   Type mismatch: Expected integer constant
   ```
   `lift_data_arg` wraps this definite bytestring result with `IData`. Unlike a string literal, it does not receive `BData`. The blanket `KData, SBytes` exemption misses this definite failure. Literal-bytes and nested-integer controls evaluate successfully. [Command/output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r2/nested-bytes-at-data.head.json).

**NONBLOCKING — register prose overclaims**, [cabol.md:2056](/Users/angerman/Projects/zw3rk/cabol-backlog12/lode/language-family/corpus-translation-2026-09-17/sections/cabol.md:2056): “never with a produced artifact” contradicts the base probes that compile successfully and then fault. The table has **123** spellings, rather than the stated **96**.

Verification:

- All 23 round-1 probes rerun; **11 accepted outputs byte-identical** to base. No working-program regression found.
- NOT, EVALUATE WHEN, PERFORM UNTIL, direct COMPUTE, array-index, multiline, native G2/MlResult, COPY and replacement probes behaved as expected. Same-process LSP parse recovery showed no stale diagnostics.
- Datum pin is exact; **27/27** builtin tests and **12/12** datum tests pass. The DEBT entry matches the 14-program table.
- Read-only gate equivalents: **247 passed, same 6 Midnight failures**; **97** UPLC goldens, **83** published map pairs, **86** sourcemap cases pass. One short timeout passed with the project’s 300-second limit. Another **10** base/HEAD samples were byte-identical.

Repository unchanged. No builds, Lean, or complete Dune test run.