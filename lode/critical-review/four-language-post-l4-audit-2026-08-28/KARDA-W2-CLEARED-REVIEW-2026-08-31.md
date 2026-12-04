APPROVE

No remaining findings.

### Identity and history

- Base: `334beefb26adf0ecdd7dce84663ba39075993e06`
- RED: `9bb341f4e660b6d57649dfd204ed105a3128ee49`
- GREEN: `9a8e5a277078e11b7595264474775122d561c3e0`
- Final hygiene commit: `f2f755add61b7009b7443697614e025d53d06e2d`
- Final tree: `b9d483f959bf0a1b9e56a04b0dc928b50e46866e`
- Worktree: clean.
- Final commit is exactly one whitespace-only comment correction at [narrowing_impl.ml:899](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/narrowing_impl.ml:899).
- All commits use the configured Moritz Angermann identity. No attribution, sign-off, review, or generator trailers remain. The implementer did not self-sign.

TDD order is valid: RED is based directly on the frozen base and changes tests only; GREEN follows RED and changes implementation only.

### Independent final-hash gates

- Focused FL-W2:
  `timeout 600 nix develop -c dune exec test/karda/test_fl_w2_compile_located.exe -- -runner sequential`
  — **128/128 passed**
- Installed client:
  `timeout 600 nix develop -c dune exec test/karda/test_fl_w2_installed_client.exe -- -runner sequential`
  — **7/7 passed**
- `timeout 600 nix develop -c dune build @install`
  — **passed**
- `timeout 600 nix develop -c make test-family-portfolio`
  — **27/27 passed**
- `timeout 600 nix develop -c make test-karda`
  — bounded exit 2 with exactly the known **17 protected failures**:
  `test_karda` 9, `test_fc05_live` 3, `test_fc03_residual` 1, `test_output_mask_residual` 1, `test_audit_plan` 3.
- `git diff --check 334beefb26adf0ecdd7dce84663ba39075993e06..f2f755add61b7009b7443697614e025d53d06e2d`
  — **clean**

### Baseline comparison

The preserved base and candidate logs contain the identical sorted set of 17 protected failures. There is no 8→17 regression and no unexplained candidate-only failure. The final independent full-lane run reproduces the same 17 failures.

The preserved candidate log predates the final 128-test tree, but that does not affect its protected-failure comparison.

### Functional review

The focused gate and code inspection cover the complete work order:

- `compile_located` returns structured outcomes and contains controlled exception conversion at [surface.ml:2334](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/surface.ml:2334).
- It does not call `compile_auto` or parse legacy diagnostic messages.
- Parser, Typing, and Lowering ownership and half-open spans pass the focused vectors.
- Vector scanning, sidecar/end-of-scan behavior, duplicate acceptance, and conflict precedence are implemented around [surface.ml:393](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/surface.ml:393) and [surface.ml:797](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/surface.ml:797).
- Array-live uses the staged single semantic pass at [surface.ml:1628](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/surface.ml:1628).
- FC05 selector recognition preserves the literal source span at [family_policy_impl.ml:375](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/family_policy_impl.ml:375), with exact CLAIM/CANCEL enforcement at [surface.ml:1287](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/surface.ml:1287).
- Malformed ASSERT vectors return native Parser `KARD-E2410` spans at [surface.ml:699](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/src/karda/surface.ml:699).

The exact checked-in [FC00 source](/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2/examples/family/contracts/FC00-always-accept/karda/port.karda:15) plus literal `"\n@@@\n"` returns:

- `KARD-E2001`
- `Parser`
- `unexpected character`
- point `17:1-17:1`
- no artifact
- no exception escape

This matches corrected packet KD-05. The source has 15 lines and ends with LF; the suffix’s initial newline places `@` on line 17.

### API and ACL

- All public `.mli` blobs match base except `surface.mli`, whose change is documentation only.
- `compile_auto` and `compile_located` public types are unchanged.
- Installed-client checks confirm legacy `compile_auto` behavior and private-helper non-export.
- The base-to-final diff contains only `src/karda/**` and `test/karda/**`.
- No protected source-map, golden, controller, or other language-family files changed.

No implementation follow-up is required.
