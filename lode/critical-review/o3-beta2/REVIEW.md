**REVISE.**

- **BLOCKING — beta2 changes rejection into acceptance.** [optimize.ml:5475](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/optimize.ml:5475) exposes unsound totality assumptions at lines 260 and 263. After pv11list replaces `headList w` with `h`, `is_total` treats `f h` as total even when `f n = 1 / n`. Beta2 moves that eager call into an unselected Case branch.

  Concrete input: [division witness](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/beta2-probes/r1/review_partial_late_unit.raw.uplc). Raw, enabled, and disabled terms all pass structural validation.

  With `R` = worktree, `P` = requested `r1` directory, and `PLUC` = specified fixed evaluator:

  ```sh
  direnv exec "$R" env TMPDIR="$P" "$P/probe.exe" cases "$P"
  direnv exec "$R" env TMPDIR="$P" "$PLUC" "$P/review_partial_late_unit.off.uplc"
  direnv exec "$R" env TMPDIR="$P" "$PLUC" "$P/review_partial_late_unit.on.uplc"
  ```

  Reference evaluator: disabled `Failure("divideInteger: divide by zero")`; enabled `Success(unit)`. Pluc: disabled exit **6**, `Evaluation error: Division by zero`; enabled exit **0**, `(con unit ())`.

  A separate Force witness flips from `Cannot force constant value` to `Success(9)`. A trace witness loses its eager `TRACE: ARG`. [Evaluator evidence](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/beta2-probes/r1/review-discriminating-pluc.json). Application/Force totality must account for the evaluated head before authorizing these moves.

- **NONBLOCKING — corpus O3 remains non-idempotent.** At [optimize.ml:5550](/Users/angerman/Projects/zw3rk/cabol-o3-beta2/src/uplc/optimize.ml:5550), `fc01-cabol-ref` still changes on another O3 run. Command:

  ```sh
  direnv exec "$R" env TMPDIR="$P" "$P/review_public.exe" \
    "$R/examples/family/contracts/FC01-vesting/cabol/ref.cabol"
  ```

  Output: `PUBLIC_O3 ast_equal=false text_equal=false bytes=5799->5658`. Fixed-pluc flat sizes fall **416 → 407 bytes**. This uses the public backend’s actual AST. It is consistent with the documented restriction of idempotence to regression inputs.

Other requested checks:

- Keeper probes preserved values and flat bytes for multi-use aliases, nested claims, conflicting claims, and same-stem shadowing with distinct uniques. No keeper-specific capture defect found.
- CABOL mapped/unmapped text differs, but flat bytes match. No broken consumer found among the text comparisons inspected; apply-params passed **21/21**, and the LSP uses O1.
- Repository V3 decoder: **zero dead spans** on both locked fixtures. CABOL names **115 → 52**; AdaBasic **104 → 94**. Disabled counts exactly reproduce the old floors.
- Golden `always_accept.uplc`, example `aiken/vesting.uplc.map`, and Karda parity pin match HEAD enabled and base disabled. Protected O1 range files are untouched.
- Beta2 regressions passed **13/13**; CABOL and AdaBasic source accept/reject probes agreed in both evaluators.

Repository remains clean; no repository edits or rebuilds.