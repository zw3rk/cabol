# APPROVE

No blocking implementation findings remain. The API follow-up restores the rejected `Smoke` export with the exact base behavior. No PasCard implementation follow-up is required.

The controller must apply the two authorized protected test updates before the final green gate.

## Key evidence

- `Cabol_pascard.Smoke.public_v2_same_name_non_candidate : string -> bool` is restored at [smoke.ml:975](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/smoke.ml:975). Its implementation matches base behavior.
- The installed client pins the exact signature and true/false behavior at [ox_e10_parse_api_client.ml:127](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/examples/pascard/ox_e10_parse_api_client.ml:127).
- Bounds remain signed, arbitrary-precision `Z.t` values at [parser.mly:2104](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/parser.mly:2104) and [parser.mly:2140](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/parser.mly:2140). No subrange path uses `Z.to_int`.
- Duplicate, reversed, unknown-type, and invalid-use errors are owned by Typing at [subrange_typing.ml:115](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/subrange_typing.ml:115).
- Lowering selects the params-named record through the complete declaration table at [lower.ml:1098](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/lower.ml:1098).
- The integer is decoded before the inclusive guard at [script_record.ml:285](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/script_record.ml:285). Declared constructor arity is guarded at [script_record.ml:331](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/pascard/script_record.ml:331).
- The backend emits exact `lower <= value` and `value <= upper` comparisons with `Z.t` constants at [residual_sc_fragment.ml:2844](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/src/backend/residual_sc_fragment.ml:2844).
- The 42 focused tests cover retained-artifact boundaries, malformed shapes, precise maps and diagnostics, fingerprint changes, renames, and route-neutral source changes.

## Protected rows

- **Duplicate type row: approve.** The old parser-rejection expectation at [test_pascard.ml:7593](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/test/pascard/test_pascard.ml:7593) is obsolete. Syntax parsing succeeds. The exact protected fixture produces:

  ```json
  {"code":"PASC-E2502","span":{"line_start":4,"column_start":6,"line_end":4,"column_end":12}}
  ```

  Static inspection confirms `origin = Typing`. Change the row to require parse success followed by that exact check diagnostic.

- **Recovery map row: approve `40357 → 40202`.** Exact base and exact HEAD both report `expected: 40357 but got: 40202`. The test file is byte-identical at base and HEAD (`66696e353f17f7a02a6bab4ac7d2fecf13d21ba3`). Before reaching the map assertion, it confirms fingerprint `a1eeaf891eba4b7f5a488bfae46c07a9`, residual mode, structural checks, `pretty_chars = 221841`, and `compact_chars = 100935`; see [test_recovery_vault_v2.ml:295](/Users/angerman/Projects/zw3rk/cabol-pascard-ox-e10/test/pascard/test_recovery_vault_v2.ml:295).

## Identity and process

- Base: `5d81bad8727ed575da4d19fb7fc33e28eef07ab8`, tree `2db97b6b90e16af5ca2c2ffbcac2e5669f35557c`
- RED: `80ab4580a6c0194d07b72f160feeed1bc0ba2ae5`, tree `7ecb4f099bddd6887a7f82dbcc182a9694f2130c`
- GREEN: `9513da02a5b522f4647e04067b68bc59b2851a56`, tree `3b24b6559cd32b4266dc7f6fadf0cebbeffa7e56`
- HEAD: `0dcee6f0808c3283d16ae8ffdedb1175959d8f86`, tree `4dcbc44c7c9d1cae714449b212f2d9595f6cd3f3`
- Merge base is the exact requested base. Worktree is clean.
- ACL passes: every changed path is under `src/pascard`, `test/pascard`, or `examples/pascard`.
- `git diff --check` passes.
- All three commits have no attribution trailers.
- TDD order passes. `80ab4580…` changes only tests/examples and independently fails with `Unbound constructor "Ast.Subrange"` before `9513da02…`.

## Gate results

- Focused: `timeout 1200 nix develop -c dune build @test/pascard/ox-e10-subranges --force` — **42/42 pass**.
- Installed boundary after `dune build @install` — **1/1 pass**, including restored `Smoke` signature and runtime behavior.
- HEAD family portfolio — **27/27 pass**.
- Base family portfolio — **27/27 pass**.
- Full HEAD worktree gate — only the two protected rows fail; all other executed suites pass.
- Exact-base recovery test independently produces the same `40202` map length.
- Clean clones expose an existing install-staging ordering weakness in `make test-pascard`. Explicit `dune build @install` makes the new installed client pass. This does not change the API or OX-E10 verdict, but the controller should stage `@install` before the installed/full gate.
