**REVISE — five blocking findings remain.** All four R4 reproducers are fixed. R1–R3 reproducers remain fixed or receive the approved declaration refusal.

- **BLOCKING — CORRESPONDING writes disappear across loop iterations.** [transform_perform.ml:448](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_perform.ml:448) threads the destination group instead of its written leaf bindings. With `G.A.N=1`, `H.B.N=2`, execute `PERFORM UNTIL I > 0 MOVE CORRESPONDING A TO B ADD 1 TO I END-PERFORM`, then return `N OF H`: HEAD returns **2**, expected **1**. The direct MOVE returns 1. UNTIL, VARYING and matching top-level groups reproduce this. Input: `r5-loop-corr-2.cabol`.

- **BLOCKING — SET through a paragraph still loses the parent write inside a loop.** [transform_perform.ml:375](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform_perform.ml:375) omits called-paragraph mutations. With `G.N=0`, unique `88 READY VALUE 1`, and `H.N=2`, a one-iteration loop calling a paragraph containing `SET READY TO TRUE` leaves **G.N=0**, expected **1**. Calling the paragraph outside the loop returns 1. Input: `r5-para-set.cabol`.

- **BLOCKING — qualified MAP dispatch uses the homonym’s type.** [transform.ml:5173](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:5173) discards qualifiers. LINKAGE `G.M MAP-OF INTEGER TO INTEGER`, `H.M MAP-OF INTEGER TO BYTESTRING`; `CALL "map-value-of-key" USING M OF G 1 RETURNING R` reads G’s integer 7 but faults **`unBData((I 7)) failed`**. Renaming H.M returns 7. Input: `r5-map-G-False.cabol`.

- **BLOCKING — MOVE’s group/scalar check still scans by name.** [transform.ml:2188](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/transform.ml:2188). With LINKAGE G.N scalar and H.N a group containing 7, `MOVE N OF H TO D` (`D USAGE DATA`) incorrectly unwraps the constructor and faults **`unIData((Constr 0 [I 7])) failed`**. Renaming G.N returns the constructor correctly. The reverse shape falsely refuses a valid scalar MOVE as a group MOVE. Input: `r5-move-group-scalar-D.cabol`.

- **BLOCKING — adding an outer LINKAGE qualifier changes the runtime path.** [field_resolver.ml:162](/Users/angerman/Projects/zw3rk/cabol-ambig/src/cps/field_resolver.ml:162) reconstructs ancestry from the first containing exploded record. For datum G.A.N=42 and H.A.N="ABC", STRING of `N OF G` returns **"042"**; `N OF G OF SCRIPT-CONTEXT` faults **`unConstrData((B #00)) failed`**. Both uniquely denote G.A.N under C1. Input: `r5-link-skip-G-OF-SCRIPT-CONTEXT.cabol`.

All reproduce at **`-O 1` and default** with the fixed pluc. They also persist on L39R6 and BASE2; BASE2’s paragraph-SET case returns 2 instead of HEAD’s 0. These are remaining required-coverage failures, not new R7 regressions.

With `S` as the specified r5 scratch directory and `WT` as the worktree:

```sh
TMPDIR="$S" direnv exec "$WT" python3 "$S/confirm5.py"
```

[Inputs, controls and results](</private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/ambig-probes/r5/confirm5.json>) remain in scratch.

Verification: explicit HEAD CLI build passed, MD5 `837dc8b0f809b9d3743b2a06f8bcde5e`. All **31 requested suites passed: 4,373 tests, zero skips**, after fixing scratch fixture paths. Register checks and CLI/LSP span probes passed. Fourteen sampled programs matched BASE2 byte-for-byte at both settings. The scratch mutation triggered three failures and was restored exactly. Protected-path diffs, `git diff -- src`, and checkout status are empty.