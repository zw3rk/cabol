Executive verdict

**REVISE.** The broad order is right, but “bank-agnostic infrastructure first” risks building an unvalidated abstraction.

1. Close one end-to-end pilot—bank-01—before generalizing CEK or lift machinery.
2. Separate two obligations: product-at-pin Halt and arbitrary-context→pin semantic congruence. Deep-pin `prop_spec` proves neither.
3. Treat 18/24 as the credible campaign target; 23/24 is only a conditional ceiling. Bank-09 is not near-term.

No Isolation A, pin-only Halt, or cross-preparation identity can count as closure.

## 1. Product-close without Isolation A

For banks 01/04/05/07/08/10, the only honest path is a kernel-checked universal semantic refinement:

1. From the full generated `Obligations` hypotheses, extract every observation the validator makes.
2. Construct a pin belonging to a sufficiently general pin family.
3. Prove the original context and pin are indistinguishable to the product validator.
4. Prove the product residual succeeds at that pin with symbolic leaves.
5. Transfer that success to the original context using the congruence theorem.

Formally, the required seam is:

\[
H(ctx)\to Success(Product(pin(ctx)))\to Success(Product(ctx)).
\]

The second premise must be essential. `H(ctx) → Success(Product(ctx))` followed by mentioning `hPin` is precisely the rejected Isolation-A pattern.

Existing pins must be widened if required. Bank-05’s fixed empty reference inputs and bank-08’s one-account-input shape cannot lift unless those differences are proved unobservable or forced by the full hypotheses.

## 2. Real `pinned_to_original`

A concrete bank-09 type is:

```lean
theorem bank09_pinned_to_original
    (ctx : ScriptContext)
    (h :
      cabolBlasterDiagnostic_twin_bank_can_double_satisfy_withdrawal_hypotheses ctx)
    (hPin :
      isSuccessful
        (applied_bank_09_twin_bank_double_satisfaction_defect.prop
          (bank09DeepPinnedCtx
            (bank09_leaves_of ctx).balBefore
            (bank09_leaves_of ctx).balAfter
            (bank09_leaves_of ctx).withdrawn ctx))) :
    isSuccessful
      (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by
  exact bank09_product_success_congr
    (bank09_hyps_pin_observation_eq ctx h) hPin
```

Required missing lemmas:

- `bank09_hyps_pin_observation_eq`: full hypotheses imply equality of all validator-observable inputs, not merely counts and `balAfter`.
- `bank09_product_success_congr`: product execution respects that observational equality. Ideally prove equality/bisimulation of residual states, then derive `isSuccessful`.
- `bank09_product_at_pin_success`: symbolic-leaf product residual at the pin reaches Halt, proved through bounded CEK cutpoints using the model fact.
- Optional `bank09_prepared_deep_success_iff_product_at_pin`: needed only to reuse `PreparedDeep`.

The existing composed equality supplies only:

```lean
composed.prop leaves = product.prop (pin leaves)
```

It does not connect `applied_bank_09_deep.prop` to either side.

**Kill:** do not pursue the optional cross-preparation lemma if it requires importing/co-hosting a second `#prep_uplc`. Continue with direct product-at-pin CEK reasoning unless a general, independently proved preparation-correctness theorem already exists.

## 3. Bank-09 free-leaf experiments

1. **Multi-declaration semantic CEK cutpoints—first choice.**

   Start at the first state after the measured 9487→7885 peel. Introduce small named state equations around `EqualsData`, `LessThanInteger`, and conditional selection. Use existing frame equations; avoid nested `step` and whole-stack normalization.

   **Kill:** stop a cutpoint after 120 seconds, any stack overflow, or unbounded term growth. Stop the track if two successive cutpoints neither reduce remaining fuel/state size nor expose a symbolic comparison dischargeable by `hModel`.

2. **Observation-boundary audit and congruence slice.**

   Enumerate exactly which `ScriptContext` projections the residual reads after the successful peel. Extend `Bank09Obs`, prove the pin preserves each projection under full hypotheses, then prove congruence for only the peeled continuation.

   **Kill:** stop if the residual observes a field not fixed by hypotheses and not preserved from `base`, or if output cardinality 2-versus-3 changes control flow. That means the current pin family is unsound for universal lifting and must be widened.

Do not change the generator unless both experiments identify the same recurring semantic boundary in at least two residual banks. Generator work then needs its own preprocessing-correctness regression theorem.

## 4. Go/no-go

**No-go for promising 24/24 this campaign.** Bank-09 lacks both symbolic product-at-pin Halt and full observation congruence; P11Close changes neither fact.

- Evidence-based committed target: **18/24**, by closing bank-01 end to end.
- Conditional ceiling without bank-09: **23/24**, only after two banks demonstrate genuinely reusable cutpoints and congruence structure.
- Keep 17/24 if bank-01’s unchanged hypotheses cannot justify its pin morphism or its product-at-pin residual fails the bounded cutpoint gates.

## Ordered campaign

1. Audit bank-01’s product observations against its full hypotheses and pin.
2. Prove bank-01 product-at-pin Halt plus `pinned_to_original`; obtain a fresh Valid receipt.
3. Generalize only cutpoints repeated in a second bank.
4. Attempt structurally justified pins next; defer bank-05/08 until their shape mismatches are resolved formally.
5. Apply the two bank-09 experiments above.
6. Stop at 23/24 unless bank-09 gains both free-leaf Halt and universal congruence.
EXIT:0
