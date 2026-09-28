# Senior review — CU-124-plinth-faucet-validator × CardaLog (W3 round 1, T-21/L-5)

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six rubric
classes on my own independent derivation; no idiomaticity findings either. Expected
controller disposition: **accepted-pending-route** (a6_confirmed true; the base-commit
`check` route rejects the locked surface — evidence, not a defect, reproduced by me and
logged in VERIFICATION.md).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.clog` — 136 lines (`wc -l`), sha256 `68c76d9dfd86690a3e13b48b2e9adf5ead45de8aca2335e0c66c011c7c6f7b99` (my own `shasum -a 256`, §7 check 1) = the hash the review ask names.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs` — read IN FULL (198 lines), sha256 `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` (my own run, §7 check 2) = the expected hash. Note: the ask's path spells the full commit `3ee4607dc51bd635…` but the on-disk corpus layout pins the 12-char prefix `3ee4607dc51b`; the file is the pinned blob (hash match proves it) — recorded as a path-detail, not a defect.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory, all read in full; every testable claim re-derived against primary evidence (§5, §7).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fourth substitution; fallback law CLAUDE.md "Fourth review-provider substitution — 2026-09-28", packet §2). Campaign record date 2026-09-27 per the review ask; session date 2026-09-28. Reviewer is not the author lane (`w3-cu-0124-cardalog`); the translator's self-report was not in the repo and was neither requested nor reconstructed (bias control, plan §9).

## 1. Provenance (rubric class 5) — PASS

Header block (artifact :1-12) carries every A1 field, each verified independently:

| Field | Header value | My verification |
|---|---|---|
| unit-id | CU-124-plinth-faucet-validator | matches ask + directory |
| corpus-row | CC-0124 | `catalogue/tables/contract_catalogue.jsonl:124` (row read: "Plinth faucet validator", Faucet / controlled distribution) |
| source-repo | lley154/cardano-plinth-examples | corpus `repositories/lley154/cardano-plinth-examples/` exists |
| source-commit | 3ee4607dc51bd63524238d81b42c38cb1d513dbe | on-disk pin dir `3ee4607dc51b`; source hash matches (below) |
| source-path | src/FaucetValidator.hs | file exists at the pin |
| source-sha256 | 1155e33a…d70eb229 | **verified** — my `shasum -a 256` output equals it |
| license | Apache-2.0 | **verified** — corpus license snapshot `licenses/lley154/cardano-plinth-examples/3ee4607dc51b/LICENSE.md` begins "Apache License / Version 2.0, January 2004". Permissive; no GPL/AGPL hygiene issue (A8) |
| purpose | spending | matches the pinned source (a V3 spending validator; see §2) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | matches the ask's campaign base pin |
| date | 2026-09-27 | translation date; consistent with W3 |
| lane | w3-cu-0124-cardalog | matches the accepted concrete convention (`w1-cu-164-cardalog` CU-164:11, `w1-cu-0207-cardalog` CU-207:11, `w3-cu-0113-cardalog` CU-113:11); CLG-19.2 satisfied |
| reviewer | `queued (a senior review is pending; you never self-accept)` | round 1 — `queued` is the correct content per the ask's reviewer-field law; CU-164 r1 used the same shape. Never self-filled (CLG-19.1) |

Comments are `%`-only throughout (CLG-01); no `/* */`, `#`, or foreign marker anywhere in
code position (my grep, §7 check 6 — the only `;`/`->` hits are inside `%` prose comments).

## 2. Fidelity (rubric class 1) — PASS

The source's acceptance condition is the five-conjunct conjunction
`faucetTypedValidator` (FaucetValidator.hs:171-175). Every leg is either expressed in
the artifact or recorded in LIMITATIONS.md (cardalog section) and the artifact header —
none silently simplified:

| Source leg (lines) | Disposition | Record |
|---|---|---|
| (1) `inputHasAccessToken` — `accessTokenSymbol fp elem symbols (valueSpent info)` (:122-126) | inexpressible (no tx-input relation, no value algebra on the locked surface — style guide CLG-15; only `tx_signer/2`/`tx_validity_start/2` attested, CLG-06/07) | LIMITATIONS cardalog item 1 (:76); header :49-53 |
| (2) `outputHasAccessToken` — `valueOf valuePaidTo… >= 1` (:128-132) | inexpressible (redeemer payload unbindable — no redeemer-pattern head, CLG-15 table row; payee token-quantity read unattested; pre-lock `tx_output/2` is lovelace-shaped — I verified `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:22`: `sum(tx_output(Ben, Amount), Amount, Paid), Paid >= Minimum`) | LIMITATIONS item 2 (:77); header :54-60 |
| (3) `outputHasFaucetToken` — `valueOf … >= withdrawalAmount datum` (:134-135) | inexpressible (same payee/token-quantity gap) | LIMITATIONS item 3 (:78); header :54-60 |
| (4) exactly-one continuing output (:143-146) + `faucetContractGetsRemainingTokens` input−withdrawal==output (:148-157) | inexpressible (no continuing-outputs enumeration; arithmetic beyond ground comparisons) | LIMITATIONS items 4-5 (:79-80); header :60-65 |
| (5) `checkDatum` — inline datum decodes and equals input datum (:159-169) | inexpressible (no output inline-datum read relation attested anywhere in fixture/authority/style guide) | LIMITATIONS item 6 (:81); header :65-67 |
| `ownInput` findOwnInput + traceError "faucet input missing" (:137-140) | not separately spelled; unreachable for spending contexts (head's `spending_script` schema carries the purpose reference) | LIMITATIONS item 7 (:82) |
| Spending-datum presence — `SpendingScript _ (Just (Datum d))` else traceError "No datum found" (:182-186) | **expressed**: `spending_script(_TxOutRef, just(faucet_datum(…)))` head — Nothing-datum or non-Spending purpose fails the head match (ordinary clause failure, CLG-03/LD-D1) | header :38-42 |
| Datum shape — `FaucetDatum withdrawalAmount faucetTokenName` (:92-95) | **expressed**: `faucet_datum(_WithdrawalAmount, _FaucetTokenName)` in source field order | header :42-46 |
| Redeemer shape — `FaucetRedeemer senderPkh accessTokenName` (:105-108) | payload unbindable (CLG-15); position schema-checked as `_Redeemer` (CLG-05) | header :53-56, :94-95 |
| `FaucetParams` accessTokenSymbol/faucetTokenSymbol, deployment-applied via `unsafeApplyCode` (:82-85, :194-197) | no call site (every consumer is a gapped leg); datum relocation refused as policy-changing (operator, not spender, fixes the currencies); **no literal fabricated** (CLG-10) | header :85-92; LIMITATIONS :83 |
| traceIfFalse/traceError strings (:139, :146, :171-175, :186) | dropped as off-chain diagnostics; rejection preserved via head mismatch/carrier failure | LIMITATIONS :84; header :96-99 — I verified all six quoted strings against the source verbatim |
| No signer / no validity range | **expressed by omission**: my `grep -i "signed|signator|interval|validity|range|time"` over the source returns nothing — the artifact adds no `tx_signer`/`tx_validity_start` goal, correctly | header :35-36 |

Every header line-range citation I spot-checked is accurate (:82-85, :92-95, :105-108,
:117-175, :178-190, :194-197). **Purpose never swapped:** the pinned source file is a
V3 spending validator only; the artifact's purpose is spending (§5 scope note on the
row's wider "Minting + spending" label).

Net acceptance relation (CLG-17, header :81-83 and LIMITATIONS :88): the single clause
requires `faucet_distribution_honoured(TxInfo)`, which is declared with no defining
clauses — no solutions for any context, so every transaction rejects. I re-derived this
from the artifact text itself: it is strictly stronger than the source (accepts nothing,
including nothing the source rejects). The claim is true, not overstated.

## 3. Surface legality (rubric class 2) — PASS, and A6 confirmed

Every form in the code region (artifact :106-136) is sanctioned:

- `:- module(cu124_plinth_faucet_validator, [faucet_withdraw/1]).` — locked skeleton, fixture `test/family/locked_fc01/family_vesting_claim.clog:1` (CLG-02).
- `:- use_module(cardano_plutus_v3).` / `:- use_module(faucet_datum_v1).` — fixture:2-3 pattern; the `<datum>_v1` naming is the fixture's own (`vesting_datum_v1`) and CU-164's accepted convention; CLG-15's product-schema row applies (pending-route, disclosed in header :44-46).
- `:- plutus(v3).` — fixture:5. (The W3 v3-pragma+FC04-mint-forms grammar hazard does not apply: this is a spending artifact with no mint forms.)
- `:- export_validator(faucet_withdraw/1).` — fixture:6 (CLG-03).
- **No `traversal_bound`** — correct omission: no clause enumerates anything (the source has no signer leg), and unused bounds are located errors (LD-D2, CLG-13). Justified in header :67-69. CU-164 declares one only because it calls `tx_signer/2`.
- `:- predicate/argument/determinism` triple (:117-119) — LD-D3 authority-sanctioned supplemental forms (CLG-12), used in the identical shape by the accepted CU-164 cardalog precedent (:113-115, W1-r2 ACCEPT).
- Clause head `faucet_withdraw(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(faucet_datum(…))))) :- faucet_distribution_honoured(TxInfo).` — exactly the fixture's head shape (fixture:10-17); named underscore ignores per CLG-05, each used once, never rebound.

No invented syntax, no cross-language leakage, no accessors, no cut/disjunction/if-then-else,
no aggregates, no pseudo-imports, no embedded UPLC (A7 — my foreign-syntax grep, §7 check 6).

**A6 determination:** (a) every locked-surface form used is authority-sanctioned (list
above); (b) the parse failure is reproduced and logged — VERIFICATION.md cardalog section
records exit 1 / `parse-rejected-route-prelock` / first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …CU-124-plinth-faucet-validator.clog:106:42-106:42: invalid character '['`,
and my own run of the ask's exact command returned byte-identical output (§7 check 4).
Column 106:42 is the `[` of the `module/2` export list — the failure comes from the locked
module form itself (the byte-locked fixture fails the same route at 1:33, my §7 check 5),
not from any unsanctioned construct. → **a6_confirmed = true**.

## 4. Idiomaticity (rubric class 3) — PASS, zero findings

The artifact is a structural rhyme of the accepted CU-164 cardalog precedent (W1-r2
ACCEPT, a6 true) — same directive skeleton, same clauseless-carrier idiom with the
LD-D3 triple, same head layout and continuation alignment, same comment placement and
density, same carrier naming style (`faucet_distribution_honoured` ≅ CU-164's
`release_schedule_honoured`), policy-descriptive entry name `faucet_withdraw/1` (CLG-14).
Deviations from precedent are all recorded with justification, per the W3 precedent law:

- **Posture:** CU-207 cardalog (the faucet-domain sibling, W1-r2 ACCEPT) used the
  zero-clause posture; CU-124 uses CU-164's clause+clauseless-carrier. The choice is
  explicitly recorded and justified in LIMITATIONS (:88): CU-124's purpose and
  datum-presence gate ARE expressible, so the clause preserves more source structure
  while the clauseless carrier keeps the net relation reject-all. Both branches are
  accepted precedent; the recording requirement is met — not a finding.
- **Parameter disposition:** neither CLG-19.3 rung (datum relocation / CU-019-style
  deployment fact) is taken, because no expressible leg consumes the parameters — a
  deployment fact would be dead code with zero consumers. Disclosed in header :85-92 and
  LIMITATIONS :83; the same disposition is taken consistently by this unit's pascard
  (LIMITATIONS :33), karda (:66), and adabasic (:50), and matches the same-wave CU-113
  cardalog wording (:99-103). CLG-19.3's purpose (no silent parameter loss, no
  fabricated literal) is satisfied; no accepted precedent contradicts it — not a finding.

## 5. Honesty (rubric class 4) — PASS

Every testable companion claim was audited; none overstated, none fabricated:

- "source-sha256 1155e33a…" (SOURCE.md:9) — re-verified by my own hash run. ✔
- "Purpose (header): spending" (SOURCE.md:44) — true of the pinned source. ✔
- LIMITATIONS cardalog section: all eleven entries re-derived against the source and the
  style guide's attested-relation inventory (§2 table) — accurate, including the
  CLG-15 gap citations and the FC05 `tx_output/2` lovelace-shape claim (verified at
  FC05 dispatch.clog:22). ✔
- Net-relation sentence present in the cardalog section (:88, also header :81-83) and
  true on my own derivation. ✔ (CLG-17 requirement met.)
- "Static self-checks run: header token order, foreign-syntax scan (none), paren
  balance 18/18" (LIMITATIONS :88) — I reproduced all three: foreign-syntax scan clean
  in code position; paren balance 18/18 on the evident counting basis (raw lines
  106-136 including the `%` comment block: 18 open / 18 close; code-only 14/14;
  whole file 80/80 — balanced on every basis). The self-check data is genuine. ✔
- VERIFICATION.md cardalog entry — reproduced byte-for-byte by my own run (§7 check 4). ✔
- **Scope observation (non-blocking, for the controller's per-unit reconciliation):**
  the catalogue row CC-0124 labels script purpose "Minting + spending"
  (`contract_catalogue.jsonl:124`), while the unit's pinned source of record
  (`src/FaucetValidator.hs`) contains only the spending validator; the minting half of
  the row lives in separate repo files (`src/OneShotMintingPolicy.hs`,
  `src/SecretNumberMintingPolicy.hs` — my `ls` of the pinned repo's src/). The unit id
  ("faucet-validator") and the ask's source-of-record pin scope this cell to the
  validator; the artifact makes no claim to cover the row's minting half, so this is a
  unit-selection matter, not an artifact fidelity or honesty break. Recorded here so
  the controller sees it; no artifact correction required.
- Same-wave citations (CU-113, CU-107, CU-205's disclosed semantics) are used in the
  header as evidence pointers; where load-bearing I verified the underlying surface
  claim directly against the style guide or canonical sources rather than crediting the
  citation (bias control). No companion claim depends on an unreviewed sibling's verdict.

## 6. Parse evidence (rubric class 6) — PASS

VERIFICATION.md records the mechanical gate for all five languages; the cardalog entry
(command via the `check` route, exit 1, `parse-rejected-route-prelock`, first diagnostic
at 106:42) matches the ask's stated mechanical state and diagnostic, and matches my own
reproduction exactly. The `check` (not `parse`) route is the correct cardalog route per
the style guide read-first item 1. Logged failure + locked forms + my confirmation ⇒
A6 accepted-pending-route eligibility.

## 7. Checks run (all executed this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.clog` → `68c76d9dfd86690a3e13b48b2e9adf5ead45de8aca2335e0c66c011c7c6f7b99` (= ask's hash).
2. `shasum -a 256 …/repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs` → `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` (= expected; note the on-disk pin dir is the 12-char prefix).
3. Full read of the source (198 lines) and of the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.clog` → exit 1, `cardalog check: CLOG-LC2-E-PARSE: …clog:106:42-106:42: invalid character '['` (ask's exact command; binary present and current, no build needed).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` (route baseline: the route rejects the locked fixture itself).
6. Foreign-syntax grep over the artifact (`/\*|^#|->|;|![,)]|\.\.`) → hits only inside `%` comments; brackets 1/1 (the module export list).
7. Paren counts: whole file 80/80; code-only (non-`%` lines ≥106) 14/14; raw lines 106-136 18/18 — the claimed self-check reproduces.
8. `grep -i "signed|signator|interval|validity|range|time"` over the source → no matches (no-signer/no-time claim verified).
9. Catalogue row read: `catalogue/tables/contract_catalogue.jsonl:124` (CC-0124, purpose "Minting + spending", Apache-2.0 license snapshot verified at `licenses/lley154/cardano-plinth-examples/3ee4607dc51b/LICENSE.md`).
10. Precedent verdicts read (read-only): `reviews/w1-r2/CU-164-…-cardalog/REVIEW.md` (ACCEPT, a6 true), `reviews/w1-r1` + `w1-r2/CU-207-…-cardalog/REVIEW.md` (REVISE → ACCEPT); CU-113 cardalog header read for the parameter-disposition convention.
11. `examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:22` read — `tx_output(Ben, Amount)` lovelace shape confirmed.
12. Trace-string citations verified against source :139, :146, :171-175, :186; header line-range citations spot-verified.

## 8. What I did NOT check

- I did not run `dune build` / `make` (forbidden by the ask); not needed — the installed `cardalog` binary existed and ran.
- I did not re-verify the controller's campaign-level "120/120 provenance_ok" claim (SOURCE.md:15) — out of this cell's scope; the per-artifact provenance was independently verified here.
- I did not execute any corpus code (forbidden); no corpus code was run.
- I did not review this unit's other four language artifacts (separate cells, separate reviews).
- I did not credit, request, or reconstruct the translator's self-report (bias control, plan §9); SOURCE.md/LIMITATIONS.md controller-assembled claims were audited only against primary evidence, as reported above.
- I did not independently re-derive the CU-107/CU-205/CU-154/CU-050/CU-026 header citations' dossiers one-by-one; where a claim was load-bearing I verified the underlying surface fact directly (style guide CLG-15 inventory, FC05 source).
- Kimi-authored prior dossiers were not re-opened; reviewer provenance for this dossier is GLM-5.3 as recorded in the header above.
