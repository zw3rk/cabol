# Senior review — CU-214-reward-governance-votes x pascard (W5, round 1)

**Verdict: ACCEPT** (a6_confirmed: true; the artifact parses clean on today's route with
every form authority-sanctioned — record plain `accepted`, not accepted-pending-route,
matching the CU-143 r1 disposition this round for the same shell)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Date:** 2026-09-29. **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Wave/round:** W5 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.pascard`
  (sha256 `d1424ae9ae3ffe04088ce8a317547843e26de41e68e6160ecd31f50bd7e3fb2e` — re-verified this session, matches the ask).
- **Corpus row:** CC-0214 (Reward governance votes), Governance / voting rewards, MIT
  (row data per the review ask; upstream `LICENSE` read this session — "MIT License,
  Copyright (c) 2026 Harmonic Laboratories LTD").
- **Source of record:** `HarmonicLabs/reward-gov-votes@84b7c677d4c7e31f06b0f7010519b2c656addcb2`,
  `src/index.pebble`, read IN FULL this session (25 lines); sha256 re-verified:
  `6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00` (matches the ask).

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
classes). Bias control: the translator's self-report was not in the repo and was not
requested or reconstructed; the controller-assembled SOURCE.md / LIMITATIONS.md /
VERIFICATION.md were audited against reality and credited as claims only — every
credited fact below was re-derived in this session.

---

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (`src/index.pebble`, all 25 lines read) vs artifact:

| Source element | Source line | Artifact disposition | Recorded? |
|---|---|---|---|
| param `govActionId: TxOutRef` | :4 | not carried — its only consumer is the gapped vote lookup | header :28-31; LIMITATIONS pascard ¶"govActionId" |
| param `expiry: int` | :5 | relocated to datum field `expiry: Integer`, consumed by `StartsAfter` | header :26-28; LIMITATIONS pascard ¶"params expiry/ownerPkh relocate" |
| param `ownerPkh: PubKeyHash` | :6 | relocated to datum field `ownerPkh: PaymentKeyHash`, decode-only | same |
| `rewardVote` datum presence + Voter shape (`optionalDatum: Some{ value: expectedVoter as Voter }`) | :9-12 | subsumed by the reject-all gate; single declared record is the datum shape (CU-112 pattern) | header :16-25, :32-36; LIMITATIONS pascard ¶¶2, 8 |
| `rewardVote` vote lookup `tx.votes.lookup(expectedVoter)!.lookup(this.govActionId)` + assert | :14-15 | inexpressible (verified, see class 2); arm fails closed via `require Context.Tx.SignedBy(unclaimable)` — no key can satisfy a 56-zero hash signature; disclosed liveness loss (source-valid voting claims reject too) | header :37-55; LIMITATIONS pascard ¶1 |
| `recoverExpired` time fence `tx.validityInterval.from.boundary.finite() > this.expiry` (strict) | :21 | `require Context.Validity.StartsAfter(Datum.expiry)` — strict spelling; raw-vs-effective divergence disclosed (one-tick fail-open on an OPEN lower bound at exactly expiry; non-finite bounds reject on both sides) | header :56-68; LIMITATIONS pascard ¶"raw-vs-effective" |
| `recoverExpired` exactly-one-output `tx.outputs.length() === 1` | :22 | dropped — no output counting on this surface | LIMITATIONS pascard ¶3 |
| `recoverExpired` owner destination `tx.outputs[0].address.payment.hash() === this.ownerPkh` | :23 | dropped — no output/address accessor; `ValuePaidToAtLeast` deliberately not repurposed (source binds no amount; fabricated minimum would swap the policy — the CU-211 rule, verified present in CU-211's header); recover residual fail-open in its output class after expiry | LIMITATIONS pascard ¶¶4-5 |
| redeemer ABI `rewardVote = Constr(0,[])`, `recoverExpired = Constr(1,[])` | README.md:47-50 (verified) | `type RewardVoteAction = (RewardVote, RecoverExpired);` preserves both wire positions in source order | header :9-15 (PAS-18) |
| assert message strings ("missing vote" etc.) | :15,:21,:22,:23 | dropped — no reject-with-message on this surface (PAS-15(4)); non-policy diagnostics | CU-112 accepted precedent |

- No silent simplification found: every dropped or altered leg has both a header
  disclosure and a LIMITATIONS pascard entry. The net acceptance relation sentence
  required by PAS-19 is present (LIMITATIONS pascard final ¶: "neither weaker nor
  stronger" with the per-arm decomposition) and is accurate under my own analysis:
  rewardVote accepts nothing (strictly stronger); recoverExpired is weaker on the
  dropped output legs and the one-tick open-bound class, stronger on the datum class
  it decodes (source recoverExpired is datum-agnostic at :19; the artifact demands the
  relocated three-field record).
- Purpose preserved: source is a `spend` validator (index.pebble:8,18) → `purpose
  spending` (artifact :103, header :95). No dual-purpose swap involved.
- The pebble raw-bound claim behind the disclosed time divergence is INDEPENDENTLY
  VERIFIED this session in the corpus's own pebble checkout
  (`repositories/HarmonicLabs/pebble/9f1ee2edb7d8/packages/pebble/src/compiler/TirCompiler/expressify/expressifyVars.ts:730`:
  "ExtendedInteger.finite() asserts Finite and returns int"; the lowering at :745-770
  returns the constructor's raw field on the Finite arm and a `TirFailExpr` on the
  wildcard arm — raw `n`, isInclusive ignored, non-finite fails). The lane recorded
  (uncertainty 2) that it had cited this reading from the CU-211/212 sibling rather
  than re-verifying; the reading holds.

## Class 2 — Surface legality (blocking): PASS

The artifact is a route-register (PAS-17 shell 2) artifact — the register that is
expected to parse on today's route, and it does (class 6). Every form sanctioned:

- Shell: `program RewardGovernanceVotes;` / `params Context` / `purpose spending` /
  `const` / two `type` declarations / `begin … end.` — exactly PAS-17(2)
  (`sections/pascard.md:441-446`), anchored on pilot CU-019/029/041/112; CU-019
  (`.pascard:37-45`, read this session) is the identical shell with the identical
  const; CU-112 (`.pascard:45-56`, read) is shell 2 with the datum record; the
  same-round CU-143 pascard (ACCEPT, see below) is the identical params+purpose+const
  +enum arrangement. const+type coexistence in one shell-2 file is attested across
  accepted prior waves (CU-021/CU-039/CU-061 W1; CU-007/CU-106/CU-205/CU-210 W2;
  CU-131 W3; CU-103/CU-145/CU-157 W4 — verified by grep over the corpus set).
- `const unclaimable: PaymentKeyHash = "<56 hex>";` — PAS-08 typed-const form; the
  literal is byte-identical to CU-019:40's sanctioned 56-zero instantiation
  placeholder (diff run: IDENTICAL; length 56 hex chars re-counted), which is
  PAS-21(3)'s DO example.
- `type RewardVoteDatum record … end;` multi-line (FC01-claim:3-6 form, PAS-04);
  field types `PaymentKeyHash`/`Integer` only — the two evidenced field types
  (PAS-04, PAS-15(10)).
- `type RewardVoteAction = (RewardVote, RecoverExpired);` (FC05:13 / FC06:14 form,
  PAS-04; wire order per PAS-18 — verified against README.md:47-50 and drivers).
- `case Context.Redeemer of` dispatch with bare constructor labels and per-branch
  `begin … end` — FC05:15-26 form; punctuation exact per PAS-06: non-final branch
  `end;` (artifact :116), final branch bare `end` (:120), case bare `end` (:121),
  program `end.` (:122). Exhaustive over the declared enum, no otherwise branch.
- `require Context.Tx.SignedBy(<declared const>);` — PAS-08 route-register form.
- `require Context.Validity.StartsAfter(Datum.expiry);` — FC06:23 form (PAS-10
  strict); the source's own `>` (index.pebble:21) selects the strict spelling.
- `Datum.<field>` implicit single-datum access — CU-112:53 / FC01-claim:8 form.
- `accept` bare, no semicolon (PAS-07). No `reject`, no if/then, no loops, no
  compound conditions, no era clause, no `uses` — nothing from PAS-15's gap list is
  written; the gaps are recorded instead (vote access, map lookup, output counting,
  output/address access, TxOutRef field type, Voter sum type, PosixTime).
- The header's "no votes accessor or map lookup on this surface" claim is verified
  three ways this session: (1) `grep -rin "vote"` over all 12 FC pascard examples +
  the locked fixture → zero matches; (2) the route's method resolution
  `src/pascard/surface_bridge.ml` (read :190-250) accepts exactly
  SignedBy / StartsAtOrAfter / StartsAfter / ValuePaidToAtLeast / Message / Sha256 /
  AuthoritySpent / MintsExactlyOne and errors `PASC-P5-E010 unknown canonical Context
  requirement` on anything else — no votes/map form exists; (3) the artifact parses
  clean with none invented.
- Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
  23 pascard mentions, checked): nothing in this pure route-register artifact
  (no casts, no locked-only forms) conflicts with it.
- No cross-language leakage: no Aiken/PlutusTx/opshin forms anywhere in the file.

## Class 3 — Idiomaticity (quality): PASS

- Reads exactly like the FC05/FC06 corpus register: case dispatch over a declared
  action enum, one `require` per line, bare final `accept`, provenance banner per
  PAS-02/FC06. Naming per PAS-14: program name `RewardGovernanceVotes` derived from
  the unit slug in PascalCase; PascalCase type names; lowercase-first fields and
  const; lowercase keywords.
- `expectedVoter` / `ownerPkh` camelCase fields are campaign-consistent, not a
  PAS-14 deviation: camelCase fields are attested in accepted prior-wave artifacts
  (grep survey this session — e.g. CU-210-helios-escrow `createdAt` /
  `cancelWindowEnd` / `cancelWindowStart` / `releaseDate`, W2-r2 ACCEPT;
  `waitTime`, `recoveryKey`, `orderAmount`, `startTimestamp` across the accepted
  W1–W4 set).
- Precedent consistency: the cited "CU-211/CU-143 arrangement" for the shell is real
  (CU-211 `.pascard` read: `params Context` / `purpose spending` shell; CU-143 same
  round, reviewed ACCEPT — see below). CU-211/212 are un-reviewed W5 siblings, but
  no load-bearing sanction rests on them: the shell is PAS-17(2), the placeholder
  const is PAS-21(3)/CU-019, the fail-closed posture is PAS-19(b), the relocation
  default is PAS-21(3) — all style-guide/pilot-anchored, independently verified here.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the controller-assembled companions and the artifact header
was audited; none overstated, none fabricated:

- VERIFICATION.md pascard (exit 0 / parsed-clean / `name: RewardGovernanceVotes`) —
  reproduced exactly this session (class 6).
- Header driver/repo citations, all verified by reading the pinned repo:
  `getAppliedValidator.ts:20-31` (params applied as `UPLCConst.data(govActionId.toData())`
  / `.int(expiry)` / `.byteString(pkh)` in declaration order); README.md:47-50
  endpoint table (`Constr(0,[])` / `Constr(1,[])`); README.md:39 (datum is the
  expected-voter `Voter`); README.md:50 (`tx.validityInterval.from > expiry`,
  exactly one output, owner destination); README.md:10,28 (pebble-cli 0.1.4 pin);
  `rewardVote.ts:14-17` and `wrongUserVote.ts:15-17` (DRepKeyHash voter keyed by
  `paymentCreds.hash`); `rewardVote.ts:40` / `wrongUserVote.ts:45` (funding datum
  `userVoter.toData()`); `rewardVote.ts:59` / `recoverExpired.ts:59` /
  `wrongUserVote.ts:64` (redeemers 0/1/0); `recoverExpired.ts:63`
  (`invalidBefore: posixToSlot(Date.now())`); `wrongUserVote.ts:68-78` (the failing
  wrong-voter probe); `fundContract.ts:40-46` (`voterFromCbor` maps tag "81" →
  DRepScript).
- The lane disclosed what it did NOT do: parse gate not run by the lane (controller
  ran it; reproduced here), pebble raw-bound reading cited from sibling precedent not
  re-verified against the pin (I re-verified it — it holds), Voter wire encoding not
  asserted (datum-class claims hold under any encoding since the relocated record
  shape differs from any Voter sum encoding — sound reasoning, re-derived here).
- LIMITATIONS.md pascard section: every entry audited above under class 1; the
  net-relation sentence is present and accurate; PAS-15 item citations are correct
  (15(3) variant types, 15(6) iteration/output counting, 15(10) field types,
  15(14) host-code effects, 15(15) explicitly flagged as new — the style guide's
  "or which new one" clause).

Minor imprecision noted (non-blocking, prose citation only, substance true): the
header cites "README.md:107 'should fail'" for the wrongUserVote probe; the phrase
"(should fail)" is at README.md:67 (project-structure comment) — :107 is the `bun`
run line for the same test. The claim itself is true and the artifact's fidelity
accounting does not rest on the line number.

## Class 5 — License/provenance (blocking): PASS

Artifact header (artifact :88-99) carries all required fields, all correct:
`unit-id: CU-214-reward-governance-votes`; `corpus-row: CC-0214`; `source-repo:
HarmonicLabs/reward-gov-votes`; `source-commit: 84b7c677d4c7…` (matches ask);
`source-path: src/index.pebble`; `source-sha256: 6871382b…a4a00` (re-verified);
`license: MIT` (upstream LICENSE read: MIT); `purpose: spending` (matches source);
`base-commit: 2c2700dcc…` (matches campaign pin); `date: 2026-09-29`; `lane:
w5-cu-214-pascard`; `reviewer: queued` — correct for a first-round artifact (no
earlier review round exists for this cell; per the ask, queued-plus-reviewer-id is
only for artifacts already through a round). SOURCE.md row data matches the header
and the ask on every field. No GPL/AGPL hygiene issue (MIT).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard records command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state
`parsed-clean`, diagnostic `name: RewardGovernanceVotes`. Reproduced this session
exactly as the ask prescribes:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes/CU-214-reward-governance-votes.pascard
name: RewardGovernanceVotes
params: [Context]
body: [case]
EXIT=0
```

First diagnostic line matches `name: RewardGovernanceVotes`; exit 0; parsed-clean.
No parse failure exists to log.

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned
(class 2, each form individually checked against the style guide's two registers,
the pilot/same-round precedents, and the route's own method resolution), and there
is no parse failure to reproduce (the route accepts the artifact — exit 0). Per the
verdict law, this is a plain `accepted` recording, not accepted-pending-route
(same disposition as the CU-143 pascard ACCEPT this round and CU-205/CU-210 W2-r2
for clean-parsing cells).

---

## Checks run (this session, this ask)

1. `shasum -a 256` of corpus source `src/index.pebble` → `6871382b…a4a00` (matches ask).
2. `shasum -a 256` of artifact → `d1424ae9…fb2e` (matches ask).
3. Corpus source `src/index.pebble` read in full (25 lines).
4. Parse gate reproduction: `_build/install/default/bin/pascard parse <artifact>` from
   `/Users/angerman/Projects/zw3rk/cabol` → exit 0, `name: RewardGovernanceVotes` /
   `params: [Context]` / `body: [case]`.
5. `grep -rin "vote"` over all 12 `examples/family/contracts/*/pascard/*.pascard` +
   `test/family/locked_fc01/family_vesting_claim.pascard` → zero matches (FC example
   count = 12, confirming the header's census base).
6. Read `src/pascard/surface_bridge.ml:190-250` — canonical Context requirement
   resolution (8 forms; everything else `PASC-P5-E010` error).
7. Read pinned-repo files: `README.md`, `src/offchain/getAppliedValidator.ts`,
   `src/offchain/emulated/{rewardVote,recoverExpired,wrongUserVote}.ts`,
   `src/offchain/fundContract.ts`, `LICENSE`.
8. Read pilot/sibling pascard artifacts: CU-019, CU-112, CU-005 (anchors), CU-143,
   CU-211, CU-212 (cited precedents); read `reviews/w5-r1/CU-143-…-pascard/REVIEW.md`
   verdict (ACCEPT) and prior-wave verdicts for CU-061 (W1-r2), CU-205/CU-210 (W2-r2),
   CU-103 (W4-r2), CU-145 (W4-r1) — all ACCEPT.
9. Const literal byte-diff CU-019 vs CU-214 → IDENTICAL; hex length 56 re-counted.
10. Precedent surveys: const+type shells and camelCase field naming across the corpus
    pascard set (grep), mapped to review rounds via the review dossiers.
11. Text hygiene: 0 tabs, 0 CRs in the artifact.
12. Pebble raw-bound verification: read `expressifyVars.ts:715-770` in the corpus
    pebble checkout @ 9f1ee2edb7d8.
13. Phase 8 authority checked for conflict (grep, 23 pascard mentions; none applies
    against this route-register artifact).

## What I did NOT check

- No dune/make builds (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard`
  existed and ran — nothing stale was encountered.
- No corpus code executed (forbidden); all corpus reads are static.
- The campaign ledgers (coverage.jsonl, review-log.jsonl, units.jsonl,
  catalogue-map.jsonl) were neither read for verdict input nor modified; `catalogue-map.jsonl`
  was not present at the path I probed, so the CC-0214 row data is taken from the ask
  itself (it matches SOURCE.md and the artifact header).
- The other four language cells of CU-214 (cabol/abas/karda/clog) — out of scope for
  this review; their VERIFICATION.md entries were not re-run (the karda/cardalog routes
  use `check`, per the ask, and only the pascard cell was assigned).
- The Voter wire encoding on-chain (buildooor `Voter.toData()` emission) — the lane
  also did not assert it; the datum-class claims were re-derived and hold under any
  Voter encoding because the relocated three-field record shape differs from any
  Voter sum encoding.
- Sibling artifacts CU-211/CU-212 have no review dossiers yet (un-reviewed W5
  siblings); they were used as corroboration only, never as sanction.

## Findings

None blocking. One minor note (recorded above, class 4): the header's
"README.md:107 'should fail'" citation should read README.md:67; substance true, no
correction required for acceptance.
