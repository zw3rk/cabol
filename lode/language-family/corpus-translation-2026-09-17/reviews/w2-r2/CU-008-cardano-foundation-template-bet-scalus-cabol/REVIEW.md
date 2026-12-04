# REVIEW (W2 round 2, final) — CU-008-cardano-foundation-template-bet-scalus x cabol

**VERDICT: ACCEPT** (coverage: **accepted-pending-route**; **a6_confirmed: true**) —
every round-1 blocking correction (F-1 items 1-3 plus the folded inline-vs-hashed
sentence) is applied in the revised artifact, and the six rubric classes re-score clean
on the revised bytes. The route rejection reproduces byte-exactly on a LOCK/LD-C3
-sanctioned form (`USAGE DATA TAG 0`, artifact:179), so per rubric §5 and the verdict
law this round the coverage row is `accepted-pending-route`, not a plain `accepted`.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol`
- Artifact sha256: `c193e5ff0d20d2a3d0c355d21a274fd25d67c1f0e29ab698d672745027cd0985` (matches the ask's pin; verified this session with `shasum -a 256`; differs from the round-1-reviewed bytes `c7a9dc3a…` pinned in the w2-r1 SHA256SUMS — the revise lane touched the file, as required)
- Round-1 dossier: `reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-cabol/REVIEW.md` (VERDICT REVISE, a6_confirmed true; F-1 twelve-leg table + three numbered corrections + one folded nuance)
- Corpus row: CC-0008 ("Cardano Foundation template — Bet (Scalus)"), re-verified this session against `catalogue/tables/contract_catalogue.jsonl:8` of the corpus checkout
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log 2c2700dcc..HEAD -- src/` is empty (ran this session) — the working-tree compiler is the baseline compiler
- Controller ledger cross-check (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` row for this artifact records `artifact_sha256 c193e5ff…` (the revised bytes), `parse_exit 1`, `parse_state parse-rejected-route-prelock`, diagnostic `…:179:36`, `review "REVISE (W2 round 1) — corrections applied; round-2 re-review queued"` — consistent with this re-review's inputs

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-26;
W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of <=2 — this is the final round
for this artifact). Reviewer is not the author lane and not the round-1 reviewer instance;
the translator's self-report was never seen or requested (bias control, plan §9).
SOURCE.md/LIMITATIONS.md/VERIFICATION.md claims were audited against reality; none were
credited as proof.

## Round-1 correction verification (F-1, item by item)

### Correction 1 — re-express the source legs via the baseline probe surface (APPLIED)

All eleven rows of the round-1 F-1 table are now expressed, each with exactly the
sanctioned construct the round-1 right-hand column prescribed, in the CU-007/CU-040 idiom
(line refs: revised artifact; source = `BettingValidator.scala`, sha256 re-verified
`1f4d9ab4…a7322` this session):

| Round-1 row (source lines) | Prescribed construct | Revised artifact | Status |
|---|---|---|---|
| JOIN single continuing script output (:97-108) | `count-tx-outputs-at-script == 1` | :248-253 `CALL "count-tx-outputs-at-script" USING WS-OWN-HASH … IF WS-OUT-COUNT IS NOT EQUAL TO 1 REJECT "NOT EXACTLY ONE CONTINUING OUTPUT"` | applied (CU-007:212-217 idiom) |
| JOIN continuing-output inline Config reads (:96-104, 127-138, 151-154) | `read-output-datum-field-bytes/-int` | joiner field 1 (:265-266), unchanged player1 field 0 (:269-270), unchanged oracle field 2 (:275-276), unchanged expiration field 3 (:314-316) | applied (CU-007:229-241, 275-282 idiom) |
| JOIN player2 empty sentinel (:109-112) | `data-equals(PLAYER-2, x"")` | :256-261, `WS-EMPTY PIC X(1) VALUE x""` operand (:150-151), reject `"BET ALREADY JOINED"` | applied (CU-007:131-132, 220-225 idiom) |
| JOIN joiner signature (:127-130) | field-1 read → `VALIDATE SIGNATURE` | :265-267 `VALIDATE SIGNATURE OF WS-JOINER` | applied (CU-007:229-231 idiom) |
| JOIN `joiningPlayer ≠ player1`, `≠ oracle` (:139-146) | `data-equals` EQ==1 → REJECT | :283-296, two rejects `"PLAYER ONE CANNOT JOIN OWN BET"` / `"ORACLE CANNOT JOIN THE BET"` | applied (CU-007:248-261 idiom) |
| JOIN exact doubling (:147-150) | `sum-input/sum-output-value-at-script` + `COMPUTE … * 2` + `IS NOT EQUAL TO` | :302-311, reject `"JOIN MUST DOUBLE THE POT"` | applied (CU-007:265-274 idiom) |
| ANNOUNCE winner ∈ {player1, player2} (:168-171) | two `data-equals` legs OR-ed via a flag | :334-351, `MOVE 0/1 TO WS-IS-PLAYER`, reject `"WINNER IS NOT A BET PLAYER"` | applied (CU-007:301-316 idiom) |
| ANNOUNCE both-players-joined guard (:172-175) | `data-equals` EQ==1 → REJECT | :352-358, reject `"BET HAS NOT BEEN JOINED"` | applied (CU-007:291-296 idiom) |
| ANNOUNCE payout to winner's address / ≥ bet value (:176-184) | `value-paid-to-pubkey(winner, lovelace) > 0` disclosed proxy | :359-369 `IF WS-PAID IS NOT GREATER THAN 0 REJECT "PAYOUT MUST GO TO THE WINNER"`; proxy disclosed banner :100-108 and LIMITATIONS cabol :37 | applied (CU-007:330-336 precedent) |
| TIMEOUT exactly-one-bet-input (:215-218) | `count-tx-inputs-at-script == 1` | :387-391, reject `"NOT EXACTLY ONE BET INPUT"` | applied (CU-040:251 idiom) |
| TIMEOUT refund floors (:226-242) | `value-paid-to-pubkey(pkh, …) >= floor`, split on the sentinel test | :399-429: sentinel `data-equals` (:399-402); unjoined arm `WS-PAID LESS THAN WS-IN-LOVELACE → "REFUND MUST PAY THE FULL POT"` (:403-410); joined arm `COMPUTE WS-STAKE = WS-IN-LOVELACE / 2` (:412) then per-player floors (:413-428) | applied |

The `WS-OWN-HASH … VALUE SPACES` disclosed-placeholder spelling the round-1 correction
named (CBL-30(3), CU-084 precedent) is present at :141-142 with the CU-084 round-1 #151
rationale in the comment (:136-140), exactly as prescribed.

Legs the round-1 dossier required to REMAIN gapped, with corrected reasons — verified
kept and correctly re-reasoned:

- Token-name enumeration (JOIN :113-121, ANNOUNCE :193-199, TIMEOUT :219-225): banner
  :85-94 now grounds the gap in the missing primitive (the source derives the single
  token NAME under the own policy, `betTokenName` :244-248 + `policyIds.contains
  (scriptHash)`; the probes read per-(policy,name) quantities only) and explicitly notes
  `value-of-mint-asset` is itself a typed mint view — the round-1-required correction of
  the false "no typed view" claim. LIMITATIONS cabol :34 carries the same corrected
  reason. In-artifact comments mark the gap at each arm (:243-245, :328-329, :377-378).
- Output-address equality incl. staking credential (V016, :122-126): banner :95-99,
  LIMITATIONS cabol :35 — "no address-equality probe exists", payout row handled by the
  disclosed proxy. Accurate.
- Mint arm (:261-305): banner :44-52, LIMITATIONS cabol :30 — LD-C3 one-purpose TAG 1
  boundary; recorded as a capability gap, not a silent drop. Unchanged and accurate, as
  round 1 required.

### Correction 2 — banner and LIMITATIONS rewritten with true reasons (APPLIED)

- Banner: the false premise block (old artifact:64-86 "no attested construct" for
  output/value/mint introspection and bytestring emptiness) is gone — `grep -n
  "no attested\|no typed view\|inexpressible"` on the revised artifact returns nothing.
  In its place: an expressibility-basis paragraph (:54-65) naming the shipped V3
  ScriptContext probe CALL table at the base pin (CBL-25/CBL-28(a)) as the expressible
  side, and the two true gap reasons (:81-99) cited above.
- LIMITATIONS.md cabol section (:30-44): every rewritten entry now records expression
  (with the w2-r1 supersession note naming the earlier false record it replaces, :31-33)
  or a corrected true gap reason (:34-35). The only matches for the stale phrases are
  the supersession notes themselves quoting what was replaced — honest history, not
  stale claims.

### Correction 3 — net acceptance relation restated; TIMEOUT tightening kept (APPLIED)

- Banner :113-128 restates the net relation after re-expression: weaker on the token
  legs, the payout proxy (indexed-output shape and ≥ bet-value floor unenforced),
  address equality, and datum inline-ness; exact on the sentinel, membership,
  unchanged-field, doubling, census, signature and fence legs and the refund-floor
  amounts; stronger only on the TIMEOUT signer leg and when extra script inputs feed
  JOIN's doubling sums; non-spending purposes reject at the TAG 1 boundary. LIMITATIONS
  cabol :44 carries the same restatement. Direction of every asymmetry verified against
  the source this session (see class 1 below).
- TIMEOUT player1-only tightening stands (:383-384) with correct-direction disclosure
  (banner :109-112; LIMITATIONS cabol :40 — "player2-only reclaims now reject"), as
  round 1 permitted (CBL-28(b); no OR-of-two-signatures idiom attested for cabol).
- The refund floors and the input census are out of the gap list and expressed
  (:387-429), exactly as required.

### Folded nuance — inline-vs-hashed sentence (APPLIED)

LIMITATIONS cabol :39 adds the required sentence: the source rejects hash-datum bet
inputs ('Initial bet datum must be inline', :84-89); `IF CONFIG-DATUM IS NOT OMITTED`
(:240) accepts any resolved datum — "inline vs hashed indistinguishable on this surface;
same record as the adabasic and pascard sections". The net-relation restatement carries
it too (banner :118-120). Matches the adabasic section record (:17).

## Class 1 — Fidelity (blocking): clean

The round-1 F-1 finding is fully resolved (table above). Independent re-checks on the
revised bytes:

- Datum field order `Config(player1, player2, oracle, expiration)` (:30-35) ↔ artifact
  :209-212 (PLAYER-1, PLAYER-2, ORACLE, EXPIRATION) ✓; redeemer Constr tags follow the
  Scala 3 enum declaration order Join=0 / AnnounceWinner=1 / Timeout=2 (:40-56 ↔
  :242/:327/:376) ✓; `WHEN CONSTR 1` binds `(AW-WINNER, AW-PAYOUT-IDX)` in source field
  order (:50) ✓.
- `payoutOutputIdx >= 0` (:162-165 ↔ :330-333, `IS LESS THAN 0` reject) — exact ✓.
- Oracle signature (:185-188 ↔ :372-373) and strict post-expiry fences (:189-192,
  :203-206 ↔ :374-375, :381-382 `IS AFTER`) — exact ✓.
- JOIN fence: source `isEntirelyBefore(newExpiration)` (:155-158); artifact reads field
  3 and pins `WS-NEW-EXPIRATION IS NOT EQUAL TO EXPIRATION → REJECT` (:314-321), then
  spells `IS BEFORE EXPIRATION OF CONFIG-DATUM` (:325-326) — with the enforced equality
  pin this is exactly the source fence; banner :72-79 and LIMITATIONS :41 record the
  backing. The round-1 disclosed-substitution weakness is eliminated ✓.
- Scalus strictness citation re-verified TRUE this session: vendored
  `scalus3/scalus/ea3f939bdc3b` (sha256 `1ed25168…`, matches w2-r1 pin)
  `v1/Contexts.scala:253-269` — `isEntirelyAfter`: closed `time < fromTime`, open
  `time <= fromTime`, non-finite → false; `isEntirelyBefore`: closed `toTime < time`,
  open `toTime <= time`. Banner :67-71 states exactly this, so `IS AFTER`/`IS BEFORE`
  are the correct strict spellings (CBL-27 helper-pinned) ✓.
- Aggregate-vs-per-input nuance on JOIN's doubling: the source doubles the spent input's
  value (:148); the probes sum all script inputs. Disclosed with the correct direction
  (stronger when extra bet inputs are spent: banner :124-126, comment :297-301). Unlike
  CU-007's JOIN this arm omits the `== 1` input census — closer to the source (which
  imposes no input census on JOIN), with the residual difference disclosed; a
  different-but-equivalent resolution, weighed and accepted ✓.
- TIMEOUT stake split: source `value.getLovelace / 2` (truncating BigInt division, :234)
  ↔ `COMPUTE WS-STAKE = WS-IN-LOVELACE / 2` (:412); truncation disclosed (LIMITATIONS
  :38). With the `== 1` input census (:387-391), `WS-IN-LOVELACE` is the single bet
  UTxO's lovelace = source `value.getLovelace` — floors exact ✓.
- Banner claim "ANNOUNCE-WINNER's expressed legs do not consult WS-OWN-HASH" (:65)
  verified by grep: all eleven use sites sit in JOIN (:249-315) and TIMEOUT (:388-393);
  none in WHEN CONSTR 1 (:327-375). The fail-closed-if-unresolved claim (:62-64) is
  accurate (censuses read 0 ≠ 1 → reject) ✓.
- Sentinel polarity at every site: JOIN requires `EQ == 1` (still empty, :259), ANNOUNCE
  rejects on `EQ == 1` (must be joined, :356), TIMEOUT splits `EQ == 1` → full pot to
  player1 / else stake each (:402-429) — matches source :110, :173, :226 ✓.

No policy-bearing literal, branch, or operator is missing, altered, or inverted without
a limitations entry. The remaining gaps are the three the round-1 dossier certified as
genuinely inexpressible on the probe surface.

## Class 2 — Surface legality (blocking): clean

Every form the revised artifact uses is sanctioned; the forms carried over from round 1
were inventoried in the w2-r1 dossier (class 2) and are unchanged; the forms the revise
introduced:

- `CALL "count-tx-outputs-at-script" / "count-tx-inputs-at-script" /
  "sum-input-value-at-script" / "sum-output-value-at-script" / "value-paid-to-pubkey" /
  "read-output-datum-field-bytes" / "read-output-datum-field-int" / "data-equals"` —
  all eight spellings verified present in the shipped CALL registry at the baseline
  compiler: `src/cps/transform.ml` registry block :3566-3601 (`("value-paid-to-pubkey"…)`
  :3570, `count-tx-inputs-at-script` :3573, `sum-input-value-at-script` :3574,
  `count-tx-outputs-at-script` :3575, `sum-output-value-at-script` :3582,
  `read-output-datum-field-int` :3583, `read-output-datum-field-bytes` :3584,
  `data-equals` :3601); `git log 2c2700dcc..HEAD -- src/` empty ⇒ the registry at the
  base pin is this registry. LD-C4 ("one spelling for each builtin in each COBOL
  invocation form") + CBL-25 boundary ("shipped intrinsic catalogue and documented CALL
  spellings") — inside the surface. Campaign sanction: identical spellings in CU-007
  cabol (w2-r1 ACCEPT, a6 true) and CU-040 cabol (W1 accepted).
- `IF NOT FUNCTION EQUALS-BYTES(a, b)` (:271, :277) — GRAMMAR §6 FUNCTION catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`); CU-007:236-243 idiom.
- `MOVE 0/1 TO WS-IS-PLAYER` (:336, :341, :347) — canonical (FC04:57, FC04:66, FC05:78);
  CU-007:301-312 idiom.
- `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2` (:308), `COMPUTE WS-STAKE = WS-IN-LOVELACE /
  2` (:412) — GRAMMAR §5 :143 `<compute-statement>`; CU-007:271 and the accepted corpus
  tree (CU-039, CU-023, CU-024, CU-135, CU-149, CU-164, CU-205, CU-210, CU-211 — grep
  this session).
- `IF … ELSE … END-IF` (:402-429) — LOCK:52-55 itself uses `ELSE`/`END-IF.`; word
  relationals `IS NOT EQUAL TO` / `IS EQUAL TO` / `IS LESS THAN` / `IS NOT GREATER THAN`
  (CBL-13; FC03:64, FC04:52).
- `VALIDATE SIGNATURE OF WS-JOINER` (bare, :267) — CBL-17 sanctions the bare
  single-signer form (FC07:37); CU-007:231 accepted precedent.
- `PIC X(1) VALUE x""` zero-length bytestring operands (:146-151) — CU-007:127/132
  accepted idiom (WS-ADA-POL/WS-ADA-NAME/WS-EMPTY).
- `PIC S9(18) USAGE COMP-5 VALUE 0` scratch items (:152-164) — CBL-21/22, FC03:45,
  FC04:39.
- Locked tagged LINKAGE block unchanged and byte-similar to round 1 (artifact:179-212 ↔
  LOCK:10-43; LD-C3): `USAGE DATA TAG 0/1`, 13 positional `FILLER USAGE DATA.` skips,
  `TIME-RANGE USAGE POSIX-TIME-RANGE`, `SIGNATORY … OCCURS DYNAMIC`,
  `CONFIG-DATUM … OPTIONAL` + typed children, named opaque `04 PLAYER-2 USAGE DATA.`
  (CU-005 accepted precedent). No `SCRIPT-PURPOSE` with the tagged linkage (CBL-04) ✓.
- Four divisions in order + `END CONTRACT CU-008-BET.` (CBL-01); `COMPILER-TARGET.
  CARDANO-UPLC-V3.` (CBL-05); `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45);
  `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR n` + `WHEN OTHER` + `END-EVALUATE`
  (CBL-15, FC05:68-88); every policy rejection carries a distinct reason literal and
  `ACCEPT` is terminal (CBL-07).
- Hygiene (this session, portable awk): 0 tabs; every non-empty line starts with a
  space; column 7 carries only ` ` or `*`; `*>` inline tails only on FILLER/field lines
  (CBL-02/CBL-23). No COPY/imports/embedded UPLC/host-language spellings (CBL-24, A7).

## Class 3 — Idiomaticity (quality): clean

`CONTRACT-ID. CU-008-BET.` unit-derived (CBL-20); verb-noun paragraph `VALIDATE-BET`
(CBL-20); banner documents datum/redeemer shapes, Constr tags, numbered policy steps
(:217-238) in the FC04/FC05 long-form idiom; per-leg comments cite source lines;
WS- groups follow the FC05/CU-007 declaration pattern; reason literals distinct on all
eleven REJECTs. The artifact now reads line-for-line like the accepted CU-007 cabol
twin (same template family) — the idiom reference the round-1 dossier prescribed. No
non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): clean

The round-1 diligence failure (false capability premise) is corrected, not papered
over: the false claims are removed from the artifact and LIMITATIONS, and the rewritten
entries name the superseded records explicitly (LIMITATIONS :31-33, :36, :41). Audited
claims, all re-verified TRUE this session:

- Header pins (:1-12): unit id, corpus row CC-0008 (catalogue jsonl:8 ✓), repo, source
  commit `cbc86fc5…`, path, source sha256 `1f4d9ab4…a7322` (recomputed ✓), license MIT
  (corpus LICENSE head: "MIT License … Copyright (c) 2025 Cardano Foundation" ✓), base
  commit ✓.
- SOURCE.md cabol section (:25-27): "source declares spend at BettingValidator.scala:71
  and mint at :261" — verified (`:71` `inline override def spend(`, `:261` `inline
  override def mint(`) ✓.
- Banner strictness citation (:67-71) — vendored scalus file re-read this session,
  definitions match exactly (class 1) ✓.
- LIMITATIONS cabol claims vs artifact: every expressed leg is present at the cited
  construct; every recorded gap is genuinely absent from the code; "AW-WINNER now feeds
  policy" (:36) is true (:338, :344, :364) where round 1 found the opposite — correctly
  marked superseded, not silently flipped ✓.
- VERIFICATION.md parse record: reproduced byte-exactly (class 6) ✓.

No overstated fidelity claim, no missing limitation, no fake verification data. The
net-relation sentences (banner :113-128; LIMITATIONS :44) state weaker/stronger/exact
per leg with correct directions — CBL-28 satisfied.

## Class 5 — License/provenance (blocking): clean

Header block (:1-12) carries every A1 field (unit id, corpus row, repo, pin, path,
source sha256, license MIT, purpose, base commit, date, lane, `reviewer: queued`) — all
verified against the corpus catalogue/LICENSE and the campaign base commit this session.
`reviewer: queued` correct for an artifact whose review is in flight (CBL-30(1)).
`* purpose: spending+minting` follows source declaration order with the mint arm
recorded as a gap in the same banner (:44-52) — task law: judge the recording, not the
gap. Observation carried over from round 1 (unchanged, not a finding): header `date:
2026-09-24` and 4-digit `lane: w2-cu-0008-cabol` remain the work-order-pinned forms,
shared by the accepted CU-007 twin (`w2-cu-0007-cabol`, 2026-09-24) and three of the
four sibling lanes of this unit (clog/karda/pascard still carry them; adabasic revised
to 2026-09-26/`w2-cu-008-adabasic` under its own dossier's findings); coverage.jsonl's
3-digit `w2-cu-008-cabol` row is the systematic campaign-wide form difference prior
reviews accepted. Actual translation date 2026-09-26 is on the unit record
(SOURCE.md:12).

## Class 6 — Parse evidence (blocking): clean

VERIFICATION.md (regenerated 2026-09-26, cabol section :18-21) records the command,
exit 1, mechanical state `parse-rejected-route-prelock`, and the 179:36 diagnostic.
Reproduced this session, exact command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol
…/CU-008-cardano-foundation-template-bet-scalus.cabol:179:36: …:179:36: Syntax error
 179 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

The rejecting form (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` at :179) is LOCK:10/LD-C3
-sanctioned — the expected pre-lock-route behavior (A6 caveat, style guide
§"Surface-baseline caveat": the same rejection hits LOCK itself at 10:36). Every other
form used is likewise authority-sanctioned (class 2 inventory). No build was performed;
the installed `_build/install/default/bin/cabol` resolved and ran.
**A6 determination: a6_confirmed = true** (sanctioned forms + reproduced, logged parse
failure) ⇒ coverage `accepted-pending-route` per rubric §5.

## Checks run this session

- `shasum -a 256` on: the revised artifact (matches the ask's pin `c193e5ff…`); the
  corpus source (`1f4d9ab4…a7322`); the vendored scalus Contexts.scala (`1ed25168…`,
  matches w2-r1 pin); LOCK (`e04afa5e…`), Phase 8 HTML (`454ed2ab…f9bf4`), REVIEW-RUBRIC
  (`cf881b7a…`), sections/cabol.md (`27ff76ce…`), FC05 ref.cabol (`922a07fb…`), grammar
  doc (`846fe6d2…`), CU-005/CU-040/CU-007 cabol artifacts (`f9a6a000…`, `ba7ea0dd…`,
  `dceeddf5…`), `src/cps/transform.ml` (`64cd4f15…`) — all match the w2-r1 SHA256SUMS
  pins (authorities unchanged since round 1)
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic above
- `git log 2c2700dcc..HEAD -- src/` → empty (working-tree compiler = baseline compiler)
- Registry audit: `grep`/`sed` of `src/cps/transform.ml` — all eight CALL spellings in
  the baseline registry (:3566-3601 block read in full); `EQUALS-BYTES` in the grammar
  FUNCTION catalogue (:210); `COMPUTE` in grammar :143
- Full read: the revised artifact (438 lines), `BettingValidator.scala` (307 lines),
  SOURCE.md, LIMITATIONS.md (all five language sections), VERIFICATION.md, the w2-r1
  dossier REVIEW.md + SHA256SUMS, sections/cabol.md, CU-007 cabol (whole, the idiom
  reference), LOCK tail (:40-55), FC05/FC04 MOVE/ELSE greps
- Corpus checks: CC-0008 row in `catalogue/tables/contract_catalogue.jsonl:8`; MIT
  LICENSE head; vendored scalus `v1/Contexts.scala:248-270` re-read
- Hygiene (portable awk; BSD grep has no -P on this host): 0 tabs, area-A/col-7
  discipline, no left-margin lines
- Consistency greps: stale-phrase sweep on artifact + LIMITATIONS cabol section
  (`no attested|no typed view|no output introspection|no emptiness test|inexpressible`
  — only honest supersession quotes remain); `WS-OWN-HASH` use-site sweep (JOIN/TIMEOUT
  only, matching the banner claim); COMPUTE use across the accepted corpus tree;
  sibling-lane header date/lane tokens; coverage.jsonl row for this artifact
  (read-only)

## What I did NOT check

- I did not execute corpus code (hard law); the vendored scalus file was read, not run.
- I did not run any route other than the named `cabol parse`; no `dune build`/`make`.
- I did not verify the four sibling-language artifacts (`.abas/.clog/.karda/.pascard`)
  beyond reading their header tokens for the class-5 observation — outside this ask.
- I did not read this unit's other w2-r2 sibling dossiers; the verdict was formed from
  the artifact, the source, the authorities, the w2-r1 dossier, and the rubric.
- The mechanical gates (A1 sweep, ledger updates) are controller-run; I verified the
  coverage.jsonl row's consistency read-only but do not touch the ledger (hard law).

## Verdict summary

ACCEPT — all round-1 corrections verified applied exactly (the eleven prescribed
re-expressions, the WS-OWN-HASH placeholder spelling, the banner/LIMITATIONS rewrites
with true gap reasons, the restated net relation, the kept TIMEOUT tightening, and the
folded inline-vs-hashed sentence); classes 1-6 clean as recorded above. a6_confirmed:
true; coverage: accepted-pending-route (route rejects the LOCK-sanctioned `USAGE DATA
TAG 0` linkage at :179, reproduced and logged). This is the final round for this
artifact (plan L-5).
