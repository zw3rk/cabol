Verdict: all four languages have the same three contract families at the source-port boundary—FC01, FC03, and FC05—but they do not yet have equal qualified public examples. The live registry remains exactly 0/16 `example`, 16/16 `test-only`, 0/16 `absent`.

## 1. Audit corrections and additions

Add an explicit three-boundary table to [FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md):

| Boundary | FC01 | FC03 | FC05 |
|---|---|---|---|
| Human source ports | All four | All four | All four |
| Comparable checked semantics | All four have claim/refund observations | All four have accept/reject only | All four have language-local Claim/Cancel tests, but not one common source/public route |
| Qualified public product example | None | None | None |

Clarify these exact facts:

- “Same example contract” means the same frozen semantic specification and typed vectors, expressed naturally in each language. It does not mean identical syntax, source layout, UPLC, Flat bytes, or cost.
- There are three shared contract families, not one identical example file.
- Native showcases are intentionally different.
- FC00 and FC07 also have four source ports but are outside the required matrix.
- FC02 is only a signer approximation. FC04 and FC06 are absent.
- FC01 family tests execute all four languages for Claim and Refund. Claim includes mature accept, early reject, and wrong-signer reject. These are library/test routes, separate artifacts, and not qualified public examples.
- FC03 cross-four testing currently covers only two-of-three accept and one-of-three reject. Duplicate-signer rejection and over-bound fail-closed behavior are still missing.
- FC05’s checked-in family sources are separate Claim and Cancel programs. They cannot establish `unknown-action-reject`.
- `test_native_identity.ml` has four-language FC05 Claim/Cancel execution, but it does not establish shared-source or public-route parity:

  - PasCard uses `Recovery_vault.canonical_source`.
  - AdaBasic uses an embedded source string.
  - CardaLog uses `Fc05_dispatch_plan.canonical_source`.
  - Karda uses an embedded source string.
  - CardaLog uses action tags 0/1; Karda uses 1/2.
  - No lane tests unknown-action rejection there.

- CardaLog and Karda identity tests similarly use internal canonical or embedded FC03 sources, not necessarily the exact bytes under `examples/family/contracts/`.
- PasCard’s current top-level FC01 candidate is semantically stronger than FC01 because it adds a payment threshold. The family FC01 source should remain the default unless the common specification is deliberately changed.

Add a versioned common-spec identity requirement:

- Each common category needs a stable spec ID, version, and digest.
- Each receipt must bind the exact spec digest, vector IDs, source bytes, ABI adapter, and retained artifact.
- Policy-component mutation tests must prove every required component is load-bearing, except explicitly declared noninterference such as FC01 payment amount.

Correct the artifact wording in the goal. Requiring every route to produce every artifact conflicts with the existing honest `Unavailable` and `Uncosted` states. Require one coherent retained artifact group with typed receipt fields. Each field must be either:

- present, origin-bound, and verified; or
- explicitly `Unavailable`/`Uncosted` under the frozen route capability.

Equal coverage means equal evidence strength and explicit states, not artificially identical output capabilities.

Finally, merge the current receipt prerequisite result: R1-A is rejected, not accepted. The installed `family_evidence/.private` CMIs expose `Route_profile_core` and `Receipt_r1_core`; an external caller that adds `.private` can instantiate the functor and forge profiles. The boundary test missed this because it excluded `.private`, used case-sensitive lowercase patterns, and ignored symlinks with `-type f`. Preserve 0/16.

## 2. Blockers and dependency order

The correct order is:

1. Repair and independently accept the closed receipt/profile authority boundary, including the `.private` installed-module attack.
2. Accept S-02 Spending `ScriptInfo` validation.
3. Accept all four P0/P1 public-route and artifact repairs.
4. Accept CardaLog L-C3 and Karda K2 where required.
5. Accept driver D1–D3 against the repaired receipt API.
6. Freeze common spec IDs, component tables, vector types, constants, and ABI adapters.
7. Qualify exact checked-in source bytes through normal public routes.
8. Promote one quartet at a time: FC01, FC03, FC05, then native showcases.
9. Regenerate the registry only from accepted receipts.
10. Claim 16/16 only after final cleared-context review.

The first live blocker is the rejected R1-A authority boundary. The promotion goal must currently terminate `DEFERRED-PREREQUISITE`, although source/spec normalization work can proceed without promoting cells.

## 3. Delegation-law critique

The proposed split is correct and matches repository law:

- Luna handles inventory, work orders, red-test scaffolding, controller-owned harness/receipt/driver implementation, evidence collation, and manager verification.
- Frontend changes must go through one Luna middle-manager per isolated language worktree. That manager dispatches GLM, waits, inspects all outputs, runs independent tests, and accepts or rejects the result. Luna must not directly implement FE paths.
- Sol xhigh handles semantic/spec architecture, receipt trust boundaries, difficult language-form judgments, quartet reviews, and final integrated review. Sol remains read-only.

Strengthen it with these rules:

- Freeze each logical cell’s work order before GLM dispatch.
- Never let dispatcher exit 0 count as acceptance.
- Never let the same Luna pass both implement controller code and act as its independent reviewer.
- Use a new or cleared manager context after a rejected implementation.
- Preserve every Sol review verbatim with digest and byte count.
- A Sol reviewer must inspect the actual source, diff, commands, logs, retained bytes, and receipts—not a manager summary.
- Promote by quartet, but implement one logical cell per bounded work order.
- Never run two implementers in one worktree.

## 4. Concrete acceptance gates

For each shared cell:

1. Exact checked-in human source is discovered recursively by the public manifest.
2. Receipt-bound source bytes are exactly those consumed by the parser/checker/planner.
3. The source is checked against the frozen spec digest and component table.
4. Public check, compile, eval, and cost-or-typed-`Uncosted` commands run with hard timeouts.
5. Route passes through the actual parser, checker, domain IR, shared backend, and retained-artifact boundary.
6. All required vectors execute against the same retained artifact bytes.
7. Invalid source fails with a located diagnostic before any publication.
8. Receipt binds language, spec, route, version, purpose, selector, full command template, source, artifact group, map state, runtime input, outcome, toolchain, and ABI adapter.
9. Missing optional products are typed `Unavailable`, never omitted or presented as success.
10. Serial, parallel, same-target, relative-path, absolute-path, clean-build, failure-cleanup, and deterministic-rebuild controls pass.
11. Semantic mutations fail for the intended reason.
12. Luna manager review and fresh Sol xhigh review both pass.
13. All four cells in a category promote atomically.

Category-specific gates:

- FC01: mature accept, early reject, wrong-signer reject, plus payment noninterference.
- FC03: two-of-three accept, one-of-three reject, duplicate-signer reject, over-bound reject.
- FC05: Claim accept/reject, Cancel accept/reject, unknown-action reject through one retained dispatch boundary; ABI mappings must be explicit, bijective for known actions, and fail closed for unknown values.
- Native showcase: two runtime vectors plus one located invalid source and a Sol xhigh true-to-form verdict.

No gate should require equal syntax, UPLC, Flat bytes, or execution cost. No counter changes before receipt-bound quartet acceptance.
