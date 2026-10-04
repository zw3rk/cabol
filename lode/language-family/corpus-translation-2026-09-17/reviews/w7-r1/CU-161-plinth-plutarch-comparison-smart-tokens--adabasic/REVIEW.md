# REVIEW — CU-161-plinth-plutarch-comparison-smart-tokens- / adabasic — W7 round 1

**VERDICT: ACCEPT** (accepted-pending-route per A6: every form authority-sanctioned, route rejection reproduced and logged)

- **Unit:** CU-161-plinth-plutarch-comparison-smart-tokens- (corpus row CC-0161, Programmable tokens)
- **Language:** adabasic (`.abas`)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md), after the Kimi allowance was exhausted
- **Date:** 2026-09-30 (review executed 2026-10-02)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Round:** W7 review round 1 (campaign plan T-21); first review round for this artifact — header `reviewer: queued` is correct per ABA-24(1)
- **a6_confirmed: true** — (a) every locked-surface form used is fixture/Phase-8/style-guide sanctioned, and (b) the parse failure is reproduced by me and logged in VERIFICATION.md

## Scored classes

### 1. Fidelity — PASS (no findings)

The artifact is a fail-closed record (ABA-22 rung b): a single SPENDING shell whose
`SELECT CASE REDEEMER` has both source redeemer variants (`TransferAct`, `SeizeAct`) plus
`CASE ELSE`, each arm a plain quoted `REJECT` — accepts nothing. For such a posture the
fidelity test is whether every policy-bearing literal, branch, operator, and state
transition of the source is either traceable or recorded: I audited the 153-line header
narrative against the 1,161-line source line-cite by line-cite, and every leg of both
source validators is recorded with an accurate citation. Spot-verified (all accurate):

- `mkProgrammableLogicBase` policy (:1037-1058): stake-credential script argument
  (:1037), `txInfo'wdrl` withdrawals (:1040-1042), first-entry check (:1043-1046),
  disjunctive later-entry walk (:1047-1057), error at :1058 via `validateConditions`
  (:64-65) — source lines read and confirmed.
- TransferAct arm (:1089-1130): cached first withdrawal credential (:1090), `valueFromCred`
  aggregation with pubkey-signature (:513-517) / script-invocation (:518-523) staking
  witnesses and `perror` on unverifiable (:524), directory-node walk via `dropFast`
  (:692, :88-97) decoding `PDirectorySetNode{key,next,transferLogicScript}` (:693-699),
  bounding arm `currCS < nodeNext` (:704-719), equality arm with cached-script-or-invoked
  disjunction (:720-736), accumulation at :732, mint proof discipline (:1107-1122,
  :750-811, exhaustion :809), `isRewardingScriptInfo` (:454-455) and
  `outputsContainExpectedValueAtCred` (:562-644, :569-589, :621-641) — all confirmed at
  the cited lines.
- SeizeAct arm (:1131-1161): node read (:1135), key/issuer decode (:1136-1143), seized
  mint (:1144-1147, `tokensForCurrencySymbol` :279-306), five conditions (:1148-1160)
  including `processThirdPartyTransfer` (:938-1011, pair checks :917-921, ownership
  :914-915, script tag :931-933, `valueEqualsDeltaCurrencySymbol` :818-875,
  `subtractTokens` :328-374, balance invariant :949-958), issuer invocation (:1156),
  params-CS check (:1157), `enforceNSpendRedeemers` (:1017-1031 — the header's
  "entry at position inputIdxsLen is Spend with only non-Spend after" matches
  `dropFast # (n-1)` + head-tag-1 + non-Spend tail), length equation (:1159,
  `builtinListLengthFast` :108-120) — all confirmed.
- The header's error-site list (:65, :524, :718, :735, :792, :803, :809, :860, :865, :868,
  :934, :958) — every one verified as a `perror` site in the source.
- Redeemer variant names and payloads: verified against the sibling type file
  `src/SmartTokens/Types/ProgrammableLogicGlobal.hs`
  (`PTransferAct{ptransferProofs,pmintProofs}`, `PSeizeAct{pdirectoryNodeIdx,pinputIdxs,
  poutputsStartIdx,plengthInputIdxs}`) — the header's claim is exact.
- Subject selection (multi-validator source): `mkProgrammableLogicGlobal` rendered;
  `mkProgrammableLogicBase` documented as owed policy in the header (artifact lines
  20-28, 129-131) and in LIMITATIONS. The claimed one-validator-per-artifact convention
  is empirically true: I scanned all 154 campaign `.abas` files — zero have more than one
  `VALIDATOR` block. Disclosure judged per ABA-23; the base validator's whole policy is
  itself inexpressible (withdrawals access, ABA-08), so the narrative record is the
  correct rendering.
- Purpose never swapped: the header records `purpose: rewarding` — the source's actual
  purpose (pinned by `isRewardingScriptInfo` :454-455/:1125 and the test driver
  `withRewardingScript`, Builder.hs:429-438, which sets `scbScriptInfo = RewardingScript
  cred` at exactly :438) — and discloses that the shell is SPENDING only because that is
  the sole sanctioned purpose (CU-201 precedent, verified: CU-201-nft-mint.abas renders
  the identical fail-closed-record posture for an unexpressible `minting` purpose).
- Net acceptance relation stated: "accepts nothing (empty acceptance set; strictly
  stronger than the source on any shared input...)" (artifact lines 141-144) and
  restated in LIMITATIONS — satisfies ABA-22's mandatory relation sentence. The claim is
  accurate (empty accept set ⊂ source accept set).

No silent simplification: every inexpressible construct has a LIMITATIONS entry
(withdrawals/mint/inputs/outputs/reference-inputs/redeemers-map/script-info projections
ABA-08; iteration ABA-13; functions/fixpoints, AND/OR, value arithmetic, type
declarations/raw-Data unpacking, redeemer payloads, parameter constants ABA-20/FAM-2).

### 2. Surface legality — PASS (no findings)

The complete non-comment surface is 12 lines (verified by stripping comments):

```
CONTRACT FamilyProgrammableLogicGlobal / TARGET PlutusV3 / VALIDATOR ProgrammableLogicGlobal /
SPENDING CONTEXT Ctx / SELECT CASE REDEEMER / CASE TransferAct / REJECT "…" / CASE SeizeAct /
REJECT "…" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT / END VALIDATOR / END CONTRACT
```

Every form is sanctioned: `CONTRACT`/`TARGET PlutusV3`/`VALIDATOR`/`SPENDING CONTEXT Ctx`/
`END VALIDATOR`/`END CONTRACT`/apostrophe comments by the locked fixture
(`test/family/locked_fc01/family_vesting_claim.abas:1-15`, sha256 verified against
ABA-02's pin); `SELECT CASE REDEEMER` with bare constructor `CASE` labels, quoted
`REJECT`, `CASE ELSE`, `END SELECT` by the Phase 8 authority LD-A4 supplemental example
(extracted from `PHASE8-DESIGN-ACTIONS.html`: "SELECT CASE REDEEMER / CASE Claim / ACCEPT /
CASE Refund / REJECT \"refund is unavailable\" / CASE ELSE / REJECT \"unsupported
redeemer\" / END SELECT"). No `USES` is legal (ABA-01 marks it optional; no-USES posture
precedented at CU-085/086/087/166, all verified `USES=0`). No cross-language leakage: a
whole-file grep for `WITH `/`MATCH`/`TRANSACTION_`/`FOR EACH`/`CONST `/`GOTO`/`FUNCTION`
outside comments returned none; awk scan found 0 tab lines and 0 non-ASCII lines. The
`CASE ELSE` arm is correctly kept for totality: the redeemer's variant set is not
declared on this surface (redeemer binding beyond bare `REDEEMER` is unattested,
ABA-20), and CU-017 (accepted) uses the same shape. Route behavior is not the legality
test: the route rejection sits on the locked `TARGET PlutusV3` spelling itself (see
class 6) — evidence, not a defect (A6).

### 3. Idiomaticity — PASS (no findings)

Reads like the campaign's canonical fail-closed record: identical posture and voice to
accepted CU-201 (fail-closed record of an unexpressible purpose) and CU-017 (per-leg
`REJECT` ladder with source constructor names as bare CASE labels and
`"unsupported redeemer"` as the ELSE message — byte-identical message convention).
Naming per ABA-17 (`CONTRACT Family<Phrase>` PascalCase, short `Ctx`, PascalCase
validator); layout per ABA-18 (uppercase keywords, one statement per line, four-space
indent per level — verified in the stripped listing). Banner size (153 lines) and max
line length (123 chars) are within the accepted range (accepted CU-059 banner: 197
lines; accepted CU-043 max line: 155 chars). Header keys lowercase (`unit-id:`) match
the universal campaign convention (154/154 `.abas` use lowercase; 0 use the style
guide's capitalized sample spelling — the campaign convention governs).

### 4. Honesty — PASS (no findings)

Every testable claim in SOURCE.md/LIMITATIONS.md was audited; none overstated, none
contradicted by the bytes:

- Source sha256 `3720864b…a91d6a0` — verified by my own `shasum -a 256` (match).
- Artifact sha256 `dd30bfdd…bdb690` — verified (match).
- License corroboration "plinth-plutarch-paper-code.cabal line 5 independently declares
  BSD-3-Clause" — verified: line 5 is `license: BSD-3-Clause`; also verified the
  snapshot root carries no LICENSE file, as the pascard section states.
- W7 license-promotion disclosure present in the adabasic section ("user-ruling
  promotion whose corpus license record was empty or copyleft — disclosed here as
  instructed, not derived by me") — disclosure judged adequate per the review ask
  (the underlying ruling is the user's, settled 2026-09-30).
- "Purpose gap: source purpose is rewarding (drivers: withRewardingScript,
  Builder.hs:438)" — verified: `test/ProgrammableTokens/Test/ScriptContext/Builder.hs:429`
  defines `withRewardingScript`, and line 438 sets `scbScriptInfo = RewardingScript cred`.
- Redeemer variants per sibling `ProgrammableLogicGlobal.hs` — verified (see class 1).
- "one-validator-per-artifact convention across all accepted adabasic artifacts" —
  empirically verified (0 of 154 `.abas` have 2+ validators).
- No-USES precedents CU-085/CU-086/CU-087/CU-166 — verified (all `USES=0`).
- "Parse check not run (ask forbids…); controller verifies per A5/A6" — honest
  non-claim; the controller-run gate is in fact recorded in VERIFICATION.md and I
  reproduced it (class 6).
- The lane's disclosed source-internals uncertainty — that `isRewardingScriptInfo`
  (:454-455) tests ScriptInfo constructor index 2, which under the standard Plutus V3
  ScriptInfo order (Minting=0, Spending=1, Certifying=2, Rewarding=3) would be the
  certifying envelope, while the repo's drivers use RewardingScript — is accurate as an
  observation of the source (`#== 2` confirmed at :455) and honestly left unadjudicated.
  The artifact does not depend on the answer (it rejects every arm), so nothing hinges
  on it. This is disclosure beyond requirement, not a defect.
- Net acceptance relation stated and accurate (class 1).

### 5. License/provenance — PASS (no findings)

Header (artifact lines 1-12) carries all 12 A1 fields with correct values: unit-id
`CU-161-plinth-plutarch-comparison-smart-tokens-`, corpus-row `CC-0161`, source-repo
`seungheonoh/plinth-plutarch-comparison`, source-commit
`e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, source-path
`src/SmartTokens/Contracts/ProgrammableLogicBase.hs`, source-sha256 (verified), license
`BSD-3-Clause` (the ruled value, recorded verbatim; corroborated by the repo cabal),
base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date `2026-09-30`, lane
`w7-cu-0161-adabasic` (matches the W7 wave convention — census of W7 lane ids), purpose
`rewarding` with the spending-shell disclosure. `reviewer: queued` is correct — this is
the artifact's first review round (ABA-24(1): filled only by the controller after
ACCEPT). SOURCE.md mirrors all fields. W7 subject-selection and license disclosures are
present in LIMITATIONS. Unit-level posture divergence among the five languages (cabol
renders both entry points, pascard/adabasic render the global, karda registers no entry,
cardalog renders global_policy) is a controller reconciliation item per the review ask,
not a per-cell defect; each language's own disclosure is present in its section.

### 6. Parse evidence — PASS (no findings); A6 confirmed

VERIFICATION.md records the gate: command via `_build/install/default/bin/adabasic
parse`, exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line
`…CU-161-plinth-plutarch-comparison-smart-tokens-.abas:155:1: [ABAS-E210` (truncated).

I reproduced it myself, from `/Users/angerman/Projects/zw3rk/cabol`, exact command:

```
/Users/angerman/Projects/zw3rk/cabol/_build/install/default/bin/adabasic parse \
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.abas
```

Output: `…CU-161-plinth-plutarch-comparison-smart-tokens-.abas:155:1: [ABAS-E2101] TARGET
requires a dotted target name`, `EXIT=1`. Location and diagnostic code match
VERIFICATION.md's recorded prefix exactly. Line 155 of the artifact is `TARGET
PlutusV3` — the locked-surface spelling (LD-A3) that the pre-lock route rejects because
it wants a dotted name (`Cardano.PlutusV3`, ABA-03 DON'T). This is precisely the A6
case: the rejection stems from a sanctioned locked form, so the artifact qualifies as
accepted-pending-route; it must not be weakened to satisfy the pre-lock route.

## Checks run (all by me, this session)

1. `shasum -a 256` on the artifact → `dd30bfdd…bdb690` (matches ask).
2. `shasum -a 256` on the pinned source → `3720864b…a91d6a0` (matches ask and header).
3. Read the artifact in full (185 lines) and the source in full (1,161 lines).
4. `adabasic parse` reproduction (exact command above) → exit 1, `[ABAS-E2101] TARGET
   requires a dotted target name` at 155:1.
5. Line-cite audit of ~45 header citations against the source (all accurate; see class 1).
6. Sibling type file read (`Types/ProgrammableLogicGlobal.hs`) — redeemer variants verified.
7. `sed -n '1,10p' plinth-plutarch-paper-code.cabal` → `license: BSD-3-Clause` at line 5;
   snapshot root listing → no LICENSE file.
8. `grep -rn "withRewardingScript" test/…` + `sed -n '430,442p' Builder.hs` →
   `scbScriptInfo = RewardingScript cred` at :438.
9. Multi-validator census: `for f in $(grep -rl "^CONTRACT" . --include="*.abas"); do
   grep -c "^VALIDATOR" …` → 0 artifacts with 2+ validators.
10. Header-key/lane-id/purpose-key censuses over all 154 `.abas` (lowercase keys 154/154;
    W7 lane convention `w7-cu-NNNN-adabasic`; purpose parentheticals precedented).
11. No-USES precedent check CU-085/086/087/166 → all `USES=0`.
12. Banner-size and max-line-length comparison against accepted artifacts (153/123 within
    accepted 197/155 bounds).
13. Whole-file foreign-marker grep (WITH/MATCH/TRANSACTION_/FOR EACH/CONST/GOTO/FUNCTION)
    outside comments → none; awk tab/non-ASCII scan → 0/0.
14. Phase 8 authority extraction (LD-A3 boundary table, LD-A4 SELECT CASE supplemental,
    FAM-1, FAM-2) from `PHASE8-DESIGN-ACTIONS.html` via python html-strip.
15. Locked fixture read in full; style guide `sections/adabasic.md` read in full.

## What I did NOT check

- The controller process claims inside SOURCE.md ("controller pre-resolved and
  hash-verified provenance; each lane re-verified independently (5/5 provenance_ok)")
  are process metadata about lanes' internal actions; I cannot re-run other lanes'
  verification and credit nothing from it. The substantive claims those sentences rest
  on (hashes, license) I verified independently above.
- I did not run the other four languages' gates (their VERIFICATION.md entries) — out of
  scope for this per-artifact adabasic review.
- I did not build anything (per the ask: no dune build/make); the parse used the existing
  `_build/install/default/bin/adabasic` binary, which was present and current enough to
  produce the recorded diagnostic.
- Corpus-license registry fields (units.jsonl / campaign ledgers) were not read — the
  license question is user-settled (2026-09-30) and out of scope; I judged the
  disclosure only.
- The lane's observation about the source's ScriptInfo index-2-vs-Rewarding discrepancy
  was verified as faithful to the source bytes, but I did not adjudicate the upstream
  intent (neither did the lane; nothing in the artifact depends on it).

## Non-blocking observations (not findings)

- VERIFICATION.md truncates the recorded diagnostic at `[ABAS-E210`; the full first line
  ends `2101] TARGET requires a dotted target name`. Truncation is cosmetic; the prefix
  and location match my reproduction.
- The style guide's ABA-02 sample spells header keys capitalized (`Unit-ID:`); the
  artifact and all 154 campaign artifacts use lowercase. The campaign convention governs;
  recorded here so no future reviewer mistakes it for drift.

## Verdict law application

Zero findings across all six scored classes → **ACCEPT**. With the route rejecting and
a6_confirmed true, the artifact records as **accepted-pending-route** (rubric §5); no
revise round is owed.
