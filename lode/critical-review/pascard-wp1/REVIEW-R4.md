REVISE — HEAD cdc03360f — BLOCKING

Reviewer: Codex, independent reviewer (requested model: gpt-6.1-sol).
Scope: `9dfc128d1..cdc03360f`, six commits, PasCard WP2 / lane 49 round 5.

B1 is closed. B2 remains open, and N1 introduces further executable source-policy rejects. The approved compositions themselves work in the tested cases. The defects below concern translation fidelity.

Corpus filenames below are under `examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/`. `P=T/codex/eq/paswp-probes/r4g`. A means exit 0 with `(program 1.1.0 (con unit ()))`; R means exit 6 with `Evaluation error: Encountered error term`, unless stated otherwise.

**BLOCKING B2a — CU-058 still does not enforce owner equality.** `CU-058-adasouls-cardano-evm-bridge.pascard:65-66` requires membership of both keys in the signer list. This does not imply that the keys are equal.

Concrete input `security-058-cosigned-mismatch.data`: datum owner is `82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b`; redeemer field 0 is the distinct `865a8e2ab14d2dc3b6f68e244b03af75c9bdaa6e0d62b8ae57ca0458`; both keys sign. HEAD default/O1: **A/A**. MAIN CABOL: **R**. Matching-owner control accepts; mismatching owner with only the datum owner signing rejects. The co-signed mismatch is well-formed data and violates the source equality. Its disclosure in the header does not satisfy the review's acceptance rule.

**BLOCKING B2b — CU-092 Mint still omits the token-name check.** `CU-092-mesh-gift-card.pascard:95-97` checks authority consumption and singleton +1 quantity but accepts every token name.

Concrete input `security-092-name-01.data`: consume the declared authority reference and mint exactly +1 of own-policy token `#01`. HEAD default/O1: **A/A**; MAIN CABOL, whose configured name is empty: **R**. Changing only the token name to empty gives **A/A** on HEAD and **A** on CABOL (`security-092-name-empty.data`). The pinned source description requires `asset_name == token_name`. This is a well-typed wrong token value, not malformed unread data. The “disclosed accepted class” classification at `sections/pascard.md:1674` does not exempt it.

**BLOCKING N1a — Newly admitted linear-vesting units omit mandatory amount checks.** These counterexamples use well-formed integer redeemer payloads, a beneficiary signature, closed finite bounds, and matching own-input references. HEAD accepts at both default and O1; MAIN CABOL rejects each by check.

| File:line | Concrete input under P | Source-policy rejection |
|---|---|---|
| `CU-042-cardano-foundation-template-vesting-scal.pascard:71-73` | `normalized-042-amount-0.data`: datum [beneficiary,1000,10,5], lower 1001, Action(0) | Requested amount must be positive. |
| `CU-164-plinth-plutarch-comparison-vesting-spend.pascard:85-87` | `normalized-164-amount-999.data`: same schedule, own-input lovelace 5, lower 1001, Release(999) | Releasable amount is 0; declared 999 must equal that amount. |
| `CU-211-pebble-linear-vesting.pascard:74-76` | `normalized-211-amount-999.data`: [beneficiary,1000,2000,30,0], lower 1500, claim(999) | Vested/unclaimed amount is 15, so 999 exceeds the cap. |
| Same CU-211 location | `normalized-211-amount-0.data` | Claim amount must be positive. |

Ignoring these correctly encoded amounts drops security-feeding source checks. The decoding-strictness ruling does not cover this.

**BLOCKING N1b — CU-053 Init accepts without creating the required blacklist state.** `CU-053-cip-113-programmable-tokens-platform.pascard:63-65` checks only authority and singleton mint.

`security-053-init-no-node-output.data` consumes the declared authority reference, mints +1 of the empty-name origin token, supplies no signers, and has **no outputs**. HEAD default/O1: **A/A**; MAIN CABOL: **R**. The source requires the validated origin-node output and its datum/value structure. This uses the artifact's disclosed authority placeholder; it establishes the missing state predicate at evaluator level, not a claim that the placeholder identifies a live UTxO. Preserve the sanctioned compositions, but express the missing source checks or fail the affected arms closed.

Reproduce any finding with this command, substituting the table's unit and input; use `o1` instead of `def` for O1, or `cabol.def` instead of `head.def` for MAIN CABOL:

```sh
P="$T/codex/eq/paswp-probes/r4g"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
"$T/bin/heavy.sh" review-r2-repro "$PLUC" --costs-stdout \
  "$P/CU058.head.def.uplc" \
  --arg "(con data $(cat "$P/security-058-cosigned-mismatch.data"))"
```

Output: exit 0/unit (CPU 16048590, memory 51185). The CABOL substitution exits 6/`Encountered error term`. Every blocking input above likewise produces unit on HEAD and an error-term rejection on CABOL. Individual stdout/stderr are retained in P.

**B1 — closed.** `src/pascard/canonical_v2.ml:1952` now invokes the same tag-0/exact-declared-arity guard as the case path. CU-233, default and O1: well-formed A; Constr 99 R; missing field R (evaluator fault); extra field R. Wrong-kind read signer rejects; wrong-kind unread deadline accepts, as permitted by the binding ruling. Record-less single/double signer programs remain byte-identical to the previous frozen executable at both levels.

**Other B2 results.** Replayed previous-review inputs now reject for CU-011 Donate/Reclaim, CU-052 both proof shapes, CU-092 positive-mint Burn, CU-095 positive-mint RBurn and proofless RMint, and CU-116's previously accepting signer context. CU-046 retains signer A/wrong-key R. CU-063 retains synthetic two-signature A and rejects either missing signature; that is not proof of zkLogin fidelity. CU-058 and CU-092 remain blocked as above.

**NONBLOCKING qualification — “nobody” is not an unconditional rejection.** The 56-zero hex const decodes to an ordinary 28-zero-byte signer operand. Synthetic contexts containing that signer accept CU-011/052/092/095/116. No reviewed change proves that no real key can hash to it; I did not produce such a key. Describe this as an assumed infeasible signer preimage, rather than a literal “can never” guarantee. This qualification is separate from the concrete blocking counterexamples.

**N1 expressed-leg checks — green, full policy fidelity — red.** All seven flat units accept with the signer and bound satisfied, reject the wrong signer, and reject the strict equality boundary or inclusive below-bound case as applicable, at both levels. CU-154 independently rejects either unmet tranche date and accepts once both are met. CU-053's spelled authority, singleton-mint and signer legs decide correctly; all three arms reject under Spending. These results establish the spelled legs, not the omitted source checks. No finding relies on the ruled-out finite OPEN lower-bound corner.

**B3 — changed pins pass focused independent verification.** `parity_recordless.py` validates the full manifest/live source facts/generated view and checks both PasCard inventory probes against the frozen HEAD executable twice: exact stdout/stderr, artifact lengths/SHA-256 and determinism all pass. No output policy was relaxed. The author's full `--audit` success is recorded as `r5-b3-audit3`, rc0, in `T/heavy/queue.log`. I did not rerun that build-invoking command in the read-only worktree.

**Tests/protected paths.** Reviewed the entire `test/` diff. The three re-anchored pins retain exact source-occurrence assertions or replace authorized refusals with accept/below-bound/wrong-key behavior assertions. Focused prebuilt suites, run with scratch working directory and sequential OUnit: datum boundary **7/7**, N1 compositions **12/12**, source occurrences **8/8**, purpose-leg truth **31/31**, all rc0. Their passing tests do not cover the blocking full-policy cases above. Protected Midnight, compact, locked-FC01 and HTML paths are unchanged.

Evidence commands: `T/bin/heavy.sh LABEL python3 -B P/{review,normalize,tranche_leg,init_state,parity_recordless,focused_tests}.py` (each script separately). There were 205 fixed-evaluator calls. Results, inputs, freshly compiled artifacts and output logs are in P. Frozen HEAD executable MD5: `897e83c9929062662ba75695a84bf78e`.

Limit: source-policy comparisons use the pinned in-tree descriptions and CABOL translations; upstream retrieval failed, and upstream source toolchains were not executed. CABOL CU-042/164 deliberately fail closed, so their rejection alone is not evidence of the source equations; those equations/positivity requirements are stated independently above. No full suite or judge campaign was rerun. Repository status remains clean; no review background processes remain.