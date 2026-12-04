# REVIEW — CU-226-bifrost-bridge × adabasic (W7 round 1)

- **Verdict: ACCEPT** (accepted-pending-route; a6_confirmed = true)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-30; W7 r1 per campaign plan T-21.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.abas`
  (sha256 `5aa13867fef25a2cd1c51a8e0310372335e223a8edb42695ce5b9323d8058149`, verified this session)
- **Corpus source of record:** `repositories/FluidTokens/ft-bifrost-bridge/3a6f29eb7c34/onchain/validators/bitcoin/peg-in.ak`
  (sha256 `68a46ce29155f1074b12a138c65ece05b50e79533fa0c57264c82c273ee974c6`, verified this
  session; read in full, 1334 lines).

## Six-class scoring

### 1. Fidelity (blocking) — PASS, no findings

The source is one tri-purpose Aiken validator `peg_in_validator` (peg-in.ak:95-98) with a
mint endpoint (:99-212), a withdraw endpoint (:214-497, Close :237-337 / CompletePegIn
:338-495), a spend endpoint (:499-519) and an else-fail fallback (:521-523), plus module
constants `mint_tag` (:32) and `peg_in_close_timeout_ms = 2_592_000_000` (:36). Every
policy-bearing element is accounted for:

- **Mint leg** — burn-only arm `[] -> True` (:115), `_ -> False` (:210), input_ref spent
  (:101-103), oracle ChainState ref-input read (:118-125), single script output (:127-130),
  amount>0 (:134-136), asset-name==hash (:100,:139), qty==1 (:142-146), datum equality
  (:148-150), MPF block inclusion (:152-159), tx merkle proof (:160-169), deposit binding
  (:179-186), created pinned to finite upper bound (:194-197): all named in the artifact
  banner (`.abas:46-68`) with line cites that I checked one-by-one against the source, and
  recorded wholesale in `LIMITATIONS.md` §adabasic ("Mint leg (:99-212) wholly
  inexpressible", with the same sub-legs listed).
- **Close leg** — owner authorization (:243-252), NeverSwept timeout+exclusion (:258-283),
  Duplicate NFT+membership (:284-310), PIR-NFT presence (:313-317), burn == −1 (:320-324),
  no-bridged-mint (:328-329): banner `.abas:70-84`, LIMITATIONS §adabasic line 52.
- **CompletePegIn leg** — CPI-8 NFT+burn (:361-367), singleton read (:373-378), CPI-9 swept
  membership (:384-389), BIP-322 over `"BFR-mint-v1:" ++ hex(sha2_256(mint_tag ‖
  peg_in_utxo_id ‖ serialise_data(recipient)))` (:400-414), recipient+exact amount
  (:417-423), CPI-trie NFTs (:432-451), insert (:458-463), value/address preservation
  (:465-469), exclusion (:471-475), total mint == peg_in_amount (:478-482): banner
  `.abas:86-101`, LIMITATIONS §adabasic line 53. I verified the message structure against
  source :400-414 (`#"3a"` = ASCII `:`) and `mint_tag`'s hex: `python3 -c
  'print("BFR-mint-v1".encode().hex())'` → `4246522d6d696e742d7631` = source :32; 30 days
  in ms = 2_592_000_000 = source :36.
- **Spend guard** (:499-519) and **else fallback** (:521-523): banner `.abas:103-110`,
  CASE ELSE comment `.abas:179-182`, LIMITATIONS §adabasic line 54 (correctly notes the
  guard shares CASE ELSE with the else fallback because it is redeemer-less).
- **Purpose not swapped:** header `.abas:8` records all three purposes verbatim
  ("minting/rewarding/spending (multi-purpose; built as spending)"); rendered on the only
  sanctioned boundary SPENDING (LD-A3/ABA-20); mint/withdraw recorded as fail-closed gaps
  (LIMITATIONS §adabasic line 50). This is the ask's sanctioned dual-purpose pattern,
  honestly recorded.
- **No silent simplification / no expressible subset dropped:** the only candidate
  expressible forms on this surface are `Ctx.Signers` membership and `Ctx.ValidityStart`
  comparisons; both would need `PegInDatum` fields (`owner_auth`, `created`) that cannot be
  decoded — the schema lives in `bifrost/types/peg_in.ak`, outside the pinned file
  (verified: `ls …/onchain/lib/bifrost/types/` shows peg-in.ak, general.ak, config.ak…),
  and ABA-03 forbids a fabricated USES module; the full validity interval named by LD-A3
  has no locked spelling (ABA-20 table). The artifact states exactly this
  (`.abas:112-131`). Reject-all is the ABA-22-sanctioned posture when the whole policy is
  inexpressible (DO precedent CU-017 `.abas:48,57,63,65`, accepted pilot r2).
- **Net acceptance relation stated:** "accepts nothing — strictly stronger than the source
  … must not be deployed in the source's place" (LIMITATIONS §adabasic line 59,
  `.abas:133-145`). All four CASE bodies REJECT — verified by code-line census (16 code
  lines, see class 2).

### 2. Surface legality (blocking) — PASS, no findings

Code-line census of the artifact (every non-comment line, python3 script this session):
`.abas:147` `CONTRACT FamilyBifrostPegIn`, `:148` `TARGET PlutusV3`, `:150`
`VALIDATOR PegIn`, `:151` `SPENDING CONTEXT Ctx`, `:153` `SELECT CASE REDEEMER`, `:154/:162/:170`
`CASE Mint|Close|CompletePegIn`, `:161/:169/:177/:183` `REJECT "…"`, `:178` `CASE ELSE`,
`:184` `END SELECT`, `:185` `END VALIDATOR`, `:186` `END CONTRACT`. Each is sanctioned:
fixture `test/family/locked_fc01/family_vesting_claim.abas:1-2,5-6,14-15` (CONTRACT /
TARGET PlutusV3 / VALIDATOR / SPENDING CONTEXT Ctx / END VALIDATOR / END CONTRACT),
LD-A4 supplemental (`PHASE8-DESIGN-ACTIONS.html` id="ld-a4": `SELECT CASE REDEEMER` /
`CASE Claim` / `REJECT "refund is unavailable"` / `CASE ELSE` / `END SELECT`), ABA-06
(quoted REJECT). No USES/DIM is legal (ABA-01 `USES*`; accepted precedents CU-095 `.abas`
and CU-225 `.abas:45` have none — CU-225 explicitly records "no USES and no DIM"). Comment
form is apostrophe-only throughout; no `*>`, `(*`, `%`, `//` leakage; byte check: 0 tabs,
0 non-ASCII bytes, no trailing whitespace, LF endings (python3 byte scan). The pre-lock
route's rejection is the fixture's own `TARGET PlutusV3` spelling — the locked fixture
fails the route identically (`family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires
a dotted target name`, exit 1, reproduced this session) — so the rejection is pre-lock
route evidence, not an artifact defect (rubric §5 / A6).

### 3. Idiomaticity (quality) — PASS, no rewrite required

- Naming ABA-17: `Family<Unit><Phrase>` → `FamilyBifrostPegIn`; one PascalCase validator
  `PegIn`; short `Ctx`; UPPERCASE keywords.
- Layout ABA-18/ABA-12: four-space-per-level indent; CASE at 8, bodies at 12 — identical
  shape to accepted CU-017 (`.abas:37-66`) and CU-225 (`.abas:126-158`); per-leg rationale
  comments per ABA-10; every path terminates explicitly (ABA-05: each CASE body ends in
  REJECT; totality via CASE ELSE per ABA-12).
- REJECT messages are short lowercase sentences, matching CU-017's accepted style.
- Prose-banner-to-code ratio (145/16) is in family with accepted CU-225 (141 comment / 18
  code lines); FC00–FC07 examples are naming/layout authority only here (style guide
  tier 3) and the artifact's statement idiom matches their linear readable style.
- Observations, non-blocking: (a) CASE labels mix an endpoint name (`Mint`) with the
  withdraw redeemer's constructors (`Close`, `CompletePegIn`) — disclosed as a row-subject
  judgment in LIMITATIONS §adabasic (line 62); labels carry no policy weight in a
  reject-all shell. (b) Header keys are lowercase (`unit-id:` …), matching the accepted
  campaign convention since the pilot (CU-017 `.abas:1-12`) rather than the style guide's
  capitalized illustration — convention-consistent, and ABA-02 states the keys are
  campaign metadata, not language syntax.

### 4. Honesty (blocking) — PASS, no findings

Every auditable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md §adabasic was tested:

- sha256 of source and artifact: reproduced (see header); `mint_tag` hex decoded;
  30-day arithmetic verified; all ~40 banner/LIMITATIONS line citations checked against
  the full source read (all correct).
- "the pinned source file itself carries no license header" (LIMITATIONS §adabasic
  uncertainties): confirmed by the full read (lines 1-27 are `use` imports; no SPDX/header
  anywhere).
- "PegInDatum/BridgeState schemas live in bifrost/types/peg_in.ak and companion modules,
  not in the source file": confirmed by `ls` of `onchain/lib/bifrost/types/`.
- Lane's claimed checks ("shasum on the source … header token-order, comment-form, tab,
  ASCII and layout checks"): the tab/ASCII/layout claims re-verified independently (pass).
- "Parse route NOT run — prohibited by the work order; controller verifies": consistent
  with VERIFICATION.md being controller-run; the controller's recorded diagnostic matches
  my byte-for-byte reproduction. No fabricated verification data found; the net acceptance
  relation is stated in the required weaker/stronger form and is true of the bytes (all
  legs REJECT).
- SOURCE.md §adabasic endpoint line-cites (:95-98, :99, :214, :499, :521-523) all verified.
- Citation-quality note (non-blocking): LIMITATIONS cites "CU-083/CU/095/CU-225
  precedent" for no-USES; CU-095 (W3 r1) and CU-225 (W4 r2 FINAL) are accepted
  (coverage.jsonl), CU-083 is a same-wave queued sibling (authored-pending-review, W7 r1).
  The claim's actual authority (ABA-03) plus the two accepted precedents hold regardless.

### 5. License / provenance (blocking) — PASS, no findings

12-key header complete (`.abas:1-12`) and consistent with SOURCE.md and coverage.jsonl
(row 758): unit-id, corpus-row CC-0226, repo, commit 3a6f29eb…, path, source sha256
(verified), license `unknown` recorded verbatim — W7 user-ruling promotion with empty
corpus license record; judged as disclosure only per the ask (the license question itself
was settled by the user 2026-09-30); never upgraded or omitted, and additionally disclosed
in LIMITATIONS §adabasic uncertainties. Base commit, date 2026-09-30, lane
`w7-cu-0226-adabasic` (matches the registry's wave convention `w<N>-cu-<NNNN>-adabasic`,
e.g. w1-cu-001-adabasic … w7-cu-0226-adabasic). Reviewer field reads `queued` (with a
non-claiming parenthetical that is the W7 wave convention, cf. CU-043 `.abas:12`,
CU-083): correct for a round-1 artifact per the ask — no reviewer id asserted.

### 6. Parse evidence (blocking) — PASS, no findings

VERIFICATION.md §adabasic records command (`dune exec adabasic -- parse <artifact>` via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`…CU-226-bifrost-bridge.abas:148:1: [ABAS-E2101] TARGET requires a dotted target name`.
I reproduced it myself this session from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.abas`
→ identical diagnostic, `EXIT=1`. Line 148 is `TARGET PlutusV3`, the fixture's own
normative spelling (LD-A3 table; the locked fixture fails at its line 2 with the same
ABAS-E2101).

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (16-code-line census against fixture + LD-A4; the rejecting form is
the fixture's own TARGET spelling). (b) The parse failure is reproduced and logged
(VERIFICATION.md §adabasic; my reproduction above). The artifact qualifies for
accepted-pending-route recording.

## Checks run (this session)

1. `shasum -a 256` on artifact and corpus source — both match the pins.
2. Full read of `peg-in.ak` (1334 lines) and the artifact (186 lines).
3. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, ABAS-E2101 at 148:1
   (matches VERIFICATION.md byte-for-byte); same command on
   `test/family/locked_fc01/family_vesting_claim.abas` → exit 1, ABAS-E2101 at 2:1.
4. Byte-level artifact hygiene via python3: 0 tabs, 0 non-ASCII, no trailing whitespace,
   LF-only, plus full code-line census (16 code lines listed in §2).
5. Line-citation audit of artifact banner + LIMITATIONS + SOURCE.md against the source.
6. `python3` decodes: mint_tag hex, 30-day ms arithmetic.
7. `ls` of `onchain/lib/bifrost/types/` (schema-external claim) and of the corpus unit
   directory; coverage.jsonl reads for CU-226 (row 758) and precedent units (CU-017,
   CU-095, CU-225, CU-043, CU-083); lane-id convention survey across waves.
8. Reads of REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture, LD-A3/LD-A4 sections
   of PHASE8-DESIGN-ACTIONS.html, CU-017/CU-225/CU-095 accepted artifacts.

## What I did NOT check

- No `dune build` / `make` (prohibited by the ask); I used the pre-existing
  `_build/install/default/bin/adabasic` binary, which was present and executable.
- The controller-process claims I cannot observe ("each lane re-verified independently
  (5/5 provenance_ok)", lane self-report contents) — bias control per plan §9; the
  substantive provenance fields were independently verified instead.
- Sibling-language cells (.cabol/.pascard/.karda/.clog) were read only as posture context;
  per the ask, unit-level posture divergence across languages is a controller
  reconciliation item, not a per-cell defect, and is not scored here.
- The underlying license question for CC-0226 (user-settled 2026-09-30); only the
  disclosure was judged.
- I did not execute any corpus code or write anything outside this dossier.
