# REVIEW — CU-088-linked-list × adabasic (W4 round 1)

- **Verdict:** ACCEPT (accepted-pending-route recording available: a6_confirmed = true and the route rejects)
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-28
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.abas` (108 lines)
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six scored classes, plan §9)

## Verdict header line

`CU-088-linked-list adabasic W4-r1: ACCEPT — zero blocking findings in all six rubric classes; a6_confirmed=true (every form authority-sanctioned, parse rejection reproduced and logged).`

## Evidence base

- Artifact read in full (108 lines); sha256 verified this session:
  `02584c04a98593e0e221265f2985519abe4ce80e0dd7d9874e01f4f67eb944d1` — matches the ask's pin.
- Corpus source read IN FULL (2023 lines):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/linked-list.ak`,
  sha256 verified this session: `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` — matches the ask's expected value.
- Style authorities: `sections/adabasic.md` (ABA-01…ABA-24), locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session:
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matches the guide's pin),
  Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` spot-grepped for every form credited below.
- Accepted precedents read: CU-084 `.abas` (pilot, same repo/pin/commit, library module, fail-closed
  single REJECT) and CU-086 `.abas` (W1, same repo/pin/commit, same posture) — both are in the ask's
  prior-wave accepted list; CU-017 `.abas` (pilot, ABA-22 reject-all DO).
- Campaign-convention surveys run over all 100 `.abas` headers (lane ids, purpose tokens, reviewer
  tokens, line lengths).
- Bias control: translator self-report neither requested nor reconstructed; SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md treated as claims to audit, not proof.

## Class 1 — Fidelity (blocking): PASS

The source is a pure library module (no validator declared): a linked-list state machine whose
authentication boundary is the list NFT minting policy (source :11-12), consumed by spending
validators via two spend-side gates (`spend_for_adding_or_removing_an_element` :1193-1198,
`spend_for_updating_elements_data` :1216-1314), with the mint-side structural proofs
(init/deinit/insert_*/append/prepend/remove/fold_from_root) and the input scanners
(:1552-1605, :1627-1806) all parameterized by callbacks and ledger context.

- **Row subject honest:** the artifact renders exactly the documented spending integration point
  (source usage guideline item 3, :33-35) and discloses the minting half as the unrenderable gap —
  the rubric's sanctioned dual-purpose pattern ("judge the recording, not the gap"). Not a purpose
  swap: the artifact's own header comment names the source's authentication-boundary split
  (linked-list.ak:10-12) before disclosing the mint half.
- **Every spend-side leg is genuinely inexpressible on this surface, verified against the style
  guide:** the structural gate needs `tx_mint` + `list_nft_policy_id` (no mint-value projection —
  ABA-08 sanctions only `Ctx.Signers`/`Ctx.ValidityStart`; no constant spelling — ABA-16/FAM-2);
  the update helper needs inputs/outputs lists, indexes, an output reference and contextual datums
  (all outside ABA-08). The scanners need fold (ABA-13 gap). The callbacks need functions (ABA-20
  gap). I checked each claimed gap against the ABA-20 sanction table myself.
- **Posture per ABA-22(b):** fail-closed single `REJECT` with the net acceptance relation stated
  in the artifact (abas:101-105) and repeated in LIMITATIONS — "accepts no spends at all —
  strictly stronger (accepts strictly fewer transactions) than any correctly wired spend script
  embedding the module's helpers". Direction verified correct: an accept-nothing relation is a
  strict subset of what the wired spend-side helpers accept.
- **All source citations in the artifact's comment block verified against my own full read** —
  every one accurate: `:1473-1489` authenticate_element_utxo_and_get_info (incl.
  `expect None = utxo_ref_script` at `:1484`), `:11-20` credential-does-not-authenticate,
  `:1193-1198` spend gate and its not-a-standalone-proof doc `:1169-1183`, `:1216-1314` update
  helper with preservation legs `:1266-1269`, `:519-565` init, `:575-614` deinit,
  `:648-691` insert_ascending/descending, `:1910-2022` common_insertion_validations,
  `:1808-1906` insert_ordered with the root `new < old_first` / node `anchor < new < old_next`
  key_fits_between rules, `:720-884` append/prepend, `:913-1038` remove, `:1067-1165` fold,
  singleton reservation `:44-49`/`:114-120`, namespace disjointness `:50-52`/`:88-92`, scanners
  `:1552-1605`/`:1627-1806`. No fabricated or misdirected citation found.
- **No redeemer fabricated:** the source helpers take no redeemer (verified — every helper
  signature takes inputs/outputs/tx_mint/callbacks only), and the artifact discloses that
  `SELECT CASE REDEEMER` is inapplicable for that reason (abas:90-92, LIMITATIONS adabasic).
  Not inventing a redeemer shape is the honest choice; the cabol sibling's redeemer instantiation
  is that language's disclosed deviation, not a bar for this one.

Non-blocking observation (no action required): init's `nonce_validated` leg (:526) is not
individually named in the adabasic disclosures (the karda section names it). It is subsumed by
the recorded "no functions/parameters … root_validator" gap, and the module's own leg carries no
list policy (caller-supplied Bool). The mint-half summary names init's mint shape; a future
revision could name the nonce for completeness.

## Class 2 — Surface legality (blocking): PASS

Complete inventory of non-comment code lines (enumerated mechanically, see Checks):

`CONTRACT FamilyLinkedList` / `TARGET PlutusV3` / `VALIDATOR ElementSpend` /
`    SPENDING CONTEXT Ctx` / `    REJECT "…"` / `END VALIDATOR` / `END CONTRACT`.

- Each is sanctioned: fixture `family_vesting_claim.abas:1-2,5-6,14-15` (CONTRACT/TARGET
  PlutusV3/VALIDATOR/SPENDING CONTEXT/END forms); quoted-message `REJECT` by Phase 8 LD-A4
  supplemental examples — grepped in `PHASE8-DESIGN-ACTIONS.html` this session, which contains
  `REJECT "refund is unavailable"` and `REJECT "unsupported redeemer"` — plus ABA-06.
- No `USES` line: sanctioned as optional (ABA-01 `USES*`), with the datum-less rationale disclosed
  (source's `Element` is generic over raw `Data`, pins no schema) — the accepted CU-084/CU-086
  same-repo precedent carries no `USES` either.
- No invented syntax, no cross-language leakage, no pre-lock forms (no dotted TARGET, no `WITH`,
  no `MATCH`/`WHEN`, no `TRANSACTION_*`, no `CONST`), no minting forms (the FC04 wave caveat is
  inapplicable — this artifact is SPENDING-only), no v3-pragma composition.
- The route rejection is the sanctioned locked `TARGET PlutusV3` spelling meeting the pre-lock
  grammar, proven below under A6 — evidence, not a defect (rubric §5).

## Class 3 — Idiomaticity (quality): PASS

- Reads exactly like the accepted same-repo library precedents (CU-084 pilot, CU-086 W1):
  provenance comment block, prose summary of the owed policy with source line refs, ABA-cited
  capability-gap enumeration, net-relation sentence, single fail-closed REJECT.
- Naming/layout per ABA-17/18: `FamilyLinkedList` (Family+Unit+Phrase), PascalCase `ElementSpend`,
  short `Ctx`, four-space indents, apostrophe comments only, one statement per line. Two lines
  exceed 80 columns (abas:6 the sha256 header digest, abas:106 the REJECT message) — within
  campaign norms: nearly every accepted `.abas` carries 1-2 such lines (survey run this session);
  no style rule fixes a hard limit and a quoted REJECT message cannot be split.
- Lane id `w4-cu-0088-adabasic` matches the campaign-wide wave convention (survey: pilot-* / w1-*
  / w2-* / w3-* / w4-* across all 100 `.abas` headers).
- Header keys lowercase — the uniform accepted-artifact convention (ABA-02 declares the keys
  "campaign metadata convention, not language syntax").
- Purpose token `spending (source: library module, no validator declared)` is byte-identical to
  same-repo sibling CU-087's (verified by grep; the LIMITATIONS claim that it follows CU-087's
  spelling is accurate). The accepted precedents CU-084/CU-086 use plain `spending`; the
  parenthetical is a more informative variant of the same honest disclosure. Uniformity across
  same-repo units is controller-owned ABA-23 reconciliation, not an artifact defect.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions audited; none overstated, none false:

- Hashes: artifact and source sha256 verified byte-for-byte this session (see Checks).
- All ~20 source line references in the artifact comment block verified against my full source
  read (Class 1 above). LIMITATIONS adabasic cites `:1552` and `:1627` — correct.
- Capability-gap claims match the style guide's sanction set exactly (ABA-08, ABA-12, ABA-13,
  ABA-16, ABA-20, FAM-2 — each checked).
- "No USES module: source defines no concrete application datum schema" — true: `Element` is
  generic (`Element<Data, Data>`, :460-481); the source pins no concrete schema.
- Net-relation sentence present and directionally correct (ABA-22 requirement).
- VERIFICATION.md's recorded adabasic run reproduced exactly by my own run (Class 6).
- LIMITATIONS states "Parse route not executed (interlock: controller verifies)" — consistent
  with VERIFICATION.md recording the controller's run; no lane-run-verification claim is made.

## Class 5 — License/provenance (blocking): PASS

- Artifact header (abas:1-12) carries all required fields: unit-id, corpus-row CC-0088,
  source-repo, pinned commit, source-path, source-sha256 (verified), license MIT (matches corpus
  row), base commit 2c2700dcc…, date 2026-09-28, lane, reviewer.
- `reviewer: queued` — correct: this is the artifact's first review round (the queued-plus-id
  form is only for artifacts already through an earlier round).
- SOURCE.md's adabasic section matches the header (same artifact path, same purpose string).
- No GPL/AGPL hygiene issue (MIT).

## Class 6 — Parse evidence (blocking): PASS — A6 determination

- VERIFICATION.md records command, exit 1, mechanical state `parse-rejected-route-prelock`, and
  the diagnostic line — matching the ask's stated expected evidence.
- Reproduced myself (from the repo root, pre-built binary; no build run):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.abas:29:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

  Identical diagnostic text and location (line 29 is the artifact's `TARGET PlutusV3`) to
  VERIFICATION.md's record.

- Locked-fixture cross-check (same command on the fixture):

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

  The fixture itself fails with the same ABAS-E2101 at its own TARGET line: the artifact's
  rejection is exactly the locked-vs-pre-lock TARGET divergence named by ABA-03 and the guide's
  parse-route note ("at the campaign base this route rejects the locked fixture") — the rejection
  stems from a sanctioned form, not an unsanctioned construct.

**a6_confirmed = true**: (a) every form the artifact uses is authority-sanctioned (fixture +
Phase 8 + ABA rules, Class 2), and (b) the parse failure is reproduced and logged (above, and in
VERIFICATION.md before me). Per the verdict law, ACCEPT with accepted-pending-route recording
available.

## Checks run

1. `shasum -a 256` on the artifact and on the corpus source (both match the ask's pins — full
   values above).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → matches the style guide's
   pin `964b9604…49d9`.
3. Full read of the corpus source (2023 lines) and the artifact (108 lines).
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, ABAS-E2101 at 29:1 (reproduces
   VERIFICATION.md).
5. `_build/install/default/bin/adabasic parse <locked fixture>` → exit 1, ABAS-E2101 at 2:1
   (same failure class as the sanctioned fixture).
6. Mechanical line inventory of the artifact: `grep -vE "^'" … | grep -vE '^\s*$'` (full code-line
   list in Class 2).
7. Line-length/non-ASCII: `awk 'length > 80'` (2 lines: 6, 106) and `LC_ALL=C grep -n '[^ -~]'`
   (none — pure ASCII); >80-column survey across all 100 `.abas` artifacts.
8. Campaign-convention surveys: `grep "' lane:"`, `grep "' purpose:"`, `grep "' reviewer:"`
   across all `.abas` artifacts.
9. Phase 8 authority spot-greps: quoted `REJECT "…"` supplemental examples present; locked
   statement-set statement present ("SPENDING CONTEXT, DIM, REQUIRE, structured IF, SELECT CASE,
   ACCEPT, and REJECT. Apostrophe…").
10. Read accepted precedents CU-084, CU-086, CU-017 `.abas` and the same-repo sibling CU-087
    header; confirmed the CU-087 purpose-token spelling claim by grep.

## What I did NOT check

- Did not execute any corpus code (forbidden); corpus used read-only.
- Did not run `dune build`/`make` (forbidden); used the existing `_build/install/default/bin/adabasic`
  binary, which was present and executable.
- Did not verify SOURCE.md's "90/90 provenance_ok" controller census figure — controller metadata
  outside this artifact; I verified this unit's own two hashes independently.
- Did not review the sibling-language artifacts of CU-088 (cabol/pascard/karda/cardalog) — this is
  a per-artifact review; ABA-23 cross-language reconciliation is controller-owned. Their
  LIMITATIONS sections' source-line cites that I incidentally read were consistent with my full
  source read.
- Did not credit the LIMITATIONS "lane uncertainties" prose as proof of anything (bias control);
  where it made checkable claims (CU-087 purpose spelling, parse-route law) I verified them
  independently.
- No semantic execution of the artifact (no evaluator run) — the artifact is a single REJECT path;
  its acceptance relation is established by inspection, and the campaign's mechanical gate is the
  parse route, which I ran.

## Findings

None blocking. One non-blocking observation recorded for a future revision cycle (init's
`nonce_validated` leg not individually named in the adabasic disclosures, though subsumed by the
recorded parameter/callback gap — Class 1 above). Verdict: **ACCEPT**, a6_confirmed = true.
