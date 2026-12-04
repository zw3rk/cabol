# Senior review — W5 round 1 — CU-159-cardano-open-oracle-protocol × karda

- **Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
  pre-lock route rejects the locked surface, failure reproduced and logged below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date
  2026-09-29; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git cat-file -t` → commit); W5 review round 1 (campaign plan
  T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.karda`
- **Corpus source of record:** `repositories/mlabs-haskell/cardano-open-oracle-protocol/5f8f97e1b8ba/coop-plutus/src/Coop/Plutus.hs`
  under `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/`

## Hash verification (run by me, this session)

- Artifact `shasum -a 256` → `ff8eac0872d9651bc2f3c9833e9063c537d94977cdec241b3777b9b5ccf40a68`
  — matches the ask and the artifact header (`.karda:6` is the *source* hash; the
  artifact file hash matches the ask's expected value).
- Source `Plutus.hs` `shasum -a 256` → `48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344`
  — matches the ask, SOURCE.md:9 and the artifact header `.karda:6`. Source read in
  full (683 lines).
- Sibling files used for cross-file header claims, read statically (never executed):
  `Types.hs` (`55d2e667…df3777`), `Aux.hs` (`8542091e…88ad71`).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.karda` →
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` — matches the
  style-guide pin (sections/karda.md:5-6).
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` — matches the
  style-guide pin (sections/karda.md:8).

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source module exports seven names (`Plutus.hs:4-12`); the translated subject is
`fsV` (`:39-43`), the @FsV spending validator — a `PValidator`, so the declared
`purpose: spending` (`.karda:8`) preserves the source purpose (A9). Every
policy-bearing element of the file traces into the artifact header or LIMITATIONS;
nothing is silently simplified:

| Source element | Verified at | Artifact/LIMITATIONS record |
|---|---|---|
| fsV's single obligation `pmustBurnOwnSingletonValue # ctx` (`:42`) | read | `.karda:57-66` (Aux.hs:419-453 semantics spelled out), LIMITATIONS.md:45 |
| burn core: single non-ADA asset class + single token + quantity equals negated mint | Aux.hs:428-453, equality at `:447` (read) | `.karda:58-64` ("its quantity must equal the negated mint under the same asset class (Aux.hs:447)") — exact |
| the theft class the check refuses | Aux.hs:409-417 WARN (read) | `.karda:65-66` ("the source itself documents the theft class the check refuses (Aux.hs:409-417)") — exact |
| fsMpBurn submitter-signature gate (`:82`) | read | `.karda:68-75` — recorded as belonging to the minting policy, not fsV, with the NOTE `:64` cited; correctly NOT enforced in fsLogic |
| fsMpBurn gcAfter time gate (`:85`) | read | `.karda:75-88` — KRD-16-style pinned reading (verified against Aux.hs:258-268 `pmustValidateAfter` and `:290` `plowerBound` closed flag `False`, i.e. open lower bound; the finite-arm reduction to `tx[`validity;`from] > datum`gcAfter` over the effective view is mathematically correct), recorded not enforced |
| fsMpBurn forced burn (`:96`) | read | `.karda:61-66`, LIMITATIONS.md:44 |
| fsMpMint + its helper chain (fsMintParseOutputWithFs `:148-206`, phashInput blake2b_256 `:212-220`, validateAuthInputs `:233-263`, parseInputWithAuth `:270-309`, parseCertReferences `:311-331`, parseRefWithCert `:339-368`) | read | `.karda:21-25` — all ranges verified exact; no entry per KRD-15(2), records live in the header (CU-084/CU-142/CU-201 no-export posture) |
| certV (`:396-400`) | read | `.karda:38-41` — dropped as byte-identical authored body: verified, lines 42 and 399 are literally identical bytes (`_ <- plet $ pmustBurnOwnSingletonValue # ctx`); only the ptrace labels differ |
| mkCertMp/certMpBurn/certMpMint (`:403-510`, `:423-470`, `:482-504`) | read | `.karda:26-28` — ranges exact |
| mkAuthMp/authMpMint/authMpBurn/pmustSpendAtLeastAa (`:507-514`, `:522-536`, `:542-555`, `:562-592`) | read | `.karda:28-30` — ranges exact |
| exampleConsumer (`:608-682`) | read | `.karda:41-47` — datum/redeemer ignored at `:608-610` (verified: `plam $ \trustedCs _ _ ctx`), reference-inputs/map core `:612-678` verified outside sanctioned views (KRD-15(5)/(6)) |
| FsDatum fields and order | Types.hs:44-55, fields `:49-52` (read) | `.karda:101-118` — fd'fs PData, fd'fsId PByteString, fd'gcAfter PExtended PPOSIXTime, fd'submitter PPubKeyHash, in source order; single-constructor `PlutusTypeData` newtype → constr tag 0 correct |
| fsV ignores its datum (`:41` `\_ _ ctx`) | read | `.karda:114-118` — required-Just FsDatum decode recorded as a boundary narrowing (KRD-15(3)), acceptance-narrowing only |
| all sibling params/redeemers with no locked home | Types.hs:75-87, 94-104, 131-142, 160-172, 64-73, 149-158, 179-187 (read) | `.karda:119-123` — ranges exact, "stay at the raw boundary" |

The dual-purpose recording is honest and complete: the file's minting policies get no
entry (KRD-15(2) — no minting combinator exists on the locked surface), their records
live in the header, and the spend-side counterparts are covered through the fsV/certV
spending record. Posture KRD-17(b) fail-closed `0b` (`.karda:132-134`) is the correct
rung: fsV's only obligation is inexpressible (needs own-input resolution —
Aux.hs:425 `pfindOwnInput`, value-to-token-map traversal — Aux.hs:428-436, tx mint
view — Aux.hs:423/:447, all outside KRD-15(5)/(6)), and accepting would authorize the
unverified state transition the source's sinkhole refuses. The artifact also argues
correctly that asserting fsMpBurn's signature/time gates inside fsLogic would state a
rule fsV does not carry (`.karda:68-75`) — adding them would not restore fidelity.
Net acceptance relation is stated (`.karda:96-99`, LIMITATIONS.md:51): strictly
stronger — rejects every transaction. Sound.

### 2. Surface legality (blocking) — PASS

The artifact uses exactly six locked-surface forms, each sanctioned:

1. `/` slash comments (`.karda:1-12,14-124,127-131,136-138,144`) — fixture:1,9,15;
   KRD-02. Verified no `%`, no tab, no CR anywhere in the file
   (`/usr/bin/grep -n -e '%' -e '\t' -e '\r' <artifact>` → exit 1, no matches).
2. `imports:`PlutusV3`FsDatumV1;` (`.karda:125`) — fixture:2 form; per-unit module
   name per the accepted CU-023/CU-117/CU-142 convention (CU-117 `.karda:64-80`
   identical pattern, accepted W1).
3. `fsLogic:{[tx;datum] … };` (`.karda:132-134`) — fixture:3-7 shape; lowerCamelCase
   KRD-11.
4. `0b` Boolean atom (`.karda:133`) — KRD-07 ("``0b`` rejects"), KRD-12; accepted
   W4 precedent CU-142 `.karda` used the identical constant-`0b` reject-all posture
   (W4-r1 review: ACCEPT).
5. `compiledValidator:PlutusV3.spendingValidator[FsDatumV1.FsDatum; fsLogic];`
   (`.karda:139-142`) — fixture:10-13 shape, qualified datum reference KRD-14.
6. `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (`.karda:145`)
   — fixture:16 verbatim.

No invented syntax, no pre-lock vocabulary (no `plutus: v3` preamble, no `on Tag:`
dispatch, no percent comments, no dossier algebra — KRD-01/KRD-13), no cross-language
leakage (no cabol/cardalog `%` headers, no adabasic `CONTEXT` blocks). The Phase 8
authority sanctions the combinator/extensions used (`grep -o` counts in
PHASE8-DESIGN-ACTIONS.html: `spendingValidator` ×7, `exportValidator` ×5,
`constrType` ×4, `imports:` ×4). Not a minting-shell artifact, so the FC04
v3-pragma/mint-forms hazard does not apply.

### 3. Idiomaticity (quality) — PASS

The file mirrors the locked fixture's four-part skeleton exactly (comment → imports →
policy lambda → combinator → export), reuses the fixture's own teaching comments
almost verbatim (`.karda:127-131` ~ fixture:1; `.karda:136-138` = fixture:9;
`.karda:144` = fixture:15). Subject selection is disclosed per KRD-18
(`.karda:34-52`), posture per KRD-17(b) with the mandatory net-acceptance-relation
sentence, and the datum record per KRD-14/CU-023. This is the same idiom as the
accepted W4 CU-142 karda artifact — no deviation from campaign precedent.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md and the karda section of LIMITATIONS.md audited:

- Provenance block (SOURCE.md:3-12) matches the corpus row, the ask, and my own
  hash runs. ✓
- LIMITATIONS.md:44-52 (karda): each entry verified this session — no minting
  combinator (KRD-15(2)) ✓; fsV burn-gate inexpressibility ✓ (Aux.hs read);
  exampleConsumer gap triple ✓ (Types.hs + Plutus.hs read); certV byte-identical ✓;
  gcAfter PExtended at Types.hs:51 ✓; redeemer dispatch ranges ✓; required-Just
  narrowing ✓; net acceptance strictly stronger ✓; no lane parse run, controller
  verifies ✓ (consistent with VERIFICATION.md being controller-owned).
- The header's pinned gcAfter reading (`.karda:78-88`) is a strong claim; I verified
  it against Aux.hs:258-268 and :290 — accurate, including the open-lower-bound
  construction and the non-finite-bound behavior.
- One typo found: LIMITATIONS.md:44 reads "mkFsPs/mkFsMp" — "mkFsPs" does not exist
  in the source (the policy is `mkFsMp`, Plutus.hs:46). The referent is unambiguous
  from the line ranges in the same sentence; it understates nothing and overstates
  nothing. Non-blocking (controller-assembled companion prose, not artifact code).
- No overstatement of fidelity anywhere: the artifact repeatedly narrows its own
  claims ("admits nothing", "recorded deviation", "unrepresentable here").

### 5. License/provenance (blocking) — PASS

Artifact header `.karda:1-12` carries all A1 fields: unit-id, corpus-row CC-0159,
source-repo, source-commit, source-path, source-sha256 (verified), license
Apache-2.0 (permissive — no GPL/AGPL hygiene issue, A8), purpose spending,
base-commit (verified present via `git cat-file -t`), date 2026-09-29, lane
`w5-cu-0159-karda`, reviewer `queued` — correct for a round-1 artifact (the
queued-plus-reviewer-id form is only for artifacts already through an earlier
round). SOURCE.md repeats the block consistently. Lane id matches the accepted
campaign precedent (`w1-cu-0117-karda` CU-117:11, `w4-cu-0142-karda` CU-142:11)
rather than KRD-19(2)'s literal `wave-<unit-slug>-karda`; the deviation is
disclosed in LIMITATIONS.md:54 and was accepted in W4 precedent — no action.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md:30-35 records the karda gate: command
`_build/install/default/bin/karda check <artifact>`, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`. I reproduced
it myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit:1
```

Identical exit and diagnostic. The locked fixture itself rejects with the same
diagnostic at the same location (my run: exit 1, same message), so the rejection is
the pre-lock route refusing the locked `/` comment opener at line 1 column 1 — the
documented baseline (sections/karda.md:241-252), evidence not a defect, per A6 and
the ask's surface-baseline caveat.

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses is sanctioned
by the locked fixture / Phase 8 authority / style guide (class 2 above), and the
parse failure is reproduced by me and logged in VERIFICATION.md. The artifact is
**accepted-pending-route**: record accepted, re-verify at the wave's integration
gate when the route speaks the locked surface.

## Findings

All findings are non-blocking observations; none triggers REVISE:

1. **(non-blocking, companion prose)** LIMITATIONS.md:44 typo "mkFsPs" — the source
   defines `mkFsMp` (Plutus.hs:46); no function of that name exists. Referent clear
   from the cited ranges (`:46-139`). Suggest the controller correct the character
   when next touching the file; no artifact change.
2. **(non-blocking, controller reconciliation)** The unit's five languages render
   different subjects (SOURCE.md:26/32/38/44: cabol minting, pascard spending fsV,
   adabasic exampleConsumer, karda fsV, cardalog minting+spending). KRD-18 makes
   cross-language subject consistency a controller reconciliation; each lane
   disclosed its own choice (LIMITATIONS.md:40 adabasic flags it itself). The karda
   artifact's own disclosure is complete; no deviation by this artifact.
3. **(non-blocking, disclosed convention deviation)** Lane id `w5-cu-0159-karda`
   vs KRD-19(2) literal `wave-<unit-slug>-karda` — matches the accepted W1/W4
   precedent and is disclosed (LIMITATIONS.md:54). No action.

## Checks run (exact commands and outcomes)

1. `shasum -a 256` on artifact, Plutus.hs, Types.hs, Aux.hs, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, locked fixture, karda style guide, rubric,
   Phase 8 authority — all recorded in SHA256SUMS; artifact, source, fixture and
   authority hashes match their pins.
2. Read Plutus.hs in full (683 lines); read Types.hs in full; read Aux.hs:230-463
   (the cited helpers); verified every header/LIMITATIONS line-range claim listed
   in class 1.
3. `_build/install/default/bin/karda check <artifact>` from repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches
   VERIFICATION.md:33-35).
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, same diagnostic (baseline equivalence).
5. `/usr/bin/grep -n -e '%' -e '<tab>' -e '<CR>' <artifact>` → exit 1 (no matches).
6. `git cat-file -t 2c2700dcc…36f` → `commit` (base commit present, read-only).
7. `grep -o` form census over PHASE8-DESIGN-ACTIONS.html → spendingValidator ×7,
   exportValidator ×5, constrType ×4, imports: ×4.
8. Read precedents: CU-084 `.karda` (no-export posture), CU-142 `.karda` + its
   W4-r1 REVIEW.md (verdict ACCEPT, accepted-pending-route), CU-117 `.karda:11,64-80`
   and CU-023 `.karda:82-101` (datum-module and constrType field-spelling
   conventions, lane-id pattern).

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask). The
  `_build/install/default/bin/karda` binary existed (symlink to
  `src/karda/karda_main.exe`, mtime Sep 29 04:25) and ran without a
  missing/stale-executable error; I cannot certify it was built at the base commit —
  irrelevant to A6, which the ask bases on form sanction plus reproduced failure,
  both satisfied.
- I did not verify whether `FsDatumV1` is actually provisioned in any installed
  module set on the route: the module is imported, not declared (the CU-117/CU-142
  controller-owned convention), module provisioning is explicitly controller-owned
  (LIMITATIONS.md:54), and the route rejects at line 1 column 1 before any module
  resolution could occur.
- I did not review the four sibling-language artifacts of this unit (cabol, pascard,
  adabasic, cardalog) — out of scope for this dossier; their LIMITATIONS sections'
  lane-specific claims (e.g. the cabol lane's IntersectMBO/plutus Interval.hs:460
  grounding) were not audited and are not credited here.
- I did not execute any corpus code (all corpus interaction was static reading);
  I did not read or reconstruct the translator's self-report (bias control, plan §9).
- The KRD-16 pinned comparison (`tx[`validity;`from] > datum`gcAfter`) appears only
  as header prose in this artifact — no code spells it — so I verified its
  mathematical soundness against Aux.hs but there is no runtime behavior to test.
