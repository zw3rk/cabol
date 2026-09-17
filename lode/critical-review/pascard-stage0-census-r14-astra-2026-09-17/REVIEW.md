**REJECT — R14 fixes the five R13 controls, but does not establish exact Dune ownership or explicit ownership obligations.**

The unconditional `Cabol_` shortcut is removed. All thirteen retained R11/R12
controls pass, including the five ownership failures reported in R13. All
nineteen finite product outputs remain byte-for-byte identical to the frozen
R13 product set. Those corrections are accepted as evidence. The remaining
ownership derivation still invents module roots from dependency spelling, and
unowned calls still produce measured rows without an open dependency. Do not
advance this package to mutation gates, determinism or refreeze yet.

Reviewed on 2026-09-17. The authority is the locked five-language migration
goal, its Stage 0 work orders, the baseline-census requirements in
`lode/language-family/locked-surface-migration-2026-09-14/IMPLEMENTATION-WORK-ORDERS.md`,
and the Phase 8 design authority. The prior review is
`lode/critical-review/pascard-stage0-census-r13-astra-2026-09-17/REVIEW.md`.
Applicable global/project instructions were read; no applicable `CONTEXT.md`
was present along the candidate or report paths.

**Reviewed identity and limits**

| Item | Identity |
| --- | --- |
| Candidate worktree | `/tmp/pascard-baseline-r4-work`, branch `master` |
| R14 green commit | `67f7dcd7cdb256134d4a9555c612fd105a81c5b6` |
| R14 tree | `52473cd1b56281574f85a952657ae5a120584cfd` |
| R14 red commit | `745ed9593bfd551fc646a8bafc2ff15a024000ec` |
| R13 base | `29c20c0b6fb0d5034f7eab451adb7ef156852fc0` |
| Pinned CABOL source | `e6827f7ef3aca40b685f08f7de10c36af280540e` |
| Controller at review start | `9a76640bffe51f9ba7ac2bfb29528dbe23e4390a`, `integration/four-language-completion-20260908` |
| Frozen R13 artifact | `/tmp/pascard-r13-candidate-final.json` |
| Frozen R13 SHA-256 | `dccbcb2d6260e4ec36455872619e27cc35df6e00f14f24639e4d883815d8cc8a` |
| R14 `src/census.py` SHA-256 | `0ea53ebc3ee8e68dfc3db1b14bc087382c04b2ed8fcaf6fb80db3074c830243f` |
| Protected ledger SHA-256 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |

The complete R13-to-R14 diff changes only `src/census.py` and
`tests/test_r9_corrections.py`: one resolution condition and a stronger
negative test. No existing ownership assertion was weakened.
`git diff --check 29c20c0..67f7dcd` passes. The worktree remained clean at the
same commit and tree throughout review. The OCaml inspector, both product
evaluators and checker source have the unchanged hashes recorded in R13.

The controller confirmed that there is no separate R14 generated candidate
bundle. This review therefore binds the implementation commit/tree and the
frozen R13 product set. It does not certify a fresh full R14 census, receipt,
command freeze or checker result. No full checker, full generation, mutation
gate, determinism, refreeze, Dune build, corpus or integration gate ran.

**P1 — Dependency spelling still substitutes for library/module identity.**

At `src/census.py:336–338`, `_dune_module_root` splits a dependency name on
periods, underscores and hyphens, then joins the parts as a capitalized OCaml
root. At lines 368–370, `_dune_host_roots` accepts that invented root. It never
binds the dependency to its declared library `name`/`public_name`, wrapper or
exports. Line 352 skips library definitions outside the host directories.
R14's exact set membership at line 674 consequently checks a set whose
contents are not authenticated module identities.

An independent tiny pinned fixture contains these distinct library stanzas:

```lisp
; authlib/dune
(library (name cabol_pascard) (public_name cabol.pascard))
; nearimpl/dune
(library (name near_impl) (public_name cabol-pascard))
; near_library/dune
(test (name host) (libraries cabol-pascard))
```

The host calls `Cabol_pascard.Pascard.compile_source "x"`. Its dependency
names the second library, whose declared internal name is `near_impl`.
Nevertheless, R14 emits root `Cabol_pascard` and classifies the call as
`qualified-module-reference`. Changing punctuation has transferred ownership
to a different library. This is a source-derived ownership failure, not a
claim that the fixture was built with Dune.

A second host with `(libraries cabol.fake)` and no matching pinned library or
installed-library certificate manufactures root `Cabol_fake` and resolves
`Cabol_fake.Pascard.compile_source`. The dependency token alone is insufficient
evidence that this library or module exists. Missing external context must
remain unresolved.

The paired controls pass: an exact host dependency on `cabol.pascard` resolves
the real root; a host without that dependency does not; unowned aliases remain
unresolved; `Cabol_pascards` and `Cabol_fake` do not acquire ownership from a
host's `cabol.pascard` dependency. Thus the direct prefix bug is fixed, while
the dependency-name normalization remains a separate pre-existing blocker.

The eleven-case independent probe reports nine expected results and these
two mismatches. Its exit is zero because it records each observation; that
exit must not be reported as an ownership PASS.

Correction: resolve an exact owning stanza and dependency identity against
pinned library declarations or an authenticated external compilation context.
Use the declared wrapper/export identity. Keep missing, ambiguous or
unsupported contexts as located obligations. Add paired controls for the
near-spelling public library and undeclared dependency; retain the five R13
controls unchanged.

**P1 — Unowned roots are marked unresolved but are not recorded as owned open work.**

For the independent `unowned/host.ml` fixture, R14 correctly retains
`call:unowned/host.ml:8:48` with resolution `unresolved`. However,
`source_inventory` emits:

```json
{
  "id": "pascard:unowned/host.ml",
  "baseline_status": "measured",
  "disposition": "supported-positive",
  "open_dependencies": []
}
```

This is the unconditional construction at `src/census.py:768`. No explicit
ownership obligation is added by `ocaml_facts`; its unresolved call is the
only retained signal. Row `host_facts` and compact source evidence also omit
calls. The complete generator keeps calls in provenance, but does not connect
this unresolved ownership to the row's required open dependency.

The Stage 0 baseline authority requires an exact row, owner, bounded package,
unresolved question, required evidence and pinned evidence source for open
work. A bare resolution enum does not supply that contract. Preserve the call
and span, add the exact ownership dependency, and avoid implying that its
public route has been measured. This behavior also predates R14; the two-line
fix did not close the requested obligation handling.

**Retained lexical and product evidence**

All thirteen methods from the R13 focused command pass, with the strengthened
`Cabol_fake` negative included. That closes the comment-only, inline-comment,
root-versus-child, separate-stanza and two-host failures. Same-name aliases,
capitalized unknown roots, underscore roots, raw caret expressions,
parenthesized concatenation, operator grouping, nested separators and bracket
literals retain their expected results.

Adding `tests.test_lexical_scope` to that command gives 17 tests: 15 pass and
two fail. The failures are
`test_local_module_shadow_wins_inside_body_and_outer_alias_returns_after`
and `test_compiler_libs_scope_controls` at its first `alias_chain.ml` case.
Both expect an external public alias without supplying external ownership
context. Restoring the forbidden shortcut is not an acceptable way to make
those fixtures pass. No checked-in tests were changed during review.

A separate scratch probe takes the same fifteen compiler-libs lexical source
fixtures and supplies a host Dune dependency on `cabol.pascard`. All fifteen
then retain their original expected call results. This isolates the missing
fixture context; it is not an authentication test for the library itself.
Independent fixtures with an explicit library declaration also confirm that
a source-local `Cabol_pascard` structure, its alias and a same-name alias
remain `local-module`, while the owned external alias remains
`scoped-module-alias`. No lexical shadow regression was observed in these
controls. Reconcile the two checked-in test contexts through the owning lane
and applicable test-change approval before claiming the focused suite passes.

The three product tests pass: the R13 E10 pair, threshold pair and exact E11
v2 positive. A separate bounded call to `finite_source_products` produces
nineteen outputs, each byte-equal to its frozen R13 counterpart, with equal
length and SHA-256. Selected retained hashes are:

| Product | SHA-256 |
| --- | --- |
| E11 v2 | `01965bcfe12ad94961c2c4b674087f9c8b9f0aa46eb935563ca840fb2784aeb5` |
| E11 v1 | `58a930721cdad1eb5dfbd664cad713f418a51b4306dc94d2c619cbc2055ff55c` |
| E10 negative | `e2f5b59c27c4485e3b564987d1444e572fac8bd5cc68537f3efd5d39777d5672` |
| Threshold negative | `c743b440ffa718b27162f2ed70f37cf7e1ef03d87da12a23fcde13b68164e2ed` |

This checks preservation against R13's independently executed OCaml source
products. It is not a new independent OCaml execution or acceptance of general
product evaluation. The R13 residual findings about binding identity,
product-tree validation, unsupported expressions and checker independence
remain open.

**Commands and evidence**

Commands ran from `/tmp/pascard-baseline-r4-work`. Focused test commands and
the three scratch probes were launched with Python `subprocess.run` outer
timeouts. The exact test list is retained in `focused.log` and is the R13
thirteen-method list plus `tests.test_lexical_scope`.

| Command | Bound | Result |
| --- | --- | --- |
| `python3 -B -m unittest -v` with those 17 tests | 30 s | exit 1; 15 pass, 2 fixture-context failures; 3.430 s test time |
| `python3 -B -u /tmp/pascard-r14-independent-review/ownership_probe.py` | 30 s | exit 0; 11 observations, 2 mismatches; 3.271 s |
| `python3 -B -u /tmp/pascard-r14-independent-review/lexical_probe.py` | 30 s | exit 0; 15 supplied-context fixtures pass; 2.046 s |
| `python3 -B -m unittest -v tests.test_r13_corrections tests.test_r9_corrections.R9Corrections.test_fresh_v2_product_uses_resolved_wrapper_and_pinned_result` | 45 s | exit 0; 3 pass; 27.991 s test time |
| `python3 -B -u /tmp/pascard-r14-independent-review/products_probe.py` | 45 s | exit 0; 19 unchanged; 10.298 s |

An in-memory source probe reads the exact red and green `src/census.py` using
`git show` with 10-second subprocess limits. On red, `Cabol_fake` incorrectly
resolves; on green, it is unresolved. `Unknown_Root` stays unresolved on both.
Neither revision was checked out or edited. Initial scratch probe preparation
had a Python syntax error and an `ast.literal_eval` failure before executing
the affected tests; these were harness errors, not candidate failures.

Evidence remains under `/tmp/pascard-r14-independent-review/`:

| File | SHA-256 |
| --- | --- |
| `focused.log` | `dea151eccea278f3c82adf31d1f228dd07b10a64482be568269213bcc4ad6c19` |
| `ownership_probe.py` | `b10d3bdbebfdee69a1ea0be24a9957f46c5f87881a94c0a83034c5bd3d2b3faf` |
| `ownership-final.log` | `8ee2ec11227b8e13cffe4209b282489b26e52090f90abb6f75f5f76a25d8f43e` |
| `lexical_probe.py` | `415628c3ab27920dd9c9c294ebacc2b7edf708e004fdbc080c06365d530cf634` |
| `owned-lexical.log` | `61105483903999cd72d7a269e45b023fdbdef0e0117fb30712fadec7fbc1f66e` |
| `products-focused.log` | `b845790a3000ef3e38f2a9c882c83603b2cafb50d5f8479746af9276626ee1e2` |
| `products_probe.py` | `6d69307ca2b60f05ff898f44297ccde41c59e9b34a8b657ca81d5d3eb682c3e2` |
| `products-unchanged.log` | `05d3a0810f6bdf26c6e4afc97c3b3488e04e62d504dd4e5d33d2423574bcc81b` |

The smallest next package is exact library identity plus located ownership
dependencies, followed by the same bounded controls and a fresh immutable
review. Remaining Stage 0 source/value, consumer, assertion, runtime,
publication, installed-client, mutation and sealed-reproduction obligations
remain open as recorded in R13. This report establishes no language-runtime
acceptance or Stage 0 closure.

Only this report is committed in the controller repository. Its existing
ledger modification is preserved at the hash above and is not staged. The
candidate worktree and frozen R13 artifact are unchanged. Nothing was pushed.
