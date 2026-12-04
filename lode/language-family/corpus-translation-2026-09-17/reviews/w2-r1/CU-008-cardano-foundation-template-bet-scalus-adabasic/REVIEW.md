# VERDICT: REVISE — CU-008-cardano-foundation-template-bet-scalus × adabasic (W2 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-22 (reviewer identity per dispatch; session executed 2026-09-26 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to
  exist: `git cat-file -e 2c2700dcc…` OK; `git log -1` shows commit date 2026-09-18)
- repo HEAD at review time: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2
  authoring (T-19/T-12) — 120 artifacts across 24 units, …"), branch
  `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas`
  sha256 `f98330ab0bb737101423f784cf93b4ef6bdaf771b2255f41a3a201c7f6cc0733` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 below), and the route parse failure is reproduced by me and logged in
  VERIFICATION.md (§6 below). Per rubric §5 the artifact qualifies for `accepted-pending-route`
  **once the two header corrections below are applied**; the corrections touch only apostrophe
  comment lines 10–11, so this A6 confirmation carries over to the corrected bytes provided the
  policy body (lines 57–132) is not otherwise changed.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r1/CU-008-cardano-foundation-template-bet-scalus-adabasic/`, created with
  `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `cat-file`); no builds run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
  The campaign ledger (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`) was **read** only,
  to audit header↔ledger consistency per ABA-24(2) and the W1-r1/W2-r1 precedent.

## 0. Verdict in one paragraph

The policy body of this artifact is **correct as written**: a sanctioned locked-surface
translation of the Cardano Foundation Scalus Bet template's spending arm — `Join` failed closed
(ABA-22 rung b) with every source condition of BettingValidator.scala:92–158 recorded as a gap,
`AnnounceWinner` rendered at rung (a) with its two expressible legs (oracle signature; strict
post-expiry lower bound) exactly matching the source and grounded line-by-line against the
pinned Scalus library copy, `Timeout` rendered at rung (a) with the source's
player1-OR-player2 signature disjunction spelled exactly as the accepted CU-041 IF/ELSE pattern,
every dropped leg honestly recorded in both the artifact comments and LIMITATIONS.md with
per-leg net acceptance relations, and the dual-purpose source's mint arm (:261–305) disclosed as
a purpose capability gap per the campaign rule. The parse gate reproduces byte-for-byte. The
verdict is REVISE **only** for two class-5 (license/provenance) header-data defects, the same
two the W1 round-1 review found and the sibling W2-r1 CU-007-adabasic review (same wave, same
shape) issued: (F-1) the header lane id `w2-cu-0008-adabasic` does not match the coverage.jsonl
lane `w2-cu-008-adabasic` (ABA-24(2): lane ids match coverage.jsonl); (F-2) the header date
`2026-09-24` contradicts the unit's SOURCE.md (Translation date 2026-09-26), VERIFICATION.md
(date 2026-09-26), and the coverage.jsonl row (`"date": "2026-09-26"`). Both are one-token
comment-line edits (artifact lines 10–11); both are wave-wide across W2 (my sweep: all 24 W2
adabasic headers carry the four-digit `w2-cu-00NN`/`w2-cu-0NNN` lane shape and date 2026-09-24),
so the controller may prefer one mechanical sweep + re-gate — but per L-5 this artifact's
correction goes to a fresh lane with these notes. No body change is requested; any body
"correction" would be wrong.

## 1. Fidelity (blocking) — PASS

Source of record read IN FULL this session:
`…/cardano-templates/cbc86fc5d5a2/bet/fullstack/scalus/BettingValidator.scala` (307 lines),
sha256 `1f4d9ab4aeea1f81ed396387c3e5d4b33804d01bbe1bfa01df6b5228c50a7322` — my own
`shasum -a 256` matches the dispatch value, the artifact header (line 6), and SOURCE.md (line 9).

Every policy-bearing element of the source is either traceable in the artifact or recorded in
LIMITATIONS.md; nothing is silently simplified:

| Source element (BettingValidator.scala line) | Disposition | Evidence |
|---|---|---|
| mint arm, whole (:261–305: exactly one token type qty +1/−1, single inline-Config script output, player1 signs, player2 empty, oracle≠player1, expiration in future) | purpose capability gap, recorded | artifact header comment lines 26–29; LIMITATIONS adabasic entry 1 (cites ABA-20 row 1 — verified against sections/adabasic.md:288) |
| spend entry own-input decode: script credential + inline datum + `currentDatum.to[Config]`, else fail (:77–89) | rendered at the sanctioned surface boundary + gap for the inline-only half | `DIM BetConfig AS Config = Ctx.Datum` (artifact:66) with comment lines 63–65; LD-A3 DIM semantics (presence + typed decode, reject on missing/malformed — verified verbatim in PHASE8-DESIGN-ACTIONS.html `id="ld-a3"`); inline-vs-hashed indistinguishability recorded in LIMITATIONS entry 8 |
| `redeemer.to[Action]` decode, total (:91) | rendered | `SELECT CASE REDEEMER` (artifact:68) + `CASE ELSE REJECT "unsupported redeemer"` (artifact:126–129; comment cites :91) |
| Join leg (:92–158), all ten requires: continuing-output decode (:93–108), player2 empty sentinel (:110), bet token in input (:114) and output (:119), output address incl. staking credential (:124), joiner signature read from NEW datum (:128), oracle/player1/expiration unchanged (:132,:136,:152), joiner≠player1 / ≠oracle (:140,:144), exact doubling (:148), `isEntirelyBefore` upper-bound fence (:156) | fail-closed `REJECT "join cannot be verified"` (artifact:84), ABA-22 rung b; every obligation enumerated in artifact comment lines 70–83 | LIMITATIONS entry 3; my per-require check: each touches continuing-output datum, value, address, equality/inequality, byte-length sentinel, or validity upper bound — none expressible on the locked surface (ABA-20 rows; the only Join signer test reads the joiner from the *new* output datum :96/:128, inexpressible). Net relation "strictly stronger" accurate: artifact accepts no Join, source accepts well-formed Joins |
| AnnounceWinner: `isSignedBy(oracle)` (:185–188) | **rendered exactly** | `REQUIRE BetConfig.Oracle IN Ctx.Signers` (artifact:92); grounding claim "isSignedBy is signatories.contains (v3 Contexts.scala:1093-1094)" **verified** by me against the pinned scalus copy (`ea3f939bdc3b/…/v3/Contexts.scala:1093-1094`: `def isSignedBy(pubKeyHash)… = self.signatories.contains(pubKeyHash)`) |
| AnnounceWinner: `validRange.isEntirelyAfter(expiration)` (:189–192) | **rendered exactly, strict `>`** | `REQUIRE Ctx.ValidityStart > BetConfig.Expiration` (artifact:93). Header grounding **verified**: v1 Contexts.scala:253–259 is exactly `isEntirelyAfter` (`Finite(fromTime)` → inclusive `time < fromTime`, exclusive `time <= fromTime`; non-finite → false), and v3 Contexts.scala:15 is exactly `import scalus.cardano.onchain.plutus.v1.*`; the pinned tree contains exactly ONE `def isEntirelyAfter` (my grep across `scalus3/scalus/ea3f939bdc3b`), so resolution is unambiguous. Under LD-A3's `Ctx.ValidityStart` (closed t′→t′, open t′→t′+1 ms, non-finite rejects — verified verbatim in the LD-A3 block) both finite arms reduce to `F > t`; hence `>` and not `>=` is correct — consistent with ABA-21's pinned strict-helper mapping |
| AnnounceWinner: `payoutOutputIdx >= 0` (:162–165) + indexed `outputs.at` (:166–167) | recorded gap (no redeemer payload access, no output indexing) | artifact comment lines 94–100; LIMITATIONS entries 4 and 6 (LD-A4 bare `SELECT CASE REDEEMER` sanction — verified verbatim in the Phase 8 HTML) |
| AnnounceWinner: `winner === player1 \|\| winner === player2` (:168–171) | recorded gap (payload field + equality + OR all unattested) | artifact comment lines 96–97; LIMITATIONS entry 4 |
| AnnounceWinner: `player2.hash.length != 0` joined precondition (:172–175) | recorded gap (no bytestring emptiness test — ABA-16/FAM-2 open decision) | artifact comment lines 97–98; LIMITATIONS entries 4 and 7 |
| AnnounceWinner: payout to `Address.fromPubKeyHash(winner)` (:176–179) and `payoutValue >= value` (:180–184) | recorded gap (no output introspection) | artifact comment lines 98–100 ("the indexed payout output — a winner-paid output holding at least the bet's lovelace (:161-167, :180-184)"); LIMITATIONS entry 4. Observation N-1: the explicit line cites skip :176–179, but the substance (winner-address routing) is inside "winner-paid output" — substance disclosed, citation imprecision only, non-blocking |
| AnnounceWinner: bet-token burn `quantityOf === -1` (:193–199) | recorded gap (no mint view) | artifact comment lines 100–102; LIMITATIONS entry 4 |
| AnnounceWinner arm net relation: weaker (accepts some txs the source rejects) | **honestly stated in both places** | artifact comment lines 102–103; LIMITATIONS entry 4 |
| Timeout: `isEntirelyAfter(expiration)` (:203–206) | **rendered exactly, strict `>`** | `REQUIRE Ctx.ValidityStart > BetConfig.Expiration` (artifact:112); same verified grounding as above |
| Timeout: `isSignedBy(player1) \|\| isSignedBy(player2)` (:207–211) | **rendered exactly** as IF/ELSE (boolean OR unattested on locked surface — ABA-20 row) | artifact:120–125 `IF BetConfig.Player1 IN Ctx.Signers THEN ACCEPT ELSE REQUIRE BetConfig.Player2 IN Ctx.Signers; ACCEPT END IF` — logically exact encoding of the disjunction (accept iff p1∨p2 signed). The cited "CU-041 pattern" **verified**: CU-041 `.abas:35-43` is the same IF/ELSE-OR shape (`IF ClaimDatum.Owner IN Ctx.Signers THEN ACCEPT ELSE … ACCEPT END IF`), re-reviewed ACCEPT at t17-r3 per sections/adabasic.md:324–327 |
| Timeout: exactly-one-bet-input guard (:215–218), token burn (:219–225), refund legs (:226–242 — whole pot to player1 unjoined / half each joined via `totalPaidTo` fold) | recorded gaps (no input enumeration, no mint view, no output aggregation) | artifact comment lines 113–119; LIMITATIONS entry 5 |
| Timeout arm net relation: weaker | **honestly stated in both places** | artifact comment lines 113–119; LIMITATIONS entry 5; IF/ELSE-bypass note in entry 9 |
| helpers `betTokenName` (:244–248) and `totalPaidTo` (:250–255) | recorded gap (no functions/iteration — ABA-13/ABA-20 rows) | LIMITATIONS entry 11 |
| redeemer constructor names Join / AnnounceWinner / Timeout (:40–56) | spelled as PascalCase CASE labels | artifact:69,85,105; LD-A4 supplemental form (labels `Claim`/`Refund`); ABA-17 |
| `CASE ELSE` totality | rendered, literal LD-A4 message | artifact:126–129 `REJECT "unsupported redeemer"` — byte-identical to the LD-A4 supplemental example string |

Dual-purpose handling follows the campaign rule (expressible purpose rendered, mint recorded as
gap — judge the recording, not the gap): the recording is thorough and accurate in the header
comment (lines 26–29), LIMITATIONS entry 1, and SOURCE.md line 20. **No class-1 finding.**

## 2. Surface legality (blocking) — PASS (A6 forms all sanctioned)

Form-by-form sanction check (artifact read in full, 132 lines; authorities: locked fixture
`test/family/locked_fc01/family_vesting_claim.abas` — sha256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` re-verified by me this
session, matching sections/adabasic.md line 9; Phase 8 authority LD-A3/LD-A4 sections extracted
and read directly from `PHASE8-DESIGN-ACTIONS.html` via python html-unescape this session):

| Artifact form (line) | Sanction |
|---|---|
| `CONTRACT FamilyBet` … `END CONTRACT` (:57, :132) | fixture:1,15; ABA-01 |
| `TARGET PlutusV3` (:58) | fixture:2; LD-A3 table row verified verbatim; ABA-03 (locked spelling; the pre-lock route's rejection of it is the expected baseline behavior) |
| `USES ConfigV1` (:59) | fixture:3 form (`USES VestingDatumV1`); module→type naming `ConfigV1`→`Config` mirrors fixture `VestingDatumV1`→`VestingDatum`; stand-in module disclosed in header lines 49–55 and LIMITATIONS entry 12 (CU-042 precedent; same accepted situation as CU-005's `AuctionDatumV1` and CU-007's `BetDatumV1` — no schema products resolve at base `2c2700d`). LD-A3: one module per line, no comma list — respected |
| `VALIDATOR Bet` / `SPENDING CONTEXT Ctx` / `END VALIDATOR` (:61–62, :131) | fixture:5–6,14; LD-A3; ABA-04 |
| `DIM BetConfig AS Config = Ctx.Datum` (:66) | fixture:7; LD-A3 (`DIM … AS … = …` general typed-local form); ABA-07 |
| `SELECT CASE REDEEMER` / `CASE Join` / `CASE AnnounceWinner` / `CASE Timeout` / `CASE ELSE` / `END SELECT` (:68–130) | LD-A4 supplemental example, verified verbatim in PHASE8-DESIGN-ACTIONS.html (`id="ld-a4"` block contains exactly `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12. Bare `REDEEMER` selection only — no payload binding attempted (ABA-20 row 2) |
| `REQUIRE BetConfig.Oracle IN Ctx.Signers` (:92); `REQUIRE BetConfig.Player2 IN Ctx.Signers` (:123); `IF BetConfig.Player1 IN Ctx.Signers THEN` (:120) | fixture:10 form; LD-A3 (`IN` ordinary typed membership; `Ctx.Signers` = `LIST OF PaymentKeyHash`); ABA-15 |
| `REQUIRE Ctx.ValidityStart > BetConfig.Expiration` (:93, :112) | fixture:11 form with `>`; ABA-21 strict-helper spelling; strictness grounded in pinned Scalus v1 Contexts.scala:253–259 (verified, §1) |
| `IF … THEN … ELSE … END IF` (:120–125) | LD-A4 (`END IF` mandatory, `ELSE` optional; `IF PAID_AMOUNT >= MINIMUM_PAID THEN / ACCEPT / END IF` supplemental verified verbatim); ABA-11 |
| `REJECT "join cannot be verified"` (:84), `REJECT "unsupported redeemer"` (:129) | LD-A4 supplemental (`REJECT "refund is unavailable"`); ABA-06 quoted message |
| `ACCEPT` (:104, :121, :124) | fixture:13; ABA-05 |
| apostrophe comments throughout (header lines 1–55, body rationale) | fixture:9; LD-A3 ("comments start with apostrophe or REM; the CABOL `*>` marker is rejected"); ABA-02/ABA-18 |

No invented syntax, no pre-lock/locked mixing, no cross-language leakage: my grep of the
artifact for `\*>`, `REM `, `MATCH `, `WHEN `, `WITH `, `TRANSACTION_`, `OUTPUT_PAID_TO`,
`FOR EACH`, `{`, `}`, `%`, `MINTING`, `ELSE REJECT`, `GOTO` returned zero hits (exit 1).
**No class-2 finding.**

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `FamilyBet` follows the `Family<Unit><Phrase>` fixture pattern and matches
  the sibling CU-007 artifact's contract name (same template family); `Bet`, `BetConfig`,
  `Player1`, `Player2`, `Oracle`, `Expiration`, `Join`, `AnnounceWinner`, `Timeout` all
  PascalCase; keywords uppercase; short context name `Ctx`. The header's schema note (lines
  49–55) deliberately distinguishes `ConfigV1` from sibling CU-007's `BetDatumV1` — the source's
  own datum type name is `Config` (:30) — unit-consistent naming choice, disclosed.
- Layout per ABA-18: four-space indent per level verified (validator body 4 / CASE 8 /
  statements 12 / IF branches 16), one statement per line, apostrophe rationale comments — the
  fixture's house style.
- One `REQUIRE` per policy condition, in policy order, with rationale comments (ABA-10) —
  AnnounceWinner :89–93 and Timeout :107–112 read exactly like FC01's body shape.
- Posture mix per ABA-22 with explicit rung citations in-artifact: Join at rung (b) with the
  CU-017-style one-message-per-leg fail-closed form; AnnounceWinner/Timeout at rung (a) with
  in-artifact "accepts some transactions the source would reject" disclosures — the exact
  posture the W2-r1 sibling review (CU-007-adabasic) judged correct-as-written on the same
  template, and consistent with the accepted CU-005 Settle precedent. The lane flagged the
  rung-(a)-vs-(b) choice as an uncertainty; I adjudicate: rung (a) is ABA-22's stated default,
  the oracle/player signatures are the design's authorization anchors, the disclosures are
  complete in both artifact and LIMITATIONS, and per-leg net relations are stated — the choice
  stands.
- Header key casing/order deviates from ABA-02's illustrative template but matches every
  accepted campaign artifact sampled (CU-007 W2 sibling header identical in shape; W1 accepted
  headers likewise); ABA-02 itself classifies the keys as "campaign metadata convention … not
  language syntax".

**No class-3 finding.**

## 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited against reality:

- provenance quintuple (repo, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
  `bet/fullstack/scalus/BettingValidator.scala`, sha256) — **verified**: the local corpus file
  at that path under `cbc86fc5d5a2/` hashes to the recorded value (my own `shasum -a 256`);
  `LICENSE` at the pinned tree root reads "MIT License … Copyright (c) 2025 Cardano Foundation"
  — license claim MIT **true** (my `head -5` of the pinned LICENSE).
- SOURCE.md adabasic row purpose statement ("spending (source is multipurpose spend+mint; the
  mint arm is a recorded purpose capability gap)") — **accurate**: source declares
  `inline override def spend` (:71) and `inline override def mint` (:261). Precise, unlike the
  imprecise label the CU-007 sibling review noted on its unit's SOURCE.md.
- Boundary grounding claims (artifact header lines 36–47) — **verified line-by-line** against
  the pinned library copy `scalus3/scalus` `ea3f939bdc3b`: isSignedBy = signatories.contains at
  v3 Contexts.scala:1093–1094 ✓; isEntirelyAfter at v1 Contexts.scala:253–259 with exactly the
  stated inclusive/exclusive/non-finite arms ✓; isEntirelyBefore at v1 Contexts.scala:264–270
  matching on `self.to` (the upper bound) ✓; v3 Contexts.scala:15 is exactly
  `import scalus.cardano.onchain.plutus.v1.*` ✓. Only one `def isEntirelyAfter` exists in the
  whole pinned tree (my grep), so the resolution target is unambiguous; the derived "`>` and not
  `>=`" conclusion is correct under LD-A3's ValidityStart semantics. The sibling-lane doubt the
  karda section of this unit's LIMITATIONS records ("the Scalus library definition is absent
  from the corpus checkout") is refuted by the pinned copy's presence — the adabasic lane's
  grounding is the verified one.
- "empty-bytes sentinel (:110, :173)" — **verified**: `player2.hash.length === BigInt(0)` at
  :110, `!= BigInt(0)` at :173; sentinel also at :226 and :295 as LIMITATIONS entry 7 states.
- "no bytestring emptiness test on this surface", "no locked spelling for the validity upper
  bound", "only SPENDING CONTEXT sanctioned", "only constructor selection sanctioned for
  REDEEMER" — **verified** against sections/adabasic.md ABA-16/ABA-20 table rows and the LD-A4
  supplemental form.
- "campaign datum-module stand-in … no schema products resolve at this base" (header lines
  49–55; LIMITATIONS entry 12) — consistent with the accepted CU-005 (`AuctionDatumV1`) and
  CU-007 (`BetDatumV1`) artifacts I read; not a fabricated schema claim — the stand-in nature is
  disclosed in the artifact itself.
- "CU-041 pattern" (LIMITATIONS entry 9) — **verified**: CU-041 `.abas:35–43` is the same
  IF/ELSE-OR encoding; CU-041's re-spell was re-reviewed ACCEPT at t17-r3 (sections/adabasic.md
  lines 324–327).
- "Parser not run per the work order — the verification route is the controller's" (LIMITATIONS
  line 22) — consistent with VERIFICATION.md, which records the controller-run gate (exit 1,
  diagnostic), which I reproduced byte-for-byte (§6); no fake verification data anywhere.
- Lane uncertainties (LIMITATIONS line 22) are flagged for review rather than asserted as
  settled — the disclosure mechanism working as intended; the date-pin part of that uncertainty
  is superseded by the ledger and lands via the REVISE companion edit below, not as an honesty
  violation.
- Net acceptance relations are stated per leg (Join strictly stronger; AnnounceWinner weaker;
  Timeout weaker) — all accurate per the trace table in §1, satisfying ABA-22's net-relation law.

Observation N-2 (non-blocking): the artifact header's schema note says the Scalus datum shape is
"Player1 PaymentKeyHash, …" where the source declares `PubKeyHash` (:31–34). The coarsening is
forced by the surface (`Ctx.Signers` is `LIST OF PaymentKeyHash`, LD-A3) and follows the
sibling-recorded PubKeyHash→PaymentKeyHash precedent (this unit's pascard LIMITATIONS entry);
the header discloses the shape it uses. Documentation note only — not a fidelity or honesty
defect. **No class-4 finding.**

## 5. License/provenance (blocking) — TWO FINDINGS (REVISE)

Header block (artifact lines 1–12) carries all A1-required fields — unit id, corpus row, repo,
pin, path, source sha256, license, purpose, base commit, date, lane, reviewer — and
`reviewer: queued` (line 12) is correct for an artifact not yet through review (ABA-24(1)).
License MIT is hygienic (A8; no GPL/AGPL involved). Two fields are wrong against the campaign
ledger and the unit's own records:

- **F-1 (class 5): header lane id does not match coverage.jsonl.** Artifact line 11 reads
  `' lane: w2-cu-0008-adabasic` (four-digit). The coverage.jsonl row for this artifact
  (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, row `"unit_id":
  "CU-008-cardano-foundation-template-bet-scalus"`, `"language": "adabasic"`,
  `"artifact_sha256": "f98330ab…cc0733"` — hash match verified) records `"lane":
  "w2-cu-008-adabasic"` (three-digit, matching the unit slug `CU-008`). ABA-24(2): "Lane ids are
  unit-based … matching coverage.jsonl". Identical defect class to W1-r1 (CU-038) and to the
  W2-r1 sibling CU-007-adabasic finding F-1. The defect is wave-wide in W2 (my sweep: all 24 W2
  adabasic headers carry the four-digit `w2-cu-00NN`/`w2-cu-0NNN` shape; the ledger rows carry
  three-digit) — the same campaign-wide-mechanical-sweep situation the W1 and CU-007 reviewers
  noted.
  **Exact correction:** artifact line 11 → `' lane: w2-cu-008-adabasic`.
- **F-2 (class 5): header date contradicts the unit's own records and the ledger.** Artifact
  line 10 reads `' date: 2026-09-24`. SOURCE.md line 12: "Translation date: 2026-09-26";
  VERIFICATION.md line 3: "date: 2026-09-26 (W2 authoring gate)"; coverage.jsonl row: `"date":
  "2026-09-26"`. Same defect class as W1-r1 / CU-007-F-2, fixed in W1-r2 by aligning header to
  the ledger.
  **Exact correction:** artifact line 10 → `' date: 2026-09-26`.
- **Required companion edit (honesty hygiene, same revise round):** LIMITATIONS.md adabasic
  "Lane uncertainties" paragraph (line 22) currently justifies the wrong date ("Header date
  2026-09-24 was pinned by the work order (today is 2026-09-26)"). Per ABA-21's
  stale-justification law, once the header is corrected the justification must not stand:
  strike that sentence or rewrite it to record that the header now matches coverage.jsonl /
  SOURCE.md. (The work order itself is not in the repo under
  `lode/language-family/corpus-translation-2026-09-17/` at the locations searched, so the
  "pinned by the work order" claim is unverifiable from the record; the ledger is the
  authoritative convention source per ABA-24(2).)

Both corrections are apostrophe comment-line edits only; no policy body change.

## 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md (lines 11–14) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…abas:58:1: [ABAS-E2101] TARGET requires a dotted target name`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.abas:58:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit, and identical to the diagnostic the dispatch ask
named. The rejection stems from the locked-surface `TARGET PlutusV3` spelling (fixture:2)
rejected by the pre-lock route — the documented baseline behavior (sections/adabasic.md lines
29–33), not an artifact defect. Combined with §2 (every locked-surface form sanctioned), **A6 is
confirmed: a6_confirmed = true**, and per rubric §5 the artifact qualifies as
`accepted-pending-route` once F-1/F-2 land (the re-gate of the corrected bytes must reproduce
this same diagnostic at line 58 — line numbers are unaffected by the comment-line token edits).

## Checks run (this session)

1. `shasum -a 256` artifact → `f98330ab…cc0733` ✓ matches dispatch + coverage.jsonl row.
2. `shasum -a 256` corpus source BettingValidator.scala → `1f4d9ab4…a7322` ✓ matches dispatch +
   header (line 6) + SOURCE.md (line 9).
3. Read BettingValidator.scala in full (307 lines); policy trace table in §1 built from it.
4. Read artifact in full (132 lines); SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `shasum -a 256` locked fixture → `964b9604…f649d9` ✓ matches sections/adabasic.md:9.
6. Read `sections/adabasic.md` (style rules ABA-01…ABA-24) in full; LD-A3 and LD-A4 sections of
   `PHASE8-DESIGN-ACTIONS.html` extracted via python html-unescape and verified verbatim
   (DIM/IN/ValidityStart semantics; SELECT CASE REDEEMER + REJECT "unsupported redeemer"
   supplemental example).
7. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic 58:1 ABAS-E2101
   (reproduced; §6).
8. Scalus grounding verification: `sed -n`/`grep -n` on pinned
   `scalus3/scalus/ea3f939bdc3b/…/v1/Contexts.scala` (:253–259 isEntirelyAfter, :264–270
   isEntirelyBefore, extension-on-Interval context) and `…/v3/Contexts.scala` (:15 v1 wildcard
   import, :1093–1094 isSignedBy); tree-wide grep confirming exactly one `def isEntirelyAfter`.
9. Corpus license: `head -5` pinned-tree LICENSE (MIT, Cardano Foundation 2025).
10. Grep artifact for pre-lock/foreign markers (`\*>`, `REM `, `MATCH `, `WHEN `, `WITH `,
    `TRANSACTION_`, `OUTPUT_PAID_TO`, `FOR EACH`, `{}`, `%`, `MINTING`, `ELSE REJECT`, `GOTO`)
    → zero hits (exit 1).
11. Precedent audit: CU-007-adabasic artifact + its W2-r1 REVIEW.md read in full (same-template
    sibling; identical posture adjudicated correct-as-written; F-1/F-2 defect class
    established); CU-041 `.abas:28–48` read (IF/ELSE-OR pattern verified); W2-selection.md line
    68 read (CU-008 row: "Scalus twin of #2 — deliberate same-state-machine/cross-language
    pair").
12. Header-convention sweep: `grep -h "^' lane:/^' date:/^' reviewer:"` across all campaign
    `.abas` files → all 24 W2 adabasic headers carry date 2026-09-24 + four-digit lane; all
    carry `reviewer: queued` (one W1 artifact carries a longer queued sentence).
13. coverage.jsonl (READ ONLY): CU-008 rows for all five languages (adabasic lane
    `w2-cu-008-adabasic`, date 2026-09-26, artifact sha256 match, `gate_verdict: OK`).
14. `git cat-file -e 2c2700dcc…` + `git log -1` → base commit exists (2026-09-18); `git log -1`
    for HEAD.

## What I did NOT check

- I did not run `dune exec adabasic -- parse` itself (the `_build/install/default/bin/adabasic`
  binary it would dispatch to was invoked directly instead — same executable, per
  VERIFICATION.md's own parenthetical); no builds of any kind (`dune build`/`make` prohibited
  and not needed — the binary was present and reproduced the recorded gate).
- I did not execute or compile any corpus code (read/hash only, per law); the Scalus library
  files were read at the pinned commit `ea3f939bdc3b`, not compiled — the strictness mapping is
  grounded in the cited definitions plus LD-A3, the campaign-sanctioned authority pair.
- The W2 work order for this lane is not in the repo at the locations I searched
  (`lode/language-family/corpus-translation-2026-09-17/`), so the lane's "pinned by the work
  order" claim for the header date could not be audited against the work-order text; it is
  superseded by the ledger convention regardless (ABA-24(2)).
- I did not verify the other four languages' artifacts of this unit (out of scope: this review
  is the adabasic cell only); where sibling LIMITATIONS sections were consulted, the claims used
  were only about the shared source, which I read myself.
- The FC00–FC07 canonical examples were relied on through the style guide's verbatim citations
  (tier-3 authorities for naming/layout only); no artifact form rests solely on an FC precedent,
  so no independent FC re-read was needed beyond the guide.
- No GLM/Qwen/Astra dispatch was made or needed; reviewer identity is as stated in the header.

## Exact corrections for the fresh revise lane (L-5)

1. Artifact line 10: `' date: 2026-09-24` → `' date: 2026-09-26` (match SOURCE.md:12,
   VERIFICATION.md:3, coverage.jsonl).
2. Artifact line 11: `' lane: w2-cu-0008-adabasic` → `' lane: w2-cu-008-adabasic` (match
   coverage.jsonl; ABA-24(2); W1-r2 corrected-header convention).
3. LIMITATIONS.md adabasic section, "Lane uncertainties" paragraph (line 22): strike or rewrite
   the sentence "Header date 2026-09-24 was pinned by the work order (today is 2026-09-26)" so
   it no longer justifies the superseded value (ABA-21 stale-justification law).
   Optional, non-blocking: add `:176-179` to the AnnounceWinner payout-leg line cites in the
   artifact comment (lines 98–100) and LIMITATIONS entry 4 (observation N-1); note the
   PubKeyHash→PaymentKeyHash nominal coarsening explicitly in LIMITATIONS (observation N-2).
4. Do NOT change the policy body (lines 57–132) — it is correct as written; re-gate must
   reproduce `…:58:1: [ABAS-E2101] TARGET requires a dotted target name`, exit 1.
