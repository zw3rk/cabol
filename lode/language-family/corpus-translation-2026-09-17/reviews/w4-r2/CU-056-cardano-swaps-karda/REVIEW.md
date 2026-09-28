# Senior review (W4 round 2 — FINAL) — CU-056-cardano-swaps × karda

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the route rejects the
locked surface) — final at this round per L-5.

- unit_id: CU-056-cardano-swaps
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.karda
- artifact sha256 (verified this session): ced844927cc0a7c7b83f4f57893aa2fbea25e9423984bba913ac79f5ba54c6d1 (matches the review ask; differs from the round-1 bytes 571514ff…5ef, as expected after the revise)
- corpus source: repositories/fallen-icarus/cardano-swaps/5657d09c2f85/aiken/validators/two_way_swap.ak under the corpus checkout; sha256 verified this session: f3e6965eb4817d44d2ba2055c4f5d5c4e7c5344f9fa22f5374b1edcbf553c9f8 (matches the ask, SOURCE.md:9, artifact:6); read IN FULL (303 lines)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28 (as directed by the review ask); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real this session); W4 review round 2 (campaign plan T-21/L-5)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law, §5 surface-baseline caveat)
- round-1 dossier read: reviews/w4-r1/CU-056-cardano-swaps-karda/REVIEW.md (REVISE, two findings F1/F2)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (read in full; sha256 verified this session = ad279f33…b6153, the style guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab…f9bf4, the style guide pin; Karda § grepped and read), examples/family/contracts/ FC00–FC07 (pre-lock per KRD-01 — authority over idiom only where the style guide cites them)

## Round-1 corrections — verification on the current bytes

The revision diff was itself verified: `git diff 7d4a1a0ee 2059ebb15 -- <unit dir>` (run this
session) shows the only changes to the unit are (a) the F1 word fix in the artifact banner and
LIMITATIONS.md karda line 60, (b) the F2 field-list rewrite in the artifact banner, (c) a blank
line before `## cardalog` in LIMITATIONS.md, and (d) the VERIFICATION.md karda re-gate
annotation. `git diff HEAD -- <unit dir>` is empty — the working tree equals the revise commit
2059ebb15. The nine non-comment code lines are untouched by the revision.

- **F1 (direction word) — applied-exactly.** Artifact banner lines 99-104 now read "the
  artifact is strictly stronger than the source -- it admits no spend (liveness loss only),
  while the source admits properly authorized, beacon-carrying, and correctly priced swap
  spends" — the round-1 suggested sentence verbatim, including the "(liveness loss only)"
  clause. LIMITATIONS.md karda line 60 now reads "net acceptance relation strictly stronger
  than the source" (was "strictly weaker"). Direction now matches the campaign convention
  verified this session across sibling karda sections (CU-016 LIMITATIONS.md:65, CU-050:73,
  CU-055:70 — all "strictly stronger" for reject-all) and the facts (the policy body is `0b`,
  artifact:152 — accepts nothing).
- **F2 (SwapDatum field order) — applied-exactly, via correction option (a).** Artifact banner
  lines 108-115 now list beacon_id, pair_beacon, asset1_id, asset1_name, asset1_beacon,
  asset2_id, asset2_name, asset2_beacon, asset1_price, asset2_price, prev_input, expiration
  with per-field parenthetical type annotations. Verified this session against
  aiken/lib/cardano_swaps/two_way_swap/types.ak:7-18 (read in full): the declaration order is
  exactly that (beacon_id:7, pair_beacon:8, asset1_id:9, asset1_name:10, asset1_beacon:11,
  asset2_id:12, asset2_name:13, asset2_beacon:14, asset1_price:15, asset2_price:16,
  prev_input:17, expiration:18), and the "in source order (types.ak:5-20)" claim now matches
  (SwapDatum spans types.ak:5-20). Each type annotation matches the source field type
  (PolicyId→policy-id byte string, AssetName→asset-name byte string, Rational→
  numerator/denominator rational record, Option<OutputReference>→optional output reference,
  Option<Int>→optional integer). The round-1 mirror clause ("LIMITATIONS.md karda line 69 if it
  restates the order") is vacuous — that bullet names only the spelling families, not the
  order; correct as-is.

The revision introduced no new defects: the diff is confined to the two corrections plus the
benign blank line and the re-gate annotation; the surface scan and parse evidence below were
re-run on the post-revision bytes.

## Findings

No blocking findings in any of the six classes. Non-blocking observations (recorded for the
controller; no artifact change demanded):

- O1 (carried from round 1, unchanged by the revision): banner line 80-81 compresses the
  validity-view story to "the only sanctioned time view is the effective finite lower bound
  tx[`validity;`from]". The authority also documents `tx[`validity]` ("The complete interval
  remains available through tx[`validity]", PHASE8 line 982, read this session), and the cited
  CU-089 precedent words it precisely ("the only documented validity views are tx[`validity]
  and tx[`validity;`from]", CU-089 karda:40-41, read this session). The artifact's operative
  conclusion — the upper-bound legs are unstatable — matches the adjudicated CU-089 outcome
  (no sanctioned view exposes the upper bound as a comparable value; the only documented
  depth-indexing is `;from`, and unknown keys fail checking, KRD-06), so nothing downstream
  changes; only the prose elides the interval-record view. Not a class-1 item: no
  policy-bearing literal, branch, or operator is missing, altered, or inverted, and the gap is
  recorded in LIMITATIONS karda bullet on the upper bound regardless.
- O2 (carried, controller-side): SOURCE.md:5 reads "Category / wave: DeFi / exchange / W2"
  while SOURCE.md:14 records "Wave W4". Verified this session against
  waves/W4-selection.md:31-34 and :67 — CU-056 is a W2-inventory-tagged row deliberately slid
  to W4 ("borderline W4" note); the other slide (CU-132) shows the same SOURCE.md pattern, and
  the artifact header carries the correct unit-based lane `w4-cu-0056-karda`. A labeling
  ambiguity on slid rows, not an artifact defect.
- O3 (carried): header purpose token "spending/minting/certifying/rewarding" vs the
  catalogue's coarser "Spending + minting" (CC-0056, verified this session in
  catalogue/tables/contract_catalogue.jsonl). All four purposes are genuinely present in the
  pinned file (spend two_way_swap.ak:19, publish :201, mint :212, withdraw :256 — all read
  this session), the banner explains the mapping (artifact:53-55), and LIMITATIONS flags the
  token for controller normalization. Honest recording, judged per the ask's dual-purpose rule.
- O4 (carried): the banner's staking_credential_approves summary (artifact:20-23) covers the
  key-signs (common/utils.ak:50) and script-withdrawal (:53) branches but omits the None→True
  auto-approve (:45) and Pointer→False (:57) corners (all read this session). The whole leg is
  dropped and recorded as inexpressible (LIMITATIONS karda bullet 3), so no acceptance
  behavior turns on the summary.
- O5 (carried): SwapDatumV1 is reused from CU-097 for a different 12-field record; the banner
  discloses the same-name distinction (artifact:119-122). No in-repo module by that name
  exists outside corpus-idiomatic (grep this session over examples/, test/, src/ *.karda/*.q
  → none) — the per-unit stand-in convention, adjudicated accepted.

## Class 1 — Fidelity (blocking): PASS

Full policy inventory of the pinned source re-traced against the artifact and LIMITATIONS.md
on the current bytes; nothing silently simplified, no purpose swap:

| Source element (two_way_swap.ak line) | Disposition | Evidence |
|---|---|---|
| `validator swap_script` spending purpose (18-198) | pinned by `PlutusV3.spendingValidator` (artifact:160-163) | fixture:10-13 |
| `expect Some(SwapDatum{…})` all four arms (28, 50, 94-107, 160-173 — all read this session) | combinator's required-Just datum; argued to match all four arms | artifact:155-159; KRD-15(3) |
| Redeemer four arms (20-196; types.ak:22-27) | redeemer never reaches the policy — verified from the Phase 8 adapter (`result:userFunc[ctx`tx;typedDatum]`, authority line 922, grepped this session); recorded gap, obligations inventoried in policy comments | artifact:62-66, 127-151; LIMITATIONS karda bullet 2 |
| SpendWithMint: staking approval (31-34) + minting execution (37-40) | dropped, no surrogate, recorded (no address/mint views, KRD-15(5),(6); signer subject address-derived via `addr` from find_input — source:27,33; no KRD-19(3) relocation: swap_script takes no parameter (source:18) and SwapDatum carries no credential field (types.ak:7-18)) | artifact:66-85, 130-133; LIMITATIONS karda bullets 2-3 |
| SpendWithStake: staking approval + staking-script execution (43-63) | dropped, recorded (no withdrawals view) | artifact:134-135; LIMITATIONS karda bullet 3 |
| TakeAsset1/TakeAsset2 → valid_swap (67-129, 133-195; False at 127 / True at 193) | dropped wholesale as unsanctionable (IO/value traversal, inline-datum reads, arithmetic, upper-bound view); obligations inventoried verbatim in policy comments | artifact:136-151; LIMITATIONS karda bullets 4-7 |
| valid_swap internals (utils.ak:480-592 — read in full this session) | characterized accurately: expiration fence `hereafter <= expir` (:517-521), (Some,None) error corner (:521), ada leg `ada_o - ada_i >= 0` skipped when ada in pair (:569-577), price bound `offer_taken * price.numerator <= ask_given * price.denominator` (:582-585), ask flux `ask_given >= 0` (:588-591) | artifact:29-38, 136-145 |
| extract_ask_and_offer_quantity (utils.ak:79-212 — read this session) | exactly-one-of-each beacon (`n == 1` per beacon, :98-114) and no-extraneous-assets (errors at :141/:151/:157/:160/:164/:176/:179/:191/:194/:197) — banner wording accurate | artifact:32-33 |
| `validator beacon_script(dapp_hash)` publish/mint/withdraw (200-303) | no minting/certifying/rewarding combinator (frozen extension list verified this session: "Freeze module, top-level imports:, namespace resolution, constrType, cast, spendingValidator, and exportValidator", authority ~1266-1269); no-export posture (nothing stated or exported for it), checks kept as contract-in-comments; dapp_hash drops with the faces (no identity-literal spelling, KRD-12, open decision per authority "Open decisions" list) | artifact:87-97; LIMITATIONS karda bullet 8 |
| beacon_destination_check / valid_swap_output internals (utils.ak:215-317, 322-396 — read this session) | characterized accurately: DApp script address + staking (`pay == Script(dapp_hash) && is_some(stake)`, :375-382), exactly-three-beacon pattern (:373), sha2_256 derivations (:273-289), price positivity (:291-313), asset1<asset2 (:267-270), mod-60000 (:258-261) | artifact:43-51 |
| SwapDatum shape (types.ak:5-20, twelve fields) | declared for datum-shape fidelity only; field order now correct (F2 fix verified); field spellings beyond PubKeyHash/POSIXTime disclosed as module-record-owned (authority constrType example uses only those two spellings, ~955-958) | artifact:106-122; LIMITATIONS karda bullet 9 |

The fail-closed posture is sound and precedented: the four arms' obligations are disjoint with
no common conjunct beyond datum presence (verified against the source this session), every arm
needs unsanctioned views end to end, and KRD-17(b) with the CU-019 posture (verified this
session: CU-019 karda:36 comment "policy fails closed (a 0b result rejects every spend)", :61
body `0b`) makes reject-all the correct rung. Round-1's two findings were recording errors,
both now fixed exactly; the corrected records (direction word, field order) match the source
and the campaign convention.

## Class 2 — Surface legality (blocking): PASS

Byte-scan this session (python3): 9477 bytes, 167 lines, zero non-ASCII, zero tabs, zero
percent-comment lines. The only non-comment lines are 124, 129, 152, 153, 160, 161, 162, 163,
166 — all fixture-sanctioned:

- `imports:`PlutusV3`SwapDatumV1;` (124) — fixture:2 form; KRD-03(1)/KRD-14.
- `swapLogic:{[tx;datum] … 0b };` (129-153) — fixture:3-7 shape with the CU-019 comment+`0b`
  body (accepted pilot precedent, verified this session); KRD-04 (pure, Boolean atom result),
  KRD-07 (`0b` rejects; KRD-17(b) reject-all rung explicitly permits "a policy lambda that
  never admits"), KRD-12 (Boolean atoms; no identity literal embedded).
- `compiledValidator:PlutusV3.spendingValidator[SwapDatumV1.SwapDatum; swapLogic];` (160-163)
  — fixture:10-13 form; KRD-03(3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (166) — fixture:16; KRD-05.
- All comments are slash comments at line start (KRD-02; zero `^\s*%` lines in the scan); no
  pre-lock mixing (no `plutus: v3` preamble, no `ctx: ScriptContext`, no `on Tag:` dispatch —
  KRD-01); no dot paths, no vector `require`, no dossier algebra or Unicode glyphs (KRD-13);
  the artifact uses no minting forms, so the canonical-minting-shell restriction on
  Context.Tx.MintsExactlyOne / Context.Tx.AuthoritySpent does not apply.
- A3 judged by sanction, not route acceptance (rubric §5): every form is fixture-sanctioned.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like the locked fixture: single locked layer cited in the header (KRD-01, banner
"translated onto the locked Karda surface", artifact:14-15); four-part skeleton (KRD-03);
lowerCamelCase `swapLogic`/`compiledValidator` (KRD-11); explicit entry selection (KRD-05);
reviewer field `queued (a senior review is pending; you never self-accept)` — correct for an
unaccepted artifact at this round per the ask's rule (the round-1 REVISE left it unaccepted;
the ledger records the reviews); lane id `w4-cu-0056-karda` matches the W4 sibling convention
(KRD-19(2)). The KRD-17 net-relation sentence is present and now carries the correct direction
word matching every accepted reject-all karda precedent (CU-016:65, CU-050:73, CU-055:70 —
grepped this session).

## Class 4 — Honesty (blocking): PASS, no REJECT trigger

Every testable claim in SOURCE.md / LIMITATIONS.md / the banner audited on the current bytes;
the operative content is honest:

- Source sha256 (SOURCE.md:9, artifact:6) — verified this session: f3e6965e…c9f8, matches.
- Artifact sha256 — verified: ced844927cc0a7c7b83f4f57893aa2fbea25e9423984bba913ac79f5ba54c6d1,
  matches the ask.
- Every helper line-anchor in the banner checked this session by reading the snapshot sources:
  staking_credential_approves common/utils.ak:36-59 ✓ (pub fn at :36), VerificationKey branch
  :50 ✓, Script branch :53 ✓, has_beacon_script_minting_execution :71-76 ✓,
  has_beacon_script_staking_execution :78-86 ✓, get_upper_bound :43-48 ✓,
  extract_ask_and_offer_quantity :79 ✓, valid_swap_output :215 ✓, swap_output_value :401 ✓,
  beacon_destination_check :322 ✓, valid_swap :480-592 ✓; types.ak SwapDatum :5-20 ✓,
  SwapRedeemer :22-27 ✓; call sites in the validator (31-34, 37-40, 59-62, 127, 193) ✓.
- Semantic characterizations verified against the helper sources (class-1 table) — accurate,
  including the price-inequality direction, the (Some,None) error corner, and the ada-leg
  skip condition.
- "No redeemer reaches the policy" — verified from the Phase 8 adapter (authority line 922).
- "the frozen extension list is exactly module, imports:, constrType, cast,
  spendingValidator, exportValidator" — verified (authority ~1266-1269).
- CU-019-posture / CU-084+CU-201-no-export (zero `exportValidator[` registrations, grepped
  this session) / CU-097-SwapDatumV1-stand-in (imports :79, use :105 — the other same-named
  record, distinction disclosed at artifact:119-122) / CU-089-validity-wording — all verified
  this session.
- License Apache-2.0 — verified: repo LICENSE.md head (Apache License, Version 2.0);
  aiken/aiken.toml:3 `license = "Apache-2.0"`; catalogue row CC-0056 agrees ("Cardano Swaps",
  "Peer-to-peer swaps", "Spending + minting", "DeFi / exchange"). Permissive, no A8 concern.
- VERIFICATION.md karda record — reproduced byte-identically this session (class 6); the
  "(re-gated post w4-r1-revise 2026-09-28)" annotation is consistent with my own reproduction
  on the post-revision bytes. No fake data.
- Not overstated fidelity: the artifact claims exactly what it does (admits nothing on the
  spending face; states and exports nothing for beacon_script) — and after the F1/F2 fixes the
  recorded facts (direction word, field order) match reality; every real gap has a LIMITATIONS
  bullet.

## Class 5 — License/provenance (blocking): PASS

Artifact header (lines 1-12) carries the full A1 block with accurate values: unit-id
CU-056-cardano-swaps ✓, corpus-row CC-0056 ✓ (catalogue verified), source-repo
fallen-icarus/cardano-swaps ✓, source-commit 5657d09c2f85… ✓ (pinned tree exists),
source-path aiken/validators/two_way_swap.ak ✓ (file exists, hash matches), source-sha256 ✓
(verified), license Apache-2.0 ✓ (verified), purpose spending/minting/certifying/rewarding
(all four present in the pinned file; flagged for controller normalization — O3), base-commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f ✓ (verified real via git rev-parse), date 2026-09-28
✓ (W4 window), lane w4-cu-0056-karda ✓, reviewer queued ✓ (correct for this round per the
ask). SOURCE.md wave label see O2 (controller-side slide labeling).

## Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md:30-35 records for karda: command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock` (annotated "re-gated post w4-r1-revise 2026-09-28"), diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — the exact
first-diagnostic shape the ask specifies.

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
→ same diagnostic, EXIT=1; fixture sha256 verified this session = ad279f33…b6153, the style
guide pin).

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned
(class-2 audit: all nine code lines are fixture:1-16 forms, CU-019-precedented body), and
(b) the parse failure is reproduced and logged (by the lane's VERIFICATION.md and by this
session's run). → **a6_confirmed = true**, and the route rejects → the artifact is recorded
**accepted-pending-route**.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → ced844927cc0a7c7b83f4f57893aa2fbea25e9423984bba913ac79f5ba54c6d1 (matches the ask).
2. `shasum -a 256` on the corpus source → f3e6965e…c9f8 (matches the ask, SOURCE.md:9, artifact:6).
3. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → real commit.
4. Read in full: artifact (167 lines); corpus source two_way_swap.ak (303 lines);
   two_way_swap/types.ak (32 lines); common/utils.ak lines 1-87; two_way_swap/utils.ak lines
   79-212, 215-396, 480-592; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md;
   sections/karda.md; test/family/locked_fc01/family_vesting_claim.karda; round-1 REVIEW.md.
5. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column
   1-line 1, column 1: unexpected character` (reproduces VERIFICATION.md byte-identical; the
   ask's named check).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → same diagnostic, exit 1 (route-prelock control); fixture sha256 = ad279f33…b6153 and
   PHASE8-DESIGN-ACTIONS.html sha256 = 454ed2ab…f9bf4, both equal the style guide pins.
7. python3 byte scan of the artifact: 9477 bytes, 0 non-ASCII, 0 tabs, 167 lines, zero
   percent-comment lines; enumerated the nine non-comment code lines.
8. Catalogue row lookup: `grep CC-0056 catalogue/tables/contract_catalogue.jsonl` (corpus root)
   → "Cardano Swaps" / "Peer-to-peer swaps" / "Spending + minting" / "DeFi / exchange".
9. License verification: repo LICENSE.md head (Apache License, Version 2.0);
   aiken/aiken.toml:3 `license = "Apache-2.0"`.
10. Phase 8 authority: grepped and read — adapter `result:userFunc[ctx`tx;typedDatum]`
    (:922), extension freeze list (~1266-1269), validity views incl. `tx[`validity]`
    (:978-982), constrType spellings (~955-958), open-decisions identity-literal item.
11. Precedent verification: CU-019 karda (0b posture, :36/:61); CU-084 karda (0
    `exportValidator[` registrations); CU-201 karda (no exportValidator code line); CU-097
    karda (SwapDatumV1 imports :79 / use :105); CU-089 karda:40-44 (validity-view wording);
    grep "strictly stronger" across CU-016/CU-050/CU-055 LIMITATIONS karda sections
    (direction-word convention).
12. `git diff 7d4a1a0ee 2059ebb15 -- <unit dir>` → the exact revision diff (F1+F2 corrections,
    blank line, re-gate annotation; nothing else); `git diff HEAD -- <unit dir>` → empty
    (working tree = revise commit 2059ebb15).
13. W4 wave-label check: waves/W4-selection.md:31-34 and :67 (CU-056 slide note, "borderline
    W4").
14. `grep -rn SwapDatumV1` over *.karda/*.q in examples/, test/, src/ excluding
    corpus-idiomatic → none (module stand-in convention; no in-repo product).

## What I did NOT check

- I did not run `dune build`/`make` or any `dune exec …` form (ask forbids builds); I ran the
  installed `_build/install/default/bin/karda check` the ask names — the same binary route
  VERIFICATION.md records.
- I did not execute or evaluate the compiled validator (no execution semantics claimed at the
  pre-lock base commit).
- I did not verify SwapDatumV1 resolves against a real module set — none exists in-repo; the
  per-unit stand-in convention is adjudicated (CU-097) and the unattested field spellings are
  disclosed; the recorded order is now source-true (F2 fix verified against types.ak).
- I did not verify SOURCE.md's wave-wide "90/90 provenance_ok" claim — a controller census
  statement; I verified this cell only (source + artifact hashes).
- I did not read or reconstruct the translator's self-report (bias control, plan §9);
  SOURCE.md/LIMITATIONS.md were credited only where independently verified above.
- Other languages' artifacts in this unit (.abas/.cabol/.clog/.pascard) are out of scope; I
  read their LIMITATIONS sections only for cross-language reconciliation (direction-word
  contrast, purpose tokens).
- I did not audit campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — read-only law; W4-selection.md and the
  round-1 dossier were read as campaign context only.
- The pascard parsed-clean record (exit 0) and the cabol/adabasic/cardalog parse records in
  VERIFICATION.md were not reproduced — out of scope for this dossier.

## Reviewer identity

model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was
exhausted (CLAUDE.md); date 2026-09-28 (as directed by the review ask). W4 review round 2
(campaign plan T-21/L-5 — second and final revise round). Campaign base commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
