# Compiler backlog lane 12 — review round 1

Reviewer: gpt-6.1-sol through the codex CLI (independent), 2026-10-24. Branch family/compiler-backlog-20261024 at 6e1d734fe, base 1d2a7b4ca. The first session (prompt codex/eq/backlog12-r1-prompt.txt) was stopped by the provider's content filter (false 'cybersecurity' flag) before a verdict; this is the restarted session (prompt codex/eq/backlog12-r1b-prompt.txt, same scope, plainer wording). Probes: controller scratch codex/eq/backlog12-probes/r1b/ (builtin-review/, data-review/REPORT.md, karda-review/REVIEW.txt).

**REVISE.** CABOL newly refuses working programs and leaves several requested checks incomplete. No actionable Karda defect found.

All probes used `direnv exec /Users/angerman/Projects/zw3rk/cabol-backlog12 …`. Repository unchanged; no Lean or complete Dune test run.

Exact programs and commands are recorded in [HEAD results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/head-results.json) and [base results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/base-results.json). Compilation used `compile FILE -O 1 -o OUTPUT`; evaluation used `pluc --timeout 5 OUTPUT '(con data (Constr 0 []))'`.

1. **BLOCKING — Boolean variables newly refused**, [type_checker.ml:526](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:526).

   [Exact program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/bool-variable.cabol):
   ```cobol
   MOVE TRUE TO WS-B.
   MOVE FUNCTION INTEGER-TO-BYTES(WS-B, 1, WS-N) TO WS-X.
   GOBACK RETURNING WS-X.
   ```
   `WS-B` and `WS-N` are numeric items; `WS-N = 42`. Base compile/evaluate exit **0**, returning `(con bytestring #2a)`. HEAD compile exits **1**:
   ```text
   bool-variable.cabol:15:5: error: [TYPE007] FUNCTION INTEGER-TO-BYTES: argument 1 must be a Boolean, but found numeric data item WS-B
   ```
   Assigning `FUNCTION EQ-INTEGER(1, 1)` to `WS-B` reproduces the same regression.

2. **BLOCKING — BLS kinds are wrong**, [type_checker.ml:422](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:422).

   Thirteen entries substitute `KBytes` for native G1, G2 or MlResult operands. [Exact working-base program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/bls-native-variable.cabol):
   ```cobol
   MOVE FUNCTION BLS12-381-G1-HASHTOGROUP("abc", "") TO WS-N.
   GOBACK RETURNING FUNCTION BLS12-381-G1-COMPRESS(WS-N).
   ```
   Base compile/evaluate exit **0**, returning compressed bytes. HEAD exits **1**:
   ```text
   bls-native-variable.cabol:15:0: error: [TYPE007] FUNCTION BLS12-381-G1-COMPRESS: argument 1 must be a bytestring, but found numeric data item WS-N
   ```
   Conversely, [G1-NEG("abc")](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/bls-bytes.cabol) compiles successfully, then `pluc` exits **6**: `Type mismatch: Expected BLS12-381 G1 element`.

3. **BLOCKING — `AND`/`OR` right operands bypass validation**, [type_checker.ml:621](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:621).

   [Exact program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/and-kind.cabol) contains:
   ```cobol
   IF 1 = 1 AND FUNCTION SHA-256(42) = "x"
   ```
   HEAD compile exits **0**; evaluation exits **6**: `Type mismatch: Expected bytestring constant`.

   With `OR FUNCTION INTEGER-TO-STRING(42) = "x"`, compilation fails late with `[BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`, without `TYPE008`. Wrong arity on the right likewise reaches an unlocated CPS error.

4. **BLOCKING — nested results bypass kind and literal-only checks**, [type_checker.ml:510](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:510), [type_checker.ml:582](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:582).

   [Exact program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/nested-kind.cabol):
   ```cobol
   GOBACK RETURNING FUNCTION SHA-256(FUNCTION ADD-INTEGER(1, 2)).
   ```
   HEAD compile exits **0**; `pluc` exits **6**: `Type mismatch: Expected bytestring constant`.

   `VALUE-OF-OUTPUT-ASSET(FUNCTION ADD-INTEGER(0, 0), "", "")` bypasses `KIntLit`, then fails late with `Unsupported pattern: FUNCTION VALUE-OF-OUTPUT-ASSET expects (integer-literal, policy, name)`.

5. **BLOCKING — new diagnostics can identify the wrong line**, [type_checker.ml:595](/Users/angerman/Projects/zw3rk/cabol-backlog12/src/validation/type_checker.ml:595).

   [Exact multiline program](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/builtin-review/location-nested.cabol) places the invalid inner FUNCTION on line **15**, column **4**. Both `TYPE007` diagnostics report **14:0**, the outer `GOBACK`. Nested operands inherit the enclosing location.

**NONBLOCKING — Data follow-up.** These are existing lowering issues, as requested. Full paths, emitted terms and evaluator logs are in the [14-program evidence table](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/data-review/REPORT.md).

| Program:line | Shape | Unwrapped? / evidence |
|---|---|---|
| CU-023:277,316 | LINKAGE commitment bytes | Yes, `unBData` before equality |
| CU-027:281,287 | LINKAGE owner/oracle bytes | Yes |
| CU-045:436,471,511 | LINKAGE order hash | Yes |
| CU-050:542,565 | LINKAGE transaction ID | Yes |
| CU-051:277 | `SERIALISE-DATA` result → SHA | No unwrap needed: native bytes |
| CU-056:491–622 | LINKAGE/read byte values | Yes, at argument or producer |
| CU-114:675,696 | Append/serialization result → SHA | No unwrap needed: native bytes |
| CU-123:323,331,372 | LINKAGE/read byte values | Yes |
| CU-124:317,326 | LINKAGE token symbols | Yes |
| CU-127:264,266,311,313 | LINKAGE currency/token bytes | Yes |
| CU-145:455 | Signatory array Data → equality | **No** `unBData`; isolated emitted-read probe exits 6 |
| CU-226:394 | Serialization result → SHA | No unwrap needed: native bytes |
| CU-229:945,960 | Nibble/prefix arrays → CONS | **No** `unIData`/`unBData`; probes exit 6 |
| CU-230:370,376 | Coefficient array → scalarMul | **No** `unIData`; probe exits 6. G2 temporary itself is native and valid |

CU-230 also lacks `unBData` before array-fed G2 uncompress. CU-145 has an earlier initializer fault; these isolated probes do not establish whole-contract reachability.

**NONBLOCKING — one existing pin was weakened**, [test_datum_schema_hook.ml:236](/Users/angerman/Projects/zw3rk/cabol-backlog12/test/family_datums/test_datum_schema_hook.ml:236): exact message equality became substring matching with any numeric position. `test_call_cps.ml` preserves exact text and adds filename/line checks.

Remaining results:

- **Karda:** all **205 sources**, base/HEAD check+compile: **151 accepted, 54 refused**, identical verdicts and accepted UPLC. Another **76 probes** found no remaining raw failure. [Evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/backlog12-probes/r1b/karda-review/REVIEW.txt).
- Table audit covered **123 spellings including aliases**: no arity/order disagreement found; slice, integer-to-bytes and scalarMul orders are correct. Empty/variadic LIST-DATA works.
- Midnight bypass confirmed. `TYPE007`/`TYPE008` were unused at base.
- Unknown CALL: `cps`, `compile`, `run`, `blueprint`, batch and LSP normalize the located error. Watch delegates to batch. No uncaught public subcommand found; private `src/cps/test_cps.ml:14` still exits 2 with an uncaught exception.
- Focused suites passed: builtin **10**, CALL **286**, datum **12**, Karda refusals **11**.