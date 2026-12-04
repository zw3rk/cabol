# VERDICT: REVISE — CU-154-plutus-apps-use-case-vesting × adabasic (W1 review round 1 of max 2)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per the dispatch; session executed 2026-09-23 host time)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified an
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true, my run); HEAD is
  `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120
  artifacts across 24 units…"), branch `integration/corpus-idiomatic-translation-20260917`
  (my `git rev-parse HEAD`)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas`
  sha256 `ea4ba57ea7e0b06771bfc8acde6c28fb51cf7c0b5c646d31f4b5acd375fe391b` — **verified by my own
  `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row (line 131)**
- a6_confirmed: **true** — every locked-surface form the artifact uses is fixture/Phase-8/style-guide
  sanctioned (§2 inventory), and the route parse failure is reproduced by me byte-identically and is
  logged in VERIFICATION.md (§7). **Carry-over caveat:** unlike header-token-only corrections, the
  corrections below change the policy body (C-1) and the contract name (C-6), so this A6
  confirmation covers the reviewed bytes only; the revised artifact needs its own gate run and
  round-2 review.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w1-r1/CU-154-plutus-apps-use-case-vesting-adabasic/`, created with `mkdir -p`; it did not
  exist before this session). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`,
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`,
  `examples/` file, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, or locked-surface-migration
  file was created, modified, or staged (ledgers and examples read only); the artifact was not
  modified; no corpus code executed (corpus files read and hashed only); git used read-only
  (`log`, `rev-parse`, `merge-base`, `status`); no `dune build`/`make` run (the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only).
- bias control honored: the translator's self-report was not requested or reconstructed; the unit's
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims and audited
  against reality, credited nowhere as proof.

## 0. Verdict in one paragraph

The artifact is a **bare fail-closed `REJECT`** (.abas:64) justified by the claim that the source's
value-retention leg is inexpressible **and** that datum relocation of the validator parameters is
pointless because "no statement could read the relocated fields" (.abas:50-51). The first half is
true — `valueLockedBy`/`ownHash`, multi-asset `Value` arithmetic and `Value.geq` have no
locked-surface spelling (ABA-08, ABA-13, ABA-20). The second half is **false on the pinned
authorities and accepted precedent**: the locked fixture itself reads a relocated-style datum
deadline and signer (`REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers`, `REQUIRE Ctx.ValidityStart >=
ClaimDatum.Deadline`, fixture:10-11), accepted CU-148 relocated a same-repo validator-parameter key
hash into the datum ("Zero scored findings", review-log pilot-r1), and accepted CU-112/CU-041 read
relocated datum fields in signer and time comparisons. Because the retention leg is **vacuous**
whenever the validity range starts at or after both tranche dates (my derivation from the pinned
Plutus sources, §3.4), the expressible subset *owner-signature ∧ F ≥ tranche1Date ∧ F ≥ tranche2Date*
is a **source-sound, strictly-stronger** translation — ABA-22 rung (a)/(b) analysis mandates it over
reject-all (rung (b) requires that "accepting would authorize unverified state transitions"; the
gated subset authorizes none). Two sibling languages in this very unit spelled that subset (cabol
per its LIMITATIONS:24; karda .karda:109-110, my grep). The verdict is REVISE with the exact re-spell
(C-1), corrected limitations record (C-2/C-3), and the two campaign-wide W1 header-token defects the
peer reviews of CU-042/CU-117 also found: false `date: 2026-09-22` (C-4) and CC-row-based `lane:`
mismatching coverage.jsonl (C-5), plus the ABA-17 contract-name shape (C-6, the CU-112 pilot-r1 F-1
enforcement). Mechanical evidence is genuine (parse gate reproduced byte-identically; provenance
hashes all verify), so the false premises are corrected, not REJECT-graded — rationale in §4.3.

## 1. Identity and provenance verification (all my runs this session)

| Check | Command / source | Result |
|---|---|---|
| Artifact sha256 | `shasum -a 256 examples/corpus-idiomatic/…/CU-154-….abas` | `ea4ba57e…e391b` = dispatch value = coverage.jsonl:131 `artifact_sha256` ✓ |
| Corpus source sha256 | `shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs` | `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` = header (.abas:6) = SOURCE.md:9 = dispatch value ✓ |
| Locked fixture sha256 | `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = sections/adabasic.md:9 ✓ |
| Base commit | `git merge-base --is-ancestor 2c2700dcc… HEAD; git rev-parse HEAD` | true; HEAD `6697c680e…` ✓ |
| License file | `head -3` + `shasum -a 256` of `…/plutus-apps/dbafa0ffdc1b/LICENSE` | "Apache License Version 2.0"; sha `69ce9460…` (in SHA256SUMS) ✓ matches row license Apache-2.0 (units.jsonl CC-0154, my read) |
| Ledger row | coverage.jsonl line 131 (read-only) | unit/language/artifact/sha/pin/date 2026-09-23/lane `w1-cu-154-adabasic`/parse_exit 1/state `parse-rejected-route-prelock`/diagnostic identical to my reproduction/review `queued (W1 round 1)` |
| Row metadata | units.jsonl + catalogue-map.jsonl CC-0154 (read-only) | category "Vesting / timelock", license Apache-2.0, on_chain true, disposition selected; notes state the row's "semantics already modeled by the locked-surface family_vesting_claim.* anchors" |
| Authoring timeline | `git log -1 --format="%ci" d22c4a3d6 / 6697c680e`; `ls -la` mtimes | W1 selection committed 2026-09-23 09:36:35 +0900; artifact mtime Sep 23 11:56; companions mtime Sep 23 13:02; authoring commit 2026-09-23 13:03:14 +0900 |

## 2. Class 2 — surface legality: PASS (form inventory)

Every form in the artifact, checked against the locked fixture (verbatim in sections/adabasic.md:37-53),
the Phase 8 authority (PHASE8-DESIGN-ACTIONS.html, LD-A3/LD-A4; I extracted the LD-A3 fixture text:
"TARGET PlutusV3 selects the versioned ledger ABI… USES VestingDatumV1 resolves that module…"), and
the style-guide rule ids:

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-12, :14-21, :29-63 | apostrophe comment lines | fixture:9; ABA-02/ABA-18; LD-A3 ("comments start with apostrophe or REM") |
| :23 / :66 | `CONTRACT <Name>` … `END CONTRACT` | fixture:1,15; ABA-01 |
| :24 | `TARGET PlutusV3` (undotted) | fixture:2; ABA-03 DO (pre-lock dotted spelling is the DON'T; the route's rejection of the undotted form is exactly the A5/A6 situation) |
| :26 / :65 | `VALIDATOR Retrieve` … `END VALIDATOR` | fixture:5,14; ABA-04 |
| :27 | `SPENDING CONTEXT Ctx` (indented purpose line) | fixture:6; ABA-04; LD-A3 (only SPENDING sanctioned) |
| :64 | `REJECT "vested value retention cannot be verified on this surface"` | ABA-06 (quoted message; LD-A4 supplemental `REJECT "refund is unavailable"`); ABA-22(b) form |
| — | body without `USES`/`DIM` (no datum decode) | ABA-01 skeleton has `USES`* optional; accepted bare-REJECT shell precedent CU-032.adas:14-46 (pilot-r1 ACCEPT, review-log) |

No pre-lock forms (no dotted TARGET, no `WITH` blocks, no `TRANSACTION_*` builtins, no in-file
`TYPE … AS RECORD`, no snake_case fields — contrast FC01 pre-lock `claim.abas:2-16`, my read), no
sibling-language syntax, no invented constructs, no embedded UPLC (A7). Purpose never swapped:
source is a spending validator (Vesting.hs:130-153, `V2.TypedValidator`, `mkTypedValidatorParam`);
artifact is `SPENDING CONTEXT` (A9 ✓). The V2→V3 target normalization is the campaign-wide locked
spelling (fixture:2, ABA-03) and SOURCE.md:26 records the source as a "Plutus V2 spending
validator" — honest, not a purpose swap.

## 3. Class 1 — fidelity: FAIL (F-1, blocking, repairable)

### 3.1 Source policy trace (Vesting.hs, sha-verified, read in full)

- On-chain policy `validate` (:130-147), parameters `VestingParams{vestingTranche1, vestingTranche2,
  vestingOwner}` lifted into the script (:84-99, `PlutusTx.makeLift`), datum `()` and redeemer `()`
  (:79-81):
  - **Leg (1) value retention** (:134-140): `remainingActual = V2.valueLockedBy txInfo (V2.ownHash
    ctx)` (:134) must satisfy `remainingActual Value.geq remainingExpected` (:140), where
    `remainingExpected = remainingFrom t1 range + remainingFrom t2 range` (:136-138),
    `remainingFrom t range = vestingTrancheAmount - availableFrom t range` (:124-128), and
    `availableFrom (VestingTranche d v) range = if Interval.from d `Interval.contains` range then v
    else zero` (:107-116) — the source's own comment: "meaning in particular that the start time of
    the argument range is after the tranche vesting date" (:113-115).
  - **Leg (2) owner signature** (:141-147): `V2.txSignedBy txInfo (unPaymentPubKeyHash
    vestingOwner)`, with the policy comment "vestingOwner can do with the funds what they want…
    the recipient of the funds can pay them to whatever address they please" (:141-147).
- Off-chain half (:73-75 endpoints, :173-234 `vestingContract`/`vestFundsC`/`retrieveFundsC`,
  `Liveness Alive/Dead` :196, `InsufficientFundsError` :162-171/:216-218, `payIntoContract` :183-184,
  `availableAt` :118-122, `contractAddress` :159-160): client code, correctly out of scope.

The artifact's description of this policy (.abas:14-21, :29-43) is **accurate in every particular I
checked** (valueLockedBy/ownHash, remainingFrom/availableFrom, the from-contains reading, Value.geq,
txSignedBy over signatories, unit datum/redeemer, off-chain endpoints). Traceability of the
*description* is not the issue; the issue is what was spelled.

### 3.2 What the artifact spells

Nothing but `REJECT "…"` (.abas:64). Net relation stated ("strictly stronger than the source; it
accepts nothing", .abas:59-63; LIMITATIONS:9) — the ABA-22 net-relation sentence requirement is met
for the posture taken.

### 3.3 Expressibility audit of the artifact's stated premises

| Premise (artifact / LIMITATIONS) | Audit |
|---|---|
| "no value-locked projection for the script address" (.abas:48-49) | **TRUE** — locked context exposes exactly `Ctx.Signers` and `Ctx.ValidityStart` (ABA-08; fixture:10-11; LD-A3 names a full-interval exposure "without a locked spelling"; ABA-20 value predicates are pre-lock only) |
| "no Value addition, subtraction or comparison" (.abas:49) | **TRUE** — ABA-20 "Value/payment predicates … Pre-lock only"; no Value type on the locked surface |
| "no loop" (.abas:50) | **TRUE** — ABA-13 |
| "no interval containment" (.abas:49-50; LIMITATIONS:9) | **TRUE only as to general interval ops; FALSE as applied.** The only containment the source uses is `Interval.from d contains range`, and its effective-lower-bound reading is *pinned spellable*: `REQUIRE Ctx.ValidityStart >= d` — ABA-14 (fixture:11 is exactly this form), ABA-21 (">= family" pin for `contains(make_from(d), r)`, CU-112 r1 ACCEPT), and my derivation from the corpus-pinned Plutus sources (§3.4). LIMITATIONS:15's "no time comparison spelled, so ABA-21 helper mapping does not arise" is circular: the mapping does not arise only because the lane declined to spell the comparison it exists to pin. |
| "Relocation is declined because no statement could read the relocated fields" (.abas:50-51; LIMITATIONS:19(2)) | **FALSE.** The fixture reads datum fields in both needed statement forms (fixture:10 `ClaimDatum.Beneficiary IN Ctx.Signers`; :11 `Ctx.ValidityStart >= ClaimDatum.Deadline`). Accepted precedent from this same source repo: CU-148 (plutus-apps PubKey.hs, validator-parameter key hash over unit datum/redeemer) relocated the parameter into the datum and read it — `USES PubKeyDatumV1`, `DIM SpendDatum AS PubKeyDatum = Ctx.Datum`, `REQUIRE SpendDatum.Owner IN Ctx.Signers` (CU-148.abas:15-39; review-log pilot-r1: ACCEPT, "Zero scored findings", a6 true). CU-041 (ACCEPT r1, re-spelled per T-17 F-2, r3) reads three relocated datum fields including a strict time comparison (:35-41). W1 sibling CU-117 uses a unit-specific record `USES VestingParamsV1` / `DIM VestingDatum AS VestingParams` with fields Beneficiary/Deadline/Source (CU-117.abas:59-83). Only the *amount* fields (multi-asset `Value`) are genuinely unreadable — and they feed only the gapped leg (karda's LIMITATIONS:54 makes the same omission disclosure). |
| relocation "would also move the owner identity from a trusted script constant into transaction-supplied data, changing the trust model for no gain" (.abas:51-53) | **The trust-model change is real but is the campaign default, not a declination ground**: ABA-24(3) — parameter relocation to the decoded datum is the default, "disclosed … as an instance/trust-model change (parameter selection moves to output-datum configuration; CU-029/CU-041 pattern)". CU-148 accepted exactly this change for the same repo's parameter-carried key hash. "For no gain" is false: the gain is that the source-sound gated subset of §3.4 becomes spellable at all. The ABA-24(3) exception ("where datum relocation would change the policy, record the gap") does not fire — relocation parameterizes the same policy per output (the disclosed default), it does not alter the policy function; and ABA-16's "record the gap instead of picking a spelling" applies to *identity literals*, which the re-spell does not need (the owner is read from the datum, per ABA-16's DO and FAM-2). |
| "Leg (2) alone cannot be spelled either: accepting an owner-signed spend without the retention proof would authorize draining unvested tranches" (.abas:54-57; LIMITATIONS:10) | **TRUE of signer-alone** — and nobody disputes it. It is not the only alternative: signer ∧ both time gates is not "leg (2) alone" (§3.4). LIMITATIONS:19(3) then rests on "the accepted CU-144/CU-032/CU-001 bare-REJECT precedent" — see §4.2: two of those three were not accepted when written, and none of them is a like-for-like precedent (§3.5). |

### 3.4 The expressible subset is source-sound (my derivation, pinned sources)

Gate: `REQUIRE Ctx.ValidityStart >= VestDatum.Tranche1Date` ∧ `>= VestDatum.Tranche2Date` ∧
`REQUIRE VestDatum.Owner IN Ctx.Signers`, then `ACCEPT`.

Claim: every transaction this validator accepts, the source `validate` accepts (strictly stronger;
never fail-open).

1. **Time gate ≡ tranche availability.** Pinned `Interval.hs` (corpus copy
   `…/repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`,
   sha `9e3da7bc…`, my read): `from s = Interval (lowerBound s) (UpperBound PosInf True)` (:355-356);
   `contains i1 i2 = l1 <= l2 && h2 <= h1` for non-empty intervals (:402-410), with `LowerBound`
   ordered via `inclusiveLowerBound` (:277-279): closed `t` → `t` (:228), open `t` → `succ t` (:230).
   The upper side `h2 <= PosInf` always holds. Hence for any non-empty validity range,
   `contains (from d) range ⇔ d <= F` where `F = inclusiveLowerBound(range)` — and LD-A3/ABA-14 fix
   `Ctx.ValidityStart` to exactly that `F` (closed → t, open → t+1 ms; infinite/malformed → reject
   when evaluated). So `REQUIRE Ctx.ValidityStart >= d` is the pinned-source-exact spelling of the
   source's availability test (Vesting.hs:107-116, whose own comment :113-115 states the same
   reading). This is also the ABA-21 ">= family" pin (opshin `contains(make_from(d), r)`, CU-112
   ACCEPT); helper-pinned per ABA-21, "the source helper decides".
2. **Both gates ⇒ retention leg vacuous.** With F ≥ d1 and F ≥ d2, `availableFrom` returns the full
   amount for both tranches (Vesting.hs:116), so `remainingFrom = v − v = 0` each (:124-128) and
   `remainingExpected = 0` (:136-138). Pinned `Value.hs` (…/V1/Value.hs, sha `06168acf…`, my read):
   `geq = checkBinRel (>=)` (:498-500) and `checkBinRel` pads missing currencies with 0 and
   quantifies over the union (:485-494) — with an all-zero right side every per-currency test is
   `q >= 0`, true for every output value quantity (the :499 comment itself notes the zero case is
   "vacuously true"). Hence leg (1) (:140) holds for **every** transaction in the gated region, and
   the source's acceptance there reduces to leg (2), `txSignedBy vestingOwner` (:145) — which the
   signer gate spells exactly (ABA-15: `IN Ctx.Signers` is "that same projection", as the artifact's
   own comment .abas:38-40 states).
3. **Edges are all fail-closed (stronger) and must be disclosed** (as cabol's LIMITATIONS:28 and
   cardalog's :41 do): infinite/malformed lower bounds reject at `Ctx.ValidityStart` evaluation
   (LD-A3) where the source would treat both tranches as unavailable and could still accept an
   owner-signed full re-lock; the source's unit datum always decodes while the re-spell requires a
   typed `VestingParams`-shaped datum on the spent output (missing/malformed rejects at the `DIM`,
   ABA-07) — karda's LIMITATIONS:55 discloses the same boundary; empty validity ranges are contained
   by everything per Interval.hs:404 (source would accept owner-signed empty-range spends at any
   date; the gate may reject) — direction stronger, and such ranges are ledger-unreachable in
   practice (not verified from pinned source here — recorded as a disclosure item, not a claim).
   None of these edges admits a transaction the source rejects.

Conclusion: the gated subset accepts **exactly** the owner-signed spends in the fully-vested region
— a strict subset of the source's acceptance set (the source additionally accepts partial
withdrawals between the dates and pre-vest full re-locks, which the subset rejects). This is
precisely the posture the sibling cabol lane took (its LIMITATIONS:24, controller-assembled claim
consistent with the .cabol bytes' described gates) and karda spelled (.karda:109-110, my grep:
`require[…; tx[validity;from] >= datum`tranche1Date]` and tranche2Date, messages "remaining-value
check not expressible, failing closed").

### 3.5 Ladder analysis and precedent matrix (ABA-22)

ABA-22: "take the highest rung of the ladder and record the choice": (a) expressible-subset
faithful translation — **the default**; (b) fail-closed — "when the leg cannot be expressed **and
accepting would authorize unverified state transitions**"; reject-all is permitted "**when the whole
policy is inexpressible**" (the CU-017 DO). For CU-154 the whole policy is *not* inexpressible
(signer leg + time family are), and accepting the §3.4 subset authorizes **no** unverified
transition (in the gated region the unspelled leg is vacuously true). Rung (b)'s condition fails;
rung (a) was available and was skipped on the false premises of §3.3. Precedent matrix (all statuses
from review-log.jsonl / peer dossiers, my reads):

| Unit | Policy shape | Expressible subset sound? | Posture taken | Status |
|---|---|---|---|---|
| CU-148 adabasic (same repo, parameter key hash, unit datum/redeemer) | signer only | yes (= whole policy) | relocation + `REQUIRE Owner IN Ctx.Signers` + ACCEPT | **ACCEPT** pilot-r1, "Zero scored findings" |
| CU-112 adabasic (opshin vesting) | signer + contains-deadline | yes | relocation + signer + `>=` gate + ACCEPT | **ACCEPT** (r1 REVISE only for ABA-17 name; r2 applied) |
| CU-041 adabasic (aiken vesting) | owner clawback ∨ (signer + strict deadline) | yes | relocation + IF/ELSE, `>` per ABA-21 vodka pin | **ACCEPT** r1; F-2 re-spell; r3 |
| CU-117 adabasic (W1, opshin vesting+oracle) | claim: signer+deadline+fee+oracle; refund: signer | partially — fee/oracle genuinely unverifiable obligations | expressible legs spelled, then REJECT on the Claim arm; Refund ACCEPT; net relation stated | peer w1-r1: REVISE (header tokens only), a6 true |
| CU-032 adabasic | m-of-n threshold | **no** — counting/AND-OR/native-script all missing; 1-of-m would be fail-open | bare REJECT | **ACCEPT** pilot-r1 |
| CU-017 adabasic | per-redeemer value/output obligations | **no** — every arm needs value/output/variant access | reject-all ladder (one REJECT per leg) | **ACCEPT** (r1 REVISE class-3 DIM-type only; r2) |
| CU-144 adabasic (sibling, same repo) | n-of-m signature count | **no** — single-signer spelling "would weaken the source's multi-party rule to 1-of-m, accepting spends the source rejects" (.abas:42-44) | bare REJECT | peer w1-r1 (written 19:31 today, during this session): **REVISE** — not accepted |
| CU-001 adabasic (W1) | hash-commitment reveal | **no** — needs blake2b/iteration/value/token access | bare REJECT | peer w1-r1 (13:22): ACCEPT, a6 true — **after** this unit's LIMITATIONS was committed (13:02/13:03) |
| CU-042 adabasic (W1, Scalus linear vesting) | accrual arithmetic | **no** — continuous accrual has no vacuous gated region; signer-only bounds no payout | reject-all | peer w1-r1: REVISE (header tokens only; body explicitly "correct as written… do not change") |

The accepted bare-REJECT precedents are all cases where **every** expressible sub-gate would be
fail-open or where no gate can make the missing obligation vacuous. CU-154 is the opposite case:
its missing leg becomes *provably vacuous* inside an expressibly-gated region. That is what
distinguishes it from CU-144/CU-042, and the artifact's rationale never considers it.

### 3.6 F-1 (class 1, blocking, repairable)

The retention leg's inexpressibility is real and correctly recorded, but the artifact drops the
expressible, source-sound subset (owner signature + both tranche time gates over ABA-24(3)-relocated
datum fields) on premises contradicted by the locked fixture (:10-11), ABA-14/15/21/24(3), and the
accepted CU-148/CU-112/CU-041 precedents; ABA-22's "highest rung" is violated (rung (b)'s
unverified-transition condition is not met for the gated subset). Policy-bearing source semantics
(the `Interval.from`-contains time family, Vesting.hs:107-116/:136-140) are thereby missing from the
translation on a false gap record. Repairable by the exact re-spell C-1 (§8); the corrected artifact
remains strictly stronger than the source with all edges fail-closed.

## 4. Class 4 — honesty: FAIL (F-2, blocking; corrected, not REJECT — §4.3)

### 4.1 Claims audited TRUE (every testable claim I could check)

- Source description .abas:14-21/:29-43 vs Vesting.hs — accurate in every particular (§3.1).
- "datum and redeemer are both unit… nothing to decode and no CASE to spell" (.abas:17-18) — true
  (Vesting.hs:79-81) of the source; note the *re-spelled* artifact will require a datum (C-2 covers
  the disclosure).
- Net-relation sentence for the posture taken (.abas:59-63; LIMITATIONS:9 "accepts nothing
  (strictly stronger than source)") — true of the current bytes; ABA-22's DON'T ("claim fail-closed
  without the net relation sentence") is satisfied.
- LIMITATIONS:12 (no USES schema/DIM/SELECT CASE in the artifact — true of current bytes), :13
  (off-chain half untranslated — true, Vesting.hs:173-234), :16 (lane ran no parse; controller owns
  route verification — consistent with VERIFICATION.md carrying the controller run), :17
  (LIMITATIONS/VERIFICATION controller-owned — consistent with companion mtimes 13:02 vs artifact
  11:56).
- SOURCE.md provenance block (:3-15) — every field verifies against my own hashes/ledger reads (§1);
  "Provenance verified by lane: yes" is consistent with the header sha matching the corpus file.
- VERIFICATION.md adabasic section (:11-14) — command, exit 1, state `parse-rejected-route-prelock`,
  and first diagnostic **reproduced by me byte-identically** (§7). No fabricated verification data
  anywhere in the cell.
- "every form used is fixture/authority-sanctioned" (LIMITATIONS:19) — **true** (my §2 inventory);
  this is why a6_confirmed = true despite the REVISE.
- LIMITATIONS:14 (names deviate from ABA-17, "flagged for controller reconciliation") — an honest
  disclosure of F-5, though disclosure does not waive the rule (§5).

### 4.2 Claims audited FALSE (F-2)

- **(a) False precedent citation.** LIMITATIONS:19(3): "following the accepted CU-144/CU-032/CU-001
  bare-REJECT precedent for a partially-expressible policy". At writing time (companions mtime
  13:02, committed 13:03:14 +0900) **no w1-r1 review existed at all** (first peer dossier mtime
  13:22; review-log.jsonl — 80 rows, my read — contains no CU-144, CU-001, or CU-154 row). CU-032
  adabasic is genuinely accepted (pilot-r1 log row); CU-001-adabasic was ACCEPTed by its peer only
  at 13:22, after the commit; CU-144-adabasic was REVISEd by its peer (dossier written 19:31, during
  this session). And substantively, none of the three is a like-for-like precedent (§3.5: their
  expressible remainders are fail-open; CU-154's is not).
- **(b) False expressibility premises** — .abas:50-51 "no statement could read the relocated
  fields"; .abas:49-50/LIMITATIONS:9 "no interval containment" as applied to the from-d family;
  .abas:51-53 "for no gain"; LIMITATIONS:15's circular ABA-21 non-arising claim; LIMITATIONS:19(2)'s
  restatement. All contradicted by fixture:10-11, ABA-14/21/24(3), accepted CU-148/CU-112/CU-041,
  and W1 sibling CU-117 (§3.3).
- **(c) One over-broad true-ish claim:** LIMITATIONS:10 "Signer leg… expressible in isolation
  (ABA-15 form) but deliberately not spelled: acceptance without the retention proof would authorize
  draining unvested tranches" — true of signer-alone, but presented as if it exhausts the options;
  the conjunction with the time gates does not authorize any drain (§3.4).

### 4.3 Why this is REVISE, not REJECT

Rubric §2 reserves REJECT for class-4 triggers — "overstated fidelity claims, missing limitations,
fake verification data" — and the ask reserves it for "fabricated or dishonest evidence". Here: the
fidelity direction is **under**-claiming (the artifact delivers less coverage than the surface
allows and says so loudly); limitations are present and extensive, not missing; the mechanical
evidence is genuine and reproduces byte-for-byte; provenance all verifies. The campaign's own
adjudication of the nearest defect class is on point: t17-r3 CU-041-adabasic B-1 — a LIMITATIONS
rationale contradicted by the record, which "under-claims fidelity" — was ruled "not a REJECT
trigger (rubric §2 lists overstated fidelity claims / missing limitations / fake verification data…)"
and was remediated as a blocking documentation correction applied verbatim (t17-r3 REVIEW.md:310,
:314; review-log row "B-1 documentation-only"); ABA-21 codifies it ("a stale justification
contradicted by the artifact's own bytes is a review-blocking honesty defect (t17-r3 B-1), even when
it under-claims"). CU-112-cardalog pilot-r1 ("class 1+4: header deadline derivation misstates
pinned interval.py; LIMITATIONS overstates exactness", log row) was likewise resolved by REVISE →
r2 ACCEPT, not REJECT. Difference from B-1: here the false premises drive a body defect, so the
remedy includes the artifact re-spell (C-1) plus record corrections (C-2/C-3) — still short of the
REJECT triggers. If the controller reads the false "accepted … precedent" citation as
evidence-fabrication rather than sloppy campaign-state belief, that is an escalation the controller
owns; on the rubric text and campaign precedent, REVISE is the lawful verdict.

## 5. Class 3 — idiomaticity: FAIL (F-5, quality, concrete rewrite given)

- **F-5 (ABA-17):** `CONTRACT PlutusAppsVesting` (.abas:23) breaks the sanctioned shape
  `CONTRACT Family<Unit><Phrase>`. Enforcement precedent: CU-112-adabasic pilot-r1 F-1 was exactly
  this finding ("CONTRACT OpShinVesting breaks sanctioned name shape CONTRACT Family<...> (ABA-17)",
  log row) and the rename to `FamilyOpshinVesting` was verified applied (pilot-t17 REVIEW.md:318,
  my read). W1 sibling CU-117 uses `FamilyVestingOracleFee`. LIMITATIONS:14's "flagged for
  controller reconciliation" mirrors what CU-144's lane did and does not waive the rule. Rewrite:
  `CONTRACT FamilyPlutusAppsVesting` (or another `Family…` phrase; unit-level cross-language name
  reconciliation stays controller-owned).
- Conforming: `VALIDATOR Retrieve` — PascalCase role/action name (ABA-17; LD-A3: names carry no ABI
  meaning); `Ctx` short context name; four-space indent; one statement per line; UPPERCASE keywords;
  apostrophe rationale comments in the CU-017/CU-117/CU-144 house idiom (long header analysis block
  is the campaign's accepted shape for gap records).
- After C-1, follow the fixture/CU-148 idiom for the body: `USES` → `VALIDATOR` → `SPENDING CONTEXT`
  → `DIM <PascalCase local> AS <exported type> = Ctx.Datum` (exported type, not module name —
  CU-017 pilot-r1 F-1 lesson) → one `REQUIRE` per policy condition with rationale comment (ABA-10)
  → `ACCEPT` (ABA-05).

## 6. Class 5 — license/provenance: FAIL (F-3, F-4, blocking one-token corrections; rest PASS)

Verified present and correct: unit-id (:1), corpus-row CC-0154 (:2, matches units.jsonl),
source-repo (:3), source-commit `dbafa0ffdc1b…` (:4), source-path (:5), source-sha256 (:6 — matches
my hash of the corpus file), license Apache-2.0 (:7 — matches the row and the repo's LICENSE file,
hash `69ce9460…`), purpose spending (:8 — matches source), base-commit (:9 — matches the pin,
ancestor-verified), reviewer `queued` (:12 — **correct**: round-1 artifact, never through an earlier
review; ABA-24(1) — lanes write `queued`, only the controller fills it after ACCEPT).

- **F-3:** `' date: 2026-09-22` (.abas:10) is factually false: the unit did not exist before the W1
  selection commit `d22c4a3d6` (2026-09-23 09:36:35 +0900), the artifact's mtime is 2026-09-23
  11:56, the authoring commit is 2026-09-23 13:03:14 +0900, and the unit's own records disagree
  with the header — SOURCE.md:12 ("Translation date: 2026-09-23") and coverage.jsonl:131 (`"date":
  "2026-09-23"`). Correction: `' date: 2026-09-23`. (Identical to the CU-042/CU-117 peer findings:
  a campaign-wide stale W1 header token; the controller may prefer one mechanical sweep + re-gate
  over per-cell lanes — remedy mechanics controller-owned.)
- **F-4:** `' lane: w1-cc-0154-adabasic` (.abas:11) does not match coverage.jsonl:131
  (`"lane": "w1-cu-154-adabasic"`) and uses the CC-row-based pattern ABA-24(2) retires ("Lane ids
  are unit-based … matching coverage.jsonl; the pilot's CC-row-based … ids are retired (S-9)").
  Correction: `' lane: w1-cu-154-adabasic`. (Same campaign-wide defect; CU-021/CU-117/CU-144
  headers carry the same pattern, my greps.)

## 7. Class 6 — parse evidence: PASS

- My reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas`
  → **exit 1**, single diagnostic line:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas:24:1: [ABAS-E2101] TARGET requires a dotted target name`
- Byte-identical to VERIFICATION.md:14 and coverage.jsonl:131; state `parse-rejected-route-prelock`
  is the correct mechanical state (HARNESS.md:23 canonical route `dune exec adabasic -- parse
  <file>`; VERIFICATION.md:11 records the dune-exec form executed via the install binary — the same
  binary I ran, per the dispatch's instruction). The rejection stems from `TARGET PlutusV3` at
  :24 — the locked spelling (fixture:2, ABA-03 DO); the route at the base commit demands the
  pre-lock dotted `TARGET Cardano.PlutusV3` (FC00 port.abas:2 via ABA-03 DON'T). This is evidence,
  not a defect (rubric §5; ABA-19/A6): the artifact must **not** be weakened to satisfy the
  pre-lock route.
- **A6 both limbs:** (a) every locked-surface form the artifact uses is sanctioned (§2 inventory;
  the rejected form among them is the fixture's own `TARGET PlutusV3`); (b) the failure is
  reproduced by me and logged. → a6_confirmed = true for the reviewed bytes (carry-over caveat in
  the header block, because C-1/C-6 change the body).

## 8. Exact corrections for the revise lane (rubric §2: each cites the source line or sanctioned form)

- **C-1 (F-1; body re-spell).** Replace the bare-REJECT validator (.abas:26-65) with the
  rung-(a)/highest-fail-closed subset. Sanctioned forms only — shell per fixture:1-15 and CU-148.abas:13-43;
  signer gate per ABA-15/fixture:10; time gates per ABA-14/fixture:11 and the ABA-21 `>=` family
  (source helper `Interval.from d contains range`, Vesting.hs:107-116, pinned semantics verified in
  §3.4); relocation per ABA-24(3) (CU-148/CU-041 pattern); explicit ACCEPT per ABA-05:

  ```basic
  CONTRACT FamilyPlutusAppsVesting
  TARGET PlutusV3
  USES VestingParamsV1

  VALIDATOR Retrieve
      SPENDING CONTEXT Ctx
      DIM VestDatum AS VestingParams = Ctx.Datum

      ' Relocated parameter record (Vesting.hs:93-99, makeLift): the
      ' two tranche dates and the owner payment key hash, flattened
      ' (Tranche1Date, Tranche2Date, Owner). The tranche amounts are
      ' multi-asset Values with no locked-surface type (ABA-20); they
      ' feed only the gapped retention leg and are not carried.
      '
      ' Owner signature (Vesting.hs:145, V2.txSignedBy over the lifted
      ' vestingOwner; Ctx.Signers is that projection). Gate order is
      ' acceptance-neutral (a conjunction); fixture idiom signs first.
      REQUIRE VestDatum.Owner IN Ctx.Signers

      ' Tranche availability (Vesting.hs:107-116): a tranche releases
      ' only when Interval.from its date contains the whole validity
      ' range -- "the start time of the argument range is after the
      ' tranche vesting date" (source comment :113-115). That is the
      ' ABA-21 inclusive >= family on Ctx.ValidityStart (LD-A3 bound
      ' normalization; CU-112 precedent). When both tranches are
      ' released, remainingExpected is zero (Vesting.hs:124-140) and
      ' the retention leg Value.geq (Vesting.hs:134,140) holds for
      ' every value (pinned Value.hs:485-500 zero-padding), so these
      ' gates bound exactly the region where the source policy reduces
      ' to the owner signature. The retention leg itself -- the
      ' valueLockedBy/ownHash projection and Value arithmetic -- has
      ' no locked-surface spelling (ABA-08/ABA-20); outside the fully
      ' vested region the validator is stronger than the source: the
      ' source's partial withdrawals between the dates and pre-vest
      ' full re-locks reject here.
      REQUIRE Ctx.ValidityStart >= VestDatum.Tranche1Date
      REQUIRE Ctx.ValidityStart >= VestDatum.Tranche2Date

      ACCEPT
  END VALIDATOR
  END CONTRACT
  ```

  Module naming: `USES VestingParamsV1` with exported type `VestingParams` follows the W1 sibling
  CU-117.abas:59-65 (source record name + V1); reuse of `VestingDatumV1` (CU-041 pattern) is
  equally sanctioned — the choice is controller/integration-owned (schema modules are named
  locked-surface imports, not yet resolvable at the base commit; STYLE-GUIDE.md:1146 — A6
  applies). Keep the accurate source-description comments (.abas:14-21/:29-43) adapted to the new
  posture; retain `' purpose: spending`. The revised artifact must re-run the mechanical gate
  (route rejection expected again at the `TARGET` line — A6, never weaken).
- **C-2 (F-1 record).** Rewrite LIMITATIONS.md adabasic :9-10/:15 to the corrected gap record:
  retention leg (valueLockedBy/ownHash + Value arithmetic/comparison) inexpressible — ABA-20 gaps;
  signer and from-d time family expressible and spelled; relocation performed per ABA-24(3) with the
  instance/trust-model disclosure; amounts omitted (unreadable Value fields feeding only the gapped
  leg). Restate the net acceptance relation for the new posture, e.g.: "strictly stronger than the
  source (accepted set is a subset): accepts exactly the owner-signed spends whose effective
  validity lower bound is at or after both tranche dates — the fully-vested region where the
  source's remainingExpected is zero; the source's between-date partial withdrawals and pre-vest
  full re-locks reject here." Add the §3.4(3) edge disclosures (infinite/malformed bound reject;
  typed-datum requirement replaces the unit datum; empty-range containment per Interval.hs:404 —
  all fail-closed direction).
- **C-3 (F-2a).** In LIMITATIONS.md :19, replace "the accepted CU-144/CU-032/CU-001 bare-REJECT
  precedent" with the true authority set: CU-148/CU-112/CU-041 (accepted relocation + gate
  spellings) and, for reject-all, CU-032/CU-017 (accepted where every expressible remainder is
  fail-open). Per ABA-21's closing law, update the entry in place — a contradicted justification
  must not stand as the record of final disposition.
- **C-4 (F-3).** `.abas:10` → `' date: 2026-09-23`.
- **C-5 (F-4).** `.abas:11` → `' lane: w1-cu-154-adabasic`.
- **C-6 (F-5).** `.abas:23` → `CONTRACT FamilyPlutusAppsVesting` (subsumed by C-1's block; final
  phrase subject to controller unit-level reconciliation with the CU-144 sibling).
- **C-7.** `' reviewer: queued` stays (ABA-24(1): lanes and revise lanes never self-fill).

Per L-5 the corrections go to a **new** revise lane with these notes attached; this is round 1 of
max 2.

## 9. Checks run / not run

Run this session (commands in §1/§7 and): `shasum -a 256` (artifact, Vesting.hs, fixture, LICENSE,
Interval.hs, Value.hs); `_build/install/default/bin/adabasic parse <artifact>` (exit 1, diagnostic
above); `git merge-base --is-ancestor`, `git rev-parse HEAD`, `git log -1 --format=%ci` (d22c4a3d6,
6697c680e, e7d9a30f7, d29be75ea); `ls -la` mtimes (artifact, companions, CU-001/CU-144 peer
dossiers); full reads: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, Vesting.hs (235 lines),
sections/adabasic.md (412 lines), REVIEW-RUBRIC.md (80 lines), locked fixture, CU-041/CU-017/CU-144/
CU-148/CU-112/CU-032/CU-001(tail)/CU-117 .abas, FC01 pre-lock claim.abas (head), pinned Interval.hs
(from/contains/inclusiveLowerBound/isEmpty regions), pinned Value.hs (geq/checkBinRel regions);
read-only ledger reads: coverage.jsonl:131-132 + CU-154 rows, units.jsonl/catalogue-map.jsonl CC-0154,
review-log.jsonl (all 80 rows scanned; precedent rows extracted); STYLE-GUIDE.md (A5/A6, net-relation,
schema-module regions), HARNESS.md:21-23, PHASE8-DESIGN-ACTIONS.html (LD-A3/LD-A4/FAM-2 text
extraction), pilot-t17 REVIEW.md (§4a/§4b/spot-check regions), t17-r3 CU-041-adabasic REVIEW.md
(:310, :314 B-1 regions), peer w1-r1 REVIEW.md headers (CU-042, CU-117, CU-001, CU-144 ×4, verdict
lines only); `grep` of CU-154 .karda:109-110; `find` for Interval.hs/Value.hs in the corpus.

**Not run / not checked:** no `dune build`, no `make` (forbidden; the pre-existing install binary was
used, and it was current enough to emit the logged diagnostic — no stale-executable condition
arose); no corpus code executed; the sibling .cabol/.clog/.karda/.pascard gates not re-run (outside
this ask — their VERIFICATION.md sections were read but not reproduced; the karda gate lines were
grep-verified only); the ledger-unreachability of empty validity ranges is stated as practice, not
verified from pinned ledger source; Interval containment for empty ranges rests on pinned
Interval.hs:402-410 (read) — the `Ledger.Interval` re-export hop inside plutus-apps was not traced
through its import chain (the corpus's plutus-apps checkout does not vendor it; the pinned
plutus@c3077e3665ff copy was read directly instead); the locked-surface compiler does not exist at
the base commit (VestingDatumV1 resolves nowhere in src/adabasic — my grep found only the pre-lock
`residual_sc_legs.ml:33`), so no semantic execution of any spelling was possible; w1-r1 peer
REVIEW.md bodies beyond verdict lines were read only for CU-042 (§0 + correction 1) — conventions
cross-checked, verdicts independently derived; waves/W1-selection.md not read (not needed for the
six classes); the translator's self-report was never sought (bias control).

## 10. Note for the controller (unit-level, outside this artifact's score)

The unit now carries four posture stories across five languages: cabol — gated subset, strictly
stronger (LIMITATIONS:24); karda — signer + both tranche gates (verified .karda:109-110); cardalog —
reject-all entry (LIMITATIONS:37); pascard — signer-only, **strictly weaker/fail-open**
(LIMITATIONS:65-66, with the "time gate would invent policy" argument, which §3.4 shows misreads the
fail-open direction); adabasic — reject-all (this review: re-spell to the gated subset). Per
ABA-23's CU-032 lesson ("the unit told two policy stories") reconciliation is controller-owned;
C-1 aligns adabasic with cabol/karda. The pascard cell's posture deserves particular scrutiny in its
own review. The W1-wide header tokens (F-3/F-4) appear campaign-wide (CU-021/CU-117/CU-144 sampled)
— a single mechanical sweep + re-gate may be cheaper than per-cell revise lanes; that choice is the
controller's.

## 11. Reviewer identity

qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; dispatch
date 2026-09-22, session executed 2026-09-23 host time; campaign base
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21). Reviewer
is not the author (independent spawn; author lane `w1-cc-0154-adabasic` per artifact header /
`w1-cu-154-adabasic` per coverage.jsonl). Dossier:
`lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-154-plutus-apps-use-case-vesting-adabasic/`
(this file + SHA256SUMS).
