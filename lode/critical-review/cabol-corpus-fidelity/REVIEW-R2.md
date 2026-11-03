# REVISE — lane 53, round 2 — reviewer: gpt-6.1-sol

HEAD `6e72fc73d`; reviewed `4ade9710b..6e72fc73d` (12 commits), 2026-11-03. Four BLOCKING translation defects remain. B1/B2/B3/B5 reproduce as fixed; B4 is incomplete because the restored arms introduce false exactness claims and other relation errors remain.

`T` is the takeover directory in the order; `P=T/codex/eq/fidelity-probes/r2g`. Unit filenames and LIMITATIONS below are under `examples/corpus-idiomatic/cardano-2026-08-29/`. Source paths are relative to the pinned `cardano-foundation/cardano-templates/cbc86fc5d5a2/` tree unless stated otherwise. A = rc 0, `(program 1.1.0 (con unit ()))`; R = rc 6, `Evaluation error: Encountered error term`. Every reported CABOL verdict was checked at default and `-O 1`.

## BLOCKING

### R2-B1. CU-006 BID never refunds the previous bidder

`CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol:388`: PLACE-BID ends at line 390 after checking continuation lovelace. `WS-REFUND-IDX` is bound at line 233 but never used.

Pinned `auction/fullstack/scalus/Auction.scala:237-251` requires, when the previous bidder is Some, a nonnegative refund index, the indexed enterprise address of that bidder, and exactly the previous bid in lovelace.

Concrete input `auctions/CU-006.bid-missing-refund-idx-1.arg`: previous bidder B, previous bid 5,000,000; C signs a new bid of 6,000,000; input/output indices 0, refund index -1; validity [0,999], expiration 1000; a correctly funded continuation with the nominated NFT; **no refund output**. Source R at line 241; CABOL A. Default CPU/memory **67683106/216656**; O1 **138506712/512421**.

`bid-refund-short` (4m instead of 5m), `bid-refund-wrong-pkh`, and `bid-refund-staked` also A/A while the source R. Exact enterprise refund and genuine first-bid controls A/A in both. The author's `bid-valid` vector already contains a previous bidder without a refund; it is not a source-valid control.

### R2-B2. CU-005 END checks the last seller output; source checks the first

`CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.cabol:509` overwrites `WS-SELLER-IDX` on every matching seller output; lines 517-523 check the final match. Source `auction/onchain/aiken/validators/auction.ak:217-228` uses `list.head(seller_outputs)`.

`auctions/CU-005.end-first-short-last-paid.arg`: highest bid 5m; item correctly delivered to winner B; no continuation; validity [1001,+inf), expiration 1000; seller A's outputs occur in order **1m, 6m**. Source R; CABOL A. Default **101111663/342015**; O1 **183203587/692908**.

Reversing those seller outputs makes source A and CABOL R: a NONBLOCKING stricter difference from the same selection bug. Both-paid and ordinary sold/unsold controls agree.

### R2-B3. CU-005 BID accepts the wrong continuation datum constructor/arity

CU-005 `.cabol:278-289` reads six positions without validating the complete AuctionDatum shape. Source `auction.ak:127` explicitly performs `expect new_datum: AuctionDatum = out_datum_data`; the type at lines 21-30 has constructor 0 and six fields.

Starting with a valid first bid, `auctions/CU-005.bid-new-datum-tag1.arg` changes only the continuation payload constructor to 1. `bid-new-datum-extra-field.arg` instead appends a seventh field, `I 77`. Both preserve the valid InlineDatum wrapper and all original field values. Source R at the typed expectation; CABOL A/A for both. Default **72542470/218382**; O1 **145142977/523877**.

### R2-B4. CU-018 DEPOSIT replaces raw datum equality with four field comparisons

`CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.cabol:323-348` compares four decoded fields. Source `escrow/fullstack/scalus/EscrowValidator.scala:105` requires **`inlineData === receivedData`**, whole-Data equality.

`escrow_vault/CU-018.deposit-new-datum-tag1.arg` changes a valid continuation Config from `Constr 0 [seller,buyer,10000000,2000000]` to constructor 1. `deposit-new-datum-extra-field.arg` appends `I 77` instead. The buyer signs; contract input has 2m lovelace and continuation 12m; all other legs remain satisfied. Source R; CABOL A/A. Default **84426356/279191**; O1 **156698332/587841**.

These are legal arbitrary inline Data outputs. This defect does not depend on deployment placeholders, open lower bounds, or uncertain Scalus typed decoding: the source directly compares raw Data. Use whole-Data equality.

For all four findings, exact ScriptContexts and complete commands/stdout/stderr are in the named `.arg` and corresponding `.{default,o1}.eval.json` files.

## Round-1 closure

Reran **35 contexts at both levels**, plus six direct executions of the freezer's pinned compiled blueprint:

| Item | Result |
|---|---|
| B1 CU-046 | Before(100)/[0,100), After(100)/(100,+inf), After(100)/(99,+inf) now R/R; adjacent source-valid controls A/A. All six blueprint bound comparisons agree. |
| B2 CU-204 | Open-at-deadline CLAIM now R/R; closed valid CLAIM/CANCEL controls A/A; early/late/wrong-signer controls R/R. |
| B3 CU-028 | Wrong-staking and decoy-empty-hash JOIN now R/R; valid JOIN A/A; unsigned/wrong-signer R/R. |
| B4 documentation | Original highlighted contradictions were edited, but current exactness/net-relation claims remain false; see below. |
| B5 CU-017 | Initiation/Cancel valid A/A; unsigned, wrong signer, continuation, second same-address input, missing own input and hashed input datum R/R. |

Evidence: `P/r1-*.eval.json`. The replayed freezer Flat bytes exactly match the compiledCode payload from its own pinned `contracts/freezer/plutus.json`.

The controller's finite-open-lower-bound ruling is respected: no such synthetic corner is counted as a wrong acceptance. VALUE SPACES remains unchanged.

## New rung-(a) arms: source legs and representative classes

Leg-by-leg conclusions:

- **CU-005 BID:** own outref, one full-address continuation, time fence, higher bid, bidder signature, seller/policy/name/expiration preservation, input/output policy presence, exact enterprise refund and ADA nondecrease are represented. Typed continuation shape fails R2-B3. **END:** expiry, no continuation, exactly one policy-bearing output, enterprise item recipient, unsold seller signature and sold seller payment are represented; first-output selection fails R2-B2.
- **CU-006 BID:** own identity/input index, script credential, inline input, time, signer, seller inequality, strict bid increase, indexed enterprise continuation, updated fields, NFT quantity 1 and ADA floor are represented. Previous-bid refund is entirely absent, R2-B1.
- **CU-017 Initiation/Cancel:** own outref, exactly one input/no output at its full address, inline Initiation datum and initiator pubkey signature match `escrow.ak:95-104`. No new wrong acceptance found.
- **CU-018:** shared own-input resolution and same-payment-credential input ADA sum match. DEPOSIT's buyer signature, contract/buyer output counts, unfunded balance and exact funded ADA match; raw datum equality fails R2-B4. PAY/REFUND funding, party-output presence, signer and exact party ADA sums match the checked source legs.
- **CU-028 JOIN:** own outref, exactly one whole-address continuation, own ADA doubled, inline state, old player absent/new player present and signed, owner/deadline preservation and rational cross multiplication match the checked source legs.
- **CU-039 WITHDRAW/CANCEL:** own outref, full-address ADA conservation and owner signature match on configured datum-carrying invocations. WITHDRAW additionally checks every datum-bearing continuation's inline lock time against validity start. Datum-less invocations remain stricter as documented.

The following summarizes evaluated classes; a paired A/A or R/R means **source/CABOL**, with both CABOL optimization levels agreeing. Full per-context matrices and source-line citations are in `auctions/REPORT.md` and `results.json` (55 contexts), `escrow_vault/matrix.md` (54), and `main/matrix.md` (28).

| Arm | Multiple inputs / missing or repeated outputs | Values / policy-name identity | Datum / staking / integer boundaries |
|---|---|---|---|
| CU-005 BID | Extra script input A/A; missing/two continuations R/R | Extra assets and other name under nominated policy A/A; same name under wrong policy R/R | Hashed continuation/wrong staking R/R; malformed payload R/A; equal bid R/R, 2^100 bid A/A; closed upper 999 A/A, 1000 R/R |
| CU-005 END | Extra input A/A; missing/two item outputs or missing seller R/R; repeated seller order yields R/A or A/R | Extra assets/other name under nominated policy A/A; wrong policy R/R | Hashed payout A/A; staked winner R/R; closed lower equal expiry R/R |
| CU-006 BID | Extra script input and second continuation A/A, since source selects by index; missing indexed continuation R/R | Extra assets A/A; wrong policy or wrong name for nominated NFT R/R | Hashed continuation R/R; staked input A/A, staked continuation R/R; non-increasing bid R/R; upper closed 999/1000 and open 1000/1001 produce A/R/A/R in both |
| CU-017 Initiation/Cancel | Other-address/different-stake input A/A; second exact-address input R/R; exact-address output R/R; different-stake or repeated party payouts A/A | Extra assets, including identical token names under two policies, A/A; amounts are unused | Hashed input R/R; staked initiator A/A, script initiator R/R; no value/time boundary leg |
| CU-018 DEPOSIT | Increased contract balance R/R; split same-credential inputs preserving sum A/A; missing/repeated required outputs R/R | Extra assets and same names under two policies A/A; 10^19 ADA arithmetic A/A when equations hold | Resolved hashed own datum A/A; hashed continuation R/R; changed raw datum R/A; staked party/continuation A/A |
| CU-018 PAY | Increased contract balance R/R; split inputs preserving sum A/A; missing party or duplicated overpaying output R/R | Extra assets/two policies A/A; 10^19 matching sums A/A | Resolved hashed own datum and staked party output A/A; output datum unused |
| CU-018 REFUND | Increased contract balance R/R; split inputs preserving sum A/A; missing party or duplicated overpaying output R/R | Extra assets/two policies A/A; 10^19 matching sums A/A | Resolved hashed own datum and staked party output A/A; output datum unused |
| CU-028 JOIN | Extra same-address input A/A; missing/two continuations R/R | Extra assets/two policies A/A; doubled 0, 1, 2^63 and 2^100 A/A | Hashed continuation/wrong stake R/R; matching stake pointer A/A; equivalent rational A/A, different rational R/R; >2^100 cross products A/A when equal |
| CU-039 WITHDRAW | Extra input A/A; split return outputs A/A; missing/duplicated overpaying outputs R/R | Extra assets/two policies A/A; 10^19 conservation A/A | Wrong stake/hashed continuation R/R; absent spending datum A/R; lower 100 vs lock 99/100/101 gives A/R/R in both |
| CU-039 CANCEL | Extra input A/A; split return outputs A/A; missing/duplicated overpaying outputs R/R | Extra assets/two policies A/A; 10^19 conservation A/A | Wrong stake R/R; hashed continuation A/A; absent spending datum A/R; no time leg |

Replayed all 69 supplied author contexts too. Their ordinary negative controls pass, but passing them does not cover the counterexamples above. Malformed Scalus case-class encodings are not additional findings where derived decoder/equality behavior was not established.

## NONBLOCKING: fail-closed arms and capability claims

| Arm | Assessment of named blocking legs |
|---|---|
| CU-006 END | Fully expressible with the demonstrated primitives. Inner token maps can be bound as `MAP-OF BYTESTRING TO INTEGER` and folded with `PERFORM VARYING`; source token-name sums do not require a missing feature. Other legs have existing index/address/datum/value/signature/time constructs. Reject-all is stricter. |
| CU-019 CreateProduct | Claimed list-membership block is false: NULL-LIST/HEAD-LIST/TAIL-LIST plus data-equals work, including late hits. External owner/marker identities remain a separate carrier restriction under the cited FAM-2/CBL-41 policy. Reject-all remains safe. |
| CU-037 INIT/UPDATE | Author already admits hashing/index encoding and remaining legs are expressible but deferred. UPDATE fits the spending boundary. INIT needs a minting entry, which this spending-only artifact excludes. |
| CU-037 MINT/SPEND | Claimed Script-withdrawal-membership block is false. Split `LIST-DATA(hash)` and `CONSTR-DATA(1, fields)` into two MOVE statements, then use `count-tx-withdrawals-at-credential`. MINT remains excluded structurally by the chosen spending-only boundary. |
| CU-038 Call/Upgrade | Named arbitrary-key-enumeration and Script-membership blocks are false. Nested policy/token map walks and keyed comparisons in both directions can express extensional Value equality; credential construction plus the count probe expresses withdrawal membership. A complete replacement arm was not executed here. |
| CU-207 Withdraw | Keep fail-closed under the binding placeholder decision. Value/output/datum primitives exist, but this review does not invent or replace the deployment policy identities. |

`closed_docs/probe.py` completed six compilations and 42 evaluations. Script withdrawal present: A/A; missing or same-hash PubKey credential: R/R. List late hit: A/A; missing: R/R. Arbitrary new token names summing to 3: A/A; sum 4: R/R. These are executable primitive demonstrations, not completed translations of every closed arm.

## Net-relation corrections

- **CU-005** LIMITATIONS:25-28 and report: BID/END are not exact. BID has R2-B3; END differs in both directions through seller-output ordering.
- **CU-006** LIMITATIONS:37,43 and report: BID is not exact because refunds are omitted. END/mint rejection is strengthening. Line 41's live END seller-signature description is stale; END unconditionally rejects. Rejecting minting cannot itself establish incomparability.
- **CU-018** LIMITATIONS:27 incorrectly claims the datum tag is compared; line 29 and the report's all-arms-exact claim fail R2-B4. PAY/REFUND showed no discrepancy in the sampled classes.
- **CU-017/CU-028/CU-039** relation statements match the checked restored policies, subject to their disclosed boundary/configuration restrictions and the limits below.
- **CU-019/CU-037/CU-038/CU-207** reject-all stronger statements match executable arms. Capability explanations need the corrections above. CU-038 LIMITATIONS:36 still describes a rung-a Upgrade/rung-b Call split; both reject.
- **CU-046** LIMITATIONS:12's alleged weaker non-Void-redeemer corner is false for the authoritative blueprint: replacing only the valid Before control's redeemer with `I 77` makes **both source and CABOL accept**. Source CPU/memory 33132141/126582; CABOL default 14133381/58818, O1 43553511/168838. Thus the report's “neither uniformly weaker nor stronger” is unsupported by that corner. Line 13 also labels rejection of a source-accepted class “weaker,” reversing the relation. Supported composite-arm differences are strengthening.
- **CU-204** checked time/signature verdicts agree. LIMITATIONS:24's “neither weaker nor stronger” should say equal if exactness is intended.

## Commands, pins and limits

Executed through `T/bin/heavy.sh`: `review.py regression`, `review.py author`, `main_checks.py`, `freezer_shape.py`, `auctions/probe.py`, `escrow_vault/probe.py`, and `closed_docs/probe.py`, all under P with TMPDIR there. All completed successfully. Frozen compiler MD5 remains `60e1b28137c6bdf405e25921385e8ca5`. Reused earlier successful HEAD compilation evidence; main regression artifacts were verified byte-identical to the supplied final artifacts.

Exact single-finding replays, with T set to the supplied takeover path:

```sh
P="$T/codex/eq/fidelity-probes/r2g"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
replay() {
  "$T/bin/heavy.sh" fidelity-r2-replay "$PLUC" --costs-stdout --timeout 25 \
    "$T/fidelity/r2/$1.final.$2.uplc" --arg "$(cat "$P/$3.arg")"
}
replay CU-006 default auctions/CU-006.bid-missing-refund-idx-1
replay CU-005 default auctions/CU-005.end-first-short-last-paid
replay CU-005 default auctions/CU-005.bid-new-datum-tag1
replay CU-018 default escrow_vault/CU-018.deposit-new-datum-extra-field
# Each returns rc 0 and unit; replace default with o1 for the same verdict.
```

Coverage has 775 rows before/after, exactly **11 changed CABOL rows**, and only artifact_sha256/note/revision edits. Those paths exactly equal the 11 changed `.cabol` files; all 11 artifact hashes match. All 12 inspected source-header hashes, including unchanged CU-207, match pinned source bytes. Evidence: `closed_docs/coverage-diff.json`, `closed_docs/source-pins.json`, `source-pins-r2.json`.

```sh
git diff --numstat 4ade9710b..6e72fc73d -- \
  'src/midnight*' test/golden/midnight 'examples/midnight*' \
  '*.compact' test/family/locked_fc01
```

Output empty. Protected paths are unchanged.

Source verdicts follow pinned code except CU-046, whose pinned blueprint was executed directly. No original-language compiler or broad repository suite was run. CU-005's imported vodka time helper is not vendored in the pin: CABOL accepts an open upper endpoint equal to expiration, but the helper's closure semantics cannot be established from its caller's comment alone; this remains unverified, not an additional blocking claim. CU-018's missing imported Utils implementation similarly limits independent helper verification; its raw-Data-equality counterexample is independent of that uncertainty. Large-integer success does not substantiate the documents' claimed COMP-5 overflow.

No repository files were written, no commits were made, and `git status --short` is empty. All launched processes completed; no reviewer background processes remain.
