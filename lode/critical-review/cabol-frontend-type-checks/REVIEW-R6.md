**ACCEPT — the R5 blocker is fixed. No blocking findings.**

At [transform.ml:2230](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform.ml:2230), `bind_src` now completes before CBL-68. For `alias-purpose-A`, both optimization levels give:

| Compiler | Diagnostic |
|---|---|
| R9 | `13:19: error: [CBL-68]` |
| L37F | `13:11: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING.` |
| HEAD | `13:12: CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING.` |

Alias chains and group-REDEFINES leaves also match L37F, allowing D4’s column adjustment. The search covered 437 programs, including nested IF/EVALUATE/PERFORM/SEARCH bodies.

**NONBLOCKING — Q1 guarantees lowering-local precedence, not every later compiler error**, at [transform.ml:2289](/Users/angerman/Projects/zw3rk/cabol-fecheck/src/cps/transform.ml:2289). This input remains a concrete difference:

```cobol
01 N PIC X(3) OCCURS 2 TIMES VALUE "ABC".
01 G.
05 IDX PIC 9 VALUE 1.
...
MOVE "A" TO N(NOPE OF G).
```

For `EXE compile INPUT -O 1 -o OUT`, HEAD and R9 report CBL-68; L37F reports:

```text
error: [BE-CPS-WF] Free variable in CPS (compiler bug): NOPE
```

L37F discovers that error **after optimization**. The MOVE term itself lowers. Qualified destinations also retain the explicitly permitted CBL-68-before-UnsupportedPattern order. [Full inputs, exact commands and outputs](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fecheck-probes/r6/finding-evidence.json).

Q1 does not reorder statements. An earlier ordinary width mismatch still reports CBL-68 before a later alias-purpose error that L37F reaches. Reversing those statements makes HEAD report the first MOVE’s purpose error.

Verification completed:

- Explicit HEAD build: `DUNE_CACHE=disabled timeout 1500 dune build -j 1 src/cabol.exe` passed.
- All requested suites: **3,721 tests, zero failures or skips**, with the requested baselines. `make test-register-numbers`: **34 passed**.
- R10: **11/11 passed**; exactly three cells fail against R9.
- Scratch mutation deferred `bind_src` until after CBL-68: **three failures**. Restored byte-for-byte, rebuilt, **11/11 passed**.
- **51 tracked files plus eight exact-width controls**, at default and `-O 1`: zero return-code or UPLC-byte differences against R9/L37F; all 14 meaningful text differences were D4 shifts. Array controls evaluate to `XYZ`; alpha-REDEFINES controls retain the same existing integer-type runtime fault on all three compilers.
- Both protected-path diffs, `git diff -- src`, and repository status are empty.