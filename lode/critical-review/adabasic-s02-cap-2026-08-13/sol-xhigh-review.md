# AdaBasic post-S-02 baseline and cap review

## Verdicts

- Baseline commit `20a19e409c3e533ddb3be77bffa1bf173612f906`: **FAIL as a complete accepted commit**
- FC01/FC03 numeric baseline hunks: **PASS**
- FC05 public-name delta itself: **PASS**
- FC05 complete source-map evidence claim: **FAIL**
- 400-byte Flat/double-CBOR gates: **RECALIBRATE**
- Recommended common ceiling: **480 bytes**
- Exact mathematical minimum that preserves the former absolute headroom: **476 bytes**

The commit contains truthful baseline changes. It is not independently acceptable yet because the full AdaBasic gate is red and its manager review makes a false broad claim that no private generated binder was added.

## Findings

### 1. The FC01 and FC03 updates are truthful

The three corrected independent runs are stable:

| Case | CPU | Memory | Fingerprint | Runs |
|---|---:|---:|---|---|
| FC01 | 14,725,853 | 57,687 | `74248ccedd85224b8877eca8e9a29d30` | 3 identical |
| FC03 | 29,560,977 | 124,661 | `caab9cb9ea845774ee517df416e95a2b` | 3 identical |

They remain below the existing independent ceilings:

- FC01: 20,000,000 CPU / 100,000 memory
- FC03: 40,000,000 CPU / 200,000 memory

The stale and ±1 mutation controls reject. These two hunks can be retained unchanged.

The FC01 comment still attributes the cost change to S-01. This refresh is for the S-02 stack. Correct that comment during repair.

### 2. The public FC05 name removal is real, not theatrical

The public generated-name set changes from 77 to 74:

- 73 names remain common.
- Four `shape_script_context_*` mappings disappear.
- One `signer/redeemer_0` mapping appears.

This matches the source architecture. S-02 replaces repeated outer ScriptContext list-shape operations with one shared closed gate. The removed names described operations that no longer occur at that public use site. The new redeemer mapping records the field now passed through the gate callback.

The semantic inventory remains intact:

- loop
- projection
- filter
- sum
- accumulator-use, honestly unemitted
- threshold
- overflow
- signer
- validity
- accept

Claim and Cancel strict outcomes, malformed-context controls, artifact identity, and source-map span checks remain live. I found no evidence that the four-name removal hides semantic loss.

### 3. The complete source-map claim is false

The work order requires that no private generated binder be added. The manager review states:

> No semantic site vanished, no private generated binder was added.

That statement is contradicted by the emitted Source Map v3.

I compiled the same canonical Claim route before and after S-02 and decoded the five-field named mapping segments. The result is:

| Mapping class | Before | After |
|---|---:|---:|
| Named segments | 324 | 368 |
| Unique mapped names | 109 | 122 |
| Public `a4g_…` names | 77 | 74 |
| Existing raw-private `a4g[^_]…` names | 6 | 6 |
| Plain S-02 gate binders | 0 | 16 |

The new mapped private gate binders are:

```text
a0 a1 a2 a3 a4 a5 a6 a7 a8 a9
a17 a18 a19 a20 a21 a22
```

They are real named mapping references, not unused entries retained in the JSON `names` array. They map to the signer source span.

The current test misses them because its classifier has only:

- `a4g_…` → public
- `a4g[^_]…` → private
- everything else → `other`

The `other` class is never exhaustively checked. See `test_a4g_fc05_residual.ml:833-856`.

This is not evidence of semantic loss. It is an evidence-classification hole. It also means the current absolute “no private binder added” gate is too broad: six private low-level mappings already existed before S-02. The safety property that matters is:

- internal names must never count as public semantic evidence;
- every mapped name must belong to an exact reviewed class;
- public and semantic mappings must not disappear;
- private names must be deterministic, collision-safe, and mutation-sensitive.

Replacing the impossible broad rule with that exhaustive partition preserves the actual safety property and makes the evidence stronger.

### 4. The 400-byte limits are performance envelopes, not semantic limits

The limits were introduced by `7db5f4b5` in `test_a1b_contract_cost.ml:95-109`. I found:

- no Cardano or ledger rule tied to 400 bytes;
- no ADR declaring 400 a deployment or semantic maximum;
- no parser theorem or runtime invariant associated with 400;
- only an ordinary `value <= ceiling` regression assertion.

More decisively, `Basic_pluc_measurement.flat_measure` only checks that:

- `pluc --echo --output-format flat` exits zero;
- stdout is nonempty.

It does not parse or validate the returned Flat bytes. Double-CBOR is then constructed mechanically from those raw bytes. Therefore neither `<= 400` assertion proves semantic correctness or deployability.

These are useful release-performance regression gates. They should remain, but they must be recalibrated after mandatory S-02 validation.

### 5. The public route, not the short fixture policy, is authoritative

The direct FC05 test uses the short byte string `"custodian"` and measures:

```text
raw Flat 388
double-CBOR 394
```

The public A1b route enforces a real 28-byte `PaymentKeyHash` and measures:

```text
raw Flat 407
double-CBOR 413
```

The difference is policy literal size, not checkout-path rendering. I ran the post-S-02 public route with relative and two different absolute source paths. Pretty, compact, Flat, double-CBOR, fingerprint, and cost stayed identical; only the source-map byte count changed with the filename.

Independent pre-S-02 characterization of the same public route produced:

```text
raw Flat 331
double-CBOR 337
CPU 9,759,369
memory 38,435
```

Post-S-02 produces:

```text
raw Flat 407
double-CBOR 413
CPU 12,148,334
memory 47,894
```

The mandatory gate adds exactly 76 bytes to both serialized forms.

### 6. Why 480 is the smallest practical replacement

The former headroom was:

- raw: `400 - 331 = 69`
- double-CBOR: `400 - 337 = 63`

Preserving those absolute regression margins after S-02 requires:

- raw: `407 + 69 = 476`
- double-CBOR: `413 + 63 = 476`

Thus **476** is the exact smallest common ceiling with the former absolute margin.

Use **480** as the reviewed product ceiling. It is the smallest round multiple of ten that preserves both former margins:

- raw margin: 73 bytes
- double-CBOR margin: 67 bytes

A 470-byte cap would reduce both old margins. A 500-byte cap is defensible but unnecessarily loose.

The cap must be paired with exact current measurements. A ceiling alone is too weak.

## Scoped repair work order

```markdown
# WORK ORDER — AdaBasic S-02 baseline R2 and Cancel size-envelope recalibration

Base: ec69dc4b12c4da4b2279d768524f404c568cc2fa
Input candidate: 20a19e409c3e533ddb3be77bffa1bf173612f906
Frontend law: Luna middle-manager -> actual GLM implementer.
No source/compiler/evaluator changes. No push.

ACL:
- test/adabasic/test_a4h_fc01_live.ml
- test/adabasic/test_a4g_fc03_live.ml
- test/adabasic/test_a4g_fc05_residual.ml
- test/adabasic/test_a1b_contract_cost.ml

1. Retain the accepted FC01 and FC03 exact CPU/memory changes.
   Correct the stale S-01 explanatory comment to S-02.

2. Retain the public FC05 delta:
   - remove only the four shape_script_context_* public names;
   - add only signer/redeemer_0;
   - retain all semantic sites and exact spans.

3. Replace the incomplete Source Map classifier with an exhaustive partition
   over Source_map_v3.decode.named_mappings:
   - exact public generated-use mappings;
   - exact pre-existing raw-private mappings;
   - exact S-02 gate-private mappings;
   - exact reviewed non-generated mappings;
   - reject every unclassified mapping.

   S-02 gate-private names must not appear in generated_use_names,
   generated_use_locations, semantic-site evidence, or the public-name set.

   Required negatives:
   - add an unclassified private name;
   - rename an aN binder into the public a4g_ namespace;
   - remove redeemer_0;
   - restore one retired shape_script_context_* name;
   - remove a semantic mapping;
   - same-count replacement of a public mapping.

4. Recalibrate the canonical Cancel raw Flat and double-CBOR ceilings from
   400 to 480. Use one named reviewed constant shared by the two relevant
   test surfaces where practical.

5. Add the production-sized 28-byte PaymentKeyHash measurement:
   - exact raw Flat = 407;
   - exact double-CBOR = 413;
   - exact double-CBOR bytes equal CIP-57 wrapping of the exact raw bytes;
   - both values <= 480;
   - strict accepted runtime;
   - rejecting runtime remains honestly Uncosted.

   Keep any short-string fixture measurement explicitly labeled as a fixture.
   It must not define the public release envelope.

6. TDD controls:
   - old 400 ceiling is red;
   - stale 331/337 values are red;
   - ±1 exact raw/double values are red;
   - 479 or 480 remains green as applicable to the actual value;
   - mutation of the approved ceiling constant to 481 is rejected by an exact
     approved-envelope assertion;
   - no dynamic expected values.

7. Record raw Flat and validated Flat separately.
   The current flat_measure result is raw external-tool output, not proof of
   validated Flat. Attempt bounded parse validation if supported; otherwise
   record validated Flat as Unavailable with the exact reason. Do not call
   the byte ceiling a semantic-validity gate.

8. Measure three clean serial runs and a parallel/rebuild identity run.
   Record PluC version, fingerprints, pretty/compact/map/raw/double sizes,
   CPU, memory, and strict outcomes.

9. Required bounded gates:
   timeout 1200 nix develop -c make test-adabasic
   timeout 1200 nix develop -c make examples-adabasic
   timeout 1200 nix develop -c make test-family-portfolio
   timeout 1200 nix develop -c make test-family-native-identity
   git diff --check ec69dc4b1..HEAD
   ACL and prohibited-trailer scans

10. Obtain fresh Sol xhigh review of:
    - exhaustive source-map classification;
    - 480-byte envelope derivation;
    - exact 407/413 measurements;
    - strict runtime and malformed-ScriptInfo coverage;
    - unchanged claim boundary.

No P0, P1, parity, public-cell, validated-Flat, or deployment claim.
```

No candidate files were edited. No push was performed.
