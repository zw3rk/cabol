# Senior review — CU-167-plinth-plutarch-comparison-voting-hot-co x karda (W5 r1)

**VERDICT: ACCEPT** (record accepted-pending-route: a6_confirmed = true and the route rejects)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W5 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-167-plinth-plutarch-comparison-voting-hot-co/CU-167-plinth-plutarch-comparison-voting-hot-co.karda`
- **Source of record:** repo `seungheonoh/plinth-plutarch-comparison`, commit
  `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, path `src/Voting/Contracts/Voting.hs`
  (Plutarch side of the Plinth–Plutarch comparison; corpus row CC-0167, BSD-3-Clause).

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
Bias control: the translator's self-report was not requested; SOURCE.md and LIMITATIONS.md
were audited claim-by-claim against reality and credited as proof of nothing.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned — see class 2 below for the form-by-form grounding. (b) The parse
failure is reproduced by me and logged in VERIFICATION.md — see class 6. The route at the
base commit rejects even the locked fixture with the identical first diagnostic
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1,
`karda syntax line 1, column 1-line 1, column 1: unexpected character`, run this session),
so the artifact's rejection is the pre-lock route state, not an artifact defect (rubric §5).

## Class 1 — Fidelity (blocking): PASS

I read the pinned source in full (96 lines; sha256 verified below) and traced every
policy-bearing element:

- PVotingScript narrowing + `_ -> perror` fall-through (Voting.hs:92-95) — recorded as the
  PURPOSE gap (artifact lines 67-72; LIMITATIONS.md karda bullet 2). No counterpart is
  claimed. Source lines 92-95 verified: `PVotingScript _ ->` at :93-94, `_ -> perror` at :95.
- any-over-inputs existential (`panyInputHasNFT`, :64-74) — recorded as INPUT-SCAN gap
  (artifact lines 74-79). Source lines verified: pfix/pelimList walk :65-74.
- TxInInfo/TxOut/value projections (`pinputHasNFT`, :58-62) — recorded as VALUE-READ gap
  (artifact lines 81-84). Source verified: pmatch PTxInInfo/PTxOut :60-61, value re-encode :62.
- Value outer-map read + two-level pair walk (`pvalueHasNFT` :29-32, `pfindCSEntry`
  :34-44, `pfindTNEntry` :46-56) — recorded as VALUE-WALK gap (artifact lines 86-94). Source
  verified: `pasMap # valueData` :31, cs equality :39, tn equality :51.
- **The one renderable policy leg — quantity exactly 1 (:52)** — is rendered exactly:
  source :52 `pasInt # (psndBuiltin # tk) #== 1` → artifact :118-120
  `quantityIsOne:{[qty] exactOne:qty=1; exactOne };`. Integer equality against literal 1,
  direction preserved (1 admits, 0 rejects). The twin's identical test is cited correctly
  (`BI.unsafeDataAsI (BI.snd tk) == 1`, VotingPlinth.hs:54 — verified by reading the twin).
- cs/tn parameters (deploy shape `[cs, tn, ctx]`) — recorded as named contract parameters
  with no literal carrier (artifact lines 122-132); matches the repo harness
  (`applyArguments script [toData cs, toData tn, toData ctx]`, test/Voting/Test/Voting.hs:170,
  173, 218 — verified). KRD-19(3)'s "don't leave the parameter an unresolved symbol" is
  satisfied: the only code binding is `qty`.
- Boundary/host machinery (pcheck :22-23, phoistAcyclic/pfix plumbing, pfromData/pdata/
  pforgetData re-encodings) is correctly classified as non-policy (artifact lines 58-63),
  per LD-K3 ("The imported combinator … owns … final Boolean-to-Unit conversion", PHASE8
  authority, Karda/LD-K3 card).
- "No validity or time fence anywhere" (artifact lines 134-137): confirmed — I read the
  pinned file in full; no validity-interval, POSIX, or finite-bound construct occurs.
- No silent simplification: the header explicitly declines an any-over-inputs surrogate and
  states why ("a surrogate would state the any-structure while its operand is fabricated",
  artifact lines 104-107) — the anti-fabrication posture A7/KRD-17 require, matching the
  accepted CU-201 pilot precedent (comment-only, no surrogate) and CU-084 (kernel-only).
- Purpose never swapped (A9): header purpose is `voting` (artifact :8); no
  `spendingValidator` application exists anywhere in the artifact (grep: the only
  occurrences are comment text, artifact :48,:50).

## Class 2 — Surface legality (blocking): PASS

The artifact's only code is artifact:118-120. Form-by-form sanction:

- Slash comments throughout (KRD-02; q slash-comment rules, PHASE8 Karda card; no percent
  comments — grep for `%`/pre-lock forms returned nothing, see checks).
- Q-shaped lambda binding `quantityIsOne:{[qty] … };` — locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda:3-7` (`claimLogic:{[tx;datum] … };`);
  "lambdas, application" are in the freeze-preserve list (PHASE8, freeze paragraph).
- Integer equality against a literal `qty=1` — attested in the PlutusV3 adapter of the
  PHASE8 authority itself (`require["Expected Just";0=constrTag maybeData];`
  `require["Expected exactly one Just field";1=count fields];`
  `require["Not a spending script";1=constrTag scriptInfo];`, LD-K3 card) and in accepted
  prior-wave artifact-level code (CU-085 `.karda:106` `matching:withdrawalInput=delegatingInput;`,
  CU-087 `.karda:106` `i=in1`, CU-088 `.karda:187-243` equality legs).
- Result binding + close (`exactOne };`) — same shape as the same-repo W5 family
  (CU-162 `.karda:133-135`, CU-166 `.karda:118-122`).
- No invented syntax, no cross-language leakage, no dossier algebra, no pre-lock
  `plutus: v3`/`ctx:`/`on Tag:` forms (grep clean, see checks). No FC04 minting forms and no
  v3 pragma, so the known minting-shell grammar failure cannot arise here.
- No `imports:` line: consistent with the no-export posture precedents (CU-084/CU-201/CU-162
  carry none; the only `imports` matches there are comment text) — nothing is imported
  because no combinator application and no datum type exist (KRD-15(2), KRD-17).

## Class 3 — Idiomaticity (quality): PASS (one non-blocking observation)

- Naming per KRD-11: `quantityIsOne` lowerCamelCase function, `exactOne` short lowercase
  leg — matches `claimLogic`/`compiledValidator` (fixture:3,10) and `signed`/`enough`
  (fixture:4-5, FC03 port.karda:29-32).
- Structure mirrors the accepted kernel-by-parameter convention: CU-084 `.karda:57-61`
  (`validateMintMinimal:{[amounts] … };`), CU-162, CU-166 — pure Boolean kernel over a
  relocated parameter, documented by a preceding slash-comment block. The header cites its
  layer ("locked FC01 fixture layer", artifact :16-17) as KRD-01 requires.
- Non-blocking observation (not a REVISE trigger; no rule pins it and the same-repo W5
  family shares it): the kernel closes with the result and `};` on one line
  (`  exactOne };`, artifact:120), where the fixture (:6-7) and pilot CU-084 put the result
  atom on its own line before ` };`. CU-162 (:135) and CU-166 (:122) use the same one-line
  close as this artifact, so the tighter same-repo W5 convention is followed.

## Class 4 — Honesty (blocking): PASS

Every claim I could test in SOURCE.md / LIMITATIONS.md / the artifact header was tested;
none overstated, none missing:

- All source line citations verified against the pinned file (see class 1).
- All Plinth-twin citations verified by reading
  `src/Voting/Contracts/VotingPlinth.hs` in full: findTNEntry :41-56 (quantity test :54),
  findCSEntry :58-74, valueHasNFT :76-79, inputHasNFT :81-84, anyInputHasNFT :86-88,
  votingValidator :94-99, mkVotingValidator + narrowing/fall-through :105-112,
  VotingScript :111, plinthVotingScript :114-116. Twin sha256 recomputed:
  `755961a8e7dd134442db73da457efc0d9432fddf8fcfcfce01bc7c9594f38bb7` — matches the
  artifact's variant record (artifact :140-141). Only the row-pinned Plutarch source is
  translated — correct per the row pin.
- All test-harness citations verified against `test/Voting/Test/Voting.hs` (read in full):
  nftCS 56-hex-digit symbol :35-36, nftTN "HotNFT" :38-39, CommitteeVoter
  (HotCommitteeCredential …) :59-60, positives :96-121, negatives :127-161, runner :188-192,
  applyArguments `[cs, tn, ctx]` :169-176 and :216-219, conformance property :248-260.
- KRD-15(2)/freeze-list claim verified: PHASE8 freeze paragraph preserves q forms and
  freezes exactly module/imports:/namespace resolution/constrType/cast/spendingValidator/
  exportValidator — no voting combinator exists. The no-export posture is the KRD-17
  sanctioned one ("no-export as withholding the exportValidator registration — DO
  (CU-084/CU-201 karda)").
- Net acceptance relation stated (KRD-17 requirement): "accepts nothing and rejects nothing —
  neither weaker nor stronger as a policy (no shared input class…)" (LIMITATIONS.md karda
  bullet 8) — the honest relation for an unregistered artifact; mirrors artifact :152-163.
- Lane disclosures are candid (route not run by the lane per L-4; sibling artifacts
  observed; CU-166 landed mid-session; reviewer may contest the non-surrogation) — and the
  controller's VERIFICATION.md carries the actual run.

## Class 5 — License/provenance (blocking): PASS

Artifact header (artifact:1-12) carries the complete A1 block: unit id, corpus row CC-0167,
repo, commit, path, source sha256, license BSD-3-Clause, base commit, date 2026-09-29, lane
`w5-cu-0167-karda`, reviewer `queued`. `queued` is correct — this is the artifact's first
review round (the queued-plus-reviewer-id form is for artifacts already through an earlier
round). Lane id follows the uniform wave convention (`wN-cu-NNNN-karda`; surveyed across all
karda artifacts — w4/w5 cells all zero-padded; the controller's r1 gate normalized the
siblings to exactly this form per VERIFICATION.md). BSD-3-Clause is permissive — no A8
issue. SOURCE.md mirrors all fields (SOURCE.md:3-12, 37-41).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (karda section, lines 32-37) records the mechanical gate: command
`dune exec karda -- check <artifact>` via `_build/install/default/bin/karda`, exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`. I reproduced it
myself (exact command below): exit 1, identical single diagnostic line. The recorded
mechanical state matches the rubric's expected pre-lock state for a locked-surface artifact.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol; no dune/make)

1. `shasum -a 256 <artifact>.karda` → `5ec8806b68b29cfb7c2ef01c4ad3e6f2c4c70b307bcdc495c8b59b633001c2a6` (matches the ask).
2. `shasum -a 256 <corpus>/…/src/Voting/Contracts/Voting.hs` → `ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed` (matches the ask's expected source hash).
3. `shasum -a 256 <corpus>/…/src/Voting/Contracts/VotingPlinth.hs` → `755961a8…f38bb7` (matches artifact variant record).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (matches style-guide pin).
5. `_build/install/default/bin/karda check <artifact>.karda` → exit 1; stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character` (reproduces VERIFICATION.md exactly).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1; identical first diagnostic (route is pre-lock; rejection is not artifact-specific).
7. Full reads: pinned Voting.hs (96 lines), VotingPlinth.hs (117 lines), test/Voting/Test/Voting.hs (261 lines), the artifact (163 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture, CU-162/CU-166 karda (same-repo W5), CU-084/CU-201/CU-060 karda precedent sections.
8. Forbidden-form grep on the artifact (`%`, `plutus:`, `ctx:`, `on Tag`, `select `, `join `, `align `, `lookup[`, `covers`, `SIGNER-COUNT`, `require_always`) → no matches (exit 1).
9. Non-ASCII scan (`perl -ne '… /[^\x00-\x7F]/'`) → no matches.
10. PHASE8-DESIGN-ACTIONS.html greps + section reads: adapter `0=constrTag`/`1=count fields`/`1=constrTag scriptInfo` (LD-K3 card), freeze paragraph, open-decisions literal bullet ("Freeze AdaBasic and Karda source-literal constructors for 28-byte identities").
11. Convention surveys: lane ids across all karda artifacts (uniform `wN-cu-NNNN-karda`); `=` equality attestation in accepted W1-W4 artifact-level code (CU-085/087/088 hits listed in class 2).

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/adabasic/cardalog) — out of
  scope for this karda-cell review; the pascard/adabasic/cardalog controller r1 gate fixes
  noted in VERIFICATION.md were not audited.
- SOURCE.md's controller-level "70/70 provenance_ok" claim across all 14 W5 units — only
  this cell's provenance chain (artifact, source, twin, fixture hashes) was independently
  verified.
- Whether same-wave CU-162/CU-166 have themselves passed review (they are W5 r1 cells like
  this one); they were used as convention context only, never as proof — every legality
  ground above rests on the locked fixture, the PHASE8 authority, the style guide, or
  pilot/prior-wave accepted artifacts (CU-084/CU-201, CU-085/087/088).
- No dune/make/build was run (prohibited); the existing `_build/install/default/bin/karda`
  binary was used as instructed. Semantic execution of the artifact was neither possible
  (route is pre-lock) nor required (no entry is registered).
