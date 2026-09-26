# Senior review (W2 round 1) — CU-123-plinth-template-auction × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The route rejects the artifact at the campaign base commit
(`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` and to the locked fixture's own baseline rejection), so the
controller-side recording is **accepted-pending-route** per rubric §5 and the
ask's verdict law. The artifact is a fail-closed (constant `0b`) spending
validator for the Plinth template first-price auction whose entire policy
obligation set — NewBid/Payout redeemer dispatch, the redeemer-carried Bid, all
five validator parameters, the bid fence's finite upper bound, and every
output/value/continuation-output leg — is inexpressible on the locked Karda
surface; every leg is recorded with source-line citations in the artifact's own
comments and in `LIMITATIONS.md`, each of which I re-verified against a full
read of the pinned source. The fail-closed reasoning (both fences are closed
and coincide only at the single-point range exactly on `endTime`, so any
accepting redeemer-blind policy admits source-rejected spends) is logically
sound and mechanically re-derived from Plutus `to`/`from`/`contains` semantics
(§4, H5/H6). Three non-blocking observations (§8) are controller-owned; none
requires an artifact line change.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.karda` — 136 lines, sha256 `dde5720772a585388615cfdf34f98905a597006657a7029e884371878be1b3f1` = the hash the ask names (my `shasum -a 256`, check 1). `git status --porcelain` on the unit directory is empty (check 13) — unmodified by me.
- **Corpus source of record (read in full, 257 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plinth-template/af68a89b968f/template/src/AuctionValidator.hs` — sha256 `c5a113cba7ffe17e68853839e36754b0bd01c4982fa0f2bd50f72ebd1569db59` = the expected value in the ask, in the artifact header (:6), in `SOURCE.md:9`, and in `units.jsonl` CU-123 `source_sha256` (checks 2/15). Read and hashed only; **no corpus code executed**.
- **Corroboration read (not the source of record):** pinned repo `LICENSE.md` (Apache License 2.0 — verifies header :7 / `SOURCE.md:10` / `units.jsonl` license, check 14); `units.jsonl` CU-123 row (multi-script split notes AuctionValidator.hs as the unit's source; `template/src/` listing confirms `AuctionMintingPolicy.hs` exists as a separate file outside this unit's source-of-record, check 16).
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (98 lines; karda section = :64-79), `VERIFICATION.md` (43 lines; karda section = :30-35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 9; Karda actions §LD-K1/K2/K3 at :865-1004 plus regions :156-213, :405-450, :1205-1220, :1266-1290 read this session); `REVIEW-RUBRIC.md` read in full. Precedents read: `CU-006-…-auction-scal.karda` in full (the accepted W2 fail-closed auction sibling — `0b` :125, combinator :130-133, export :136), its w2-r1 ACCEPT dossier (calibration), `CU-005-…-auction-aike.karda` (:1-47; the differently-shaped `AuctionDatumV1` twin), `CU-017`/`CU-040`/`CU-042` karda (import names + `0b` posture, grep/read), `CU-164-…-vesting-spend.karda` (datum-module integer-fields citation, grep).
- **Campaign ledger read-only cross-checks:** `corpus-idiomatic/cardano-2026-08-29/units.jsonl` CU-123 row (`unit_id`, `contract_id: CC-0123`, `category: Auction`, `license: Apache-2.0`, `wave: W2`, source repo/commit/path/sha — all match the header and the ask); `waves/W2-selection.md:80` (CU-123 selected, "multi-script split names AuctionValidator.hs as main"); base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` verified an existing commit (`git cat-file -t` → `commit`, check 11). No ledger modified.

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**. Date **2026-09-22** (ask-pinned reviewer date; executed this session on host date 2026-09-26). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. **W2 review round 1** (campaign plan T-21); review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so every claim in them was treated as an assertion to test, never as proof — §4 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-123-plinth-template-auction-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged — ledgers were **read only**. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` (symlink → `../../../default/src/karda/karda_main.exe`, dated Sep 13) was used as-is, exactly as the ask names (staleness not audited, §7). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source file declares exactly one script purpose: the spending validator
`auctionTypedValidator` (`AuctionValidator.hs:89-214`), wrapped untyped at
:216-233. A `grep -c "mint\|Mint"` over the pinned file returns **0** (check
17), so the artifact's `purpose: spending` header token (:8) and its "one
spending validator … and no minting policy" claim (:14-16) are exact — **no
purpose swap** (A9). The corpus row's minting half lives in the sibling file
`AuctionMintingPolicy.hs` (`template/src/` listing, check 16), outside this
unit's source-of-record per the wave-selection split (`units.jsonl` notes,
`W2-selection.md:80`) — a selection fact, not an artifact gap.

I traced every policy-bearing element of the source to the artifact or to a
limitations entry; every header line-citation below was re-checked against the
pinned file this session:

| Source element | Where recorded |
|---|---|
| `AuctionParams` — seller pkh, currency symbol, token name, min bid lovelace, end time (:20-33), applied as compiled Data (:228-233) | no locked validator-parameter construct (KRD-19(3)); recorded as a gap, not relocated (all five consumers sit in inexpressible legs; the CU-006 disposition), not left an unresolved symbol, no fabricated literal (KRD-12) — artifact :18-20, :81-88; LIMITATIONS :72 |
| `Bid` fields addr/pkh/amount (:40-47) and the custom `Eq` comparing only pkh+amount, ignoring address bytes (:54-60) | recorded in the mapping prose and the module-field contract — artifact :23-26, :105-108; LIMITATIONS :73 |
| Datum `AuctionDatum` newtype wrapping `Maybe Bid` (:62-65, newtype ToData derivation :67-72) | no single-tag `constrType` spelling for the Maybe; `AuctionDatumV1` module owns the field spelling (Just = constr 0 …, Nothing = constr 1); the policy reads no datum field (CU-040 Status precedent) — artifact :76-79, :101-108; LIMITATIONS :73 |
| Redeemer `NewBid Bid` (constr 0) / `Payout` (constr 1) (:78-82) with redeemer parse failure erroring (:96-100) | no redeemer reaches the locked policy (KRD-15(4), KRD-15(6); combinator passes `[tx;datum]` only) — artifact :27-28, :47-59; LIMITATIONS :66 |
| Spent-datum narrowing `SpendingScript _ (Just (Datum datum))` with parse-error traces (:102-109) | combinator owns purpose, raw ABI and the required-Just decode (authority :905-941) — artifact :48-53 |
| `sufficientBid` (:132-135): redeemer amount > standing bid, or ≥ `apMinBid` on first bid | inexpressible — redeemer-carried amount and parameter both carrierless — artifact :31-32, :73-75; LIMITATIONS :67 |
| `validBidTime` (:136-137): `to endTime contains range` — closed not-too-late fence needing the range's finite UPPER bound | no upper-bound checked view documented (only `tx[`validity;`from]`, KRD-15(5)-(6)) — artifact :32-34, :64-67; LIMITATIONS :68 |
| `refundsPreviousHighestBid` (:138-149): output to previous bidder pkh with exact lovelace, `Nothing` case vacuously true | output address/value traversal unsanctioned (KRD-15(5)) — artifact :34-36, :67-73; LIMITATIONS :70 |
| `correctOutput` (:156-184): exactly one continuing output, inline-datum decode to the new bid under the custom `Eq` (:159-172, incl. `OutputDatumHash`/`NoOutputDatum`/decode-failure errors :167-172), value = bid lovelace + qty 1 auction token (:174-178) | continuation-output counting, output inline-datum decode and output-value reads unsanctioned — artifact :36-39, :67-73; LIMITATIONS :71 |
| `validPayoutTime` (:185-186): `from endTime contains range` — closed not-too-early fence | spellable in isolation as inclusive `>=` over the effective finite lower-bound view, but `endTime` has no carrier (parameter) — artifact :40-41, :61-64; LIMITATIONS :69 |
| `sellerGetsHighestBid` (:188-199): output to seller pkh with exact standing amount, vacuous when no bid | output traversal unsanctioned — artifact :41-43; LIMITATIONS :70 |
| `highestBidderGetsAsset` (:201-214): qty 1 auction token to highest bidder, else back to seller | output/token-quantity traversal unsanctioned — artifact :43-45; LIMITATIONS :70 |
| No signature required on either path (grep: no `signator…` anywhere in the source, check 17) | stated and load-bearing in the soundness argument — artifact :94-96 |
| Untyped wrapper + compiled-code application (:216-233) | host compilation plumbing the combinator and export registration replace — artifact :50-53 |
| `PlutusTx.asData` demo block `Bid'`/`AuctionRedeemer'` (:235-256) | template-internal duplicate declarations, no validator code references them; not translated — LIMITATIONS :76 (verified: the block exists at :235-256 and nothing in `auctionTypedValidator` references the primed types) |

The fail-closed posture is the correct KRD-17 rung and the reasoning is sound
(re-derived, not trusted): the combinator passes no redeemer (authority
:916-928 — `userFunc[ctx`tx;typedDatum]`, two arguments), so one body serves
both paths. Both fences are closed (`to t` = (−∞, t], `from t` = [t, +∞) —
Plutus `Interval` semantics; §4 H5/H6), so they coincide only at the
single-point range `[endTime, endTime]`; a redeemer-blind policy enforcing
either fence alone admits the other path's source-rejected spends (a
post-close bid passing the payout fence; an early payout passing the bid
fence), and enforcing both still verifies none of either path's state checks.
The only other expressible guard family — signatory membership — is
source-rejected (no signature is required anywhere), so no expressible guard
is sound redeemer-blind. Constant `0b` follows. The net acceptance relation —
"strictly stronger: this artifact rejects every transaction; it accepts
nothing the source accepts and nothing it rejects" (artifact :97-99,
LIMITATIONS :74) — is **true by construction** (`0b` + the authority's adapter
semantics "`0b` rejects", :939-941) and satisfies KRD-17's stated-relation
requirement. Policy-bearing literals (constr indices 0/1, qty-1 token, exact
lovelace equalities, tag-0 datum constructor, field order) all appear in the
recorded obligations.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS**

Every non-comment form in the artifact is sanction-traced:

- `imports:`PlutusV3`AuctionDatumV1;` (:110) — fixture :2 form (symbol-vector import list), KRD-03(1).
- `auctionLogic:{[tx;datum] … 0b };` (:116-125) — fixture :3-7 lambda form; `0b` is a sanctioned Boolean atom (KRD-07/KRD-12, authority :939-941); the constant-reject lambda is the KRD-17(b) posture the style guide explicitly permits ("reject-all as a policy lambda that never admits"), with four accepted karda precedents carrying the identical shape (CU-006 :111-126 verified in full this session; CU-017/CU-040/CU-042 verified by grep/read). This is also the review-confirmation KRD-15(8) asks for: the degenerate constant-Boolean combination is sanctioned here by KRD-17(b) plus precedent.
- `compiledValidator:PlutusV3.spendingValidator[AuctionDatumV1.AuctionDatum; auctionLogic];` (:129-132) — fixture :10-13 combinator form; module-qualified datum type per KRD-14 (fixture :11 `VestingDatumV1.VestingDatum`).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:135) — fixture :16, KRD-05.
- Comments: 108 lines begin `/` at line start; the in-lambda block (:117-123) is whitespace-indented (`/ …` after whitespace stays a comment — KRD-02, authority :437-438, :983-987). Grep for slash outside comment context (:55, :57, :71, :108, :122 — all inside `/`-started comment lines, e.g. "NewBid/Payout", "CU-006/CU-040", "output/value") found no attached-slash misuse; no iterator `+/` is needed or used (check 18). No percent comments, no pre-lock `plutus: v3`/`on Tag:`/`ctx: ScriptContext` forms, no dossier-only algebra, no glyph/Unicode syntax (KRD-13), no pseudo-imports, no embedded UPLC (A7).

Judged by **sanction, not route acceptance** (rubric §5): at the base commit
the route speaks the pre-lock surface and rejects the locked fixture itself
(check 10b), so the artifact's nonzero exit is evidence, not a defect.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS**

The artifact models the locked fixture's four-part skeleton exactly (header
comments → `imports:` → named policy lambda → combinator → explicit export —
KRD-01, KRD-03), uses lowerCamelCase bindings (`auctionLogic`,
`compiledValidator` — KRD-11), a CamelCase versioned datum-module name
(`AuctionDatumV1`, the `VestingDatumV1`/`EscrowDatumV1`/`AuctionStateV1`
pattern), explicit name-blind entry selection (KRD-05), and q slash-comment
provenance (KRD-02). The dense mapping prose is the accepted campaign register
for fail-closed artifacts (CU-006, read in full, carries the same density and
was ACCEPTED in this wave/round). No non-idiomatic construct to rewrite; no
rule id to cite against it.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS**

Every testable claim in the artifact header/`SOURCE.md`/`LIMITATIONS.md` that I
could check checked out:

- **H1 (provenance):** header :3-6 repo/pin/path/sha = the ask's values = `units.jsonl` CU-123 = my own `shasum -a 256` of the pinned file (checks 1/2/15).
- **H2 (license Apache-2.0):** pinned repo `LICENSE.md` reads "Apache License, Version 2.0, January 2004" (check 14); matches header :7, `SOURCE.md:10`, `units.jsonl`.
- **H3 (purpose/no minting):** `grep -c "mint\|Mint"` on the source → 0; the file declares `auctionTypedValidator` (:89), `auctionUntypedValidator` (:217), `auctionValidatorScript` (:228) only (check 17 + full read). Header :8/:14-16 exact.
- **H4 (no signature):** `grep -nE "signator|Signator|txInfoSignatories|signature"` on the source → no matches (check 17). The soundness argument's load-bearing premise (artifact :94-96) is true.
- **H5 (bid fence closed, needs finite upper bound):** `validBidTime = to (apEndTime params) `contains` txInfoValidRange txInfo` (:137); Plutus `to t` is the closed (−∞, t] interval and `contains` is superset, so the fence bounds the range's finite UPPER bound — exactly as the artifact states (:32-34, :64-67). No pinned `Interval.hs` exists locally (the corpus vendors no plutus-ledger-api; the adabasic lane uncertainty records the same), so this grounding is the standard PlutusLedgerApi.V1.Interval reading — stated as such, not overclaimed.
- **H6 (payout fence closed, inclusive `>=` over the effective view):** `from t` is closed [t, +∞); containment of the whole range reduces, over the documented effective finite lower-bound view (closed s→s, open s→s+1 ms — authority :977-981), to `F >= t` inclusive in both arm cases — the artifact's "inclusive >= over the effective finite lower-bound view (the source's from-bound is closed)" (:61-64) is exact and consistent with KRD-16's inclusive-contains pin. The fence is recorded inexpressible for want of a carrier (`endTime` is a parameter), so no unpinned helper mapping is asserted as artifact behavior.
- **H7 (single-point coincidence):** both fences holding ⇔ range ⊆ {endTime} ⇔ `[endTime, endTime]` — artifact :90-94 exact; this is the "precision point" the lane uncertainty flags vs CU-006's never-coinciding strict fences, and it is correctly stated.
- **H8 (custom `Eq` / constr indices / vacuous legs / line citations):** `Eq` ignores `bAddr` (:54-60); `makeIsDataSchemaIndexed [('NewBid,0),('Payout,1)]` (:82); `Nothing -> True` vacuous arms (:140, :190); `bid PlutusTx.== bid'` under the custom Eq in `correctOutput` (:164). Every `:NNN` citation I spot-checked in the header and LIMITATIONS — :20-33, :40-47, :54-60, :62-65, :74-82, :96-100, :102-109, :111-131, :132-135, :136-137, :138-149, :156-172, :169-172, :174-178, :185-186, :188-199, :201-214, :216-233, :228-233, :235-256 — resolves to the claimed construct.
- **H9 (module-field contract):** "the nested Bid field types … are the product datum library's implementation contract, as with the CU-164/CU-207 integer fields" (artifact :105-108): CU-164's karda exists and records its datum fields as arbitrary-precision integers (:87-92, grep, check 19); CU-207 exists (`CU-207-gimbalabs-helios-faucet`). The Maybe-encoding parenthetical "Just = constr 0 carrying the addr, pkh, amount fields … Nothing = constr 1" (:76-78) compresses one nesting level (PlutusTx `Maybe` encodes Just x as constr 0 with the single field x — here the Bid constr — not the three fields directly); the essential sum-type fact (no single-tag spelling) is right, the datum is never read by the policy, and the nesting detail is delegated to the module contract — imprecision, not misstatement (§8, obs 3).
- **H10 (precedent citations):** "the CU-006/CU-040 precedent" (:57), "the CU-040 Status precedent" (:79), "the CU-006 disposition" (:86) — CU-006/CU-040 karda artifacts exist with the cited postures (read/grep, checks 12/19); the CU-006 w2-r1 dossier records ACCEPT for the same fail-closed disposition.
- **H11 (VERIFICATION.md data):** karda section (:30-35) records command `dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`), exit 1, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` — I reproduced exit 1 and the byte-identical diagnostic running the named binary directly (check 10a). The lane's note that it did not run the route (LIMITATIONS :77) is consistent with VERIFICATION.md being the controller-run W2 authoring gate (its :3 dates it 2026-09-26).
- **H12 (no overstated fidelity):** nothing anywhere claims partial enforcement; the header states "the body admits nothing" (:113-115) and the net-relation sentence appears in both artifact (:97-99) and LIMITATIONS (:74) and is true.

No fabricated verification data, no missing limitation with acceptance impact,
no overstated claim found.

## 5. Class 5 — License / provenance (blocking, A1/A8): **PASS**

Header block (:1-12) carries all A1 fields: unit-id, corpus-row (CC-0123),
source-repo, source-commit `af68a89b968f5978758047f6da855ba57553f447`,
source-path, source-sha256 (verified, check 2), license Apache-2.0 (verified
against the pinned `LICENSE.md`, check 14), purpose (spending — correct for
the source-of-record), base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(exists; `git cat-file -t` → `commit`, check 11), date `2026-09-24`, lane
`w2-cu-0123-karda` (KRD-19(2) unit-based convention, matches the CU-006
sibling's `w2-cu-0006-karda`), reviewer `queued` (correct for a first-round
review per the ask and KRD-19(1); the trailing parenthetical restates the
never-self-accept rule and is harmless). `SOURCE.md` karda section (:35-39)
matches the artifact path and purpose. Apache-2.0 is license-clean (A8; no
GPL/AGPL decision needed).

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS** — a6_confirmed: **true**

- `VERIFICATION.md:30-35` records the karda gate: command `dune exec karda -- check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- I reproduced it myself this session: `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-123-plinth-template-auction/CU-123-plinth-template-auction.karda` → exit **1**, stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character` — byte-identical (check 10a).
- Baseline: the same binary on the locked fixture `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (check 10b) — the pre-lock route rejects the locked surface itself, exactly as `sections/karda.md`'s verification note records.
- A6 determination: every locked-surface form the artifact uses is authority-sanctioned (§2) **and** the parse failure is reproduced and logged — **a6_confirmed = true**; the artifact stands accepted-pending-route. No demand is made to weaken it to satisfy the pre-lock route (rubric §5).

## 7. What I did NOT check

- Staleness of the pre-existing `_build/install/default/bin/karda` binary (the ask forbids `dune build`/`make`; I used the binary as-is, exactly as instructed — it is a symlink dated Sep 13, before the campaign base commit of 2026-09-18, which is the expected direction for a baseline pin).
- No semantic execution of the compiled validator (no such route exists at the base commit for the locked surface; A6 covers this).
- The pascard/adabasic/cabol/cardalog sibling artifacts of this unit — out of scope for this single-artifact review (unit-level facts cited from them are recorded as controller-assembled claims, and where load-bearing — the module-name collision — I re-verified against the named CU-005 karda artifact itself).
- Non-karda sections of `VERIFICATION.md` beyond confirming presence (the other languages' parse states are their own reviewers' evidence).
- Plutus `Interval` semantics grounding: no pinned `Interval.hs` exists locally (corpus vendors no plutus-ledger-api); H5/H6 rest on the standard PlutusLedgerApi.V1.Interval reading, which the artifact itself states no more strongly than this.

## 8. Non-blocking observations (controller-owned; no artifact line change required)

1. **Module-name twin:** `AuctionDatumV1` is also CU-005's (Aiken auction) karda import name with a different shape (CU-005 header: six-field datum seller/highest_bidder/highest_bid/expiration/asset_policy/asset_name vs this unit's one-field `highestBid`). The unit's own LIMITATIONS already records the collision twice (adabasic uncertainties :28 item 3; cardalog :55 "controller reconciliation when schema products land"), and the accepted CU-006 artifact dodged it by renaming to `AuctionStateV1` ("distinct from the Aiken sibling's differently shaped AuctionDatumV1"). The karda artifact here neither renames nor repeats the note; a CU-006-style "distinct from the CU-005 sibling's differently shaped AuctionDatumV1" clause would close the cross-language symmetry at the next touch. Not a fidelity break: the module is unresolved at base regardless (A6), the name is honestly justified ("named for the source's own datum type"), and reconciliation is controller-owned per the unit's own record.
2. **Date convention:** header `date: 2026-09-24` (lane authoring) vs `SOURCE.md:12` `Translation date: 2026-09-26` (controller assembly) — the identical convention the CU-006 w2-r1 review recorded as observation 2 across W2 siblings. Convention, not a defect.
3. **Maybe-encoding compression:** the header's "Just = constr 0 carrying the addr, pkh, amount fields in the source order" (:76-78) flattens the `Maybe Bid` nesting by one level (strictly: Just = constr 0 with one field, the Bid constr 0, which carries addr/pkh/amount). Prose inside a recorded gap about a datum the policy never reads; immaterial, but the module contract should spell the nesting when schema products land.

---

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256 <artifact>` → `dde57207…e1b3f1` = the ask's value. **Pass.**
2. `shasum -a 256 <corpus AuctionValidator.hs>` → `c5a113cb…69db59` = the ask's expected value = header :6 = `SOURCE.md:9` = `units.jsonl`. **Pass.**
3. Read in full: artifact (136 lines); corpus source (257 lines); `SOURCE.md`; `LIMITATIONS.md`; `VERIFICATION.md`; `REVIEW-RUBRIC.md`; `sections/karda.md`; locked fixture; `CU-006-…-auction-scal.karda`; the CU-006-karda w2-r1 REVIEW.md (calibration). **Pass.**
4. `ls` unit directory — artifact + SOURCE/LIMITATIONS/VERIFICATION present. **Pass.**
5. `grep -n -i "karda" PHASE8-DESIGN-ACTIONS.html` + targeted reads (:156-213, :405-450, :865-1004, :1205-1220, :1266-1290). **Pass.**
6. Read locked fixture `test/family/locked_fc01/family_vesting_claim.karda` in full. **Pass.**
7. (folded into 8/9) authority hashes verified.
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…0b6153` = `sections/karda.md:5` claim. **Pass.**
9. `shasum -a 256 PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` = `sections/karda.md:8` claim. **Pass.**
10. a) `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (byte-identical to `VERIFICATION.md:35`). b) same binary on the locked fixture → exit 1, identical diagnostic (route baseline). **Pass.**
11. `git cat-file -t 2c2700dcc…c36f` → `commit`. **Pass.**
12. Precedent reads/greps: CU-006 karda in full (`0b` :125, combinator :130-133, export :136); `grep "^imports"` CU-017/CU-040/CU-042 karda (`EscrowDatumV1`/`VaultStateV1`/`VestingConfigV1`); CU-005 karda :1-47 read (`AuctionDatumV1` :27, six-field datum header); CU-164 karda grep (integer datum fields :87-92); CU-207 directory exists. **Pass.**
13. `git status --porcelain` on the unit directory → empty (artifact unmodified by me). **Pass.**
14. `head -8 <pinned repo>/LICENSE.md` → "Apache License, Version 2.0, January 2004". **Pass.**
15. `python3 json` parse of `units.jsonl` CU-123 row — CC-0123, Auction, Apache-2.0, W2, source repo/commit/path/sha all match. **Pass.** (Read-only.)
16. `ls <pinned repo>/template/src/` → `AuctionMintingPolicy.hs` + `AuctionValidator.hs`; `W2-selection.md:80` grep — split names AuctionValidator.hs as main. **Pass.**
17. Source greps: `grep -nE "signator|Signator|txInfoSignatories|signature"` → no matches (exit 1); `grep -c "mint\|Mint"` → 0. **Pass.**
18. Artifact slash-usage scan: `grep -c '^/'` → 108 comment lines; `grep -nE '[^/ ]/'` hits all inside comment lines (no attached-slash misuse). **Pass.**
19. `grep "AuctionDatumV1\|VestingDatumV1"` over `src/`+`test/` → only the locked fixtures reference datum-module names; no `AuctionDatumV1` module product resolves at base (the A6 situation; fixture's `VestingDatumV1` identical). **Pass.**
