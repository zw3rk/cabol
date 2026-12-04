**REVISE — one new BLOCKING finding.**

**BLOCKING — helper insertion changes a de Bruijn reference.**  
[optimize.ml:5507](/Users/angerman/Projects/zw3rk/cabol-fieldwalk/src/uplc/optimize.ml:5507) inserts a lambda inside the prelude without shifting indexed references elsewhere in the core. The candidate-only guard at line 5219 does not protect those references.

Concrete input, with zero-based `DB` indices:

```text
let p = force headList in
let x = 10 in
let y = 20 in
H(x) + H(y) + DB(2)([7])

H(z) = (z+1)*(z-2) + (z+3)*(z-4)
```

Use names `p#100`, `x#10`, `y#20`. Initially `DB(2)` refers to `p`. Factoring `H(x)` and `H(y)` inserts `factor` between `p` and `x`; `DB(2)` now refers to that integer helper, which receives `[7]`.

The [reproducer](</private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/fieldwalk-probes/r2/db_probe.ml>) passes the repository validator before and after optimization.

| Execution | Reference evaluator | Fixed pluc |
|---|---|---|
| Raw / actual base / head factorfree | `Success(919)` | exit 0, integer `919` |
| Head factored | `Failure("addInteger: non-integer args")` | exit 6, `Expected integer constant` |

With `R` the worktree and `P` the designated r2 directory:

```sh
TMPDIR="$P" direnv exec "$R" "$P/db_head.exe"
TMPDIR="$P" direnv exec "$R" "$P/db_base.exe"
direnv exec "$R" /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc \
  "$P/db_head/db-prelude-on.uplc"
```

Pluc receives faithful index-to-name rendering. This is a valid mixed named/indexed AST witness; I found no source-language witness. Refuse unsafe insertion or shift indices correctly.

Other requested checks passed:

- **B1:** every term constructor is mapped. Constructor separation and the comparator are sound; 20,736 pair checks and 100,000 transitivity triples passed. Original B1 returns `1998056`. New same-text, distinct-slot, and bound/free scope probes agree.
- **B2:** protected files equal base exactly: **13,191 / 11,594 bytes**. The skip selects exactly one fixture; 42 others remain included.
- **n1:** five fresh off-corpus language compilations match base byte-for-byte.
- Round-1 focused probes, **85 regressions**, and **200 differential seeds** pass.

**NONBLOCKING:** cost reporting is honest as a corpus claim. Recorded fee arithmetic reproduces **−4.27% / −0.32% / −0.47%**, zero rises. The documented 100-iteration probe still raises fee **0.38553%** while preserving its value.

Repository unchanged; no repository rebuilds or Lean runs.