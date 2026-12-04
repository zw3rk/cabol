# Senior review — W7 round 1 — CU-127-muesliswap-order-book-contracts × cardalog

**VERDICT: ACCEPT** — record as **`accepted-pending-route`** (A6; a6_confirmed = true).

- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted; date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7
  review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.clog`
  (178 lines, 10031 bytes; sha256 `a54d8116eb568847bf5ea4afddf856c3e2d0a9c727c702533b399674e98da760`,
  recomputed this session — matches the ask's pin and `SHA256SUMS`).
- Corpus source: `repositories/MuesliSwapTeam/muesliswap-cardano-contracts/bdd5b2f34469/order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs`
  read IN FULL this session (183 lines); sha256 recomputed
  `96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748` — matches the pin.
  Corpus registry corroborated: `manifest/contract-files.jsonl` CF-0011924 (GH-0075,
  same repo/commit/path/sha256).

## Parse-evidence reproduction (A5/A6) — reproduced

Command run from `/Users/angerman/Projects/zw3rk/cabol` (the ask's exact command,
existing binary; no builds were run):

```
_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.clog
→ cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.clog:135:50-135:50: invalid character '['
→ EXIT=1
```

This matches VERIFICATION.md's cardalog section (exit 1, mechanical state
`parse-rejected-route-prelock`; the recorded diagnostic ending at `…clog:1` is a
prefix-truncation of the full first line `…clog:135:50-135:50: invalid character '['`
— the identical truncation appears in the `coverage.jsonl` row, so it is the gate
script's systematic shape, not a fabrication). The rejected construct is the `[` of
the module export list at artifact line 135 (`:- module(cu127_muesliswap_order_book_contracts, [order/1]).`,
column 50) — the same locked-surface construct the locked fixture itself is rejected
on (fixture `:- module(family_vesting_claim, [claim/1]).`, baseline `1:33 invalid
character '['`, HARNESS.md:74). A6 prong (b) satisfied.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is either translated or recorded in
LIMITATIONS.md (cardalog section, lines 62-76). Line-by-line cross-check of the
header's citations against the source read (all verified accurate):

- Datum/redeemer wire shape: `Order` fields :48-53, `OrderAction = CancelOrder |
  FullMatch` :67, `unstableMakeIsData ''OrderAction` :69, `OrderDatum{odOrder}` :72-74,
  `unstableMakeIsData` :64/:76 — tags 0/1 in declaration order is the correct
  unstableMakeIsData encoding for a 2-constructor type. The artifact head
  `spending_script(_TxOutRef, just(order_datum(order(Creator, _BuyCurrency, _BuyToken,
  _BuyAmount))))` (artifact:169-175) preserves the exact nested wire shape; creator
  is the first field of the inner `Order`, matching `oCreator`.
- CancelOrder leg (:87-88 → `checkSig` :148-149 `txSignedBy info (oCreator order)`):
  translated as `selected_cancel_order(Action), tx_signer(TxInfo, Creator)`
  (artifact:177-178) — the same creator-signature condition over the decoded datum.
  Faithful, no weakening, no strengthening.
- FullMatch leg (:89-91): `correctFull` (:141-146: getsValue creator-payout :113-118
  with `orderedValue` :100-102 and the 1500000-lovelace floor :144;
  `inputValueFromScript` :131-136 over `isOwnScriptInput` :124-129 and
  `scriptAddress` :120-122, threshold :145-146 with `ownInValue` :104-106) and
  `twoParties` (:151-156, `[_,_]` :155) are all inexpressible and ALL recorded in
  LIMITATIONS.md lines 65-68 with matching line cites. Posture is CLG-17 rung (b)
  fail-closed — correct rung: the branch authorizes consuming the escrow, so
  fail-open is barred. Mechanism verified in the artifact: `full_match_tag/1` is
  declared (:151-153) and defined (:159) and selected by NO clause (grep this
  session: occurrences only at :147 comment, :151-153 declarations, :159 fact) —
  every FullMatch context rejects. This is the CU-017 RecipientDeposit mechanism
  (CU-017 `.clog`:59-64, 82-91 read this session — identical shape: tag fact kept,
  no selector).
- The 1500000-lovelace floor (:144, :146), the four trace/error strings (:88, :90,
  :91, :111 — text compared verbatim, all four match), and `resolvePubKeyHash`'s
  traceError (:108-111) are recorded, not instantiated — correct per CLG-10 (no
  literal fabricated where its only consumers are gapped legs; CU-116 convention).
- Net acceptance relation (header :99-107, LIMITATIONS :64): "strictly stronger" —
  verified by my own reasoning: artifact accepts {Spending + well-formed
  order_datum + tag 0 + creator signs} = exactly the source's CancelOrder
  acceptance; FullMatch accepts nothing; decode failures, non-Spending purposes and
  unknown tags reject in both. Artifact acceptance ⊆ source acceptance. Claim true.
- Purpose (spending) preserved; the source's only entry is the typed spending
  validator (:85, :160-165, PlutusScriptV1 :181); the remainder :167-182 is
  serialization, correctly characterized as non-policy.
- No silent simplification found. No dual-purpose/subject-selection question (one
  validator per the pinned file; the row's other corpus files — app main, two
  compiled `.plutus` — are not policy sources).

## Class 2 — Surface legality (blocking): PASS

Every construct in the artifact body (lines 135-178) is sanctioned:

- `:- module/2` with export list, `:- use_module(cardano_plutus_v3).`,
  `use_module(order_datum_v1).`, `:- plutus(v3).`, `:- export_validator(order/1).`,
  `:- traversal_bound(tx_signer/2, signatories_of(1)).` — locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-7` (sha256 recomputed
  `a806be07…`, matches the style guide pin). Datum module name follows the
  `<contract>_datum_v1` convention (fixture `vesting_datum_v1`, CU-017
  `escrow_datum_v1`, CU-153 `uniswap_datum_v1`).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` directives — LD-D3
  authority-sanctioned supplemental forms (Phase 8 authority extracted this
  session: "Use Prolog-shaped directives…"); the `integer` argument type and the
  in/semidet tag-test modes are attested by the accepted CU-017 artifact
  (`.clog:36-50`), the campaign's model for this idiom.
- Tag facts + `selected_cancel_order(Action) :- tx_redeemer_constr(Action),
  cancel_order_tag(Action).` — FC05 `dispatch.clog:17-21` pre-lock attestation +
  accepted CU-017 `.clog:52-57`; pending-route status disclosed in LIMITATIONS :72
  and header :60-62 per CLG-15's redeemer row.
- Entry head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...)))`
  — fixture:10-17; nested datum head `order_datum(order(...))` — accepted CU-153
  nested-head convention (`.clog:365` `just(uniswap_pool(liquidity_pool(_CoinA, …`);
  named ignores `_Redeemer/_TxOutRef/_BuyCurrency/_BuyToken/_BuyAmount` — CLG-05,
  fixture:13-14, CU-017 accepted the identical value-field-as-named-ignore pattern.
- `tx_signer/2` — fixture:18, CLG-06. Traversal bound declared as in the fixture
  and CU-017 for the same ground-membership usage.
- No invented syntax: byte scan (python3) shows pure printable ASCII + LF, no CR,
  file ends `tx_signer(TxInfo, Creator).\n`. Grep of the non-comment body for
  `-> ; ! findall once( not( \+ assert retract call( =.. /* #` found nothing.
  `[` appears only in the module export list (the fixture's own form) — no
  cross-language leakage, no Mercury `pred … is` syntax, no dossier draft forms.

A6 prong (a) satisfied: every locked-surface form is fixture-, authority-,
canonical-, or accepted-precedent-sanctioned; the two pending-route items
(`tx_redeemer_constr/1`, the schema modules) are exactly CLG-15's disclosed rows.

## Class 3 — Idiomaticity (quality): PASS

- Skeleton, tag/selector idiom, head style and posture commentary mirror the locked
  fixture and CU-017 (the campaign's accepted model for this exact leg shape).
  Naming is policy-descriptive snake_case (`cancel_order_tag`, `selected_cancel_order`,
  `order/1` entry; CLG-14); module name is the unit slug (CLG-02). Header technical
  comments model FC05 `dispatch.clog:1-4` per CLG-01; provenance block first
  (artifact:1-12).
- Header length (133 comment lines) is campaign-consistent (CU-153's accepted
  `.clog` header is longer). No non-idiomatic-but-legal construct found; no rewrite
  suggestions needed.

## Class 4 — Honesty (blocking): PASS

Audited every testable claim in the companions; none overstated, none fabricated:

- Provenance: sha256 of source recomputed by me — matches. Repo/commit/path match
  the ask and the corpus manifest row CF-0011924.
- Expressibility-gap claims independently corroborated: (a) "no relation reads tx
  inputs" — grep over `examples/family/contracts/*/cardalog/*.clog` + the locked
  fixture for input relations: no matches; same for address/credential projection
  relations; (b) "pre-lock tx_output/2 reaches only a lovelace amount to a
  payment-key payee" — verified at FC05 `dispatch.clog:11` (`pred
  tx_output(payment_key_hash::out, integer::out)`) and :22; (c) value-algebra census
  corroborated by accepted CU-110 LIMITATIONS:80 ("the value algebra has no form")
  and CU-116's cardalog section (same repo, accepted prior wave).
- Fail-closed claim verified mechanically (no selecting clause for `full_match_tag`).
- Net-relation claim verified by reasoning (see class 1). LIMITATIONS carries the
  CLG-17-required net-relation sentence.
- VERIFICATION.md's gate record matches my reproduction (exit, state, diagnostic
  prefix; see above). "No parse or build was run [by the lane]" is consistent with
  the controller-run gate record and the coverage row.
- Non-findings checked and cleared: (i) the cardalog section records no dedicated
  V1→V3 ScriptContext-encoding entry — consistent with accepted precedent (CU-153,
  CU-145, CU-017 all render V1-era sources on the locked V3 surface with no such
  entry; the cabol lane's extra note is that surface's own convention), and the
  header does disclose the source is PlutusScriptV1 (:181); (ii) the CU-128
  reference is disclosed in LIMITATIONS :76 as a same-wave unaccepted census
  reference, and every claim it supports is independently corroborated by accepted
  CU-110/CU-116 — no weight rests on it.

## Class 5 — License/provenance (blocking): PASS

- Header carries all required fields (artifact:1-12): unit id, corpus row CC-0127,
  repo, commit, path, source sha256, license, purpose, base commit, date, lane
  `w7-cu-0127-cardalog` (matches the `coverage.jsonl` row exactly, per CLG-19.2),
  reviewer `queued` — correct for a first-round artifact (rubric: queued-plus-id
  only after an earlier round; wave-consistent shape, cf. CU-043/CU-115 `.clog:12`).
- License disclosure judged per the ask (user settled the promotion 2026-09-30):
  corpus registry `manifest/repositories.jsonl` GH-0075 records `license: None` /
  `license_spdx: None`, and `licenses/MuesliSwapTeam/muesliswap-cardano-contracts/`
  is empty (no captured LICENSE) — the verbatim `unknown` in header and SOURCE.md
  ("empty corpus record — user promotion 2026-09-30") is a faithful disclosure,
  neither invented nor upgraded. SOURCE.md carries all fields plus per-language
  artifact paths.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cardalog section records command form, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line; I reproduced the
gate myself with the ask's exact command and got exit 1 with
`CLOG-LC2-E-PARSE … :135:50-135:50: invalid character '['` at the locked module
export-list form (see top). Logged + reproduced ⇒ A6 complete together with class 2.

## Findings (all non-blocking observations; none requires revise)

1. **(observation, parse evidence)** VERIFICATION.md's recorded diagnostic ends at
   `…clog:1` — a prefix of the true first line `…clog:135:50-135:50: invalid
   character '['`. The identical truncation is in `coverage.jsonl`, so it is the
   gate script's systematic shape (the sibling CU-043 dossier records the same
   phenomenon); exit and mechanical state match my reproduction. No correction
   needed in the artifact.
2. **(reconciliation item, unit-level posture — per the review instruction, not a
   per-cell defect)** The cardalog header's sentence "This unit's
   pascard/abas/karda sibling lanes hold the same branch shut" (artifact:96-97) is
   accurate for pascard/abas (both LIMITATIONS sections record FullMatch
   fail-closed) but flattens karda: the karda artifact (read this session) is
   redeemer-blind — its guard admits the creator-signed slice under ANY redeemer,
   including a FullMatch whose correctFull/twoParties fail; its own record defends
   this under the adjudicated CU-212/CU-138 redeemer-abstraction rule. The cabol
   lane (not named in the sentence) partially renders FullMatch with disclosed
   fail-open corners. Three different postures across the unit's five languages —
   the controller should reconcile this at the wave gate; the cardalog cell itself
   chose the correct, conservative rung.
3. **(observation, disclosure)** The cardalog LIMITATIONS section, unlike the cabol
   one, carries no explicit V1→V3 encoding-stance entry. Precedent-consistent
   (CU-153/CU-145/CU-017 accepted without it; the locked surface offers only the V3
   spelling, so no choice was made) and the header discloses the V1 source. Not a
   gap.

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact (`a54d8116…`, matches ask) and the pinned source
   (`96677cc0…`, matches ask); plus SOURCE.md/LIMITATIONS.md/VERIFICATION.md for
   `SHA256SUMS`.
2. Full read of `OrderValidator.hs` (183 lines) and the artifact (178 lines);
   ~25 source-line citations in the header cross-checked line by line.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   `CLOG-LC2-E-PARSE … :135:50-135:50: invalid character '['` (the ask's exact
   command; no dune build/make run).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…`
   (matches the style guide pin); fixture read in full.
5. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` LD-D1..LD-D4 text extracted
   (python3) — directive forms and in/semidet guidance confirmed.
6. Precedent reads: CU-017 `.clog` (full), CU-153 `.clog` (nested-head grep
   :349-381 + header V1/V3 grep), CU-116 LIMITATIONS cardalog section, CU-110
   LIMITATIONS value-census grep, CU-103 existence + head+tag refusal grep, FC05
   `dispatch.clog` (full).
7. Legality greps: forbidden Prolog forms in the artifact body (no matches);
   canonical-source greps for tx-input and address/credential relations (no
   matches); `full_match_tag`/`selected_` occurrence grep (no selecting clause).
8. Byte scan (python3): printable ASCII only, no CR/tabs, ends `.\n`.
9. `coverage.jsonl` row for CU-127 cardalog: lane/reviewer/state/sha consistent
   with header and this review.
10. Corpus registry: `manifest/contract-files.jsonl` CF-0011924 and
    `manifest/repositories.jsonl` GH-0075 (`license: None`);
    `licenses/MuesliSwapTeam/muesliswap-cardano-contracts/` empty.

## What I did NOT check

- The four sibling-language cells (cabol/pascard/adabasic/karda) are NOT under
  review here; their postures were read only as far as needed for the cardalog
  header's cross-lane sentence (finding 2) and are credited as controller-assembled
  claims, not proof.
- The controller's "5/5 provenance_ok" and per-lane re-verification claims beyond
  the cardalog-relevant sha (which I did verify myself); the controller's r1 gate
  edit on the pascard artifact (recorded in VERIFICATION.md) was not audited.
- No dune build or make was run (per instruction); the prebuilt
  `_build/install/default/bin/cardalog` binary was used as-is. Whether the
  `order_datum_v1`/`cardano_plutus_v3` schema products will resolve once built is
  an A6 wave-gate question, not checkable here (grep confirms no such module exists
  under `src/` or `test/` at this commit — expected per plan §2.2).
- The upstream GitHub repository was not contacted (offline review); provenance
  rests on the hash-verified local pinned copy.
- Semantic execution of the artifact (no locked-surface checker exists yet); the
  A6 determination is textual-sanction + reproduced route rejection, as the rubric
   defines it.
