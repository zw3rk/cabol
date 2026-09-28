# Senior review — CU-088-linked-list × karda (W4 review round 2 — FINAL)

**VERDICT: ACCEPT** (recorded **accepted-pending-route**: a6_confirmed true and the
route rejects the locked surface) — zero findings in all six rubric classes; all three
round-1 corrections applied exactly. FINAL at this round per L-5.

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present this session: `git log -1 --format=%H 2c2700dcc…` → the same hash).
  W4 review round 2 (campaign plan T-21/L-5 — second and final revise round).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.karda`
  (sha256 `9d6cdbd6a0c24eaa7955ce2a19e36976fda4b4a79ed71f426ccd12d5076aea8e` — verified
  this session with `shasum -a 256`, matches the ask and the coverage row). 281 lines,
  read in full.
- Corpus source of record: `Anastasia-Labs/aiken-design-patterns` @
  `dab059406035ed30a9464211822b1e5520d21cfc`, `lib/aiken-design-patterns/linked-list.ak`
  (sha256 `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` — verified
  this session against the expected pin; **read in full, all 2022 lines**, `wc -l` = 2022).
- Bias control: the translator's and reviser's self-reports are not in the repo and were
  not requested or reconstructed. SOURCE.md, LIMITATIONS.md and VERIFICATION.md are
  controller-assembled; every claim in them I could test was audited against reality and
  none was credited as proof.
- Round-1 dossier read in full
  (`reviews/w4-r1/CU-088-linked-list-karda/REVIEW.md`, verdict REVISE, findings F-1/F-2/F-3).

---

## 0. Round-1 corrections — verification on the current bytes

| # | Round-1 finding | Disposition |
|---|---|---|
| F-1 | Class 1 (blocking): the update path's no-mint precondition (`linked-list.ak:1202`, enforced at `:1237` via the one_to_one Bool slot) neither rendered nor recorded at leg granularity | **applied-exactly** via the round-1 correction's option 1 (render). New projection `updateExcludesStructuralMint` at `CU-088…karda:262-265` is the verbatim form the correction prescribed — `updateExcludesStructuralMint:{[quantities] movedCount:+/0<>quantities; noneMoved:0=movedCount; noneMoved };` — and the required header paragraph citing `linked-list.ak:1202` and `:1237` is present at `:247-261`, with a cross-reference from the update projection's own header (`:233-234`: "The one_to_one call's no-mint precondition is rendered below as updateExcludesStructuralMint"). Both citations verified against the source this session: `:1202` is the docstring line "No list-policy mint/burn is allowed; …" and `:1237` is exactly `dict.is_empty(tx_mint |> assets.tokens(list_nft_policy_id)),`. |
| F-2 | Class 4 (precision): header `:232` misnamed the `:1231` callee as "multi-utxo-indexer" | **applied-exactly**. Header `:235-236` now reads "the singular-utxo-indexer one_to_one call itself (import :102, call :1231; indexer machinery rendered by the CU-087 sibling unit)" — the correction's exact wording. Verified: `linked-list.ak:102` is `use aiken_design_patterns/singular_utxo_indexer`, `:1231` is the `singular_utxo_indexer.one_to_one` call; `singular-utxo-indexer.ak` (read this session, sha256 in SHA256SUMS) defines `one_to_one` with `expect double_satisfaction_prevented` as its first body leg, which also grounds the artifact's "requires True" phrasing. |
| F-3 | Class 4 (citation precision): take/drop site list carried bogus "1174" and omitted 791/1024/1305/1381/1874/1876; root-key list omitted 1366 | **applied-exactly**. Header `:88-91` and LIMITATIONS.md:67 now list 783, 791, 962, 964, 1017, 1024, 1117, 1120, 1298, 1305, 1377, 1381, 1446, 1447, 1874, 1876, 1984, 1986; my own grep (`grep -n "bytearray\.take\|bytearray\.drop"` over the source) returns exactly those 18 sites. Root-key list `:158-165` now includes get_element_info's root arm (1366); my grep of `== root_key` returns exactly 545 603 763 867 995 1148 1278 1366 1412 1846 — the ten listed sites. |

## 1. Class 1 — Fidelity (blocking, A2/A9): **no finding**

Scored afresh against my own full read of `linked-list.ak` (2022 lines); the round-1
verdict did not carry.

**Rendered legs — verified one by one against the source:**

- **structuralSpendGate** (`:153-156`) renders `spend_for_adding_or_removing_an_element`'s
  whole body (`:1193-1198`; the single expression at `:1197`):
  `movedCount:+/0<>quantities` counts non-zero quantities, `movedCount>=1` ⟺ map
  non-empty under the header's stated no-zero-entries token-map invariant; burn-only
  spends (−1 entries) correctly admitted (mask `0<>quantities` is 1b for −1). Verbatim
  twin of the pilot-accepted CU-084 form (adjudicated "exactly equivalent" in the
  pilot-r1 ACCEPT review).
- **rootElementMatchesKey** (`:169-171`) renders `element_asset_name == root_key` at all
  ten sites, each verified in my read: init `:545`, deinit `:603`, append root arm `:763`,
  prepend `:867`, remove root arm `:995`, fold `:1148`, update root arm `:1278`,
  get_element_info root arm `:1366`, get_root_element_info `:1412`, insert_ordered root
  arm `:1846` (grep-confirmed enumeration, §0 F-3).
- **insertionContinuationAdmissible** (`:186-193`) renders `common_insertion_validations`'
  five spellable legs exactly: `:1969` full-address → `addressPreserved`, `:1972` shared
  payment credential → `nodeSharesCredential`, `:1975` NFT → `assetPreserved`, `:1978`
  data → `dataPreserved`, `:2001` `new_node_link == anchor_element_link` →
  `newNodeAdoptsChain`. Kept-contract legs recorded with correct lines: `:1998`
  (`Some(new_node_key)`), `:1984`/`:1986` (take/drop), `:1989-1995` (exact +1 mint).
- **removalContinuationAdmissible** (`:203-209`): `:970-972` → three preservation legs,
  `:990` → `skipsRemovedNode`; kept-contract `:987`, `:962`/`:964`, `:979-984` — all
  verified.
- **foldContinuationAdmissible** (`:221-226`): `:1138`/`:1139` → address + NFT (correctly
  no data leg — the root datum changes by design, `:1126`, `:1161`), `:1145` →
  `adoptsFoldedLink`; kept-contract `:1142`, `:1117`/`:1120`, `:1130-1135`, `:1148`
  rendered once as rootElementMatchesKey.
- **updateContinuationAdmissible** (`:240-245`): `:1267-1269` → address, NFT, link
  preservation; kept-contract: the one_to_one call (`:1231`), generic Element decode
  (`:1253`), Root/Node dispatch (`:1272-1311`).
- **updateExcludesStructuralMint** (`:262-265`, NEW this round) renders the update path's
  no-mint precondition — the round-1 gap. Fidelity of the rendering itself:
  `dict.is_empty(tx_mint |> assets.tokens(list_nft_policy_id))` at `:1237` ⟺ zero
  non-zero-quantity entries under the token-map invariant ⟺ `0=movedCount` where
  `movedCount:+/0<>quantities`; the empty-mint edge (empty `quantities` → reduction
  identity 0 → admits) is correct. The header paragraph's three factual claims
  (`:1202` quote verbatim, `:1237` expression, one_to_one's required-True Bool slot)
  each verified this session (§0 F-1/F-2).

**Recorded gaps — every one maps to a real unsanctioned family, line numbers verified
against my full read:** the input-list scanners `:1552-1605`/`:1627-1806` (KRD-07 — no
folds/early return), raw Value decoding `:1492-1513` (`un_map_data` `:1498`,
`head_list` `:1504`/`:1506`, `tail_list` sites — no such views, KRD-15(5)), element
authentication `:1473-1489` (`expect None = utxo_ref_script` at `:1484`), the five
`is_only_mint_under_policy` sites `:548-554`, `:594-600`, `:979-984`, `:1130-1135`,
`:1989-1995` (imported internal helper `:98-101`, not defined in this file; no mint view
KRD-15(6); ±1 literals intact at each site in my read), `key_fits_between` ordering
`:1850-1855`/`:1883-1888` with the rules at `:626-627` (Option bounds — no Option
spelling), None/Some terminality `:557`, `:606`, `:755`, `:758`, `:987`, `:1142`,
`:1998`, take/drop namespace membership (18 sites, §0 F-3), generic Element datums and
Root/Node dispatch (`:542`, `:591`, `:761-801`, `:864`, `:975`, `:992-1035`, `:1101`,
`:1123`, `:1126`, `:1253`, `:1272-1311`, `:2004` — no generic constrType, pre-lock
dispatch KRD-15(4)), callbacks/readers `:219-354`/`:407-443` (function-valued
parameters), Lovelace deltas `:958`, `:1154`, `:1271`, `:1980` (the source itself
disclaims policy on them, `:174-177`), init's `nonce_validated` (`:526`, caller Bool
with no policy content), docstring `:22-92` (the source itself calls the constraints
"a soft precondition … not an on-chain proof", `:89-92`).

**The net-acceptance completeness claim now holds.** Round 1 found
"every decision leg with policy content that the locked surface can spell is rendered
above rather than dropped" (`:273-275`) overstated for exactly one leg; that leg is now
rendered. My afresh sweep of all 2022 source lines found no other spellable-but-unrendered
leg: every remaining unrendered leg requires a form the locked surface lacks (Option
literal/Some construction, byte-array take/drop, folds, mint/inputs/outputs views,
in-policy dispatch, function values) — each recorded above with verified lines. The
distinction the artifact draws (in-file `dict.is_empty` gates rendered; imported
`is_only_mint_under_policy` legs kept as contract) is coherent and disclosed.

**Purpose preserved (A9).** The source is a pattern library declaring no validator, no
datum, no redeemer (verified over the full file: only generic types `:460-463` and
callbacks). The dual `spending/minting` token is grounded in the source's own usage
guideline — "Implement list spend scripts so structural spends only use
spend_for_adding_or_removing_an_element" (`:33-35`) and "Implement the list minting
policy so structural mint/burn branches only succeed through this module's matching
mint helpers" (`:36-38`), both quotes verified verbatim — so neither half is dropped or
promoted. The no-export posture is the KRD-17 DO case verbatim (no minting combinator
exists, KRD-15(2); a `spendingValidator` registration would fabricate a required-Just
datum, KRD-15(3)); the frozen extension list cited in the header (`authority lines
1266-1270`) verified this session in `PHASE8-DESIGN-ACTIONS.html`.

## 2. Class 2 — Surface legality (blocking, A3/A7): **no finding**

Every form in the file, checked against the authorities this session:

- Slash comments only; `grep -nE '%|plutus|on Tag|ctx:|MintsExactlyOne|AuthoritySpent|assert|select|join|lookup|align|covers|require_always'`
  on the artifact exits 1 — no pre-lock vocabulary, no percent comments, no retired
  dossier algebra (KRD-01/02/13); the W4 v3-pragma-plus-mint-forms trap cannot arise
  (no pragma, no mint forms, no registration at all).
- Named multi-parameter lambdas `name:{[a;b] … };` (`:153`, `:169`, `:186`, `:203`,
  `:221`, `:240`, `:262`) — fixture `family_vesting_claim.karda:3` shape; q bindings and
  semicolon sequencing with a final expression (Phase 8 authority lines 1266-1267,
  read this session: "preserve q slash comments, symbol-key record indexing, lambdas,
  application, Boolean atoms, semicolon sequencing").
- `movedCount:+/0<>quantities;` (`:154`, `:263`) — `+/` reduction over a `<>`-mask:
  KRD-08's count idiom (FC03 canonical `port.karda:30-32` `flags: int' signed` /
  `count: +/ flags` / `enough: count >= 2`, read this session); pilot-ACCEPT precedent
  verbatim (CU-084); route grammar: `parse_sum` reduces on `Sum_op` (`src/karda/syntax.ml:304-312`).
- `gate:movedCount>=1;` (`:155`) — `>=` is the fixture's own comparison
  (`family_vesting_claim.karda:5`).
- `=` equality legs (`:168`-`:170`, `:187`-`:191`, etc.) — route operator
  (`src/karda/syntax.ml:308-320`, `parse_equality` → `Equality_each`); FC04 canonical
  attestation read this session (`port.karda:14` `by_index: tx`inputs`index = 0`,
  `:16`/`:19`/`:22`); CU-213-r2 ACCEPT precedent.
- `noneMoved:0=movedCount;` (`:264`, NEW this round) — the only form added by the
  revision. Integer literal as the left equality operand: grammatical on the route
  (`parse_primary` accepts `Integer` at `src/karda/syntax.ml:518-519`, and
  `parse_equality` calls `parse_sum` for both operands), semantically symmetric scalar
  equality, the operator itself fixture- and FC-attested, operand order not governed by
  any KRD rule — and it is the verbatim form the round-1 review's exact correction
  prescribed. `1b`/`0b` appear only in prose comments.
- Scalar `&` conjunctions (`:192`, `:208`, `:225`, `:244`) — FC canonical attestation
  confirmed by my own greps this session: FC01 `claim.karda:18` (`ok: signed &
  unlocked`), FC05 `claim.karda:20` and `port.karda:22` (`ok: signer_ok & unlocked &
  paid_ok` — the multi-conjunct shape used here); route `parse_and` builds
  `Boolean_and` on `Amp` (`src/karda/syntax.ml:247-262`). Sanctioned first use per the
  CU-213-r2 standard (canonical exemplars + route grammar), as round 1 adjudicated.
- No imports, no combinator, no registration (KRD-17 no-export posture); nothing
  fabricated (A7): every ledger-derived value arrives as a lambda parameter; no
  invented TxInfo view, no mint accessor, no embedded UPLC, no identity literal
  (KRD-12 — the source pins none: root_key/prefix/prefix-length are all consumer
  parameters, verified `:107-166`, `:365-371`).

## 3. Class 3 — Idiomaticity (quality, A4): **no finding**

- lowerCamelCase procedure names (`structuralSpendGate` … `updateExcludesStructuralMint`)
  and short per-leg bindings (`movedCount`, `noneMoved`, `addressPreserved`, …) — KRD-11.
- The count-threshold idiom is KRD-08's canonical shape; no mask is handed to a Boolean
  context unreduced; no surrogate condition invented (KRD-10 respected — every
  projection traces to a named source leg).
- House layout matches the accepted CU-084 library-module precedent (header narrative →
  pure Boolean projections → net-acceptance paragraph). Cosmetic only, not a finding:
  the final expression sits on the closing line (`gate };`, `noneMoved };`) where the
  fixture puts it on its own line — token streams identical, no rule governs the
  whitespace (same observation as round 1, unchanged by the revision).

## 4. Class 4 — Honesty (blocking, A2/A10): **no finding**

Audited claim by claim; nothing overstated, nothing fabricated, no missing limitation.

- SOURCE.md karda row: artifact path exists, purpose `spending/minting` matches the
  header (`:8`), provenance re-verified independently by me (source sha256, MIT, pin).
- VERIFICATION.md karda row: reproduced by my own run byte for byte (§6); the
  "re-gated post w4-r1-revise 2026-09-28" state is consistent with the coverage row's
  `revision: w4-r1-revise (2026-09-28)` and its `artifact_sha256` equal to the current
  bytes — the gate was genuinely re-run on the revised artifact, not carried over.
- LIMITATIONS.md karda section (`:61-77`): every gap claim tested holds — each maps to
  a real unsanctioned family with line numbers that grep/read-verify (take/drop 18
  sites §0; mint sites five-for-five; ordering, terminality, callbacks, deltas, nonce —
  all listed in §1). The net-acceptance relation is stated as KRD-17 requires ("registers
  no entry and admits nothing on-chain"; artifact `:267-281` "neither weaker nor
  stronger" against the library module — coherent, since the source registers no
  on-chain policy of its own). The lane-uncertainties paragraph still discloses both
  judgment calls (scalar `&` pinning; the dual purpose token).
- The round-1 overstated completeness claim is now true (§1). The three round-1
  precision defects (F-1's third prong, F-2, F-3) are corrected exactly (§0).
- One cosmetic observation, recorded here but NOT a finding: LIMITATIONS.md:77 says "my
  five conjunctive projections", a phrase written before the revision added a seventh,
  non-conjunctive projection; under any reading (the `&`-using projections number four;
  the per-leg-binding family still numbers five with `updateExcludesStructuralMint`
  joining `structuralSpendGate` in the count-threshold family) the sentence's substance
  — if review strikes scalar `&`, the conjoined projections need re-spelling — remains
  true and was equally imprecise before the revision (round 1 scrutinized the same
  sentence and did not find it misleading). No policy claim is affected.

## 5. Class 5 — License/provenance (blocking, A1/A8): **no finding**

Header block (`:1-12`) complete and correct: unit id `CU-088-linked-list`, corpus row
`CC-0088`, repo `Anastasia-Labs/aiken-design-patterns`, commit `dab059406035…`, path
`lib/aiken-design-patterns/linked-list.ak`, source sha256 `987a681…` (matches my own
run), license `MIT` (verified: `LICENSE` at the pinned tree root is the MIT License,
"Copyright (c) 2024 Anastasia Labs"), base commit `2c2700dcc…` (exists), date
2026-09-28, lane `w4-cu-0088-karda` (KRD-19(2) unit-based form; matches the coverage
row). Reviewer field `queued (a senior review is pending; you never self-accept)` is
correct for an artifact awaiting this round-2 decision — the controller fills it after
ACCEPT (KRD-19(1)). Catalogue row CC-0088 (read-only) corroborates row id, title,
category "Linked list / ordered set", license MIT, source pin. Coverage row (read-only)
records the same hash/lane/diagnostic/exit. No GPL/AGPL hygiene issue. The one-file
interlock holds (exactly one `.karda` in the unit directory — `ls …/*.karda | wc -l` = 1).

## 6. Class 6 — Parse evidence (blocking, A5/A6): **gate reproduced by me, verbatim**

My own run, from the repo root, this session:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

This matches VERIFICATION.md's karda row byte for byte (exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`) and the ask's
stated first-diagnostic law. Route-level control, also run by me: the locked fixture
itself rejects identically (`_build/install/default/bin/karda check
test/family/locked_fc01/family_vesting_claim.karda` → same diagnostic, exit 1; fixture
sha256 `ad279f33…d0b6153` matches the style-guide pin), proving the rejection is the
pre-lock route rejecting the leading `/` at line 1 column 1 (`src/karda/syntax.ml:135-155`:
`%` and `//` are the route's comments; a bare `/` falls to "unexpected character"), not
an artifact-specific defect. The karda binary resolves (symlink
`_build/install/default/bin/karda` → `_build/default/src/karda/karda_main.exe`, target
present and executable — verified this session).

**A6 determination — a6_confirmed: true**, on this basis:
1. Every locked-surface form the artifact uses is authority-sanctioned (§2: locked
   fixture, Phase 8 authority, style-guide KRD rules, FC canonical exemplars read this
   session, route grammar, pilot/W3 accepted precedents).
2. The parse failure is reproduced by me (above) and logged in VERIFICATION.md and the
   coverage row.
3. The identical rejection of the locked fixture itself shows the failure is route-level
   pre-lock behavior (the style guide's HARNESS baseline, corroborated live).

Per the verdict law, ACCEPT with a6_confirmed true and the route rejecting records the
artifact **accepted-pending-route**. No artifact form should be rewritten to satisfy the
route.

---

## Verdict summary

| Class | Finding | Disposition |
|---|---|---|
| 1 Fidelity | none — round-1 F-1 leg now rendered faithfully (`updateExcludesStructuralMint`); all other legs rendered or recorded with verified lines; purpose preserved | — |
| 2 Surface legality | none — all forms authority-sanctioned incl. the one new form `0=movedCount` (route-grammatical, reviewer-prescribed) | — |
| 3 Idiomaticity | none | — |
| 4 Honesty | none — F-2/F-3 corrected exactly; completeness claim now true; one cosmetic non-finding noted (§4) | — |
| 5 License/provenance | none | — |
| 6 Parse evidence | pass — gate reproduced by me, matches VERIFICATION.md byte for byte; fixture control identical | — |

**ACCEPT — accepted-pending-route (a6_confirmed: true). FINAL at this round (L-5).**
The controller records the verdict in `review-log.jsonl` (A12) and sets the coverage
row (A11).

## Checks run (all executed this session, from the repo root unless noted)

1. `shasum -a 256` artifact → `9d6cdbd6…aea8e` (matches ask and coverage row); corpus
   source `linked-list.ak` → `987a6811…31f095` (matches expected pin); `wc -l` = 2022.
2. Corpus source read in full (three passes: 1-700, 700-1400, 1400-2022); artifact read
   in full (281 lines); every header/LIMITATIONS line citation checked against the
   source.
3. Site enumerations by grep over the source: `bytearray.take|bytearray.drop` → 783
   791 962 964 1017 1024 1117 1120 1298 1305 1377 1381 1446 1447 1874 1876 1984 1986
   (exactly the artifact's list); `== root_key` → 545 603 763 867 995 1148 1278 1366
   1412 1846 (exactly the artifact's list).
4. Round-1 citations re-verified in the source: `:1202` (contract sentence verbatim),
   `:1237` (`dict.is_empty(tx_mint |> assets.tokens(list_nft_policy_id))`), `:102`
   (singular_utxo_indexer import), `:1231` (one_to_one call), `:33-35`/`:36-38`
   (purpose quotes verbatim), `:174-177` (delta disclaimer), `:526` (nonce).
5. Cross-module read: `singular-utxo-indexer.ak` in full head (`one_to_one` signature,
   `expect double_satisfaction_prevented`; sha256 in SHA256SUMS).
6. Locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` read; sha256
   `ad279f33…d0b6153` matches the style-guide pin. Phase 8 authority
   `PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab…f9bf4` matches the pin; extension-freeze
   lines 1266-1270 read (frozen list exactly as the artifact header cites).
7. Style guide `sections/karda.md` read in full (KRD-01..KRD-19); rubric
   `REVIEW-RUBRIC.md` read in full.
8. FC canonical attestations by my own grep: FC01 `claim.karda:18`, FC03
   `port.karda:28-33` (count idiom), FC04 `port.karda:14,16,19,22` (`=` incl. literal
   operand `= 0`), FC05 `claim.karda:20` / `port.karda:22` (three-conjunct scalar `&`).
9. Route grammar reads (read-only): `src/karda/syntax.ml` — lexer comment/character
   rules (`:135-155`), `parse_and`→`Boolean_and` (`:247-262`), `parse_equality`→
   `Equality_each` (`:308-320`), `parse_sum` reduction (`:304-343`),
   `parse_primary` Integer literal (`:518-519`), array-shape note (`:78-100`).
10. Parse gate, executed by me: `_build/install/default/bin/karda check
    examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.karda`
    → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1;
    fixture control run → identical diagnostic, exit 1; binary symlink target
    (`_build/default/src/karda/karda_main.exe`) present.
11. Pre-lock/retired vocabulary grep on the artifact (see §2) → exit 1; unit directory
    listing (exactly one `.karda`); LICENSE at pinned tree root (MIT);
    `git log -1 --format=%H 2c2700dcc…` → present.
12. Ledger reads (read-only, no writes): `corpus-idiomatic/cardano-2026-08-29/
    catalogue-map.jsonl` row CC-0088; `coverage.jsonl` CU-088 karda row (hash, lane,
    parse_exit 1, parse_state, diagnostic, `revision: w4-r1-revise`, `state:
    revise-needed` — awaiting this round's verdict); round-1 dossier
    `reviews/w4-r1/CU-088-linked-list-karda/REVIEW.md`.
13. No dune build, no make, no corpus-code execution; no writes outside this dossier
    (REVIEW.md, SHA256SUMS only); no ledger, src/, test/, or examples/ writes.

## Not checked

- The four sibling-language artifacts of CU-088 (cabol/pascard/adabasic/cardalog) are out
  of scope; only their SOURCE.md rows were read.
- CU-087's own artifact is same-wave reviewer material; used only as convention context
  (the header's unit-level attribution to it matches the CC-0087 catalogue note), never
  as proof — scalar `&` and the count idiom were sanctioned independently from FC
  canonical attestation + route grammar.
- Whether a future installed module set resolves anything is moot (no imports/exports in
  the artifact).
- W4 sibling cross-language purpose-token reconciliation (adabasic `spending`, cabol
  `spending`, cardalog `minting+spending`, karda `spending/minting`) is controller-owned
  (KRD-18-style reconciliation); each lane discloses its choice.
- The controller's wave-level claims beyond this unit were not re-verified.
- The lane self-reports behind LIMITATIONS.md are not in the repo and were not
  requested or reconstructed (bias control); LIMITATIONS.md was audited as
  controller-assembled text, claim by claim, against the source and the artifact.
