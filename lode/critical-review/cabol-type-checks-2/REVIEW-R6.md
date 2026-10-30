**ACCEPT — no blocking correctness findings.** R5’s nine counterexamples now compile identically to BASE and return bytes `#00`; L38R7 reproduces the refusals. R1–R4 reproductions remain fixed under the binding decisions.

**NONBLOCKING: incorrect runtime claim in [reg_CBL38_r7_read_site.ml:20](/Users/angerman/Projects/zw3rk/cabol-typecheck2/test/reg_CBL38_r7_read_site.ml:20).** The comment says a preceding write still yields policy bytes. Under MINTING:

```cobol
MOVE 1 TO CURRENT-POLICY-ID.
COMPUTE WS-M = CURRENT-POLICY-ID.
GOBACK RETURNING WS-M.
```

With `R` the worktree and `P` the supplied r6 scratch directory:

```sh
direnv exec "$R" python3 "$P/comment_probe.py"
```

At `-O 0`, `-O 1`, and default, BASE and HEAD compile with identical UPLC, but fixed pluc exits **6**:

```text
Type mismatch: Expected data constant
```

Correct the comment’s “write before the read” claim. The implementation correctly preserves this BASE fault.

Validation:

- Explicit HEAD build passed; MD5 matches HEADL. `run_suites.py`: **3,917 passed, zero failures/skips**; register checks: **34 passed**.
- P1–P6: **18 exact message/span assertions**; near misses: **42 identical UPLC/pluc comparisons**.
- **525 flow cases**, **138 write/value cases**, **144 precedence checks**, **48 arithmetic-context checks**, **21 source-order assertions**, and **four additional LSP ranges** found no further defect.
- The classifier/write-flag and read-site audits found no remaining write-enabled refusal or hook/check disagreement.
- Source-order mutation caused **two expected failures**; exact restoration passed all ten cells. Frozen L38R7 failed exactly five revised r7 cells.
- **120 tracked files × two settings: zero differences.** Requested Midnight/examples diffs are empty.

Repository unchanged; `git status --short` and `git diff -- src` are empty.