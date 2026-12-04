# VERDICT: ACCEPT (accepted-pending-route) — CU-016-cardano-foundation-template-editable-nft × adabasic (W3 round 2, FINAL)

- reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md),
  after the Kimi allowance was exhausted
- date: 2026-09-28
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1fb2b9c91c36f`
- repo HEAD at review time: `b91113cfa` ("corpus-idiomatic: W3 revise round 1 (L-5) — 24/24
  lanes applied reviewer corrections"), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas`
  sha256 `bde50b4140361d301151018aca2585a2546f3ef8e3ea2faa57571f6dc3aaffb2` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value, the artifact header's source pin
  context, and the re-stamped coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is
  fixture/Phase-8/style-guide sanctioned (§3 inventory), and the route parse failure is
  reproduced by me and logged in VERIFICATION.md (§7). Per rubric §5 the artifact qualifies for
  `accepted-pending-route`; per the dispatch's verdict law this ACCEPT is FINAL at this round.
- corrections_verified (round-1 → current bytes): **applied-exactly** — one line per round-1
  finding below (§1).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w3-r2/CU-016-cardano-foundation-template-editable-nft-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus file read and hashed only); git used read-only (`rev-parse`,
  `log`); no dune build or make run (the pre-existing `_build/install/default/bin/adabasic`
  binary was invoked for the prescribed parse gate only).

## 0. Verdict in one paragraph

Round 1 (Kimi K3, `reviews/w3-r1/…-adabasic/REVIEW.md`) returned REVISE on a single class-3
finding: the DIM typed its local with the *module* name (`ReferenceNftDatumV1`) where the
fixture pattern and all prior-wave precedent type it with the *datum type* the module provides.
That correction is now applied exactly on the current bytes (`.abas:88` reads
`DIM RefNftState AS ReferenceNftDatum = Ctx.Datum`), the controller re-gate and coverage
re-stamp happened as the round-1 handoff required, and I re-scored the whole artifact afresh
under all six rubric classes: fidelity, surface legality, honesty, license/provenance and parse
evidence are all clean, and I found no new defect introduced by the revision — the edit changed
one identifier token inside an already-sanctioned `DIM … AS … = Ctx.Datum` form, resolved the
internal contradiction round-1 flagged (the artifact's own schema note at :74-77 says the module
"names the source's own datum type ReferenceNftDatum", which the DIM now actually spells), and
aligned the artifact with 100% of corpus precedent for the `module XV1` / `type X` pairing
(my grep: zero `V1`-suffixed DIM types remain anywhere in the corpus). Verdict: ACCEPT,
recorded accepted-pending-route (route rejects the locked `TARGET PlutusV3` spelling; A6
confirmed).

## 1. Round-1 corrections — verification on current bytes

Round-1 dossier (`reviews/w3-r1/CU-016-…-adabasic/REVIEW.md`) issued exactly one correction
(its §0 item 1; its F-1 is the same finding):

1. **F-1 / §0-1 (class 3, DIM type name): applied-exactly.** Required:
   `.abas:88` `DIM RefNftState AS ReferenceNftDatumV1 = Ctx.Datum` →
   `DIM RefNftState AS ReferenceNftDatum = Ctx.Datum`. Current bytes at :88 (my Read):
   `    DIM RefNftState AS ReferenceNftDatum = Ctx.Datum` — the exact sanctioned form, nothing
   else on the line changed. The file remains 119 lines (`wc -l` this session), line 80 remains
   `TARGET PlutusV3` (round-1's predicted invariant, confirmed by my parse reproduction failing
   at :80), and every structural detail round-1 described (header :1-12, comments :14-77, body
   :79-119, REJECTs at :104/:112/:116) matches the current bytes — i.e. the revision was the
   minimal one-token edit round-1 requested. (I could not byte-diff against the round-1
   artifact `e6088df8…` because those bytes are not available to me; the sha256 change to
   `bde50b41…` is consistent with the single-token edit and everything else I can check is
   unchanged.)
   - Round-1's controller handoff items — re-run the mechanical gate on the corrected bytes and
     re-stamp coverage.jsonl — are both done and verified: VERIFICATION.md adabasic row reads
     "re-gated post w3-r1-revise 2026-09-28" with exit 1 and the same `:80:1 [ABAS-E2101]`
     diagnostic; the coverage.jsonl row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`,
     read-only) carries `"artifact_sha256": "bde50b41…"` (matches my shasum), `"revision":
     "w3-r1-revise (2026-09-28)"`, `"parse_exit": 1`, `"parse_state":
     "parse-rejected-route-prelock"`.

## 2. Fidelity (blocking) — PASS

Corpus source read IN FULL this session:
`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/editable-nft/fullstack/scalus/EditableNftValidator.scala`
(198 lines by `wc -l`), sha256 verified by my own `shasum -a 256` →
`bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59` — matches the dispatch,
the artifact header (:6), and SOURCE.md (:9). The source is a `DataParameterizedValidator`
with a mint endpoint (:58-112) and a spend endpoint (:118-173). Mapping, leg by leg:

- **Datum decode** `d.getOrFail(DatumRequired).to[ReferenceNftDatum]` (:125) — expressed:
  `DIM RefNftState AS ReferenceNftDatum = Ctx.Datum` (.abas:88), with the failure-semantics
  comment (.abas:85-87) accurately matching ABA-07 ("a missing/malformed datum … rejects at the
  `DIM`"). The decoded local is deliberately never referenced — my grep: `RefNftState` occurs
  only at :88 — disclosed in-artifact (:60-66) and in LIMITATIONS (adabasic bullet 10).
- **Redeemer discrimination** `redeemer.to[SpendRedeemer] match` (:135) over
  `Spend(userNftInputIndex, refNftOutputIndex)` / `Burn(userNftInputIndex)` (:34-37) —
  expressed as `SELECT CASE REDEEMER` / `CASE Spend` / `CASE Burn` / `CASE ELSE` (.abas:90-117),
  source order preserved; `CASE ELSE` correctly carries the source's decode failure on any
  other redeemer data (:135; comment .abas:113-116). Payload indices dropped — recorded
  (LIMITATIONS bullet 7; ABA-20 table row "Redeemer binding beyond LD-A4's bare REDEEMER",
  `sections/adabasic.md:289`).
- **Spend arm legs** (:136-161): own policy id from the spent output's script credential
  (:126-130), user-token presence (:137-141), continuation output address + quantity-1
  (:143-148), continuation inline-datum decode (:150-152), sealed whole-datum equality
  (:155-157), unsealed tokenId equality (:158-160) — every leg correctly identified as
  inexpressible (ABA-08 context projections; ABA-16/FAM-2 no bytestring literal/concat;
  ABA-20), every leg recorded in LIMITATIONS bullets 2-5 and in the in-arm comment
  (.abas:92-103); the arm fails closed with `REJECT "reference nft edit cannot be verified"`
  (.abas:104).
- **Burn arm** (:162-170): mint `quantityOf … === -1` for both CIP-68 names (:166-169) —
  inexpressible (no mint-field access, ABA-08/ABA-20), recorded (LIMITATIONS bullet 8, comment
  .abas:106-111), arm fails closed `REJECT "burn cannot be verified"` (.abas:112). The source
  binds `userNftInputIndex` at :162 without consulting it — no policy lost by not carrying it.
- **Mint endpoint** (:58-112) with its `Data` seed parameter (:59) — dropped as a purpose gap,
  honestly recorded: header `' purpose: spending` (:8), header comments (:25-35), LIMITATIONS
  bullet 1, SOURCE.md adabasic row ("Purpose (header): spending"). No purpose swap: the
  validator rendered is the spending one (the only sanctioned purpose, ABA-20), and the drop is
  disclosed — per the dispatch's dual-purpose rule ("judge the recording, not the gap") the
  recording is complete and accurate, and matches the accepted CU-012 precedent (`' purpose:
  spending` on the dual-purpose Scalus crowdfund — verified by my grep of CU-012 `.abas:8`).
  The spend endpoint's own unused `param: Data` copy (:119) carries no policy; nothing is lost.
- **CIP-68 labels** `hex"000643b0"` / `hex"000de140"` (:179-180, documented :175-177) —
  inexpressible (no bytestring literal/concatenation spelling, FAM-2 open decision, ABA-16),
  recorded in-artifact (:48-51) and LIMITATIONS bullet 6. The constants are named in comments,
  not fabricated as literals — correct per ABA-16.
- **Source line-reference audit** — every `:NN` citation in the artifact comments and the
  adabasic LIMITATIONS section was checked against my full source read: :13-18, :34-37, :39-47,
  :53, :58-112, :59, :67, :73-88, :91-100, :101-110, :118-173, :125, :126-130, :135, :136-161,
  :137-141, :143-148, :150-152, :155-157, :158-160, :162-170, :166-169, :175-180 — **all
  exact**. (Round-1's dossier called the source "199 lines"; `wc -l` says 198 — a trivial
  miscount in that dossier, not an artifact defect; no citation references line 199.)
- **Net acceptance relation** — stated in-artifact (:68-72: "the artifact accepts no spends at
  all … strictly stronger than the source") and in LIMITATIONS bullet 5; accurate: the artifact
  contains no `ACCEPT` and every `CASE` ends in `REJECT`, so it accepts nothing — a strict
  subset of the source's acceptance set. The ABA-22 rung-b choice is justified where it must be
  (.abas:56-58: accepting "would authorize an unverified state transition") and follows the
  accepted CU-017 reject-all ladder (CU-017 `.abas:48,57,63,65` — verified by my read of that
  artifact this session: one REJECT per inexpressible leg plus `CASE ELSE → REJECT "unsupported
  redeemer"`).

No silent simplification found. Class 1 clean.

## 3. Surface legality (blocking) — PASS

Complete form inventory of the artifact body (:79-119), each against its sanction:

| Form | Where | Sanction |
|---|---|---|
| `'` apostrophe comments (header + body) | :1-77, :85-87, :92-103, :106-111, :113-116 | LD-A3 / ABA-02; fixture :9 |
| `CONTRACT FamilyEditableNft` … `END CONTRACT` | :79, :119 | fixture :1,15; ABA-01 (my grep: exactly one `^CONTRACT `) |
| `TARGET PlutusV3` | :80 | fixture :2; ABA-03 DO (locked spelling) |
| `USES ReferenceNftDatumV1` (one module per line) | :81 | fixture :3; ABA-03; stand-in disclosed :74-77 + LIMITATIONS bullet 9 |
| `VALIDATOR EditableNft` + `SPENDING CONTEXT Ctx` | :83-84 | fixture :5-6; ABA-04 |
| `DIM RefNftState AS ReferenceNftDatum = Ctx.Datum` | :88 | fixture :7 verbatim shape; ABA-07 |
| `SELECT CASE REDEEMER` / `CASE Spend` / `CASE Burn` / `CASE ELSE` / `END SELECT` | :90-117 | LD-A4 supplemental form, verbatim ABA-12 DO (`sections/adabasic.md:187-199`) |
| `REJECT "…"` (quoted message, no codes) | :104, :112, :116 | ABA-06; LD-A4 `REJECT "refund is unavailable"` |

- No invented syntax: my grep for pre-lock/foreign forms (`WITH`, `MATCH`, `WHEN`,
  `TRANSACTION_*`, `CONST`, `MINTING`, `Context.Tx`, `plutus v3` pragma) over non-comment lines
  returned nothing (ABA-19 one-surface discipline).
- No cross-language leakage, no embedded UPLC, no pseudo-imports (A7).
- The W3 minting-shell caveat does not apply: the artifact uses no FC04 `Context.Tx.*` teaching
  forms and no pragma; context access is only `Ctx.Datum` via the DIM (my grep: `Ctx.` occurs
  at :88 in code, :61 in a comment) — inside the ABA-08 sanctioned projection set.
- `CASE ELSE` present, totality explicit (ABA-12); every path terminates in an explicit
  `REJECT` (ABA-05); no tabs (my `awk 'index($0,"\t")'` → 0 lines); file ends cleanly with
  `END VALIDATOR` / `END CONTRACT` (my `od -c` of the tail).

Class 2 clean; A6 confirmed (§7).

## 4. Idiomaticity (quality) — PASS, no findings

- **The round-1 finding is cured and now matches the normative pattern exactly.** The fixture
  pairs `USES VestingDatumV1` (module, fixture :3) with `DIM ClaimDatum AS VestingDatum =
  Ctx.Datum` (type, fixture :7); the artifact now pairs `USES ReferenceNftDatumV1` (:81) with
  `DIM RefNftState AS ReferenceNftDatum = Ctx.Datum` (:88) — the `module XV1` / `type X`
  pairing of ABA-07 DO + ABA-17 ("Name shapes follow the fixture", `sections/adabasic.md:252-261`).
  Precedent re-surveyed by me this session: `grep -rn "DIM .* AS .* = Ctx.Datum"` over all 58
  corpus `.abas` files — **zero** `V1`-suffixed DIM types remain anywhere (CU-050's formerly
  `V1`-suffixed DIM, cited by round-1 as the only other instance, now reads
  `DIM LockState AS HololockerState`); the accepted pilot CU-017 `.abas:29,35` shows the same
  pairing (`USES EscrowDatumV1` + `DIM EscrowState AS EscrowDatum`), as do CU-005/CU-013/CU-041/
  CU-112 and the rest. The internal contradiction round-1 flagged is resolved: the schema note
  (:74-77) says the module "names the source's own datum type ReferenceNftDatum (:13-18)" and
  the DIM now spells exactly that type.
- Naming (ABA-17): `CONTRACT FamilyEditableNft` is `Family<Unit><Phrase>` PascalCase (cf.
  CU-017 `FamilyEscrowSwap`); validator name `EditableNft` is one PascalCase subject noun —
  corpus validator names are overwhelmingly subject nouns (my `grep -h "^VALIDATOR "` tally:
  `Vesting` ×5, `Escrow` ×5, `Auction` ×4, `Marketplace` ×3, …); context name `Ctx`; PascalCase
  typed local `RefNftState`; keywords UPPERCASE. No purpose-encoding relied on for meaning.
- Layout (ABA-18): apostrophe comments, one statement per line, 4/8/12-space indent per level,
  matching the accepted CU-017 SELECT-CASE layout exactly (CU-017 :37-66 vs artifact :90-117);
  header comment-key spelling matches the accepted-pilot convention byte-for-byte (CU-017 :1-12:
  lowercase `' unit-id:` … `' reviewer: queued`) — accepted precedent governs ABA-02's
  title-case exemplar, whose keys the guide itself calls "campaign metadata convention … not
  language syntax" (`sections/adabasic.md:86-87`).
- Idiom (ABA-10/ABA-22): the REJECT ladder carries one specific message per inexpressible leg
  ("reference nft edit cannot be verified" / "burn cannot be verified" / "unsupported
  redeemer"), each leg's source lines stated in its rationale comment — the CU-017 ladder form.

No non-idiomatic-but-legal construct remains. Class 3 clean.

## 5. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md and the adabasic section of LIMITATIONS.md against
reality; none credited as proof, all verified independently:

- SOURCE.md: row id CC-0016, repo `cardano-foundation/cardano-templates`, pin `cbc86fc5…`,
  path, source sha256 — all match the dispatch and my own `shasum -a 256` of the local source
  file. License MIT — matches dispatch. Base commit and translation date (2026-09-27) match the
  header and the coverage.jsonl row. adabasic row: artifact path and "Purpose (header):
  spending" match the artifact (:8). The wave-wide "120/120 provenance_ok" controller claim is
  verified only for this unit (both hashes re-verified by me); the other 119 rows were not
  re-hashed — see §8.
- LIMITATIONS adabasic bullets 1-11, each checked: mint unrenderable / only SPENDING sanctioned
  (ABA-20 table, `sections/adabasic.md:288` — bullet 1); own-policy-id, user-token,
  continuation address/quantity, continuation-datum, sealed/unsealed legs inexpressible
  (ABA-08/ABA-20 — bullets 2-5); CIP-68 name construction inexpressible (FAM-2 open decision,
  ABA-16 — bullet 6); redeemer payloads beyond bare selection unattested (ABA-20 :289 —
  bullet 7); burn-arm mint checks inexpressible (ABA-20 — bullet 8); USES stand-in disclosed
  (also in-artifact :74-77 — bullet 9); DIM local unused (my grep: `RefNftState` only at :88 —
  bullet 10); parse route not run by lane (bullet 11) — consistent with VERIFICATION.md
  recording the controller-side re-gate, which I reproduced (§7).
- The "strictly stronger than the source" net-relation claim is accurate (the artifact contains
  no ACCEPT; every CASE ends in REJECT) and appears both in-artifact (:68-72) and in
  LIMITATIONS bullet 5 — the ABA-22 sentence the style guide demands.
- Lane uncertainties are honest disclosures and their cited precedents check out: CU-012
  `' purpose: spending` (my grep of CU-012 `.abas:8`); the CU-017 reject-ladder form (my read).
- Post-revision consistency: the artifact's own schema note (:74-77) and the DIM (:88) now agree
  (round-1's contradiction is gone); VERIFICATION.md's "re-gated post w3-r1-revise 2026-09-28"
  matches coverage.jsonl's `"revision"` field and the re-stamped hash.

No overstated fidelity, no missing limitation I could identify, no fabricated verification
data. Class 4 clean.

## 6. License/provenance (blocking) — PASS

Artifact header (:1-12) carries every A1 field: unit-id, corpus-row CC-0016, source-repo,
source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path, source-sha256 (verified by
me), license MIT, purpose spending, base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`,
date 2026-09-27, lane `w3-cu-0016-adabasic` — matching the coverage.jsonl row for this artifact
byte-for-byte (my read: `"lane": "w3-cu-0016-adabasic"`, `"date": "2026-09-27"`,
`"artifact_sha256": "bde50b41…"`, `"revision": "w3-r1-revise (2026-09-28)"`). The lane id is
unit-based per ABA-24(2) (the pilot's CC-row-based ids are retired). `' reviewer: queued` (:12)
is correct for this round per ABA-24(1) and the dispatch: the artifact is unaccepted at review
time and the ledger — not the header — records the review (coverage row: `"review": "REVISE
(W3 round 1)"`, reviewer `kimi-k3/w3-r1/…`; my round-2 verdict is recorded by the controller
per A12). The translation date staying 2026-09-27 (the authoring date) with the 2026-09-28
revision recorded in coverage.jsonl/VERIFICATION.md follows round-1's explicit instruction that
the header stand as-is. MIT row — no license-hygiene issue (A8). Class 5 clean.

## 7. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md adabasic row records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock` (re-gated post w3-r1-revise 2026-09-28), diagnostic
`…/CU-016-…-nft.abas:80:1: [ABAS-E2101] TARGET requires a dotted target nam` (truncated in
file).

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1 and the diagnostic match VERIFICATION.md and the dispatch's expected first diagnostic
line (`…abas:80:1: [ABAS-E2…`). Line 80 is `TARGET PlutusV3` — the pre-lock route demanding the
retired dotted spelling (`TARGET Cardano.PlutusV3`, ABA-03 DON'T), i.e. the expected
locked-surface rejection: evidence, not a defect (rubric §5). The coverage.jsonl row records the
same state (`"parse_exit": 1`, `"parse_state": "parse-rejected-route-prelock"`,
`"gate_verdict": "OK"`).

**A6 determination: true.** (a) Every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned — the §3 inventory. (b) The parse failure is reproduced
by me above and logged in VERIFICATION.md. The artifact therefore qualifies for
`accepted-pending-route`.

## 8. Checks run (all by me, this session)

1. `shasum -a 256` on the artifact → `bde50b4140361d301151018aca2585a2546f3ef8e3ea2faa57571f6dc3aaffb2`
   — matches dispatch, coverage.jsonl (re-stamped), round-1 handoff expectation.
2. `shasum -a 256` on the local corpus source file → `bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59`
   — matches dispatch, artifact header :6, SOURCE.md :9.
3. `shasum -a 256` on the locked fixture → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
   — matches the style-guide pin (`sections/adabasic.md:9`); fixture read in full and matches
   the guide's verbatim reproduction.
4. Full reads: artifact (119 lines), corpus source (198 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, round-1 REVIEW.md, REVIEW-RUBRIC.md, `sections/adabasic.md`, locked
   fixture, accepted pilot CU-017 `.abas` (header + body).
5. Parse gate: `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic as
   recorded in §7 — reproduced, matches VERIFICATION.md and the dispatch.
6. Round-1 correction verification: line 88 read and compared token-by-token (§1); file length
   (`wc -l` → 119), line-80 content, and all structural details round-1 described re-checked.
7. Source line-reference audit: every `:NN` citation in the artifact comments and the adabasic
   LIMITATIONS section checked against my full source read (list in §2).
8. Precedent surveys (grep over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas`):
   DIM-type spellings (58 DIM lines; zero `V1`-suffixed types remain); validator-name tally;
   `^CONTRACT ` count = 1; CU-012 purpose token; CU-017 full-form comparison.
9. Mechanical form checks: `grep -n "RefNftState"` (only :88); `awk 'index($0,"\t")'` (0 tabs);
   pre-lock/foreign-form grep over non-comment lines (none); `Ctx.` usage grep (code: :88 only);
   `od -c` tail (file ends `END VALIDATOR\nEND CONTRACT\n`).
10. coverage.jsonl CU-016 adabasic row read (read-only) — lane/date/hash/parse-state/revision
    consistency verified.
11. `git rev-parse` / `git log -1` (read-only) for the HEAD recorded above.

## 9. What I did NOT check

- The other four languages' artifacts/sections of this unit (cabol, pascard, karda, cardalog):
  their SOURCE.md/LIMITATIONS/VERIFICATION entries were read for unit-level context only;
  auditing them is their own reviewers' cells.
- The wave-wide "120/120 provenance_ok" claim beyond this unit (only this unit's two hashes
  re-verified).
- The Phase 8 authority HTML was relied on through its mirror in `sections/adabasic.md`
  (LD-A3/LD-A4/FAM-1/FAM-2 quotations); I did not independently re-parse
  `PHASE8-DESIGN-ACTIONS.html` line-by-line.
- No byte-level diff against the round-1 artifact bytes (`e6088df8…` — not available to me);
  the revision's minimality is argued from line count, line-80 invariant, and round-1's
  structural description all matching current bytes (§1).
- No schema-product resolution behavior (none exists at the base pin; the DIM type-name
  correction is argued from the fixture pattern and corpus precedent, not a resolver run).
- The translator's and reviser's self-reports: not in the repo; neither requested nor
  reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md controller-assembled claims
  were audited, not credited.
- No builds, no tests, no corpus code execution; no writes outside this dossier.
