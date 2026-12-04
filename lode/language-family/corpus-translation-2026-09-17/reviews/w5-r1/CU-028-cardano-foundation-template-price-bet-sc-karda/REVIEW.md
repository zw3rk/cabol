# REVIEW — CU-028-cardano-foundation-template-price-bet-sc x karda (W5 r1)

- **Verdict: ACCEPT** (a6_confirmed = true; the pre-lock route rejects the locked forms, so the artifact records as accepted-pending-route per plan A6 / REVIEW-RUBRIC.md §5)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), 2026-09-29. W5 review round 1 (campaign plan T-21). Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; review session HEAD c0069de32040ea9eb5e7b41f2156f0ddca922ef9.
- **Artifact:** examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.karda (185 lines, 7 code lines) — sha256 99fe3c04afb3e83130071c01e388feb0ce6a97f93ca3b1c667958c7ca8681c63, verified this session.
- **Source of record:** cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72, pricebet/fullstack/scalus/PricebetValidator.scala (166 lines, read in full) — sha256 30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329, verified this session.

## Per-class findings

Zero blocking findings, zero idiomaticity findings. Evidence per class:

### 1. Fidelity — PASS

- **Rendered guards vs source Timeout path.** Artifact lines 172-173 state exactly the two
  Timeout legs of `PricebetValidator.scala:147-152`, in source order, with the source's own
  error strings: (a) `require["Must be signed by owner";(datum`owner) in
  tx`signatories];` renders `require(tx.signatories.exists(_ === state.owner), "Must be
  signed by owner")` (:149) — membership over the complete decoded signatory list is the
  K-idiom for `exists` (fixture :4, KRD-10); (b)
  `require["Deadline not reached";tx[`validity;`from]>datum`deadline];` renders
  `require(tx.validRange.isEntirelyAfter(state.deadline), "Deadline not reached")` (:152)
  with the **strict `>`** direction. Purpose `spending` preserved (the source object has
  only a `spend` handler; header `purpose: spending`; corpus row CC-0028). A9 intact.
- **The strict `>` pin independently verified against the vendored library the header cites.**
  Header lines 42-51 cite scalus3/scalus @ ea3f939bdc3b, scalus-core
  `.../cardano/onchain/plutus/v1/Contexts.scala:253-259` with the v3 re-export. I read it:
  `def isEntirelyAfter(time: PosixTime): Boolean = self.from.boundType match { case
  IntervalBoundType.Finite(fromTime) => if self.from.isInclusive then time < fromTime else
  time <= fromTime; case _ => false }` (v1/Contexts.scala:251-259). Under the checked view's
  effective lower bound F (closed t→t, open t→t+1 ms; KRD-06/KRD-09, authority lines
  977-981): inclusive arm accepts `deadline < from` ⇔ F > deadline; exclusive arm accepts
  `deadline <= from` ⇔ deadline < from+1 = F > deadline. Pointwise exact on every finite
  arm; non-finite → source `case _ => false`, checked view rejects on access — both refuse,
  no acceptance difference. The same family pin was adjudicated ACCEPTED on CU-008 r2
  (W2), whose banner (:40-47) records the identical reduction.
- **Every unrendered leg itemized with accurate line cites.** Header lines 52-93 and the
  in-file obligations comment (:150-170) enumerate all Join/Win/Timeout obligations; I
  verified each cite against the source read this session: Join player-empty :62,
  continuation-output filter :65-72, 2x lovelace via getLovelace :73-79, inline updated
  datum :82-85, player set+signs :88-90, unchanged owner/deadline/exchangeRate :93-99
  (RationalEq cross-multiplication confirmed at vendored
  prelude/Prelude.scala:239-242: `a.numerator * b.denominator == b.numerator *
  a.denominator`); Win player defined+signs :103-105, negated entirely-after fence :108,
  reference-input index :110, script-credential match :111-115, beacon-NFT quantityOf
  "ORACLE" :117-126 (constant :156-159), inline oracle datum :128-131, oracle-timestamp
  fence :133-138, rate-above by cross-multiplication :140-145; Timeout :149/:152. All
  correct.
- **Redeemer-blindness is correctly grounded, not a silent simplification.** The locked
  combinator's policy is `{[tx;datum]}` (fixture :3) — no redeemer parameter exists
  (KRD-15(4)); the header states "one body serves all three paths" (:33-35) and the source's
  own dispatch :59-153 is recorded as a gap. The Win deadline leg (:108, an effective lower
  bound `<= deadline`) is disclosed as unspellable alongside the stated reclaim fence
  because spelling both in one redeemer-blind body would reject every transaction
  (F > deadline ∧ F <= deadline unsatisfiable) — the CU-006 contradictory-fences posture,
  correctly distinguished from CU-006's `0b` fail-closed body (CU-006 karda :125 ends `0b`;
  reviewed ACCEPT w2-r1). Rung-(a) expressible-subset is KRD-17's stated default and the
  accepted CU-008 lineage (CU-008 rendered only the AnnounceWinner path's guards).
- **Parameter posture matches accepted precedent.** `PricebetConfig(oracleScriptHash)` is
  recorded as a gap, not relocated (header :115-126, LIMITATIONS :53) — word-for-word the
  reasoning the accepted CU-020 karda used for its factoryPolicyId (CU-020 karda :87-92,
  ACCEPT w3-r1): KRD-19(3) default declined because reshaping the datum buys nothing while
  every consuming leg stays inexpressible; no literal fabricated (KRD-12/KRD-15(1)).
- **Net acceptance relation independently verified.** "Neither weaker nor stronger — exact
  on Timeout-shaped inputs ... under any redeemer" (header :95-113, LIMITATIONS :57):
  exact on Timeout (the two stated guards are the source's own only two, plus datum
  presence/decode which the combinator owns, matching `datum.getOrFail` :54); stronger on
  every source-accepted Win (its :108 leg demands F <= deadline, contradicting the stated
  fence) and on Joins lacking owner signature or a post-deadline validity start (the
  source's Join carries no deadline leg and requires only the player's signature, :90);
  weaker on owner-signed post-deadline spends under any non-Timeout-shaped redeemer with
  none of that path's checks — the "under any redeemer" wording (:96-98) correctly covers
  the malformed-redeemer class (the source's `redeemer.to[Action]` rejects those; the
  artifact cannot). My own reduction agrees with every clause.
- **Datum-module contract claims verified against the vendored scalus.** Rational:
  `case class Rational(numerator: BigInt, denominator: BigInt)` at
  prelude/Prelude.scala:190 exactly as cited; product-type encoding Constr 0 with two
  integer fields (Data.scala:27-28 encoding law). Option: header :136-137 "Some = Constr 0,
  None = Constr 1" — **confirmed at the instance level**:
  `.../cardano/onchain/plutus/prelude/Option.scala:81-89` (`case Option.Some(v) =>
  constrData(0, ...)`; `case Option.None => constrData(1, mkNilData())`; FromData mirror at
  :76-79), which is the instance the source's `derives FromData, ToData` resolves via its
  `prelude.*` import (PricebetValidator.scala:10). Note for future reviewers: the doc
  comment at scalus-core `uplc/builtin/Data.scala:29` states the *opposite* (None =
  Constr(0)) and is stale relative to the operative prelude instance — do not credit it
  over Option.scala.
- **Sibling-difference claim verified.** Header :128-131 claims distinctness from the
  Aiken twin's `PriceBetDatumV1` (oracle_vkh, bet_amount, no exchangeRate): CU-027 karda
  :23/:85/:114 confirms the sibling datum carries `owner, player, oracle_vkh, target_rate,
  deadline, bet_amount` — differently shaped, claim accurate. The header's aside that the
  Aiken twin spells no-late-settlement as a finite validity upper bound at most the
  deadline is confirmed at `pricebet/onchain/aiken/lib/price_bet.ak:79-80`
  (`interval.Finite(tx_upper) -> (tx_upper <= datum.deadline)?`).

### 2. Surface legality — PASS (A3 by sanction, A7 clean)

Every form in the artifact's 7 code lines maps to the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (sha256 per style guide) or the
frozen extension list (karda.md KRD-15: module/`imports:`/`constrType`/`cast`/
`spendingValidator`/`exportValidator`):

| Artifact line | Form | Sanction |
|---|---|---|
| :1-146,150-170,177-178,184 | `/` slash comments (A1 block + banner) | fixture :1,9,15; KRD-02 |
| :148 | ``imports:`PlutusV3`PricebetStateV1;`` | fixture :2; KRD-03(1)/KRD-14 |
| :171-175 | `betTimeoutLogic:{[tx;datum] … 1b };` | fixture :3-7; KRD-03(2)/KRD-07 |
| :172 | `require["msg";(datum`owner) in tx`signatories];` | fixture :4; KRD-06/KRD-10 |
| :173 | `require["msg";tx[`validity;`from]>datum`deadline];` | fixture :5; KRD-06/KRD-09 (strict `>` refund direction, FC06 refund.karda:19 lineage) |
| :179-182 | `compiledValidator:PlutusV3.spendingValidator[PricebetStateV1.PricebetState; betTimeoutLogic];` | fixture :10-13; KRD-03(3) |
| :185 | `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture :16; KRD-03(4)/KRD-05 |

No pre-lock or cross-language forms: no percent comments, no `plutus: v3` preamble, no
`on Tag:` dispatch, no dot paths, no nested-backtick lookup, no ledger-traversal views, no
`constrType` redeclaration in the artifact (the datum module is imported, KRD-14). The
imported `PricebetStateV1` datum module is not defined in this repo — identical to the
fixture's `VestingDatumV1` and the accepted CU-008 `BettingConfigV1` / CU-020
`ProductDatumV1` / CU-027 `PriceBetDatumV1` convention (product datum library
implementation contract); A7 pseudo-import does not apply to the sanctioned pattern. The
W5 mint-forms/pragma composition hazard named in the review ask is moot: spending-only
artifact, no mint forms, no pragma.

### 3. Idiomaticity — PASS (A4)

Reads like the locked fixture and the accepted same-family artifacts: identical skeleton
and comment placement (provenance block → banner → imports → obligations comment → lambda
→ combinator comment → export); `betTimeoutLogic`/`compiledValidator` lowerCamelCase
(KRD-11, CU-008 `betLogic` family); parenthesized `(datum`owner)` left of `in` exactly as
fixture :4; two `require` guards with distinct source-own messages in source order
(KRD-07); `1b` terminator; `datum`deadline` read from the datum, never hardcoded (KRD-09);
PosixTime-to-PosixTime comparison (KRD-09). Banner length (~130 comment lines) is in
family with accepted CU-008/CU-020. Non-idiomatic-but-legal constructs: none found.

### 4. Honesty — PASS (every testable claim audited)

- Provenance hashes re-verified by me (see Checks). SOURCE.md karda section accurate
  (path, purpose spending, provenance).
- LIMITATIONS karda section (:48-61): every claim tested passed — dispatch inexpressible
  (fixture policy signature has no redeemer), guard-set = Timeout legs only with correct
  cites, Win contradiction disclosed with correct CU-006 posture distinction (CU-006's
  body is the `0b` lineage, CU-028's is rung (a) — both postures individually accepted in
  prior waves and the choice is flagged for reviewer reconciliation as required),
  KRD-15(5)/(6) view-gap classification correct per style guide, parameter posture =
  accepted CU-020 precedent, Option/Rational module-owned spellings correct at the
  instance level (see class 1), time-fence pin verified, net-relation sentence present and
  correct (KRD-17 requirement).
- VERIFICATION.md karda gate data is genuine: my own run reproduced exit 1 and the
  byte-identical diagnostic. The mild attribution tension (LIMITATIONS :59 "syntax route
  not run [by the lane]" vs VERIFICATION.md "(executed via _build/install/default/bin/karda,
  snapshot copy)") resolves as controller-executed unit gating — VERIFICATION.md is the
  unit-level file covering all five languages with mtime 13:19 vs artifact 10:24 — and the
  recorded data is independently confirmed, so no honesty issue.
- No overstated fidelity, no missing limitation, no fabricated verification data. The
  lane's L-1 disclosure (read same-wave sibling CU-027 karda; LIMITATIONS :61) is recorded
  as required.

### 5. License/provenance — PASS (A1 complete, A8 clean)

Header :1-12 carries unit-id, corpus-row CC-0028, source-repo, source-commit, source-path,
source-sha256, license MIT (matches corpus row), purpose spending, base-commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-29, lane `w5-cu-0028-karda`
(KRD-19(2) unit-based convention), reviewer `queued` — correct for a first-round artifact
(KRD-19(1): reviewer field is filled only by the controller after ACCEPT). SOURCE.md
matches the header and the corpus row. MIT source, no GPL/AGPL concern.

### 6. Parse evidence — PASS (A5/A6, reproduced this session)

- Command run (exactly as the review ask specifies, from /Users/angerman/Projects/zw3rk/cabol):
  `_build/install/default/bin/karda check
  examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.karda`
- Output: `karda syntax line 1, column 1-line 1, column 1: unexpected character` — exit 1.
- Matches VERIFICATION.md karda section verbatim (command, exit, mechanical state
  `parse-rejected-route-prelock`, diagnostic). The binary was present and ran; no stale or
  missing executable, so no build was needed (and none was run, per the ask).

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (table in class 2); the rejection is
the route speaking the pre-lock surface at the base commit — the same rejection the style
guide's verification note records for the fixture itself. (b) The parse failure is
reproduced by me this session and was already logged in VERIFICATION.md. The artifact
records as **accepted-pending-route** per REVIEW-RUBRIC.md §5.

## Findings summary

None. Two non-blocking observations recorded for the campaign:

1. **Corpus-library doc quirk (not an artifact defect):** scalus-core
   `uplc/builtin/Data.scala:29` documents the Option Data encoding inverted (None =
   Constr(0)) relative to the operative prelude instance
   (`cardano/onchain/plutus/prelude/Option.scala:81-89`: Some = Constr 0, None = Constr 1,
   which is what `derives` + `prelude.*` resolves). The artifact's banner states the
   correct (instance-level) encoding; future reviewers auditing Scalus Option fields
   should cite Option.scala, not the Data.scala doc comment.
2. **Gate attribution:** VERIFICATION.md is controller-executed while lanes record "route
   not run" per L-4 — consistent once read as unit-level controller gating; no action
   needed.

## Checks run this session (evidence index)

1. `shasum -a 256` artifact → 99fe3c04afb3e83130071c01e388feb0ce6a97f93ca3b1c667958c7ca8681c63 (matches ask, header :6 via source, SOURCE.md :9); source PricebetValidator.scala → 30ea79f62f3baf4f9c50fecb5bafbd25c87756a5ca72b50aa630ac467546c329 (matches ask and expected pin).
2. Read PricebetValidator.scala in full (166 lines) and the artifact in full (185 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
3. Read the style authorities: sections/karda.md (KRD-01..KRD-19), locked fixture test/family/locked_fc01/family_vesting_claim.karda, REVIEW-RUBRIC.md; confirmed PHASE8-DESIGN-ACTIONS.html and examples/family/contracts/FC00-FC07 exist.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (A6 reproduction).
5. Vendored scalus @ ea3f939bdc3b (corpus read-only): v1/Contexts.scala:251-259 isEntirelyAfter; v3/Contexts.scala:28-33 v1 Interval re-export and :878-884 TxInfo.validRange; prelude/Prelude.scala:190 Rational case class and :239-242 RationalEq; prelude/Option.scala:76-89 Option FromData/ToData; uplc/builtin/Data.scala:25-30 encoding law (and its stale line 29).
6. Precedents: CU-008 karda r1 REVISE / r2 ACCEPT (accepted-pending-route) read in full — same skeleton, same strict `>` pin; CU-020 karda :80-92 parameter posture (ACCEPT w3-r1); CU-006 karda :95-112 Option wording (identical and correct) and :125 `0b` lineage (ACCEPT w2-r1); CU-040 karda :58 Status precedent; CU-027 karda :23,:85,:114 sibling datum shape.
7. Aiken twin: pricebet/onchain/aiken/lib/price_bet.ak:79-80 upper-bound spelling (banner claim).
8. `git rev-parse HEAD` → c0069de32040ea9eb5e7b41f2156f0ddca922ef9 (session context only; no branch switch, no writes outside this dossier).

## What I did NOT check

- No dune/make build was run (forbidden by the ask); the karda binary existed and executed, so no stale-executable finding arises.
- The product datum module `PricebetStateV1` was not compiled or located as a repo artifact — no such library exists in-repo at the base commit; per the accepted CU-008/CU-020/CU-027/fixture convention it is an implementation contract, and the artifact discloses it as unverified in-lane (LIMITATIONS :58).
- CU-040's own review dossier was not found by my scan of reviews/*/ (only its artifact was read, :58); its citation is corroborated by the directly verified CU-006 precedent of the same class.
- The four non-karda sibling artifacts of CU-028 were not reviewed (out of scope; per-unit cross-language reconciliation is controller-owned).
- Campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl, etc.) were neither read nor written — write-forbidden, and not needed for this verdict.
- I did not verify the header's claim that the template's own build compiles against scalus @ ea3f939bdc3b via a lockfile (the corpus checkout at that commit exists and its code is what I verified the semantic claims against; the version-pin chain to the template's build was taken from the corpus's checkout layout, not from an sbt lock read).
