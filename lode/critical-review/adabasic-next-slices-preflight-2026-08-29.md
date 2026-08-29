# AdaBasic next-slices preflight

- Date: 2026-08-29
- Reviewer: GPT-5.6-sol xhigh (`/root/adabasic_next_slice_preflight`)
- Baseline: `9e1e51acb7adbca8ba8304a99b78af653c928cd4`

Read-only preflight complete at `9e1e51acb7adbca8ba8304a99b78af653c928cd4`. I made no changes. The only status entries remain the pre-existing untracked `_build_*` directories.

## Post-review correction — do not dispatch the DIM proposal

The deeper GPT-5.6-sol xhigh language audit supersedes this preflight's DIM
recommendation. The proposed single-assignment rule was not approved and
conflicts with the authoritative AdaBasic dossier. Do not create or dispatch
`family/adabasic-dim-single-assignment`, do not add `ABAS-E2241`, and do not
migrate valid rebinding examples to distinct source variables.

The current language direction is source-level local rebinding lowered to
compiler SSA, with definite-assignment checks and immutable parameters and
constants. Align the checker, reference evaluator, and eventual `Basic_core`
lowerer with that model unless the user explicitly approves a breaking
single-assignment language change. The evidence for this correction is
preserved in
`four-language-post-l4-audit-2026-08-28/GPT56-SOL-XHIGH-DEEP-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md:294-320,1077-1091`.

The source-truth P0, OX-F04 canonical namespace, and mandatory `END IF`
sections remain current. Treat the entire later “B — DIM single assignment”
section as a preserved rejected proposal, not an implementation work order.

## Verdict and order

All three defects are confirmed. Use separate branches and review cycles:

1. **C — source truth P0:** remove AdaBasic contract-name/body-ignoring compilation.
2. **OX-F04 — command namespace:** rebase on C; finish `contract {compile,check,eval,cost,format,explain,parse}` and remove `program` aliases.
3. **A — OX-F05:** mandatory `END IF`.
4. **B — DIM single assignment:** checker/evaluator agreement and full path-sensitive write tracking.
5. Only then start general `Basic_core` lowering under FL-W6-03.

A and B are technically independent. Integrating A before B reduces review risk because B already requires a semantic migration of a large formatter/checker fixture. C must precede F04 because F04 already says to remove name-based dispatch.

Recommended branches:

- `family/adabasic-fl-w1-13-source-truth-p0`
- existing `family/adabasic-ox-f05`
- `family/adabasic-dim-single-assignment`
- separate OX-F04 branch after C

Each needs a trailer-free RED commit, then one or more focused GREEN commits. Do not combine grammar retirement, flow semantics, route semantics, and command namespace in one commit.

## C — P0 source/body truth

This is the first fix.

Evidence:

- Frozen operands are defined in `src/adabasic/adabasic_canonical_cli.ml:22-40`.
- `try_family_shared` selects semantics from four contract names and ignores validator bodies at `:337-433`.
- `SharedPaidTo` hardcodes beneficiary `"ben"`, minimum `40`, and maximum outputs `8` at `:381-400`.
- `try_fc_dispatch` has more name-selected semantics at `:435-501`.
- `compile_source` discards an owned route error and falls through again at `:515-549`.
- `examples/adabasic/shared_paid_to.abas:1-6` contains only `ACCEPT`.
- FL-W-1-13 explicitly requires removal at `CHECKLIST.md:462-489`.
- The fresh review classifies this as P0 at `FRESH-FULL-LANGUAGE-SUPPORT-REVIEW-2026-08-29.md:35-54`.
- AdaBasic’s acceptance gate is “no contract-name or filename semantic dispatch” at `:618-626`.

I reproduced the hostile source:

```basic
CONTRACT SharedPaidTo
TARGET Cardano.PlutusV3
VALIDATOR Main SPENDING
REJECT "always reject"
END VALIDATOR
END CONTRACT
```

Current public `adabasic compile` exits 0 and emits a 99,171-character paid-to residual. Replacing `REJECT` with `ACCEPT` produced identical artifacts:

- UPLC SHA-256: `629884326ecac39187d27aeee5fb73b69734c2a0b691266e2f88e5cddef33a0d`
- map SHA-256: `67d45e4a0c1da6d9850f3e77522dc4c9b71269ffdb51526e7db8f295d16dd828`

Required implementation:

- Remove `try_family_shared` from the enrolled canonical route.
- Remove all contract-name branches in `try_fc_dispatch`, including `FamilyAlwaysAccept`; otherwise FL-W-1-13 stays open.
- Route non-context validators only by checked statement shape.
- Once a checked route returns an error, make that error final. Never discard it and try another semantic compiler.
- Preserve explicit typed `contract compile` policy routes separately where the user supplied policy parameters.
- Reuse `Basic_context_residual`, which already lowers bound paid-to values from checked source at `basic_context_residual.ml:71-181,308-380`.
- Migrate `shared_paid_to.abas` to an honest `CONTEXT`/datum source, based on `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas:1-30`.
- Migrate `shared_signer` and `shared_valid_from` to real literal REQUIRE bodies.
- Archive `shared_signer_count` unless an honest bounded signer-count lowering is implemented. Do not keep its current name-selected compiler.

Add a located lowering error, preferably:

- inner code: `ABAS-E2401`
- outer public code: `ABAS-LOWER`
- origin: `Diagnostic.Lowering`
- message: `checked validator body has no supported AdaBasic lowering`
- primary: first unsupported statement, e.g. hostile `REJECT` at line 4, column 1

Current `backend_error_outcome` at `adabasic_canonical_cli.ml:169-177` has no primary span and is not sufficient.

Required RED/acceptance tests:

- Hostile `SharedPaidTo` REJECT cannot emit paid-to success.
- `FamilyAlwaysAccept` with a REJECT body cannot compile as always-accept.
- Rename an honestly supported contract: behavior must remain unchanged.
- Mutate each source operand: artifact or observed behavior must change, or checking/lowering must reject it.
- Comment/unused-binding mutation must not change behavior.
- An owned structural-lowering error cannot fall through.
- Failed `compile -o OUT --source-map` leaves `OUT`, `OUT.map`, `.flat`, and double-CBOR outputs absent; a pre-existing sentinel must remain byte-identical.

Exact negative public probe:

```sh
adabasic compile hostile-shared-paid-to.abas \
  -o hostile.uplc --source-map
```

Expected: exit 1, empty stdout, one located `ABAS-LOWER`/`ABAS-E2401` diagnostic at `4:1`, and no artifacts.

Exact positive probe:

```sh
adabasic compile \
  examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas \
  -o honest-paid-to.uplc --source-map
```

Expected: exit 0, residual artifact plus map. A contract-name-only mutant must retain the same policy behavior.

## A — mandatory `END IF`

The parser defect is exact:

- `parse_if` handles inline trailing statements at `syntax_parser.ml:562-586`.
- It returns `index + 1` without checking or consuming `END IF`.
- Structured IF checks `END IF` at `:587-638`.
- Canonical `is_end_if` accepts only exact two-token, case-insensitive `END IF` at `:301-305`.
- The formatter recreates the invalid unterminated form at `syntax_format.ml:169-178`.
- `README.md:138-143` still teaches optional `[END IF]`.
- OX-F05 and D-A authority are explicit in the work order at `WO-OX-ADABASIC-MANDATORY-END-IF.md:13-43`.

Recommended canonical concise form:

```basic
IF Flag THEN REQUIRE TRUE
END IF
```

Do not accept same-line `... REQUIRE TRUE END IF`, `ENDIF`, `END-IF`, or terminator text in comments/strings.

Minimal implementation:

- In the inline branch, require `lines.(index + 1)` to be `is_end_if`.
- Consume through `index + 2`.
- Extend the IF span through the final `IF` token.
- At body EOF, use the existing final physical-line span convention.
- Change the formatter’s one-statement branch to append a separate `END IF`.

Exact public negative:

```basic
CONTRACT EndIfProbe
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
IF TRUE THEN REQUIRE TRUE
ACCEPT
END VALIDATOR
END CONTRACT
```

```sh
adabasic check -
```

Expected: exit 1; stdout empty; stderr:

```text
fail: -
-:5:1: error: [ABAS-CHECK] -:5:1: [ABAS-E2101] IF requires END IF
```

With `--family-diagnostic`, require outer code `ABAS-CHECK` and primary span line 5, columns 1–7. If inline IF is the final body line, pin the existing body-EOF convention at the IF line.

Exact positive:

```basic
CONTRACT EndIfProbe
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
IF TRUE THEN REQUIRE TRUE
END IF
ACCEPT
END VALIDATOR
END CONTRACT
```

Expected `check`: exit 0, stdout `ok: -`, empty stderr. `format` must emit one canonical `END IF`; a second format must be byte-identical.

Add negatives for apostrophe and `REM` comments, strings, `ENDIF`, `END-IF`, nested missing inner/outer terminators, next-statement-as-terminator, and body EOF.

## B — DIM single assignment

The checker/evaluator contradiction is confirmed:

- Flow contains only definite `assigned` state at `basic_check.ml:71-78`.
- assignment always adds to that set without checking prior writes at `:866-897`.
- IF merge uses intersection at `:944-990`.
- SELECT merge uses intersection at `:993-1057`.
- generic `FOR EACH` discards body assignments at `:898-943`.
- evaluator rejects the second write at `basic_eval.ml:647-668`.
- its direct malformed-Core guard is correctly retained by `test_basic_eval.ml:134-188`.

Do not implement only a sequential membership check. That misses branch and loop failures already identified in `adabasic-prerequisite-architecture-2026-08-13/sol-xhigh-review.md:48-73,88-126`.

Required flow model:

- `definitely_assigned`: reads require membership.
- `possibly_assigned`: writes reject membership.
- sequence propagates both;
- continuing branch merge: definite intersection, possible union;
- terminated paths do not contribute after the branch;
- the same DIM may be assigned once in mutually exclusive arms;
- a later write after either arm fails;
- an outer DIM write in a potentially repeating `FOR EACH` fails;
- loop-local DIM remains fresh per iteration;
- live reduction must also consult possible assignment, not only the current definite check at `basic_check_reduction.ml:32-48`.

Use stable code `ABAS-E2241`, exported from `basic_check.mli`, with message:

```text
DIM "X" was assigned more than once
```

Primary span is the second target identifier.

Exact public negative:

```basic
CONTRACT SingleAssign
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
DIM X AS Integer
X = 1
X = 2
ACCEPT
END VALIDATOR
END CONTRACT
```

Expected: exit 1, stdout empty, `ABAS-CHECK` wrapping `ABAS-E2241`, primary line 6 columns 1–2. `compile -o` must leave all artifacts absent or sentinels unchanged.

Exact positive:

```basic
CONTRACT SingleAssign
TARGET Cardano.PlutusV3
VALIDATOR V SPENDING
DIM X AS Integer
X = 1
REQUIRE X = 1
ACCEPT
END VALIDATOR
END CONTRACT
```

Expected `check`: exit 0, `ok: -`. Add direct `Basic_eval` coverage proving the checked Core accepts.

Required tests also include case-folded `x`/`X`, one-branch-then-later-write, write-before-branch, both mutually exclusive arms, terminal-branch reachability, repeating outer-loop write, loop-local DIM, SELECT equivalents, and live-reduction accumulator after a possible earlier write.

## Tests that currently encode invalid behavior

These are real migration conflicts, not assertions to weaken:

- `test/adabasic/test_membership_expression.ml:129-151` has two canonical inline IF sources without `END IF`. Add the terminator while preserving all semantic assertions.
- `test/adabasic/test_adabasic.ml:8062-8095` assigns `amount` once, then again in both IF arms. The same invalid source is formatted and checked at `:8274-8339`. Migrate it to distinct bindings while preserving function, formatter, IF, and core-shape coverage.
- `test/adabasic/test_adabasic.ml:5842-5916` requires every top-level example to compile and explicitly requires `shared_signer_count`. Honest source-truth closure requires either a real bounded count implementation or a scoped archive/list migration.

If “never edit existing tests” is literal for the remediation too, A, B, and C cannot all become green. The approved D-A work order already permits narrow source-fixture migrations at `WO...END-IF.md:36-43`. Apply the same rule to the approved DIM decision: retain every assertion and replace only the now-invalid source.

Legacy `Surface.parse_program` tests such as `test_adabasic.ml:524-649` are a different installed legacy surface. Do not fold their deletion into F05; that belongs to OX-B07/OX-F03.

## ACL and gates

Lane ACL remains only:

- `src/adabasic`
- `test/adabasic`
- `examples/adabasic`

Generated `test/family/*.json`, `lode/`, Makefile, readiness, and checklist updates belong to the controller.

Focused A gates:

```sh
timeout 300 nix develop -c dune exec test/adabasic/test_adabasic.exe -- -only-test '*IF*'
timeout 1200 nix develop -c make test-adabasic
```

B/C manager gates:

```sh
timeout 1200 nix develop -c dune exec test/adabasic/<focused-test>.exe
timeout 1200 nix develop -c make test-adabasic
timeout 1200 nix develop -c make examples-adabasic
timeout 1200 nix develop -c make test-family-portfolio
timeout 1200 nix develop -c make test-family-native-identity
```

Controller post-merge gates:

```sh
timeout 1200 nix develop -c make test-frontends
timeout 300 nix develop -c make test-family-contract-coverage-self-test
timeout 900 nix develop -c make emit-cell-evidence
timeout 300 nix develop -c make generate-family-contract-coverage
timeout 1200 nix develop -c make generate-language-sample-parity
timeout 300 nix develop -c make check-family-contract-coverage-generated
timeout 1200 nix develop -c make check-language-sample-parity-generated
timeout 300 nix develop -c make test-family-contract-coverage-audit
timeout 1200 nix develop -c make test-language-sample-parity-audit
timeout 1200 nix develop -c make test-family-contract-coverage
timeout 1800 nix develop -c make test
```

Report any completeness gate that remains intentionally red; do not relabel it green.
