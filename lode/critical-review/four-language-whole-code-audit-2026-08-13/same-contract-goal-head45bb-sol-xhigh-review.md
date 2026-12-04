## Verdict

**No, the repository does not yet have one qualified canonical contract/scenario across all four languages.**

It has genuine four-language source ports for three common contract families:

- FC01 vesting
- FC03 2-of-3 multisig
- FC05 recovery vault

Those ports are useful L1 source coverage. FC01 and FC03 also have partial cross-four live tests. But no family currently satisfies the full “same normalized policy through four public owned routes with equal evidence” standard.

Current HEAD:

```text
45bbbe7c7d3337b1d49cbe3d90e9231220527bdc
audit/2026-06-17-findings
```

The authoritative matrix remains:

```text
example:   0/16
test-only: 16/16
absent:    0/16
```

There are no missing structural rows in the required FC01/FC03/FC05/native-showcase 4×4 matrix. All sixteen rows exist, but every row is still `test-only`.

## Exact coverage distinction

The audit’s four levels are correct and should remain:

| Level | Current result |
|---|---|
| L1 — checked-in human source | Yes for FC01, FC03, and FC05 in all four languages |
| L2 — exact bytes through the normal public owned route | Partial |
| L3 — one normalized policy and exact typed vector set | No |
| L4 — qualified public example with receipt, diagnostics, retained artifacts, and determinism | No; 0/16 |

The common source roots are real:

```text
examples/family/contracts/FC01-vesting/{pascard,adabasic,cardalog,karda}/
examples/family/contracts/FC03-multisig-threshold/{pascard,adabasic,cardalog,karda}/
examples/family/contracts/FC05-vault-claim-cancel/{pascard,adabasic,cardalog,karda}/
```

They are not textually identical, and they should not be. Their SHA-256 values differ because each port uses its language’s syntax. Equality must mean equal policy components, vectors, outcomes, purpose, and evidence strength.

Broader source inventory:

- FC00: four ports, with teaching limitations.
- FC01: four ports.
- FC02: four signer-only approximations, not the original message-equality policy.
- FC03: four ports.
- FC04: absent; only `NOT-APPLICABLE.md`.
- FC05: four Claim/Cancel ports.
- FC06: absent; only `NOT-APPLICABLE.md`.
- FC07: four ports, but outside the required 4×4 matrix.

## Contract-by-contract findings

### FC01

The family corpus itself expresses one clear policy:

```text
beneficiary signed AND validity lower bound >= deadline
```

`test/family/test_portfolio.ml:121-181` reads the exact Claim and Refund family files for all four languages. Its Claim checks mature accept, early reject, and wrong-signer reject. This is good partial semantic evidence.

It is not yet the same public canonical sample:

1. The selected PasCard public matrix source is:

   ```text
   examples/pascard/canonical_claim_v2.pascard
   ```

   It additionally requires:

   ```text
   Context.Tx.ValuePaidToAtLeast(ben, 40)
   ```

   That is stronger than the frozen FC01 signer-plus-time policy.

2. CardaLog’s public `compile --flagship fc01` route does not implement the selected checked-in family source. Its internal source in `src/cardalog/fc01_live_plan.ml:51-57` checks output sum plus validity and gives `tx_signatory` a zero bound. Lowering in `src/cardalog/fc01_live_cps.ml:122-139` consumes payout and validity, not the beneficiary signer.

3. The exact family source tests use library APIs. They do not establish public CLI ownership, source-origin binding, receipt evidence, or public determinism.

Required correction:

- freeze FC01 as signer plus validity only;
- select an idiomatic PasCard v2 source without the payout requirement;
- make CardaLog consume the exact checked-in signer-plus-deadline source through its public owned route;
- require separate mature, early, and wrong-signer vectors;
- require payment noninterference: changing payment alone must not change the result.

### FC03

All four family files express 2-of-3 signer authorization, and `test/family/test_portfolio.ml:183-218` compiles the exact checked-in files for all four.

Current shared evidence covers only:

- 2-of-3 accept;
- 1-of-3 reject.

It does not separately prove:

- duplicate signer rejection;
- over-bound signer input rejection.

The normalized policy must specify:

- authorized set `{a1,a2,a3}`;
- count distinct authorized signers;
- duplicate signer values count once;
- maximum input length `8`;
- over-bound input fails closed.

The top-level PasCard source is the strongest true-to-form current sample:

```text
examples/pascard/canonical_threshold_v2.pascard
```

It has nominal bounded set syntax and `CountUnique`. AdaBasic’s identity source is a true structured `CONTRACT`, but expresses pairwise signer predicates rather than the same explicit bounded-list model. CardaLog and Karda family sources are privileged residual forms. Each needs an explicit checked adapter to the same abstract signer vector and bound.

### FC05

All four family folders contain Claim and Cancel sources with the same nominal policy:

```text
Claim  = beneficiary signer AND deadline AND minimum payment
Cancel = custodian signer
```

However, these are two separate programs per language. They contain no runtime action selector. They therefore cannot prove the required `unknown-action-reject` vector at one validator boundary.

The shared family portfolio runs only PasCard’s exact FC05 files:

```text
test/family/test_portfolio.ml:254-297
```

`test/family/test_native_identity.ml` has stronger four-language FC05 evidence, but it is not common-source/public-route evidence:

- PasCard and CardaLog use internal canonical sources.
- AdaBasic and Karda use embedded strings.
- No route tests the required unknown action.
- Action tags differ:
  - PasCard/CardaLog: Claim `0`, Cancel `1`;
  - Karda: Claim `1`, Cancel `2`.

The programme must freeze one of two authorities before implementation:

1. Preferred: one retained dispatching validator per language with Claim, Cancel, and unknown-action rejection.
2. Alternative: retain two independent artifacts and remove the runtime unknown-action requirement. That is a material authority change and requires explicit user approval.

Under the current goal, option 1 is required. Per-language action encodings may differ only through explicit, checked, receipt-bound ABI adapters.

## True-to-form findings

“Same contract” must not force all four languages into one ceremonial mini-language.

- **PasCard:** `canonical_threshold_v2.pascard` and `canonical_recovery_vault.pascard` are meaningfully Pascal/Wirth-shaped. The small family residual files are useful ports but are not the strongest language-form evidence.
- **AdaBasic:** the files under `examples/adabasic/identity/` use structured `CONTRACT`, typed parameters, loops, and validators. They are more representative than the short `PROGRAM REQUIRE` family ports.
- **CardaLog:** the family ports use predicates and facts but remain privileged `:- residual_sc` routes. The selected native `payment_forbid.clog` explicitly says it is a residual NAF stand-in and has no general rule/variable lowering. It is honest, but weak as the final “true CardaLog” showcase.
- **Karda:** the family ports are short residual directives. The selected native `schema_constraint.karda` parses `SCHEMA`, but the source itself says that the schema header and constraint label are residual-irrelevant; the compiled behavior is a legacy table sum. This is not strong evidence for the intended typed array language.

The native-showcase column should remain intentionally different across languages, but CardaLog and Karda need either stronger idiomatic public samples or a narrower claim that matches what is really compiled.

## Exact promotion plan

### 1. Close prerequisites first

Do not promote any matrix row until the accepted prerequisite stack is complete:

- clean-room typed receipt authority R1–R5;
- shared S-02 canonical Spending `ScriptInfo` validation;
- PasCard, AdaBasic, CardaLog, and Karda P0/P1 repairs;
- CardaLog L-C3 where its native showcase depends on it;
- Karda K2 where common retained eval/cost depends on it;
- recursive public driver D1–D3;
- fresh cleared-context Sol xhigh review of the integrated prerequisite stack.

Current candidate or timed-out lanes are not acceptance.

### 2. Freeze a machine-readable semantic authority

Before changing examples, define for each common family:

- spec ID and version;
- component table and canonical digest;
- exact selected source path and source SHA-256 for every language;
- purpose `Spending`;
- symbolic vector schema;
- constants and bounds;
- expected outcomes;
- per-language ABI adapter and inverse/check rule;
- one exact public parser/checker/IR/backend route;
- artifact profile and receipt profile.

No source implementation should begin before its row is approved.

### 3. Resolve the policy mismatches

- FC01: remove PasCard’s extra payment condition or explicitly change all four policies with user approval; replace CardaLog’s payout-based flagship with the exact signer-plus-deadline source route.
- FC03: add distinct duplicate and over-bound vectors and prove distinct-count semantics.
- FC05: provide one action-dispatch boundary per language, or request an explicit authority rescope.
- Native showcases: select or create sources that exercise meaningful language-native constructs and are actually lowered, not only parsed as labels.

### 4. Qualify exact checked-in sources

For every cell, prove:

1. the exact checked-in bytes are read;
2. the normal public parser/checker/domain IR/backend consumes them;
3. filename, comment, embedded-string, or internal-canonical substitution fails;
4. every required typed vector runs against the exact retained artifact;
5. only `Success Unit` accepts;
6. actual validator failure rejects;
7. `Unsupported`, non-Unit success, timeout, malformed output, or missing output is an evidence error;
8. one invalid human source produces a stable located diagnostic;
9. the coherent artifact set and typed receipt are same-generation and atomic;
10. serial, eight-worker parallel, clean-rebuild, and same-target race gates pass.

### 5. Promote common contracts atomically by quartet

Recommended order:

1. FC03
2. FC01
3. FC05
4. native-showcase quartet

A common-contract quartet advances only when all four cells pass. One accepted language lane does not change the shared matrix state.

## Required semantic vectors

```text
FC01
- mature-claim-accept
- early-claim-reject
- wrong-claim-reject

FC03
- two-of-three-accept
- one-of-three-reject
- duplicate-signer-reject
- over-bound-input-reject

FC05
- claim-accept
- claim-reject
- cancel-accept
- cancel-reject
- unknown-action-reject

native-showcase
- native-positive
- native-negative
- one located invalid source
```

## Live verification performed

```sh
timeout 1200 nix develop -c make test-language-sample-parity-audit
```

Result: exit 0.

```sh
timeout 1200 nix develop -c make test-language-sample-parity
```

Result: expected exit 2, reporting:

```text
SAMPLE-PARITY-COMPLETENESS-RED
required_cells=16
non_example_cells=16
```

The check listed all sixteen cells as `test-only`.

I also inspected:

- `lode/language-family/FOUR-LANGUAGE-WHOLE-CODE-REMEDIATION-PLAN-2026-08-13.md`
- `lode/language-family/GOAL-FOUR-LANGUAGE-SAME-CONTRACT-PUBLIC-COVERAGE-2026-08-13.md`
- `lode/language-family/SAMPLE-CONTRACT-PARITY.md`
- `test/family/language_sample_parity.json`
- `test/family/test_portfolio.ml`
- `test/family/test_native_identity.ml`
- the FC01/FC03/FC05 specs and all four language ports
- the selected top-level and identity examples
- the CardaLog FC01 plan/lowering source

No files were edited. No commit or push was made.
