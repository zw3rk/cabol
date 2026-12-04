# REVISE — reviewer: gpt-6.1-sol — HEAD 105ba7b02

Two BLOCKING compiler regressions. Reviewed `git diff 859baa83d..105ba7b02`; built the exact HEAD archive in scratch. All results below use the real CLI and the prescribed fixed pluc, at both `-O 1` and default.

1. **BLOCKING — an earlier or conditional Data write poisons native uses.** [src/cps/transform.ml:8255](/Users/angerman/Projects/zw3rk/cabol-corpus-fidelity/src/cps/transform.ml:8255), with unconditional branch traversal at line 8262.

   The global, monotone mark means “ever assigned Data,” not “this binding holds Data.” Native writes never clear it. For `WS-X PIC S9(18) USAGE COMP-5 VALUE 7`, this accepted program must accept:

   ```cobol
   MOVE FUNCTION I-DATA(9) TO WS-X.
   MOVE 7 TO WS-X.
   IF FUNCTION EQUALS-DATA(WS-X, 7)
       ACCEPT
   ELSE
       REJECT BECAUSE "WRONG-VALUE"
   END-IF.
   ```

   On the ledger-shaped Minting context in `context0.arg` (redeemer `I 0`), `overwrite-native.cabol` produces:

   | Compiler | Both levels: exit and first output line |
   | --- | --- |
   | MAIN | 0; `(program 1.1.0 (con unit ()))` |
   | HEAD | 6; `Type mismatch: Expected data constant` |

   HEAD emits `equalsData` with native `(con integer 7)`. This case observes only a native value after the overwrite; it needs no mixed representation at the use. The “unsupported” comment at lines 8084–8091 does not justify this regression.

   Also reproduced with `if-join.cabol`, `evaluate-join.cabol`, `loop-zero-iterations.cabol`, and `exit-perform.cabol`: with redeemer `I 0`, MAIN accepts and HEAD has the same Data-type fault. With `I 1`, HEAD accepts while MAIN double-wraps and faults with `Expected integer constant`: the fault moves between valid inputs. Nested WS groups and a table-element MOVE overwriting the Data value reproduce the native-path regression too (`extra-results.json`). Track representation per binding/control-flow edge, or normalize writes consistently.

2. **BLOCKING — the 32-pass limit is not a fixed point; paragraph order changes behavior.** [src/cps/transform.ml:8333](/Users/angerman/Projects/zw3rk/cabol-corpus-fidelity/src/cps/transform.ml:8333), especially `loop 32` at line 8340.

   `chain-40.cabol` declares `WS-X0` through `WS-X40` as `USAGE DATA`. Entry performs `SET-X0` through `SET-X40` in that order. `SET-X0` assigns `FUNCTION I-DATA(7)`; each following paragraph MOVEs its predecessor into its destination. Paragraph definitions appear in reverse order. Finally, `FUNCTION EQUALS-DATA(WS-X40, 7)` must succeed. Every observed chain value is Data; no mixed live representation is required.

   | Compiler / paragraph definitions | Both levels: exit and first output line |
   | --- | --- |
   | MAIN / reverse | 0; `(program 1.1.0 (con unit ()))` |
   | HEAD / reverse | 6; `Type mismatch: Expected integer constant` |
   | HEAD / forward | 0; `(program 1.1.0 (con unit ()))` |

   The reverse-order walk propagates only one chain edge per pass. Seeding stops before marking the tail; later lowering does not close the remaining chain. HEAD emits nested `iData` around the Data value. `chain-40-forward.cabol` changes only paragraph-definition order and accepts. Iterate to actual convergence over the finite name set.

Reproduce both findings and their exact CLI/evaluator outputs:

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/corpback-probes/r1g
python3 "$P/probe.py"
python3 "$P/extended_probe.py"
```

Complete programs, arguments, compiled artifacts, compile/evaluation logs, and `probe-results.json` / `extended-results.json` are in that directory. Every probe compilation succeeded.

**Corpus checks — NONBLOCKING.** `corpus_check.py` reused the documented V3 context builders and independently compiled/evaluated HEAD and MAIN. Among the original 30 files, 59 completed level comparisons give 55 byte-identical results and four differences: CU-129 and CU-131 at both levels. CU-229 default is inconclusive: MAIN exceeded the 120-second compilation bound; HEAD default was not run. Eight additional tracked `.cabol` files are byte-identical at both levels. Thus the observed corpus changes support the report, but do not establish general representation soundness.

CU-129’s 15 cells per level reproduce: MAIN has 13 Data-type faults and two term rejections; HEAD has five accepts, eight term rejections, and two disclosed non-finite-bound decode faults. Ordinary mint/burn accepts and signer/deadline/asset rejects match the recorded expectations. The disclosed NegInf-upper mint corner remains a fail-closed source deviation. CU-131’s six cells per level all reject through error terms on both compilers; its deployment placeholder still prevents acceptance. Captures: `corpus-results.json`, `corpus-value-results.json`, and saved `.arg` files.

**Tests and protected paths — NONBLOCKING.** Scratch build `DUNE_CACHE=disabled timeout 300 dune build -j 1 src/cabol.exe test/reg_ws_databind_flows.exe test/reg_ws_databind_lift.exe`, through `heavy.sh`, exited 0. Sequential execution with both compiler paths and fixed pluc passed flows 26/26 and lift 3/3. These tests miss the native-path and long-chain cases above. `git diff 859baa83d..105ba7b02 -- test/` only adds files/stanzas; no existing assertion was weakened. The requested protected-path diff is empty. `git diff --check 859baa83d..105ba7b02` passes.

The repository remains unchanged. No background processes from this review remain. Broader release gates and exhaustive REDEFINES behavior were not requalified.
