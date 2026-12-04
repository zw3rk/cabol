# Senior review (W2 round 1) — CU-008-cardano-foundation-template-bet-scalus × karda

**VERDICT: REVISE** — **a6_confirmed: true**. The artifact's locked-surface code is
correct and fully sanctioned, and its parse rejection is the pre-lock route's
whole-surface behavior (reproduced byte-identically here). Three blocking record
defects, all in the fidelity/honesty prose (artifact header net-relation bullets and
LIMITATIONS.md), require exact corrections: (F-1) LIMITATIONS claims the Scalus
interval-helper definitions are "absent from the corpus checkout" — they are vendored
and they *confirm* the artifact's strict `>` spelling exactly; (F-2) the header's
"every source-accepted Timeout spend rejects" bullet is false (oracle-co-signed
source-accepted timeouts satisfy both guards and are accepted); (F-3) the header's
"always-valid announce … where the source's interval logic accepts" bullet is false
(the vendored `isEntirelyAfter` returns false on any non-finite lower bound — both
sides refuse). No code change is needed; the headline net relation "neither weaker nor
stronger" survives the corrections. Not REJECT: no rubric class-4 REJECT trigger
applies (fidelity is not overstated — the expressed set is exactly as claimed; no
limitation is missing; the mechanical-gate data is genuine and reproduced), and the
acceptance-critical disclosure (oracle-signed post-expiry spends pass with no
payout/burn/player checks) is present and correct. Campaign precedent treats
net-relation wording errors as revise-round items (KRD-17 note re CU-017 cardalog
round-1). Controller disposition after a fresh revise lane applies the three text
corrections and re-runs the gate: **accepted-pending-route** (rubric §5 / plan A6:
(a) every locked-surface form used is authority/fixture-sanctioned, (b) the parse
failure is reproduced and logged).

Artifact under review: sha256 `e1a8f9b80973463e97d57baa1467de8ee4fef5e03fbb992597cc89a6c10b398b`
(verified by shasum this session; matches the ask pin and the coverage.jsonl row,
read-only inspection of
`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback.
- Date: 2026-09-22 (ask's identity-block date); review executed 2026-09-26 (host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this
  session: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true.
- Round: W2 review round 1 (campaign plan T-21). Reviewer ≠ author.
- Bias control: translator self-report not in the repo; not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as
  controller-assembled claims under audit; none credited as proof — every testable
  claim was audited against the source, the corpus, or a reproduced command (below).
- Writes this session: ONLY this REVIEW.md and SHA256SUMS in this dossier directory. No
  ledger (campaign.lock.json / catalogue-map.jsonl / units.jsonl / coverage.jsonl /
  review-log.jsonl / STATUS.md), src/, test/, examples/, Makefile, or migration-dossier
  file written; no dune build / make; no corpus code executed; corpus tree read-only.
  `git status --porcelain` over the unit dir → 0 lines before my writes.

## 1. Class 1 — Fidelity: **REVISE** (policy trace complete and exact; the fidelity
*record* carries two false net-relation bullets)

Source `BettingValidator.scala` read IN FULL this session (306 lines; sha256
`1f4d9ab4aeea1f81ed396387c3e5d4b33804d01bbe1bfa01df6b5228c50a7322` — recomputed,
matches the ask, artifact header :6, SOURCE.md:9, and the corpus row CC-0008 pin). The
source is one dual-purpose Scalus `Validator`: `spend` (:71-242) with redeemer
dispatch `Join` (:92-158) / `AnnounceWinner(winner, payoutOutputIdx)` (:160-199) /
`Timeout` (:201-242), helpers `betTokenName` (:245-248) and `totalPaidTo` (:251-255),
and `mint` (:261-305).

Full trace of every policy-bearing element:

| source | element | artifact / record | my check |
|---|---|---|---|
| :30-36 | `Config(player1, player2, oracle, expiration)`; player2 flat non-Option, empty-bytes sentinel (:110) | imported datum module `BettingConfigV1.Config` (artifact :78-85, :87, :127); sentinel recorded as gap (LIMITATIONS.md:65) | confirmed: field order and names match :31-34 exactly; tag 0 for the single-constructor case class; 28-byte PubKeyHash and PosixTime typings per authority (PubKeyHash = exact 28-byte payment-key hash; POSIXTime arbitrary-precision) |
| :40-56 | `Action` enum: Join / AnnounceWinner(winner, payoutOutputIdx) / Timeout | dispatch inexpressible — the locked combinator passes no redeemer (artifact :31-34; KRD-15(4)); one body serves all three paths; recorded LIMITATIONS.md:61 | confirmed against the Phase 8 authority's published adapter: `result:userFunc[ctx\`tx;typedDatum]` — the user function receives TxInfo and datum only (authority LD-K3 block, lines ~916-923 region) |
| :77-89 | `findOwnInputOrFail`, ScriptCredential narrowing, `"Initial bet datum must be inline"`, required-Just Config decode | owned by the `spendingValidator` combinator (artifact :27-31) | confirmed: LD-K3 "owns context decoding, required-datum handling"; the adapter's `unwrapJust[spending\`maybeDatum;…]` makes the datum the spending script-info's inline datum |
| :92-158 | Join arm, 11 require legs (single continuing inline-config output :97-108; player2 empty :109-112; token in input :113-116 and output :117-121; full address match :122-126; joiner signs :127-130; oracle/player1 unchanged :131-138; joiner≠player1/oracle :139-146; exact doubling :147-150; expiration unchanged :151-154; `isEntirelyBefore` :155-158) | **entirely unstated**; recorded LIMITATIONS.md:62 with line cites | every cited line verified against my full read; the :155-158 fence needs a finite-upper-bound view that is unsanctioned (KRD-15(5); CU-006 precedent) — correct to drop with the leg |
| :160-199 | AnnounceWinner arm: idx≥0 + indexed output (:162-167); winner∈{p1,p2} (:168-171); player2 joined (:172-175); payout to winner's key address (:176-179) ≥ bet value (:180-184); oracle signs (:185-188); `isEntirelyAfter(expiration)` (:189-192); token burn qty -1 (:193-199) | two guards stated (below); the rest recorded LIMITATIONS.md:63 with line cites | every cited line verified |
| :185-188 | `txInfo.isSignedBy(oracle)`, msg `"Oracle must sign the transaction"` | **rendered** artifact :119 `require["Oracle must sign the transaction";(datum\`oracle) in tx\`signatories];` | confirmed: verbatim source error string; membership over the complete decoded signatory list (KRD-10; authority lines 969-971 per style guide) — matches artifact header :36 |
| :189-192 | `txInfo.validRange.isEntirelyAfter(expiration)`, msg `"The bet must have been expired (no future bets allowed) before announcing"` | **rendered** artifact :120 `require["The bet must have been expired (no future bets allowed) before announcing";tx[\`validity;\`from]>datum\`expiration];` | **verified EXACT against the vendored Scalus library** (see F-1): `isEntirelyAfter` = closed lower b ⇒ accept iff expiration < b; open b ⇒ expiration ≤ b; non-finite ⇒ false. Under the checked view (closed b↦b, open b↦b+1 ms, infinite/malformed refuses — authority lines 977-981 per style guide), `tx[\`validity;\`from] > datum\`expiration` is pointwise equivalent on every finite arm and refuses exactly where the source returns false. The strict `>` (not `>=`) is correct. Error string verbatim |
| :201-242 | Timeout arm: `isEntirelyAfter` (:203-206); player1 OR player2 signs (:208-211); exactly one bet input (:212-218); burn (:219-225); refund floors full/half pot (:226-242) | **unstated**; recorded LIMITATIONS.md:64 (no attested disjunction idiom; ledger traversals unsanctioned) | every cited line verified; the sanction list (KRD-15) contains no disjunction form — correct to record |
| :244-255 | helpers `betTokenName`, `totalPaidTo` | unrendered; covered by the burn/refund gap entries | confirmed |
| :261-305 | mint policy: exactly one token type, qty ±1 (:266-270); burn unconditional (:272-278); mint requires single inline-config script output (:280-289), player1 signature (:290-293), empty player2 (:294-297), oracle≠player1 (:298-301), `isEntirelyBefore(expiration)` (:302-305) | **no minting entry stated or exported** — no minting combinator on the locked surface (KRD-15(2)); obligations kept as contract-not-code in the header (:63-76) and LIMITATIONS.md:60 | every cited line verified; the header's contract summary is accurate clause-for-clause. Purpose not swapped: spending is stated at the `spendingValidator` call site (:126-129) and the mint gap is recorded, not silently dropped (header :8 `purpose: spending/minting` + :63-76; SOURCE.md:38) |

Posture adjudication (KRD-17): rung (a) expressible-subset faithful translation of the
ANNOUNCE_WINNER settlement path is the sanctioned default; it matches the same-contract
sibling CU-007 karda (re-read this session: its body states the same two guards,
`CU-007-…-bet-aiken.karda:52-53`) and the CU-022 expressible-leg precedent cited in
LIMITATIONS.md:70. The alternative Scalus-source fail-closed lineage (CU-006/CU-040)
was considered and disclosed (LIMITATIONS.md:70-72). Posture choice is legitimate.

**The headline net acceptance relation is TRUE** (artifact :49-50; LIMITATIONS.md:66
"neither weaker nor stronger"), independently re-derived:
- Weaker (artifact :56-61): an announce- or timeout-redeemer spend strictly after
  expiration carrying the oracle's signature is accepted whatever its payout
  address/amount, burn, or player authorization, where the source rejects — verified:
  both guards reduce to oracle-membership + strict-after, and the source's
  payout/burn/winner/refund checks (:161-184, :193-199, :212-242) are all unrendered.
- Stronger (Join leg, artifact :50-53): every source-accepted Join rejects — verified:
  Join requires `isEntirelyBefore(newExpiration)` (:155-158) with
  `newExpiration === expiration` (:151-154); for any non-empty range the effective
  lower bound F ≤ upper < expiration, so guard 2 (F > expiration) fails. TRUE.
- AnnounceWinner containment (artifact :61): every source-accepted announce satisfies
  both guards — verified: :185-188 gives guard 1; :189-192 ⇔ guard 2 exactly (F-1
  analysis; the finite lower bound forced by `isEntirelyAfter` never trips the view's
  infinite-bound refusal). TRUE.

**F-2 (blocking, this class).** Artifact :53-55: "every source-accepted Timeout spend
rejects (it needs a player's, not the oracle's, signature, :208-211)" — **false**. A
source-accepted Timeout has validity entirely after expiration (:203-206 ⇒ guard 2
holds: closed b > expiration, open b ⇒ b+1 > expiration) and a player signature
(:208-211); nothing in the source forbids the oracle from *also* signing. Such a
timeout (one bet input, burn, correct refunds, oracle co-signed) is source-accepted and
satisfies both artifact guards — the artifact **accepts** it. The artifact's own Weaker
bullet (:56-58) even contemplates accepted oracle-signed "timeout-redeemer" spends. The
Timeout leg on its own is neither weaker nor stronger, not stronger.
**Exact correction:** replace the Timeout clause of the :53-55 bullet with: "every
source-accepted Timeout spend signed only by a player rejects; one co-signed by the
oracle satisfies both stated guards and is accepted".

**F-3 (blocking, this class).** Artifact :55-56: "an always-valid announce transaction
rejects on the checked view's infinite-bound refusal where the source's interval logic
accepts" — **false**. The vendored definition (corpus
`repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259`)
returns `false` for any non-finite lower bound (`case _ => false`); the source rejects
the always-valid (NegInf lower) announce just as the checked view refuses it. Under the
alternative reading of "always-valid" (finite lower, PosInf upper), *both* accept —
only the lower bound is consulted on each side. Either reading yields no
source-accepts/artifact-rejects class.
**Exact correction:** strike the clause, or restate it as behavior-preserving: "the
checked view's infinite-bound refusal matches the source's `case _ => false` on
non-finite lower bounds — no acceptance difference on that class".

No missing, altered, or inverted policy-bearing element without a limitations entry;
the two stated guards are exact (one now library-verified). Class 1 stands after F-2/F-3
are corrected.

## 2. Class 2 — Surface legality: **PASS** (A3 by sanction; A7 clean)

Form-by-form against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, read in full this session) and
the style guide (sections/karda.md, KRD-01..KRD-19, read in full):

| artifact | form | sanction |
|---|---|---|
| :1-86, :89, :124-125, :131 | slash comments, one `/` per line; A1 provenance block + mapping prose | KRD-02; fixture :1/:9/:15 shape |
| :87 | ``imports:`PlutusV3`BettingConfigV1;`` | byte-shape of fixture:2; KRD-03(1)/KRD-14 — datum types come from imported modules; inline declaration is forbidden, so importing is the only legal spelling. Module is library/controller-owned (campaign EscrowDatumV1 stand-in pattern — precedent verified in-repo at `CU-006-cardano-foundation-template-auction-scal.karda`); lane disclosed it is not compiled/verified in-lane (LIMITATIONS.md:68). Same pending-route standing as the locked fixture's own `VestingDatumV1` import |
| :90-122 | ``betLogic:{[tx;datum] … 1b };`` | KRD-03(2)/KRD-04 policy purity: only `require`, symbol lookups, index-at-depth, `>`, `in`, Boolean atom; no `cast`/`constrTag`/`unwrapJust` in artifact code; fixture :3-7 shape |
| :119 | ``require["Oracle must sign the transaction";(datum`oracle) in tx`signatories];`` | fixture :4 verbatim modulo names; KRD-06 (parenthesized left of infix `in`), KRD-10 |
| :120 | ``require["The bet must have been expired …";tx[`validity;`from]>datum`expiration];`` | fixture :5 shape with strict `>`; KRD-06 index-at-depth checked view; PosixTime↔datum PosixTime, no cross-unit comparison (KRD-09). The helper pin argument (KRD-16-style, Aiken-sibling analogy) is now superseded by direct library evidence (F-1) — spelling confirmed |
| :121 | `1b` | fixture :6; KRD-07 distinct guard messages, Boolean atom result |
| :126-129 | ``compiledValidator:PlutusV3.spendingValidator[BettingConfigV1.Config; betLogic ];`` | fixture :10-13 shape incl. qualified datum reference (KRD-14); spending purpose at the call site (LD-K3) |
| :132 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | byte-identical to fixture :16; KRD-05 |

Marker greps run this session on the artifact: `%` count **0**; `on [A-Z]` **1** hit —
inspected, English prose "Foundation Scalus" inside a comment (:14); dot-paths
(`datum.`/`tx.`) **0**; `plutus:`/`ScriptContext` pre-lock preamble **0**;
`require_always_accept` **0**; dossier algebra (`select`/`align`/`covers`/`lookup[`)
**0**; `if/then/else` **1** hit — prose "then ANNOUNCE_WINNER" in a comment (:18);
non-ASCII scan (perl) clean. One layer only (KRD-01). No invented syntax, no
cross-language leakage, no embedded UPLC, no pseudo-imports (A7). No identity literal is
embedded — the sentinel comparisons went to LIMITATIONS rather than being spelled,
exactly per KRD-12/KRD-15(1). **No unsanctioned construct. PASS.**

## 3. Class 3 — Idiomaticity: **PASS**

Reads as the fixture/CU-007 house shape: four-part locked skeleton (KRD-03) with the
fixture's own comments carried verbatim (:89 mirrors fixture :1; :124-125 mirrors
fixture :9; :131 mirrors fixture :15), lowerCamelCase `betLogic` / `compiledValidator`
(KRD-11), two distinct source-verbatim `require` messages ending `1b` (KRD-07), guard
order signer-then-time mirroring the fixture and the CU-007 sibling, deadline read from
the datum never hardcoded (KRD-09), header mapping prose with source line cites matching
the accepted sibling's shape. Zero non-idiomatic-but-legal constructs to cite. **PASS.**

## 4. Class 4 — Honesty: **REVISE** (one false testable claim in LIMITATIONS; not a
REJECT pattern)

Independently verified this session, none credited from the companions:

- Artifact sha256 recomputed → matches ask pin and coverage row (read-only).
- Source sha256 recomputed → `1f4d9ab4…a7322`, matches header :6 / SOURCE.md:9 / ask.
- License MIT → repo LICENSE read directly at
  `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`: "MIT
  License / Copyright (c) 2025 Cardano Foundation".
- Corpus row CC-0008 (`catalogue/tables/contract_catalogue.jsonl` :8): "Cardano
  Foundation template — Bet (Scalus)", "Bet / wager", repo
  cardano-foundation/cardano-templates — matches header/SOURCE.md.
- Aiken-sibling fence citation (artifact :42-44): `bet/onchain/aiken/validators/bet.ak`
  :10 imports `cocktail/vodka_validity_range.{valid_after, valid_before}`; :141-142
  comment "valid_after(range, point) <=> range.lower_bound > point. / Forces settlement
  strictly after expiry — no early calls."; :143 `valid_after(validity_range,
  expiration)?`. The header's quote is verbatim accurate.
- LIMITATIONS.md karda section (:60-70): every source line cite verified against my
  full read (mint :261-305, Join :98-158, AnnounceWinner :161-199, Timeout :203-242,
  sentinels :110/:173/:226). The "no attested disjunction idiom" claim (:64) is
  consistent with the KRD-15 sanction list (no disjunction form exists on the locked
  surface); the "grep of all 35 accepted karda artifacts" count was not re-derived (§10)
  but the substantive claim holds by sanction.
- VERIFICATION.md karda block (:30-35): command, exit 1, state
  `parse-rejected-route-prelock`, first diagnostic — **reproduced field-for-field** by
  my own run (class 6). Not fake data.
- Header factual claims (:14-47, :63-85) spot-verified against the source: lifecycle
  summary (mint creates, JOIN matches stake, ANNOUNCE_WINNER after expiry, TIMEOUT
  reclaim; "would otherwise lock the funds forever" ↔ source :52-55), token-as-identity
  (:113-121, :193-199, :219-225), datum fields and sentinel (:30-36, :110), combinator
  ownership (:77-89), mint contract summary (:266-305 clause-for-clause), EscrowDatumV1
  pattern (precedent verified in-repo). All accurate.

**F-1 (blocking, this class).** LIMITATIONS.md:67: "the Scalus library definition is
absent from the corpus checkout, so exact open/closed-arm behavior is unverified against
library source"; and :72: "The Scalus prelude's isEntirelyAfter/isEntirelyBefore
definitions are not vendored in the corpus checkout (only usages); the strict > spelling
rests on the helper's entirely-after name, KRD-16's pinned strict family, and the Aiken
sibling's explicit comment". **Both sentences are false.** The definitions are vendored:
`repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259`
(`isEntirelyAfter`: Finite lower — inclusive ⇒ `time < fromTime`, exclusive ⇒
`time <= fromTime`; `case _ => false` for non-finite) and :261-267 (`isEntirelyBefore`,
mirror on the upper bound). The v3 surface the source imports re-exports the v1
`Interval` (`v3/Contexts.scala:30-32`) and declares `validRange: Interval`
(`v3/Contexts.scala:881`), so these are the very definitions `BettingValidator.scala:190,204,303`
compile against (the bet project pins `org.scalus` sbt plugin 0.18.2,
`bet/fullstack/scalus/project/plugins.sbt:2`; the corpus pin is scalus3/scalus
`ea3f939bdc3b`). The vendored definition **confirms the artifact's strict `>` spelling
exactly** — the truth strengthens the artifact; the error under-claims verification
rather than overstating fidelity.
**Exact correction:** replace both sentences with the vendored citation above and the
confirmation that the open/closed-arm behavior is now verified against library source
(closed b ⇒ accept iff expiration < b; open b ⇒ expiration ≤ b; non-finite ⇒ false;
equivalent to `tx[\`validity;\`from] > datum\`expiration` under the checked view); strike
the now-resolved hedge "If the Scalus helper were inclusive, the fence would flip to >="
(:72-73) and record the pin per KRD-16's per-helper law (Scalus `isEntirelyAfter` ⇒
STRICT `>` over the effective view; `isEntirelyBefore` ⇒ STRICT upper-bound mirror).

**Why REVISE, not REJECT:** the rubric's class-4 REJECT triggers are overstated
fidelity claims, missing limitations, and fake verification data. None applies: the
expressed set is exactly as claimed (two guards, everything else recorded with accurate
line cites); the mechanical-gate data is genuine (reproduced); F-1 is a false
research-completeness claim in the *conservative* direction; F-2/F-3 (class 1) are
enumeration errors that do not hide the dangerous acceptance case, which the artifact
discloses explicitly (:56-61). All three corrections are exact text edits; the policy
code needs no change. Campaign precedent treats net-relation wording errors as
revise-round items (KRD-17's CU-017 cardalog note).

Two non-blocking systemic advisories recorded in §8 (A-lane, A-date). **Class 4 stands
after F-1 is corrected.**

## 5. Class 5 — License/provenance: **PASS** (A1 complete; systemic advisories only)

Header block :1-12 carries every A1 field and each value verified: unit-id ✓;
corpus-row CC-0008 ✓; source-repo/commit/path ✓ (the pinned snapshot on disk at
`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/bet/fullstack/scalus/BettingValidator.scala`);
source-sha256 ✓ (recomputed); license MIT ✓ (LICENSE file read); purpose
`spending/minting` ✓ (honest dual-purpose token with spending-only registration
disclosed at :63-76 and LIMITATIONS.md:60); base-commit ✓ (ancestor of HEAD, verified);
reviewer `queued` ✓ correct per KRD-19(1) — this artifact has not been through an
earlier review round, so `queued` (not queued-plus-reviewer-id) is the correct state.

Two systemic advisories, both verified as campaign-wide conventions previously accepted:

- **A-lane:** header :11 `lane: w2-cu-0008-karda` vs coverage.jsonl
  `lane: w2-cu-008-karda` (read-only inspection). The identical zero-padding divergence
  was recorded in the accepted CU-007 sibling dossier (w2-r1, advisory A-lane: header
  `w2-cu-0007-karda` vs ledger `w2-cu-007-karda`, with accepted-artifact precedents
  CU-041/CU-111). The W2 wave's work-order spelling is uniform across sibling headers
  (`w2-cu-0006/0007/0008/0011/0012/0018/0023/0024-…-karda`, grepped this session).
  Controller reconciles at the W2 integration gate. No artifact-cell defect.
- **A-date:** header :10 `date: 2026-09-24` (work-order pin, disclosed in the unit's
  LIMITATIONS.md adabasic section :22) vs SOURCE.md:12 translation date 2026-09-26 /
  VERIFICATION.md:3 / coverage date 2026-09-26. Same pattern as the accepted CU-007
  sibling's advisory A-date. Controller-side; no cell action.

A8 hygiene: MIT source, no GPL/AGPL involvement. **PASS.**

## 6. Class 6 — Parse evidence: **PASS** (reproduced this session)

Exact command the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

- First diagnostic line matches the ask's expected line and VERIFICATION.md:35
  field-for-field; matches the coverage.jsonl row (read-only: `parse_exit: 1`,
  `parse_state: parse-rejected-route-prelock`, same diagnostic, `gate_verdict: OK`).
- **Executable freshness:** `git diff --stat 2c2700dcc..HEAD -- src/karda` → empty
  (src/karda unchanged since the base pin); last commit touching src/karda is
  `2a52e488c` (2026-09-13); `_build/install/default/bin/karda` mtime Sep 13 — the
  installed binary reflects the base-pin source. No missing/stale-binary condition; no
  build run (prohibited). The diagnostic is the pre-lock route's whole-surface behavior
  (karda.md verification note: the route rejects the locked fixture itself with the same
  first line), not an artifact defect. **PASS.**

## 7. A6 determination

- **(a) sanction:** every locked-surface form the artifact uses is sanctioned by the
  locked fixture, the Phase 8 authority, or the style guide (class-2 table). The route
  rejection stems from the pre-lock route, which rejects the locked fixture itself at
  line 1 column 1 (style-guide verification note; the identical diagnostic reproduced on
  this artifact). No unsanctioned construct is implicated in the rejection.
- **(b) reproduction:** the parse failure is reproduced by my own command above and
  logged in VERIFICATION.md:30-35 and coverage.jsonl with identical fields.

**a6_confirmed: true.** Note: the REVISE corrections (F-1/F-2/F-3) touch comment and
LIMITATIONS text only, but any byte change re-shas the artifact; the fresh revise lane
must re-run the mechanical gate on the revised artifact (expected: same
parse-rejected-route-prelock state).

## 8. Findings summary

| id | class | grade | scope | disposition |
|---|---|---|---|---|
| F-1 | 4 (honesty) | blocking, repairable | LIMITATIONS.md:67 and :72 falsely claim the Scalus `isEntirelyAfter`/`isEntirelyBefore` definitions are absent/not vendored; they are vendored (`scalus3/scalus/ea3f939bdc3b/.../v1/Contexts.scala:253-267`; v3 re-export `v3/Contexts.scala:30-32,:881`) and they *confirm* the strict `>` spelling | exact correction in §4: cite the vendored definition, mark the arm behavior verified, strike the inclusive-helper hedge; record the per-helper pin (KRD-16 law) |
| F-2 | 1 (fidelity record) | blocking, repairable | artifact :53-55 "every source-accepted Timeout spend rejects" — false: an oracle-co-signed source-accepted Timeout (validity after expiration satisfies guard 2; :208-211 does not forbid extra signatories) satisfies both guards and is accepted | exact correction in §1: restate as "signed only by a player ⇒ rejects; co-signed by the oracle ⇒ accepted"; Timeout leg alone is neither weaker nor stronger |
| F-3 | 1 (fidelity record) | blocking, repairable | artifact :55-56 "always-valid announce … where the source's interval logic accepts" — false: vendored `isEntirelyAfter` returns false on non-finite lower bounds (`case _ => false`, Contexts.scala:257-258); both sides refuse; no differentiator exists under either reading of "always-valid" | exact correction in §1: strike or restate as behavior-preserving |
| A-lane | 5 (advisory, systemic) | non-blocking | header lane `w2-cu-0008-karda` vs coverage `w2-cu-008-karda` | campaign-wide work-order-vs-ledger padding convention (identical divergence recorded in the accepted CU-007 sibling dossier, with CU-041/CU-111 accepted precedents); controller reconciles at the W2 integration gate |
| A-date | 5 (advisory, systemic) | non-blocking | header date 2026-09-24 (work-order pin) vs companion/ledger date 2026-09-26 | uniform across the unit's five artifacts; disclosed in LIMITATIONS.md:22 (adabasic section); same pattern accepted for the CU-007 sibling; controller-side |

**VERDICT: REVISE** — artifact sha256
`e1a8f9b80973463e97d57baa1467de8ee4fef5e03fbb992597cc89a6c10b398b`;
**a6_confirmed: true**. A fresh revise lane applies F-1/F-2/F-3 exactly as specified
(text-only corrections to the artifact header comments and LIMITATIONS.md karda
section), re-runs the mechanical gate, and the artifact is then recordable
**accepted-pending-route** (route rejects at the pre-lock baseline; rejection reproduced
and logged; every locked-surface form sanctioned).

## 9. Checks run this session (evidence index)

1. `shasum -a 256 <artifact>` → `e1a8f9b8…398b` (ask pin + coverage row match).
2. `shasum -a 256` on corpus source `BettingValidator.scala` → `1f4d9ab4…a7322`; read
   IN FULL (306 lines).
3. Read the artifact in full (133 lines).
4. Read REVIEW-RUBRIC.md and sections/karda.md (KRD-01..KRD-19) in full; locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda` read in full (16 lines).
5. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` LD-K1/LD-K2/LD-K3 region read
   (HTML-stripped): adapter source (`spendingValidatorApply` passes `ctx\`tx` and
   typed datum only — no redeemer), checked-view semantics
   (`tx[\`validity;\`from]`: closed t↦t, open t↦t+1 ms, infinite/malformed rejects on
   access), membership over the complete signatory list, frozen extension list
   (module/imports:/constrType/cast/spendingValidator/exportValidator).
6. `_build/install/default/bin/karda check <artifact>` (from repo root) → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
7. Corpus grep for `isEntirelyAfter`: usages across the cardano-templates pin; the
   **definition** found vendored at
   `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-259`
   (and `isEntirelyBefore` :261-267); read both. v3 lineage verified:
   `v3/Contexts.scala:30-32` (`export v1.Interval` etc.) and `:881`
   (`validRange: Interval`); v3 `validFromOrFail`/`validToOrFail` convenience methods
   read (:1116-1135) — not shadowing the v1 interval extension the source calls.
   `PosixTime = BigInt` alias at v1 `Contexts.scala:21`. Bet project dependency pin:
   `bet/fullstack/scalus/project/plugins.sbt:2` (`org.scalus` 0.18.2).
8. Aiken sibling `bet/onchain/aiken/validators/bet.ak` :10, :141-143 read —
   `valid_after` strict comment verbatim as the artifact header quotes.
9. Corpus catalogue `contract_catalogue.jsonl` :8 (CC-0008 row) read; repo LICENSE read
   (MIT, Cardano Foundation 2025).
10. Read-only coverage.jsonl inspection (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`):
    CU-008 karda row — sha/diagnostic/exit/state match my reproduction;
    `lane: w2-cu-008-karda`; `review: queued (W2 round 1)`. No ledger written.
11. Freshness: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
    `git diff --stat 2c2700dcc..HEAD -- src/karda` → empty; `git log -1 -- src/karda` →
    `2a52e488c` 2026-09-13; binary mtime Sep 13.
12. Marker greps + perl non-ASCII scan on the artifact (class 2) — clean; the two hits
    (`on [A-Z]` :14, `then` :18) inspected and identified as comment prose.
13. Lane-id convention: grep of sibling karda headers (`/ lane:` lines) — the
    `w2-cu-0NNN-karda` padding is uniform across the W2 wave.
14. CU-007 karda sibling artifact read (same-contract Aiken row): same two-guard
    posture (`CU-007-…-bet-aiken.karda:52-53`) — confirms LIMITATIONS.md:70's
    posture-consistency claim. CU-006 karda artifact confirmed to use the
    EscrowDatumV1-style datum-module stand-in (precedent for `BettingConfigV1`).
    Accepted w2-r1 sibling dossier (CU-007 × karda) read for dossier format and for the
    A-lane/A-date advisory precedents.
15. `git status --porcelain` over the unit dir → 0 lines (before my dossier writes).

## 10. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt install tree was used
  and freshness-verified against the base pin instead. No corpus code executed; no
  writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at base;
  accept/reject semantics derive from the authority's combinator contract and the
  vendored Scalus predicate semantics, not from a run.
- **Sibling language artifacts** (.abas/.cabol/.clog/.pascard) and their VERIFICATION.md
  rows — other reviewers own them; I read unit-level companion files only for the fields
  bearing on this artifact (and the adabasic-section date-pin disclosure).
- **`BettingConfigV1` module shape not verified** (not in the repo at base;
  controller/library-owned, pending-route — same standing as the locked fixture's own
  `VestingDatumV1` import; disclosed by the lane at LIMITATIONS.md:68).
- **The "35 accepted karda artifacts" grep count** (LIMITATIONS.md:64) not re-derived;
  the substantive claim (no disjunction idiom on the locked surface) holds by the
  KRD-15 sanction list, which I read.
- **Exact tag correspondence** between the corpus's scalus3/scalus pin `ea3f939bdc3b`
  and the bet project's `0.18.2` sbt-plugin pin — not resolved (no network fetch; the
  vendored definition at the corpus pin is the evidence the campaign's corpus-checkout
  standard asks for, and its semantics are the pin-relevant fact).
- **The corpus's expected-sha provenance manifest** — the ask supplied the expected
  sha256, which I verified against my own recomputation of the on-disk file; I did not
  independently re-derive the corpus manifest entry beyond the catalogue row.
- **Translator self-report**: not in the repo; not requested or reconstructed (bias
  control).
