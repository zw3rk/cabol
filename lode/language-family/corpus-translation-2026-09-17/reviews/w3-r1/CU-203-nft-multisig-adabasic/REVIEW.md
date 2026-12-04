# Senior review — CU-203-nft-multisig × adabasic (W3 round 1)

**VERDICT: ACCEPT** (recordable as **accepted-pending-route**: a6_confirmed = true and the
route rejects the locked surface) — zero blocking findings across the six rubric classes;
two non-blocking observations recorded at the end.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.abas`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2). Date 2026-09-27.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1
  (campaign plan T-21). Reviewer is not the author lane.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes, A1–A12 hooks). Bias control honored: no translator self-report requested or
  reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as controller-assembled
  claims, none credited as proof.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` corpus source → `a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758`
   (= expected pin; matches artifact header line 6 and SOURCE.md line 9).
2. `shasum -a 256` artifact → `eaa3f2918a0f3c0687a6fbf8ae4f7eae7c60cf44ad3a441dcb13855c5213f0cd`
   (= the sha256 named in the review ask).
3. Corpus source read IN FULL (353 lines):
   `.../repositories/lley154/helios-examples/186166e1a8df/nft-multisig/pages/index.tsx`.
4. Parse gate reproduced exactly as the ask names it:
   `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.abas`
   → stderr `examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name`,
   **exit=1** — byte-identical to the diagnostic recorded in VERIFICATION.md line 28.
   (Binary present and runnable; no missing/stale-executable finding.)
5. Locked-fixture pin re-verified: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas`
   → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (= style-guide pin);
   fixture read in full (15 lines).
6. Style guide read in full: `sections/adabasic.md` (ABA-01..ABA-24, v1.1).
7. FC04 canonical example read: `examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas`
   (13 lines — `TARGET Cardano.PlutusV3`, `VALIDATOR MintOneShot MINTING`, `WITH Ctx.SCRIPT AS
   MINTING`, `CONST`, `TRANSACTION_AUTHORITY_SPENT`, `TRANSACTION_MINTS_EXACTLY_ONE`: all
   pre-lock forms per ABA-20's table, which cites this very file at :3).
8. Phase 8 authority grepped for the AdaBasic boundary
   (`PHASE8-DESIGN-ACTIONS.html`): LD-A3 rows confirm `SPENDING CONTEXT Ctx` binds the one
   raw ScriptContext argument and requires the Spending ScriptInfo constructor; the locked
   AdaBasic golden (line ~1213) is TARGET/USES/VALIDATOR/`SPENDING CONTEXT`/typed DIM —
   no minting boundary exists in the authority for AdaBasic.
9. Precedent artifacts read/grepped: CU-201 `.abas` in full (same repo + same commit
   186166e1a8df); CU-108/CU-144/CU-017/CU-084 `.abas` shape-grepped (VALIDATOR/SPENDING/
   REJECT lines quoted in findings below).
10. Campaign-convention sweeps: `grep -h "' lane:" …/*/*.abas` (lane-id form
    `w3-cu-NNNN-adabasic` matches the W2/W3 wave convention exactly); pre-lock-form grep
    over every campaign `.abas` (`MINTING CONTEXT|WITH Ctx|TRANSACTION_[A-Z]|CONST |
    Cardano\.PlutusV3`) → single hit, the word "CONST" inside an apostrophe comment in
    CU-050:86 (citing ABA-16) — i.e. **no** adabasic artifact uses pre-lock syntax.
11. Birth/mod times of the five unit artifacts via `/usr/bin/stat -f 'birth=%B mod=%m'`
    (see observation O-1).

## Class 1 — Fidelity (blocking): PASS

The source's on-chain policy is the Helios `minting nft` string assembled at
index.tsx:168-196 (compiled :201). Every policy-bearing element is traceable in the
artifact's record or in LIMITATIONS.md — none silently simplified:

- **NFT1** (`value_minted == Value::new(assetclass, 1)`, assetclass = own mph +
  `name.encode_utf8()`, :181-188): artifact lines 42-43 state "tx.minted equals exactly
  one token of the asset class (current minting policy hash, name.encode_utf8())"; gap
  recorded (LIMITATIONS adabasic bullet 2). Line refs verified against the source read.
- **NFT2** (`tx.inputs.any(input.output_id == outputId)`, :189-191; one-shot UTxO
  binding): artifact lines 44-46 with the one-shot-lifetime explanation; gap recorded
  (bullet 3, citing ABA-13 for iteration).
- **NFT3-5** (`tx.is_signed_by(BUYER/SELLER/ADMIN)`, :192-194): artifact lines 47-48;
  gap recorded (bullet 4) with the correct reason chain — no key-hash literal spelling
  (FAM-2 open decision, ABA-16), no validator-parameter spelling (ABA-20 table:
  `PARAMETER` is pre-lock), datum relocation declined because it would change the trust
  model (ABA-24(3) escape clause).
- **Policy literals**: fixed ADMIN key `b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682`
  (source :144) appears verbatim in the artifact comment (line 38) as provenance, never
  as a language literal — exactly the CU-201 "#abc123-in-comment" precedent
  (CU-201 `.abas:27,39`). TX_ID/utxoIdx/BUYER/SELLER correctly characterized as runtime
  interpolations with no source literal (:142-143, :170-175 — verified).
- **Operators/structure**: the `&&` conjunction of five legs and the parenthesization are
  described correctly (artifact lines 40-48); `.trace("NFT1: ".."NFT5: ")` correctly
  recorded as diagnostics with no policy effect (bullet 5).
- **Off-chain remainder** (wallet selection :81-128, buyer-then-seller CIP-30 signing
  :262-307, `/api/getSignature` backend signature :290, min-Ada 2000000 :146/:222-225,
  max-fee 500000 :147, change 1000000 :148, collateral :160/:228, CIP-721 label-721
  metadata :241-251): all disclosed in artifact lines 26-31 and LIMITATIONS bullet 5 —
  every line number verified against the source read.
- **Purpose**: dual-purpose source (off-chain Next.js page + embedded minting policy);
  row subject chosen per ABA-23 (strongest on-chain policy = the embedded policy),
  disclosed in banner and LIMITATIONS; header preserves `purpose: minting` (line 8) while
  the only sanctioned boundary (SPENDING) carries a fail-closed record; banner states
  "must not be deployed as a spending validator" (lines 53-54). This is the
  rubric-sanctioned "translated to the expressible purpose with the other recorded as a
  gap" pattern — recording judged adequate and accurate.
- **Net acceptance relation** (ABA-22 requirement): stated with the correct direction —
  "artifact accepts nothing; source accepts a mint only when all five legs hold —
  strictly stronger (fail-closed)" (LIMITATIONS bullet 6). Verified true: the single
  unconditional `REJECT` (artifact line 71) accepts nothing; the empty accepted-set is a
  strict subset of the source's.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned; route rejection is A6 evidence, not a defect:

- `CONTRACT FamilyNftMultisig` / `TARGET PlutusV3` / `VALIDATOR` / `SPENDING CONTEXT Ctx`
  / `END VALIDATOR` / `END CONTRACT` — the locked fixture's exact skeleton
  (`test/family/locked_fc01/family_vesting_claim.abas:1-2,5-6,14-15`; ABA-01/03/04).
  `TARGET PlutusV3` is the locked DO; the pre-lock DON'T is the dotted
  `Cardano.PlutusV3` (ABA-03), which is precisely what diagnostic ABAS-E2101 demands —
  the reproduced failure is the expected pre-lock route rejecting a locked-surface form.
- Apostrophe comments only (ABA-02/18; LD-A3), four-space indent, one statement per line.
- `REJECT "…"` with quoted message (artifact line 71) — ABA-06 DO, sanctioned by the
  LD-A4 supplemental example.
- No `USES` line — optional per ABA-01 (`USES*`); no datum exists to import. Legal.
- **No pre-lock forms, no leakage**: no `WITH`/`MINTING CONTEXT`/`CONST`/`TRANSACTION_*`/
  dotted target anywhere in the artifact (verified by read; campaign-wide grep in check 10
  shows zero adabasic artifacts use them). The ask's W3 note about a "canonical minting
  shell (program / params / purpose minting / begin)" with `Context.Tx.MintsExactlyOne` /
  `Context.Tx.AuthoritySpent` describes a *different* language's FC04 surface — those
  forms and that shell vocabulary do not exist in AdaBasic at all (the AdaBasic FC04 port
  uses the pre-lock `WITH Ctx.SCRIPT AS MINTING` form, check 7). For AdaBasic the binding
  authority is unambiguous: ABA-20 row 1 — only `SPENDING CONTEXT` is sanctioned (LD-A3),
  FC04's `MINTING` is pre-lock, "record purpose gap; never write `MINTING CONTEXT …` by
  analogy". The artifact does exactly that, and the v3-pragma-plus-mint-forms grammar
  failure mode named in the ask is not present (no pragma, no mint forms).

## Class 3 — Idiomaticity (quality): PASS (no findings)

- Naming per ABA-17: `Family<Unit><Phrase>` → `FamilyNftMultisig`; PascalCase validator
  `MintNftMultisig`; short `Ctx`; UPPERCASE keywords. The validator name describing the
  owed (minting) policy under a spending boundary is LD-A3-benign ("the name has no
  effect on its purpose or ABI") and matches accepted CU-201 (`VALIDATOR MintNft`,
  CU-201 `.abas:17`).
- Layout per ABA-18 matches the fixture; the long gap-record banner (lines 20-70) is the
  established campaign idiom for inexpressible-policy artifacts — accepted CU-201 carries
  the same banner shape (`CU-201 .abas:20-43`), as do CU-108 (banner through :55) and
  CU-084.
- Single `REJECT` vs CU-017's one-REJECT-per-leg ladder (CU-017 `.abas:48,57,63,65`):
  CU-017's ladder maps one REJECT per `SELECT CASE` redeemer branch — a branching source.
  This source is a single five-conjunct expression with no branches; five sequential
  REJECTs would be dead code after the first. One REJECT for the one inexpressible
  conjunction is the faithful shape under ABA-22(b).
- Deviation-from-precedent scan: none — artifact shape, header key set/order/casing,
  banner style, and REJECT message pattern ("… cannot be verified on this surface") are
  byte-convention identical to accepted CU-201 from the same repo and commit.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; none
overstates, none fabricated:

- Provenance hashes verified myself (checks 1-2). Header field values match SOURCE.md and
  the ask's row data (CC-0203, MIT, repo/pin/path).
- "locked surface sanctions only SPENDING CONTEXT (ABA-20)" — verified true against
  ABA-20's table and the Phase 8 authority (check 8).
- All source line citations in banner and LIMITATIONS verified against the full source
  read (:142-144, :146-148, :168-196, :170-175, :181-194, :201, :222-225, :241-251,
  :262-307, :290 — all accurate).
- "artifact accepts nothing … strictly stronger (fail-closed)" — verified (Class 1).
- "The ADMIN key hash appears inside an apostrophe comment … never as a language
  literal" — verified by read (line 38; no literal spelling anywhere).
- VERIFICATION.md adabatic entry (command form, exit 1, mechanical state
  parse-rejected-route-prelock, first diagnostic) — reproduced byte-identically (check 4).
  VERIFICATION.md correctly states that accepted-pending-route is conferred only by
  senior review (the LIMITATIONS phrase "is accepted-pending-route under checklist
  A5/A6" is the lane's prediction of this review's outcome; its substance — forms
  sanctioned, failure reproducible — is hereby confirmed, so no honesty defect).
- Lane-uncertainty disclosures (posture choice rung (b) vs (a); ABA-23 cross-language
  reconciliation) are candid and correctly escalated to the reviewer. **Adjudicated
  here**: rung (b) reject-all over partial datum-relocated signer legs is CONFIRMED —
  CU-144 precedent (n-of-m multisig signers NOT partially rendered; `CU-144 .abas:26,51`
  REJECT "n-of-m signature threshold cannot be verified on this surface"), the net
  relation is accept-nothing either way, and datum-supplied signer requirements in a
  spending translation would be self-certified by the spender (they would misrepresent,
  not approximate, the policy). The ABA-23 subject-choice concern is resolved: both the
  adabasic and pascard sections of this unit's LIMITATIONS chose the embedded minting
  policy as the row subject — one policy story across the unit.
- The never-read empty redeemer `ConstrData(0,[])` (source :212) is not policy-bearing
  (the Helios `main` never reads the redeemer) and the artifact renders no redeemer
  handling; omission without a dedicated limitations line is not an overstatement.

## Class 5 — License/provenance (blocking): PASS

Artifact header lines 1-12 carry all twelve ABA-02 fields — unit-id, corpus-row,
source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit,
date, lane, reviewer — with values verified: sha256 of source matches the actual file
(check 1); base-commit equals the campaign pin; date 2026-09-27 matches the dossier;
lane `w3-cu-0203-adabasic` matches the wave convention exactly (check 9 sweep:
`w2-cu-NNN-adabasic`/`w3-cu-NNNN-adabasic` throughout); `reviewer: queued` is correct
for a first-round artifact (per the ask and ABA-24(1): filled only by the controller
after ACCEPT). Lowercase header keys match accepted CU-201 and the whole W2/W3 wave
(campaign consistency; the ABA-02 capitalized template is metadata convention, not
syntax). MIT license matches the corpus row; no GPL/AGPL hygiene issue (A8). SOURCE.md
mirrors every field. The wave-level "120/120 provenance_ok" count in SOURCE.md is a
controller claim about all lanes; not per-artifact testable by me (this unit's slice is
verified — see "did NOT check").

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (adabasic section, lines 23-28) records the command, exit 1, mechanical
state `parse-rejected-route-prelock`, and the first diagnostic line — all reproduced
exactly by my own run (check 4). No unlogged failures; no missing data.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses —
CONTRACT/TARGET PlutusV3/VALIDATOR/SPENDING CONTEXT Ctx/apostrophe comments/quoted
REJECT/END VALIDATOR/END CONTRACT — is sanctioned by the locked fixture (sha-verified)
or the ABA-06/LD-A4 authority; (b) the parse failure is reproduced (check 4) and logged
in VERIFICATION.md. The artifact may be recorded **accepted-pending-route**.

## Non-blocking observations (no verdict impact)

- **O-1** — LIMITATIONS adabasic "no sibling CU-203 artifacts existed at write time
  (only my .abas; a .pascard appeared from a parallel lane)": in the integrated unit
  directory the pascard's birth time (epoch 1790506414) precedes the abas's (1790506446)
  by 32 s (check 11). Lanes author in isolated worktrees, so integrated-directory
  birthtimes cannot falsify the lane-worktree claim; the substantive ABA-23 requirement
  (subject choice consistent across the unit, disclosed) is independently verified true.
  Recorded for completeness; no action.
- **O-2** — VERIFICATION.md's *cabol* diagnostic (line 14) is truncated mid-word
  ("…cabol:125:36: Sy") and its *karda* diagnostic ("karda vector: empty") is terse.
  Those are other languages' cells in a controller-owned file outside this review's
  artifact; flagged for the controllers of those cells, not for this lane.

## What I did NOT check

- The wave-level "120/120 provenance_ok" count (SOURCE.md line 15) — a controller claim
  over all W3 lanes; not per-artifact verifiable here. This unit's provenance slice was
  verified directly (checks 1-2).
- The other four language artifacts of this unit (cabol/pascard/karda/clog) — out of
  scope for this per-artifact review; read only where precedent or unit-consistency
  evidence was needed (their LIMITATIONS sections, and CU-201/CU-108/CU-144/CU-017/
  CU-084 adabasic precedents).
- `dune exec adabasic -- parse …` literally — the ask directs the installed-binary form
  `_build/install/default/bin/adabasic parse …`, which I ran (check 4); building is
  forbidden. The binary was present and runnable; no missing/stale-executable finding.
- The corpus catalogue row CC-0203 itself — taken from the review ask as ground truth
  (row id, category, license); no corpus catalogue file was consulted.
- Semantics beyond the source text (e.g. Helios `.trace` semantics taken as
  diagnostics-only from the language's documented behavior, consistent with the accepted
  CU-201 and CU-205 precedent cited by LIMITATIONS).
