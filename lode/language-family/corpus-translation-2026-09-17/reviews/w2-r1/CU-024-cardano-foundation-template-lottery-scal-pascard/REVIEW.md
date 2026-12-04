# REVIEW — CU-024-cardano-foundation-template-lottery-scal × pascard

**VERDICT: ACCEPT** (W2 review round 1 of ≤2; all six rubric classes pass; zero
blocking findings; two non-blocking observations in §6)
**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(route register, PAS-17 shell 1, PAS-04/06/07/10/13/18; verified form-by-form in
§3), and the mechanical gate was reproduced and is logged: exit 0, diagnostic
identical to VERIFICATION.md (§7). No parse failure exists, so the A6 route-lag
caveat (rubric §5) is not engaged; coverage is plain **accepted** per the
verdict law (the route accepts). `a6_confirmed` asserts the substantive A6
conditions — sanction confirmed by authority, not by route acceptance; gate
evidence reproduced and logged — both discharged here.
**parse_clean_confirmed: true** — reproduced: exit 0, first diagnostic line
`name: CardanoFoundationTemplateLotteryScal`.

## 0. Reviewer identity (independent — not the author lane)

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Reviewer per the user's 2026-09-24 third review-provider
  substitution (CLAUDE.md). Campaign identity date per the ask: 2026-09-22;
  review executed 2026-09-26. W2 review round 1 (campaign plan T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  present: `git log --oneline -1 2c2700dcc…` →
  `2c2700dcc review(stage0): accept finite R4 exit correction`.
- Parse-gate binary ↔ baseline pin: `git diff --stat 2c2700dcc… HEAD --
  src/pascard` is **empty** (route source unchanged since the baseline pin);
  `_build/install/default/bin/pascard` is a symlink to
  `../../../default/src/pascard/pascard_main.exe` (present, dated Sep 13 23:07).
  Review ran at HEAD `908fdbacc` (the W2 authoring commit that landed the
  artifact). `dune build`/`make` forbidden by the ask and not run; the binary
  executed cleanly.
- Bias control: the translator's self-report is not in the repo and was not
  requested. SOURCE.md/LIMITATIONS.md were treated as claims under audit; none
  was credited as proof. Every claim I could test was tested (§4, §5).

## 1. Material under review (hashes verified by me)

- Artifact:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.pascard`
  `shasum -a 256` → `644b7f3e8d7e8d7be7abd626887826ec5ebc7f6138a5b18c762ae6dc130a97d9`
  — matches the ask's expected digest. Git: committed in `908fdbacc`,
  unmodified since (`git status --porcelain` on the unit directory: clean).
- Corpus source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/lottery/fullstack/scalus/LotteryValidator.scala`
  `shasum -a 256` → `11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3`
  — matches the header's `source-sha256` and the ask. Read in full (307 lines).
- Commit pin: the repo checkout's `.corpus-provenance.json` records
  `"commit_sha": "cbc86fc5d5a25daece94666a9e6f1c48368c1c72"` — matches header.
- License: the checkout's `LICENSE` file reads `MIT License … Copyright (c)
  2025 Cardano Foundation` — header `license: MIT` verified.
- Corpus row: `catalogue/tables/contract_catalogue.csv:25` /
  `contract_catalogue.jsonl:24` — CC-0024, "Cardano Foundation template —
  Lottery (Scalus)", use case Lottery — matches header `corpus-row: CC-0024`.
- W2 selection: `waves/W2-selection.md:73` lists
  `CU-024-cardano-foundation-template-lottery-scal`, category Lottery, license
  MIT, path `lottery/fullstack/scalus/LotteryValidator.scala` — consistent.

## 2. Class 1 — Fidelity (blocking): PASS

Source policy inventory (LotteryValidator.scala) traced line-by-line against
the artifact (.pascard:59-87) and the pascard section of LIMITATIONS.md
(:75-93). Every policy-bearing element is either rendered or recorded with an
accurate line citation:

**Rendered (semantics preserved):**
- Redeemer enum `Action` (:29-33) → `type LotteryAction = (RevealPlayerOne,
  RevealPlayerTwo, Lose, Timeout);` (.pascard:66). All four constructors kept
  in source declaration order (PAS-18 satisfied — no drops, no reorder, so
  Constr positions 0-3 are preserved on the wire). Constructor payloads
  (preimage, winnerOutputIdx) ride on the `Context.Redeemer.Sha256` predicate
  per the FC06 idiom (FC06 port.pascard:18); the payload-binding gap is
  recorded (LIMITATIONS :89, PAS-13).
- Datum `State` fields 1-3 (:16-18) → `LotteryDatum` record (.pascard:61-65)
  in source field order. `lotteryState` (:19) is the source record's LAST
  field, so omitting it shifts no kept field's position; the omission is
  recorded (LIMITATIONS :77; PAS-15(3) constructor-payload variant gap).
- sha2_256 preimage checks: source imports `Builtins.sha2_256` (:3) — the
  header's "sha2_256 IS SHA-256" claim (.pascard:30) is correct, hash family
  preserved, not substituted. Rendered guards:
  - RevealPlayerOne branch → `Sha256(Datum.player_one_secret)` (.pascard:70):
    matches BOTH source legs of that action (Empty :88-89; PlayerTwoRevealed
    :246-249) — both test `state.playerOneSecret`.
  - RevealPlayerTwo branch → `Sha256(Datum.player_two_secret)` (.pascard:74):
    matches both source legs (Empty :132-133; PlayerOneRevealed :192-193).
  - Lose branch → `Sha256(Datum.player_two_secret)` (.pascard:78): matches the
    PlayerOneRevealed leg's conceder check (:205-207).
  - Timeout branch → `Sha256(Datum.player_one_secret)` (.pascard:82): matches
    the PlayerOneRevealed leg's revealer check (:223-225).
- Timeout deadline fence: source `tx.validRange.isEntirelyAfter(state.
  revealDeadline)` (:227-230) → `require Context.Validity.StartsAfter(Datum.
  reveal_deadline);` (.pascard:83). I verified the strictness claim against
  the pinned corpus scalus checkout
  (`scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/
  cardano/onchain/plutus/v1/Contexts.scala:253-259`): for a finite lower
  bound, closed arm `time < fromTime`, open arm `time <= fromTime`, non-finite
  → `false` — i.e. the effective lower bound is STRICTLY after; `StartsAfter`
  is the faithful spelling (FC06:23 precedent; the same pinned mapping used by
  sibling CU-006's Settle leg, verified at CU-006 .pascard Settle branch).
  The lane's caveat that the ea3f939bdc3b checkout postdates the template's
  scalus 0.18.2 pin (build.sbt:6 — verified: `val scalusVersion = "0.18.2"`)
  is honestly disclosed (LIMITATIONS :93).

**Recorded as dropped (line citations in LIMITATIONS all verified accurate):**
- State-machine gating: too-early Lose/Timeout fail in Empty (:174-175),
  double-reveal fails (:188-189, :243-244) — unenforceable, fail-open,
  recorded :78.
- Reveal legs: exactly-one-continuation-output (:91-96, :136-141), inline
  datum (:100-103, :144-147), state-transition validation (:106-114,
  :150-158), unchanged secrets/deadline (:117-128, :161-172), preimage-length
  match (:108, :152), new-state signer check (:109-112, :153-156) — recorded
  :79-80, fail-open.
- Winning-reveal fences `isEntirelyBefore(revealDeadline)` (:196-199,
  :252-255): verified at Contexts.scala:264-265 that this reads the interval's
  UPPER bound (`self.to.boundType`) — no upper-bound predicate exists on this
  surface — recorded :81, fail-open.
- Winner parity `(len1+len2) mod 2 == 0` (:200-201, :256-257): no arithmetic
  (PAS-15(11)) — recorded :82, fail-open.
- Lose payout legs: indexed winner output + credential match (:210-215,
  :265-270), `getLovelace >= amount` (:216-219, :271-274), own-input lovelace
  (:77) — recorded :83, fail-open on the rendered leg.
- Timeout payout pin `paysAtLeast(tx, playerOnePkh, amount)` (:234-237,
  helper :299-305) — recorded :85, fail-open on the rendered leg.
- Mirrored PlayerTwoRevealed legs of Lose (:259-274, tests playerOneSecret)
  and Timeout (:276-293, tests playerTwoSecret): the artifact's guards test
  the opposite secret, so source-accepting mirrored-leg txs reject —
  fail-CLOSED, recorded :84/:86. I verified the direction: passing the
  mirrored leg would require `sha2_256(p1preimage) == playerTwoSecret`
  (resp. p2), infeasible absent a hash collision.
- Structural absorptions: redeemer/datum decode (:79-80), `findOwnInputOrFail`
  (:76-77), inline error strings ("Fraudulent attempt" :89, "Unlucky" :201,
  …; no reject statement, PAS-15(4)) — recorded :90.
- Type deviations: secrets typed `PaymentKeyHash` vs arbitrary-length
  ByteString (:11-12; ≥32-byte doc recommendation :62-65) — FC06 hashlock
  precedent (FC06:11 `hashlock: PaymentKeyHash` — verified), recorded :87;
  `revealDeadline: Integer` vs PosixTime (PAS-15(10)) — recorded :88.

**Net acceptance relation** (LIMITATIONS :91, "neither weaker nor stronger"):
independently re-derived and confirmed — reveal branches accept strictly more
(state-blindness + dropped guards); Lose/Timeout accept more on the rendered
PlayerOneRevealed legs but reject the source-accepting mirrored
PlayerTwoRevealed legs. The header states the same (.pascard:56). Honest and
accurate.

No policy-bearing literal, branch, operator, or state transition found missing,
altered, or inverted without a limitations entry. Purpose preserved: the source
of record is a single spending `Validator.spend` (:70-75); the artifact
declares `purpose: spending` (.pascard:9) — no swap (see §6 observation O2 re
the catalogue row's "Spending + minting" label).

## 3. Class 2 — Surface legality (blocking): PASS

Form-by-form against the two sanctioned registers (style guide
`sections/pascard.md`; locked fixture `test/family/locked_fc01/
family_vesting_claim.pascard`; FC00–FC07 examples):

- File shell: `program CardanoFoundationTemplateLotteryScal;` / `params
  Context` / two `type` declarations / `begin … end.` — exactly **PAS-17
  shell 1** (clauseless route register; no era clause, no purpose clause;
  purpose lives in the provenance header). Same shell as accepted sibling
  precedents CU-005/CU-017 (cited by PAS-17) and same-wave CU-006/CU-023
  (bodies read by me — both shell 1 with case dispatch).
- `type LotteryDatum record … end;` with field types `PaymentKeyHash` and
  `Integer` only — PAS-04 sanctioned (FC01 claim.pascard:3-6 form).
- `type LotteryAction = (…);` — PAS-04 enum form (FC06:14, FC05:13).
- `case Context.Redeemer of` with bare constructor labels, `begin … end`
  branches; punctuation exact: non-final branches close `end;`, final branch
  closes bare `end`, case closes bare `end`, program `end.` — PAS-06 form
  (FC05:15-26). Case is exhaustive over the declared enum (4/4).
- Guards: `require Context.Redeemer.Sha256(Datum.player_*_secret);` —
  PAS-13/FC06:18 sanctioned predicate; `require Context.Validity.StartsAfter(
  Datum.reveal_deadline);` — PAS-10/FC06:23 sanctioned strict fence; final
  bare `accept` with no semicolon per branch — PAS-07.
- Mechanical scan of the body (.pascard:59-87) for dossier-only or foreign
  forms (`reject`, `if/then/else`, loops, `function`/`procedure`, `unit/
  interface/implementation`, `mod`, infix `+`, `and/or/xor`, `PosixTime`,
  `Option`): **none found** (grep exit 1, no matches).
- No cross-language leakage, no pseudo-imports, no embedded UPLC (A7).

Route behavior is consistent with sanction: the artifact parses clean on the
current route (§7), as a route-register artifact is expected to (style guide
parse-gate note). Legality judged by sanction, not by route acceptance —
discharged by the form-by-form check above.

## 4. Class 3 — Idiomaticity (quality): PASS

- Naming (PAS-14): PascalCase program (`CardanoFoundationTemplateLotteryScal`,
  derived from the unit slug) and types (`LotteryDatum`, `LotteryAction`);
  lowercase keywords throughout; lowercase record fields. Multiword fields are
  snake_case (`player_one_secret`, `reveal_deadline`) — the dominant accepted
  campaign convention for multiword fields (survey across all campaign
  .pascard artifacts: `highest_bidder` ×5, `highest_bid` ×5, `end_time` ×3,
  `total_sum`, `to_receive`, `to_provide`; PAS-16's own DO example `lockUntil`
  appears ×2). PAS-14's snake_case DON'T is illustrated by a program-name
  example (`family_vesting_claim`); field-level snake_case is established
  campaign practice. Not a finding.
- Provenance header in the PAS-02 `(** … *)` form carrying all A1 fields plus
  a substantive strategy/fidelity note — the FC05/FC06 header convention
  extended per the campaign checklist.
- Structure reads like the FC05/FC06 canonical pair: enum dispatch + per-branch
  require guards + bare accept; Sha256 predicate per FC06; strict deadline
  fence per FC06's refund arm.
- Branch-leg choice (state-blind rendering of the PlayerOneRevealed legs for
  Lose/Timeout) is a PAS-19 rung-(a) expressible-subset call, disclosed in the
  header (.pascard:32-43) and in LIMITATIONS (:83-86, :93) with the
  alternatives a reviewer could prefer (common-core-only, maximal fail-closed
  conjunction) named explicitly. The choice is defensible: the maximal
  fail-closed conjunction (both secrets) would be unsatisfiable, and the
  common-core-only rendering would drop the preimage relation that IS
  expressible. PAS-19's required net-acceptance sentence is present
  (LIMITATIONS :91).

## 5. Class 4 — Honesty (blocking): PASS

Controller-assembled companions audited claim-by-claim; none credited as proof:

- **SOURCE.md**: row id, contract name, category, repo, pinned commit, source
  path, source sha256, license, base commit — all verified (§1). "Purpose
  (source): spending" for pascard — correct for the source of record.
- **LIMITATIONS.md (pascard section :75-93)**: every source line citation
  spot-verified against LotteryValidator.scala — :23-26 (state enum), :88-89,
  :132-133, :91-96, :100-103, :106-114, :150-158, :117-128, :161-172, :108,
  :152, :109-112, :153-156, :174-175, :188-189, :243-244, :196-199, :252-255,
  :200-201, :256-257, :203-207, :210-215, :216-219, :259-274, :221-225,
  :227-230, :234-237, :299-305, :276-293, :11-12, :62-65, :210/:265, :79-80,
  :76-77 — all accurate. Rule-id citations (PAS-04, PAS-13, PAS-15(3)/(4)/
  (10)/(11), PAS-16, PAS-19) verified against `sections/pascard.md`. The
  "first revealed state in source order … the legs the source's own comments
  narrate" claim (:93, header :34-35) verified: LotteryState declaration order
  is Empty, PlayerOneRevealed, PlayerTwoRevealed (:23-26), and the
  PlayerOneRevealed branch carries the narrative comment block (:178-185)
  while PlayerTwoRevealed says "This branch mirrors the one above" (:240).
  Lane uncertainties (:93) are honest disclosures, each verified where
  testable: FC06 is single-payload (FC06:18 `Claim(preimage)` — yes);
  build.sbt:6 pins scalus 0.18.2 (yes); the corpus scalus checkout used for
  the isEntirelyAfter reading postdates it (ea3f939bdc3b — yes).
- **VERIFICATION.md (pascard section :37-43)**: records command `dune exec
  pascard -- parse <artifact>` (executed via `_build/install/default/bin/
  pascard`), exit 0, mechanical state parsed-clean, diagnostic
  `name: CardanoFoundationTemplateLotteryScal | params: [Context] | body:
  [case]` — reproduced byte-for-byte by me (§7). The recorded command form
  matches HARNESS.md:22 (`dune exec pascard -- parse <file>`).
- **Artifact header prose (.pascard:15-56)**: every checkable claim verified —
  FC06 hashlock precedent for PaymentKeyHash-typed digests (FC06:11),
  constructor order claims, the isEntirelyAfter reduction (Contexts.scala),
  sibling shells (CU-006/CU-023 read), the acceptance-relation summary.

No overstated fidelity, no missing limitation I could identify, no fake
verification data. Nothing approaching a REJECT condition.

## 6. Class 5 — License/provenance (blocking): PASS

Header A1 fields (.pascard:2-13): unit-id ✓, corpus-row ✓, source-repo ✓,
source-commit ✓, source-path ✓, source-sha256 ✓ (verified), license MIT ✓
(verified against the checkout's LICENSE), purpose spending ✓, base-commit ✓
(verified in git history), date 2026-09-24, lane `w2-cu-0024-pascard`,
reviewer `queued` — correct for a first review round (PAS-21(1); the ask's own
rule). Lane id follows the wave convention `w2-cu-NNNN-pascard`, identical in
shape to same-wave sibling `w2-cu-0023-pascard` (verified).

Non-blocking observations (not findings against this artifact):
- **O1 — date label mismatch, wave-systematic:** the artifact header carries
  `date: 2026-09-24` while the controller-assembled SOURCE.md labels
  `2026-09-26` as "Translation date" (and VERIFICATION.md dates the W2
  authoring gate 2026-09-26). The same 09-24 header / 09-26 SOURCE.md pattern
  appears in siblings CU-006 and CU-023 (verified), so this is a controller
  assembly convention (lane authoring date vs controller gate date), not a
  defect of this artifact. Recorded for the controller's awareness.
- **O2 — catalogue purpose label:** the corpus catalogue row CC-0024 says
  "Script purpose: Spending + minting", but the pinned source of record
  contains only a spending validator, and the scalus template directory
  contains no minting policy (directory listing verified: LotteryValidator /
  LotteryContract / LotteryTransactions / tests only; the template's minting
  material lives in the separate Aiken variant `onchain/aiken/validators/
  lottery_creator.ak`, outside this unit's pinned path). The artifact's
  `purpose: spending` is correct for the source of record; no purpose swap.

## 7. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate (§5 above). Reproduced by me, the
exact check the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.pascard
name: CardanoFoundationTemplateLotteryScal
params: [Context]
body: [case]
EXIT=0
```

Exit 0; diagnostic identical to VERIFICATION.md :42. Mechanical state
**parsed-clean** confirmed. A6 determination: the artifact uses no
locked-surface-only forms (it is a route-register artifact), so there is no
route rejection to caveat; sanction was confirmed form-by-form against the
authorities (§3) rather than inferred from route acceptance, and the gate
evidence is reproduced and logged here. `a6_confirmed = true`; coverage may be
recorded as plain accepted (the route accepts).

## 8. Checks run (all executed by me this session, from the campaign root unless noted)

1. `shasum -a 256 <artifact>` → `644b7f3e…97d9` (matches ask).
2. `shasum -a 256 <corpus source>` → `11e89890…1bd3` (matches ask/header).
3. `git log --oneline -1 2c2700dcc…` → commit present
   (`review(stage0): accept finite R4 exit correction`).
4. `git diff --stat 2c2700dcc… HEAD -- src/pascard` → empty (route unchanged
   since baseline pin).
5. `_build/install/default/bin/pascard parse <artifact>` → exit 0, diagnostic
   as above.
6. Corpus catalogue grep: CC-0024 row (csv:25, jsonl:24) — name/category/repo
   consistent.
7. Checkout `LICENSE` head → MIT; `.corpus-provenance.json` → commit pin
   match.
8. Scalus semantics: `Contexts.scala:253-259` (isEntirelyAfter strict on the
   effective lower bound), `:264-265` (isEntirelyBefore reads the upper
   bound); `build.sbt:6` scalus 0.18.2.
9. Style authorities read: `sections/pascard.md` (PAS-01..PAS-21), locked
   fixture `family_vesting_claim.pascard`, FC00/FC01-claim/FC05-vault/FC06
   pascard examples; Phase 8 authority grepped (PaymentKeyHash/SignedBy/
   StartsAtOrAfter present; Sha256/StartsAfter sanction carried by FC06, read
   directly).
10. Sibling precedent reads: CU-006 and CU-023 pascard artifacts (shell 1,
    snake_case fields, StartsAfter mapping), CU-006/CU-023 SOURCE.md dates.
11. Convention survey: field-naming census across all campaign .pascard
    artifacts; forbidden-form scan of the artifact body.
12. `git status --porcelain` on the unit directory → clean (artifact
    unmodified since `908fdbacc`).

## 9. What I did NOT check

- I did not run any Scalus compiler or the corpus's own tests (corpus
  execution forbidden). Constructor-tag numbering (Constr 0-3 in declaration
  order) is accepted per the campaign's declaration-order precedent (CU-022
  discipline, disclosed by the lane at LIMITATIONS :93-adjacent and standard
  for Scalus `derives FromData` enums) — plausible, not independently
  re-derived from a Scalus build.
- I did not verify the other four languages' sections of SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md beyond what cross-checking required; this
  dossier scores the pascard artifact only.
- I did not run `dune build`/`make` (forbidden); the parse binary's freshness
  is established by the empty `git diff` on `src/pascard` since the baseline
  pin, not by a rebuild.
- I did not execute or validate the semantic behavior of the generated UPLC
  (no compiler run exists for this surface at the base pin; parse-level gate
  is the campaign's A5/A6 evidence standard).

## 10. Verdict

**ACCEPT.** Zero blocking findings in any of the six classes. The artifact is a
sanctioned, idiomatic, honest expressible-subset translation with an unusually
thorough limitations record; every limitation direction (fail-open vs
fail-closed) and the net acceptance relation I re-derived independently match
the recorded claims.
