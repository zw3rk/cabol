REVISE — HEAD 38082c27d

Reviewer: Codex, independent reviewer; requested model: gpt-6.1-sol.
Scope: `6cef0f4c3..38082c27d`, lane 49 round 4, compiler correctness and translation fidelity.

**BLOCKING B1 — The new flat signer lowering omits the declared datum-record boundary.** `src/pascard/canonical_v2.ml:1802` projects a field with `with_datum_field`; the wrapper at `:1835` checks the context/purpose but never checks the record constructor/arity. The case path does check them at `:1938`.

Concrete reproducer: CU-233 declares `VestingDatum(beneficiary, deadline)` at `CU-233-julc-java-examples.pascard:77`. With the beneficiary signing, all these datums ACCEPT on HEAD and REJECT by check on MAIN CABOL:

- `Constr 99 [B beneficiary, I 2000]`;
- `Constr 0 [B beneficiary]`;
- `Constr 0 [B beneficiary, B #deadbeef]`;
- `Constr 0 [B beneficiary, I 2000, I 7]`.

The wrong-tag and missing-field cases establish the missing shape guard independently of whether unused fields should be decoded eagerly. The source-policy description explicitly requires malformed records to reject. The missing-field accept also reproduces at `-O 1`. Restore the declared record boundary for flat datum signers and add these rejection cases.

Reproduction conventions: `P=T/codex/eq/paswp-probes/r3g`; `PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. All referenced UPLC files were freshly compiled from the specified frozen HEAD/MAIN executables. For example:

```sh
"$PLUC" --costs-stdout "$P/CU233.pascard.uplc" \
  --arg "(con data $(cat "$P/abi-233-missing-deadline.data"))"
```

Output: exit 0, `(program 1.1.0 (con unit ()))`, CPU 9433094, memory 30455. Substituting `CU233.cabol.uplc` exits 6 with `Evaluation error: Encountered error term`. The O1 PasCard artifact also exits 0, CPU 21101560, memory 77996.

**BLOCKING B2 — Newly executable corpus translations accept source-policy rejects.** These omissions mostly predate WP2 in the PasCard text; admitting the bodies now makes them executable. The compiler often faithfully implements that reduced text. Nevertheless, the review order explicitly makes source-rejected accepts blocking. Disclosing a fail-open translation in PAS-36 does not establish source fidelity.

Concrete counterexamples, using the command above with the corresponding artifact/input names:

| Input under `P` | HEAD PasCard / MAIN CABOL | Missing source-policy condition and location |
|---|---|---|
| `source-058-mismatch.data`, CU058 artifacts | ACCEPT / reject-check | Beneficiary signs, datum owner is beneficiary, redeemer supplies another owner hash. The matching-payload control ACCEPTS on both. The equality conjunct is absent from `CU-058-adasouls-cardano-evm-bridge.pascard:57`. |
| `source-011-tag0-no-growth-no-donor.data` | ACCEPT / reject-check | Donate with unchanged 100-lovelace pot and no required continuing ledger update. Bare accept at `CU-011-cardano-foundation-template-crowdfund-ai.pascard:84`. |
| `source-092-burn-positive-one.data` | ACCEPT / reject-check | Burn redeemer with an own-policy **+1** mint. The source requires the named token quantity −1; bare Burn at `CU-092-mesh-gift-card.pascard:96`. |
| `source-095-burn-positive-one.data` | ACCEPT / reject-check | RBurn with an own-policy **+1** mint. Source permits only burns; bare RBurn at `CU-095-mesh-nft-minting-machine.pascard:81`. |
| `typed-057-open-bound.data` | ACCEPT / reject-check | Correct datum `[I 1000, B owner]`, owner signs, Cancel, open finite lower endpoint **1000**. FluidSwaps compares the raw endpoint strictly with deadline; PasCard uses effective endpoint 1001. `CU-057-fluidswaps.pascard:109` admits this source reject, as its own policy description acknowledges. |

Each ACCEPT is exit 0/unit; each `reject-check` is exit 6/`Encountered error term`. These are policy differences, not evaluator setup failures. Preserve the approved language compositions; resolve the corpus fidelity defects or their acceptance status without inventing extra source policy. CU-052 and CU-095's mint arm have further omissions detailed below.

**BLOCKING B3 — The omitted sample-parity gate is red.** `test/family/language_sample_parity.json:262` still pins the claim source to 197 bytes; HEAD has 455. The actual command:

```sh
python3 -B scripts/test/family/check_language_sample_parity.py --audit
```

exits 2:

```text
language sample parity audit: ERROR: languages.pascard.inventory_probes[0]: source length does not match live bytes
```

It stops before the build step, so this was read-only. I separately invoked its actual `check_output_policy` logic on frozen HEAD compile stderr: both default and O1 fail the exact policies at `:284` and the O1 counterpart. HEAD emits summary warnings, beginning:

```text
warning: [BE-UPLC-STRUCT-W] summary: DeepNesting x2 (post-opt x1, pre-opt x1); rerun with --verbose for the full list
```

O1 additionally begins with `CPS optimizations: 1 substitutions`. Artifact lengths are 29760 / 132321 versus pinned 29660 / 132221; their pins also need reconciliation. Stderr drift already existed at WP1, whose old source emits W001 plus summary warnings; WP2 additionally changes the pinned source and artifacts. Reconcile the live expectations without bypassing the audit.

F1 passes the focused review. No W001 producer remains in `src/pascard`. Default and O1 probes of undeclared `typo` in SignedBy, paid party, OwnHashIs, WithdrawsFrom, asset policy, asset token, asset party, digest, and set-member slots all exit 1 with located E028 naming `"typo"` and the declare-const remedy. Example:

```text
f1-signer.pascard:5:31: error: [PASC-P5-E028] undeclared identifier "typo" in this PaymentKeyHash slot; declare const typo: PaymentKeyHash = "<56 hex>" (PAS-08)
```

Declared mixed-case const references and equivalent quoted literals compile, accept the declared decoded key, and reject another key. Correctly typed datum signers also retain that behavior. All seven re-spelled example/FC05 files compile and retain positive/negative outcomes with the declared frozen family keys: claim signer/time/payment; recovery Claim/Cancel and unknown action; threshold/count two versus one signer; paid amount; FC05 claim/cancel. The existing named recovery example uses integer redeemers; the general corpus case path uses Constr redeemers. Comments identify the frozen credentials honestly; I found no invented key presented as a source/deployed key.

The 12-unit leg comparison follows. `A` means unit success, `R` means rejection. Comparisons use each translation's ABI where stated; shared-byte disagreement alone is not treated as a compiler defect.

| CU | PasCard policy and independent evaluation | CABOL/source comparison |
|---|---|---|
| 011 | Donate A; Withdraw zero-const signer AND strict deadline: A at 1, R at 0, R wrong signer; Reclaim strict deadline A/R. | CABOL has campaign accounting and donor/continuation policy. PasCard drops those mandatory legs: B2. The declared signer is decoded zero28, not ASCII zeros or the frozen beneficiary. |
| 021 | Guess remains unsatisfiable with its 28-byte digest; correctly ordered `[expiration, owner]` makes Withdraw A, equality R, wrong signer R, bad tag R. | CABOL relocates an additional 32-byte secret into its datum. With its proper `[secret, expiration, owner]` ABI, CABOL also gives A/R/R on refund. The author's fixture failures do not establish that this arm lacks an accept. |
| 029 | Datum receiver signer A; wrong signer and nonspending R. | CABOL uses a fixed deferred receiver placeholder, PasCard relocates it to datum. Same membership leg, different parameter/trust model; no direct same-byte equivalence. |
| 046 | Datum owner signer A; wrong signer/nonspending R. | CABOL actually models a MultisigScript tree plus opaque data, not a fixed receiver placeholder. Its Signature-leaf ABI gives A/R when adapted. PasCard coarsens that leaf and omits other tree forms. |
| 052 | Empty-payload RefInput and OutputIndex A; unknown tag/nonminting R. Adding the source's index payload rejects. | Source requires withdrawal invocation, registry proof and custody; CABOL fails closed. Empty-field accepts are not source-valid proof vectors. This is an ABI/policy gap, not evidence of registry-policy fidelity. |
| 057 | Claim rejects; correct `[deadline, owner]` gives Cancel A, closed equality R, wrong signer R, unknown tag R. | Source Claim additionally verifies external ECDSA; digest placeholder keeps this arm dead. Cancel's open-endpoint divergence is B2. CABOL retains crypto and fixed deferred parameters; original shared fixtures cannot compare its refund parameterization. |
| 058 | Owner signer A/R; nonspending R. | CABOL preserves the redeemer-owner equality too. Matching payload A/A, mismatching payload A/R: B2. |
| 063 | Correct three-field datum plus both datum key and zero28 signer A; removing either signer R. | CABOL/source require ephemeral-key derivation, validity fence and Groth16. CABOL rejects these proofless contexts. The zero-key witness is synthetic and not a deployable credential; this checks preservation of both spelled legs, not attainable zkLogin authorization. |
| 092 | Mint authority AND singleton +1 A; absent authority R; quantity 2 R; wrong purpose/tag R; bare Burn A. | CABOL additionally pins token name; source Burn requires −1 and name. Positive-mint Burn is B2. |
| 095 | Singleton +1 A; quantity 2/empty mint R; wrong purpose/tag R; bare RBurn A. | Source RMint also requires oracle input/datum and derived serial name; CABOL explicitly refuses unverifiable proof. Source RBurn prohibits positive mint: B2. |
| 116 | Datum signer A; wrong signer/nonspending R. | PasCard selects Spending; CABOL selects Minting and checks trusted-token conservation/output authorization. Source Spending also has shared output constraints absent here. Their roles/policies differ; the register's blanket “placeholder receiver” explanation is incorrect. |
| 233 | Beneficiary signer A; wrong signer/nonspending R; no deadline predicate is present or needed. | CABOL agrees on properly shaped positive/negative data; malformed record accepts expose B1. The source's deadline helper is dead code. |

**NONBLOCKING N1 — All eight questioned refusals are unfinished approved scope.** Frozen HEAD returns located E022 for each. None needs a new predicate leg:

| CU / refusal line in its `.pascard` | Existing legs still needing composition |
|---|---|
| 041:52 | SignedBy(beneficiary) + strict StartsAfter(lockUntil). |
| 042:72 | SignedBy(beneficiary) + strict StartsAfter(startTimestamp). |
| 050:109 | SignedBy(owner) + inclusive StartsAtOrAfter(for_how_long). |
| 154:85 | SignedBy(owner) + two inclusive StartsAtOrAfter(tranche dates). The extra leg is another already sanctioned validity leg. |
| 164:86 | SignedBy(beneficiary) + strict StartsAfter(startTimestamp). |
| 208:64 | SignedBy(beneficiary) + strict StartsAfter(lockUntil). |
| 211:75 | SignedBy(beneficiary) + strict StartsAfter(start). |
| 053:61 | Minting case: authority + singleton mint; signer + singleton mint; signer. PAS-11's amended text at `sections/pascard.md:1238` expressly keeps minting SignedBy lattice-sanctioned. Purpose-compatible composition remains unfinished. |

Field spelling is not a new semantic leg. These safe refusals are nonblocking, but PAS-36's DON'T row at `:1678` and the DONE report must not classify them as outside the approved composition scope.

**NONBLOCKING N2 — Evidence and test-coverage qualifications.** I reproduced all ten sampled rows of `vectors_final.tsv`: CU011 withdraw A/bound R; CU021 malformed-fixture R; CU029 wrong-key R; CU052 RefInput A; CU057 malformed Cancel R; CU063 malformed datum R; CU092 missing-authority R; CABOL CU095 mint R; CABOL CU233 A. All matched. All 24 freshly compiled default corpus artifacts are byte-identical to the retained artifacts. The two frozen FC05 positives also reproduce, with their leg-specific negatives.

The 89 rows are truthful outcomes, but evaluator faults on wrongly ordered/short datums do not test the intended policy. Correct datums produce accepts for CU021, CU057 and CU063, contradicting the report's fixture-based “untestable/no accept” conclusions. Keep these corrected vectors and B1/B2 counterexamples.

The T8 teaching-atom expectation changes are authorized. Runtime negative checks, traversal bounds, and cleanup/timeout assertions were not relaxed in the inspected diff. However, “nothing else weakened” would be too strong: `test_undeclared_ident_atoms.ml:173`, `:186`, `:442` replace “no warnings” with “no E028”, allowing arbitrary warnings; retain a targeted surface-warning assertion. `test_flagship_envelope.ml:330` and `:344` now expect size-ceiling exceedances (647>600 and 653>620) instead of Within_ceiling. This is honest regression reporting, not proof that the former envelopes still pass. Legacy formatter/file-route checks also move to the current v2 route as the fixtures gain const declarations.

Protected paths are unchanged: the requested `git diff --name-only` filters for `src/midnight*`, `test/golden/midnight`, `examples/midnight*`, `*.compact`, and `test/family/locked_fc01` return no paths.

Execution/evidence: `review_probes.py`, `f1_probes.py`, `additional_probes.py`, `final_probes.py`, and `cabol_adapted.py` under P contain the exact compilation/evaluation commands; individual stdout/stderr and Data inputs are retained there. Each batch ran synchronously through `T/bin/heavy.sh`, with TMPDIR=P and bounded subprocesses. HEAD executable MD5 is `29b6ed2e590578863d9ed3b1205cdc77`. No repository files changed; final git status is clean; no background processes remain from this review.

Limit: original-policy comparisons use the pinned in-tree source-policy descriptions and CABOL translations. Attempts to retrieve pinned upstream originals failed (web cache miss / unavailable DNS), so this is not an independent revalidation of upstream source hashes. No full Dune suite, judge campaign, or upstream compiler was rerun. B1 and the live gate failure independently require REVISE.
