# REVIEW — W7 round 1 — CU-163-plinth-plutarch-comparison-crowdfund-spe × cabol

- verdict: REVISE
- a6_confirmed: true
- reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max
  — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; review round 1 (T-21)
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.cabol
  (sha256 872b43c212a0ff2e8cd9911c50997be2705c1a091b3bc418ec00800e4627fe22 — verified)
- source of record: repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Crowdfund/Contracts/Crowdfund.hs
  (sha256 d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f — verified, read in full, 373 lines)

## Verdict summary

One blocking finding (class 1, with a class-4 clause): the wallet-remainder equality legs
(donate `walletsUnchanged`, reclaim continuing-wallets equality) are rendered as
order-insensitive bidirectional containment walks where the source compares
`pdata`-encoded lists — order-sensitive — and neither LIMITATIONS.md nor the banner
discloses the divergence, while the banner's net-relation sentence affirmatively claims
"exact on every rendered leg" and "exact wallet algebra". Two non-blocking nits follow.
Everything else checks out: provenance, purpose, wire pins, all disclosed corners
(whose directions I re-derived independently from the base-commit compiler sources),
every surface form's sanction, and the parse evidence (reproduced below). The artifact
is otherwise a high-fidelity, high-idiomaticity rendering; the correction is a
disclosure edit, not a retranslation.

## Findings

### F-1 (blocking — class 1 fidelity / class 4 honesty clause): undisclosed order-insensitivity of the wallet-remainder equality legs

- Source: `walletsUnchanged = pdata (pfilterOutKey # donor # inputWallets) #== pdata
  (pfilterOutKey # donor # outputWallets)` (Crowdfund.hs:214-216). `pfilterOutKey`
  (Crowdfund.hs:157-168) rebuilds the pair list preserving order
  (`pcons # pair # (self # rest)` on non-matches, `self # rest` on matches), and `#==`
  on `pdata` results is structural equality over the encoded assoc list — so the source
  REJECTS a continuing datum whose non-donor entries are reordered. The reclaim leg is
  the same operator: `outWallets #== pdata (pfilterOutKey # currentSigner # wallets)`
  (Crowdfund.hs:312-313). The datum map type is `PMap 'Unsorted` (sibling
  CrowdfundState.hs:95), i.e. the wire order is not canonicalised by the type.
- Artifact: `CHECK-DONATE-REMAINDERS` (artifact:697-746) and
  `CHECK-RECLAIM-REMAINDERS` (artifact:748-800) render both directions as key→value
  containment (inner `PERFORM VARYING WS-LK-KEY, WS-LK-VAL IN ...` matching on key
  only, comparing values). Order plays no role: a reordered non-donor tail ACCEPTS
  here where the source rejects — an accept-widening corner on non-canonically
  encoded wallet maps. (Bundled with it, on malformed duplicate-key maps, the walks
  take the last match where the source's `plookup` takes the first — same
  non-canonical-data class.)
- Disclosure gap: the cabol section of LIMITATIONS.md (lines 9-17) has no entry for
  this; the banner describes the rendering (artifact:132-137, 149-151) but records no
  divergence, and the net-relation sentence claims "the artifact is exact on every
  rendered leg (same checks, same sites, full-address census, exact wallet algebra)"
  (artifact:169-172) — overstated on this corner. CBL-28's DON'T: "leave a leg's
  direction implicit".
- Materiality assessment: narrow and second-order (adversarial non-canonical encoding
  only; all subsequent contract reads — sum, size, lookup — are order-insensitive, so
  there is no downstream policy effect; no accepted prior artifact renders this leg at
  all: CU-011's donate ledger leg was recorded weaker-with-disclosure, CU-055 recorded
  its redeemers-map equality as a gap). A lockstep ordered comparison is NOT
  expressible on this surface (the map walk yields pairs, `MAP-NAME(KEY)` is
  key-based, no positional map access), so the containment rendering is the
  expressible-subset ceiling under CBL-28(a) — the defect is the missing record, not
  the rendering. Hence REVISE, not REJECT.
- Exact correction for the revise lane:
  1. Add to LIMITATIONS.md (cabol section): "Wallet-remainder equalities (donate
     walletsUnchanged, Crowdfund.hs:214-216; reclaim continuing wallets,
     Crowdfund.hs:312-313) are rendered as bidirectional key→value containment
     walks; the source's pdata list equality is order-sensitive (pfilterOutKey
     preserves order). On canonically-encoded maps the two coincide; on an
     adversarially reordered non-donor tail the artifact accepts where the source
     rejects (weaker on that corner). A lockstep ordered comparison is not
     expressible on this surface (CBL-25: no positional map access)."
  2. Amend the banner net-relation sentence (artifact:169-178): replace "exact on
     every rendered leg (… exact wallet algebra)" with wording that excepts the
     remainder-equality order corner, and add it to the "Recorded gaps (CBL-26)" list
     (artifact:164-168).

### F-2 (non-blocking — class 3 idiomaticity): mislabeled rejection literal on the OUT→IN direction

`CHECK-DONATE-REMAINDERS` walk 1 rejects with "CONTINUING WALLETS DROPPED A DONOR"
(artifact:713-716) when a NON-DONOR entry of the continuing (output) wallets has no
input-wallets counterpart — that condition detects an ADDED unknown donor, not a
dropped one; the same drifted literal repeats at artifact:768-771 in
`CHECK-RECLAIM-REMAINDERS`. CBL-07 wants each branch's reason literal to say what
failed. Rewrite suggestion: "CONTINUING WALLETS GAINED AN UNKNOWN DONOR" (keep the
IN→OUT arm's "EXISTING DONOR DROPPED FROM THE WALLETS" as is). Fold into the same
revise round as F-1; cosmetic.

### F-3 (non-blocking — accuracy nit): two drifted banner citation pins

The banner's cross-file pins are true in the cited files but the line numbers drifted:
- "TxInInfo = Constr 0 [outRef, resolved], resolved = field 1
  (transform_v3_helpers.ml:2266)" (artifact:50-51) — the pin comment
  `(* TxInInfo = Constr 0 [TxOutRef, TxOut] ; field 1 is the resolved output *)` sits
  at base-commit transform_v3_helpers.ml:2236, with the accessor shape at :882-896;
  :2266 lands inside the same function's continuation. Fact verified true.
- "Extended NegInf/Finite/PosInf = tags 0/1/2 (plutus_v3.ml:118-121)" (artifact:54-55)
  — the Extended module with those tags is at base-commit src/common/plutus_v3.ml:126-131
  (comment at :113); :118-121 is the Interval bound index block. Fact verified true.
  (The TxOut pin "plutus_v3.ml:141-145" ≈ actual :142-149 and the OutputDatum pin
  "147-153" overlapping actual :151-158 are close enough to stand.)
Suggest correcting the two drifted line refs in the same revise round. Recorded as a
nit because every pinned FACT was independently verified true in the cited files —
this is not fabricated evidence.

## Six rubric classes

1. **Fidelity (blocking):** REVISE — F-1. Everything else traces exactly:
   datum-required (Crowdfund.hs:371 → artifact:341-343), datum shape Constr 0 with 4
   fields (CrowdfundState.hs:38, 29-34 → artifact:344-351), own-input walk
   (Crowdfund.hs:37-52 → artifact:366-394, field-wise txid/index equality against the
   SPENDING-REF children, resolved address at TxOut field 0), wallet-sum main gate
   (Crowdfund.hs:334-339 → artifact:400-421), redeemer tags 0/1/2 with Donate payload
   amount-then-donor (CrowdfundState.hs:50-55 → artifact:426-435), donate: census==1
   (194-196 → 444-449), capture (198 → CAPTURE-CONTRACT-OUTPUT), inline-envelope tag-2
   check (170-176 `_ -> perror` → 664-670), fence (224-226 → 467-469), donor signature
   (227-229 → 473), pot arithmetic (230-233 → 477-482), field preservation (234-239 →
   CHECK-DATUM-FIELDS), donorAmountCorrect with both first-time and returning arms
   (217-222 → 503-533); withdraw: recipient signs / past deadline / goal met (254-260
   → 539-554); reclaim: first-signatory membership+binding (280-284 → 564-574), past
   deadline (285-286 → 578-580), mapSize>1 branch with census==1, ADA conservation
   in−withdrawAmount, field preservation, filter-out-signer remainders, signer-gone
   (287-315 → 586-617 + CHECK-RECLAIM-REMAINDERS) and the mapSize≤1 zero-output close
   (316 → 618-625). Purpose spending preserved (source dispatches PSpendingScript only,
   Crowdfund.hs:364-372; artifact's TAG 1 boundary is the one declaration — no
   SCRIPT-PURPOSE sentence, correct per CBL-04's locked-surface rule). All disclosed
   deviations were re-derived by me and are accurate:
   - fence corners: `tx-valid-from` returns the normalized effective lower bound
     (closed t → t, strict t → t+1; errors on non-finite) — verified in base-commit
     transform_v3_helpers.ml:2100-2142 (`bound_effective_endpoint`) and the
     tx_valid_from doc at transform.ml:2690-2705. Donate reject-if `WS-VALID-FROM IS
     NOT LESS THAN WS-DEADLINE` is exact on closed bounds, fail-closed by 1 ms on an
     open bound at deadline-1; Withdraw/Reclaim accept-if `>=` is exact on closed
     bounds, fail-open by 1 ms on that open bound; non-finite errors → reject where
     withdraw/reclaim's `pnot` accepts. LIMITATIONS lines 10-12 state exactly these
     three corners in exactly these directions. The source helper is neither pinned
     CBL-27 helper (raw finite t < deadline, closure-agnostic — Crowdfund.hs:118-124)
     and no VALIDATE TIME-RANGE spelling reads the lower bound in that direction
     (IS AFTER = F>deadline, IS AT OR AFTER = F>=deadline), so the probe+integer-guard
     rendering is the closest expressible form — the CU-136 accepted idiom (its
     tx-valid-to mirror at CU-136 .cabol:203-212). Lane asked for reviewer
     adjudication of this reading (LIMITATIONS line 19): adjudicated CORRECT.
   - walk ceiling 128 (CBL-16 bound law; LIMITATIONS line 9) and the
     positional-vs-keyed pgetLovelace deviation (Crowdfund.hs:83-95 first-entry
     positional vs the probes' ("","")-keyed sums — LIMITATIONS line 13, banner
     88-92): both accurate.
   - malformed-shape fail-closed strengthening and empty-signatory-list error parity
     (LIMITATIONS lines 14-15): accurate.
2. **Surface legality (blocking):** PASS. Every form individually sanctioned:
   four divisions/END CONTRACT (CBL-01); column discipline machine-verified (awk
   scan, zero violations — Area A col 8, comments col 7, Area B col 12+); header
   block (CBL-03); no SCRIPT-PURPOSE on tagged linkage (CBL-04); COMPILER-TARGET
   (CBL-05); named verb-noun paragraphs, one SCRIPT-CONTEXT USING (CBL-06/CBL-20);
   ACCEPT-last with distinct REJECT literals (CBL-07, modulo F-2's label drift);
   locked tagged LINKAGE with typed USAGEs, FILLER+`*>` skippers, PAYMENT-KEY-HASH
   OCCURS DYNAMIC, POSIX-avoiding probes (CBL-09; LOCK:10-43 shape, TX-INFO field
   order verified against base-commit plutus_v3.ml:19-29 inputs=0/outputs=2/
   valid_range=7/signatories=8, SPENDING-INFO tag 1 at :63); qualified OF access
   (CBL-12; `TX-ID OF SPENDING-REF`); word relationals (CBL-13); EVALUATE MATCHING
   with WHEN OTHER (CBL-15; FC05:68-88, multiline bind list per CU-055:289-297,
   empty binds `()` per CU-005:119/129/133); bounded PERFORM VARYING with declared
   literal bound (CBL-16; WS-WALK-LIMIT VALUE 128); VALIDATE SIGNATURE OF a WS bind
   target (CBL-17; FC05:75); PIC conventions (CBL-22); numbered policy-step comments
   and `*>` tails (CBL-23); single self-contained file, no imports/UPLC (CBL-24);
   nothing from the CBL-25 banned list; WS- prefixes (CBL-21); lane id
   `w7-cu-0163-cabol` matches coverage.jsonl exactly (CBL-30(2)). MAP-OF +
   PERFORM VARYING k,v IN map: CU-213:311,569-570 (also CALL RETURNING into a MAP-OF
   WS item at CU-213:481, nesting to depth 3 at CU-213:509-715). CALL intrinsics all
   present in the base-commit dispatch table (transform.ml:3571-3601:
   tx-valid-from, count-tx-outputs-at-address-with-lovelace-at-least,
   sum-output/input-value-at-address, data-constr-tag/field-int/field-bytes/
   field-data, data-equals). FUNCTIONs: HEAD-LIST/TAIL-LIST/SERIALISE-DATA in GRAMMAR
   §6 (grammar lines 213/216), INDEX-BYTES in base-commit transform_expr.ml:902-903
   with 9 accepted prior-wave users. Sentinel walk (SERIALISE-DATA → INDEX-BYTES →
   `IS NOT EQUAL TO 128`): CU-060:250-254 verbatim idiom. `USAGE DATA OPTIONAL`
   without TAG + MATCHING decode: CU-055:244,289. Positive `IS OMITTED`:
   CU-011:206 (same subject). Literal `(1)` subscript on OCCURS DYNAMIC: CU-063:207
   under :179; WS-IDX subscripts FC03:44,54. The banner's "flagged for review"
   compositions all turned out to be individually or jointly exercised by accepted
   artifacts — over-cautious flagging, no defect. Route rejection is the expected
   pre-lock state, not a defect (see class 6).
3. **Idiomaticity (quality):** high; reads like the FC set and LOCK. One nit (F-2)
   with a concrete rewrite. The tx-valid-from probe+guard fence in place of
   VALIDATE TIME-RANGE (CBL-18's DO spelling) is justified: the source's fence
   direction has no VALIDATE spelling and the idiom is CU-136's accepted precedent —
   not a finding.
4. **Honesty (blocking):** REVISE clause under F-1 (the "exact on every rendered
   leg"/"exact wallet algebra" overstatement + missing limitations entry). Everything
   else audited TRUE: all three sha256s verified; every LIMITATIONS entry
   re-derived and direction-correct; VERIFICATION.md's parse data genuine (reproduced
   exactly, see class 6); the banner's source line ranges (182-242, 248-260, 266-316,
   322-355, 361-372) all match the file; the sibling-tag pins match
   CrowdfundState.hs:38,50-55 and its sha256; "5/5 provenance_ok" and the W7
   selection docs not independently verifiable by me (see below) — no claim I could
   test was false except F-1's exactness clause.
5. **License/provenance (blocking):** PASS. Header (artifact:1-12) and SOURCE.md
   carry unit id, row CC-0163, repo, pin e2153266…, path, source sha256, license
   BSD-3-Clause, base commit 2c2700dcc…, date 2026-09-30, lane; reviewer token
   `queued` is correct for a first review round (rubric §5 note). The W7
   license-promotion caveat is disclosed (cabol LIMITATIONS line 19: recorded
   verbatim per work order, not independently verified by the lane; the karda
   section discloses the promotion explicitly) — I judge the disclosure adequate,
   and the ruled value is independently corroborated by the pinned repo's own
   `plinth-plutarch-paper-code.cabal:5 license: BSD-3-Clause`.
6. **Parse evidence (blocking):** PASS. VERIFICATION.md records command, exit 1,
   mechanical state parse-rejected-route-prelock, and the first diagnostic line. I
   reproduced it myself from /Users/angerman/Projects/zw3rk/cabol:
   `_build/install/default/bin/cabol parse <artifact>` → exit 1, first line
   `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-163-plinth-plutarch-comparison-crowdfund-spe/CU-163-plinth-plutarch-comparison-crowdfund-spe.cabol:292:36`
   with underlying `Error: Unknown keyword '0'` at the locked
   `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line (artifact:292) — the same
   rejection class and keyword as the LOCK baseline (style guide: LOCK exits 1 with
   `Unknown keyword '0'` at its own TAG 0 line, col 36). VERIFICATION.md's recorded
   diagnostic is the prefix-truncated form of exactly this line. A6: (a) every
   locked-surface form in the artifact is authority-sanctioned (class 2 above);
   (b) the parse failure is reproduced and logged → a6_confirmed = true. The
   artifact is accepted-pending-route eligible once F-1 is repaired.

## Checks run

1. `shasum -a 256` artifact → 872b43c212a0ff2e8cd9911c50997be2705c1a091b3bc418ec00800e4627fe22 (matches ask).
2. `shasum -a 256` source Crowdfund.hs → d0cbbcd94fc4878ec62546f0ffbb41363779bf6c8c18ad2f5939cc867067394f (matches ask); read in full.
3. `shasum -a 256` sibling CrowdfundState.hs → ff1a644744d585839b553ff381dcd71ae3777ace3ee4e5ab4291cdc9a705225b (matches banner pin); read in full; tag pins verified (datum Constr 0 four fields at :38; redeemer 0/1/2 at :50-55; PMap 'Unsorted at :95).
4. Parse reproduction (exact command in class 6) → exit 1, diagnostic captured.
5. Base-commit compiler verification via `git show 2c2700dcc…:<file>` (read-only):
   transform.ml dispatch table (:3571-3601) and probe doc blocks (:2690-2705, :3057-3200);
   transform_v3_helpers.ml bound_effective_endpoint (:2100-2142), TxInInfo field-1 pin
   (:2236, :882-896); src/common/plutus_v3.ml ScriptContext/TxInfo/ScriptInfo/Interval/
   Extended/Maybe/TxOut/OutputDatum tags and indices (:11-63, :110-158).
6. Style authorities read: REVIEW-RUBRIC.md; sections/cabol.md (CBL-01..CBL-30);
   test/family/locked_fc01/family_vesting_claim.cabol in full; FC03 and FC05 ref.cabol
   in full; FC00-FC07 directory listing.
7. Precedent greps over examples/corpus-idiomatic/cardano-2026-08-29/ (MAP-OF ×19
   artifacts; `VALUE x""` ×10+ incl. CU-040:157-158/CU-008; sentinel-128 ×8 incl.
   CU-060:250-254/CU-115/CU-161/CU-213; census probe CU-115:565/CU-131; data-equals
   ×20+; SERIALISE-DATA ×13, INDEX-BYTES ×9, HEAD-LIST/TAIL-LIST ×8 each — excluding
   CU-163; empty `()` binds CU-005:119/129/133, CU-006, CU-007; `USAGE DATA OPTIONAL`
   CU-055:244 + MATCHING :289-398; map walk + CALL RETURNING into MAP-OF + nesting
   CU-213:311,481,509-715; `(1)` literal subscript CU-063:207/179; positive IS OMITTED
   CU-011:206; CU-136 fence idiom :60-77,185-212; grammar §6 catalogue lines 213/216).
8. Column-discipline awk scan over artifact lines 13-802 → zero violations (CBL-02).
9. License corroboration: `grep -n -i license …/e21532661107/plinth-plutarch-paper-code.cabal` → line 5 `license: BSD-3-Clause`.
10. coverage.jsonl (read-only): `"lane": "w7-cu-0163-cabol"` matches the header lane field.

## What I did NOT check

- No dune/make build was run (prohibited); the existing `_build/install/default/bin/cabol`
  binary was present and used for the parse reproduction only.
- The unit's other four language artifacts (.pascard/.abas/.karda/.clog) are out of
  scope for this cell; I only read their LIMITATIONS sections where they bore on this
  review (posture divergence across the unit's languages is a controller
  reconciliation item per the ask, not a per-cell defect).
- The controller's "5/5 provenance_ok" claim and waves/W7-makeup-selection.md were not
  read (bias control: not reconstructed); the underlying hashes were verified by me
  directly instead.
- No execution of the artifact or corpus code on any UPLC machine — legality and
  fidelity were judged by static trace against the source, the base-commit compiler
  sources, the locked fixture, the FC set, and accepted precedents.
- FC00/01/02/04/06/07 ref.cabol were not read directly (their relevant forms are
  quoted in the style guide; FC03/FC05, the two this artifact leans on, were read in
  full).
- Who physically ran the parse recorded in VERIFICATION.md (lane or controller) is not
  identifiable from the file; my own reproduction confirms the recorded data is genuine.
