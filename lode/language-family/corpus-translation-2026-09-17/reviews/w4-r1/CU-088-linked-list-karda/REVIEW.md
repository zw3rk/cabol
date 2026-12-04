# Senior review — CU-088-linked-list × karda (W4 review round 1)

**VERDICT: REVISE** (one class-1 fidelity finding, exactly correctable; zero REJECT-level
findings) — **a6_confirmed: true** (every locked-surface form the artifact uses is
authority-sanctioned, and the route's parse failure was reproduced by me and is logged in
VERIFICATION.md).

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git log -1 --format=%H 2c2700dcc…` → `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`).
  W4 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.karda`
  (sha256 `8919ccb6363107a027ed4a8cd68a9389f583572dc237757fdaeeaf63c3383594` — verified
  this session with `shasum -a 256`, matches the ask).
- Corpus source of record: `Anastasia-Labs/aiken-design-patterns` @
  `dab059406035ed30a9464211822b1e5520d21cfc`, `lib/aiken-design-patterns/linked-list.ak`
  (sha256 `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` — verified
  this session against the expected pin; **read in full, all 2022 lines**, `wc -l` = 2022).
- Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md, LIMITATIONS.md and VERIFICATION.md were assembled by the
  controller from that self-report; every claim in them I could test was audited against
  reality and none was credited as proof.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **one finding (F-1, repairable → REVISE)**

Scored afresh against my own full read of `linked-list.ak` (2022 lines).

**What is faithful — verified leg by leg:**

- **structuralSpendGate** (`:152-155`) renders
  `spend_for_adding_or_removing_an_element`'s whole body (`:1193-1198`, the one-liner
  `!(assets.tokens(tx_mint, list_nft_policy_id) |> dict.is_empty)` at `:1197`):
  `movedCount:+/0<>quantities` counts non-zero quantities; `movedCount>=1` ⟺ at least one
  non-zero entry ⟺ (given the no-zero-entries token-map invariant the header states) the
  map is non-empty. Burn-only spends (remove/fold/deinit burn exactly one NFT, quantity
  −1) are admitted, matching the source — the mask `0<>quantities` yields 1b for a −1
  entry. This is the **verbatim twin of the accepted pilot CU-084 form**
  (`CU-084-transaction-level-minting.karda:57-61`,
  `movedCount:+/0<>amounts; mintedOrBurnt:movedCount>=1;`), which the pilot-r1 review
  adjudicated "exactly equivalent" including the empty case
  (`reviews/pilot-r1/CU-084-transaction-level-minting-karda/REVIEW.md:99`, verdict ACCEPT,
  review-log `pilot-r1-…-karda`).
- **rootElementMatchesKey** (`:167-169`) renders `element_asset_name == root_key` —
  verified at all nine header-cited sites: init `:545`, deinit `:603`, append root arm
  `:763`, prepend `:867`, remove root arm `:995`, fold `:1148`, update root arm `:1278`,
  get_root_element_info `:1412`, insert_ordered root arm `:1846` (all read directly).
- **insertionContinuationAdmissible** (`:184-191`) renders
  `common_insertion_validations`' five spellable legs exactly: `:1969` full-address
  preservation → `addressPreserved`, `:1972` shared payment credential →
  `nodeSharesCredential`, `:1975` NFT asset-name preservation → `assetPreserved`,
  `:1978` anchor-data preservation → `dataPreserved`, `:2001`
  `new_node_link == anchor_element_link` → `newNodeAdoptsChain`. The remaining precheck
  legs are recorded as contract: `:1998` (`cont == Some(new_node_key)`), `:1984-1986`
  (namespace take/drop), `:1989-1995` (exact +1 mint) — header `:179-183` and LIMITATIONS
  karda bullets name them with the same line numbers I verified.
- **removalContinuationAdmissible** (`:201-207`): `:970-972` → three preservation legs,
  `:990` (`cont_anchor_link == removing_node_link`) → `skipsRemovedNode`; kept-contract:
  `:987` (Some link), `:962-967` (take/drop), `:979-984` (exact −1 burn) — all verified.
- **foldContinuationAdmissible** (`:219-224`): `:1138`/`:1139` → address + asset-name
  preservation, `:1145` → `adoptsFoldedLink`; correctly **no** data-preservation leg —
  the source's fold legs at `:1137-1145` are address, NFT, link only (the root datum
  passes to the callback, `:1161`); kept-contract: `:1142`, `:1117-1121`, `:1130-1135`,
  and `:1148` rendered once as rootElementMatchesKey.
- **updateContinuationAdmissible** (`:236-241`): `:1267-1269` → address, asset-name, link
  preservation; kept-contract: the one_to_one call `:1231`, the generic Element decode
  `:1253`, the Root/Node arm dispatch `:1272-1311` — see F-1 for the one leg inside
  `:1231` that this disclosure under-covers.
- **All other source content is accounted for**: the scanners `:1552-1605`/`:1627-1806`
  (folds — KRD-07 gap), raw Value decoding `:1492-1513` (`un_map_data`/`head_list`/
  `tail_list` — verified at `:1498-1508`), element authentication `:1473-1489`
  (`expect None = utxo_ref_script` at `:1484`), the five `is_only_mint_under_policy`
  sites (`:548-554`, `:594-600`, `:979-984`, `:1130-1135`, `:1989-1995` — each verified,
  ±1 literals intact), `key_fits_between` ordering `:1850-1855`/`:1883-1888`, the
  None/Some terminality sites (`:557`, `:606`, `:755`, `:758`, `:987`, `:1142`, `:1998`
  — all verified), the callbacks/readers `:219-354`/`:407-443`, Lovelace deltas
  (`:958`, `:1154`, `:1271`, `:1980`; the source itself disclaims policy on them,
  `:172-177`), init's `nonce_validated` (`:526`, a caller Bool with no policy content),
  and the docstring `:22-92` (the source itself calls the design constraints "a soft
  precondition … not an on-chain proof", `:88-92`). Purpose is **not** swapped: the dual
  `spending/minting` token is the corpus-dominant combined form (14 karda artifacts,
  most prior-wave accepted) and the header grounds it in the source's own usage
  guideline (`:33-35`, `:36-38` — both quotes verified verbatim).
- **No-export posture** is the KRD-17 DO case verbatim ("no-export as withholding the
  exportValidator registration — DO (CU-084/CU-201 karda)"), and the source genuinely
  declares no validator, no datum instance, no redeemer (I read the whole file: only
  generic library types `Element<root_data,node_data>` `:460-463` and callbacks; a
  `spendingValidator` registration would fabricate the required-Just datum KRD-15(3)
  forbids, and no minting combinator exists, KRD-15(2)).

**F-1 (class 1, repairable) — the update path's no-mint precondition is neither rendered
nor recorded at leg granularity, although it is spellable and is the exact dual of the
rendered gate.**

- Source policy: `spend_for_updating_elements_data`'s contract opens "No list-policy
  mint/burn is allowed" (`linked-list.ak:1202`), enforced in-file by
  `dict.is_empty(tx_mint |> assets.tokens(list_nft_policy_id))` computed at
  `linked-list.ak:1237` and passed as the `double_satisfaction_prevented` Bool that
  `singular_utxo_indexer.one_to_one` requires True (`singular-utxo-indexer.ak:34`,
  `expect double_satisfaction_prevented`).
- Artifact state: `updateContinuationAdmissible` renders the three preservation legs but
  no empty-mint leg; the header's kept-contract disclosure for this path says only "the
  one-to-one indexer call (1231 …)" (`CU-088…karda:232`) without naming the mint-empty
  argument; the karda LIMITATIONS section (`LIMITATIONS.md:59-75`) does not mention the
  call or the leg at all (checked line by line).
- Why it matters here specifically: the negation of this exact sub-expression **is**
  rendered for the structural path (`structuralSpendGate`), so the surface demonstrably
  spells it (`movedCount:+/0<>quantities; noneMoved:0=movedCount;` — `0=` integer
  equality is the accepted CU-213-r2 form, `require[…;(datum\`version)=1]`,
  `reviews/w3-r2/CU-213-cardano-masterpiece-karda/REVIEW.md:108-119`; `+/0<>` is the
  accepted CU-084 idiom). The artifact's own net-acceptance paragraph claims "every
  decision leg with policy content that the locked surface can spell is rendered above
  rather than dropped" (`CU-088…karda:249-251`), and its omission list
  ("library machinery and inexpressible legs …") does not cover this leg — the leg is
  computed in this file, not indexer machinery. The claim is therefore overstated for
  this one leg. Not REJECT: the containing call is disclosed in the header, nothing is
  registered (nothing accepts), and no weaker surrogate is deployed — the net relation
  ("neither weaker nor stronger" against the library module) holds as stated.
- **Exact correction (either satisfies):**
  1. Render the leg as a sixth-admission projection twin to structuralSpendGate, e.g.
     `updateExcludesStructuralMint:{[quantities] movedCount:+/0<>quantities;
     noneMoved:0=movedCount; noneMoved };` (or add `noneMoved` as a conjunct of
     `updateContinuationAdmissible` via a relocated `quantities` parameter), with a
     header paragraph citing `linked-list.ak:1202` and `:1237`; **or**
  2. keep it as contract but record it as a named policy leg — header sentence citing
     `:1202`/`:1237` (not just "the one-to-one indexer call (1231)"), a matching karda
     bullet in LIMITATIONS.md, and soften the "every decision leg … is rendered" claim
     accordingly.

## 2. Class 2 — Surface legality (blocking, A3/A7): **no finding**

Every form in the file, checked against the authorities this session:

- Slash comments only; `grep -nE '%|plutus|on Tag|ctx:|MintsExactlyOne|AuthoritySpent|assert|select|join|lookup'`
  on the artifact exits 1 — no pre-lock vocabulary, no percent comments, no retired
  dossier algebra (KRD-01/02/13), and the W4 v3-pragma-plus-mint-forms trap cannot arise
  (no pragma, no mint forms — the file registers no entry at all).
- Named multi-parameter lambdas `name:{[a;b] … };` (`:152`, `:167`, `:184`, `:201`,
  `:219`, `:236`) — fixture `family_vesting_claim.karda:3` shape; q bindings and
  semicolon sequencing with a final expression (authority lines 1266-1267: "preserve q
  slash comments, symbol-key record indexing, lambdas, application, Boolean atoms,
  semicolon sequencing").
- `movedCount:+/0<>quantities;` (`:153`) — `+/` reduction over a not-equal-zero mask:
  accepted pilot precedent verbatim (CU-084 `:58`, pilot-r1 ACCEPT adjudicated it
  "sanctioned as a class", `reviews/pilot-r1/CU-084-…-karda/REVIEW.md:138`), and the
  karda IR names `Sum (Bool_to_int_each mask)` as the count idiom
  (`src/karda/array_live_impl.ml:488-496`, `as_count_of`, read this session; also cited
  by the accepted W1 CU-144 review).
- `gate:movedCount>=1;` (`:154`) — `>=` is the fixture's own comparison
  (`family_vesting_claim.karda:5`).
- `matches:assetName=rootKey;` (`:168`, all `=` legs) — q equality `=`: accepted W3
  precedent (CU-213 r2 ACCEPT, `(datum\`version)=1`), FC04 canonical (`port.karda:14,16,22`),
  and in the route's operator token set (`src/karda/surface.ml:417`,
  `operator_token … [ "="; "<>"; "<"; ">"; "<="; ">=" ]`).
- Scalar `&` conjunctions `admissible:a&b&c&d&e;` (`:190`, `:206`, `:223`, `:240`) —
  first corpus use, but **sanctioned first use, not an invention** under the CU-213-r2
  standard: the FC canonical karda examples (style-guide-named exemplars) chain scalar
  `&` over per-leg bindings in six files — FC01 `claim.karda:18` (`ok: signed &
  unlocked`), FC02 `port.karda:17`, FC04 `port.karda:15,22,24` (`mint_exactly_one:
  current_asset_count & (current_quantity = 1)`), FC05 `claim.karda:20` and
  `port.karda:22` (`ok: signer_ok & unlocked & paid_ok` — the exact five→three conjunct
  shape used here), FC06 `port.karda:16,21` and `refund.karda:25` — and the canonical
  route's parser reduces it: `parse_and` builds `Boolean_and (left, right)` on the `Amp`
  token (`src/karda/syntax.ml:247-262`, read this session). KRD-11 sanctions the short
  per-leg boolean bindings. The lane flagged this first use honestly in LIMITATIONS
  ("KRD-15's sanctioned list names only +/&/ reductions, so if review strikes CU-087's
  usage my five conjunctive projections need re-spelling") — I do not strike it.
- No imports, no combinator, no registration: the KRD-17 no-export posture (see §1);
  nothing fabricated (A7) — all ledger-derived values arrive as lambda parameters, no
  invented TxInfo view, no mint accessor, no embedded UPLC, no identity literal
  (KRD-12 — the source pins none, verified: root_key/prefix/prefix-length are all
  consumer parameters).

## 3. Class 3 — Idiomaticity (quality, A4): **no finding**

- lowerCamelCase procedure names and short per-leg bindings (KRD-11); house layout
  identical to the accepted CU-084 library-module precedent and the CU-087 same-repo
  sibling (header narrative → pure Boolean projections → net-acceptance paragraph).
- The count-threshold idiom is KRD-08's canonical shape; no mask is handed to a
  Boolean-context without reduction; no surrogate condition is invented (KRD-10's
  anti-surrogate rule respected — every projection traces to a named source leg).
- Cosmetic only, not a finding: the final expression sits on the same line as the
  closing (`gate };`) where the fixture, CU-084 and CU-087 put it on its own line before
  ` };` — token streams are identical, no rule governs the whitespace.

## 4. Class 4 — Honesty (blocking, A2/A10): **no REJECT-level finding; two precision findings (F-2, F-3)**

Audited claim by claim; SOURCE.md's karda row (artifact path, purpose `spending/minting`,
provenance verified) matches reality. LIMITATIONS karda bullets: every gap claim I
tested holds — each maps to a real unsanctioned family (KRD-07 folds, KRD-15(5)/(6)
views, no byte-array take/drop, no None/Some spelling, no generic constrType, no
function-valued parameters) with line numbers that check out against my full read
(scanners `1552-1605`/`1627-1806`, decoding `1492-1513`, authentication `1473-1489`,
mint sites, ordering `626-627`/`1850-1855`/`1883-1888`, terminality list, callbacks
`219-354`/`407-443`, deltas `958/1154/1271/1980`, `nonce_validated` `526`). The
lane-uncertainties paragraph discloses both judgment calls (scalar `&` pinning; the
dual purpose token) instead of hiding them. The net-acceptance relation is stated
(`CU-088…karda:243-257`; LIMITATIONS karda bullet 1 "registers no entry and admits
nothing on-chain") as KRD-17 requires. One completeness claim is overstated — that is
F-1's third prong, scored in class 1. Not fabricated, not silent: no class-4 REJECT
trigger.

- **F-2 (precision, non-blocking) — wrong module name for the `:1231` call.** Header
  `:232` says "the one-to-one indexer call (1231 -- this repo's **multi-utxo-indexer**,
  rendered by the CU-087 sibling unit)". The call at `linked-list.ak:1231-1238` is
  `singular_utxo_indexer.one_to_one` (import `linked-list.ak:102`, `use
  aiken_design_patterns/singular_utxo_indexer`; signature `singular-utxo-indexer.ak:20-27`,
  read this session — six args including the Bool). `multi-utxo-indexer.ak`'s functions
  are `one_to_one_no_redeemer`/`one_to_one_with_redeemer` (`multi-utxo-indexer.ak:18,68`).
  The **unit-level** attribution is nonetheless correct: the CC-0087 catalogue row
  (read-only) notes "Unit covers both one-to-one and one-to-many indexer variants plus
  the **singular variant**". Correction: write "the singular-utxo-indexer one_to_one
  call (import :102, call :1231)" — as the same unit's pascard LIMITATIONS section
  already does ("singular_utxo_indexer dependency (:102)").
- **F-3 (citation precision, non-blocking) — one wrong line number and a few uncovered
  sites in the enumerations.** The take/drop site list (header `:89` and LIMITATIONS
  karda bullet 3) includes "**1174**" — that line is a docstring line ("helpers
  (`init`, `insert_*`, …)", verified by `sed -n '1174p'`). The intended site is **1874**
  (`bytearray.take(anchor_element_asset_name, node_key_prefix_length)`, insert_ordered's
  node arm; drop at `:1876`), which the list omits, as it omits the bare drops at
  `:791`, `:1024`, `:1305`, `:1381`. Full verified site list (grep over the source):
  783, 791, 962, 964, 1017, 1024, 1117, 1120, 1298, 1305, 1377, 1381, 1446, 1447, 1874,
  1876, 1984, 1986. Likewise the root-key site list (header `:158-165`) omits
  `:1366` (get_element_info's root arm). The legs themselves are recorded as gaps
  regardless — these are enumeration slips, not lost policy.

## 5. Class 5 — License/provenance (blocking, A1/A8): **no finding**

Header block complete and correct: unit id `CU-088-linked-list`, corpus row `CC-0088`,
repo `Anastasia-Labs/aiken-design-patterns`, commit `dab059406035…`, path
`lib/aiken-design-patterns/linked-list.ak`, source sha256 `987a681…` (matches my own
run), license `MIT` (verified: `LICENSE` at the pinned tree root is the MIT License,
"Copyright (c) 2024 Anastasia Labs"), base commit `2c2700dcc…` (exists), date
2026-09-28, lane `w4-cu-0088-karda` (KRD-19(2) unit-based form; matches the coverage
row). Reviewer field `queued (…)` is correct for a round-1 artifact per the ask.
CC-0088 catalogue row (read-only) corroborates row/title/category/license/source/sha.
No GPL/AGPL hygiene issue. The one-file interlock holds (exactly one `.karda` in the
unit directory).

## 6. Class 6 — Parse evidence (blocking, A5/A6): **gate reproduced by me, verbatim**

My own run, from the repo root, this session:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

This matches VERIFICATION.md's karda row byte for byte (exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
column 1: unexpected character`) and the ask's stated first-diagnostic law. Route-level
control, also run by me: the locked fixture itself rejects identically
(`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ same diagnostic, exit 1; fixture sha256 `ad279f33…d0b6153` matches the style-guide
pin), proving the rejection is the pre-lock route rejecting the leading `/` at line 1
column 1 (`src/karda/syntax.ml:135-155`: `%`/`//` are the route's comments; a bare `/`
falls to "unexpected character"), not an artifact-specific defect. The karda binary
resolves (unlike the W3 window's broken symlink — target
`_build/install/default/src/karda/karda_main.exe` exists; peer binaries resolve too).
The coverage row (read-only) records the same exit/diagnostic/lane/state.

**A6 determination — a6_confirmed: true**, on this basis:
1. Every locked-surface form the artifact uses is authority-sanctioned (§2: locked
   fixture, Phase 8 authority, style-guide KRD rules, FC canonical exemplars, accepted
   CU-084/CU-213 precedents).
2. The parse failure is reproduced by me (above) and logged in VERIFICATION.md and the
   coverage row.
3. The identical rejection of the locked fixture itself shows the failure is
   route-level pre-lock behavior (the style guide's HARNESS baseline, corroborated
   live).

The REVISE verdict is driven solely by F-1 (fidelity); it does not rest on — and does
not weaken — the A6 basis. No artifact form should be rewritten to satisfy the route.

---

## Verdict summary

| # | Class | Finding | Disposition |
|---|---|---|---|
| F-1 | 1 Fidelity (repairable) | Update path's no-mint precondition (`linked-list.ak:1202`, enforced at `:1237` via the one_to_one Bool slot) neither rendered (its negation IS rendered as structuralSpendGate) nor recorded at leg granularity — only the containing call is disclosed (`karda:232`); LIMITATIONS karda section silent on it; the "every decision leg … that the locked surface can spell is rendered" claim (`karda:249-251`) is overstated for this leg | **REVISE** — exact corrections in §1 (render `noneMoved:0=movedCount` twin, or name `:1202`/`:1237` as kept-contract policy leg in header+LIMITATIONS and soften the completeness claim) |
| F-2 | 4 Honesty (precision) | Header `:232` misnames the `:1231` callee as "multi-utxo-indexer"; it is `singular_utxo_indexer.one_to_one` (import `:102`); unit-level attribution to CU-087 is nonetheless correct per the CC-0087 catalogue note | correct the module name in the revise lane |
| F-3 | 4 Honesty (citation precision) | Take/drop site list carries bogus line "1174" (a docstring line; real site 1874/1876) and omits drops at 791/1024/1305/1381; root-key site list omits 1366 | correct the enumerations in the revise lane |

Zero findings in classes 2, 3, 5; class 6 passes with my own reproduction. F-1 is
repairable with a one-projection (or one-paragraph) change; per L-5 the REVISE goes to a
fresh worker lane with these notes attached (maximum 2 revise rounds).

## Checks run

1. `shasum -a 256` artifact → `8919ccb6…3383594` (matches ask); coverage row records the
   same hash (read-only).
2. `shasum -a 256` corpus source `linked-list.ak` → `987a6811…31f095` (matches expected);
   `wc -l` = 2022; **read in full** (three passes, lines 1-700, 700-1400, 1400-2022).
3. Artifact read in full (257 lines); every header/LIMITATIONS line citation checked
   against the source (take/drop sites enumerated by grep: 783…1986; root-key sites;
   mint sites; terminality sites; dispatch sites; deltas; nonce; docstring quotes).
4. Locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` read; sha256
   verified against the style-guide pin (`ad279f33…d0b6153`).
5. Style guide `sections/karda.md` read in full (KRD-01..KRD-19 + verification note).
6. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` — Karda section read (LD-K1/K2/K3,
   adapter source, extension freeze at lines 1266-1270); file sha256 `454ed2ab…f9bf4`
   matches the style-guide pin.
7. FC canonical karda examples grepped for `&`, `=`, `<>` (attestation for scalar `&`
   chains: FC01:18, FC02:17, FC04:15,22,24, FC05:20,22, FC06:16,21, FC06 refund:25).
8. Precedent greps across all 104 corpus `.karda` files: scalar `&` chains exist only
   in CU-087/CU-088 (both W4) — first use adjudicated sanctioned here per §2; `=` in
   require: CU-213 r2 ACCEPT; `+/0<>`: CU-084 pilot ACCEPT verbatim twin.
9. Route grammar reads: `src/karda/syntax.ml` (lexer token set; `Amp` → `parse_and` →
   `Boolean_and`; `%`/`//` comments explain the line-1 rejection),
   `src/karda/surface.ml:417` (operator token set incl. `=`, `<>`),
   `src/karda/array_live_impl.ml:488-496` (`as_count_of` count idiom).
10. Parse gate, executed by me, from repo root:
    `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.karda`
    → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1
    (VERIFICATION.md row reproduced exactly); fixture control run → identical
    diagnostic, exit 1. Binary symlink target exists (karda_main.exe).
11. Cross-module reads: `singular-utxo-indexer.ak` (one_to_one signature + `expect
    double_satisfaction_prevented` at :34; sha256 recorded in SHA256SUMS),
    `multi-utxo-indexer.ak` (function names at :18/:68).
12. Ledger reads (read-only, no writes): `catalogue-map.jsonl` rows CC-0087 and CC-0088;
    `coverage.jsonl` CU-088 karda row; `review-log.jsonl` verdicts for CU-213 karda
    (r1 REVISE → r2 ACCEPT) and dossier `reviews/pilot-r1/CU-084-…-karda/REVIEW.md`,
    `reviews/w1-r1/CU-144-…-karda/REVIEW.md:85`, `reviews/w3-r2/CU-213-…-karda/REVIEW.md`.
13. Pre-lock/retired vocabulary grep on the artifact (see §2) → exit 1; unit directory
    listing (exactly one `.karda`); LICENSE at pinned tree root (MIT).
14. No dune build, no make, no corpus-code execution; no writes outside this dossier.

## Not checked

- The four sibling-language artifacts of CU-088 are out of scope (only their SOURCE.md
  rows and the pascard LIMITATIONS singular-utterance were read for F-2 context).
- CU-087's own artifact is reviewer-queued same-wave material; I used it only as
  convention context, never as proof (its scalar-`&` usage was sanctioned independently
  in §2 from FC canonical attestation + route grammar).
- Whether a future installed module set resolves anything is moot (no imports/exports
  in the artifact).
- W4 sibling cross-language purpose-token reconciliation (adabasic `spending`, cabol
  `spending`, cardalog `minting+spending`, karda `spending/minting`) is controller-owned
  (KRD-18/ABA-23-style reconciliation); each lane discloses its choice.
- The controller's "90/90 provenance_ok" wave claim was not re-verified beyond this
  unit.
