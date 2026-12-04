# Cleared-context Sol xhigh review: four-language common sample parity

**Date:** 2026-08-13  
**Reviewed controller base:** `304d2a0bdb5c179ae6178f8e74ae14b5f667b3c3`  
**Mode:** read-only source, test, matrix, audit, and goal review  
**Verdict:** **PASS — THE AUDIT MERGE AND PROMOTION GOAL ARE HONEST, COMPREHENSIVE, AND READY TO USE**

## 1. Executive answer

The repository has a genuine four-language family corpus, but it does not yet
have a qualified public common sample in all four languages.

The precise current result is:

- FC00, FC01, FC03, FC05, and FC07 have human source ports for PasCard,
  AdaBasic, CardaLog, and Karda.
- FC02 has four signer-only approximations. It does not implement the original
  message-equality policy in `FC02-hello-owner/SPEC.md`.
- FC04 and FC06 have four language directories, but those directories contain
  `NOT-APPLICABLE` records rather than implementations. They are not four-way
  ports.
- The required public parity matrix remains exactly **0/16 `example`, 16/16
  `test-only`, and 0/16 `absent`**.

Therefore, the honest short answer is:

> The same nominal family contracts have source ports in all four languages,
> and FC01/FC03 have useful shared runtime observations. No common contract is
> yet qualified as the same public product example in all four languages.

Do not say simply “yes at the semantic-test boundary.” That overstates FC05:
the shared portfolio harness runs FC05 only for PasCard, while the other FC05
evidence uses language-local or embedded native routes with different source,
artifact, constant, or action-tag shapes.

## 2. Verified inventory

The family portfolio under `examples/family/contracts/` contains the following
honest source status:

| Family contract | PasCard | AdaBasic | CardaLog | Karda | Honest status |
|---|---:|---:|---:|---:|---|
| FC00 always accept | port | port | port | port | four source ports; known teaching/honesty limitations remain |
| FC01 vesting | claim/refund/port | claim/refund/port | claim/refund/port | claim/refund/port | four source portfolios; Claim and Refund are separate artifacts |
| FC02 hello owner | signer-only | signer-only | signer-only | signer-only | approximation only; message equality is absent |
| FC03 2-of-3 multisig | port | port | port | port | four source ports |
| FC04 NFT mint | N/A | N/A | N/A | N/A | no implementation |
| FC05 recovery vault | claim/cancel | claim/cancel | claim/cancel | claim/cancel | four source portfolios; no action-dispatch boundary in these files |
| FC06 HTLC | N/A | N/A | N/A | N/A | no implementation |
| FC07 gift | port | port | port | port | four source ports |

The live source census recorded in the parity matrix is:

| Language | Primary recursive sources | Public top-level sources | Supplemental family sources | Total |
|---|---:|---:|---:|---:|
| PasCard | 40 | 39 | 9 | 49 |
| AdaBasic | 13 | 10 | 9 | 22 |
| CardaLog | 8 | 8 | 9 | 17 |
| Karda | 10 | 10 | 9 | 19 |

The current state was independently recomputed from
`test/family/language_sample_parity.json`: all sixteen cells have `state =
"test-only"`. The matrix declares the current inventory boundary at lines
31–58 and the per-language cells later in that file. Its current SHA-256 is
`04af6ce1f88f27bc38b48b7f822ff3697fac335721acfec245b0785501e8190f`.
The generated report SHA-256 is
`af92349e5e94ead06f3247cadcd589efba121d46c8cf089097ecb1751d36e95c`.

## 3. Product versus test-only coverage

Source presence does not establish public product coverage.

- `Makefile:128-146` compiles top-level `examples/pascard/*.pascard` only.
- `Makefile:157-164` compiles top-level `examples/adabasic/*.abas` only.
- `Makefile:177-185` compiles top-level `examples/karda/*.karda` only.
- `Makefile:200-207` compiles top-level `examples/cardalog/*.clog` only.
- These targets are compile gates. They do not establish the complete public
  check/compile/eval/cost, invalid-source, receipt, artifact-coherence, and
  determinism evidence required for `example`.
- The supplemental `examples/family/contracts/...` ports are outside these
  public top-level globs. AdaBasic's selected identity sources under
  `examples/adabasic/identity/` are also outside its top-level glob.
- `Makefile:216-229` exposes the audit, intentionally-red completeness,
  self-test, generation, and generated-identity targets. The matrix itself
  correctly refuses promotion.

This is why the present 0/16 result is not a lack of source examples. It is a
lack of equal-strength, public, receipt-bound execution evidence.

## 4. Exact semantic-normalization gaps

### 4.1 FC01: the selected PasCard candidate is a different policy

`examples/family/contracts/FC01-vesting/SPEC.md:7-8` defines Claim as:

- beneficiary signed; and
- validity lower bound at or after the deadline.

Refund is a separate custodian-signer program. The specification explicitly
states at lines 31–33 that Claim and Refund are separate residual programs.

By contrast, `examples/pascard/canonical_claim_v2.pascard:4-6` requires:

- signer `ben`;
- validity at least 1000; and
- `ValuePaidToAtLeast(ben, 40)`.

That extra payment condition makes this PasCard candidate strictly stronger
than FC01 Claim. A matching happy-path vector does not make the policies equal.
The promotion gate needs a mature, correctly signed, zero-payout
noninterference case that must accept. Payment/output changes must not alter
FC01 Claim. This is the cheapest direct control against an accidental FC05 leg.

The public matrix should scope FC01 to the Claim slice if it keeps the exact
three vectors `mature-claim-accept`, `early-claim-reject`, and
`wrong-claim-reject`. Refund can remain supporting family evidence. The goal
must not call a three-vector Claim cell “complete FC01 vesting” without this
scope statement.

### 4.2 FC03: two required negatives are not observed separately

`test/family/test_portfolio.ml:183-218` compiles the four checked-in FC03 family
ports. It observes only:

- two-of-three accept; and
- one-of-three reject.

It does not separately observe duplicate-signer rejection or over-bound input
rejection. A combined label such as `one-or-duplicate-or-over-bound` is not
evidence for the three distinct failure modes. The common public gate must run
four separate vector IDs against the same retained artifact bytes:

1. two-of-three accept;
2. one-of-three reject;
3. duplicate signer reject;
4. over-bound signer input reject.

Freeze the authorized identities `a1`, `a2`, `a3` and the reviewed maximum 8,
or bind an explicit checked language adapter. Do not replace signer identities
with a host-precomputed count.

### 4.3 FC05: separate programs cannot prove unknown-action rejection

`examples/family/contracts/FC05-vault-claim-cancel/SPEC.md:3-7` specifies Claim
and Cancel, while every family language directory represents them as separate
source programs. These sources do not consume an action tag. Consequently,
they cannot execute the matrix's required `unknown-action-reject` case.

`test/family/test_portfolio.ml:254-294` executes only PasCard's separate Claim
and Cancel family sources. It provides no all-language FC05 family run and no
unknown-action observation.

The stronger routes are not currently normalized:

- PasCard uses one recovery-vault plan with Claim/Cancel tags 0/1 at
  `test/family/test_native_identity.ml:106-139`, especially line 118.
- AdaBasic compiles separate Claim and Cancel artifacts from one source at
  `test/family/test_native_identity.ml:218-259`.
- CardaLog's dispatcher uses tags 0/1 in an embedded canonical source at
  `src/cardalog/fc05_dispatch_plan.ml:59-72`.
- Karda uses one embedded source and Claim/Cancel tags 1/2 at
  `test/family/test_native_identity.ml:374-450`, especially line 431. It also
  uses different constants: beneficiary/custodian names, minimum 5, and
  deadline 10 at lines 413–417.

If `unknown-action-reject` remains mandatory, each language needs one retained
public dispatching artifact, or a reviewed public dispatcher at the same
validator semantic boundary, that consumes the typed action. A public CLI
selector error, harness-only branch, or reference-model rejection is not
validator rejection and must not qualify.

The clean common ABI is Spending, beneficiary `ben`, custodian `cust`, deadline
1000, minimum 40, Claim 0, Cancel 1, Unknown 2. A compatibility route may use a
different concrete encoding only through a reviewed typed adapter. The receipt
must bind the adapter identity and emitted bytes. If concrete runtime bytes
differ, the report must call them the same typed semantic vector, not “the same
exact runtime input.”

### 4.4 Source-origin mismatch in stronger CardaLog and Karda evidence

The current matrix names checked-in family files, for example:

- CardaLog FC01/FC03/FC05 cells around
  `test/family/language_sample_parity.json:688-817`;
- Karda FC01/FC03/FC05 cells around
  `test/family/language_sample_parity.json:877-993`.

However, stronger native routes can compile different embedded source strings:

- CardaLog FC05 uses `canonical_source` from
  `src/cardalog/fc05_dispatch_plan.ml:61-72`.
- Karda FC03 and FC05 use strings declared at
  `test/family/test_native_identity.ml:366-390`, then lower those strings at
  lines 393–432.
- Karda FC03's embedded identities are `alice`, `bob`, `carol`, while the
  family parity contract is normalized around `a1`, `a2`, `a3`.

Therefore, promotion requires an anti-origin gate: the exact checked-in source
bytes named by the cell receipt must be the bytes fed to the public parser,
checker, or finite planner. A matching filename, source-name dispatch,
reconstructed string, embedded canonical string, or equivalent policy is not
source identity.

### 4.5 Same policy does not mean same representation

The common claim should require:

- the same typed semantic vector IDs and expected strict outcomes;
- the same policy components and no hidden extra gate;
- equal evidence strength and public-route ownership;
- language-specific syntax that remains true to that language.

It should not require identical source text, UPLC bytes, cost, internal IR, or
compiler route. Exact concrete Plutus Data bytes should be shared only when the
routes use one normalized ABI. Otherwise, the authority must be a typed
semantic vector plus a checked language encoder with round-trip, anti-swap, and
unknown-value controls.

## 5. Review of the audit merge

The new audit section correctly adds the 0/16 boundary, the PasCard FC01 extra
gate, FC05 artifact-shape and action-tag differences, the CardaLog/Karda source
origin seam, and the missing FC03 negatives. These facts materially improve the
audit.

The final wording at
`FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md:132-136` is precise:
it says yes only at the nominal family-source boundary with partial semantic
tests, and explicitly records that FC05's shared portfolio currently executes
only PasCard. It does not claim normalized-policy or public-product parity.

The audit's FC04/FC06 wording is also honest: directories containing
`NOT-APPLICABLE` records are not counted as ports.

## 6. Review of the proposed `/goal` prompt

The final draft
`lode/language-family/GOAL-FOUR-LANGUAGE-COMMON-SAMPLE-PARITY-PROMOTION-2026-08-13.md`
has incorporated the important earlier review corrections:

- it avoids the prerequisite-profile registry cycle at lines 54–74;
- it assigns language-specific family paths to the matching FE manager and
  requires one logical cell per GLM work order at lines 137–160;
- it freezes common constants and action tags at lines 199–217;
- it forbids use of `canonical_claim_v2` as FC01 without a reviewed policy
  change at lines 229–234;
- it adds exact source-origin checks at lines 241–246;
- it distinguishes typed semantic authority from concrete encoded bytes at
  lines 250–257;
- it scopes FC01 to Claim and adds the zero-payout noninterference control at
  lines 272–286;
- it requires a real FC05 dispatch boundary at lines 299–321;
- it replaces fixed argv-position assumptions with the accepted typed profile
  API while keeping negative controls at lines 336–342;
- it requires coherent pretty, compact, map, and receipt artifacts at lines
  342–366;
- it uses honest Deferred classifications rather than programme falsification
  at lines 522–536.

The final consistency fixes are present:

- Stage 3 now requires FC05 unknown action at the public dispatching validator
  boundary at lines 420–421; it no longer permits selector-only evidence.
- The source preference at lines 219–227 names PasCard's sound family FC01
  Claim candidate subject to the source-to-spec gate, not the stronger
  `canonical_claim_v2` policy.
- The audit and goal use the same qualified source/test/public boundary.

The goal architecture is suitable. It is deliberately
strict where strictness protects meaning: same policy, real public execution,
same retained artifact per vector category, exact origin, coherent receipts,
and quartet-atomic promotion. Those gates should not be weakened.

## 7. Recommended execution architecture

The safe dependency order is:

1. **Prerequisite acceptance only.** Verify accepted S-02, four P0/P1 route
   repairs, dependent CardaLog L-C3/Karda K2 facts, receipt R1–R5 APIs,
   recursive driver D1–D3, and their independent reviews. Do not recreate them
   inside the promotion goal.
2. **Luna inventory manager.** Recompute all 16 routes, exact source bytes,
   public commands, vector slots, artifacts, receipts, versions, and gaps.
   Inventory is controller-owned grunt work and may not promote cells.
3. **Fresh Sol xhigh architecture freeze.** Freeze the three common policies,
   FC05 dispatch shape, native showcases, typed vector authority, ABI adapters,
   invalid diagnostics, receipt profiles, and quartet stop conditions.
4. **Common semantic registry and RED tests.** Add the exact FC01/FC03/FC05
   vector cardinalities, noninterference controls, profile/template guards,
   source-origin controls, and mutation controls before FE implementation.
5. **Four Luna middle-managers, one per language.** Each manager works in its
   isolated language worktree, reads `glm-lane`, and dispatches GLM for one
   logical cell at a time. Luna reviews complete GLM logs/diffs and reruns the
   lane tests. One initial plus at most two materially different repairs per
   cell is a reasonable bounded attempt rule. The controller does not implement
   frontend files.
6. **Sol xhigh reviews at semantic boundaries.** Review each language's
   true-to-form implementation, then each four-language contract quartet, then
   the final integrated matrix. Sol reviews do not implement.
7. **Quartet-atomic integration.** Promote FC01, FC03, FC05, and native as four
   independent quartets. One Deferred member keeps the whole quartet
   `test-only`; accepted private work remains recoverable.
8. **Clean-build integrated verification.** Run all public FE, family,
   receipt, driver, vector-cardinality, mutation, determinism, path/concurrency,
   generated-report, ACL, diff, and attribution gates under hard timeouts.

The final success condition is exact: 16/16 `example`, no `test-only` or
`absent`, all public routes and receipts live, all Sol reviews passed, and no
claim of general language or UPLC equivalence.

## 8. Commands and observed outcomes

Read-only checks used for this review included repository/source searches,
line-numbered inspection, JSON state recomputation, and checksum calculation.

The lightweight checker schema command passed:

```sh
timeout 60 python3 scripts/test/family/check_language_sample_parity.py \
  --schema-self-test --no-probes
```

An attempted live chained parity self-test stopped before semantic execution:

```sh
timeout 1200 make test-language-sample-parity-self-test
```

The current shell could not resolve OCaml library `digestif` from
`src/common/dune:15`. This is an environment/shell availability issue after
dependency changes, not evidence that a parity gate passed or failed. A fresh
live rerun requires the repository's Nix/direnv environment. No result from
that stopped command was used to promote or reject a cell.

## 9. Final verdict

The audit and goal are now pointed at the correct problem: promotion requires
semantic normalization and public evidence, not more ceremonial source copies.
The three final consistency edits were applied and verified. The goal is
comprehensive and ready to use.

Preserve the current claim boundary until live evidence changes it:

- common source portfolio: present, with the stated approximations and gaps;
- qualified public common samples: none;
- matrix: 0/16 `example`, 16/16 `test-only`, 0/16 `absent`;
- final parity: not claimed.

No product file, frontend file, test, matrix, audit, or goal was edited by this
review.
