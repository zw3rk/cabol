# Senior re-review (W2 round 2, FINAL) — CU-012-cardano-foundation-template-crowdfund-sc × pascard

**VERDICT: ACCEPT** — coverage to be recorded **accepted-pending-route** (a6_confirmed:
true; parse_clean_confirmed: false). Every round-1 blocking correction is applied —
three exactly as prescribed, one in a differently-spelled but strictly-better form
(weighed and approved, §3/F-1.1) — and all six rubric classes pass on the revised
bytes. This is round 2 of at most 2 (campaign plan L-5); the artifact passes, so no
third round is needed and none is possible.

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); reviewer never the author (this artifact's lane: w2-cu-012-pascard)
  and not the round-1 reviewer instance
- date: 2026-09-26
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified ancestor of HEAD by me; `git diff --stat HEAD <base> -- src/pascard/` is
  empty — 0 lines — so the parser at the pin is the parser I ran)
- review round: W2 r2 (campaign plan L-5, final round; rubric:
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`)
- artifact reviewed:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard`
  sha256 `1105be2e317d7e271fd9b99e105c50f040628d1613d8817734cd225724431b89`
  (re-hashed by me; matches the recorded digest in the ask and in coverage.jsonl)
- round-1 dossier: `reviews/w2-r1/CU-012-cardano-foundation-template-crowdfund-sc-pascard/REVIEW.md`
  (sha256 `d7f3c3f2…650b1`, read in full; its SHA256SUMS pins the as-then-reviewed
  artifact `a37f809f…885e53` — I recovered those exact bytes from git commit
  908fdbacc and diffed them against the revision, §3)
- source of record: `crowdfund/fullstack/scalus/Crowdfunding.scala` @
  cardano-foundation/cardano-templates `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  sha256 `b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1`
  (re-hashed by me from the local corpus pin, matches; read IN FULL, 817 lines)

## 1. Verdict summary against the six rubric classes (re-scored on the revised bytes)

| Class | Result | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **pass** | Datum record now preserves source field order AND Constr-0 arity 6; donation-UTxO spend class recorded; net acceptance relation accurate; every kept/dropped source leg re-traced by me (§4) |
| 2 Surface legality (blocking) | **pass** | Every form register-confirmed by me this round (§2); the one disclosed novel composition (`Datum.totalSum >= Datum.goal`, :123) remains sanctioned per the round-1 O-1 judgment, which I independently re-grounded |
| 3 Idiomaticity (quality) | **pass** | F-2 fixed: camelCase `totalSum`/`donationPolicyId` per PAS-14 and the accepted CU-040/CU-154 convention (CU-040 precedent re-verified by me at its :82-86); layout/punctuation exactly PAS-06/FC05/FC06 |
| 4 Honesty (blocking) | **pass** | The false "strictly weaker on every branch" sentence is replaced by the accurate weaker/stronger/neither trichotomy in header AND LIMITATIONS; the correction itself is disclosed (LIMITATIONS pascard :78 "was omitted pre-review"); no fabrication found — every claim spot-checked against the source held |
| 5 License/provenance (blocking) | **pass** | F-3 fixed: lane `w2-cu-012-pascard` = coverage.jsonl; date 2026-09-26 consistent across header/SOURCE.md/VERIFICATION.md/ledger; all other A1 fields re-verified (§5) |
| 6 Parse evidence (blocking) | **pass** | VERIFICATION.md regenerated 2026-09-26; my independent reproduction is byte-identical (§6) |

## 2. Surface legality and the A6 determination (a6_confirmed: true)

Forms inventory of the revised body (`….pascard:101-132`), each confirmed by me this
round against the register files (not only via the style guide's quotations):

- `(** … *)` provenance header with all A1 fields — PAS-02 ✓.
- Shell: `program …;` (:101) / `params Context` (:102) / `purpose spending` (:103) /
  two `type` decls (:104-112) / `begin … end.` (:113-132) — exactly PAS-17 shell 2
  (params-before-purpose, no era clause) ✓.
- `type CampaignDatum record … end;` with six fields, types `Integer` and
  `PaymentKeyHash` only — PAS-04 ("Field types in evidence are `PaymentKeyHash` and
  `Integer` only"), register-confirmed FC01-claim:3-6, FC05:4-9, FC06:4-9 (all read
  by me this round) ✓.
- `type CrowdfundAction = (Create, Donate, Withdraw, Reclaim);` — PAS-04,
  FC05:13/FC06:14; constructor order = source order (Crowdfunding.scala:76-129) =
  wire positions Constr 0/1/2/3 (PAS-18) ✓.
- `case Context.Redeemer of` with bare labels; non-final branches close `end;`
  (:117,:120,:126), final branch bare `end` (:130), case bare `end` (:131) —
  PAS-06, FC05:15-26/FC06:16-27 exactly ✓.
- `require` guards each ending `;`, final bare `accept` with no semicolon — PAS-07,
  FC01-claim:8-10 ✓.
- `require Context.Validity.StartsAfter(Datum.deadline);` (:122,:128) — verbatim
  FC06:23 (read by me); the Scalus `isEntirelyAfter` → `StartsAfter` strict mapping
  was grounded by round 1 in the corpus-vendored Scalus definition plus the unit's
  own off-chain driver (`CrowdfundingEmulatorTest.scala:462` schedules withdraw at
  `validFrom(deadline + 1000)`) — inherited, consistent with the source I read
  (:444, :518).
- `require Context.Tx.SignedBy(Datum.recipient);` (:124) — FC01-claim:8 form ✓.
- `require Datum.totalSum >= Datum.goal;` (:123) — the one novel composition,
  disclosed in the header (:36-41) and LIMITATIONS lane-uncertainty 1. Round 1's O-1
  sanction judgment stands and I re-grounded it independently: (i) PAS-15(11)'s
  never-write list is `+ - * div mod and or xor not in` — `>=` is expressly carved
  out, "only comparison `>=` is evidenced (FC03:6)", no operand restriction (style
  guide :365; FC03:6 read by me); (ii) Integer datum-field operands inside require
  guards are register forms (FC01-claim:9, FC05:19, FC06:23); (iii) the composition
  adds no keyword, no foreign form, no dossier-only construct, and preserves the
  source's defining goal gate verbatim (`currentDatum.totalSum >= currentDatum.goal`,
  Crowdfunding.scala:450 — read by me). The field rename `total_sum`→`totalSum` does
  not touch this analysis (same operand category, same operator). My grep of every
  campaign pascard body confirms :123 remains the only infix `>=` in a body — the
  confirmation stays an on-record reviewer judgment, with the header disclosure
  intact. The pre-lock route has no production for it (fails `PASC-P5-E010` at the
  `Datum` requirement), which is exactly the pending-route situation A6 exists for;
  rubric §5 forbids weakening the artifact to satisfy a pre-lock route.
- No `reject`, no `if`, no loops, no invented modules, no pseudo-imports, no embedded
  UPLC — A7 clean (artifact read in full).

**A6:** every locked-surface form the artifact uses is authority-sanctioned and the
parse failure is reproduced and logged (§6) → a6_confirmed **true**; the artifact is
eligible for **accepted-pending-route**.

## 3. Round-1 corrections — verification of each

I recovered the round-1-reviewed bytes (`git show 908fdbacc:<path>` → sha256
`a37f809f…885e53`, matching the r1 dossier pin) and diffed them against the revised
artifact. The diff contains ONLY the round-1 corrections (plus the optional O-2
polish); no unrelated change. Item by item:

### F-1.1 (restore the sixth datum field) — APPLIED (spelling variant, weighed and approved)

Prescribed: add `donation_policy_id: PaymentKeyHash;` after `withdrawn`, disclosed as
a nominal byte-hash coarsening, never dereferenced. Applied: `donationPolicyId:
PaymentKeyHash;` at `….pascard:110`, after `withdrawn` (:109), exactly where the
source declares it (Crowdfunding.scala:39). The revise lane chose the source-exact
camelCase spelling over the review's snake_case suggestion — correctly: round 1's own
F-2 mandates PAS-14's "no snake_case identifiers" law and names CU-040's accepted
camelCase fields (`recoveryKey`, `waitTime`, `finalizationDeadline`) as the
convention; I re-verified those at CU-040 pascard :82-86. The chosen spelling also
preserves the source field name byte-for-byte. This is the differently-but-equivalent
case the ask names; I weigh it as strictly better, not a defect. The header
disclosure (:72-85) records the arity-6 restoration, the coarsening rationale (a
PolicyId is a 28-byte script hash; PAS-04 evidences no other byte-string field type),
the never-dereferenced posture, and the CU-040 field-position precedent — all as
prescribed. Record field order now matches the source exactly (source :33-40 vs
artifact :105-110): totalSum, goal, recipient, deadline, withdrawn, donationPolicyId.
Consequence from round 1 fully retired: a real campaign datum (six fields, fixed by
the source's own create path :752-759 — re-read by me) now matches the record's
Constr-0 arity 6, so the exact-arity datum guard no longer rejects every real
campaign spend on shape.

### F-1.2 (donation-UTxO spend-class limitation) — APPLIED exactly

Header :64-70: "stronger on the donation-UTxO spend class (a 2-field DonationDatum
spend, source-accepted when the spent input is membership-listed,
:317-322/:356-361, fails the CampaignDatum decode here)". LIMITATIONS.md pascard :87
carries the full entry naming DonationDatum (:60-64), the Withdraw/Reclaim redeemer
case, the 6-field decode failure, and both source citations. I verified every cited
line against the source: DonationDatum is 2 fields (:60-64); the source accepts
membership-listed donation-UTxO spends at :317-322 (Withdraw else-branch) and
:356-361 (Reclaim else-branch).

### F-1.3 (net acceptance relation restated) — APPLIED exactly

Header :63-70: "weaker on every campaign-UTxO branch (Create, Donate, Withdraw,
Reclaim - fail-open on the dropped legs; each kept require is a conjunct of the
source's own branch condition), stronger on the donation-UTxO spend class (…);
neither weaker nor stronger overall." LIMITATIONS.md pascard :88 mirrors it. This is
the prescribed PAS-19 trichotomy, word-for-word in substance. The round-1 false
sentence ("strictly weaker on every branch … no branch is stronger") is gone from
both files.

### F-1.4 (input-side campaign-NFT guards cited) — APPLIED exactly

Header :53-54 now cites "the input-side campaign-NFT presence guards (:304/:343,
helper :612-618)" immediately beside "the continuation-side NFT-preservation checks
(:505, :605)". LIMITATIONS.md pascard :76 also names them. Source-verified: :304 and
:343 call `verifyCampaignNftPresent`; the helper body is :612-618; continuation-side
calls are :505 and :605.

### F-2 (`total_sum` → `totalSum`) — APPLIED exactly

Declaration :105 (`totalSum: Integer;`), use site :123 (`require Datum.totalSum >=
Datum.goal;`), and the header prose (:37) all renamed. My grep of the revised
artifact for `total_sum` / `donation_policy_id` / "snake" returns nothing (exit 1).

### F-3 (lane id + translation date) — APPLIED exactly

Header :12 `lane: w2-cu-012-pascard` — matches the coverage.jsonl pascard row
(`"lane": "w2-cu-012-pascard"`, read by me). Header :11 `date: 2026-09-26` —
consistent with SOURCE.md ("Translation date: 2026-09-26"), VERIFICATION.md
(regenerated 2026-09-26), and the coverage row (`"date": "2026-09-26"`).

### Non-blocking observations from round 1

- O-1 (keep the disclosed `>=` line): honored — :123 retained with the disclosure.
- O-2 (optional polish of the Donate sentence): taken — the header now reads "Donate
  keeps no fence on this surface (its only source fence is the unexpressible
  upper-bound mirror named below) and Reclaim carries only the deadline fence named
  above" (:47-50). An improvement; no bearing on the verdict.
- O-3 (sibling-citation hygiene): unchanged; still informational only — the
  load-bearing sanctions (PAS-04, PAS-15(11), PAS-16, PAS-17 shell 2, FC06:23) stand
  independently of the same-wave sibling citations.

## 4. Fidelity re-audit (class 1) — source legs re-traced on the revised bytes

Read in full by me this round: `Crowdfunding.scala` (817 lines; sha256 re-verified).
Spend entry (`spend`, :255-364) against the revised artifact:

- Create-as-spend fails unconditionally in the source (:363-364); the branch is kept
  for its wire position and accepts — recorded deviation (header :44-46, LIMITATIONS
  :72), the only available posture with no reject statement (PAS-15(4)/PAS-19). ✓
- Donate legs (:262-283, :367-431): all dropped, bare accept — recorded (LIMITATIONS
  :73; the `isEntirelyBefore` upper-bound gap :376-379 named at :74; the
  MintsExactlyOne non-approximation correctly argued at :77). ✓
- Withdraw kept legs: fence :444 → StartsAfter (:122) ✓; goal gate :450 → :123 ✓
  (kept, disclosed); recipient signature :456 → :124 ✓. Dropped legs :461/:464-467/
  :470-478/:481/:484-505 recorded (LIMITATIONS :76, now including the input-side NFT
  guards :304/:343/:612-618). ✓
- Reclaim kept fence :518 → :128 ✓; dropped `<` gate :524 recorded with the correct
  reason (only `>=` evidenced, PAS-15(11); LIMITATIONS :75). ✓
- Mint entry (:674-776), DonationMintingPolicy (:143-245), blake2b_256 (:714),
  off-chain scaffolding (:784-817) — recorded as scope/capability gaps (header
  :88-98, LIMITATIONS :82-86); one program per file (PAS-01), purpose never swapped
  (A9). ✓
- `withdrawn` declared-but-unread, `PosixTime → Integer`, `PubKeyHash →
  PaymentKeyHash` and `PolicyId → PaymentKeyHash` coarsenings, inline-datum
  absorption (:184-186), dropped error strings — all recorded (header :72-87,
  LIMITATIONS :78-81). ✓
- The enum's Create-payload fields and all other redeemer payloads unread — recorded
  (LIMITATIONS :85, PAS-13). ✓

All header/LIMITATIONS source citations I spot-checked (:33-40, :60-64, :143-245,
:184-186, :304, :317-322, :343, :356-361, :363-364, :376-379, :444, :450, :456,
:461, :464-467, :470-478, :481, :484-505, :505, :518, :524, :605, :612-618,
:674-776, :714, :752-759, :784-817) are accurate against the source as read by me.

## 5. License/provenance re-verification (class 5)

- unit-id/corpus-row: CU-012…/CC-0012 — consistent with SOURCE.md and the ledger. ✓
- repo + pin + path: verified against the local corpus pin (file exists at the pinned
  path). ✓
- source sha256: re-hashed by me — `b5e1b0d1…d5155b1` — matches header/SOURCE.md. ✓
- license MIT: pinned repo `LICENSE` re-hashed by me (`8e789817…f678f`, matches the
  r1 pin) and re-read — "MIT License, Copyright (c) 2025 Cardano Foundation". (The
  blueprint metadata strings `license = Some("Apache-2.0")` at Crowdfunding.scala:794
  and :811 — seen by me in the full read — are compiled-contract blueprint fields,
  not the repo license; no action, concurring with round 1.)
- purpose spending: never swapped; the two mint surfaces recorded as gaps. ✓
- base-commit: `git merge-base --is-ancestor` true; `src/pascard/` identical between
  base and HEAD (diff --stat empty). ✓
- date/lane: §3/F-3. ✓
- `reviewer: queued`: correct — review-log.jsonl holds exactly one CU-012 pascard
  row (the W2-r1 REVISE, line 275); the controller fills the field only after ACCEPT
  (PAS-21(1)). ✓

## 6. Parse evidence (class 6) — my own reproduction

Run by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.pascard:123:13: error: [PASC-P5-E010] unknown v2 requirement "Datum"
EXIT=1
```

Byte-identical to VERIFICATION.md's pascard record (regenerated 2026-09-26: exit 1,
`parse-rejected-route-prelock`, same first diagnostic) and to the coverage.jsonl
row's `diagnostic`/`parse_exit` fields. The parser accepted the shell, both type
declarations (now including the sixth field), the case dispatch, and the
StartsAfter/SignedBy lines, failing only on the disclosed line :123 — consistent
with the sanction analysis (§2). parse_clean_confirmed: **false** (exit 1 on
sanctioned forms — the A6 case, not a defect).

## 7. Findings

None. Zero findings in all six classes on the revised bytes.

## 8. Checks run (all executed in this session)

1. `shasum -a 256 <artifact>` → `1105be2e…431b89` — matches the ask's recorded
   digest and the coverage.jsonl `artifact_sha256`.
2. `git show 908fdbacc:<artifact> | shasum -a 256` → `a37f809f…885e53` — matches the
   r1 dossier pin; `git diff 908fdbacc HEAD -- <artifact>` → only the round-1
   corrections (§3).
3. `shasum -a 256 …/cardano-templates/cbc86fc5d5a2/crowdfund/fullstack/scalus/Crowdfunding.scala`
   → `b5e1b0d1…d5155b1` — matches header/SOURCE.md; source read IN FULL (817 lines).
4. `shasum -a 256 …/cbc86fc5d5a2/LICENSE` → `8e789817…f678f` (matches r1 pin);
   first lines re-read: MIT License, (c) 2025 Cardano Foundation.
5. `_build/install/default/bin/pascard parse <artifact>` (cwd `…/cabol`) → exit 1,
   diagnostic `…pascard:123:13: error: [PASC-P5-E010] unknown v2 requirement "Datum"`
   — byte-identical to VERIFICATION.md and the coverage row.
6. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true;
   `git diff --stat HEAD 2c2700dcc… -- src/pascard/` → empty (parser at pin = HEAD).
7. `grep` revised artifact for `total_sum` / `donation_policy_id` / `snake` → no
   matches (exit 1) — F-2 fully applied.
8. `grep "require .*>=" / "require(.*>="` over all campaign `*.pascard` → only the
   revised CU-012 :123 in a body — O-1 context unchanged.
9. coverage.jsonl CU-012 pascard row read (lane `w2-cu-012-pascard`, date
   2026-09-26, artifact sha, diagnostic, revision `w2-r1-revise (2026-09-26)`);
   review-log.jsonl → exactly one CU-012 pascard row (W2-r1 REVISE, line 275).
10. Style authorities read by me this round: `sections/pascard.md` (full), locked
    fixture `test/family/locked_fc01/family_vesting_claim.pascard` (full), and the
    load-bearing route-register files FC01-claim, FC03-port, FC05-vault, FC06-port
    (all full) — every body form register-confirmed (§2). CU-040 pascard :78-90 read
    (camelCase field precedent `recoveryKey`/`waitTime`/`finalizationDeadline` at
    :82-86).
11. Round-1 dossier REVIEW.md read in full; its SHA256SUMS read (pins used in
    checks 2-4).

## 9. What I did NOT check

- The other four language artifacts of this unit (out of scope — one artifact per
  review; their LIMITATIONS sections appear in the assembled file only as claims and
  were credited as proof of nothing).
- FC00/FC02/FC04/FC07 example files and the Phase 8 HTML authority: not re-read this
  round — no artifact form depends on them beyond what the style guide quotes
  verbatim (PAS-01/03/08/11) and what round 1 verified in full; the forms I did rely
  on were register-confirmed against the files listed in check 10.
- The Aiken sibling source (`crowdfund.ak`) — the header's CU-011 enum-shift note is
  informational and consistent with the r1 record.
- Compiler sources (`surface_bridge.ml`/`surface_resolve.ml`/`canonical_v2.ml`/
  `family_fc_residual.ml`): not re-read this round; relied on for the route-failure
  mechanism only, which my own parse reproduction (check 5) demonstrates directly.
  Round 1 read them in full and pinned their hashes.
- Post-lock route behavior (no such route exists; the artifact is pending-route per
  A6). No compilation, no evaluation, no corpus code executed (corpus is read-only).
  No `dune build`/`make` run, per instruction.
- The translator's self-report (not in the repo; per bias control, never requested).

## 10. Verdict

**ACCEPT** — record coverage as **accepted-pending-route**: all round-1 corrections
applied (F-1.1 via the strictly-better source-exact camelCase spelling; F-1.2/F-1.3/
F-1.4/F-2/F-3 exactly), all six rubric classes pass, a6_confirmed true (every form
authority-sanctioned; the pre-lock parse failure reproduced and logged in §6 and in
VERIFICATION.md). The controller fills `reviewer:` and the coverage row per A11/A12.
This is the final round for this artifact (L-5): closed by acceptance.
