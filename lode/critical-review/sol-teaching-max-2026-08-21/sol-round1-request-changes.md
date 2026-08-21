## 1. Verdict

**Request changes.** Three remaining HIGH findings. No additional MEDIUM or LOW findings.

## 2. Remaining findings

| Severity | File:line | Why | Concrete fix |
|---|---|---|---|
| HIGH | [src/karda/fc05_live.ml:495](/Users/angerman/Projects/zw3rk/cabol/src/karda/fc05_live.ml:495), [src/karda/fc05_live.ml:509](/Users/angerman/Projects/zw3rk/cabol/src/karda/fc05_live.ml:509) | `signer_maximum` is retained in the typed plan, but both live branches call the fully unbounded `signer_present_in_context`. Thus, with `MAX 8`, eight non-matching signers followed by the matching signer are accepted. First-match allows a matching head to ignore its tail, but it must not find a match after the declared scan bound. The “9th matching signer” test at [test/karda/test_fc05_live.ml:824](/Users/angerman/Projects/zw3rk/cabol/test/karda/test_fc05_live.ml:824) actually puts the match first. | Add optional remaining-counter support to the first-match fragment. Check the counter only before inspecting a non-null head. Stop immediately on a match. Pass `signer_maximum` from FC05. Test `8 × stranger; beneficiary` with `MAX 8` and `MAX 9`, plus matching-head/malformed-tail. |
| HIGH | [src/adabasic/basic_signer_residual.ml:237](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_signer_residual.ml:237) | The `IF NOT membership THEN REJECT` rewrite ignores `else_body`. An explicit `ELSE REJECT` becomes `REQUIRE membership`, so a matching signer can make an originally always-rejecting validator accept. | Apply this rewrite only when `else_body = []`. Otherwise retain and lower the complete `Core.If`. Add an explicit-ELSE regression test that compares checked evaluation with residual evaluation. |
| HIGH | [src/pascard/parse.ml:156](/Users/angerman/Projects/zw3rk/cabol/src/pascard/parse.ml:156), [src/pascard/parse.ml:161](/Users/angerman/Projects/zw3rk/cabol/src/pascard/parse.ml:161) | `List.remove_assoc` removes only the newest association. After two Cardano bindings of `ok`, a later `let ok := false` exposes the older Cardano binding. The rewrite can therefore emit an unrelated signer requirement instead of honoring the final lexical binding. | Remove all older associations whenever binding or shadowing a name, for example with `List.filter (fun (name, _) -> name <> x) env`. Add a test with two `SignedBy` bindings followed by `ok := false`. |

## 3. Regressions from the diffs

The AdaBasic change can erase an explicit `ELSE` branch. The Karda change disconnects explicit signer maxima from the generated FC05 membership walk. The PasCard shadowing fix handles one prior binding but not repeated rebinding.

The minting changes correctly remove implicit 8s, and the CardaLog label-only change has no behavioral regression.

Verification succeeded:

```text
make test-backend test-pascard test-adabasic test-karda test-cardalog
exit 0
```

`git diff --check a427e595^..HEAD` also passed. I did not edit the tree.

## 4. Unbounded Karda coherence

The no-bound Karda path is coherent. Unbounded projections become `Shaped_array` values with `Unbounded` shape metadata. `credential'`, equality, and `where` preserve that shape, including Unbounded/Unbounded matching. FC01 and FC03 pass `None` to their residual fragments, so their walks stop at null without a remaining-counter. FC05 output counting does the same and still inspects the complete output list. The exception is explicit bounded FC05 signer membership: its typed dynamic bound is currently recorded but not enforced by the generated first-match walk.
