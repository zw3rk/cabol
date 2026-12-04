# Senior review (W4 round 1) — CU-056-cardano-swaps × karda

**VERDICT: REVISE** — **a6_confirmed: true** (accepted-pending-route is available once the
two corrections below are applied; the surface/legality classes pass as-is).

- unit_id: CU-056-cardano-swaps
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.karda
- artifact sha256 (verified this session): 571514ff3321ed50ab4514a60a12e6ebdd21105e8f80fd97f31350677de1d5ef (matches the review ask)
- corpus source: repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak under the corpus checkout; sha256 verified this session: f3e6965eb4817d44d2ba2055c4f5d5c4e7c5344f9fa22f5374b1edcbf553c9f8 (matches the ask, SOURCE.md:9, artifact:6); read IN FULL (303 lines)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → commit); W4 review round 1 (campaign plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (read in full; sha256 verified = ad279f33…b6153, the style guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 454ed2ab…f9bf4 = the style guide pin; Karda § read), examples/family/contracts/ FC00–FC07 (pre-lock per KRD-01 — authority over idiom only where the style guide cites them)

## Findings (blocking, both repairable — exact corrections for the fresh revise lane)

**F1 — Net-acceptance-relation direction word inverted (class 1 recording error / KRD-17
direction; also LIMITATIONS.md karda section).**
- Artifact banner, `CU-056-cardano-swaps.karda:99-103`: "Net acceptance relation: on the
  spending face the artifact is **strictly weaker** than the source -- it admits no spend,
  while the source admits properly authorized, beacon-carrying, and correctly priced swap
  spends; …". LIMITATIONS.md karda section (line 60): "the policy states no rule and rejects
  every spend (0b) — net acceptance relation **strictly weaker** than the source, which admits
  authorized, beacon-carrying, correctly priced swap spends (KRD-17(b), CU-019 posture)."
- A policy that admits nothing is the **strictly stronger** acceptance relation (its
  acceptance set is empty; the loss is liveness only). The campaign convention is uniform in
  that direction and this artifact inverts it:
  - same unit, sibling languages: cabol LIMITATIONS.md:11 "total reject where the source
    accepts approved opens - **strictly stronger**, liveness loss (CBL-28(b))"; adabasic
    LIMITATIONS.md:52 "**strictly stronger** -- this artifact accepts nothing"; (cardalog,
    which fails OPEN, correctly reserves "weaker" for accept-more: LIMITATIONS.md:87).
  - accepted karda precedents with the identical 0b posture: CU-016 LIMITATIONS.md:65
    "**strictly stronger** - this artifact rejects every transaction (KRD-17(b) fail-closed)";
    CU-013:70 "net acceptance **strictly stronger**"; CU-050:73 "net acceptance relation
    against the source is **strictly stronger** - it rejects every transaction"; CU-055:69
    "net acceptance relation **strictly stronger** than the source — the artifact rejects
    every spend". The W4-r1 sibling review for CU-055 × karda (this wave, this language,
    same posture) explicitly credits the "strictly stronger — the artifact rejects every
    spend" sentence as the correct KRD-17(b) wording
    (reviews/w4-r1/CU-055-cardano-options-karda/REVIEW.md:88).
  - KRD-17: every LIMITATIONS language section must state the net acceptance relation with
    its direction ("DON'T: leave a leg's direction implicit"); a word saying the opposite of
    the stated facts misdescribes the security posture (a scanning reader would conclude
    fail-open / safety loss where the truth is fail-closed / liveness loss).
- Not a REJECT trigger: the operative facts in the same sentences ("it admits no spend",
  "rejects every spend (0b)") are true and unambiguous; fidelity is not overstated, no
  limitation is missing, no verification datum is fabricated.
- **Correction:** in the artifact banner (lines 99-103) and in LIMITATIONS.md karda first
  bullet (line 60), replace "strictly weaker" with "strictly stronger" (keep the existing
  explanatory clauses — they are accurate). Suggested full sentence for the banner: "on the
  spending face the artifact is strictly stronger than the source -- it admits no spend
  (liveness loss only), while the source admits properly authorized, beacon-carrying, and
  correctly priced swap spends".

**F2 — SwapDatumV1 field listing contradicts its own "in source order" claim (class 1
datum-shape record error in the artifact banner).**
- Artifact banner, `CU-056-cardano-swaps.karda:107-113`: "declares SwapDatum as constrType
  tag 0 with the twelve source fields **in source order** (types.ak:5-20): beacon_id,
  asset1_id, asset2_id (policy-id byte strings), pair_beacon, asset1_name, asset1_beacon,
  asset2_name, asset2_beacon (asset-name byte strings), asset1_price, asset2_price …,
  prev_input …, expiration …."
- The actual source order (aiken/lib/cardano_swaps/two_way_swap/types.ak:6-19, read this
  session) is: beacon_id(6), **pair_beacon(7)**, asset1_id(8), asset1_name(9),
  asset1_beacon(10), asset2_id(11), asset2_name(12), asset2_beacon(13), asset1_price(14),
  asset2_price(15), prev_input(16), expiration(17). The banner's list is a type-grouped
  presentation (policy-ids first, then asset-names) with pair_beacon at position 4 — not
  source order, and with asset1_name shifted from source position 4 to 5.
- Materiality: no policy leg reads any datum field (banner itself states so, lines 118-119),
  so acceptance behavior is unaffected; but under the adjudicated module convention
  (CU-011/CU-019/CU-144, per the accepted w2-r1 CU-097 × karda dossier) this banner sentence
  is the unit's **pinned record** of the eventual SwapDatumV1 `constrType` field order, and
  the stated purpose of the declaration is "datum-shape fidelity" — a recorded order that
  contradicts both the source and its own "in source order" claim is a fidelity-of-record
  error a schema product built from it would inherit (decode field order would mismatch the
  source's constructor field order).
- **Correction:** either (a) list the fields in true source order — beacon_id, pair_beacon,
  asset1_id, asset1_name, asset1_beacon, asset2_id, asset2_name, asset2_beacon, asset1_price,
  asset2_price, prev_input, expiration (types.ak:6-19) — keeping the type groupings as
  parenthetical annotations where they fit; or (b) drop the "in source order" claim and state
  explicitly that the fields are grouped by spelling type for presentation while the module
  record fixes the source's declaration order. Mirrors into LIMITATIONS.md karda section
  (line 69 bullet on module-record-owned spellings) if it restates the order.

Non-blocking observations (recorded for the controller; no artifact change demanded):

- O1: banner line 81 compresses the validity-view story to "the only sanctioned time view is
  the effective finite lower bound tx[`validity;`from]". The authority also documents
  `tx[`validity]` ("The complete interval remains available through tx[`validity]"), and the
  cited CU-089 precedent words it precisely: "the only documented validity views are
  tx[`validity] and tx[`validity;`from] … **No sanctioned view exposes the upper bound**, the
  bound types, or the inclusivity flags" (CU-089 karda:40-44). CU-056's conclusion (the
  upper-bound legs are unstatable) matches the adjudicated CU-089 outcome and the citation is
  accurate; only the compression elides the interval-record view. Aligning the wording with
  CU-089's would be cleaner but changes nothing downstream.
- O2: SOURCE.md:5 reads "Category / wave: DeFi / exchange / W2" while SOURCE.md:14 records
  "Wave W4". Verified against waves/W4-selection.md:31-34 — CU-056 is a W2-inventory-tagged
  row deliberately slid to W4 ("borderline W4" note); the other slide (CU-132) shows the same
  SOURCE.md pattern, and the artifact's own header carries the correct unit-based lane
  `w4-cu-0056-karda` matching the W4 sibling convention (CU-055: `w4-cu-0055-karda`). A
  controller-side labeling ambiguity on slid rows, not an artifact defect.
- O3: header purpose token "spending/minting/certifying/rewarding" vs the catalogue's coarser
  "Spending + minting" (catalogue row CC-0056). All four purposes are genuinely present in the
  pinned file (spend two_way_swap.ak:19, publish :201, mint :212, withdraw :256), the banner
  explains the mapping (lines 53-55), and LIMITATIONS flags the token for controller
  normalization — honest recording, judged per the ask's dual-purpose rule.
- O4: the banner's summary of staking_credential_approves (lines 20-23) covers the
  key-signs/script-withdrawal branches and mirrors the source's own comment, but omits the
  None→True auto-approve (common/utils.ak:45) and Pointer→False (:57) corners. The whole leg
  is dropped and recorded as inexpressible (LIMITATIONS karda bullet 2), so no acceptance
  behavior turns on the summary; noted for completeness (the cabol section records the None
  corner explicitly).
- O5: SwapDatumV1 is reused from CU-097 for a different 12-field record; the banner
  explicitly discloses the same-name distinction (lines 116-118). No in-repo module by that
  name exists outside corpus-idiomatic (grep this session) — the per-unit stand-in
  convention, adjudicated accepted; the disclosure is honest.

## Class 1 — Fidelity (blocking): finding F1 + F2 (repairable); otherwise complete

Full policy inventory of the pinned source traced against the artifact and LIMITATIONS.md;
nothing silently simplified, no purpose swap:

| Source element (two_way_swap.ak line) | Disposition | Evidence |
|---|---|---|
| `validator swap_script` spending purpose (18-198) | pinned by `PlutusV3.spendingValidator` (artifact:157-160) | fixture:9-13 |
| `expect Some(SwapDatum{…})` all four arms (28, 50, 94-107, 160-173) | combinator's required-Just datum; argued to match all four arms | artifact:152-156; KRD-15(3) |
| Redeemer `when redeemer is` four arms (20-196; types.ak:22-27) | redeemer never reaches the policy (authority LD-K3: `userFunc[ctx`tx;typedDatum]`); recorded gap, obligations inventoried in policy comments | artifact:62-66, 123-148; LIMITATIONS karda bullet 2 |
| SpendWithMint: staking approval (31-34) + minting execution (37-40) | dropped, no surrogate, recorded (no address/mint views, KRD-15(5),(6); signer subject address-derived, no KRD-19(3) relocation — verified: swap_script takes no parameter (source:18) and SwapDatum carries no credential field, types.ak:6-19) | artifact:127-131, 66-85; LIMITATIONS karda bullets 2-3 |
| SpendWithStake: staking approval + staking-script execution (43-63) | dropped, recorded (no withdrawals view) | artifact:131-132; LIMITATIONS karda bullet 3 |
| TakeAsset1/TakeAsset2 → valid_swap (67-129, 133-195) | dropped wholesale as unsanctionable (IO/value traversal, inline-datum reads, arithmetic, upper-bound view), obligations inventoried verbatim in policy comments | artifact:133-148; LIMITATIONS karda bullets 4-7 |
| valid_swap internals: beacon completeness / continuation output / prev_input=Some(input_ref) / expiration fence / ada leg / price bound / ask-flux (utils.ak:480-592, read in full this session) | characterized accurately in banner and comments; every leg verified against the helper source (incl. `hereafter <= expir` :516-521, (Some,None) error :522, ada leg :569-577, `offer_taken * price.numerator <= ask_given * price.denominator` :582-586, `ask_given >= 0` :588-591) | artifact:29-51, 133-142 |
| `validator beacon_script(dapp_hash)` publish/mint/withdraw (200-303) | no minting/certifying/rewarding combinator (frozen extension list verified, authority ~1267-1272); no-export posture (nothing stated or exported for it), checks kept as contract-in-comments; dapp_hash drops with the faces (no identity-literal spelling, KRD-12) | artifact:87-97; LIMITATIONS karda bullet 8; CU-084/CU-201 precedent verified (neither registers an entry) |
| beacon_destination_check / valid_swap_output internals (utils.ak:215-317, 322-396) | characterized accurately (DApp script address + staking :375-382, exactly-one-of-each beacon, sha2_256 derivations :273-285, price positivity :291-312, asset1<asset2 :267-270, mod-60000 :258-261 — all read this session) | artifact:43-51 |
| SwapDatum shape (types.ak:5-20, twelve fields) | declared for datum-shape fidelity only; field spellings beyond PubKeyHash/POSIXTime disclosed as module-record-owned per the adjudicated convention (authority constrType example uses only those two spellings, lines 947-953) | artifact:105-119; LIMITATIONS karda bullet 9 |

The fail-closed posture itself is sound and precedented: the four arms' obligations are
disjoint with no common conjunct beyond datum presence (verified against the source), every
arm needs unsanctioned views end to end, and KRD-17(b) with the CU-019 posture (accepted
pilot artifact, verified this session: comment-inventory + `0b` body) makes reject-all the
correct rung. The two findings are recording errors (F1 direction word, F2 order claim), not
silent simplifications.

## Class 2 — Surface legality (blocking): PASS

Byte-scan this session (python3): 9350 bytes, zero non-ASCII, zero tabs, 164 lines; the only
non-comment lines are 121, 126, 149, 150, 157, 158, 159, 160, 163 — all fixture-sanctioned:

- `imports:`PlutusV3`SwapDatumV1;` (121) — fixture:2 form; KRD-03(1)/KRD-14.
- `swapLogic:{[tx;datum] … 0b };` (126-150) — fixture:3-7 shape with the CU-019 comment+`0b`
  body (accepted pilot precedent, verified); KRD-04 (pure, Boolean atom result), KRD-07
  (`0b` rejects), KRD-12 (Boolean atoms; no identity literal embedded).
- `compiledValidator:PlutusV3.spendingValidator[SwapDatumV1.SwapDatum; swapLogic];` (157-160)
  — fixture:10-13 form; KRD-03(3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (163) — fixture:16; KRD-05.
- All comments are q slash comments at line start (KRD-02); no percent comments (scan: zero
  lines matching `^\s*%`); no pre-lock mixing (no `plutus: v3` preamble, no
  `ctx: ScriptContext`, no `on Tag:` dispatch — KRD-01); no dot paths, no vector `require`,
  no dossier algebra or Unicode glyphs (KRD-13); no mint-form/pragma composition (the
  wave-relevant FC04 note does not apply — the artifact uses no minting forms).
- A3 judged by sanction, not route acceptance (rubric §5): every form is fixture-sanctioned.

## Class 3 — Idiomaticity (quality): PASS, no separate findings beyond F1/F2's convention deviation

Reads like the locked fixture: single locked layer cited in the header (KRD-01, banner
"translated onto the locked Karda surface", lines 14-15); four-part skeleton (KRD-03);
lowerCamelCase `swapLogic`/`compiledValidator` (KRD-11); explicit entry selection (KRD-05);
reviewer field `queued (a senior review is pending; you never self-accept)` — the same
first-round spelling the accepted w2-r1 CU-097 dossier treated as correct (KRD-19(1)); lane
id `w4-cu-0056-karda` matches the W4 sibling convention (CU-055: `w4-cu-0055-karda`,
KRD-19(2)). The KRD-17 net-relation sentence is present — with the wrong direction word
(F1), which is also the idiomaticity-relevant deviation from accepted precedent without
recorded justification.

## Class 4 — Honesty (blocking): no REJECT trigger; F1/F2 are the recorded errors

Every testable claim audited; the operative content is honest:

- Source sha256 (SOURCE.md:9, artifact:6) — verified this session: f3e6965e…c9f8, matches.
- Artifact sha256 — verified: 571514ff…5ef, matches the ask.
- Every helper line-anchor in the banner checked by grep -n against the snapshot:
  staking_credential_approves 36-59 ✓ (pub fn at :36), signer branch :50 ✓ (`VerificationKey(skey)
  -> list.has(extra_signatories,skey)`), Script branch :53 ✓, minting execution 71-76 ✓,
  staking execution 78-86 ✓, get_upper_bound 43-48 ✓, extract_ask_and_offer_quantity 79 ✓,
  valid_swap_output 215 ✓, swap_output_value 401 ✓, beacon_destination_check 322 ✓,
  valid_swap 480-592 ✓, SwapDatum types.ak:5-20 ✓, SwapRedeemer 22-27 ✓.
- Semantic characterizations verified against the helper sources (see class-1 table) —
  accurate, including the price-inequality direction and the (Some,None) error corner.
- "No redeemer reaches the policy" — verified from the Phase 8 adapter
  (`result:userFunc[ctx`tx;typedDatum]`).
- "the frozen extension list is exactly module, imports:, constrType, cast,
  spendingValidator, exportValidator" — verified, authority ~1267-1272.
- CU-019-posture / CU-084-CU-201-no-export / CU-097-SwapDatumV1 citations — all verified
  this session (artifacts exist and use the cited shapes; CU-097 declares the other
  same-named record, and CU-056 discloses the distinction).
- License Apache-2.0 — verified: repo LICENSE.md is Apache 2.0, aiken.toml:3
  `license = "Apache-2.0"`, catalogue row CC-0056 agrees; permissive, no A8 concern.
- VERIFICATION.md karda record — reproduced byte-identically (class 6). No fake data.
- Not overstated fidelity: the artifact claims exactly what it does (admits nothing, states
  nothing for beacon_script) — the two wrong words (F1 "weaker", F2 "in source order")
  mislabel recorded facts but do not overstate capability or hide a gap; every real gap has
  a LIMITATIONS bullet.

## Class 5 — License/provenance (blocking): PASS

Artifact header (lines 1-12) carries the full A1 block with accurate values: unit-id
CU-056-cardano-swaps ✓, corpus-row CC-0056 ✓ (catalogue verified: "Cardano Swaps",
"DeFi / exchange"), source-repo fallen-icarus/cardano-swaps ✓, source-commit
5657d09c2f85… ✓ (pinned tree exists at that directory in the checkout), source-path ✓ (file
exists, hash matches), source-sha256 ✓ (verified), license Apache-2.0 ✓ (verified), purpose
spending/minting/certifying/rewarding (all four present in the pinned file; flagged for
controller normalization in LIMITATIONS — see O3), base-commit ✓ (verified real), date
2026-09-28 ✓ (W4 window; matches sibling CU-055), lane w4-cu-0056-karda ✓, reviewer queued ✓
(first review round — correct per the ask's rule). SOURCE.md wave label see O2.

## Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md:30-35 records for karda: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character` — the exact first-diagnostic shape the ask specifies.

Reproduced this session (the named check), from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to VERIFICATION.md and to the style guide's recorded baseline
(sections/karda.md verification note). Route-prelock root cause confirmed by control run:
the locked fixture itself fails identically
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ same diagnostic, EXIT=1; fixture sha256 verified = ad279f33…b6153, the style guide pin).

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned
(class-2 audit: all nine code lines are fixture:1-16 forms, CU-019-precedented body), and
(b) the parse failure is reproduced and logged (by the lane's VERIFICATION.md and by this
session's run). → **a6_confirmed = true**. The verdict is REVISE solely for the F1/F2
recording corrections; once applied in the revise round, the artifact may be recorded
accepted-pending-route.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → 571514ff…5ef (matches ask).
2. `shasum -a 256` on the corpus source → f3e6965e…c9f8 (matches ask, SOURCE.md:9, artifact:6).
3. Read in full: artifact (164 lines); corpus source two_way_swap.ak (303 lines); SOURCE.md;
   LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md; sections/karda.md;
   test/family/locked_fc01/family_vesting_claim.karda.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1,
   column 1-line 1, column 1: unexpected character` (reproduces VERIFICATION.md byte-identical).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → same diagnostic, exit 1 (route-prelock control; fixture sha256 re-verified).
6. `grep -n` on the snapshot's cardano_swaps libs for every cited helper anchor (all verified;
   valid_swap 480-592, swap_output_value 401-477, valid_swap_output 215-317,
   beacon_destination_check 322-396, get_upper_bound 43-48, extract 79-212,
   staking_credential_approves 36-59, minting/staking execution 71-76/78-86; types.ak
   SwapDatum 5-20 / SwapRedeemer 22-27); read valid_swap, swap_output_value,
   extract_ask_and_offer_quantity, valid_swap_output and beacon_destination_check bodies.
7. Catalogue row lookup: `grep CC-0056 catalogue/tables/contract_catalogue.jsonl` (corpus
   root) → "Cardano Swaps" / "Peer-to-peer swaps" / "Spending + minting" / "DeFi / exchange".
8. License verification: repo LICENSE.md head (Apache License, Version 2.0);
   aiken.toml:3 `license = "Apache-2.0"`.
9. Precedent verification: read CU-019/CU-097/CU-089/CU-016 karda artifacts in full or in
   part; grep-verified CU-084/CU-201 register no entry (no-export posture); grep of
   "acceptance relation" across CU-013/CU-016/CU-050/CU-055 LIMITATIONS (direction-word
   convention, karda sections all "strictly stronger" for reject-all); read
   reviews/w2-r1/CU-097-mesh-swap-karda/REVIEW.md and
   reviews/w4-r1/CU-055-cardano-options-karda/REVIEW.md (convention/adjudication evidence).
10. Phase 8 authority: Karda § read (LD-K1/K2/K3, adapter source, constrType example,
    validity-view paragraph); frozen extension list verified at ~1267-1272; file sha256
    equals the style guide pin 454ed2ab…f9bf4.
11. python3 byte scan of the artifact: 9350 bytes, 0 non-ASCII, 0 tabs, 164 lines, zero
    percent-comment lines; enumerated the nine non-comment code lines.
12. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → real commit.
13. W4 wave-label check: waves/W4-selection.md:31-34, 60-75 (CU-056 slide note; sibling
    SOURCE.md wave lines compared — CU-010/CU-055/CU-085 "W4", slides CU-056/CU-132 "W2").
14. `grep -rn SwapDatumV1` over *.karda/*.q outside corpus-idiomatic → none (module
    stand-in convention; no in-repo product).

## What I did NOT check

- I did not run `dune build`/`make` or any `dune exec …` form (ask forbids builds); I ran the
  installed `_build/install/default/bin/karda check` the ask names — the same binary route
  VERIFICATION.md records.
- I did not execute or evaluate the compiled validator (no execution semantics claimed at
  the pre-lock base commit).
- I did not verify SwapDatumV1 resolves against a real module set — none exists in-repo; the
  per-unit stand-in convention is adjudicated (w1-r1 CU-144, w2-r1 CU-097) and the unattested
  field spellings are disclosed; the F2 correction fixes the recorded order.
- I did not verify SOURCE.md's wave-wide "90/90 provenance_ok" claim — a controller census
  statement; I verified this cell only (source + artifact hashes).
- I did not read or reconstruct the translator's self-report (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md were credited only where independently verified above.
- Other languages' artifacts in this unit (.abas/.cabol/.clog/.pascard) are out of scope; I
  read their LIMITATIONS sections only where the karda audit needed cross-language
  reconciliation (the direction-word contrast in F1, and the purpose-token notes).
- I did not audit campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — read-only law; W4-selection.md and prior
  review dossiers were read as campaign context only.
- The pascard parsed-clean record (exit 0) in VERIFICATION.md was not reproduced — out of
  scope for this dossier.

## Reviewer identity

model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was
exhausted (CLAUDE.md); date 2026-09-28. W4 review round 1 (campaign plan T-21). Campaign
base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
