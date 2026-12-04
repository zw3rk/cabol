# REVISE — reviewer: gpt-6.1-sol — HEAD 1e6011501

Five BLOCKING findings. The conservative rule is not yet structural: the collector misses Data writes, and its safety cap is reachable. Reviewed exact HEAD against MAIN `859baa83d`; built HEAD from `git archive` in scratch. All runtime findings below reproduce with redeemers `I 0` and `I 1`, at both `-O 1` and default, using only `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.

1. **BLOCKING — COMPUTE writes are ignored.** `src/cps/transform.ml:8329` visits only size-error handlers. Actual lowering at lines 2699–2749 passes through a single non-LINKAGE operand and copies it to additional destinations. With `01 WS-X PIC S9(18) USAGE DATA VALUE 7`:

   ```cobol
   COMPUTE WS-X = FUNCTION I-DATA(7).
   IF FUNCTION EQUALS-DATA(WS-X, 7)
       ACCEPT ELSE REJECT END-IF.
   ```

   `compute-function.cabol`: MAIN exits **0**, `(program 1.1.0 (con unit ()))`; HEAD exits **6**, `Type mismatch: Expected integer constant`. HEAD removes WS-X's mark and adds `iData` around its existing Data value. `compute-multi.cabol` reproduces through an additional COMPUTE target. `compute-thru.cabol` reproduces inside the middle paragraph of PERFORM THRU; `compute-cycle.cabol` propagates the missed seed through a MOVE cycle. Collect the actual primary and additional target writes.

2. **BLOCKING — SET from a bare LINKAGE leaf is missed.** `src/cps/transform.ml:8145`, used at lines 8170 and 8292, excludes LINKAGE leaves from `src_holds_data`. SET copies the raw operand without MOVE's unwrap. With the same WS-X declaration and `REDEEMER PIC S9(18) USAGE COMP-5` in LINKAGE:

   ```cobol
   SET WS-X TO REDEEMER.
   IF FUNCTION EQUALS-DATA(WS-X, REDEEMER)
       ACCEPT ELSE REJECT END-IF.
   ```

   `set-linkage.cabol`: MAIN exits **0**, unit; HEAD exits **6**, `Type mismatch: Expected integer constant`. A bare `POLICY-SYMBOL USAGE DATA` source also reproduces (`set-linkage-raw.cabol`). Account for LINKAGE operand representation independently of WS initialization.

3. **BLOCKING — polymorphic CALL results are omitted.** `src/cps/transform.ml:8193–8214` equates Data-returning CALLs with builders that explicitly mark their result. `choose-unit` and `choose-data` can return raw Data without marking it. With `01 WS-X PIC 9 USAGE DATA`:

   ```cobol
   CALL "choose-unit" USING FUNCTION I-DATA(7) RETURNING WS-X.
   IF FUNCTION EQUALS-DATA(WS-X, 7)
       ACCEPT ELSE REJECT END-IF.
   ```

   `call-choose-unit.cabol`: MAIN exits **0**, unit; HEAD exits **6**, `Type mismatch: Expected integer constant`. `call-choose-data.cabol`, supplying MINTING-INFO and six `FUNCTION I-DATA(7)` branches, has the same outputs. Collect possible result representations, not just existing mark calls.

4. **BLOCKING — PERFORM VARYING's initial write is omitted.** `src/cps/transform.ml:8355` walks only the body. With `01 WS-X PIC 9 USAGE DATA`:

   ```cobol
   PERFORM VARYING WS-X FROM FUNCTION I-DATA(7)
       BY 1 UNTIL 1 IS EQUAL TO 1
       CONTINUE
   END-PERFORM.
   IF FUNCTION EQUALS-DATA(WS-X, 7)
       ACCEPT ELSE REJECT END-IF.
   ```

   `varying-from-data.cabol`: MAIN exits **0**, unit; HEAD exits **6**, `Type mismatch: Expected integer constant`. The zero-iteration path retains the Data initial value. Include the initial counter write in the analysis.

5. **BLOCKING — the “unreachable” safety cap rejects accepted programs.** `src/cps/transform.ml:8371–8407` counts declarations, but the walk also records implicit assignment targets. `chain-500-implicit.cabol` declares no WS items, performs SET-X0 through SET-X500 in ascending order, and defines those paragraphs in descending order. SET-X0 MOVEs `FUNCTION I-DATA(7)` to WS-X0; each successor MOVEs its predecessor; entry returns WS-X500.

   MAIN compiles and exits **0**, `(program 1.1.0 (con data (I 7)))`. HEAD compilation exits **1** at both levels:

   ```text
   CPS transformation error: …/chain-500-implicit.cabol:33:12: internal error: lane 59 r3 Data-write analysis did not converge after 480 passes over 38 names
   ```

   The accepted implicit bindings are absent from `name_count`. Count the actual finite write-name universe or iterate without this undersized cap. Declared 120-link chains pass in both definition orders; a MOVE-seeded A→B→A cycle also passes. These passing cases do not establish the cap claim.

Reproduction commands, complete sources, ledger-shaped arguments, UPLC and compile/evaluation logs are under:

```sh
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/corpback-probes/r2g
python3 "$P/review_probe.py" r1
python3 "$P/review_probe.py"
python3 "$P/extra_probe.py"
python3 "$P/implicit_chain_probe.py"
python3 "$P/replay_saved.py"
```

The scripts invoke `MAIN compile SOURCE -o OUTPUT [-O 1]`, the independently built HEAD identically, then fixed `pluc --timeout 20 OUTPUT --arg CONTEXT`. `probe.py` contains exact absolute executable paths. Saved JSON files record exit codes and first output lines; adjacent logs retain full outputs.

**NONBLOCKING — round-1 regressions are repaired.** All 12 previous probes were rerun with both redeemers and both levels: 96 evaluations, all matching MAIN. All 24 MAIN/HEAD UPLC pairs are byte-identical, including chain-40 in both orders, conditional/native overwrites, nested groups, table overwrite, performed uses and CALL joins. Restored `bind_src` and `transform_data_division` are byte-identical to MAIN.

**NONBLOCKING — remaining write-form survey.** Tested MOVE from FUNCTION, CURRENT-POLICY-ID, bare/qualified LINKAGE, a LINKAGE group, a qualified WS member and table elements; SET from FUNCTION, CURRENT-POLICY-ID, table and LINKAGE operands; static/dynamic CALL RETURNING; EVALUATE MATCHING; PERFORM MAP with a value consumed inside its body; MOVE CORRESPONDING; REDEFINES; STRING/UNSTRING; native COMPUTE; condition SET; nested paragraph PERFORM and PERFORM THRU. Besides the findings above, observed outcomes match MAIN or fix MAIN's native-value Data fault. INITIALIZE, ACCEPT FROM, USING BY REFERENCE, procedure sections and RENAMES are refused by both compilers; qualified MOVE destinations remain identically unsupported. Those refusals establish no runtime capability. Dynamic CALL at O1 hits the same fixed-evaluator parse error (`Unknown builtin function: testBitByteString`) on both compilers; default accepts. No broader dynamic-CALL runtime claim is made.

**NONBLOCKING — tests and protected paths.** Scratch build through `T/bin/heavy.sh codex-r2g-build timeout 300 dune build --root "$P/head-src" -j 1 src/cabol.exe test/reg_ws_databind_flows.exe test/reg_ws_databind_lift.exe`, with `TMPDIR="$P" DUNE_CACHE=disabled`, exited 0. Sequential test binaries with both compiler paths and fixed pluc passed **26/26 flows, 3/3 lift**. `git diff 859baa83d..1e6011501 -- test/` only adds two test files and 33 dune lines; no existing assertion is weakened. Since round 1, test changes are comments only. `git diff --check 859baa83d..1e6011501` passes. Parser, validation, backend, UPLC, kernel, Midnight, proof sources, scripts and Nix files are unchanged; executable changes are confined to the three reported CPS files and CU-085's corpus example. The worktree remains clean and was not written by this review. No review processes remain running. Broad release gates were not rerun.
