# Karda FC07 exact datum-shape cleared review

**Reviewer:** independent GPT-5.6-sol xhigh review agent

**Base:** `0a195d3ef`

**Candidate:** `5c01f0765`

**Tree:** `830c0199194c252fa64a3035cce7cb36d7899e59`

**Verdict:** **APPROVE** — no correctness finding.

## Reviewed boundary

- The runtime schema derives constructor tag `0`, exact declaration arity,
  and ordered ledger element types from the declared record.
- Equal structural aliases deduplicate to one guard. A later incompatible
  datum cast fails with located `KARD-E2615`; it does not compile into an
  always-reject artifact.
- One exact datum-shape guard wraps all field projections.
- The complete MAX8 signatory check runs before membership, so a ninth entry
  rejects whether the beneficiary is first or last.
- One compiled public artifact covers the correct shape, wrong tag, absent,
  zero/extra fields, exact FC01 and FC05 datum shapes, purpose mismatch, MAX8,
  and both MAX8+1 orders.
- No FC07, Gift, path, filename, source, hash, or declared-record-name
  dispatch exists. Redeemer narrowing is unchanged.
- `narrowing_impl` remains private. No `.mli`, public type, or public variant
  changed.

The reviewer also ran two direct schema probes. Identical
`PaymentKeyHash`/`PubKeyHash` aliases compile. A same-arity alias with reversed
field types fails at line 8 with `KARD-E2615`.

## Exact evidence

```text
focused FC07                                                     1/1 PASS
narrowing aliases and general routes                            25/25 PASS
FC05/FC06                                                        9/9 PASS
dune build @install                                                   PASS
installed clients                                                8/8, 2/2 PASS
git diff --check 0a195d3ef..5c01f0765                               PASS
```

`make test-karda` retains one proved base failure: the public-profile test
still tries to mutate absent `["ben"]`. `make test-family-portfolio` remains
25/27 because CardaLog grammar and PasCard FC07 shape are separate integration
lanes. The candidate adds neither failure. Karda now agrees with AdaBasic on
wrong-arity rejection. The stale Karda mutation correction is separately
approval-gated as `KD-06` in `APPROVAL-PACKET.md`.
