**REVISE — one BLOCKING finding.** The three original R3 inputs are fixed, but N1 still has counterexamples. N2 and N3 passed the additional probes.

**BLOCKING — N1 still lets CBL-68 preempt destination-index checks**, at [transform.ml:2244](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform.ml:2244) and [transform_expr.ml:1365](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform_expr.ml:1365).

```cobol
01 N PIC X(3) OCCURS 2 TIMES VALUE "ABC".
01 IDX PIC 9 OCCURS 2 TIMES VALUE 1.
...
MOVE "A" TO N(FUNCTION LENGTH-BYTESTRING(
    FUNCTION SERIALISE-DATA(
        FUNCTION ADD-INTEGER(IDX, 1)))).
```

The pre-check skips the entire argument at a whole-value FUNCTION position. Actual lowering still checks the nested FUNCTION’s arguments.

Using `WT` for the reviewed worktree, `P` for the supplied R4 scratch directory, and each supplied compiler as `EXE`:

```sh
direnv exec "$WT" env TMPDIR="$P" "$EXE" compile \
  "$P/n1-function-cont.cabol" -O 1 -o "$P/repro.uplc"
```

Both `-O 1` and default produce:

```text
L37F: 15:40: [CBL-62] IDX is a table field ... use IDX(n)
R7:   13:19: [CBL-68] literal is 1 bytes but N is PIC X(3)...
HEAD: 13:19: [CBL-68] literal is 1 bytes but N is PIC X(3)...
```

Changing only `"A"` to `"ABC"` makes HEAD report **CBL-62 at 15:41**, confirming that its lowering still performs the masked check.

Two further N1 examples also remain:

- `N(IDX(0))`: L37F reports `Array index 0 is not 1-based`; HEAD reports CBL-68.
- Under SPENDING, `N(CURRENT-POLICY-ID)`: L37F reports the MINTING-purpose requirement; HEAD reports CBL-68.

Evidence and complete commands: [FUNCTION reproducer results](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r4/n1-function-cont.json), [exact-width controls](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r4/n1-exact-controls.json), [additional probes](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r4/extensions.json).

Verification completed:

- **N2:** original four duplicate-alias cases now match L37F, including evaluator outcomes. Additional nested, dynamic, parent-OCCURS and held-alias probes found no violation of the binding decision. `OCCURS DEPENDING ON` remains parser-rejected. The new fields’ only semantic reader is the CBL-68 gate.
- **N3:** hook/check agreement holds in tested conditions and homonym cases. No lane-37 outcome or UPLC-byte change appeared in the STRING/UNSTRING/LENGTH probes; `reg_CBL37_unknown_is_main` passed **263/263**.
- **Requested suites:** **3,702 tests, zero failures or skips**, with L37F and R13 configured as requested. `make test-register-numbers`: **34 passed**.
- **R8:** 21 cells pass, including through `dune exec` without an ambient hook variable. Against R7: exactly **12 failures**.
- **Mutation:** discarding an own alias’s `OCCURS DYNAMIC` flag was caught by the new dynamic-alias probe. Mutation occurred only in a scratch archive; copied source restored exactly.
- **Survey:** 51 tracked files × two optimization levels; **zero return-code or UPLC-byte differences** against L37F. All 14 meaningful diagnostic differences are precisely D4’s `+1` column.
- Midnight diff, examples diff, `git diff -- src`, and repository status are empty.

No new NONBLOCKING findings. The previously deferred REDEFINES runtime fault remains unchanged.