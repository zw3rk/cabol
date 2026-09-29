# VERDICT: ACCEPT — CU-028-cardano-foundation-template-price-bet-sc × adabasic (W5 round 1)

- reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution after the
  Kimi allowance was exhausted (CLAUDE.md); campaign plan T-21, W5 review round 1
- date: 2026-09-29
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified to exist: `git cat-file -e 2c2700dcc…` OK)
- repo HEAD at review time: `c0069de32040ea9eb5e7b41f2156f0ddca922ef9` ("corpus-idiomatic:
  W5 wave authoring (T-19) — 14 units × 5 languages, controller r1 gate passed"), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.abas`
  (173 lines, read in full this session), sha256
  `16e39a44c848c3ca3555942b634177a28ab3a9674f7a29d0c45857f2bcdc1d29` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- corpus source of record read IN FULL this session (165 lines):
  `…/cardano-templates/cbc86fc5d5a2/pricebet/fullstack/scalus/PricebetValidator.scala`,
  sha256 `30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329` — **verified by my
  own `shasum -a 256`; matches the dispatch value, the artifact header (line 6), and SOURCE.md
  (line 9)**. Corpus tree treated as READ ONLY: files read and hashed, never executed.
- a6_confirmed: **true** — every locked-surface form in the artifact is
  fixture/Phase-8/style-guide sanctioned (§2 below), and the route parse failure is reproduced
  by me and logged in VERIFICATION.md (§6 below). Per rubric §5 the artifact qualifies for
  `accepted-pending-route` (route rejects the locked surface at the base pin).
- verdict: **ACCEPT, zero findings across all six rubric classes** (fidelity, surface
  legality, idiomaticity, honesty, license/provenance, parse evidence). The artifact may be
  recorded accepted (accepted-pending-route given the parse state) per rubric §2.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w5-r1/CU-028-cardano-foundation-template-price-bet-sc-adabasic/`,
  created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file,
  migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/` file was
  created, modified, or staged; the artifact was not modified; no corpus code executed; git
  used read-only (`rev-parse`, `log`, `cat-file`); no `dune build`/`make` run (the ask forbids
  it; the pre-existing `_build/install/default/bin/adabasic` binary was invoked for the
  prescribed parse gate only). The campaign ledger
  (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, `review-log.jsonl`) was **read** only,
  to audit header↔ledger consistency per ABA-24(2) and the W2-r1 precedent.

## 0. Verdict in one paragraph

This artifact is a faithful, sanctioned, honest locked-surface translation of the Cardano
Foundation Scalus price-bet template's spending validator. `Join` fails closed (ABA-22 rung b)
with every source obligation of PricebetValidator.scala:60–99 enumerated in the artifact
comments with correct line cites; `Win` is rendered at rung (a) — the CU-008 same-template
adjudicated default — with its two expressible legs exact (player membership via a
library-verified `isSignedBy` grounding; the negated `isEntirelyAfter` deadline spelled as an
ELSE-less-IF `REJECT` whose boundary reduction I re-derived from the vendored Scalus source and
found exact on every finite arm) and every inexpressible oracle leg recorded as a gap in both
the artifact and LIMITATIONS.md; `Timeout` is exact. The net acceptance relation ("neither
weaker nor stronger") is stated per arm and overall as ABA-22 requires. Every claim in
SOURCE.md/LIMITATIONS.md/VERIFICATION.md that I could test held under testing — including all
three pinned-library citations, all precedent citations, the `<=`-has-no-instance and
IF-guard-REJECT-has-no-prior-instance admissions, and the byte-identical parse diagnostic. No
W2-style lane-id/date header defects: the header lane `w5-cu-028-adabasic` matches the
coverage.jsonl row exactly and all four dates agree at 2026-09-29.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL: `PricebetValidator.scala` (165 lines, sha verified above).
Every policy-bearing element of the source is either traceable in the artifact or recorded in
LIMITATIONS.md (adabasic section, lines 33–44); nothing silently simplified:

| Source element (PricebetValidator.scala line) | Disposition | Evidence |
|---|---|---|
| `datum.getOrFail("Datum must be present").to[PricebetState]` (:54) | rendered at the sanctioned surface boundary | `DIM BetState AS PricebetState = Ctx.Datum` (artifact:128) with comment :125-127 citing :54; LD-A3 DIM semantics (presence + typed decode, reject on missing/malformed) verified verbatim in the Phase 8 HTML `id="ld-a3"` block this session |
| `redeemer.to[Action]` decode totality (:55) | rendered | `SELECT CASE REDEEMER` (artifact:130) + `CASE ELSE REJECT "unsupported redeemer"` (artifact:167-170, comment cites :55); LD-A4 supplemental form verified verbatim |
| `param.to[PricebetConfig]` — validator parameter `oracleScriptHash` (:14-17, :56) | not relocated; gap recorded | artifact header :96-101 (ABA-24(3); CU-031 wallet_script_hash, CU-094 owner/fee, CU-152 Account — **all three verified ACCEPTED** in review-log.jsonl this session); LIMITATIONS adabasic entry 4. Sound: both consumption sites (:111-115, :122-126) are in dropped legs, so a datum field would be dead payload; no `CONST` invented, no hash fabricated (ABA-16) |
| `tx.findOwnInputOrFail(ownRef)` (:57) | gap recorded | LIMITATIONS adabasic entry 5 ("Own-input script-credential precondition (:57) has no surface spelling"); accurate — the own input is consumed only by the dropped Join leg (:66, :73) |
| **Join** (:60-99), all obligations: player-empty (:62), single continuation output at own address (:65-70), exact lovelace doubling (:73-79), inline updated datum (:82-85), player-set + joiner signature (:88-90), owner/deadline/exchangeRate unchanged incl. RationalEq cross-multiplication (:93-99) | fail-closed `REJECT "join cannot be verified"` (artifact:139), ABA-22 rung (b); every obligation enumerated in artifact comments :132-138 with correct line cites | LIMITATIONS adabasic entry 1; my per-require check: each touches output enumeration, value inspection, output-datum decode, Option emptiness, or Rational equality — none expressible on the locked surface (ABA-20 rows; ABA-13). Net relation "strictly stronger" (artifact :87) accurate: artifact accepts no Join, source accepts well-formed Joins |
| **Win** `state.player.isDefined` + `.get` + `isSignedBy` (:103-105) | rendered as membership on the coarsened field; coarsening disclosed | `REQUIRE BetState.Player IN Ctx.Signers` (artifact:147); grounding "isSignedBy is signatories.contains (v3 Contexts.scala:1093-1094)" **verified by me** against the pinned copy `repositories/scalus3/scalus/ea3f939bdc3b/…/v3/Contexts.scala:1093-1094` = `def isSignedBy(pubKeyHash)… = self.signatories.contains(pubKeyHash)`. The Option→plain-field coarsening and sentinel reasoning (header :30-39, :103-117) mirror the accepted same-template CU-008 empty-sentinel reading (CU-008 `.abas:16-17`) |
| **Win** `!tx.validRange.isEntirelyAfter(state.deadline)` (:108) | **rendered exactly** — `IF Ctx.ValidityStart > BetState.Deadline THEN REJECT "deadline passed" END IF` (artifact:148-150) | Reduction **re-derived by me**: v1 Contexts.scala:253-259 (verified: `def isEntirelyAfter` at :253, body `Finite(fromTime)` → inclusive `time < fromTime`, exclusive `time <= fromTime`, `case _ => false`; exactly one `def isEntirelyAfter` in the pinned tree — resolution unambiguous) re-exported to v3 via `import scalus.cardano.onchain.plutus.v1.*` at v3 Contexts.scala:15 (verified). Under LD-A3's ValidityStart (closed t′→t′, open t′→t′+1 ms): inclusive arm accepts iff t′ ≤ deadline ⇔ F ≤ deadline; exclusive arm accepts iff t′ < deadline ⇔ t′+1 ≤ deadline ⇔ F ≤ deadline — both finite arms accept iff F ≤ deadline, so reject-iff-F > deadline is the exact negation. At F == deadline the source accepts and the artifact accepts (no off-by-one). Consistent with ABA-21's strict-family pin |
| **Win** oracle authentication (:110-145): `referenceInputs.at(index)` (:110), script-credential match vs `oracleScriptHash` (:111-115), beacon `quantityOf(…, "ORACLE") === 1` (:117-126, :159), inline `pricebet.OracleState` decode (:128-131), timestamp-in-validity-range (:133-138), cross-multiplied rate comparison (:140-145) | recorded gaps, all five groups | artifact comments :151-159 and header :67-79 with correct line cites; LIMITATIONS adabasic entry 2 (incl. ABA-20 payload-unreadability of the Win index, ABA-16 'ORACLE' constant gap, no reference-input/value/datum access). Net relation "weaker" (artifact :87-89) honestly stated in both places |
| **Win** redeemer payload `oracleOut: BigInt` (:41) | gap (no payload access beyond constructor selection) | header :70-71 (ABA-20); LIMITATIONS adabasic entry 2 |
| **Timeout** `signatories.exists(_ === state.owner)` (:149) | **rendered exactly** | `REQUIRE BetState.Owner IN Ctx.Signers` (artifact:164); membership = exists over signatories, same verified `isSignedBy` grounding |
| **Timeout** `validRange.isEntirelyAfter(state.deadline)` (:152) | **rendered exactly, strict `>`** | `REQUIRE Ctx.ValidityStart > BetState.Deadline` (artifact:165). Same verified reduction: inclusive t′ > deadline ⇔ F > deadline; exclusive deadline ≤ t′ ⇔ deadline < t′+1 ⇔ F > deadline; non-finite — source rejects (helper false) and surface rejects at evaluation, aligned |
| Non-finite lower-bound class (Win :108 negation) | divergence disclosed, fail-closed tick | header :90-93: source's negated helper accepts (yields false→true), surface rejects at ValidityStart evaluation (LD-A3: "Infinite and malformed lower bounds reject when the property is evaluated") — verified verbatim in the Phase 8 HTML; LIMITATIONS adabasic entry 3 with **CU-138 precedent verified ACCEPTED** (review-log.jsonl w2-r1 ACCEPT + w2-r2 FINAL) |
| `OracleBeaconName` "ORACLE" (:159) and require(…) error strings | recorded gap / non-policy | ABA-16 gap recorded (header :74-75); error strings are not policy-bearing; artifact's REJECT messages follow ABA-06 |
| Net acceptance relation per arm and overall | **stated as ABA-22 requires** | artifact :85-94 ("Join strictly stronger; Win weaker; Timeout exact; … Overall: neither weaker nor stronger than the source"); LIMITATIONS adabasic entries 1-2 repeat the per-leg directions |

Purpose preserved (A9): the source is a spending-only validator (`inline def spend`,
DataParameterizedValidator; no mint arm — unlike sibling CU-008's source), and the artifact is
`SPENDING CONTEXT Ctx` under `purpose: spending`. No purpose swap, no dual-purpose recording
owed. **No class-1 finding.**

## 2. Surface legality (blocking) — PASS (A6 forms all sanctioned)

Form-by-form sanction check (artifact read in full, 173 lines; authorities: locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` — sha256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` re-verified by me this
session, matching sections/adabasic.md line 9; Phase 8 LD-A3/LD-A4 blocks extracted and read
directly from `PHASE8-DESIGN-ACTIONS.html` this session; sections/adabasic.md read in full):

| Artifact form (line) | Sanction |
|---|---|
| `CONTRACT FamilyPriceBet` … `END CONTRACT` (:119, :173) | fixture:1,15; ABA-01/ABA-17 (`Family<Unit><Phrase>` PascalCase) |
| `TARGET PlutusV3` (:120) | fixture:2; LD-A3 table row; ABA-03 locked spelling — the pre-lock route's rejection of it is the expected baseline behavior (style guide §"Parse route"; my fixture reproduction, §6) |
| `USES PricebetStateV1` (:121) | fixture:3 form; module→type naming `PricebetStateV1`→`PricebetState` mirrors fixture `VestingDatumV1`→`VestingDatum` and the campaign stand-in convention (CU-008 `ConfigV1`→`Config`, accepted; 102 adabasic artifacts use `USES`, my grep); stand-in disclosed in header :103-117 and LIMITATIONS adabasic entry for the schema. LD-A3: one module per line — respected |
| `VALIDATOR PriceBet` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (:123-124, :172) | fixture:5-6,14; LD-A3; ABA-04 |
| `DIM BetState AS PricebetState = Ctx.Datum` (:128) | fixture:7; LD-A3 (`DIM … AS … = …` general typed-local form); ABA-07 |
| `SELECT CASE REDEEMER` / `CASE Join` / `CASE Win` / `CASE Timeout` / `CASE ELSE` / `END SELECT` (:130-171) | LD-A4 supplemental example verified verbatim (labels `Claim`/`Refund`; literal `REJECT "unsupported redeemer"`); ABA-12; source enum cases already PascalCase (:40-42). Bare `REDEEMER` selection only — no payload binding attempted (ABA-20 row 2) |
| `REQUIRE BetState.Player IN Ctx.Signers` (:147); `REQUIRE BetState.Owner IN Ctx.Signers` (:164) | fixture:10; LD-A3 (`IN` ordinary typed membership; `Ctx.Signers` = `LIST OF PaymentKeyHash`); ABA-15 |
| `REQUIRE Ctx.ValidityStart > BetState.Deadline` (:165) | fixture:11 form with `>`; ABA-21 strict-helper spelling (CU-005/CU-041 DO instances); strictness grounded in the vendored Scalus copy (§1) |
| `IF Ctx.ValidityStart > BetState.Deadline THEN` / `REJECT "deadline passed"` / `END IF` (:148-150) | piecewise sanctioned and **disclosed as an adjudication point** (LIMITATIONS adabasic uncertainties (1)): LD-A4 sanctions the ELSE-less IF (`IF PAID_AMOUNT >= MINIMUM_PAID THEN / ACCEPT / END IF`, verified verbatim — "Omitting ELSE means execution continues after END IF"); ABA-06 sanctions the quoted-message `REJECT` and instructs "a separate `REJECT "…"` **in the branch that needs it**"; the accepted CU-008 precedent already composes a terminal statement inside IF inside CASE (`IF … THEN ACCEPT ELSE … ACCEPT END IF`, CU-008 `.abas:120-125`). No unsanctioned operator is used: `<=` has no corpus instance (my grep — only comment text; operative `<` instances are CU-012 `.abas:133` and CU-204 `.abas:71`, exactly as LIMITATIONS states), and no `NOT`/boolean-combination form exists (ABA-20). This is the only sanctioned exact spelling of the source's negated fence; I adjudicate it legal |
| `ACCEPT` (:160, :166) | fixture:13; ABA-05 (every path terminates explicitly: Join REJECT :139; Win REQUIRE/IF-guard/ACCEPT; Timeout REQUIREs/ACCEPT; CASE ELSE REJECT :170) |
| apostrophe comments throughout (header :1-117, body rationale) | fixture:9; LD-A3 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected"); ABA-02/ABA-18 |

No invented syntax, no pre-lock/locked mixing, no cross-language leakage: my grep of the
artifact for `\*>|REM |MATCH |WHEN |WITH |TRANSACTION_|OUTPUT_PAID_TO|FOR EACH|GOTO|ELSE
REJECT|MINTING|CONST |FUNCTION` returned zero hits (exit 1). The FC04 v3-pragma-plus-mint-forms
composition hazard named in the dispatch does not arise: this is a spending-only artifact with
no mint forms. **No class-2 finding.**

## 3. Idiomaticity (quality) — PASS

- Linear `REQUIRE` statements in source policy order with rationale comments (ABA-10); the one
  `IF` guard spells a single condition that `REQUIRE` cannot express (the negated fence), not a
  folded condition ladder — justified in LIMITATIONS uncertainties (1).
- Naming/layout per ABA-17/18: `FamilyPriceBet`, `PriceBet`, `Ctx`, `BetState` (the campaign
  `XState` DIM-local pattern — `VestingState`/`AuctionState`/`FaucetState` in my grep),
  PascalCase datum fields (`Owner`, `Player`, `Deadline`), uppercase keywords, four-space
  indent per level, one statement per line, apostrophe comments.
- Header conventions match the accepted campaign precedent exactly (lowercase dotted keys
  `' unit-id:` … `' reviewer: queued` — my sweep of all adabasic artifacts shows this shape from
  W1 through W5; the ABA-02 sample capitalization is explicitly "campaign metadata convention,
  not language syntax").
- The artifact mirrors the accepted same-template CU-008 shape (grounding block, rung-b Join
  REJECT with enumerated obligations, rung-a Win/AnnounceWinner with expressible legs then
  ACCEPT, exact Timeout, `REJECT "unsupported redeemer"` CASE ELSE) — consistent conventions,
  no unjustified deviation from accepted precedent (rubric bias-control note satisfied).
- Net-relation sentence present (ABA-22 requirement). **No class-3 finding.**

## 4. Honesty (blocking) — PASS

Every SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim I could test, tested and held:

- Artifact sha256 `16e39a44…` and source sha256 `30ea79f6…` — verified by my own `shasum`.
- All Scala line citations in the artifact header/comments checked against the source read in
  full: :14-17, :30-36, :39-42, :47-154, :54, :55, :57, :60-99, :62, :65-70, :73-79, :82-85,
  :88-90, :93-99, :101-145, :103-105, :108, :110, :111-115, :117-126, :128-131, :133-138,
  :140-145, :147-152, :149, :152 — **all accurate**.
- All three pinned-library citations verified against
  `repositories/scalus3/scalus/ea3f939bdc3b` (READ ONLY): v1 Contexts.scala:253-259 is exactly
  `isEntirelyAfter` (def at :253); v3 Contexts.scala:15 is exactly
  `import scalus.cardano.onchain.plutus.v1.*`; v3 Contexts.scala:1093-1094 is exactly
  `isSignedBy = signatories.contains`. Exactly one `def isEntirelyAfter` in the pinned tree.
- "the source's Win arm polices no payout output" (header :83-84) — TRUE: Win (:101-145) has
  no output checks.
- Precedent claims all verified in review-log.jsonl (READ ONLY): CU-008 adabasic w2-r1 ACCEPT +
  w2-r2 FINAL ("r2-ACCEPT precedent" accurate); CU-138 w2-r1 ACCEPT + w2-r2 FINAL; CU-204
  w1-r1 ACCEPT; CU-031 w1-r1 ACCEPT + w1-r2 FINAL; CU-094 w2-r1 ACCEPT; CU-152 w2-r1 ACCEPT;
  CU-117 w1-r1 ACCEPT (the declined rung-(b) alternative, correctly characterized).
- "`<=` has no corpus instance" — verified by my grep (comment text only, no operative use).
- "REJECT inside an IF branch has no prior artifact instance" — verified by my grep across all
  adabasic artifacts (CU-028 itself is the only hit). An honest novel-composition admission,
  not an overstatement.
- CU-027 sibling distinctness ("deliberately distinct from sibling CU-027's aiken price-bet
  shape") — verified: CU-027's source is `pricebet/onchain/aiken` with a different datum shape
  (oracle vkh in datum per its pascard notes), vs this Scalus source's parameter-carried
  oracleScriptHash and Option-player datum.
- Parse-gate division of labor is coherent: LIMITATIONS says the LANE did not run the parser
  (L-4), and VERIFICATION.md records the controller's mechanical gate — the recorded data is
  real (I reproduced it byte-for-byte, §6).
- The one claim not mechanically checkable at this base — "the None decode is
  stand-in-specified" for the Option→plain-field Player coarsening — is internally pinned by
  the artifact's own schema note (header :103-117: unjoined bets carry a sentinel that "can
  match no genuine signer list") and matches the accepted CU-008 empty-sentinel reading for the
  identical source pattern; under that recorded decode "Timeout exact" and the Win isDefined
  reasoning both hold. See §8 for what this means I could not check.

**No class-4 finding.**

## 5. License/provenance (blocking) — PASS

- Header (artifact :1-12) carries all A1 fields: unit-id, corpus-row CC-0028, source-repo,
  pinned commit `cbc86fc5…`, source-path, source-sha256 (verified), license MIT, purpose
  spending, base-commit `2c2700dcc…`, date 2026-09-29, lane `w5-cu-028-adabasic`, reviewer
  `queued` — the correct round-1 value (rubric: queued-plus-reviewer only after an earlier
  round; this is round 1).
- SOURCE.md carries the same complete block (lines 3-12) plus per-language artifact paths.
- Lane id **matches coverage.jsonl exactly** (`"lane": "w5-cu-028-adabasic"`, my read of the
  CU-028 adabasic row) — the W2-r1 F-1 defect class is not repeated.
- Dates consistent everywhere: header `date: 2026-09-29` = SOURCE.md Translation date =
  VERIFICATION.md date = coverage.jsonl `"date": "2026-09-29"` — the W2-r1 F-2 defect class is
  not repeated.
- License MIT matches the corpus row (CC-0028, MIT); no GPL/AGPL hygiene issue (A8). **No
  class-5 finding.**

## 6. Parse evidence (blocking) — PASS (A5/A6, reproduced)

Command I ran from `/Users/angerman/Projects/zw3rk/cabol` (no build; pre-existing binary):

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.abas
```

- stdout: `examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.abas:120:1: [ABAS-E2101] TARGET requires a dotted target name`
- **exit 1** — matches VERIFICATION.md adabasic (exit 1, state
  `parse-rejected-route-prelock`, diagnostic prefix `…abas:120:1: [ABAS-E` — the logged line is
  width-truncated at "na"; the full text I obtained, "…dotted target name", matches it) and the
  coverage.jsonl diagnostic.
- Line 120 is `TARGET PlutusV3` — the locked-fixture spelling (ABA-03); the route demands the
  pre-lock dotted form. Baseline proof I ran: the locked fixture itself
  (`test/family/locked_fc01/family_vesting_claim.abas`, sha re-verified) parses to
  `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1 —
  the identical rejection class at its own `TARGET PlutusV3` line. The artifact's rejection is
  therefore the locked-surface baseline class, not an artifact-specific defect; per rubric §5
  and the style guide §"Parse route" this is evidence, not a flaw, and must not be "fixed" by
  weakening to `TARGET Cardano.PlutusV3`.
- A6 determination: (a) every locked-surface form used is authority-sanctioned (§2); (b) the
  parse failure is reproduced by me and logged in VERIFICATION.md → **a6_confirmed = true**;
  the artifact qualifies for accepted-pending-route. **No class-6 finding.**

## 7. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact, the corpus source, both pinned Scalus Contexts.scala
   files, all three unit companions, the locked fixture, style guide, rubric, Phase 8 HTML,
   three precedent artifacts, coverage.jsonl (values in SHA256SUMS).
2. Read in full: the artifact (173 lines), PricebetValidator.scala (165 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, sections/adabasic.md (412 lines incl. v1.1 additions),
   locked fixture, REVIEW-RUBRIC.md.
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, `[ABAS-E2101]` at 120:1
   (§6); same command on the locked fixture → exit 1, same class at 2:1.
4. Phase 8 authority LD-A3/LD-A4 blocks extracted from PHASE8-DESIGN-ACTIONS.html and read
   (python html-unescape).
5. Vendored-library verification: `grep -n 'def isEntirelyAfter'` (v1:253, exactly one in
   tree), `sed` reads of v1:245-265, v3:1-20 (wildcard import at :15), v3:1085-1100
   (isSignedBy at :1093-1094).
6. Precedent sweeps: all adabasic provenance headers (lane/key conventions); `USES`/`DIM`
   conventions (102 artifacts); `<=` / `<` operative instances (CU-012:133, CU-204:71);
   IF-THEN-REJECT prior instances (none besides CU-028); forbidden-form grep on the artifact
   (zero hits); CU-027 sibling datum-shape check.
7. Ledger reads (READ ONLY): review-log.jsonl verdicts for CU-008/138/204/031/094/152/117
   adabasic; coverage.jsonl CU-028 rows (lane/date/sha/diagnostic consistency).
8. Git read-only: `rev-parse HEAD` (c0069de32…), `log -1`, `cat-file -e` on the base pin.

## 8. What I did NOT check

- I did not build anything (`dune build`/`make` forbidden by the ask); the parse gate used the
  pre-existing `_build/install/default/bin/adabasic` binary as-is. No route beyond `parse` was
  run (no compile/execute of the artifact — none is sanctioned for artifacts at this base).
- I did not execute any corpus code; corpus files were read and hashed only.
- The datum-module stand-in `PricebetStateV1` has no on-disk schema product at this base
  ("no schema products resolve at this base" — the campaign stand-in convention, accepted in
  ~100 prior artifacts incl. CU-008); the concrete decode of a source-wire Option-shaped
  `None` datum is therefore not mechanically checkable here. I verified the claim's internal
  consistency (the artifact's schema note pins the sentinel reading) and its consistency with
  the accepted CU-008 empty-sentinel precedent; I did not verify a schema resolver.
- SOURCE.md's controller claim "each lane re-verified independently (70/70 provenance_ok)"
  covers all five lanes of the wave; I verified this cell's substance myself (source sha,
  path, pin) and did not audit the other 69.
- I did not review the unit's four sibling-language artifacts (cabol/pascard/karda/cardalog) —
  out of scope for this cell; cross-language reconciliation is controller-owned.
- I did not independently re-run the drift gate `check_locked_fc01_sources.py` or re-derive
  the style guide's provenance; I used sections/adabasic.md as the style authority it is.
- I did not request or reconstruct the translator's self-report (bias control, plan §9); the
  controller-assembled SOURCE.md/LIMITATIONS.md were audited as claims, credited as proof of
  nothing.

## 9. Findings

None. Zero findings across all six rubric classes; verdict **ACCEPT** (record
accepted-pending-route per the parse state, a6_confirmed = true).
