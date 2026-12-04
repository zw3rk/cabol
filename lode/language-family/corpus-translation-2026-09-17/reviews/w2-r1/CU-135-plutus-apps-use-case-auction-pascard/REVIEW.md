# REVIEW — CU-135-plutus-apps-use-case-auction × pascard

**VERDICT: ACCEPT** (W2 review round 1 of ≤2; zero blocking findings in all six
rubric classes; the artifact may be recorded **accepted** — clean parse, so
coverage is plain `accepted`, not `accepted-pending-route`).
**a6_confirmed: true** — limb (a): every form the artifact uses is
authority-sanctioned (§3 form-by-form table, each cited to a register precedent
and PAS rule); limb (b) vacuous: there is no parse failure to reproduce or log —
the gate exits 0 both in the controller's recorded run (VERIFICATION.md:39-42)
and in my independent reproduction (§6). Convention follows the dominant w1/w2
sibling rulings for clean-parse sanctioned artifacts (w1-r1 CU-117/CU-111/CU-089
as cited by w2-r1 CU-033; w2-r1 CU-006/CU-011/CU-023/CU-024/CU-033/CU-047/
CU-094/CU-097/CU-105). The accepted-pending-route caveat (rubric §5) is not
invoked because the route accepts.
**parse_clean_confirmed: true** — reproduced in this session: EXIT=0, first
diagnostic line `name: PlutusAppsUseCaseAuction` (exact match to the ask's
named expectation and to VERIFICATION.md).

## 0. Reviewer identity (independent — not the author lane)

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review provider per the user's 2026-09-24 third review-provider
  substitution (CLAUDE.md). Reviewer identity date per the ask: 2026-09-22;
  executed 2026-09-26.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  ancestor of HEAD (`git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
  HEAD `908fdbacc72c54f25a4438a6d71754546eabaf98`).
- Parse-gate binary ↔ baseline pin: `git diff --stat 2c2700dcc…HEAD --
  src/pascard` is **empty** (no output); `src/pascard` last changed in
  `2a52e488c` (2026-09-13 23:49:28 +0900); the gate binary
  `_build/default/src/pascard/pascard_main.exe` (target of
  `_build/install/default/bin/pascard`) is dated Sep 14 08:44 — post-dates the
  last source change, so the gate binary matches the pinned source (inferred
  from mtimes + empty diff; `dune build`/`make` forbidden by the ask and none
  was run).
- Bias control honored: translator self-report not in repo, not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited as
  claims; none credited as proof. Disclosure: after forming my own class-by-
  class analysis from the artifact, source, and authorities, I read the w2-r1
  sibling dossier `CU-123-plinth-template-auction-pascard/REVIEW.md` (verdict
  header + its PAS-14 adjudication line 202) and grepped the `a6_confirmed`
  lines of all w2-r1 pascard sibling dossiers, solely to align cross-reviewer
  conventions on (a) the PAS-14 snake_case question and (b) the a6_confirmed
  convention for clean-parse artifacts. The CU-123 and CU-005 *artifacts* were
  read as style/posture precedents (both are cited by the lane's own
  LIMITATIONS and by PAS-16..PAS-19 as accepted-wave ground).
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.pascard`
  sha256 `b9d65a534ea3a9bfa8339f680a56dcfcb1ced169aa06c8ebdc774a09f59a5c16` —
  **verified** (`shasum -a 256`, matches the ask).
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Auction.hs`
  sha256 `3fd231d26ef793170828b391f7de14c93e91ced9c4e79d974b75f0d2d3b005ae` —
  **verified** (`shasum -a 256`, matches the ask's expected value), read IN FULL
  (373 lines).
- License: Apache-2.0 — verified in the pinned checkout
  (`…/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` head: "Apache License /
  Version 2.0, January 2004").

## 1. Fidelity (blocking) — CLEAN

Source policy core is `auctionTransition` (Auction.hs:123-154) plus the
state-machine wrapper (`mkStateMachine (Just threadToken)` :158-160, `isFinal`
:162-163). Element-by-element trace (source line → artifact/disposition):

| Source element | Artifact disposition | Evidence |
|---|---|---|
| :131 guard `newBid > highestBid` | NOT expressed; recorded gap | LIMITATIONS.md:75 (PAS-15(11): `>` unevidenced — verified: grep of all 12 FC examples + locked fixture shows only `>=` at FC03 port.pascard:6) |
| :132 `highestBid == 0` conditional around payback | Flattened unconditionally; recorded | LIMITATIONS.md:77 (PAS-15(5) no if/else); artifact header :26-28; see observation O-2 |
| :133 payback `mustPayToAddress highestBidder (Ada.toValue highestBid)` | Expressed, weakened exact→at-least; weakening recorded | artifact :58 `require Context.Tx.ValuePaidToAtLeast(Datum.highest_bidder, Datum.highest_bid);`; LIMITATIONS.md:78 |
| :134 bid fence `mustValidateInTimeRange (lessThan $ 1 + apEndTime)` | NOT expressed; recorded gap, fail-open direction stated | LIMITATIONS.md:76; no upper-bound validity predicate exists in either register — verified by grep: only `StartsAtOrAfter` (FC01 claim:9/port:9, FC05 vault:18, locked fixture:18) and `StartsAfter` (FC06:23). The lane's citation `ValidityInterval.hs:78-82` verified accurate: `lessThan` block is lines 78-82 of `plutus-tx-constraints/src/Ledger/Tx/Constraints/ValidityInterval.hs` in the pinned corpus checkout, `[-∞,a)` exclusive upper |
| :135-141 continuing output datum `Ongoing{newBid,newBidder}` + value relock (`noAdaValue`/`Ada` arithmetic) | NOT expressed; recorded gap | LIMITATIONS.md:79 (PAS-15(12) Value ops; PAS-12 output scans prohibited) |
| :144 Payout matches only `Ongoing` state | State discrimination flattened; recorded | LIMITATIONS.md:84 (PAS-15(3)); artifact header :17-20 — "Finished arm produces no continuing output, so the state flattening is unobservable there" is accurate against :149 (`stateValue = mempty`) and :162-163 (`isFinal Finished`) |
| :146 payout fence `mustValidateInTimeRange (Interval.from apEndTime)` | Expressed with correct strictness | artifact :62 `require Context.Validity.StartsAtOrAfter(Datum.end_time);`; `from a` = `[a,+∞]` inclusive lower (ValidityInterval.hs:73-76 in pinned checkout) ⇒ `StartsAtOrAfter` is the strictness-preserving spelling per PAS-10/PAS-16 |
| :147 owner payment `mustPayToAddress apOwner (Ada.toValue highestBid)` | Expressed as `ValuePaidToAtLeast(Datum.owner, Datum.highest_bid)` (:63) | PAS-12 sanctioned idiom; exact→at-least direction covered by the recorded net relation (header :41-43 "strictly weaker"); the word "weakening" is carried verbatim only by the Bid-leg entry (LIMITATIONS.md:78) — see observation O-3 |
| :148 asset payment `mustPayToAddress highestBidder apAsset` | NOT expressed; recorded gap, fail-open stated | LIMITATIONS.md:81 ("the auction can close without delivering the asset, fail-open") |
| :149 final state `Finished h`, `stateValue = mempty` | Recorded (flatten unobservable) | LIMITATIONS.md:84 |
| :152-154 catch-all `_ -> Nothing` (disallows Finished+input and low bids) | Subsumed by recorded flatten + thread-token gaps | LIMITATIONS.md:80,84 |
| :160 thread-token authentication `mkStateMachine (Just threadToken)` | NOT expressed; recorded gap, fail-open stated | LIMITATIONS.md:80 |
| :57-62 `AuctionParams` (apOwner, apAsset, apEndTime) as validator parameters | apOwner/apEndTime relocated to datum (PAS-21(3)); apAsset dropped; recorded | LIMITATIONS.md:82-83; artifact header :37-40 |
| :111-113 redeemer enum order `Bid` then `Payout` | Preserved: `type AuctionAction = (Bid, Payout);` (:54) | PAS-18 satisfied — Bid binds Constr 0, Payout Constr 1 as in source |
| :105-106 initial state (highestBid=0, highestBidder=self) | Datum-provisioned by initializer; recorded | LIMITATIONS.md:82 |
| :69-77 `HighestBid` field types (`Ada`, `Address`) | Narrowed to `Integer`/`PaymentKeyHash`; recorded | LIMITATIONS.md:85 (PAS-15(10)) |
| :190-371 off-chain clients/schemas/logs/errors/covIdx | Not rendered; recorded | LIMITATIONS.md:87 |
| Purpose: state-machine **spending** validator | `purpose: spending` (header :9); no purpose swap | A9 satisfied. The one-shot thread-token mint lives in the SM library (`SM.getThreadToken`, :220 off-chain), not this row's validator — the karda lane's same conclusion (LIMITATIONS.md:70) is correct |

No silent simplification found: every policy-bearing literal, branch, operator,
and state transition is either traceable in the artifact or has a LIMITATIONS
entry with source-line citations that I spot-verified as accurate
(:131/:132/:134/:148/:160 all checked against the pinned source).

## 2. Surface legality (blocking) — CLEAN (A3 judged by sanction, not route acceptance)

Form-by-form sanction audit of the whole artifact body (:46-67):

| Form | Sanction |
|---|---|
| `program PlutusAppsUseCaseAuction;` (:46) | PAS-01; PascalCase from unit slug per PAS-14 |
| `params Context` (:47, no semicolon) | PAS-17 shell 1; FC01-claim:2, CU-005 :38 (same shape) |
| `type AuctionDatum record … end;` (:48-53) | PAS-04; FC01-claim:3-6; field types `PaymentKeyHash`/`Integer` only per PAS-15(10) |
| `type AuctionAction = (Bid, Payout);` (:54) | PAS-04; FC05 vault:13, FC06:14 |
| `case Context.Redeemer of` + bare labels + `begin…end` branches (:56-66) | PAS-06; FC05 vault:15-26. Exhaustive over the declared enum; no `otherwise`; punctuation exactly: non-final `end;` (:60), final `end` (:65), case `end` (:66), program `end.` (:67) |
| `require Context.Tx.ValuePaidToAtLeast(Datum.…, Datum.…);` (:58, :63) | PAS-12; FC05 vault:19 |
| `require Context.Validity.StartsAtOrAfter(Datum.end_time);` (:62) | PAS-10; FC01-claim:9, FC05 vault:18 |
| `Datum.field` route-register access (:58, :62, :63) | PAS-05 route register; FC01-claim:8 |
| Final bare `accept` per branch, no semicolon (:59, :64) | PAS-07; FC01-claim:10 |
| `(** … *)` provenance header with A1 fields (:1-44) | PAS-02; FC05/FC06 header convention |
| No era clause, no purpose clause, no `uses`, purpose only in header (:9) | PAS-17 shell 1 exact (clause order program → params → type decls → begin…end.) |
| No `reject`, no `if/then/else`, no loops, no `and`/`or` compounds, no invented modules, no foreign forms | PAS-07/PAS-15; verified by reading the full artifact |

Shell choice: PAS-17(1) clauseless route register — matches the accepted pilot
CU-005 (`.pascard:37-46`, r1 ACCEPT per PAS-16) and same-wave CU-123. The lane's
stated uncertainty ("did not pin a shell; chose PAS-17(1) for sibling
consistency") is adjudicated here: the choice is correct and consistent.

No cross-language leakage, no pseudo-imports, no embedded UPLC (A7 clean).

## 3. Idiomaticity (quality) — CLEAN, one observation

- Reads like the canonical FC05 vault example with the campaign header: datum
  record + action enum + exhaustive case + require-guard sequence + bare
  accepts. Header records posture and net relation per PAS-19.
- **O-1 (non-blocking):** datum field names are snake_case
  (`owner`, `end_time`, `highest_bid`, `highest_bidder`, :49-52). PAS-14's DO
  list shows single-word lowercase fields and its DON'T lists snake_case
  identifiers (exemplified by a program name). The accepted-wave precedent
  governs: CU-005 (r1 ACCEPT, style-guide-cited ground for PAS-16/PAS-18)
  carries `highest_bid`/`highest_bidder`; same-wave CU-123 carries
  `highest_bidder`/`highest_bid`/`end_time`; the w2-r1 CU-123-pascard sibling
  review (line 202) adjudicated PAS-14's snake_case DON'T as targeting
  program/type names. The lane flagged exactly this for reviewer adjudication
  (LIMITATIONS.md:89). Adjudicated: consistent with accepted-wave precedent —
  not a finding; record-only.

## 4. Honesty (blocking) — CLEAN

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md:

- SOURCE.md provenance fields (:3-12): row CC-0135, repo, pinned commit, path,
  sha256, license, base commit — all verified independently (§0). "Provenance
  verified by lane: yes" (:45) is consistent with my own verification.
- LIMITATIONS pascard (:74-87) claim audit: `>` unevidenced — verified (grep,
  §1); no upper-bound validity predicate in either register — verified (grep,
  §1); `ValidityInterval.hs:78-82` line citation — verified accurate in the
  pinned checkout; "CU-005 posture" — verified against CU-005's accepted
  artifact header ("both are flattened unconditionally here, which fails
  closed"); PAS rule citations (:75-85) each match the style guide text.
- Lane uncertainties (:89) are disclosed, not hidden (see O-2).
- VERIFICATION.md pascard entry (:39-42) reproduced exactly (§6) — no fake
  verification data.
- **O-2 (non-blocking, disclosed tension):** header :26-28 and LIMITATIONS.md:77
  say the flattened `highestBid == 0` conditional "fails closed on first bids
  (demands a >= 0 payment to the initial highestBidder)", while the lane
  uncertainty (:89) states `ValuePaidToAtLeast` semantics at amount 0 were not
  exercised ("if vacuous, the flatten is a no-op on first bids; if it requires
  an output … it fails closed as recorded"). Under the vacuous reading the
  recorded net relation "strictly weaker" (header :41-43, LIMITATIONS.md:86)
  holds exactly; under the fail-closed reading the relation would be
  incomparable on zero-state bids (artifact could reject a source-accepted
  first bid that pays nothing to the owner). Both readings are on the record
  and the uncertainty is named — this is honest disclosure, not an overstated
  claim. Suggestion to the controller (record-only): pin the
  `ValuePaidToAtLeast(·, 0)` semantics when the route lands and resolve the
  net-relation wording accordingly.
- **O-3 (non-blocking):** the Payout owner leg's exact→at-least weakening is
  not labeled "weakening" verbatim (unlike the same-wave CU-123 sibling, which
  labels its seller payment "a weakening of the source's exact lovelace
  equality"). The direction is covered by the net-relation sentence and the
  identical Bid-leg entry; PAS-12 sanctions the AtLeast idiom. Record-only.

## 5. License/provenance (blocking) — CLEAN

- Header A1 block complete (:1-13): unit-id, corpus-row, source-repo,
  source-commit, source-path, source-sha256, license, purpose, base-commit,
  date, lane, reviewer — all present and each verified (§0).
- `reviewer: queued` (:13) — correct: this artifact has seen no earlier review
  round (w2-r1 dossier set contains `CU-135-…-adabasic` but no pascard dossier
  before this one); PAS-21(1) forbids lane self-fill.
- `lane: w2-cu-0135-pascard` (:12) — unit-based per PAS-21(2); matches the
  same-wave sibling pattern (`w2-cu-0123-pascard`).
- License Apache-2.0 matches the pinned checkout LICENSE (§0); no GPL/AGPL
  issue (A8).
- **O-4 (non-blocking):** header `date: 2026-09-24` (:11) vs SOURCE.md
  "Translation date: 2026-09-26" (:12). Wave-wide pattern — CU-123, CU-136,
  CU-149 pascard headers all read 2026-09-24 while their SOURCE.md unit docs
  read 2026-09-26 (unit-doc assembly day, commit 908fdbacc dated 2026-09-26).
  Header = lane authoring day; both fields exist and the convention is
  consistent across the wave. Noted for the controller; not a defect.

## 6. Parse evidence (blocking) — CLEAN (reproduced)

VERIFICATION.md:39-42 records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
parsed-clean, diagnostic `name: PlutusAppsUseCaseAuction | params: [Context] |
body: [case]`.

My reproduction (the exact check the ask names), run from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-135-plutus-apps-use-case-auction/CU-135-plutus-apps-use-case-auction.pascard
name: PlutusAppsUseCaseAuction
params: [Context]
body: [case]
EXIT=0
```

Exit 0; first diagnostic line `name: PlutusAppsUseCaseAuction` — exact match to
the ask's named expectation and to VERIFICATION.md. Gate binary matches the
baseline pin (§0: empty `src/pascard` diff since base; binary mtime post-dates
last source change). A5/A6 satisfied; a6_confirmed = true per the header of
this dossier.

## 7. What I did NOT check

- The other four languages' artifacts/gates for this unit (out of scope — this
  review covers the pascard artifact only); their VERIFICATION.md entries were
  read but not reproduced.
- `ValuePaidToAtLeast` on-chain semantics at amount 0 (no execution environment
  used; the lane's disclosed uncertainty stands — see O-2).
- Corpus code was never executed (forbidden); the corpus tree was read-only.
- `dune build`/`make` never run (forbidden); gate-binary freshness inferred
  from git diff + mtimes (§0).
- Translator self-report: not in the repo, not requested, not reconstructed
  (bias control, plan §9).
- Sibling w2-r1 review dossiers (other than the disclosed CU-123-pascard reads
  and the a6_confirmed grep survey, §0) were not read before the verdict.

## 8. Checks run (this session)

1. `shasum -a 256 <artifact>` → `b9d65a53…5c16` (matches ask) ✓
2. `shasum -a 256 <corpus Auction.hs>` → `3fd231d2…05ae` (matches ask) ✓
3. Read in full: artifact (67 lines); Auction.hs (373 lines); SOURCE.md;
   LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md;
   `sections/pascard.md` (PAS-01..PAS-21); locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`; all 12 FC00–FC07
   pascard examples; Phase 8 authority HTML (PasCard sections extracted);
   CU-005 and CU-123 pascard artifacts (precedents).
4. `grep -rn "StartsAtOrAfter\|StartsAfter\|EndsBefore\|EndsAt\|Validity\."`
   over FC examples + fixture → only StartsAtOrAfter/StartsAfter evidenced
   (no upper-bound predicate) ✓
5. `grep -rn " > \| >= \| < \| <= "` over FC examples + fixture → only `>=`
   at FC03 port.pascard:6 ✓
6. `sed -n '60,95p' …/plutus-tx-constraints/src/Ledger/Tx/Constraints/
   ValidityInterval.hs` (pinned corpus checkout) → `lessThan` at :78-82,
   exclusive upper `[-∞,a)`; `from` at :73-76, inclusive lower `[a,+∞]` ✓
7. `head -3 …/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` → Apache-2.0 ✓
8. `_build/install/default/bin/pascard parse <artifact>` → EXIT=0,
   `name: PlutusAppsUseCaseAuction` / `params: [Context]` / `body: [case]` ✓
9. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git diff --stat
   2c2700dcc…HEAD -- src/pascard` → empty; binary mtime Sep 14 08:44 >
   src/pascard last change 2026-09-13 23:49 ✓
10. Header-date consistency grep across CU-123/CU-136/CU-149 pascard headers
    and CU-123 SOURCE.md → wave-wide 2026-09-24/2026-09-26 pattern (O-4) ✓

## 9. Verdict

**ACCEPT** — zero blocking findings in classes 1-6; four non-blocking
observations (O-1 snake_case fields vs PAS-14, adjudicated by accepted-wave
precedent; O-2 `ValuePaidToAtLeast(·,0)` semantics unpinned, disclosed by the
lane; O-3 Payout-leg weakening label; O-4 header/SOURCE.md date convention) —
all record-only, routed to the controller, none requiring a change to this
artifact as a condition of acceptance. Recordable coverage state: plain
**`accepted`** (route parses clean, exit 0). Revise rounds consumed: 0 of 2.
