# Independent review round 2 — shrink differential / CPS soundness (lane 30)

Reviewer: gpt-6.1-sol (OpenAI, through the codex CLI), 2026-10-26. Reviewed git diff 16e7bf37b..5cc43ec8a. Verbatim final message below; probe artifacts under the controller scratchpad codex/eq/shrinkdiff-probes/r2/.

**REVISE — one new BLOCKING regression in rule 2D.**

**BLOCKING — lambda inlining can capture continuation names.** [src/cps/optimize.ml:1157](/Users/angerman/Projects/zw3rk/cabol-shrinkdiff/src/cps/optimize.ml:1157) checks term-variable capture only. Newly total lambda formations can therefore move under a continuation binder that captures their free continuation name.

This validator-valid CPS input fails at `ctx=1`:

```text
letcont h(r) = error("outer") in
let f = (builtin:lambda u /(1, ctx) -> h) in
letcont h(r) = halt(1) in
(f ())
```

Rule 2D moves the lambda below the second `h`, changing which continuation it calls.

Evidence: [capture_probe.ml](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/shrinkdiff-probes/r2/capture_probe.ml), linked against HEAD’s existing libraries and using `Compile.compile_from_cps`:

```text
$R/capture_probe.exe
valid=true
O3 off Failure("error term")
O3 on Success(1)
```

Fixed pluc confirms:

```text
$P "$R/capture-off.uplc" '(con integer 1)' → rc=6, error term
$P "$R/capture-on.uplc"  '(con integer 1)' → rc=0, integer 1
```

Here `R` is the requested `r2` directory and `P` the supplied fixed pluc; commands ran through `direnv exec` with `TMPDIR=$R`. The scratch-linked `16e7bf37b` optimizer rejects on both sides. Add continuation-capture protection to 2D, reusing the existing argument-capture analysis, and retain this regression.

Other requested checks:

- **TApp analysis:** 18 shape checks passed, including locations, curried/multiple arguments, nested redexes, computed heads, and fix calls. The two accepted total shapes match codegen under the documented typing assumption. The blocker concerns moving closures, rather than evaluating their formation.
- **Halt fix:** both original witnesses now reject with shrink off/on; fixed pluc returns rc=6 throughout. Additional non-tail halt-exception probes preserve `Success(7)`, rejection, and `Success(1)` respectively. Keeping `TError` truncation is sound under strict application.
- **Table:** `TSelect=true`, `TIf`’s disjunction, and `TLetCont`’s disjunction match the code. The `TLetCont` explanation needs qualification: its definition forms a lambda; the disjunction is conservative, not evidence that both bodies execute eagerly.
- **Regressions/mutations:** `36/36` pass at HEAD. At `16e7bf37b`, both O3 regressions and the halt shape pin fail. Independently reproduced default-run failures for **M3: 1 divergence, M4: 1, M5: 21**. HEAD gives `202/202` agreement by default and `1002/1002` with 1,000 seeds.
- **CU-229:** the attribution checks out. Stored TApp-reverted bytes equal baseline exactly. My instrumented optimizer reproduced the author’s fixed CPS dump: **56 newly enabled moves, all with zero free continuation names**, so these particular moves avoid the blocker. Sizes are **1,378,162 → 1,173,817 bytes**. Neither artifact matches tracked UPLC bytes, and no owning golden/map pin was found.

Repository unchanged; all probe artifacts are under `r2`.