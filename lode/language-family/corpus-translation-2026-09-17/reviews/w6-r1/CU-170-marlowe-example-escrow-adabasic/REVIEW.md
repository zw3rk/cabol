# Senior review — W6 round 1 — CU-170-marlowe-example-escrow × adabasic

**VERDICT: ACCEPT** (accepted-pending-route per A5/A6 — `a6_confirmed` = true;
every locked-surface form used is authority-sanctioned and the pre-lock parse
failure is reproduced and logged)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  fourth substitution direction (CLAUDE.md); date 2026-09-30; W6 review round 1
  (campaign plan T-21); campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.abas`
  (sha256 `0bc17457bc8be2b76ba7a91f1576da2a19545dbe30649e9035e951a69e219757`,
  re-verified this session — matches the ask).
- Corpus source of record: repo `marlowe-lang/marlowe-cardano`, commit
  `99f432d8ef9dbd1b52b7fa089254de15913b490f`, path
  `marlowe-cli/test/inline/role-based/cli/escrow.yaml`; local copy read IN FULL
  (233 lines); sha256 re-verified this session:
  `5efa64317554370e4d55758ca2d91406f2fa074d123978d5fa42541067cfdcfc` —
  matches the expected value in the ask.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law §2; A6 caveat §5). Bias control honored: no
  translator self-report requested or reconstructed; SOURCE.md/LIMITATIONS.md
  claims audited against reality, none credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

W6 framing honored: the source is a Marlowe contract definition (yaml
`Initialize` block) plus scenario drive, not a raw Plutus validator; fidelity
judged against the pinned Marlowe V1 semantics the artifact cites and the
declared subject (the contract definition, `escrow.yaml:41-136`).

Every policy-bearing element of the source is traceable in the artifact's
provenance banner with correct line references (each verified against the
local source this session):

| Source element | escrow.yaml lines (verified) | Artifact record |
|---|---|---|
| Role-token mint, 1 each buyer/seller/mediator | :25-32 | banner lines 15-17 |
| Four-stage nested when tree, all close on timeout | :41-136; timeouts :129/:131/:133/:135 (1929587625000/1961123625000/1992659625000/2024195625000) | banner 24-28, 73-79 |
| Stage-1 deposit 50000000 of ada `""`/`""` into seller's account by buyer role | :42-50 | banner 26-28; arm comment 103-106 |
| Buyer "Everything is alright" pinned 0 → close | :53-61 | banner 28-31 |
| Buyer "Report problem" pinned 1 → pay 50000000 seller acct → buyer acct | :62-69, :71-79 | banner 31-32 |
| Seller "Confirm problem" 1 / "Dispute problem" 0 | :82-90 / :91-98 | banner 33-34 |
| Mediator "Dismiss claim" 0 → pay 50000000 buyer acct → seller party; "Confirm problem" 1 | :101-119 / :120-128 | banner 34-37 |
| Scenario drive: deposit :164-177, buyer report :191-201, seller Withdraw :223, balance checks :142-231, wallets :7-21 | verified | banner 16-22 |
| Redeemer algebra | Types.hs:337-342, Scripts/Types.hs:85-90 | banner 41-57; arms 102/108/115 |

- No silent simplification: the artifact accepts nothing — every arm is an
  explicit `REJECT "…"` — so no source leg is silently weakened; the posture is
  ABA-22 rung (b) fail-closed with CU-017/CU-145/CU-169 precedent (CU-017
  `.abas:48,57,63,65` ladder cited by ABA-22 itself; CU-145 verified this
  session: same no-USES/no-DIM SELECT-CASE reject-all shape,
  `CU-145-…multisig-state-mach.abas:101-135`).
- Net acceptance relation stated in BOTH banner (lines 87-93: "accepts
  nothing … strictly stronger … must not be deployed in the source's place")
  and LIMITATIONS.md §adabasic line 35 — the ABA-22 sentence requirement.
- Purpose not swapped: `spending` matches the Marlowe input-application
  boundary (inputs are applied by spending the contract UTxO); recorded in
  LIMITATIONS line 42.
- Every gap class is recorded in LIMITATIONS.md §adabasic (lines 35-43):
  stage discrimination, redeemer payload binding, role-token authorization,
  the four timeout fences, value movement, the list/merkleization wrapper,
  off-chain plumbing. I found no source policy element that is missing from
  both the artifact and LIMITATIONS.

## Class 2 — Surface legality (blocking): PASS

Complete statement inventory of the artifact body (lines 95-128):
`CONTRACT FamilyMarloweEscrow`, `TARGET PlutusV3`, `VALIDATOR Escrow`,
`    SPENDING CONTEXT Ctx`, `SELECT CASE REDEEMER`, bare `CASE IDeposit` /
`CASE IChoice` / `CASE INotify` / `CASE ELSE`, apostrophe comments,
`REJECT "<quoted message>"`, `END SELECT`, `END VALIDATOR`, `END CONTRACT`.

- Each form sanctioned: `CONTRACT`/`TARGET PlutusV3`/`USES`* optional/
  `VALIDATOR` + `SPENDING CONTEXT Ctx`/comment form/`END VALIDATOR`/
  `END CONTRACT` by the locked fixture `test/family/locked_fc01/family_vesting_claim.abas:1-15`
  and ABA-01/03/04/18; `SELECT CASE REDEEMER` + bare CASE labels + `CASE ELSE`
  by LD-A4's supplemental example and ABA-12; `REJECT "…"` by ABA-06/LD-A4;
  reject-all ladder by ABA-22 (CU-017 DO). Absence of `USES`/`DIM` is legal
  (ABA-01 marks `USES`*; CU-141/142/145/146 precedent banners verified this
  session record the same no-USES/no-DIM posture with ABA-20 grounding).
- CASE labels `IDeposit`/`IChoice`/`INotify` are the pinned InputContent
  constructors themselves (`Types.hs:337-340`, verified) — the bare-label
  LD-A4 shape, same form as the accepted CU-145 labels
  (`ProposePayment`/`AddSignature`/…) and same-wave sibling CU-169
  (`Lend`/`Repay`). More faithful than CU-169's stand-ins, not less.
- No invented syntax, no cross-language leakage: mechanical sweep clean (no
  tabs, no `//`, no `(*`, no `*>`, no `%`-comments, no non-ASCII, no
  pre-lock `Cardano.` dotted TARGET, no WITH nesting, no MATCH/WHEN).
- Route behavior not treated as the legality test: the base-commit parse
  rejects at the locked `TARGET PlutusV3` — the A6 signature, see class 6.

## Class 3 — Idiomaticity (quality): PASS, three minor notes

- Reads like the campaign canonical (CU-017/CU-145/CU-169): banner →
  SELECT-CASE ladder → per-arm rationale comment → one REJECT per leg. Naming
  per ABA-17 (`FamilyMarloweEscrow`, `Escrow`, `Ctx`, uppercase keywords);
  layout four-space nesting, one statement per line (verified by inspection;
  indentation 4/8/12).
- Header uses lowercase keys (`' unit-id:` …), matching the accepted campaign
  convention (CU-017 `.abas:1-12`, CU-085/CU-103/CU-212 headers verified this
  session) rather than ABA-02's capitalized template spelling — consistent
  with precedent, no deviation.
- Lane id `w6-cu-0170-adabasic` matches the wave convention
  (`w2-cu-0212-adabasic`, `w4-cu-0085-adabasic`, `w4-cu-0103-adabasic`,
  sibling `w6-cu-0169-adabasic` verified).

Minor notes (non-blocking, no rewrite demanded):

1. **Citation line-label drift (quality of records).** Banner line 51 and
   LIMITATIONS.md line 45 cite `Scripts/Types.hs:85-89, :112` for the
   MarloweTxInput constructor indices 0/1; in the pinned file the
   `makeIsDataIndexed ''MarloweTxInput [('Input, 0), ('MerkleizedTxInput, 1)]`
   line is **105**, not 112 (verified: `grep -n` → 85/88/105; line 112 is
   inside `readPlutusScript`). The claim's substance is true and verified.
2. Banner line 57 cites `Semantics.hs:620-629` for the three-way When gate;
   the gate spans 620-630 (`endTime < timeout` :623, `timeout <= startTime`
   :627, `AmbiguousTimeIntervalReductionError` :630 — verified). One line
   short; sibling CU-169 cites 620-630. Substance accurate.
3. LIMITATIONS.md line 42 anchors the apply boundary at "YAML :140/:181";
   those lines are the post-Apply balance comments (the `AutoRun` lines are
   :138/:179). Anchor looseness only; the semantic claim is correct.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited; none overstated; no
fabricated verification data found:

- Artifact sha256 and source sha256: re-verified exactly (commands below).
- All banner escrow.yaml line references in the table under class 1:
  verified against the full local source.
- Pinned-semantics claims: `InputContent` three-constructor algebra at
  Types.hs:337-342 ✓ (`grep -n` → `337:data InputContent`; constructors at
  338-340); `Party = Address | Role TokenName` :122-127 ✓ (`122:data Party`);
  `ChoiceId` :162 ✓; `Timeout = POSIXTime` :143 ✓; `MarloweInput =
  [MarloweTxInput]` and the two constructors Scripts/Types.hs:85-90 ✓;
  applyInput only against a When arm :736-739 ✓; `ApplyAllNoMatchError` :793 ✓
  (grep); the When interval gate :620-630 ✓ (see note 2 above for the 1-line
  range drift).
- "No corpus artifact compares ValidityStart against a literal" (LIMITATIONS
  line 39): verified — all 37 `REQUIRE Ctx.ValidityStart` statements across
  `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` plus the FC
  examples compare against datum fields; zero numeric-literal comparisons
  (grep with literal filter, exit 1 = no matches).
- "No schema module resolves for the generic Marlowe state": consistent with
  the observed campaign USES vocabulary (`VestingDatumV1`, `EscrowDatumV1`,
  `StateV1`, … — full survey run; no Marlowe-state/MarloweData module name
  appears) and with the CU-141/142/145/146 no-USES precedent banners.
- CU-141/142/145/146 precedent claims: verified (their banners record no
  USES/no DIM with the same ABA-20 grounding).
- Header line 6 = 81 columns: verified (`awk 'NR==6{print length($0)}'` → 81);
  disclosed in LIMITATIONS line 45 with CU-041/CU-017 precedent.
- The artifact under-claims throughout ("accepts nothing", "strictly
  stronger", "must not be deployed in the source's place") — the direction of
  every recorded gap is stated, per ABA-22.
- The two citation line-label drifts (notes 1-2 above) are anchor
  inaccuracies in comment prose whose claims are independently true —
  recorded as quality findings, not honesty fabrications. They do not meet
  the rubric's REJECT bar (overstated fidelity / missing limitations / fake
  verification data).

## Class 5 — License/provenance (blocking): PASS

- Artifact header lines 1-12 carry: unit-id, corpus-row CC-0170, source-repo
  `marlowe-lang/marlowe-cardano`, source-commit
  `99f432d8ef9dbd1b52b7fa089254de15913b490f`, source-path
  `marlowe-cli/test/inline/role-based/cli/escrow.yaml`, source-sha256
  (verified above), license Apache-2.0 (matches the corpus row), purpose
  spending, base-commit `2c2700dcc…` (campaign pin), date 2026-09-30, lane
  `w6-cu-0170-adabasic`, reviewer `queued` — correct for a round-1 artifact
  per the ask (queued-plus-reviewer-id is only for artifacts already through
  an earlier round).
- SOURCE.md carries the same fields for the adabasic section (artifact path,
  purpose SPENDING matching the header, provenance verified by lane).
- Apache-2.0 is permissive; no GPL/AGPL hygiene issue (A8).

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

Reproduced myself, exactly as the ask names it, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-170-marlowe-example-escrow/CU-170-marlowe-example-escrow.abas
…/CU-170-marlowe-example-escrow.abas:96:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- VERIFICATION.md §adabasic (lines 23-28) records command, exit 1,
  mechanical state `parse-rejected-route-prelock`, and the diagnostic's
  200-char prefix (`…:96:1: [ABAS-E2101] TARGET requires a dotted target na`).
  My reproduction matches that prefix character-for-character and completes
  the truncated final word as "name". The truncation is the controller
  gate's fixed-prefix convention (the ask quotes the same truncated line);
  recorded here for the record, not a defect.
- Artifact line 96 is `TARGET PlutusV3` — the locked fixture's own spelling
  (`family_vesting_claim.abas:2`), which the pre-lock route rejects because
  it demands a dotted name (`Cardano.PlutusV3`, the FC00 pre-lock form
  `examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`).
  This is the predicted A6 signature, evidence not defect.
- **a6_confirmed = true**: (a) every locked-surface form in the artifact is
  authority-sanctioned (class 2 inventory); (b) the parse failure is
  reproduced by me and logged in VERIFICATION.md.

---

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `0bc17457…219757` (matches ask).
2. `shasum -a 256` on the local corpus source escrow.yaml → `5efa6431…cfdcfc`
   (matches ask); file then read in full (233 lines).
3. `_build/install/default/bin/adabasic parse <artifact>` from the repo root
   → exit 1, `[ABAS-E2101]` at 96:1 (full output above).
4. Read in full: artifact (128 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md`,
   `test/family/locked_fc01/family_vesting_claim.abas`,
   `examples/family/contracts/FC00-always-accept/adabasic/port.abas`,
   same-wave sibling `CU-169-…zero-coupon-bond.abas` (135 lines).
5. Pinned-repo citation verification (sed/grep -n in
   `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/`):
   `Core/V1/Semantics/Types.hs` 122/143/162/337-342;
   `Scripts/Types.hs` 85/88-90/105 (and 112 read);
   `Core/V1/Semantics.hs` 618-632/733-740/788-796 + grep for
   `ApplyAllNoMatchError` (:793) and the When-gate predicates (:623/:627/:630).
6. Forbidden-construct / layout sweep on the artifact: `grep -nE '//|\(\*|\*>|^\s*%|\t'`
   → no matches; non-ASCII scan → none; line lengths → only line 6 exceeds 80
   (81); apostrophe comments only (no REM).
7. Precedent checks: CU-017 header + ABA-22 ladder; CU-145 skeleton; CU-141/
   142/146 no-USES/DIM banner lines; CU-085/CU-103/CU-212 lane-id and
   reviewer-field conventions; CU-169 full-body consistency.
8. Campaign USES vocabulary survey (`grep -rh "^USES " …/*.abas | sort | uniq -c`)
   → no Marlowe-state schema module name present.
9. ValidityStart-literal survey → 37 corpus REQUIRE statements + FC examples,
   zero literal comparisons (supports LIMITATIONS line 39).

## What I did NOT check

- The other four language artifacts of this unit (.cabol/.pascard/.karda/
  .clog) — out of scope for this review; their VERIFICATION.md entries were
  not re-run.
- The controller-side "5/5 provenance_ok" and T-19 selection records
  (campaign ledgers are read-only to me and not in this ask's evidence set).
- USES-name resolution mechanics inside the adabasic checker (would require
  reading src/adabasic); I relied on the campaign's observed USES vocabulary,
  the pinned repo, and precedent banners for the no-schema claim.
- No dune/make builds (forbidden by the ask); the parse gate used the
  existing `_build/install/default/bin/adabasic` binary exactly as directed.

## Findings summary

All findings are non-blocking quality notes; none triggers REVISE/REJECT:

1. Citation line-label drift: `Scripts/Types.hs:112` should read `:105`
   (banner line 51; LIMITATIONS.md line 45). Substance verified true.
2. `Semantics.hs:620-629` range one line short of the ambiguity-error
   constructor (at :630); sibling cites 620-630. Substance verified true.
3. LIMITATIONS apply-boundary anchors "YAML :140/:181" land on adjacent
   balance comments (AutoRun at :138/:179). Substance correct.
4. VERIFICATION.md diagnostic lines are 200-char truncated prefixes; full
   line reproduced this review ("…dotted target name").
5. Header line 6 is 81 columns — disclosed, precedent-backed (CU-041/CU-017).

**Verdict: ACCEPT — recordable as accepted-pending-route (A5/A6, a6_confirmed).**
