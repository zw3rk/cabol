# REVIEW — CU-027-cardano-foundation-template-price-bet-ai x karda (W5 r1)

- **Verdict: ACCEPT** (a6_confirmed = true; the pre-lock route rejects the locked forms, so the artifact records as accepted-pending-route per plan A6 / REVIEW-RUBRIC.md §5)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), 2026-09-29. W5 review round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.karda (119 lines, 11 code lines)
- **Source of record:** cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72, pricebet/onchain/aiken/validators/bet.ak (thin spend entry delegating to lib/price_bet.ak `validate_bet`; the policy-bearing logic — read in full: price_bet.ak 168 lines, oracle_datum.ak 196 lines)

## Per-class findings

Zero blocking findings, zero idiomaticity findings. Evidence per class:

### 1. Fidelity — PASS
- **Rendered guards vs source Timeout path.** Artifact lines 106-107 state exactly the two Timeout legs of `lib/price_bet.ak:143-165` in source order: (a) the deadline fence `require["timeout only after the deadline";tx[`validity;`from]>datum`deadline];` renders `interval.Finite(tx_lower) -> tx_lower > datum.deadline` (price_bet.ak:146) with the strict `>` direction preserved; (b) `require["timeout requires the owner";(datum`owner) in tx`signatories];` renders `list.has(extra_signatories, datum.owner)` (price_bet.ak:150). Order matches (is_after_deadline :144-148 precedes signed_by_owner :150). Purpose `spending` preserved (bet.ak:8-17 is a spend-only validator; corpus row CC-0027 "Script purpose": "Spending").
- **Non-finite arm.** The source's `_ -> False` arm (price_bet.ak:147-148) is matched by the checked view's reject-on-infinite/malformed access (karda.md KRD-09, authority lines 977-981; PHASE8-DESIGN-ACTIONS.html line 570 "infinite or malformed lower bounds reject") — no acceptance difference, disclosed in header lines 60-62.
- **Every unrendered leg itemized with accurate line cites.** Header lines 87-104 enumerate all Join/Win/Timeout obligations; I verified each cite against the source read this session: Join player-None :54, find_input/continuing-output/inline-datum :56-64, joiner-signs :70, five field invariances :71-75, pot `>= 2 * bet_amount` :76, finite upper `<= deadline` :79-82; Win Some(player)+signs :92-94, oracle reference-input by script credential :96-106, inline oracle datum :109-110, price `>= target` :130, freshness :124-127 (with oracle_datum.ak:78-80 `current_time <= get_expiry`), player payout :119-122, upper bound :133-136; Timeout owner payout :155-158. All line numbers correct.
- **No silent simplification.** Each dropped leg appears in LIMITATIONS.md karda section (lines 58-67) under the correct KRD-15 gap classes (redeemer dispatch (4), ledger traversal (5), TxInfo views beyond validity-start (6)).
- **Net acceptance relation independently verified.** "Neither weaker nor stronger" (header lines 50-66, LIMITATIONS line 66): stronger on Join/Win — a source-accepted Join/Win carries finite upper `<= deadline` (:80/:134) and lower <= upper, so its effective lower bound cannot exceed the deadline; weaker on Timeout — owner-signed late spends accepted with no payout check. The one literal counterexample (open raw lower at exactly the deadline with upper at the deadline — effective lower = deadline+1 > deadline) requires an empty validity interval, which can never be included on chain, so the stated relation holds for every realizable spend; the artifact's own open-bound widening disclosure (lines 62-66, KRD-16 family, same reading accepted in CU-007/CU-008) covers this shift honestly.
- **Rung-(a) posture sanctioned.** Rendering the settlement path's expressible-subset guards is KRD-17 rung (a), the default, and matches the accepted CU-007/CU-008 same-family precedents (each rendered only the announce/settlement path's expressible guards).

### 2. Surface legality — PASS
- All 11 non-comment lines are exactly the fixture's forms: `imports:`PlutusV3`PriceBetDatumV1;` (fixture test/family/locked_fc01/family_vesting_claim.karda:2); policy lambda `name:{[tx;datum] … 1b };` (fixture:3-7, KRD-03); `tx[`validity;`from]` index-at-depth (fixture:5, KRD-06 documented checked view); `datum`owner`/`datum`deadline` symbol-key lookup (fixture:4-5); `in` membership (fixture:4, KRD-10); `require["msg";cond];` with distinct messages (fixture:4-5, KRD-07); qualified datum type `PriceBetDatumV1.PriceBetDatum` (fixture:11, KRD-14); `PlutusV3.spendingValidator[...];` (fixture:10-13); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (fixture:16, KRD-05).
- Hygiene greps run this session: no `%` comment lines (grep exit 1); no pre-lock vocabulary (`plutus:` preamble, `on Tag`, `ctx:`, `constrTag`, `cast``, `unwrapJust`, `require_always`, `SIGNER-COUNT`, `select `, `lookup[`, `0v`, `Payout[` — grep exit 1); no cross-language leakage in code (source idioms like `expect Some(datum)` appear only inside slash comments, as in accepted CU-007/CU-008).
- No v3-pragma/mint-forms composition issue: this is a pure spending artifact with no mint forms (the W5-noted FC04 trap does not apply).

### 3. Idiomaticity — PASS
- Five-part fixture shape (comment header / imports / policy lambda / combinator / export); lowerCamelCase `betTimeoutLogic` (KRD-11, matches `claimLogic`/`betSettleLogic` precedent); deadline read from the datum, never hardcoded (KRD-09); signer by plain membership (KRD-10); guard order follows source order; header carries the campaign's provenance + mapping + net-acceptance structure exactly like the accepted same-repo siblings CU-007 (bet-aiken, W2) and CU-008 (bet-scalus, W2). No non-idiomatic-but-legal constructs found.

### 4. Honesty — PASS (every testable claim audited; none overstated)
- `shasum -a 256` on the artifact = d5b8fce87137c78a06a72aaac4d1b683728fc36db62947db987fffaf8c477aba (matches ask and SOURCE.md implicitly); on bet.ak = f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3 (matches header line 6, SOURCE.md line 9, and the ask's pin).
- Header line-cite spot audit (all 20+ cites listed under class 1): all accurate against the source read in full this session.
- LIMITATIONS "11 code lines in the fixture's five-part form, no percent comments, no stray slashes": verified — exactly 11 non-comment lines (85, 105-109, 113-116, 119), percent grep clean.
- Precedent citations verified to exist and say what is claimed: CU-006 (`.karda:97-104` highestBidder Option[PubKeyHash] Some=Constr 0/None=Constr 1), CU-040 (`.karda:58` Status sum type with module-owned Constr spelling), CU-089 (validity-range unit whose karda header records the missing upper-bound/bound-type views), CU-007/CU-008 widening disclosures (read in full above).
- Net acceptance relation stated (KRD-17 requirement) and matches my independent analysis.
- LIMITATIONS honestly discloses that the lane did not run the parser (work-order law) and that PriceBetDatumV1 is a controller/library-owned module assumed from precedent, not verified in-repo — correct under KRD-14 (datum modules are imported library code, as `VestingDatumV1` in the locked fixture).

### 5. License / provenance — PASS
- Complete A1 header block (artifact lines 1-12): unit id, corpus row CC-0027, repo, pin, path, source sha256 (verified), license MIT (verified: pinned tree `LICENSE` begins "MIT License / Copyright (c) 2025 Cardano Foundation"), base commit 2c2700dc…, date 2026-09-29, lane w5-cu-0027-karda, reviewer `queued` — correct for a first review round (reviews/w5-r1 contains no prior karda dossier for CU-027; only the pascard sibling exists).
- Corpus row CC-0027 (manifest/contracts.jsonl) confirms contract, Aiken, Spending purpose, Oracle category.
- Lane id form `w5-cu-0027-karda` matches the operative W1-W4 convention (CU-007 `w2-cu-007-karda`, CU-008 `w2-cu-008-karda`) rather than KRD-19(2)'s literal `wave-<unit-slug>` text; the deviation-from-literal-text is itself disclosed in LIMITATIONS for controller reconciliation and consistency-with-precedent is the campaign norm. Not a finding.

### 6. Parse evidence — PASS
- VERIFICATION.md karda section records command (`dune exec karda -- check`, via _build/install/default/bin/karda snapshot), exit 1, state parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- Reproduced this session from /Users/angerman/Projects/zw3rk/cabol: `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-027-cardano-foundation-template-price-bet-ai/CU-027-cardano-foundation-template-price-bet-ai.karda` → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, EXIT=1. Matches the recorded diagnostic verbatim; identical to the locked fixture's own baseline rejection (karda.md verification note).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is sanctioned by the locked fixture / Phase 8 authority / karda style guide (class 2 evidence above); (b) the parse failure is reproduced and logged (class 6 evidence above). The artifact records as accepted-pending-route.

## Checks run

1. `shasum -a 256` artifact + bet.ak — both match the pins.
2. Read in full: bet.ak, lib/price_bet.ak, lib/oracle_datum.ak, artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture, CU-007 karda, CU-008 karda.
3. `_build/install/default/bin/karda check <artifact>` — exit 1, diagnostic as recorded.
4. Greps: percent comments (none), pre-lock vocabulary (none), non-comment line inventory (exactly 11), precedent spot-greps (CU-006/CU-040/CU-089), corpus row CC-0027, pinned-tree LICENSE, review-log/w5-r1 prior-round check, PHASE8-DESIGN-ACTIONS.html lines 570/938/979.

## What I did NOT check

- Did not run dune/make builds or any compiler beyond the karda check binary above (per ask; the check binary was present and current enough to reproduce the recorded diagnostic).
- Did not verify the PriceBetDatumV1 datum-module file itself (controller/library-owned product code; not in-repo at this commit — recorded as an assumption in LIMITATIONS, and the artifact's header documents its field set faithfully against price_bet.ak:19-26, which I did verify).
- Did not verify the lane-provenance claims for the four sibling languages' artifacts in SOURCE.md beyond the karda row (out of scope for this per-artifact review).
- Did not adjudicate the lane-id convention question (KRD-19(2) literal text vs operative coverage.jsonl convention) — controller reconciliation item, disclosed by the lane itself.
- Did not re-verify the vodkа/KRD-16 helper-mapping ground beyond reading karda.md's quoted authority and the CU-007/CU-008/CU-041 precedents (this source uses a raw comparison, not a vodka helper, and the raw `>` reading is exact).
