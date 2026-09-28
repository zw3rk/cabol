# VERDICT: REVISE — CU-016-cardano-foundation-template-editable-nft × adabasic (W3 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-27
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `ccb998320` ("fix(midnight): DEF-E-29 non-unit circuit without
  top-level return is rejected"), branch `integration/corpus-idiomatic-translation-20260917`
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas`
  sha256 `e6088df8b791b761ad52f7fddb028a4e773fa1318137d8c5edf35fd5f350b8c9` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- a6_confirmed: **true** — every locked-surface form in the artifact is fixture/Phase-8/style-guide
  sanctioned (§2 below), and the route parse failure is reproduced by me and logged in
  VERIFICATION.md (§6 below). Per rubric §5 the artifact qualifies for `accepted-pending-route`
  **once the single class-3 correction below is applied**; the correction is a one-token type-name
  edit at line 88, after the route's first failure point (line 80), so this A6 confirmation
  carries over to the corrected bytes provided nothing else changes; the controller should
  nonetheless re-gate the corrected bytes.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w3-r1/CU-016-cardano-foundation-template-editable-nft-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only
  (`rev-parse`, `log`); no builds run (the pre-existing `_build/install/default/bin/adabasic`
  binary was invoked for the prescribed parse gate only).

## 0. Verdict in one paragraph

This is a faithful, honest, fully sanctioned locked-surface translation of the expressible
subset of the Scalus editable-NFT spending validator: the datum-required decode is carried by
the DIM, the redeemer arms keep source order with explicit totality, every inexpressible policy
leg is REJECT-fail-closed (ABA-22 rung b) with a stated and accurate net acceptance relation,
every source line-reference I checked (about twenty) is exact, every testable SOURCE.md /
LIMITATIONS.md claim verified, and the parse gate reproduced byte-for-byte. The verdict is
REVISE for **one class-3 (idiomaticity) naming defect**: the DIM at line 88 types the decoded
local as `ReferenceNftDatumV1` — the *module* name — where the fixture pattern, the artifact's
own schema note, and 44/44 prior-wave precedent artifacts type it as the *datum type* the module
provides, i.e. `ReferenceNftDatum`. One-token correction below; no body-semantics change.

### Exact correction (rubric §2: cite the sanctioned form appealed to)

1. `CU-016-cardano-foundation-template-editable-nft.abas:88` — replace
   `    DIM RefNftState AS ReferenceNftDatumV1 = Ctx.Datum` with
   `    DIM RefNftState AS ReferenceNftDatum = Ctx.Datum`.
   Authority: the locked fixture pairs `USES VestingDatumV1` (module, fixture :3) with
   `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (type, fixture :7) — module `XV1` provides type
   `X` (ABA-07 DO, `sections/adabasic.md:136-138`; ABA-17 "Name shapes follow the fixture",
   `sections/adabasic.md:252-261`). The artifact's own schema note (:74-77) states the module
   "names the source's own datum type ReferenceNftDatum (:13-18)", so `AS ReferenceNftDatumV1`
   contradicts the artifact's own description of what the stand-in module provides — and under
   LD-A3 ("unresolved or ambiguous names fail checking", quoted at `sections/adabasic.md:99-101`)
   it is a latent resolution break the day a schema product lands. Precedent: my grep survey of
   every non-W3 `.abas` with a datum DIM (`grep "DIM .* AS .* = Ctx.Datum"` over
   `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas`, cross-tabulated with lane ids) shows
   **44/44** prior-wave artifacts use the unsuffixed type name (e.g. accepted pilot CU-017
   `.abas:29,35`: `USES EscrowDatumV1` + `DIM EscrowState AS EscrowDatum`); the only other
   `V1`-suffixed DIM type in the campaign is CU-050 `.abas:132`, itself a W3 sibling under
   review this round, not accepted precedent. The edit keeps the file at 119 lines, so line 80
   remains `TARGET PlutusV3` and the logged diagnostic stays representative; the controller
   should re-run the mechanical gate on the corrected bytes and re-stamp coverage.jsonl with the
   new artifact sha256.

## 1. Fidelity (blocking) — PASS

Source read in full: `EditableNftValidator.scala` (199 lines), sha256 verified
(`bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59`, matches dispatch + header
+ SOURCE.md). The source is a `DataParameterizedValidator` with a mint endpoint (:58-112) and a
spend endpoint (:118-173). Mapping, leg by leg:

- **Datum decode** `d.getOrFail(DatumRequired).to[ReferenceNftDatum]` (:125) — expressed:
  `DIM RefNftState AS ReferenceNftDatumV1 = Ctx.Datum` (.abas:88), with the failure-semantics
  comment at .abas:85-87 matching LD-A3/ABA-07 ("a missing or malformed datum rejects at the
  DIM"). The decoded local is deliberately never referenced (grep: `RefNftState` occurs only at
  :88) — disclosed in-artifact (:60-66) and in LIMITATIONS (adabasic bullet 9). Accurate.
- **Redeemer discrimination** `redeemer.to[SpendRedeemer] match` (:135) over
  `Spend(userNftInputIndex, refNftOutputIndex)` / `Burn(userNftInputIndex)` (:34-37) — expressed
  as `SELECT CASE REDEEMER / CASE Spend / CASE Burn / CASE ELSE` (.abas:90-117), source order
  preserved; `CASE ELSE` correctly maps the source's decode failure on any other redeemer data
  (:135, comment at .abas:113-116). Payload indices dropped — recorded (LIMITATIONS bullet 7;
  ABA-20 table row "Redeemer binding beyond LD-A4's bare REDEEMER", `sections/adabasic.md:289`).
- **Spend arm legs** (:136-161): own policy id from the spent output's script credential
  (:126-130), user-token presence (:137-141), continuation output address + quantity-1
  (:143-148), continuation inline-datum decode (:150-152), sealed whole-datum equality
  (:155-157), unsealed tokenId equality (:158-160) — all correctly identified as inexpressible
  (ABA-08 context projections; ABA-16/FAM-2 no bytestring literal/concat; ABA-20), all recorded
  in LIMITATIONS bullets 2-6 and in the in-arm comment (.abas:92-103), arm fails closed with
  `REJECT "reference nft edit cannot be verified"` (.abas:104).
- **Burn arm** (:162-170): mint `quantityOf … === -1` for both CIP-68 names (:166-169) —
  inexpressible (no mint-field access, ABA-08/ABA-20), recorded (LIMITATIONS bullet 6, comment
  .abas:106-111), arm fails closed `REJECT "burn cannot be verified"` (.abas:112).
- **Mint endpoint** (:58-112) with its `Data` seed parameter (:59) — dropped as a purpose gap,
  honestly recorded: header `' purpose: spending` (:8), header comments (:25-35), LIMITATIONS
  bullet 1, SOURCE.md adabasic row ("Purpose (header): spending"). No purpose swap: the
  validator rendered is the spending one and the drop is disclosed, per the dispatch's
  dual-purpose rule ("judge the recording, not the gap") — the recording is complete and
  accurate, and it matches the W2-accepted CU-012 precedent (`purpose: spending` on the
  dual-purpose Scalus crowdfund, CU-012 `.abas:8`) that LIMITATIONS' lane-uncertainty note cites.
- **CIP-68 labels** `hex"000643b0"` / `hex"000de140"` (:175-180) and name derivation
  (:176-177, :132-133) — inexpressible (no bytestring literal/concatenation spelling, FAM-2 open
  decision, ABA-16), recorded in-artifact (:48-51) and LIMITATIONS bullet 6. The constants are
  named in comments, not fabricated as literals — correct per ABA-16 ("record the gap instead of
  picking a spelling").
- **Source line-reference audit** — every reference in the artifact and the adabasic
  LIMITATIONS section checked against the source: :13-18, :34-37, :39-47, :53, :58-112, :59,
  :67, :73-88, :91-100, :101-110, :118-173, :125, :126-130, :135, :136-161, :137-141,
  :143-148, :150-152, :155-157, :158-160, :162-170, :166-169, :175-180 — all exact.
- **Net acceptance relation** — stated in-artifact (:68-72: "the artifact accepts no spends at
  all … strictly stronger than the source") and in LIMITATIONS bullet 5; accurate: the artifact
  rejects every spend, a strict subset of the source's acceptance set. The ABA-22 rung-b choice
  is justified where it must be (.abas:56-58: accepting "would authorize an unverified state
  transition") and follows the accepted CU-017 reject-all ladder (ABA-22 DO, CU-017
  `.abas:48,57,63,65` — verified by my read of that artifact). The source's Burn arm binding
  `userNftInputIndex` without consulting it (:162) carries no policy; not recording it is no gap.

No silent simplification found. Class 1 clean.

## 2. Surface legality (blocking) — PASS

Complete form inventory of the artifact body (:79-119), each against its sanction:

| Form | Where | Sanction |
|---|---|---|
| `'` apostrophe comments (header + body) | :1-77, :85-87, … | LD-A3 / ABA-02; fixture :9 |
| `CONTRACT FamilyEditableNft` … `END CONTRACT` | :79, :119 | fixture :1,15; ABA-01 |
| `TARGET PlutusV3` | :80 | fixture :2; ABA-03 DO (locked spelling) |
| `USES ReferenceNftDatumV1` (one module) | :81 | fixture :3; ABA-03; stand-in disclosed :74-77 |
| `VALIDATOR EditableNft` + `SPENDING CONTEXT Ctx` | :83-84 | fixture :5-6; ABA-04 |
| `DIM … AS … = Ctx.Datum` | :88 | fixture :7; ABA-07 (type-name issue is class 3, §3) |
| `SELECT CASE REDEEMER` / `CASE Spend` / `CASE Burn` / `CASE ELSE` / `END SELECT` | :90-117 | LD-A4 supplemental form, verbatim ABA-12 DO (`sections/adabasic.md:187-199`) |
| `REJECT "…"` (quoted message, no codes) | :104, :112, :116 | ABA-06; LD-A4 `REJECT "refund is unavailable"` |

No invented syntax, no pre-lock/locked mixing (ABA-19: no `WITH`, no `MATCH`/`WHEN`, no
`TRANSACTION_*` builtins, no `CONST`), no cross-language leakage, no embedded UPLC, no
pseudo-imports (A7). The W3-specific minting-shell caveat does not apply: the artifact uses no
FC04 `Context.Tx.*` forms and no `plutus v3` pragma. Context access is only `Ctx.Datum` via the
DIM — inside the ABA-08 sanctioned projection set. `CASE ELSE` present, totality explicit per
LD-A4/ABA-12. Every path terminates in an explicit `REJECT` (ABA-05).

Class 2 clean; A6 confirmed (see §6).

## 3. Idiomaticity (quality) — ONE FINDING (the verdict's basis)

- **F-1 (class 3, REVISE): DIM type named after the module, not the datum type.** .abas:88
  `DIM RefNftState AS ReferenceNftDatumV1 = Ctx.Datum`. The fixture's normative spelling pairs
  module `VestingDatumV1` with type `VestingDatum` (fixture :3 vs :7); ABA-17 makes fixture name
  shapes the standard and ABA-07's DO is the fixture DIM line. The artifact's own schema note
  (:74-77) says the stand-in module "names the source's own datum type ReferenceNftDatum" — so
  the DIM should name that type. Precedent survey (my grep over all non-W3 `.abas`, lane ids
  cross-tabulated): 44/44 prior-wave datum DIMs use the unsuffixed type name
  (`USES EscrowDatumV1` + `DIM … AS EscrowDatum`, accepted pilot CU-017 :29,35;
  `USES VestingDatumV1` + `AS VestingDatum`, CU-005/CU-041/CU-112; etc.); the sole other
  `V1`-suffixed DIM is W3 sibling CU-050 :132, not accepted precedent. A W3 artifact deviating
  from accepted precedent without recorded justification is an idiomaticity finding (dispatch
  law); the LIMITATIONS "lane uncertainties" note discusses the stand-in module but never
  justifies typing the DIM with the module name. Exact correction in §0. All other naming,
  layout, and idiom checks pass: `CONTRACT FamilyEditableNft` PascalCase with Family prefix
  (ABA-17, cf. CU-017 `FamilyEscrowSwap`), `Ctx`, PascalCase local `RefNftState`, UPPERCASE
  keywords, apostrophe rationale comments, one statement per line, 4/8/12-space indent matching
  the CU-017 SELECT-CASE layout exactly (CU-017 :37-66), no tabs (my `awk 'index($0,"\t")'`
  run: none), header comment-key spelling matches accepted-pilot convention byte-for-byte
  (CU-017 :1-12).

## 4. Honesty (blocking) — PASS

Audited every testable claim in SOURCE.md and the adabasic section of LIMITATIONS.md against
reality; none credited as proof, all verified independently:

- SOURCE.md: row id CC-0016, repo `cardano-foundation/cardano-templates`, pin `cbc86fc5…`,
  path, source sha256 — all match the dispatch and my own `shasum -a 256` of the local source
  file. License MIT — matches dispatch. Base commit and date match the header and the
  coverage.jsonl row. adabasic row: artifact path and "Purpose (header): spending" match the
  artifact (:8). The wave-wide "120/120 provenance_ok" controller claim is verified only for
  this unit (hashes match); the other 119 rows not re-hashed by me — see §7.
- LIMITATIONS adabasic bullets 1-10: each verified against the source and the style guide —
  mint unrenderable (ABA-20 table, `sections/adabasic.md:288`); own-policy-id/user-token/
  continuation/sealed/burn legs inexpressible (ABA-08, ABA-16, ABA-20); CIP-68 name construction
  inexpressible (FAM-2 open decision); redeemer payloads unattested beyond bare selection
  (ABA-20 :289); USES stand-in disclosed (also in-artifact :74-77); DIM local unused (grep:
  `RefNftState` only at :88); parse route not run by lane — consistent with VERIFICATION.md
  recording the controller-side run, which I reproduced (§6).
- The "strictly stronger than the source" net-relation claim is accurate (artifact accepts
  nothing) and appears both in-artifact (:68-72) and in LIMITATIONS bullet 5 — the ABA-22
  sentence the rubric demands.
- Lane uncertainties are honest disclosures, and their cited precedents check out: CU-012
  `purpose: spending` (CU-012 `.abas:8`, my read); the CU-017 reject-ladder form (verified).
- No overstated fidelity, no missing limitation I could identify, no fabricated verification
  data.

Class 4 clean.

## 5. License/provenance (blocking) — PASS

Artifact header (:1-12) carries: unit-id, corpus-row CC-0016, source-repo, source-commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, source-path, source-sha256 (verified), license MIT,
purpose spending, base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-27,
lane `w3-cu-0016-adabasic` — matching the coverage.jsonl row for this artifact byte-for-byte
(my read: `"lane": "w3-cu-0016-adabasic"`, `"date": "2026-09-27"`, `"artifact_sha256":
"e6088df8…"`), so the W1-r1 lane-id/date defect class does not recur here.
`' reviewer: queued` (:12) is correct per ABA-24(1): this artifact has not been through an
earlier review round (ledger `"review": "queued (W3 round 1)"`, `"reviewer": "queued"`).
Lowercase comment keys match the accepted-pilot convention (CU-017 :1-12) rather than ABA-02's
title-case exemplar — accepted precedent governs; no finding. SOURCE.md carries the same
provenance plus category/wave; consistent with the ledger. MIT row — no license-hygiene issue
(A8).

Class 5 clean.

## 6. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md adabasic row records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`, snapshot copy), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`…/CU-016-cardano-foundation-template-editable-nft.abas:80:1: [ABAS-E2101] TARGET requires a
dotted target nam` (truncated in file).

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-016-cardano-foundation-template-editable-nft/CU-016-cardano-foundation-template-editable-nft.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1 and the diagnostic match VERIFICATION.md and the dispatch's expected first diagnostic
line (`…abas:80:1: [ABAS-E2…`). Line 80 is `TARGET PlutusV3` — the pre-lock route demanding the
retired dotted spelling (`TARGET Cardano.PlutusV3`, ABA-03 DON'T), i.e. the expected
locked-surface rejection, evidence rather than defect (rubric §5). The coverage.jsonl row
records the same state (`"parse_exit": 1`, `"parse_state": "parse-rejected-route-prelock"`).

**A6 determination: true.** (a) Every locked-surface form the artifact uses is
fixture/Phase-8/style-guide sanctioned — the §2 inventory; the class-3 finding is a type
*identifier* choice inside a sanctioned form, not an unsanctioned construct, and lies after the
route's first failure point regardless. (b) The parse failure is reproduced by me above and
logged in VERIFICATION.md. The artifact therefore qualifies for `accepted-pending-route` once
the §0 correction lands and the controller re-gates.

## 7. Checks run (all by me, this session)

1. `shasum -a 256` on the artifact → `e6088df8…` — matches dispatch, header, coverage.jsonl.
2. `shasum -a 256` on the local corpus source file → `bb77f806…` — matches dispatch, header,
   SOURCE.md.
3. Full read: artifact (119 lines), corpus source (199 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.abas`.
4. Parse gate: `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic as
   recorded in §6.
5. Source line-reference audit: every `:NN` citation in the artifact comments and the adabasic
   LIMITATIONS section checked against the Scala source (list in §1).
6. Precedent surveys (grep/awk over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas`):
   DIM-type spellings cross-tabulated with lane ids (44/44 prior-wave unsuffixed type names);
   USES-module tally; full read of accepted pilot CU-017 `.abas` (ABA-22 DO exemplar); header
   read of W2-accepted CU-012 `.abas` (purpose-token precedent); CU-050 identified as a W3
   sibling, not precedent.
7. `awk 'index($0,"\t")'` on the artifact → no tabs; `grep -c '^CONTRACT '` → exactly one
   contract block.
8. `grep` on `RefNftState` → occurs only at .abas:88 (LIMITATIONS bullet 9 verified).
9. coverage.jsonl CU-016 rows read (read-only) — lane/date/hash/parse-state consistency
   verified for the adabasic row.
10. `git rev-parse` / `git log -1` (read-only) for the HEAD recorded above.

## 8. What I did NOT check

- The other four languages' artifacts/sections of this unit (cabol, pascard, karda, cardalog):
  their SOURCE.md/LIMITATIONS/VERIFICATION entries were read for unit-level consistency only;
  auditing them is their own reviewers' cells.
- The wave-wide "120/120 provenance_ok" claim beyond this unit (only this unit's two hashes
  re-verified).
- The Phase 8 authority HTML was relied on through its mirror in `sections/adabasic.md`
  (LD-A3/LD-A4/FAM-1/FAM-2 quotations); I did not independently re-parse
  `PHASE8-DESIGN-ACTIONS.html` line-by-line.
- The locked fixture's sha256 was re-run with the dossier hashing pass:
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` — matches the style-guide
  pin (`sections/adabasic.md:9`); fixture content read in full and matches the guide's verbatim
  reproduction.
- No schema-product resolution behavior (none exists at the base pin; the DIM type-name finding
  is argued from the fixture pattern and precedent, not from a resolver run).
- The translator's self-report: not in the repo; neither requested nor reconstructed (bias
  control, plan §9).
- No builds, no tests, no corpus code execution; no writes outside this dossier.

## 9. Revise-lane handoff (L-5)

One correction, §0 item 1 (`.abas:88`: `AS ReferenceNftDatumV1` → `AS ReferenceNftDatum`).
Nothing else is requested: the header, the fail-closed body, the comments, and the companions
stand as-is. A fresh lane applies the edit; the controller re-runs the mechanical gate on the
corrected bytes (expected: same exit 1 at :80) and re-stamps the artifact sha256 in
coverage.jsonl. This is this artifact's round 1; one revise round remains within the L-5 cap.
