# Review round 5 — family/linkage-readonly-20261024 at d6cd31f40

Reviewer: gpt-6.1-sol (independent, codex CLI), 2026-10-25. Prompt: controller scratch codex/eq/linkage-r5-prompt.txt. Verbatim final message below.

**REVISE — one BLOCKING finding.**

[transform_expr.ml:2798](/Users/angerman/Projects/zw3rk/cabol-linkage-ro/src/cps/transform_expr.ml:2798) emits one diagnostic per WORKING-STORAGE declaration, rather than per case-insensitive clashing name.

Concrete input: [duplicate_name.cabol](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/linkage-probes/r5/duplicate_name.cabol) declares `G1.N`, `G2.n`, and LINKAGE `N`. This is one clashing name, but produces two CBL-61 diagnostics. The control with LINKAGE renamed compiles successfully.

From the probe’s `r5` directory:

```sh
REPO=/Users/angerman/Projects/zw3rk/cabol-linkage-ro
direnv exec "$REPO" env TMPDIR="$PWD" \
  "$REPO/_build/default/src/cabol.exe" compile duplicate_name.cabol \
  -o "$PWD/repro.uplc"
```

Exit 1:

```text
duplicate_name.cabol:19:6: error: [CBL-61] N is declared in both WORKING-STORAGE (10:3) and LINKAGE (19:6); rename one (an unqualified N is ambiguous).
duplicate_name.cabol:19:6: error: [CBL-61] n is declared in both WORKING-STORAGE (12:3) and LINKAGE (19:6); rename one (an unqualified n is ambiguous).
```

`run`, `blueprint`, and `batch` repeat both lines. LSP emits both at `(18,6)`. Deduplicate using `same_ident`, preserving WORKING-STORAGE source order.

Other narrow checks passed: nested COPY/header/REPLACING locations; additional span-transfer probes; 28 compiles matching all 77 relevant artifacts, normalizing only the map output-path member. All 75 modified existing generated files belong to the seven programs; four additional baselines are new regression fixtures. The O1 range hash remains `75d5efcb29c7a76638bdb392d92731bbb40068604e52bb31d5c5a10177523a8a`. Midnight diff is empty. Repository unchanged.