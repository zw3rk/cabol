# CardaLog D123 + CL04 — cleared GPT-5.6-sol xhigh review

**Review date:** 2026-09-02  
**Reviewer:** cleared GPT-5.6-sol xhigh context  
**Base:** `ce064c609ffcab72eb949fe325699fc7a475dede`  
**Head:** `49dba496687b60f2045d2a66247b0d2885e28ebf`  
**Verdict:** **APPROVE**

The response below is preserved verbatim.

---

# APPROVE

Base: `ce064c609ffcab72eb949fe325699fc7a475dede`  
Head: `49dba496687b60f2045d2a66247b0d2885e28ebf`

No blocking CardaLog findings.

## Findings

- H12 remains exact. The approved H12 CardaLog tree is byte-identical to the review base, and the 13-commit range changes no H12-specific file.
  - Canonical nested-Map Value decoding and bag sums remain intact.
  - Exact V3 `3/16/4/2` shapes, Spending gate, and all wrong-purpose refusals remain intact.
  - `max_outputs` performs a complete preflight before summing.
  - Bounds remain required, artifacts remain structurally bounded, and compatibility helpers fail closed.
  - No H12 implementation symbol leaks through the public API.

- D123 is correct.
  - FC00 decodes the exact V3 context and rejects malformed consumed fields.
  - FC01 and FC02 use typed `payment_key_hash` facts containing canonical quoted 56-hex values.
  - Alias relations preserve the exact key binding.
  - Raw teaching atoms are not silently hashed.
  - Unrelated, mistyped, wrong-mode, mismatched, extra, attacker, and malformed-key cases fail closed.
  - Malformed 56-character keys produce located refusals and no artifacts.
  - Frozen FC01, FC02, and FC07 public runtime semantics pass.

- CL04 is correct.
  - Canonical `Syntax` owns FC07.
  - `gift_datum` has exact one-field arity.
  - Spending, datum presence, tag, arity, signer, and wrong-purpose checks fail closed.
  - The full MAX8 signatory preflight occurs before membership.
  - Diagnostics, spans, exit status, empty stdout, and no-artifact behavior are pinned.

- `74d3cd4da` is an approved test correction, not weakening.
  - It changes only tests and test dependencies.
  - It corrects FC01 claim/port/refund, FC02, and FC07 parser codes and spans.
  - It pins H11 `CLOG-E2001` to `2:1–2:13`.
  - Its FC01 mutant changes `From >= Deadline` to `From >= 0`, removes the unused deadline binding, and proves the opposite runtime verdict.

- `shared_signer_count.clog` binds the readable a1/a2/a3 comments to the exact frozen FC03 keys. Independent runtime evaluation produced:
  - none: reject
  - a1: reject
  - a1+a2: accept
  - a1+a2+a3: accept
  - duplicate a1: reject
  - nine signatories: reject

- Public API is unchanged from the exact base.
  - No `.mli` changed.
  - Base and head installed API tests pass the same explicit and inferred-interface digests.
  - Both expose exactly 40 public CMIs and 3 private CMIs.
  - `Cardalog_public_private`, `Canonical_value_cps`, and `Residual_sc_outputs_sum_cps` remain private.

## TDD and repository checks

The range is linear: 13 commits, 13 first-parent commits, no merges.

The clear RED/GREEN pairs are:

- `ec860d0e5` → `aec982770`
- `225378a17` → `1c280e2c0`
- `4c962d4cf` → `4fe1e4a17`, followed by API repair `4dc5d331e`
- `359a3986f` → `49dba4966`

`85c1fbe31` and `c9cef4fe5` co-land hardening tests with their fixes. `692d46ab6` is characterization-only. `74d3cd4da` is the approved oracle correction.

ACL passes: every changed file is under `src/cardalog`, `test/cardalog`, or `examples/cardalog`. No prohibited trailers exist. `git diff --check` passes. The worktree is clean at the exact head.

## Gate results

- D123: 17/17
- CL04/FC07: 3/3
- H12: 7/7
- H11 non-goals: 60/60
- H11 precedence: 6/6
- H11 atomic publication: 2/2
- FC03/FC04 exact bindings: 5/5
- L4 CardaLog public compile: 10/10
- Public-profile atomicity: 15/15
- `make test-cardalog`: pass, including all reported CardaLog groups
- `make examples-cardalog`: all five examples pass
- `dune build @install`: pass
- H11 installed API/client: 2/2
- H12 installed API/client: 3/3
- Native family identity: 4/4
- Four installed L4 profiles: pass

The first direct exact-binding invocation omitted its Dune-provided environment variables. The corrected invocation and the aggregate Dune test both passed 5/5.

## Exact base comparison

- L4 route runner: base and head both fail 8/12 assertions on the identical `source-041` AdaBasic source-length/census mismatch. This is a controller baseline blocker.

- Portfolio:
  - Base: 4 errors and 8 failures.
  - Head: 9 failures and no errors.
  - The CardaLog `FC01 clog +` teaching-atom-versus-named-datum failure is identical.
  - The grammar-census failure is not textually identical. Base misses CardaLog FC07; head correctly owns both FC07 and FC01, while the controller-owned expected list still omits FC01.
  - The head therefore improves compilation coverage but exposes a stale controller oracle and existing cross-language disagreements. This is not a CardaLog repair request because `test/family` is outside the lane ACL.

## Integration handoff

Integrate all 13 commits through exact head `49dba496687b60f2045d2a66247b0d2885e28ebf` over exact base `ce064c609ffcab72eb949fe325699fc7a475dede`.

After integration, the controller should:

1. Refresh the AdaBasic `source-041` census.
2. Update the portfolio grammar census to CardaLog FC01+FC07 ownership.
3. Replace teaching `ben` contexts with the enrolled datum and canonical PKH vectors.
4. Rerun the L4 route runner and portfolio.

This approval covers the CardaLog lane. It does not close the earlier D123 live-composition findings about binary provenance, refreshed source authority, clean-archive identity, retained vector hashes, exact D3 exit `2`, or retained R5 evidence.

No tracked edits, commits, or push were made.
