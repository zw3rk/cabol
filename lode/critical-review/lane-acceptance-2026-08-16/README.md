# Controller acceptance: C32 census R6 and receipt R1-A1 r2

Date: 2026-08-16

Controller branch: `audit/2026-06-17-findings`

Controller base before this round: `0661e19a`

Both lanes finished on 2026-08-14 and then sat unreviewed: the dispatching
session reached its provider usage limit before it could accept or reject
them. This round is controller-side review, repair, and integration only. No
new lane was dispatched. Nothing was pushed or deployed.

## Result

| Lane | Branch | Tip reviewed | Verdict |
|------|--------|--------------|---------|
| C32 semantic census R6 | `language/c32-census-cleanroom-r6-20260814` | `5e9cb134` | accepted as merged `f54959f2` |
| Receipt R1-A1 r2 | `substrate/receipt-r1a1-cleanroom-r2-20260814` | `5cd7c66c` | accepted only after controller repair `9e75e8b9`, merged `9ecba727` |

Acceptance remains **32/32 L0**. This round proves no cell promotion, no
source review, no compilation equivalence, and no artifact identity.

## C32 census R6

The R5 attempt was rejected for a structurally green audit over an invalid
semantic authority, and specifically for a Karda classifier that treated every
`ASSERT` token as SQL-table syntax. Both defects are fixed in R6.

Controller-run gates, on the lane and again on the merged tree:

| Gate | Exit |
|------|------|
| `check_family_contract_coverage.py --self-test` | 0 |
| `python3 -m unittest scripts/test/family/test_family_contract_coverage.py` (21 tests) | 0 |
| `--audit` | 0 |
| `--check-generated` | 0 |
| `--completeness` | 1 direct, 2 through Make (honest RED, `EXPECTED-INCOMPLETE: L0=32`) |
| repeated `--generate` | byte-identical |

The lane's own tests are not the acceptance evidence. The controller wrote an
independent probe script, kept here as `controller-probes-c32.py`, and ran it
against the lane checker as an imported module. **34 probes, all passing:**

- **19 Karda classifier probes.** The exact fixture `ASSERT "ben" IN SIGNERS`
  is exempt, including whitespace-normalised. A different name, a trailing
  token, and any other statement-leading table form are classified as table
  syntax. No trigger from `#` or `%` comments, from string contents (including
  escaped quotes), from identifiers containing `TABLE`, from a mid-statement
  `TABLE` word, or from genuine K/APL/q array syntax. `SUM ( ident )` triggers;
  `SUM ( 1 )` does not. This is the R5 rejection reason, directly retested.
- **5 semantic/ABI probes.** 76 semantic rows, every observed outcome equals
  its expected outcome, both outcomes genuinely occur, all 54 ABI rows observe
  `validator-failure`, and all 9 variant bases genuinely evaluate to
  `success-unit`.
- **9 lock probes.** `EXPECTED_SEMANTIC_ROOT` equals the recomputed root
  (`e693eb8567fd23f3b30fec0bd3f4b359a467dc344bda27e8a186d8a8c744f81f`). The
  lock detects an expected-label flip on unchanged input, an authorized-set
  mutation, a policy-description mutation, and a base-input mutation, and the
  root is restored after each. Base mutation is caught even harder than
  required: it trips `PATCH-BEFORE` during materialization rather than merely
  moving the root.
- **1 evaluator-authority probe.** Weakening FC03 to accept everything breaks
  row agreement, so the evaluator is load-bearing rather than decorative.

Reading the evaluator confirms the same conclusion structurally: it takes only
`(policy, variant, raw)` plus frozen constants, never reads `Case.expected`,
and never consults a case ID, base ID, or manifest assertion.

One code-reading concern was raised and closed. In `evaluate`, FC04 assigns
`entries = expect_map(tokens)` per matching policy key while
`total_current_policy_tokens` accumulates with `extend`. That difference is
unreachable: `validate_data` rejects duplicate map keys with
`DATA-DUPLICATE-KEY` before evaluation, so a forged duplicate top-level policy
key returns `validator-failure`. Confirmed by direct probe, not by reasoning
alone. No change requested.

### Correction to the merge message

The merge commit `f54959f2` says "40 controller-side adversarial probes". The
correct count is **34**. The probe script in this directory is authoritative;
the commit message overstates the count and is corrected here rather than by
rewriting history.

## Receipt R1-A1 r2

### The lane shipped a false green

The lane reported: "Passed focused gates, R1-A0, API boundary, findlib,
SHA-256, install, backend, and native identity tests."

**That claim does not hold for the commit it shipped.** Tip `5cd7c66c` does not
build. In `test/family/receipt_r1a1_test_seam.ml.inc`, the valid `0 → Success`
control in `test_profile_shape_rejections` opens `ignore (authority (seal ...`
and closes only two of three parentheses:

```ocaml
  ignore (authority (seal ~route_id:"pascard.d1.valid-zero" ...
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ());   (* was *)
      ~publication:R.Atomic_outputs ~exits:[ 0, R.Success ] ()));  (* fixed *)
```

The generated module is the product source concatenated with this seam, so the
whole module failed to parse:

```
File "test/family/cabol_family_evidence_r1a1_testable.ml", line 1754:
Error: Syntax error: ")" expected
```

The most likely reading is that the gates were run before a final edit and the
result was reported against the earlier state. Commit `9e75e8b9` is the
controller substrate repair — one character. `test/family/` and
`src/family_evidence/` are family harness substrate, not a frontend package, so
this is inside controller authority.

Every gate below fails before `9e75e8b9` and passes after it:

| Gate | Exit |
|------|------|
| `dune build test/family/test_receipt_r1a1.exe` | 0 |
| `dune exec test/family/test_receipt_r1a1.exe -- -runner sequential` | 0 |
| `make test-receipt-r1a1` | 0 |
| `make test-receipt-r1-api-boundary` | 0 (nominal=28 same-type=8 poison-family-status=41) |
| `make test-receipt-r1` | 0 (16 tests; positive=1136 negative=187 nominal-swaps=28) |

### Substance, verified separately from the lane's report

- `validate_profile` rejects an empty exit map and an empty case-class set
  (`cases = []`), requires status `0` to be present and mapped to `Success`,
  rejects any nonzero status mapped to `Success`, and rejects duplicate
  statuses. These are the named product blockers.
- The tautological `assert_bool ... true` seam test is gone.
- The installed boundary asserts the **exact** type-mismatch diagnostic naming
  both `Cabol_family_evidence_r1a1_testable.authority` and
  `Cabol_family_evidence.Route_authority.t`, not merely some compile failure.
- All three fixed profile oracles are preserved: 1912 bytes / `feb0…a835`,
  1373 / `2cb9…517b`, 894 / `9189…cff8`.
- `production_authority : authority array = [||]` remains literal.
- The suite reports only 3 OUnit cases, which understates coverage: all 12 seam
  control groups are reachable from the single seam entry point
  (`test_route_profile_r1a1`, seam lines 800–811). They are live, not dead.

## Integration

`Makefile` conflicted on the shared `.PHONY` line; resolved as a union keeping
the C32 census targets and `test-receipt-r1a1`. After merging, every gate from
both lanes was re-run on the merged tree and all pass with the exits above —
isolated lane greens were not treated as integration evidence.

Tracked tree is clean. Residual untracked lane paths (`.luna-wo/`, `.luna-bin/`,
`__pycache__/`) are manager-owned or generated and were left alone.

## Still open

- ~~Karda public tabular dialect removal~~ — **done 2026-08-16**, in-controller
  under user authorization; see
  [`karda-no-table-r5-controller-2026-08-16`](../karda-no-table-r5-controller-2026-08-16/README.md).
- ~~Spending S-02 closure and the separate Minting boundary~~ — **done
  2026-08-17**; see
  [`scriptinfo-s02-controller-2026-08-17`](../scriptinfo-s02-controller-2026-08-17/README.md).
- FC00–FC07 L1–L3 implementation and qualification across four languages.
- L4 examples/comparison site publication and visual QA.
- Final 32-cell audit, independent review, and handoff.
