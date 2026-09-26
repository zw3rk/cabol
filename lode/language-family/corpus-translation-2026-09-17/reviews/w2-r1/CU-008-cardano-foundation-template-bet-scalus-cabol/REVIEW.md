# REVIEW (W2 round 1) — CU-008-cardano-foundation-template-bet-scalus x cabol

**VERDICT: REVISE** (**a6_confirmed: true**) — one blocking class-1 (fidelity) finding:
the artifact's central capability claim is false at the campaign base pin, and roughly a
dozen policy-bearing source legs are recorded as inexpressible capability gaps when
authority-sanctioned, baseline-shipped, review-accepted constructs exist for them. The
forms the artifact does use are all sanctioned, the parse failure reproduces byte-exactly,
provenance and the time-fence strictness citation verify true, and no evidence is
fabricated — so this is a repairable under-translation for a fresh revise lane, not a
REJECT. Exact corrections are enumerated under F-1/F-2 below.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol`
- Artifact sha256: `c7a9dc3ad43333f7cd4539d2b3a3361b474b2e9ea97889bdb24115a18dbb8de8` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0008 ("Cardano Foundation template — Bet (Scalus)", category Bet / wager), verified against `catalogue/tables/contract_catalogue.jsonl:8` of the corpus checkout
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log 2c2700dcc..HEAD -- src/` is empty (ran this session), so the working-tree compiler is the baseline compiler

## Reviewer identity

Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md); date 2026-09-22;
W2 review round 1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen or requested (bias control, plan §9). SOURCE.md/LIMITATIONS.md
claims were audited against reality and none were credited as proof.

## Class 1 — Fidelity (blocking): FINDING F-1 (REVISE)

The artifact expresses: datum-presence guard (:160,194), JOIN's time fence only
(:169-170), ANNOUNCE-WINNER's `payoutOutputIdx >= 0` + oracle signature + post-expiry fence
(:172-179), TIMEOUT's post-expiry fence + a fail-closed-tightened player1 signer leg
(:185-188), WHEN OTHER reject (:189-190). Everything else is recorded as a capability gap
on the premise that output/value/mint introspection and bytestring emptiness tests have
"no attested construct" (banner:66-86; LIMITATIONS.md cabol section:26-35).

**That premise is false at the base pin.** Verified this session:

- `git show 2c2700dcc:src/cps/transform.ml` — the CALL builtin registry (lines 3566-3601,
  under the explicit comment "V3 ScriptContext probes") ships, at the campaign base commit:
  `value-of-output-asset`, `value-of-input-asset`, `value-of-mint-asset`,
  `value-spent-of-asset`, `value-paid-to-pubkey`, `count-tx-inputs-at-script`,
  `count-tx-outputs-at-script`, `sum-input-value-at-script`, `sum-output-value-at-script`,
  `sum-output-value-at-address`, `sum-input-value-at-address`,
  `read-output-datum-field-int/-bytes/-data`, `read-input-datum-field-*`,
  `read-reference-input-datum-field-*`, `count-signatures-in`, `data-constr-tag`,
  `data-constr-field-*`, `data-equals`. (`git log 2c2700dcc..HEAD -- src/` is empty — the
  working tree is the baseline compiler; my `shasum` of `src/cps/transform.ml`,
  `64cd4f15…`, matches the CU-007 w2-r1 dossier's recorded hash.)
- CBL-25 draws the gap boundary at "the shipped intrinsic catalogue and documented CALL
  spellings" — these probes are inside that boundary, not beyond it; LD-C4 (Phase 8
  authority) establishes the builtin-registry sanction ("Publish one spelling for each
  builtin in each COBOL invocation form").
- Campaign acceptance record: CU-040 cabol (W1, Scalus vault, accepted in the 170/170
  campaign record per commits `8954a2260`/`f691684c1`) uses exactly these probes
  (`CU-040-….cabol:64-74` banner documents censuses/sums/continuation-datum reads;
  `:251` `CALL "count-tx-inputs-at-script"`). CU-007 cabol (W2, the Aiken twin of this
  same bet template) uses eight probe spellings and was ACCEPTED in w2-r1 with
  a6_confirmed true (its dossier verifies the same registry lines at the same base pin).

**Consequences — source legs mis-recorded as inexpressible** (source line refs are
`BettingValidator.scala`, which I read in full; sha256 verified `1f4d9ab4…a7322`):

| Source leg | Source line(s) | Artifact disposition | Sanctioned construct available at base pin |
|---|---|---|---|
| JOIN single continuing script output | :97-108 | gap | `count-tx-outputs-at-script == 1` (CU-007:212-217) |
| JOIN continuing-output inline Config reads (joiner, new player1/oracle/expiration) | :96-104, 127-138, 151-154 | gap | `read-output-datum-field-bytes/-int` (CU-007:229-241, 275-282) |
| JOIN player2 empty sentinel | :109-112 | gap ("no emptiness test") | `data-equals(PLAYER-2, x"")` (CU-007:131-132 WS-EMPTY idiom, :220-225) |
| JOIN joiner signature | :127-130 | gap | probe field 1 → `VALIDATE SIGNATURE` (CU-007:229-231) |
| JOIN `joiningPlayer ≠ player1`, `≠ oracle` | :139-146 | gap | `data-equals` EQ==1 → REJECT (CU-007:248-261) |
| JOIN exact doubling | :147-150 | gap | `sum-input/sum-output-value-at-script` + `COMPUTE … * 2` + `IS NOT EQUAL TO` (CU-007:265-274) |
| ANNOUNCE winner ∈ {player1, player2} | :168-171 | whole disjunction gapped ("player2 half inexpressible") | two `data-equals` legs OR-ed via a flag (CU-007:301-316, accepted) |
| ANNOUNCE both-players-joined guard | :172-175 | gap | `data-equals` EQ==1 → REJECT (CU-007:291-296) |
| ANNOUNCE payout to winner's address / ≥ bet value | :176-184 | gap | `value-paid-to-pubkey(winner, lovelace) > 0` disclosed proxy (CU-007:330-336 precedent) |
| TIMEOUT exactly-one-bet-input | :215-218 | gap | `count-tx-inputs-at-script == 1` (CU-040:251) |
| TIMEOUT refund floors (pot to player1; stake each) | :226-242 | gap | `value-paid-to-pubkey(pkh, …) >= floor`, split driven by the `data-equals` sentinel test |

Legs that remain genuinely gapped even with the probe surface (a revise lane must keep
these, with corrected reasons):

- JOIN/ANNOUNCE/Timeout bet-token presence and burn quantity (:113-121, :193-199,
  :219-225): the source enumerates the single token NAME under the policy
  (`betTokenName`, :244-248; `policyIds.contains(scriptHash)`); the probes read
  per-(policy, name) quantities only, so the enumeration is the actual missing primitive —
  NOT the banner's blanket "value introspection has no attested construct" / "the mint
  field has no typed view" (`value-of-mint-asset` is precisely a typed mint view).
- Output-address equality incl. staking credential (V016, :122-126): no address-equality
  probe; the CU-007 payout precedent is a disclosed proxy, and full input/output address
  equality remains a true gap.
- Mint purpose arm (:261-305): LD-C3 one-purpose TAG 1 boundary — correctly gapped; this
  entry is accurate and should stay.

**Required corrections (for a fresh revise lane, per rubric §2/L-5):**

1. Re-express the twelve legs in the table above using the probe constructs cited in the
   right-hand column, following CU-007 cabol (same template, accepted w2-r1) and CU-040
   cabol (W1 accepted) as the idiom references. The `WS-OWN-HASH … VALUE SPACES`
   disclosed-placeholder spelling (CBL-30(3), CU-084 precedent, used by CU-007:122-123 for
   the own-policy hash the probes take as operand) is the sanctioned way to name the
   script's own policy id.
2. Rewrite the banner (artifact:64-86) and LIMITATIONS.md cabol section entries 2-10
   (lines 27-35) so the remaining gaps carry true reasons (token-name enumeration; address
   equality; mint arm via LD-C3) instead of the false "no attested construct" /
   "no typed view" claims.
3. Restate the net acceptance relation after re-expression; the TIMEOUT player1-only
   tightening (banner:87-93, CBL-28(b), disclosed with correct direction) may stand — no
   OR-of-two-signatures idiom is attested for cabol — but the refund floors and input
   census it was bundled with must move out of the gap list.

**Non-blocking nuance folded into the revise notes (not an independent verdict driver):**
the source's `case _ => fail("Initial bet datum must be inline")` (:84-89) rejects
hash-datum bet inputs; the artifact's `IF CONFIG-DATUM IS NOT OMITTED` (:160) accepts any
resolved datum. The adabasic and pascard sections of this same LIMITATIONS.md record that
inline-vs-hashed coarsening (lines 17, 100); the cabol section does not. Add one sentence
to the cabol section.

What checks out in this class: datum field order matches `Config(player1, player2, oracle,
expiration)` (:30-35 ↔ artifact:137-141); redeemer Constr tags follow Scala 3 enum
declaration order Join=0/AnnounceWinner=1/Timeout=2 (:40-56 ↔ banner:38-40);
`payoutOutputIdx >= 0` (:162-165 ↔ :172-175, reason literal equivalent); oracle-signature
and strict post-expiry legs exact; JOIN fence spelled on this datum's EXPIRATION with the
newExpiration substitution disclosed (banner:58-62; LIMITATIONS:37); the Scalus
strictness citation is TRUE — vendored `scalus3/scalus/ea3f939bdc3b` exists in the corpus
and `v1/Contexts.scala:253-269` defines `isEntirelyAfter` (closed `time < fromTime`; open
`time <= fromTime` ⇔ `b+1 > t` in ms) and `isEntirelyBefore` (closed `toTime < time`; open
⇔ `b-1 < t`), non-finite → false, exactly as banner:54-56 states, so `IS AFTER`/`IS
BEFORE` strictness is correct (CBL-27 helper-pinned principle). The mint-arm drop is LD-C3
-sanctioned and fully recorded (banner:42-50; LIMITATIONS:26; SOURCE.md:26).

## Class 2 — Surface legality (blocking): clean

Every form the artifact uses is sanctioned (item, artifact line, authority):

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` + `02 TX-INFO … TAG 0.` + 13 positional `FILLER
  USAGE DATA. *>` skips in LOCK's exact field order (artifact:108-127 ↔ LOCK:10-29; LD-C3)
- `TIME-RANGE USAGE POSIX-TIME-RANGE`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS
  DYNAMIC` (artifact:117-120 ↔ LOCK:19-22)
- `REDEEMER USAGE DATA.` (artifact:128 ↔ LOCK:31)
- `SPENDING-INFO USAGE DATA TAG 1.` / `SPENDING-REF … TAG 0` / `TX-ID PIC X(32) USAGE
  BYTE-STRING` / `TX-INDEX USAGE INTEGER` (artifact:130-133 ↔ LOCK:34-37)
- `CONFIG-DATUM USAGE DATA TAG 0 OPTIONAL.` + typed children + `IF … IS NOT OMITTED`
  (artifact:137-141,160 ↔ LOCK:40-47; LD-C3 OPTIONAL semantics)
- Named opaque `04 PLAYER-2 USAGE DATA.` (artifact:139): bare `USAGE DATA` is the FILLER
  form (LOCK:12-18) and the named-opaque use is accepted campaign precedent —
  CU-005:105/109 (same `"" sentinel or pkh` comment pattern), an artifact ACCEPTED in
  pilot-r1 (verdict header read this session; CBL-27 cites CU-005 as r1-ACCEPT)
- `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 (AW-WINNER,
  AW-PAYOUT-IDX)` / `WHEN CONSTR 2 ()` + `WHEN OTHER` + `END-EVALUATE` (artifact:161-191):
  CBL-15/FC05:68-88 sanction the construct; redeemer subject and empty `()` binds are
  accepted campaign precedent (CU-005:118-133, CU-006:166, CU-204:120, CU-138:234-237,
  CU-105:138-148 — all in the accepted corpus tree)
- `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS BEFORE/IS AFTER <datum field>`
  (artifact:169-170,178-179,185-186): LOCK:50-51 qualified shape; grammar
  `docs/CABOL - Formal Grammar Specification.md:150` (`VALIDATE TIME-RANGE IS ( AFTER |
  BEFORE )`); CBL-27 strict spellings
- `VALIDATE SIGNATURE OF <field> OF CONFIG-DATUM USING TX-INFO OF SCRIPT-CONTEXT`
  (artifact:176-177,187-188 ↔ LOCK:48-49; CBL-17)
- `IF AW-PAYOUT-IDX IS LESS THAN 0` word relational (artifact:172; CBL-13, FC03:64)
- `REJECT BECAUSE "…"` with three distinct reason literals + terminal `ACCEPT`
  (artifact:173-174,190,194,192; CBL-07)
- WORKING-STORAGE bind targets `01 WS-BIND-ANNOUNCE` / `AW-WINNER PIC X(28)` /
  `AW-PAYOUT-IDX PIC S9(18) USAGE COMP-5 VALUE 0` (artifact:102-104; CBL-21/22,
  FC05:46-53)
- No `SCRIPT-PURPOSE` with the tagged linkage (CBL-04/LD-C3: "SCRIPT-PURPOSE cannot
  accompany this linkage description"); purpose stated in the banner instead (:8) ✓
- Four divisions in order + `END CONTRACT CU-008-BET.` (CBL-01); `COMPILER-TARGET.
  CARDANO-UPLC-V3.` (CBL-05); `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45)
- Column discipline: 0 tabs (`grep -c` on the artifact), every body line starts at col 8+
  or is a col-7 `*` comment (awk column audit this session; CBL-02); `*>` inline tails
  only on FILLER/field lines (CBL-23)
- No COPY/imports/embedded UPLC/host-language spellings (CBL-24, A7)

## Class 3 — Idiomaticity (quality): clean

CONTRACT-ID `CU-008-BET` unit-derived (CBL-20); verb-noun paragraph `VALIDATE-BET`;
numbered policy steps and Constr-tag documentation in the banner (FC04/FC05 long-form
precedent); reason literals on every policy rejection; bind-target declaration pattern
matches FC05's WS-BIND idiom. No non-idiomatic-but-legal constructs found apart from the
under-translation already scored in class 1.

## Class 4 — Honesty (blocking): no REJECT trigger; one diligence failure, scored under class 1

Audited claims, all verified TRUE this session:

- SOURCE.md: row CC-0008, repo, pin `cbc86fc5…`, path, source sha256 `1f4d9ab4…a7322`
  (recomputed), license MIT (corpus `repositories/cardano-foundation/cardano-templates/
  cbc86fc5d5a2/LICENSE` reads "MIT License … Copyright (c) 2025 Cardano Foundation"),
  base commit, "source declares spend at :71 and mint at :261" (verified: `:71` `inline
  override def spend(`, `:261` `inline override def mint(`)
- LIMITATIONS.md cabol section: the legs it lists ARE absent from the artifact as stated;
  `AW-WINNER` is bound (:171) and never consulted in policy ✓; the TIMEOUT tightening is
  present as described (:187-188) with the correct net-relation sentence ✓;
  `AW-PAYOUT-IDX PIC S9(18) COMP-5` vs source `BigInt` coarsening disclosed (:38) ✓
- Banner strictness citation (vendored scalus `ea3f939bdc3b`, Contexts.scala:253-267):
  file exists in the corpus at that pin; definitions match the claim (details in class 1)
- VERIFICATION.md parse record: reproduced byte-exactly (class 6)

The false capability claims (F-1) are a diligence failure — the lane did not discover the
baseline-shipped probe registry that sibling cabol lanes (CU-040, CU-007) used and that
CBL-25's own boundary text ("shipped intrinsic catalogue and documented CALL spellings")
places inside the surface — not fabricated evidence: every hash, citation, and parse
record I tested is genuine, and the dropped legs are disclosed (with wrong reasons), not
silenced. Scored as repairable class-1, not class-4.

## Class 5 — License/provenance (blocking): clean

Artifact header (:1-12) carries unit id, corpus row, repo, pin, path, source sha256,
license MIT, purpose, base commit, date, lane, `reviewer: queued` — all verified against
the corpus catalogue/LICENSE/manifest pins and the campaign base commit (A1/A8 complete).
- `reviewer: queued` is correct for a first-round artifact (CBL-30(1)).
- `lane: w2-cu-0008-cabol` follows the accepted 4-digit header convention
  (`w1-cu-0001-cabol`, `w2-cu-0007-cabol`, `pilot-cu-0005-cabol` in accepted artifacts);
  coverage.jsonl's 3-digit `w2-cu-008-cabol` row (read-only grep this session) shows the
  systematic campaign-wide form difference prior reviews accepted.
- `* purpose: spending+minting` follows source declaration order with the mint arm
  recorded as a gap in the same banner (task law: judge the recording, not the gap); the
  lane flagged token normalization to the controller (LIMITATIONS:41).
- Header `date: 2026-09-24` is work-order-pinned and uniform across all five lanes of the
  unit (grep of all five artifacts this session); SOURCE.md:12 carries the actual
  translation date 2026-09-26; the pin is on the unit record (adabasic section:22).
  Observation only.

## Class 6 — Parse evidence (blocking): clean

VERIFICATION.md (cabol section:16-21) records the command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the 108:36 diagnostic. Reproduced this session, exact
command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol
…/CU-008-cardano-foundation-template-bet-scalus.cabol:108:36: …:108:36: Syntax error
 108 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

The rejecting form (`USAGE DATA TAG 0` at :108) is LOCK:10/LD-C3-sanctioned — the expected
pre-lock-route behavior (A6 caveat, style guide §"Surface-baseline caveat"). Every other
locked-surface form used is likewise authority-sanctioned (class 2 inventory). No build
was performed; the installed `_build/install/default/bin/cabol` resolved and ran.
**A6 determination: a6_confirmed = true** (sanctioned forms + reproduced, logged parse
failure).

## Checks run this session

- `shasum -a 256` on: the artifact (matches ask pin), the corpus source (matches SOURCE.md
  and the ask's expected hash), LOCK (`e04afa5e…` matches style-guide pin), Phase 8 HTML
  (`454ed2ab…f9bf4` matches style-guide pin), all files in SHA256SUMS
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic above
- Full read: `BettingValidator.scala` (307 lines), the artifact (196 lines), SOURCE.md,
  LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK,
  FC05 ref.cabol, FC04 ref.cabol header, CU-007 cabol (banner + JOIN/ANNOUNCE region),
  CU-040 probe usage, CU-005 opaque-field usage
- `git log 2c2700dcc..HEAD -- src/` → empty; `git show 2c2700dcc:src/cps/transform.ml`
  registry block :3560-3605 (probe table at base pin)
- Corpus checks: CC-0008 row in `catalogue/tables/contract_catalogue.jsonl:8`; MIT LICENSE
  head; vendored scalus `ea3f939bdc3b` `v1/Contexts.scala:240-285` (helper definitions at
  :253/:264 match the banner's strictness claim)
- grep/awk hygiene: 0 tabs, column discipline, `WHEN CONSTR n ()` and
  `EVALUATE MATCHING REDEEMER` precedents across the accepted corpus tree, named opaque
  `USAGE DATA.` precedent (CU-005:105/109), lane-token conventions in accepted headers vs
  coverage.jsonl (read-only)
- Sibling review record (campaign record, not translator self-report): CU-007 cabol w2-r1
  dossier verdict header (ACCEPT, a6_confirmed true) and CU-005 cabol pilot-r1 dossier
  verdict header (ACCEPT, a6_confirmed true)

## What I did NOT check

- I did not execute corpus code (hard law); the vendored scalus file was read, not run.
- I did not run any route other than the named `cabol parse`; no `dune build`/`make`.
- I did not verify the four sibling-language artifacts (`.abas/.clog/.karda/.pascard`) —
  outside this ask; their review dossiers are separate.
- I did not read this unit's w2-r1 sibling dossiers (adabasic/cardalog) beyond confirming
  existence; verdict formed from artifact, source, authorities, rubric.
- I did not audit claims about lanes' internal states ("Provenance verified by lane: yes")
  beyond independently re-verifying the pinned values myself (all matched).

## Verdict summary

REVISE — class-1 fidelity (repairable; revise round 1 of at most 2, plan L-5). Exact
corrections are enumerated under F-1 (re-express twelve legs via the baseline probe
surface per CU-007/CU-040 precedent; correct the false capability claims in banner and
LIMITATIONS; keep the genuinely-gapped legs with true reasons; add the inline-vs-hashed
sentence). Classes 2, 3, 4, 5, 6 clean as recorded above. a6_confirmed: true.
