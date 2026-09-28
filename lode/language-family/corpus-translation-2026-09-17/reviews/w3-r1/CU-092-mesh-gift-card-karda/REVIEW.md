# Senior review — CU-092-mesh-gift-card × karda (W3 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; the
base-commit route rejects all locked-surface forms, reproduced and logged below)

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
  DEFECT-REMEDIATION-PACKET-2026-09-27.md §2). Date 2026-09-27. Campaign base
  commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.karda`
  (sha256 `d427ecc9e61447d1f83997737858e474f646936ca347e1d0bf3cddcb977f0c01`,
  verified by me with `shasum -a 256` — matches the ask).
- **Source of record:** corpus row CC-0092 (Mesh gift card, Apache-2.0),
  MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc,
  `packages/mesh-contract/src/giftcard/aiken-workspace-v2/validators/oneshot.ak`,
  sha256 `59abdd35d8549ef468239d11f154d0758f70af311951f048912aeaf22c7d81d9` —
  read in full (165 lines) and hash-verified by me against the pinned corpus
  copy. Matches the ask and the artifact header.
- **Authorities used:** `sections/karda.md` (KRD-01..KRD-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` (read; sha not re-derived,
  style-guide pin accepted), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (Karda passages extracted and quoted below), prior-wave accepted karda
  artifacts as precedent.

**Blocking findings: none. Quality findings: none.** Two non-blocking
observations recorded at the end. Per-class scoring with evidence follows.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `oneshot.ak` is either stated in the artifact
or recorded as a gap; the one global deviation (fail-closed) is disclosed with
the KRD-17 net-relation sentence. I read the source in full and checked each
element:

| Source element | oneshot.ak | Artifact/limitation record | Verdict |
|---|---|---|---|
| `redeem` spend: datum/redeemer/input ignored (`_d`,`_r`,`_input`) | :11 | artifact :16-18, :54-59; LIMITATIONS karda bullet 5 | traced |
| single-pair destructure of `mint \|> assets.tokens(policy_id) \|> dict.to_pairs()` | :13-16 | artifact :19-21, :38-43, :108-115; LIMITATIONS bullet 2 (KRD-15(5),(6)) | traced, gap recorded |
| `amount == -1 && asset_name == token_name` | :17 | artifact :20-21, :40-45, :110-111; LIMITATIONS bullet 2 (KRD-12 byte-array spelling) | traced, gap recorded |
| `else(_) { fail }` default-reject, both validators | :20-22, :47-49 | artifact :34-35; subsumed by fail-closed posture | traced |
| `Action { Mint, Burn }` redeemer | :25-28 | artifact :23-24, :77-78; LIMITATIONS bullet 3 (KRD-15(4)) | traced, gap recorded |
| `gift_card` mint: same destructure under own `policy_id` | :31-36 | artifact :24, :71-74 | traced |
| Mint arm: `list.find(inputs, … == utxo_ref)` one-shot guard | :39-40 | artifact :25-28, :67-71; LIMITATIONS bullet 4 (KRD-15(5), KRD-12, KRD-19(3)) | traced, gap recorded |
| Mint arm: `amount == 1 && asset_name == token_name` | :41 | artifact :28-29, :71-74 | traced |
| Burn arm: `amount == -1 && asset_name == token_name` | :43 | artifact :30-31, :74-75 | traced |
| redeem↔burn coupling (success_redeem conjunction) | :121-134 | artifact :31-34 | traced |
| validator parameters `token_name`/`policy_id` (redeem), `token_name`/`utxo_ref` (gift_card) | :10, :30 | artifact :80-89; LIMITATIONS bullet 6 (KRD-19(3) datum relocation, disclosed trust-model change) | traced |
| mocktail tests/builders | :52-164 | artifact :100-102; LIMITATIONS bullet 8 (CU-041 disposition — verified: CU-041 `.karda:36-37` records the same) | traced, gap recorded |

- **Purpose not swapped:** the source is dual-endpoint (spend `redeem` + mint
  `gift_card`). Karda's locked surface has no minting combinator (KRD-15(2)),
  so the artifact states the expressible purpose (spending) and records the
  minting half as a kept-contract gap (artifact :37-38, :61-78; LIMITATIONS
  bullet 1: "artifact coverage is spending-only"). Per the review ask this is
  judged on the recording, which is complete and honest. The header purpose
  field `spending/minting` (:8) follows the 12-artifact dual convention in
  source-file order (grep across all 76 karda artifacts; cf. pilot-accepted
  CU-005, W1 CU-061, W2 CU-116).
- **No silent simplification / no surrogate:** the fail-closed `0b` is the
  KRD-17(b) posture with the required net-relation sentence in both header
  (artifact :51-59: "strictly stronger — this artifact rejects every spend; it
  accepts nothing the source accepts and nothing it rejects") and LIMITATIONS
  bullet 2. The no-weaker-surrogate rationale is stated (artifact :45-49:
  dropping the burn condition would admit spends that keep the token alive).
  I independently confirmed no leg of the spending body is expressible: the
  only leg reads the mint field (KRD-15(6)), traverses a Value token map
  (KRD-15(5)), and compares byte arrays (KRD-12 open spelling) — none
  sanctioned on the locked surface.
- Spot-checked every source line citation in the artifact header
  (:10-23, :11, :12-17, :20-22, :25-28, :30-50, :31-36, :38-42, :39-40, :41,
  :43, :47-49, :52-164, :121-134) — all accurate against my full source read.

## Class 2 — Surface legality (blocking): PASS

The artifact's complete executable surface (extracted by stripping comments —
`grep -vE "^\s*/|^$"`) is exactly nine lines, each fixture-shaped:

- `imports:`PlutusV3`RedeemDatumV1;` — fixture `family_vesting_claim.karda:2`
  shape (`imports:`PlutusV3`VestingDatumV1;`); per-unit datum-module naming is
  the adjudicated campaign convention (CU-011 `CrowdfundDatumV1` carries the
  identical "locked module form, resolved from the installed module set"
  comment block, CU-011 `.karda:78-89`; also CU-019, CU-144, CU-094).
- `redeemLogic:{[tx;datum] … 0b };` — fixture :3-7 shape; `0b` is a Boolean
  atom (KRD-12), and Phase 8 authority: "Thus 0b rejects and 1b becomes the
  required V3 Unit success" and "Non-Boolean and vector policy results fail
  checking; 0b rejects; 1b returns actual UPLC Unit" (extracted from
  PHASE8-DESIGN-ACTIONS.html). KRD-15(8)'s "confirm with review" on the
  constant-Boolean-result policy: **confirmed** — the registered bare-`0b`
  posture appears in 29 prior karda artifacts (census grep, incl. accepted
  CU-006/013/014/016/017/019/024/025/026/030/033/040/042/050/106/117/123/124/
  131/135/138/147/149/152/164/207/210/211/213).
- `compiledValidator:PlutusV3.spendingValidator[ RedeemDatumV1.RedeemDatum;
  redeemLogic ];` — fixture :10-13 shape (KRD-03(3)); qualified datum reference
  per KRD-14.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` — fixture
  :16 (KRD-03(4)/KRD-05); exactly one entry registered; the minting endpoint
  is deliberately NOT registered (KRD-15(2) + CU-084/CU-201 no-minting-entry
  disposition — CU-084 `.karda` verified: no exportValidator at all).
- One layer only (KRD-01): no `plutus: v3`, no `ctx:` preamble, no percent
  comments, no `on Tag:` dispatch, no dossier algebra, no `cast`/`constrTag`/
  `unwrapJust` in artifact code (KRD-04 keeps those in the adapter). Layer
  cited in header (artifact :15 "translated onto the locked Karda surface").
- No Unicode glyphs: perl byte count of non-ASCII = 0 (KRD-13).
- W3 minting-teaching-route rule N/A: the artifact uses no
  `Context.Tx.MintsExactlyOne`/`AuthoritySpent` forms and no v3 pragma.
- **A6:** route behavior is not the legality test — the parse failure is the
  pre-lock route rejecting locked surface (style-guide verification note;
  HARNESS.md baseline). Reproduced by me, see Class 6.

## Class 3 — Idiomaticity (quality): PASS, no findings

- Fixture-mirroring skeleton comments (artifact :106, :119-121, :127 echo
  fixture :1, :9, :15 nearly verbatim, adapted to RedeemDatum — the exact
  idiom of accepted CU-011/CU-124/CU-213).
- Naming per KRD-11: `redeemLogic`, `compiledValidator` lowerCamelCase.
- Header keys and spellings byte-identical in convention to accepted artifacts
  (CU-041 `.karda:1-12` compared).
- Lane id `w3-cu-0092-karda` matches the wave convention (W1 `w1-cu-NNNN-karda`,
  W2 `w2-cu-NNNN-karda`, W3 `w3-cu-NNNN-karda` — full census across 76 karda
  artifacts); the pilot `pilot-cu-NNNN` ids are confined to pilot units.
- Datum record `RedeemDatum` constrType tag 0 with `token_name`,`policy_id` in
  source parameter order (:91-94) — matches CU-094's "validator parameters
  first in their source order" relocation idiom and CU-011's module block.
- No non-idiomatic-but-legal constructs found; nothing to rewrite.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md
(controller-assembled from the lane self-report; none credited as proof):

- **Hashes:** artifact sha256 matches the ask exactly; corpus source sha256
  matches the ask and the pinned file. SOURCE.md's karda section (artifact
  path, purpose `spending/minting`) matches the artifact header.
- **Parse data genuine:** I reproduced all five VERIFICATION.md rows myself
  (commands and outputs under Class 6) — every exit code and diagnostic
  matches, including the four sibling languages. Nothing fabricated.
- **Source descriptions accurate:** the header's characterization of the source
  was checked line-by-line against my full read (see Class 1 table) — including
  the subtle points (ignored `_d/_r/_input` at :11; the shared destructure
  before the redeemer dispatch at :33-36; the success_redeem burn coupling at
  :121-134).
- **Net-relation sentence present and correct** (KRD-17 requirement) in header
  and LIMITATIONS.
- **Lane uncertainties honestly disclosed** (LIMITATIONS karda :57): the
  gift_card `policy_id: PolicyId` own-hash reading is flagged as convention,
  not source-stated (true — the source passes `mock_policy_id(0)` in tests);
  RedeemDatumV1's byte-array field types flagged unattested (true — only
  PubKeyHash/POSIXTime are attested on the locked contract per KRD-12 and the
  fixture); no syntax route run by the lane, per lane law.
- **Not overstated:** "No in-policy leg reads token_name or policy_id; they are
  declared for datum-shape fidelity" (artifact :87-89) is literally true of the
  `0b` body.

## Class 5 — License/provenance (blocking): PASS

Header (artifact :1-12) carries every A1 field and all match the ask's row
data: unit-id CU-092-mesh-gift-card; corpus-row CC-0092; source-repo
MeshJS/mesh; source-commit bb18f6138413…; source-path …/oneshot.ak;
source-sha256 59abdd35…81d9 (verified); license Apache-2.0 (matches row; no
GPL/AGPL hygiene issue); purpose spending/minting; base-commit 2c2700dcc…
(matches campaign pin); date 2026-09-27; lane w3-cu-0092-karda; reviewer
`queued` — correct for a first-round artifact (this is W3 r1; queued+reviewer-id
would be wrong here). SOURCE.md mirrors the same data.

## Class 6 — Parse evidence (blocking): PASS — reproduced by me

Command run from `/Users/angerman/Projects/zw3rk/cabol` (as the ask names):

```
_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-092-mesh-gift-card/CU-092-mesh-gift-card.karda
→ stderr: karda syntax line 1, column 1-line 1, column 1: unexpected character
→ exit 1
```

This matches VERIFICATION.md's karda row exactly (exit 1; mechanical state
`parse-rejected-route-prelock`; diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`) and the rubric's expected first diagnostic.
The failure is the pre-lock route rejecting the locked surface (same diagnostic
the locked fixture itself draws per the style-guide verification note) —
evidence under A6, not a defect.

Sibling rows also reproduced by me (honesty audit of the unit file; the other
four cells are other reviewers' scope):

```
_build/install/default/bin/cabol   parse …/CU-092-mesh-gift-card.cabol   → exit 1, "…cabol:143:36: Syntax error"
_build/install/default/bin/pascard parse …/CU-092-mesh-gift-card.pascard → exit 0, "name: MeshGiftCard"
_build/install/default/bin/adabasic parse …/CU-092-mesh-gift-card.abas   → exit 1, "…abas:72:1: [ABAS-E2101] TARGET requires a dotted target name"
_build/install/default/bin/cardalog check …/CU-092-mesh-gift-card.clog   → exit 1, "cardalog check: CLOG-LC2-E-PARSE: …clog:86:33-86:33: invalid character '['"
```

All match VERIFICATION.md. **A6 determination: a6_confirmed = true** — (a)
every locked-surface form the artifact uses is authority-sanctioned (Class 2),
and (b) the parse failure is reproduced and logged (VERIFICATION.md + this
dossier).

---

## Non-blocking observations (no action required)

1. VERIFICATION.md's **cabol** diagnostic is recorded truncated mid-token
   ("…CU-092-mesh-gift-card.cabol:14" vs the actual full line ending
   "…cabol:143:36: Syntax error"). The recorded prefix matches exactly, so this
   is a truncation, not a fabrication; it belongs to the cabol cell's reviewer,
   not to this karda verdict.
2. The header reviewer field reads `queued (a senior review is pending; you
   never self-accept)` — value `queued` is correct for round 1; the
   parenthetical is harmless prose. Filling it with the reviewer id is the
   controller's post-ACCEPT step (KRD-19(1)).
3. Context, not a defect: `RedeemDatumV1` resolves in no module registry at the
   base commit — but neither does the locked fixture's own `VestingDatumV1`
   (grep of `src/` and `test/`: the name exists only in fixture files). Module
   resolution is part of the pre-lock route gap covered by A6, and the module
   convention is the adjudicated CU-011/CU-019/CU-144 one the artifact cites.

## Checks run (all executed during this review)

1. `shasum -a 256` on the artifact → matches ask.
2. `shasum -a 256` on the pinned corpus source → matches ask and header.
3. `_build/install/default/bin/karda check <artifact>` from the repo root →
   exit 1, unexpected-character diagnostic (Class 6).
4. The four sibling parse reproductions (commands above).
5. Full read of oneshot.ak (165 lines), artifact, SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, rubric, karda style guide, locked fixture.
6. Census greps across all 76 karda artifacts: lane ids, imports modules,
   purpose fields, bare-`0b`-with-registration posture (29 artifacts).
7. Reads of precedents: CU-084 (full), CU-201, CU-094, CU-011, CU-019, CU-041,
   CU-112, CU-005, CU-017 (headers/relevant blocks).
8. Phase 8 authority HTML extraction (0b/1b semantics, non-Boolean rejection,
   extension list, PlutusV3 adapter code).
9. Non-ASCII byte count via perl → 0.
10. `src/` layout check for a karda module registry (none found; noted above).

## What I did NOT check

- No dune/make builds (forbidden by the ask); all binaries used as-is from
  `_build/install/default/bin`. No compiler beyond the parse/check routes above.
- The four sibling-language artifacts' content (cabol/pascard/adabasic/cardalog
  cells) — other reviewers' scope; I only reproduced their VERIFICATION.md rows.
- The controller's wave-level "120/120 provenance_ok" claim (SOURCE.md:15) —
  outside this cell; this cell's provenance is fully verified here.
- Acceptance status of same-wave W3 citations (CU-016, CU-050) — still in this
  review round; I grounded the load-bearing precedents on pilot-accepted
  CU-084/CU-201 and W1/W2 artifacts instead.
- The locked fixture's sha256 (accepted the style-guide pin; file read and
  shape-verified).
- Semantic execution of any artifact (no evaluator run): fidelity was judged by
  reading, hash- and form-matching, per the rubric's evidence classes.
