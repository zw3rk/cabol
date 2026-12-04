**REVISE. Three BLOCKING findings.**

1. **The well-typed-argument precondition is not enforced.** [totality.ml:219](/Users/angerman/Projects/zw3rk/cabol-totprec/src/uplc/totality.ml:219), [transform_expr.ml:6497](/Users/angerman/Projects/zw3rk/cabol-totprec/src/cps/transform_expr.ml:6497).

   Concrete input:

   ```cobol
   01 W USAGE DATA.
   ...
   MOVE "a" TO W.
   IF W = 1 ACCEPT ELSE ACCEPT END-IF.
   ```

   The hook reports `W: Unknown`; lowering emits an ill-typed integer comparison. All compilations succeed, but fixed-pluc evaluation gives:

   | Compiler | O0 | O1 | O3 | Default |
   |---|---:|---:|---:|---:|
   | HEAD | 6 | 0 | 0 | 0 |
   | STAGE | 6 | 6 | 6 | 6 |
   | HEAD, `totprec` disabled | 6 | 6 | 6 | 6 |

   Exit 6 reports `Type mismatch: Expected integer constant`; exit 0 returns Unit. The lane therefore widens an existing lowering defect into failure-to-success miscompilation.

   The same vector occurs with `PERFORM VARYING K, V IN M` and `IF K = V ACCEPT ELSE ACCEPT END-IF`, for both `MAP-OF BYTESTRING TO BYTESTRING` and `DATA TO DATA`, without PIC homonyms. The classifier permits matching kinds, but [transform_expr.ml:10351](/Users/angerman/Projects/zw3rk/cabol-totprec/src/cps/transform_expr.ml:10351) still selects the integer builtin.

2. **Unwritten WS DATA is falsely classified as Data.** [transform_expr.ml:6498](/Users/angerman/Projects/zw3rk/cabol-totprec/src/cps/transform_expr.ml:6498).

   `01 W USAGE DATA.` followed by `IF W = "" ACCEPT ELSE REJECT END-IF` succeeds on STAGE at every requested level. HEAD refuses every level with `CBL-67: cannot compare Data item W with alphanumeric literal ""`.

   Initialization actually produces a native empty bytestring: [transform_perf.ml:88](/Users/angerman/Projects/zw3rk/cabol-totprec/src/cps/transform_perf.ml:88). The new fact does not describe the lowered term.

3. **MAP/SELECT facts survive writes and shadowing, causing false refusals.** [transform_expr.ml:6478](/Users/angerman/Projects/zw3rk/cabol-totprec/src/cps/transform_expr.ml:6478), [transform_expr.ml:6486](/Users/angerman/Projects/zw3rk/cabol-totprec/src/cps/transform_expr.ml:6486).

   Three independently reproduced inputs:

   - ByteString MAP binder `K`: `MOVE 1 TO K`, then `IF K = 1`.
   - ByteString MAP binder `K`, shadowed by `SEARCH T VARYING K`, then `IF K = 1`.
   - `SELECT SLX ASSIGN TO KEY-HASH "4142"`: `MOVE 1 TO SLX`, then `IF SLX = 1`.

   With ACCEPT in both branches, STAGE compiles and evaluates all three successfully at O0/O1/O3/default. HEAD refuses all three with CBL-67. The SEARCH use-site hook incorrectly reports `K: Bytes` although lowering binds an integer index.

All findings came from:

```sh
direnv exec "$WT" env TMPDIR="$P" python3 "$P/probes.py"
```

Here `WT` is the supplied checkout and `P` the supplied r3 scratch directory. Full inputs and command construction are in [probes.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/totprec-probes/r3/probes.py); exact diagnostics and evaluation outputs are in [probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/totprec-probes/r3/probes.json).

The requested suites passed, including nonbool totality, differential default/1,000 seeds, binder/select, homonyms, unknown-is-main, matrix **3,244 with zero skips**, table **70 with zero skips**, lane 38, CBL-77, linkage OCCURS, LSP parity, and register numbers. The scratch rule-(b′) mutation was caught by the existing one-branch non-totality assertion.

The 68 hand-built UPLC probes preserved the requested guards, including recursive `TLocated` wrappers. Only the deliberately ill-typed witnesses flipped. All 16 Bool builtins returned Bool in fixed pluc with their required saturation; out-of-domain bit testing remained non-total.

No assertion weakening found: refusal cells legitimately disable byte checks; bare-message pins remain exact. The five formerly blocked homonyms now refuse CBL-77 at every requested level.

The 22-program tracked sample reproduced STAGE bytes with the switch; enabled differences were limited to the two reported string/unstring files. Fresh string/unstring measurement confirmed CPU **20,732,618 → 18,032,590**. Recorded judge totals reproduce **301500.70 → 297275.35**, with other languages equal.

**NONBLOCKING:** the frontend-guarantee claim in [totality.mli:25](/Users/angerman/Projects/zw3rk/cabol-totprec/src/uplc/totality.mli:25) and DATA wording in USAGE/register need correction alongside the fixes.

Both protected-file checks, `git diff -- src`, and final `git status --short` were empty.