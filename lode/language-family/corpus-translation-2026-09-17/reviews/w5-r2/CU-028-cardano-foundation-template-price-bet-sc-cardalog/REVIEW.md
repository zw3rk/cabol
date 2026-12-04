# REVIEW — CU-028-cardano-foundation-template-price-bet-sc × cardalog (W5 round 2, FINAL)

- **Verdict: ACCEPT** (accepted-pending-route per A6 — a6_confirmed true, route rejects the
  locked surface; recorded evidence, not a defect)
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the parse
  failure was reproduced by me and is logged in VERIFICATION.md)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md); date 2026-09-30; campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 2 (campaign plan T-21/L-5,
  final round).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog`
  (sha256 `dc534fb78caa59b241d78a458b26cd390353e8e99cdd315176ae39a6cf831a3d` — recomputed
  this session, matches the ask; 291 lines)
- **Corpus source of record:** `.../repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/pricebet/fullstack/scalus/PricebetValidator.scala`
  (sha256 `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329` — recomputed
  this session, matches the expected pin; read in full, 165 lines)
- Bias control observed: translator/reviser self-reports neither requested nor
  reconstructed; SOURCE.md/LIMITATIONS.md treated as controller-assembled claims and audited
  against reality; none credited as proof.

---

## Round-1 corrections — verification on the current bytes

The revision (commit `b78835356`, "W5 revise round 1 (L-5) — 16/16 lanes applied reviewer
corrections") changed the `.clog` in `%`-comment lines ONLY — `git diff c0069de32 b78835356 --
<artifact> | grep -E "^[-+]" | grep -vcE "^[-+]\s*%"` → `0`. The clause set is byte-identical
to round 1, exactly as the round-1 verdict directed ("documentation-only; do NOT add a
selecting Win clause").

1. **F1 (Win fence unspellability → attested spelling): applied-exactly.** Artifact
   :105-128 now records the negated helper's reduction (F <= deadline on finite lower
   bounds, vacuous accept on non-finite), spells the attested form
   `tx_validity_start(TxInfo, From), Deadline >= From`, corrects the grep record
   ("`=<' is not the corpus token (corrected record: `<=` in 26+ cardalog artifacts, `>=` in
   the locked fixture)"), states boundary-tick exactness and the non-finite corner as a
   disclosed strengthening, marks the fence "expressible but NOT carried", and re-grounds
   Win's fail-closed posture on the remaining gaps — the "expressible residue" sentence now
   reads "the player's signature plus the deadline fence above". LIMITATIONS.md:69 carries
   the same corrected record. Every line citation in the corrected text verified by me this
   session (see checks 5-7).
2. **F2 (net-relation token): applied-exactly.** Artifact :185-195 reads "neither weaker
   nor stronger" with both directions spelled (Join/Win reject-all stronger; payload-carrying
   Constr 2 wider). LIMITATIONS.md:75: "Net relation claimed: neither weaker nor stronger —
   strictly stronger on Join and Win (reject-all) ..., strictly wider on payload-carrying
   Constr 2 redeemers".
3. **F3 (LD-D3 note in LIMITATIONS.md): applied-exactly.** LIMITATIONS.md:73 (cardalog A6
   bullet) now lists "the LD-D3 directive forms (:- predicate/1, :- argument/4,
   :- determinism/2 — CLG-12 authority-sanctioned supplemental, noted here per CLG-12)".
4. **F4 (attestation-sweep strata): applied-exactly.** Artifact :129-137 now restricts the
   locked-surface list to "only tx_signer/2 and tx_validity_start/2" and names
   "tx_redeemer_constr/1, tx_validity_strict_after/1 and tx_validity_lower/1" pre-lock
   attested with citations — all five citations verified by me against the canonical files
   (check 4).

## Rubric class 1 — Fidelity (blocking): PASS

Re-traced every policy-bearing element of the source against the revised artifact (code
region unchanged from round 1; I verified it afresh against my own full source read):

- Datum envelope `datum.getOrFail` (source :54) → head `just(...)` (artifact :283-284);
  Nothing envelope fails the head — recorded (:25-28). ✓
- `PricebetState(owner, player, deadline, exchangeRate)` (source :30-36) →
  `pricebet_state(Owner, _Player, Deadline, _ExchangeRate)` (artifact :284-287): 4 fields,
  source order. `_ExchangeRate`/`_Player` named schema-checked ignores, both never read by
  the carried leg — recorded with accurate reasoning (:36-53). ✓
- Redeemer enum order Join/Win/Timeout (source :40-42) → `join_tag(0). win_tag(1).
  timeout_tag(2).` (artifact :259-261); Win's payload (source :41) recorded unreachable
  (:59-63, LIMITATIONS :70). ✓
- Join (source :60-99) fail-closed; every sub-check recorded with line cites I verified
  against the source read (:62 isEmpty, :65-70 continuation census, :73 getLovelace, :76-79
  doubling, :82-85 inline datum, :88-90 player+signature, :93-99 unchanged equalities).
  `join_tag(0)` kept, no selecting clause (:259, :263-264). ✓
- Win (source :101-145) fail-closed; every sub-check recorded with accurate cites (:103
  isDefined, :104-105 signature, :108 fence — now with the CORRECTED spellability record,
  :110 reference-input index, :111-115 credential match with the :112 pubkey arm, :117-126
  beacon quantityOf with the "ORACLE" constant at :159, :128-131 OracleState inline datum,
  :134-138 timestamp fence, :140-145 cross-multiplied rate). `win_tag(1)` kept, no selecting
  clause. ✓
- Timeout (source :147-152) fully translated: `tx.signatories.exists(_ === state.owner)`
  (:149) → `tx_signer(TxInfo, Owner)` (artifact :290); `validRange.isEntirelyAfter(deadline)`
  (:152) → `tx_validity_strict_after(Deadline)` (artifact :291). I re-derived the helper
  reduction against the vendored Scalus source myself (check 7): inclusive arm
  `time < fromTime`, exclusive arm `time <= fromTime` (v1/Contexts.scala:256-257), so every
  finite arm of the unnegated helper ⇔ effective-lower-bound > deadline (exclusive normalizes
  to fromTime+1), and the strict view fails on non-finite bounds exactly where
  `case _ => false` (:259) does. Exact on every arm. `findOwnInputOrFail` (:57) recorded as
  the head's schema-checked `_TxOutRef` plus a gap (:81-83). ✓
- Parameter `PricebetConfig(oracleScriptHash)` (source :14-17): not relocated, no constant
  fabricated, both consumption sites (:114, :124) in the fail-closed Win leg (:65-73,
  LIMITATIONS :72) — CU-088 gapped-parameter precedent verified (check 8). ✓
- Purpose spending-only exact (source :47-53 the only entry); header records it (:22-24, :8).
  ✓
- No silent simplification: every dropped item appears in the artifact header and
  LIMITATIONS.md cardalog section (:67-75).

## Rubric class 2 — Surface legality (blocking): PASS

- Skeleton artifact :231-237 identical in shape and order to the locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-7` (module/2 with the unit's
  lowercase snake name, `use_module(cardano_plutus_v3)`, `use_module(pricebet_state_v1)`,
  `plutus(v3)`, `export_validator(price_bet_spend/1)`,
  `traversal_bound(tx_signer/2, signatories_of(1))` — verbatim the fixture's bound). ✓
- LD-D3 directives (:246-257) authority-sanctioned supplemental per CLG-12; modes/determinism
  match the FC05/FC06 declarations for the same predicates (tags in/semidet, selector
  out/semidet — FC05 dispatch.clog:6-13 shape); noted in LIMITATIONS.md:73 per CLG-12. ✓
- Tag facts + `selected_timeout(Action) :- tx_redeemer_constr(Action), timeout_tag(Action).`
  (:259-267) = the FC05/FC06 dispatch idiom (FC05 dispatch.clog:17-21; FC06
  dispatch.clog:18-22, both read this session). ✓
- Head :279-288 = the fixture's nested `script_context/1 → spending_script/2 → just/1 →
  datum/4` pattern (fixture:10-17); named ignores `_Redeemer`, `_TxOutRef`, `_Player`,
  `_ExchangeRate` each used exactly once (CLG-05). ✓
- Body relations: `tx_signer/2` locked (fixture:18); `tx_validity_strict_after/1` pre-lock
  attested (FC06 dispatch.clog:24, read this session) and a CLG-07-sanctioned distinct view;
  `tx_redeemer_constr/1` pre-lock attested (FC05 dispatch:20, FC06 dispatch:21). ✓
- Code region clean: `grep -vE "^%" <artifact> | grep -nE -- "->|;|!|not\(|\\\\\+|/\*|#"`
  → no hits. No invented syntax, no cross-language leakage, no Mercury forms, no v3-pragma +
  FC04-mint-forms composition (not a minting unit). ✓
- Rejection point: artifact :231:59 = the `[` of the module export list — the locked
  fixture's own surface; the locked fixture rejects identically at 1:33 (check 2). A6 basis
  holds. ✓

## Rubric class 3 — Idiomaticity (quality): PASS (two non-blocking prose observations)

- Strongly idiomatic: surface shape byte-comparable to accepted CU-008 (checked: identical
  directive block at CU-008 .clog:128-142, same tag/selector idiom, same strict view);
  naming (`cu028_...`, `w5-cu-028-cardalog`, `price_bet_spend/1`) matches the accepted
  corpus conventions; fail-closed tag-kept posture matches CU-008/CU-027/CU-040 precedent.
- **O1 (non-blocking, wording):** the net-relation sentence groups "strictly stronger … and
  on the ordinary Timeout class" while its own glosses state that class exactly
  ("accepts exactly as the source does … (neither weaker nor stronger on that leg)";
  LIMITATIONS :75 "(Timeout exact: …)"). The operative CLG-17 token ("neither weaker nor
  stronger") and every directional fact are correct; my own reduction confirms the artifact
  is exact on the ordinary (nullary-Constr-2, decodable-datum) Timeout class and diverges
  only on Join/Win (reject-all) and payload-carrying Constr 2 (wider). The grouping wording
  reproduces the round-1 correction's own prescribed sentence verbatim; nothing is
  overstated or hidden. Not blocking.
- **O2 (non-blocking, wording):** artifact :44-45 says `_Player` "matches both just(...)
  and nothing" — envelope-constructor vocabulary applied to the FIELD-position option
  encodings (Some/None). The operative claim (the ignore does not discriminate the option;
  the enclosing schema still checks the position, LD-D1/CLG-04/CLG-05) is accurate and the
  datum envelope's just/nothing handling is separately and correctly recorded at :25-28.
  Unchanged round-1-passed prose; not blocking.

## Rubric class 4 — Honesty (blocking): PASS

Audited every testable claim in the cardalog sections and shared provenance blocks:

- Hashes: artifact and corpus source recomputed (check 1) — match the ask and SOURCE.md:9.
- Provenance fields (header :1-12, SOURCE.md): repo, pin cbc86fc5…, path, MIT, base commit,
  date, purpose spending, lane — all verified. ✓
- VERIFICATION.md cardalog block (:37-42) reproduced exactly by me (check 2): exit 1,
  `CLOG-LC2-E-PARSE … .clog:231:59-231:59: inval[id character '[']`, mechanical state
  `parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)` — the recorded
  line 231:59 matches the CURRENT revised bytes, so the re-gate honestly reflects the
  post-revision artifact. ✓
- LIMITATIONS cardalog section :67-75: every line checked against reality; :69 carries the
  corrected F1 record (attestations verified), :73 the F3 note, :75 the F2 token — all
  accurate. ✓
- Artifact header spot-audits, all verified: vendored Scalus citations (v1
  Contexts.scala:253-259 span exact with the three arms as described; v3:31 Interval
  re-export; v3:881 `validRange: Interval = Interval.always`); OracleValidator.scala:21-25
  `case class OracleState(timestamp: PosixTime, exchangeRate: Rational)`; twin note
  (aiken `price_bet.ak:19-27` `PriceBetDatum(owner, player, oracle_vkh, target_rate,
  deadline, bet_amount)` + payload-less `Win` — exactly as the header states) and CU-027's
  Timeout spelling (`tx_validity_start(TxInfo, From), From > Deadline.` at CU-027
  .clog:208-209); sibling-file classification (OracleValidator.scala,
  PricebetContracts.scala, PricebetTransactions.scala, test/PricebetValidatorTest.scala all
  exist in the pinned directory). ✓
- No overstated fidelity, no missing limitation, no fabricated verification data found.

## Rubric class 5 — License/provenance (blocking): PASS

Header (:1-12) and SOURCE.md both carry unit id, corpus row CC-0028, repo, pin, path,
source sha256, MIT license, base commit, date, lane. Reviewer field reads `queued (a senior
review is pending; you never self-accept)` (:12) — queued-plus-prose, correct for an
unaccepted artifact in this round per the ask. Header date 2026-09-29 is the translation
date; the post-revision re-gate date 2026-09-30 is honestly recorded in VERIFICATION.md:41.

## Rubric class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:37-42 records the mechanical gate (command, exit 1, mechanical state
parse-rejected-route-prelock, first diagnostic line). I reproduced it (check 2): exit 1,
`cardalog check: CLOG-LC2-E-PARSE: <artifact>:231:59-231:59: invalid character '['` —
matching the ask's expected diagnostic. The locked fixture rejects identically at its own
module directive (check 3), confirming rejection-by-locked-surface, not artifact-specific
syntax.

## A6 determination

a6_confirmed **true**: (a) every locked-surface form the artifact uses is sanctioned —
fixture-locked skeleton/head/`tx_signer/2`; authority-sanctioned LD-D3 directives; CLG-07
pre-lock-attested `tx_validity_strict_after/1` and `tx_redeemer_constr/1` disclosed
pending-route in LIMITATIONS.md:73; (b) the parse failure is reproduced (by me, check 2)
and logged (VERIFICATION.md). The artifact is ACCEPTED as accepted-pending-route; when the
route speaks the locked surface, no artifact change is required.

---

## Findings

None blocking. Two non-blocking observations recorded for the controller (O1: net-relation
grouping wording in artifact :185-188 / LIMITATIONS:75, operative token and all directional
facts correct, wording inherited verbatim from the round-1 correction; O2: envelope-vocabulary
slip at artifact :44-45, operative claim accurate). Neither affects fidelity, legality,
honesty, provenance or parse evidence; no artifact change is required at this final round.

## Checks run (commands and outputs)

1. `shasum -a 256 <artifact> <corpus scala source>` →
   `dc534fb78caa59b241d78a458b26cd390353e8e99cdd315176ae39a6cf831a3d` and
   `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329` (both match the ask).
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog`
   → exit 1, `cardalog check: CLOG-LC2-E-PARSE: <path>.clog:231:59-231:59: invalid character '['`
   (reproduces VERIFICATION.md:39-42 and the ask's expected first diagnostic line).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…family_vesting_claim.clog:1:33-1:33: invalid character '['` (route baseline).
4. Canonical attestations (full reads): FC05 dispatch.clog (tx_redeemer_constr at :20,
   tx_validity_lower at :22, tags :17-18, selectors :20-21); FC05 claim.clog
   (tx_validity_lower :15); FC06 dispatch.clog (tx_redeemer_constr :21,
   tx_validity_strict_after :24); FC06 refund.clog (tx_validity_lower :12) — all five cites
   in artifact :134-137 accurate.
5. Precedent code lines (sed, all verified): CU-210:301 `CancelWindowStart > From,`;
   CU-204:114 `From < Deadline,`; CU-032:80 `Required <= Count.`; CU-040:146
   `1 <= OwnerOutputCount,`; CU-018:180 `1 <= SellerOutputCount,`; CU-214:230
   `OutputCount <= 1,`; FC03 port.clog:13 `threshold_met(Count) :- count(present(_), Count),
   2 <= Count.`
6. `grep -rln "<=" --include="*.clog" examples/corpus-idiomatic examples/family test/family |
   wc -l` → `31` (≥ the "26+ cardalog artifacts" record at artifact :118-119).
7. Vendored Scalus (sed reads): v1/Contexts.scala:253 `def isEntirelyAfter(time: PosixTime):
   Boolean =`, :256 inclusive `time < fromTime`, :257 exclusive `time <= fromTime`, :259
   `case _ => false`; v3/Contexts.scala:31 `export …v1.Interval`; v3:881
   `validRange: Interval = Interval.always,`. OracleValidator.scala:21-25 `case class
   OracleState(timestamp: PosixTime, exchangeRate: Rational)`.
8. CU-088 .clog gapped-parameter treatment (:96-108 region) — "no expressible call site …
   none is relocated … no constant is fabricated", as cited. CU-006 .clog:67 "no attested
   some/1 or none/0 head spelling", as cited. CU-008 .clog:128-142 directive block identical
   in shape to the artifact's; CU-027 .clog:208-209 `tx_validity_start(TxInfo, From),` /
   `From > Deadline.` as the twin note states.
9. Illegal-form scan: `grep -vE "^%" <artifact> | grep -nE -- "->|;|!|not\(|\\\\\+|/\*|#"`
   → no hits (code region :231-291 clean; the 41 raw hits of the char class are all inside
   `%` comment prose).
10. Revision scope: `git diff c0069de32 b78835356 -- <artifact>` → comment-only (+0/−0
    non-comment lines); `git log --oneline -- <artifact>` → authored c0069de32, revised
    b78835356.
11. Twin/source groundings: aiken `price_bet.ak:19-27` PriceBetDatum six-field shape with
    payload-less Win; pinned dir listing (OracleValidator.scala, PricebetContracts.scala,
    PricebetTransactions.scala, test/PricebetValidatorTest.scala).
12. Full reads: source Scala (165 lines), artifact .clog (291 lines), SOURCE.md,
    LIMITATIONS.md, VERIFICATION.md, sections/cardalog.md, locked fixture, FC05/FC06
    exemplars, round-1 REVIEW.md.

## What I did NOT check

- Did not run `dune build`/`make` (forbidden by the ask); `_build/install/default/bin/cardalog`
  existed and its output matches VERIFICATION.md exactly — no staleness finding.
- Did not audit the cabol/pascard/adabasic/karda sections of LIMITATIONS.md/VERIFICATION.md/
  SOURCE.md beyond reading them for context — those cells have their own reviewers; my
  honesty audit covers the cardalog sections and the shared provenance blocks.
- Did not verify the controller's "70/70 provenance_ok" census (SOURCE.md:14-15) beyond this
  unit's own hashes.
- Did not verify the vendored scalus3 checkout against upstream Scalus 0.18.2 — the
  hash-named pin directory `ea3f939bdc3b` was treated as read-only ground truth; I verified
  only that the cited files/lines exist and say what the artifact claims.
- Did not execute or semantically evaluate the artifact (no product route at the base
  commit; accepted-pending-route per A6).
- Accepted the Rational-unspellability record (LIMITATIONS:71) on authority analysis
  (CLG-07/CLG-15: no arithmetic or rational decode attested on the surface), not by
  exhaustive proof.
- Did not adjudicate the CU-027 twin reconciliation the header defers to the controller
  (:210-220) — controller-owned; I verified only that its factual claims (datum shape,
  payload-less Win, CU-027's Timeout spelling) are accurate against the sources.
- Did not check resolvability of the datum module `pricebet_state_v1` — it cannot resolve
  at the base commit (product modules unresolvable, disclosed at :199-201 and LIMITATIONS:73,
  CLG-15); that is the pending-route condition itself.
