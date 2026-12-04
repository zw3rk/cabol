# AdaBasic OX-B05 Review

**Verdict: REQUEST CHANGES**

This verdict applies only to candidate `ae73fd1be56c10e45c44ab1c4de298366bf75164`.

## Blocking finding

**HIGH — Located CPS transparency is not implemented.**

- [basic_ir.ml](/Users/angerman/Projects/zw3rk/cabol-adabasic-cps-spans-r1/src/adabasic/basic_ir.ml:1084): `replace_success_halt` has no `TLocated` case.
- [basic_ir.ml](/Users/angerman/Projects/zw3rk/cabol-adabasic-cps-spans-r1/src/adabasic/basic_ir.ml:1142): the caller strips all locations before invoking the walker.
- [dune](/Users/angerman/Projects/zw3rk/cabol-adabasic-cps-spans-r1/src/adabasic/dune:8): warning 8 is disabled for the entire library, hiding the non-exhaustive match.
- [test_ox_b05_cps_spans.ml](/Users/angerman/Projects/zw3rk/cabol-adabasic-cps-spans-r1/test/adabasic/test_ox_b05_cps_spans.ml:183): the claimed transparency test only verifies successful compilation and a disabled map after locations have been stripped. It does not prove that the walker preserves or traverses `TLocated`.

The preceding candidate commit contained the correct transparent case:

```ocaml
| Cps_ast.TLocated (loc, term) ->
    Cps_ast.TLocated (loc, replace_success_halt replacement term)
```

The reviewed head removes it and adds `strip_locations`. This violates work-order acceptance point 2.

Required repair: restore transparent `TLocated` traversal, stop stripping wrappers before the walker, remove the broad warning suppression, and make the test prove that the location wrapper survives continuation replacement.

## Fixed handoff packet

- **Base SHA:** `504370356ec33af49b12fdfc7c3de79270f61538`
- **Head SHA:** `ae73fd1be56c10e45c44ab1c4de298366bf75164`
- **ACL diff:** PASS. Fifteen changed files, all under `src/adabasic` or `test/adabasic`; 1,159 insertions and 25 deletions. No golden/map refresh. No attribution trailers.
- **Basic_cps_spans containment:** PASS. No named source unit, wrapped alias, CMI, installed artifact, or public import. The exact installed public import is rejected. The remaining helper is nested inside the private `Basic_signer_runtime` unit.
- **Public API and exact CMI:** PASS. With equivalent compiler flags, base and candidate `Basic_ir.cmi` compare byte-for-byte. SHA-256: `4f19ef25bb65b7b8f022b3e9817f0db6671b37c011940c1797350a87e449357f`. All 27 installed public `.mli` files and all 29 top-level public CMIs have identical inventories; installed interface contents also compare equal.
- **Occurrence ordering:** PASS. The focused test uses two occurrences of the same name and verifies distinct bind/use spans in deterministic FIFO order.
- **O0/O1/O2/O3 mappings:** PASS. All four modes produce the exact nonempty ordered source lines `[3; 4]`, with exact source/output qualification.
- **Explicit/derived merge:** PASS. Explicit spans win per name; derived spans fill only missing names.
- **Route inventory:** PASS. Raw `basic_ir` is unlocated; hand residual, generic `residual_sc_surface`, and smoke routes are disabled; narrowing, FC01, FC03, FC05, canonical signer, vesting, and signer-runtime-backed routes use real provenance. No synthetic provenance is published.
- **Focused gate:** PASS, 10/10.
- **Bounded full lane:** PASS under `timeout 1800 make test-adabasic`; all AdaBasic executables and three examples passed.
- **Examples:** PASS, 3/3.
- **Golden maps:** PASS under `DUNE_PROFILE=release`, 86/86. No refresh.
- **Example maps:** PASS under `DUNE_PROFILE=release`, 83 tracked UPLC/map pairs.
- **Byte stability:** PASS. Exact-base and candidate pretty UPLC hashes both equal `34441fa3a3372cb10887f7c88a3aa73180d1cf20d8f8343261b1b0280360ddc8`; compact hashes both equal `dc197a54135408836fec636d0a930d9e8c0cacc1f9849ccb149dcc7d4abef2c8`.
- **Installed-client gate:** PASS. Installed API suite 11/11; source-truth client 1/1; `dune build @install` succeeded.
- **Portfolio gate:** Both base and candidate passed 18/27 and failed the same nine cases: `0, 1, 2, 4, 7, 12, 17, 23, 25`. No candidate differential.
- **Baseline-failure comparison:** Default-profile workspace map gates fail at exact base on inherited `TLocated` exhaustiveness errors in BasicIr, Karda, and PasCard. Candidate still fails on Karda/PasCard and hides its BasicIr warning through `-warn-error -8`; that suppression does not satisfy the work order. Release-profile map gates pass at both revisions. One initial missing-Nix-store `pluc` failure was transient; bounded reruns passed.
- **`git diff --check`:** PASS.
- **Clean state:** PASS. Candidate and exact-base worktrees were clean after review. The reviewer changed no repository file.
- **Remaining blocker:** Implement genuine transparent `TLocated` traversal and a test that detects stripping or loss of the wrapper.
