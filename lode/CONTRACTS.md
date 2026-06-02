# Contract Modelling Roadmap (Stage 4+)

*Drafted 2026-05-20. Roadmap status updated 2026-06-03.*

> Status as of 2026-06-03: ALL roadmap stages shipped. The
> corpus has expanded well past the original draft — 49
> contracts in `examples/complex/` covering AMM, stablecoin,
> auctions, marketplaces, lending, prediction markets, options,
> perps, RWA tranches, compliance, BLS aggregate-sig oracle,
> Cardano-native LST (4-script suite), HTLC, CIP-68 NFT,
> threshold-ed25519 bridge, Conway DRep voting + proposing,
> bonding curve, Hydra channel endgame, flash loan,
> subscription, crowdsale, multisig with rotation, joint
> escrow. See `lode/ROADMAP.md` for forward-looking categories
> still on the table.


The CABOL compiler has shipped a deployable constant-product
AMM (`amm_stage2.cabol`) and a companion LP-token minting
policy. The next strategic question is *which contracts to
model next*, ordered so that each phase produces a working
deliverable while also pushing the compiler past a clear
feature boundary.

This document is the source of truth for that plan. Each phase
has a fixed scope, a list of files to produce, the invariants the
contracts must enforce, and the CABOL features (existing vs.
NEW) it exercises. Implementation lands phase by phase; tasks
are tracked under each.

## Roadmap status (2026-05-23)

All eight phases have a shipped v1. 166/166 pluc-integration
tests pass at O3.

| Phase | Files shipped | Pending v-bumps |
|---|---|---|
| 0.1 | reference-input language surface | — |
| 1   | oracle_feed.cabol , oracle_consumer_demo.cabol , ref_input_test.cabol | positive-path test fixture (post #122 reload) ✓ |
| 2   | cdp_vault.cabol (v1+v2+v3+v4) , iusd_policy.cabol | — |
| 3   | order_listing.cabol (v1+v2) , batched_pool.cabol (v3+v4) , tx_input_at_script_test.cabol | v5: full per-order math (needs "fold inputs at script + bind datum" primitive) |
| 4   | vaa_consumer.cabol , vaa_nullifier_policy.cabol | M-of-N over arbitrary pubkey list ; secp256k1 swap |
| 5   | proposal_validator.cabol (v1+v2+v3) , vote_receipt_policy.cabol | token-weighted votes ; execution-payload coupling |
| 6   | marketplace_listing.cabol , cip68_mint_policy.cabol , cip68_metadata_validator.cabol | marketplace reads royalty from CIP-68 ref-NFT |
| 7   | bls_pairing_smoke.cabol (v1) | v2: real Groth16 verifier (py-ecc now available — needs another env-reload to ingest) |

The two compiler-fix follow-ups (#121 FUNCTION/CALL auto-unwrap,
#135 CondCompare bytestring auto-unwrap, #134 hex literals,
TCase in terminal_unit) plus two new CALL builtins
(value-paid-to-pubkey, count-tx-inputs-at-script) landed as
just-in-time enablers for the phases above.

The ordering reflects two constraints:

1. **Build foundational language primitives just-in-time** with
   their first consumer, not speculatively. Phase 0 is sliced
   across Phase 1 / Phase 2 so we only build what we'll
   immediately validate.
2. **Order phases so each unlocks the next.** Oracle (Phase 1)
   produces a reference UTxO; CDP (Phase 2) consumes it. CDP
   forces rational arithmetic that the order-book batcher
   (Phase 3) reuses. Order-book introduces multi-input matching
   that the Governor (Phase 5) needs.

---

## Cross-cutting CABOL features

The four research surveys (DeFi, NFT, governance, infra) converged
on these gaps. Each phase that introduces a feature is marked.

| Feature | First needed | Cross-cutting users |
|---|---|---|
| Reference-input access | Phase 1 (Oracle) | CDP, Governor, Marketplace, VAA, Tornado |
| M-of-N threshold sigs over pubkey list | Phase 1 (Oracle) | VAA verifier, Governor committee |
| Rational/fixed-point arithmetic (muldiv) | Phase 2 (CDP) | Order book, Liquid staking, Marketplace |
| Multi-input matching + per-input redeemer dispatch | Phase 3 (Order book) | Governor tally, MolochDAO ragequit |
| secp256k1 signature verification | Phase 4 (VAA) | Cross-chain bridges |
| Continuation-UTxO threading as first-class idiom | Phase 5 (Governor) | All state machines |
| CIP-68 paired-mint + asset-name slicing | Phase 6 (Marketplace) | NFT identity, naming registries |
| BLS12-381 Groth16 verification | Phase 7 (Tornado) | All zk applications |

---

## Phase 1 — Oracle Aggregator (Charli3-style)

**Why first.** Simpler than the CDP that consumes it; produces the
reference UTxO Phase 2 needs; introduces threshold signatures
that Phases 4 + 5 reuse; introduces the reference-input read on
the consumer side.

**Files**
- `oracle_thread_policy.cabol` — one-shot mint of the feed thread NFT.
- `oracle_feed.cabol` — spending validator gating updates.
- `oracle_consumer_demo.cabol` — example consumer reading the feed.

**Feed UTxO shape**

```
01 FEED-DATUM.
   05 ROUND-ID     PIC S9(18) USAGE COMP-5.
   05 PRICE        PIC S9(18) USAGE COMP-5.   * scaled × 10^6
   05 PUBLISHED-AT PIC S9(18) USAGE COMP-5.   * posix ms
```

Value carries the thread NFT (one-shot mint) so the feed UTxO is
unique and discoverable.

**Update redeemer**

```
01 UPDATE-REDEEMER.
   05 NEW-ROUND-ID    PIC S9(18) USAGE COMP-5.
   05 NEW-PRICE       PIC S9(18) USAGE COMP-5.
   05 NEW-PUBLISHED   PIC S9(18) USAGE COMP-5.
   05 SIG-COUNT       PIC 9(2).
   05 SIGS OCCURS 7 TIMES.
      10 SIGNER-IDX   PIC 9(2).
      10 SIG-BYTES    PIC X(64).
```

Authorised signer pubkeys are hardcoded constants in the
validator (a working-storage `OCCURS 7` array). Future iteration
moves them into a separate governance-controlled reference UTxO.

**Invariants**
1. `NEW-ROUND-ID = ROUND-ID + 1` (strict monotonic).
2. `NEW-PUBLISHED-AT` ∈ tx validity range.
3. `≥ 4` signatures from the authorised set verify against
   `sha256(round-id-bytes ‖ price-bytes ‖ published-bytes)`.
4. Continuation UTxO at same script with new datum and thread
   NFT intact.

**NEW CABOL features**
- **Phase 0.1 — Reference-input declaration.** Needed on the
  consumer demo (`oracle_consumer_demo.cabol`). Surface proposal:
  ```
  REFERENCE-SCRIPT-CONTROL.
      SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
          AT SCRIPT-HASH "<feed validator hash>"
          WITH DATUM AS FEED-DATUM-SHAPE.
  ```
  Codegen filters `tx_info.reference_inputs` for the matching
  address; binds the parsed datum to `PRICE-FEED`.
- **Phase 0.3 — Threshold signature loop.** PERFORM VARYING I FROM 1
  BY 1 over `SIG-COUNT`, calling `FUNCTION VERIFY-ED25519-SIGNATURE`
  with the (signer-idx → pubkey) lookup and accumulating a valid
  count. Final check `COUNT ≥ THRESHOLD` is plain arithmetic.

**Tasks** (Phase 1 sequence)

1. **Foundation — reference-input surface.** Design the LINKAGE /
   ENVIRONMENT addition; update parser, AST, preamble; emit
   filtering primops over `txInfo.reference_inputs`. *Blocks task 7.*
2. **Foundation — message-digest concat helper.** Build a copybook
   `MSG-DIGEST.cpy` with a PARAGRAPH that takes (round-id, price,
   published) and returns `sha256(concat)`. Verifies that
   `APPEND-BYTESTRING` + `INTEGER-TO-BYTESTRING` compose
   end-to-end.
3. **Foundation — threshold-sig PERFORM idiom.** Write
   `THRESHOLD-SIGS.cpy` copybook: iterate over a signer-index
   array, look up the pubkey in the authorised set, call
   verify-ed25519, accumulate, compare to threshold. Stand-alone
   test contract `threshold_sig_test.cabol`.
4. **`oracle_thread_policy.cabol`.** Parametric on a unique
   TxOutRef (one-shot), mint exactly one thread NFT, send to the
   feed validator with the initial FEED-DATUM.
5. **`oracle_feed.cabol`.** Spending validator implementing the
   four invariants. Datum-and-value continuation UTxO uses the
   variadic `HAS-DATUM-CONSTR` we already shipped.
6. **`oracle_consumer_demo.cabol`.** Reads PRICE-FEED via the
   Phase 0.1 surface; rejects unless `PRICE > 0` and
   `now - PUBLISHED-AT < FRESHNESS-MS`.
7. **Pluc-integration scenarios** (≥ 6):
   - valid 4-of-7 update with round+1 → accept
   - 3-of-7 update → reject
   - round id equal (stale) → reject
   - timestamp outside validity → reject
   - tampered continuation datum → reject
   - consumer with stale feed → reject
8. **Golden UPLC + sourcemap** for all three contracts.

---

## Phase 2 — Collateralised Debt Position (Indigo-style)

**Why second.** Consumes the Phase 1 oracle as a reference input
(closing the loop). Introduces rational arithmetic that every
subsequent DeFi contract reuses. Most distinct redeemer paths of
any phase — stress-tests `EVALUATE` dispatch.

**Files**
- `cdp_thread_policy.cabol` — per-vault NFT.
- `iusd_policy.cabol` — synthetic asset minting policy.
- `cdp_vault.cabol` — vault spending validator.

**Vault UTxO shape**

```
01 VAULT-DATUM.
   05 OWNER-PKH   PIC X(28).
   05 COLLATERAL  PIC S9(18) USAGE COMP-5.   * lovelace
   05 DEBT        PIC S9(18) USAGE COMP-5.   * iUSD × 10^6
   05 OPENED-AT   PIC S9(18) USAGE COMP-5.
```

Value carries the per-vault thread NFT + the collateral lovelace.

**Redeemer dispatch** (Constr tag selects path)

| Tag | Action      | Signed by | Notes |
|-----|-------------|-----------|-------|
| 0   | DEPOSIT     | owner     | Add collateral, rebuild UTxO. |
| 1   | WITHDRAW    | owner     | Remove collateral; post-state ratio ≥ MIN. |
| 2   | MINT        | owner     | Increase debt; post-state ratio ≥ MIN. |
| 3   | BURN        | anyone    | Decrease debt. |
| 4   | LIQUIDATE   | anyone    | Pre-state ratio < LIQ-THRESHOLD; seize. |
| 5   | CLOSE       | owner     | Full repayment; burn thread NFT. |

**Invariants** (per redeemer)
- All non-CLOSE paths produce a continuation vault UTxO at the
  same script with updated datum + value.
- WITHDRAW/MINT: post-state `COLLATERAL × PRICE × 10^6 ≥
  DEBT × MIN-RATIO-BPS / 10000` (computed via `muldiv` to
  avoid overflow).
- LIQUIDATE: pre-state ratio strictly below `LIQ-THRESHOLD-BPS`;
  oracle reference input `PUBLISHED-AT` within
  `FRESHNESS-MS` of tx validity range.
- Owner-only paths assert `OWNER-PKH` ∈ `tx_info.signatories`.
- iUSD policy: mints only when invoked alongside a vault MINT;
  burns only alongside BURN/LIQUIDATE/CLOSE.

**NEW CABOL features**
- **Phase 0.2 — Rational arithmetic via muldiv.** Add
  `FUNCTION MULDIV(a, b, c)` builtin computing `(a × b) / c` with
  S9(36) intermediate. Add `FUNCTION DIVUP(a, b)` and
  `FUNCTION DIVDOWN(a, b)`. Lower to UPLC `multiplyInteger` +
  `divideInteger` / `quotientInteger`; intermediate widening to
  S9(36) reuses existing wide-integer infrastructure.
- (Reference-input read already landed in Phase 1.)

**Tasks**

1. **Foundation — MULDIV/DIVUP/DIVDOWN builtins.** Wire into both
   CALL + FUNCTION dispatch (similar to value-of-mint-asset).
   Stand-alone test contract `muldiv_test.cabol` covering
   overflow boundary at 10^18.
2. **Foundation — ratio-check copybook.** `RATIO-CHECK.cpy` with
   a paragraph `CHECK-COLLATERAL-RATIO USING collateral debt
   price-feed min-ratio-bps RETURNING ok-flag`.
3. **`cdp_thread_policy.cabol`.** One-shot mint per opened vault.
4. **`iusd_policy.cabol`.** Allows mint/burn only when the
   `cdp_vault.cabol` script is also being consumed in the tx
   (uses Phase 3's multi-input matching as a forward-compat
   stretch — for Phase 2, accept simpler "signer is admin" gate
   and revisit when multi-input lands).
5. **`cdp_vault.cabol`.** Single EVALUATE on Constr tag dispatching
   to six paragraphs. Each paragraph asserts its specific
   invariant. Re-uses Phase 1's reference-input feed for price.
6. **Pluc-integration scenarios** (≥ 12, two per redeemer):
   - happy: deposit / withdraw under ratio / mint under ratio /
     burn / liquidate undercollateralised / close with full repay
   - reject: withdraw breaks ratio / mint breaks ratio /
     liquidate over-collateralised / liquidate with stale oracle /
     non-owner deposit / close with outstanding debt
7. **Golden UPLC + sourcemap.**

---

## Phase 3 — Order-Book DEX with Batcher

**Why third.** The biggest architectural step in the roadmap.
Cardano forces multi-input designs that don't translate from
Ethereum's mutable order-book mapping; modelling it correctly is
the most concentrated test of CABOL's expressiveness.

**Files**
- `order_listing.cabol` — order UTxO validator (cancel or batch-spend).
- `batched_pool.cabol` — pool validator accepting N batched orders.
- `batcher_demo.cabol` — off-chain batcher reference (documentation only).

**Order UTxO shape**

```
01 ORDER-DATUM.
   05 OWNER-PKH     PIC X(28).
   05 OFFER-POLICY  PIC X(28).
   05 OFFER-NAME    PIC X(32).
   05 OFFER-AMOUNT  PIC S9(18) USAGE COMP-5.
   05 WANT-POLICY   PIC X(28).
   05 WANT-NAME     PIC X(32).
   05 MIN-WANT      PIC S9(18) USAGE COMP-5.
   05 DEADLINE      PIC S9(18) USAGE COMP-5.
   05 BATCHER-FEE   PIC S9(18) USAGE COMP-5.
```

Value carries `OFFER-AMOUNT` of `(OFFER-POLICY, OFFER-NAME)`.

**Order redeemer**
- Tag 0 — `CANCEL` (owner-signed only).
- Tag 1 — `BATCH-MATCH` (delegated to pool validator's checks).

**Invariants** (BATCH-MATCH path)
1. The same tx consumes a UTxO at `batched_pool.cabol`'s address
   (i.e. the pool is being updated atomically).
2. The pool's continuation UTxO reflects this order's offer added
   and want subtracted.
3. An output exists paying `OWNER-PKH` at least `MIN-WANT` of
   `(WANT-POLICY, WANT-NAME)`.
4. `DEADLINE ≥` tx validity-range upper bound.

**NEW CABOL features**
- **Phase 0.6 — Multi-input matching surface.** Two pieces:
  - *Input lookup by predicate.* New statement:
    ```
    INSPECT TX-INPUTS
        LOOKUP WHERE ADDRESS HAS SCRIPT-HASH POOL-HASH
        INTO POOL-IN.
    ```
    Iterates `tx_info.inputs`, finds exactly one matching the
    predicate, binds the resolved input. Fails if 0 or > 1.
  - *Output lookup by recipient.* Mirror statement on
    `tx_info.outputs` filtered by payment credential.
- **Per-input redeemer dispatch.** When a validator runs as part
  of a batched tx, the redeemer is the per-input one (already
  the V3 model). No new feature — but document the pattern.
- **Continuation-UTxO threading promotion.** Currently we use
  `ASSERT OUTPUT N HAS-DATUM-CONSTR ...` ad-hoc. Phase 3
  introduces a structured form:
  ```
  CONTINUE OUR-INPUT AT OUTPUT N
      WITH-DATUM <Constr ...>
      WITH-VALUE <Value-expression>.
  ```
  that asserts the input we are validating is being replaced
  at output `N` with the given datum + value. Optional sugar;
  if shipped, the AMM and CDP validators are simplified.

**Tasks**

1. **Foundation — TX-INPUTS / TX-OUTPUTS lookup-by-predicate.**
   Parser + AST + CPS lowering. Predicate vocabulary: SCRIPT-HASH,
   ADDRESS-PKH, contains-asset. Stand-alone test contract.
2. **Foundation — CONTINUE statement** (optional this phase;
   can desugar to ASSERT OUTPUT N AT SCRIPT-HASH +
   HAS-DATUM-CONSTR + value-of-output-asset chain).
3. **`order_listing.cabol`.** Two-branch EVALUATE on redeemer tag.
   CANCEL path is trivial (owner sig only). BATCH-MATCH path
   delegates: look up pool input, look up owner output, assert
   own offer flowed into pool and own want flowed to owner.
4. **`batched_pool.cabol`.** Extends the existing AMM stage-2
   validator with "this tx may also consume N order UTxOs; pool
   delta = sum of all order offers/wants". Single-order match
   first; multi-order is a stretch.
5. **Pluc-integration scenarios** (≥ 8):
   - single-order match at exact price → accept
   - single-order match with slippage in owner's favour → accept
   - single-order match where MIN-WANT not met → reject
   - cancel by owner → accept; cancel by non-owner → reject
   - expired order → reject
   - missing pool input on BATCH-MATCH → reject
   - (stretch) two-order batch → accept
6. **Golden UPLC + sourcemap.**

---

## Phase 4 — Wormhole-style VAA Verifier

**Why fourth.** Reuses Phase 1's threshold-sig idiom but at a
different scale (M-of-N over a 19-element guardian set). Requires
secp256k1 (not ed25519). Introduces nullifier-via-mint uniqueness
that Phase 7 also uses.

**Files**
- `guardian_set.cabol` — reference UTxO holding active guardians.
- `vaa_nullifier_policy.cabol` — mints one NFT per consumed VAA.
- `vaa_consumer_demo.cabol` — accepts only a valid, non-replayed VAA.

**Guardian-set UTxO shape**

```
01 GUARDIAN-SET-DATUM.
   05 SET-VERSION       PIC S9(18) USAGE COMP-5.
   05 GUARDIAN-COUNT    PIC 9(2).
   05 GUARDIANS OCCURS 19 TIMES.
      10 GUARDIAN-PUBKEY PIC X(33).   * secp256k1 compressed
   05 ROTATION-DEADLINE PIC S9(18) USAGE COMP-5.
```

**VAA redeemer** (consumer-side)

```
01 VAA-REDEEMER.
   05 GUARDIAN-SET-VER  PIC S9(18) USAGE COMP-5.
   05 SIG-COUNT         PIC 9(2).
   05 SIGS OCCURS 19 TIMES.
      10 GUARDIAN-IDX   PIC 9(2).
      10 SIG-BYTES      PIC X(65).
   05 PAYLOAD-DIGEST    PIC X(32).
   05 PAYLOAD-LEN       PIC S9(8) USAGE COMP-5.
   05 PAYLOAD-BYTES     PIC X(1024).
```

**Invariants**
1. `GUARDIAN-SET-VER` matches the active guardian-set ref input.
2. `PAYLOAD-DIGEST = sha256(PAYLOAD-BYTES[0..PAYLOAD-LEN])`.
3. `SIG-COUNT ≥ 13`; each sig verifies via
   `verifyEcdsaSecp256k1Signature` against
   `GUARDIANS[GUARDIAN-IDX].GUARDIAN-PUBKEY`.
4. Mint one nullifier NFT with `asset-name = PAYLOAD-DIGEST`.
   Uniqueness is enforced by the mint quantity check + the fact
   that the same asset name can only be minted once per policy.

**NEW CABOL features**
- **Phase 0.4 — secp256k1 builtins.** Verify
  `verifyEcdsaSecp256k1Signature` is reachable via FUNCTION
  dispatch (the Plutus V3 builtin exists; CABOL just needs to
  expose it).
- **Variable-length signature iteration** — Phase 1 already laid
  this groundwork; Phase 4 stresses it at 19 sigs.

**Tasks**

1. **Foundation — secp256k1 FUNCTION dispatch.** Audit existing
   FUNCTION dispatch in `transform_expr.ml`; add ECDSA + Schnorr
   secp256k1 variants if missing. Cover with a single-signature
   pluc smoke test.
2. **`guardian_set.cabol`.** Spending validator: rotation by
   admin signature only (defer governance integration to a
   later iteration).
3. **`vaa_nullifier_policy.cabol`.** Minting policy parameterised
   on (consumer-script-hash). Asserts that the consumer is being
   invoked in the same tx (multi-script-purpose).
4. **`vaa_consumer_demo.cabol`.** Reads guardian-set ref input;
   runs the threshold loop from Phase 1's copybook (parameterised
   on signature builtin and pubkey length).
5. **Pluc-integration scenarios** (≥ 6):
   - 13/19 valid signatures + fresh VAA → accept
   - 12/19 valid → reject
   - replay (existing nullifier) → reject
   - wrong guardian-set version → reject
   - tampered payload → reject (digest mismatch)
   - guardian rotation (admin) → accept
6. **Golden UPLC + sourcemap.**

---

## Phase 5 — Governor + Timelock with Vote-NFT Receipts

**Why fifth.** Most state-machine-intensive phase. Uses Phase 3's
multi-input matching (vote aggregation). Validates the
continuation-UTxO threading idiom from Phase 3. Dual time bounds
on EXECUTE.

**Files**
- `proposal_validator.cabol` — proposal UTxO state machine.
- `vote_receipt_policy.cabol` — per-(proposal, voter) NFT mint.
- `vote_receipt_validator.cabol` — vote-receipt UTxO transitions.
- `timelock_executor.cabol` — executes queued proposals.

**Proposal UTxO shape**

```
01 PROPOSAL-DATUM.
   05 PROPOSAL-ID       PIC S9(18) USAGE COMP-5.
   05 PROPOSER-PKH      PIC X(28).
   05 STATE             PIC 9(1).
       88 ST-VOTING     VALUE 0.
       88 ST-QUEUED     VALUE 1.
       88 ST-EXECUTED   VALUE 2.
       88 ST-DEFEATED   VALUE 3.
       88 ST-EXPIRED    VALUE 4.
   05 FOR-VOTES         PIC S9(18) USAGE COMP-5.
   05 AGAINST-VOTES     PIC S9(18) USAGE COMP-5.
   05 ABSTAIN-VOTES     PIC S9(18) USAGE COMP-5.
   05 VOTING-DEADLINE   PIC S9(18) USAGE COMP-5.
   05 EXECUTE-AFTER     PIC S9(18) USAGE COMP-5.
   05 EXECUTE-BEFORE    PIC S9(18) USAGE COMP-5.
   05 PAYLOAD-HASH      PIC X(32).
```

**Vote-receipt UTxO shape**

```
01 VOTE-RECEIPT.
   05 PROPOSAL-ID  PIC S9(18) USAGE COMP-5.
   05 VOTER-PKH    PIC X(28).
   05 VOTE-WEIGHT  PIC S9(18) USAGE COMP-5.
   05 CHOICE       PIC 9(1).
   05 TALLIED      PIC 9(1).
```

**Transitions**
- VOTE — mint vote-receipt NFT (name = `hash(proposal-id || voter-pkh)`).
- TALLY — consume N vote-receipts + proposal; aggregate into
  FOR/AGAINST/ABSTAIN; transition ST-VOTING → ST-QUEUED or
  ST-DEFEATED based on quorum + majority.
- EXECUTE — `EXECUTE-AFTER ≤ tx.validityRange.start` and
  `tx.validityRange.end ≤ EXECUTE-BEFORE`; ST-QUEUED → ST-EXECUTED.
- EXPIRE — `tx.validityRange.start > EXECUTE-BEFORE`; ST-QUEUED →
  ST-EXPIRED.

**Invariants**
- Vote-receipt NFT uniqueness prevents double-voting.
- TALLY only after VOTING-DEADLINE; runs once (state-transition
  guards against re-tally).
- EXECUTE bracketed by both validity bounds (dual-bound check).
- PAYLOAD-HASH matches a redeemer-provided payload at EXECUTE
  time (treasury action authentication).

**NEW CABOL features**
- **Dual time-bound assertion.** Today CABOL has time-validity
  bounds; verify both lower and upper-bound checks compose. Add
  surface `WITHIN-VALIDITY [AFTER <slot>] [BEFORE <slot>]` if not
  already first-class.
- **Vote aggregation across N inputs.** Uses Phase 3's
  multi-input matching to sum vote-weights of all input vote
  receipts of the right proposal.

**Tasks**

1. **Foundation — dual-bound time check.** Verify or add
   `BEFORE`/`AFTER` surface on `WITHIN-VALIDITY`. Test contract
   `timebound_test.cabol`.
2. **`vote_receipt_policy.cabol`.** Minting policy keyed on
   `(proposal-id, voter-pkh)`. One mint per voter per proposal.
3. **`vote_receipt_validator.cabol`.** Two-transition state
   machine: pending (just-minted) → tallied (consumed by tally tx).
4. **`proposal_validator.cabol`.** Five-state machine implemented
   as an EVALUATE on `(STATE, REDEEMER-ACTION)` pair. TALLY
   transition iterates input vote-receipts via Phase 3's
   lookup machinery, summing votes by CHOICE.
5. **`timelock_executor.cabol`.** Validates EXECUTE bounds and
   payload integrity. Payload execution is application-specific —
   demo includes a single "withdraw treasury" payload.
6. **Pluc-integration scenarios** (≥ 10):
   - happy: propose → vote(3 voters) → tally → execute
   - replay-vote attempt → reject (NFT already minted)
   - tally before deadline → reject
   - execute before EXECUTE-AFTER → reject
   - execute after EXECUTE-BEFORE → reject (must EXPIRE)
   - quorum-not-met → DEFEATED
   - tampered payload at execute → reject
7. **Golden UPLC + sourcemap.**

---

## Phase 6 — CIP-68 Reference-NFT + JPG-Style Marketplace

**Why sixth.** Fills the Cardano-NFT-standard gap. Exercises
asset-name slicing and paired-mint patterns. Marketplace
introduces multi-output value splits with proportional royalty
math (reuses Phase 2 muldiv).

**Files**
- `cip68_mint_policy.cabol` — paired (100)+(222) mint, one-shot.
- `cip68_metadata_validator.cabol` — owner-gated metadata updates.
- `marketplace_listing.cabol` — list/buy/cancel.

**Reference-NFT (100) datum**

```
01 NFT-METADATA.
   05 ROYALTY-RECIPIENT  PIC X(28).
   05 ROYALTY-BPS        PIC 9(4).
   05 NFT-NAME           PIC X(64).
   05 IMAGE-URL          PIC X(128).
   05 MEDIA-TYPE         PIC X(32).
```

**Listing UTxO datum**

```
01 LISTING-DATUM.
   05 SELLER-PKH    PIC X(28).
   05 PRICE         PIC S9(18) USAGE COMP-5.
   05 ASSET-POLICY  PIC X(28).
   05 ASSET-NAME    PIC X(32).
```

**Redeemer dispatch**
- `BUY` — read royalty info via CIP-68 reference input; split
  PRICE into seller / royalty / marketplace shares.
- `CANCEL` — seller-signed, NFT returns to seller.

**Invariants** (BUY)
- Lookup royalty recipient + BPS from the (100) reference UTxO
  whose asset-name suffix matches `ASSET-NAME`.
- `ROYALTY = muldiv(PRICE, ROYALTY-BPS, 10000)`.
- `MARKET-FEE = muldiv(PRICE, MARKET-FEE-BPS, 10000)`.
- `SELLER-PROCEEDS = PRICE - ROYALTY - MARKET-FEE`.
- Three outputs at the right addresses with the right amounts.
- Buyer receives the NFT (one `(222)` token).

**NEW CABOL features**
- **Phase 0.5 — Asset-name prefix manipulation.** Verify that
  `SLICE-BYTESTRING` and `APPEND-BYTESTRING` compose at the
  operand level; build a `CIP68.cpy` copybook with constants for
  the four standard prefixes and helper paragraphs for
  `PREFIX-OF`, `SUFFIX-OF`, `WITH-PREFIX`.
- **Per-recipient output assertion.** Generalise
  `value-of-output-asset` to "find the output paying recipient X
  and assert its value contains amount Y" — reuses Phase 3's
  output lookup.

**Tasks**

1. **Foundation — `CIP68.cpy` copybook + prefix helpers.**
2. **`cip68_mint_policy.cabol`.** One-shot mint of one (100) + one
   (222) with shared suffix; (100) goes to metadata validator;
   (222) goes to caller.
3. **`cip68_metadata_validator.cabol`.** Owner-signed update of the
   metadata datum, NFT preserved.
4. **`marketplace_listing.cabol`.** Two-branch EVALUATE on
   redeemer; BUY path uses muldiv + per-recipient output asserts.
5. **Pluc-integration scenarios** (≥ 8):
   - mint pair → accept
   - update metadata by owner → accept; by non-owner → reject
   - list + buy with 5% royalty + 2.5% market fee → accept
   - buy with under-paid royalty → reject
   - buy with missing royalty output → reject
   - cancel by seller → accept; by non-seller → reject
6. **Golden UPLC + sourcemap.**

---

## Phase 7 — zk Nullifier Set (Tornado/Semaphore-style)

**Why last.** Highest novelty, lowest reusable surface area.
Builds on Phase 4's nullifier-via-mint pattern. First contract to
seriously exercise BLS12-381 pairing. Independent of Phases 5–6.

**Files**
- `groth16_verifier.cpy` — copybook implementing pairing equation.
- `nullifier_policy.cabol` — uniqueness via per-nullifier mint.
- `tornado_pool.cabol` — deposit + withdraw validator.

**Pool UTxO shape**

```
01 POOL-DATUM.
   05 MERKLE-ROOT    PIC X(32).
   05 DEPOSIT-COUNT  PIC S9(18) USAGE COMP-5.
```

Value holds the accumulated deposits (fixed-denomination, say
100 ADA per deposit for simplicity).

**Deposit redeemer**
```
01 DEPOSIT-REDEEMER.
   05 NEW-LEAF        PIC X(32).
   05 NEW-MERKLE-ROOT PIC X(32).
```

**Withdraw redeemer**
```
01 WITHDRAW-REDEEMER.
   05 NULLIFIER       PIC X(32).
   05 RECIPIENT       PIC X(28).
   05 ROOT-USED       PIC X(32).
   05 PROOF-A         PIC X(96).
   05 PROOF-B         PIC X(192).
   05 PROOF-C         PIC X(96).
```

**Invariants**
- DEPOSIT: incremented DEPOSIT-COUNT, updated MERKLE-ROOT,
  deposit amount added to pool value.
- WITHDRAW: ROOT-USED ∈ recent-roots set (start with: equals
  current MERKLE-ROOT); Groth16 proof verifies over
  public inputs `[NULLIFIER, ROOT-USED, RECIPIENT]`; nullifier
  NFT minted (asset-name = NULLIFIER) — uniqueness via the
  minting policy + the fact that any second mint of the same
  asset would fail.
- Recipient receives one deposit's worth of value.

**NEW CABOL features**
- **Phase 0.7 — BLS12-381 pairing equation expression.**
  Plutus V3 exposes `bls12_381_G1_*`, `bls12_381_G2_*`,
  `bls12_381_pairing`, `bls12_381_finalVerify`. Verify FUNCTION
  dispatch reaches all. Groth16 check is:
  `bls12_381_finalVerify(pairing(A, B),
   pairing(-α, β) · pairing(vk_x, γ) · pairing(-C, δ))`
  where `vk_x = vk.IC[0] + Σ public_inputs[i] · vk.IC[i+1]`.
- **Verification-key as WORKING-STORAGE constants.** Constants
  long enough that we need to verify CABOL accepts PIC X(96)/
  X(192) literal values (likely fine; spot-check).

**Tasks**

1. **Foundation — BLS12-381 FUNCTION dispatch audit.** Confirm
   coverage of all G1/G2/pairing/finalVerify variants. Build a
   pluc smoke test using a known input vector.
2. **Foundation — `GROTH16.cpy` copybook.** Implements the
   verification-key linear combination + pairing equation.
   Parameterised on `MAX-PUBLIC-INPUTS` for OCCURS size.
3. **`nullifier_policy.cabol`.** Minting policy: assert that the
   `tornado_pool.cabol` script is also being consumed; mint
   exactly one token with `asset-name = NULLIFIER`.
4. **`tornado_pool.cabol`.** Two-branch EVALUATE on deposit/
   withdraw; withdraw invokes GROTH16.cpy verifier.
5. **Pluc-integration scenarios** (≥ 5):
   - valid proof + new nullifier → accept
   - replay attempt → reject (nullifier mint fails)
   - invalid proof → reject
   - wrong recipient (proof bound to A, withdraw to B) → reject
   - withdraw without matching deposit value out → reject
6. **Golden UPLC + sourcemap.**

---

## Cross-phase deliverables

These are produced once and shared:

- **Copybook library** under `examples/copybook/` (or
  `lib/copybook/`): `MSG-DIGEST.cpy`, `THRESHOLD-SIGS.cpy`,
  `RATIO-CHECK.cpy`, `CIP68.cpy`, `GROTH16.cpy`.
- **Standard helper paragraphs** documented in
  `docs/CONTRACT-PATTERNS.md`.
- **Pluc fixture library** (`scripts/pluc_fixtures.sh`) holding
  reusable ScriptContext builders for the common shapes:
  spending-with-ref-inputs, minting-with-companion-script, etc.

---

## Sequencing summary

| Phase | Contract              | Foundation gates | Depends on |
|-------|-----------------------|------------------|-----------|
| 1     | Oracle aggregator     | 0.1 ref-input, 0.3 threshold-sig | — |
| 2     | CDP vault             | 0.2 muldiv       | Phase 1 (oracle ref-input) |
| 3     | Order-book DEX        | 0.6 multi-input  | Phase 2 (muldiv reuse) |
| 4     | Wormhole VAA verifier | 0.4 secp256k1    | Phase 1 (threshold-sig copybook) |
| 5     | Governor + Timelock   | dual time bounds | Phase 3 (multi-input lookup) |
| 6     | CIP-68 + Marketplace  | 0.5 asset-name slicing | Phase 2 (muldiv) |
| 7     | zk Nullifier set      | 0.7 BLS pairing audit | Phase 4 (nullifier pattern) |

Phases 1–2 are tightly coupled (oracle + CDP). Phase 3 unlocks
Phase 5. Phases 4, 6, 7 are independently shippable once their
foundation gates are met. Recommended cadence: ship Phase 1 + 2
together as the "DeFi foundations" milestone, then Phase 3 as
the "batching" milestone, then individual phases as priorities
emerge.
