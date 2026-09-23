# VERDICT: ACCEPT — CU-117-vesting-permissioned-oracle × pascard (W1 review round 1)

- **unit_id:** `CU-117-vesting-permissioned-oracle`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.pascard`
- **artifact sha256 (recomputed by me):** `f178139e24ffd0d2ad3f23637c730aad9861016e047bb09f4f39a49f11d46bf5` — matches the ask, the artifact's own header (:63 records the *source* hash; the artifact hash matches `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, read-only)
- **verdict:** `ACCEPT` — recordable coverage state **`accepted`** (plain, **not** `accepted-pending-route`): the route parses the artifact clean (exit 0, reproduced by me), so A6's pending-route credit is not needed
- **a6_confirmed:** `true` — both A6 limbs hold, the second vacuously: (a) every form the artifact uses is authority-sanctioned (§3, each form cited to register precedent + PAS rule); (b) there is no parse failure to reproduce or log — the gate exits 0 under both the controller's recorded run (VERIFICATION.md:37-42) and my independent run (§2.3). Convention note: this follows the w1-r1 sibling rulings (CU-111, CU-089: `a6_confirmed=true` for clean-parse sanctioned artifacts) and pilot-r1 CU-084 ("satisfied trivially … the second vacuously"); pilot-r2 reviewers (CU-005-r2, CU-112-r2) used `false` with "A6 not engaged" for the same situation. Flagged as O-6 for controller normalization; the disposition (plain `accepted`) is identical under either convention.
- **blocking findings:** 0 in all six classes
- **non-blocking observations routed to the controller:** 6 (O-1…O-6, §8) — none demands a change to this artifact as a condition of acceptance; O-1/O-2 are wave-wide integration-gate reconciliations, O-3/O-4 are precision errata suggestions, O-5 is a unit-level posture reconciliation item, O-6 is a convention/normalization note
- **revise rounds consumed:** 0 of 2

---

## 0. Reviewer identity and bias control

- Model: `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context, reasoning `xhigh`. Date: 2026-09-22 (ask-pinned review identity date; environment clock at run: 2026-09-23). W1 review round 1 (campaign plan T-14/T-21).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present: `git log -1 --format='%h %ad %s' 2c2700dcc…` → `2c2700dcc 2026-09-18 20:58:26 +0900 review(stage0): accept finite R4 exit correction`.
- Repo state during review: branch `integration/corpus-idiomatic-translation-20260917`, HEAD `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` (`git branch --show-current`, `git rev-parse HEAD`). No branch switch, no `git add`/`commit`, no `dune build`/`make` run.
- I am an independent senior reviewer, not the author lane (plan I-6, L-5). The translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims: every testable claim in them was audited against the artifact, the pinned source, the style authorities, the substrate code, and the ledgers — none was credited as proof (plan §9 bias control).
- Write discipline: my only writes are this REVIEW.md and the sibling SHA256SUMS inside `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-117-vesting-permissioned-oracle-pascard/`. Campaign ledgers (`coverage.jsonl`, `review-log.jsonl`, `catalogue-map.jsonl`, `STATUS.md`) were **read only** to verify recorded claims (parse gate row, precedent verdicts, license ruling, lane spellings) and were not written. No file under `examples/corpus-idiomatic/` was modified. No corpus code was executed — corpus files were read and hashed only.

## 1. Materials read in full

| Material | Path |
|---|---|
| Artifact (97 lines) | `examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.pascard` |
| Companions | same dir: `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` |
| Corpus source (96 lines) | `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-apexpool/opshin-smart-contract-examples/686fa1a8fa2b/vesting_oracle_fee/vesting/contract.py` |
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` |
| Style authority (PAS-01…PAS-21, v1.1) | `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md` |
| Locked exemplar | `test/family/locked_fc01/family_vesting_claim.pascard` (sha256 `3a8ae2ce6082…` recomputed — matches the pin recorded in sections/pascard.md:10) |
| Route-register exemplars | `examples/family/contracts/FC00-always-accept/pascard/port.pascard`, `FC01-vesting/pascard/claim.pascard`, `FC05-vault-claim-cancel/pascard/vault.pascard`, `FC06-htlc-hashlock/pascard/port.pascard`, `FC07-gift-simple/pascard/port.pascard` |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (grepped for the pascard require forms; :319-320, :681 show `SignedBy`/`StartsAtOrAfter` locked-register spellings; nothing contradicts the route-register forms used here) |
| Gate law | `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` (parse routes; A5/A6 surface-baseline caveat) |
| Precedent artifacts | CU-112, CU-204, CU-041, CU-005, CU-084 `.pascard` under `examples/corpus-idiomatic/cardano-2026-08-29/` |
| Precedent dossiers | pilot-r1 {CU-005, CU-041, CU-084, CU-112} pascard, pilot-r2 {CU-005, CU-112} pascard, pilot-t17, w1-r1 {CU-021, CU-089, CU-111} pascard REVIEW.md files |
| Ledgers (read-only) | `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (CU-117 rows), `review-log.jsonl` (CU-112, CU-084, pilot-t17 rows), `catalogue-map.jsonl:117` (CC-0117 row), `STATUS.md` items 2/3; `lode/language-family/corpus-translation-2026-09-17/waves/W1-selection.md` (row 16) |
| Substrate (read-only) | `src/pascard/parser.mly`, `src/pascard/pascard_main.ml`, `src/pascard/product_compile.ml`, `src/pascard/canonical_v2.ml`, `src/backend/residual_sc_fragment.ml`, `src/backend/enrolled_sc_fragment.ml`, `test/pascard/test_recovery_vault.ml` |
| Pinned library | `…/repositories/OpShin/opshin/870817746fec/opshin/ledger/interval.py` (read); opshin `0.14.0` `interval.py` (fetched from raw.githubusercontent.com — network corroboration, §4.2) |

## 2. Class 6 — Parse evidence (blocking): **PASS**

### 2.1 VERIFICATION.md record (audited, not credited)

`VERIFICATION.md:37-42` records for pascard: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), **exit 0**, mechanical state **parsed-clean**, diagnostic `name: VestingPermissionedOracle | params: [Context] | body: [case]`.

### 2.2 The other four languages' entries (context only; not my cell)

VERIFICATION.md records exit 1 / `parse-rejected-route-prelock` for abas/cabol/clog/karda — consistent with the A5/A6 law (HARNESS.md: "nonzero exit on locked-surface forms is recorded evidence") and with coverage.jsonl's rows for those artifacts (read-only). Not scored here.

### 2.3 My reproduction (the ask-named command, run this session)

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.pascard
name: VestingPermissionedOracle
params: [Context]
body: [case]
EXIT=0
```

Byte-identical to the VERIFICATION.md pascard entry (exit, all three diagnostic lines, including the first diagnostic line `name: VestingPermissionedOracle` named in the ask). The coverage.jsonl row for this artifact agrees: `"parse_exit": 0, "parse_state": "parsed-clean", "diagnostic": "name: VestingPermissionedOracle", "gate_verdict": "OK"`.

### 2.4 Executable freshness (no build run — prohibited; none needed)

`_build/install/default/bin/pascard` → symlink to `_build/default/src/pascard/pascard_main.exe`, exe mtime **Sep 14 08:44**; `git log -3 --format='%h %ad %s' --date=iso -- src/pascard` → newest src/pascard commit reachable from HEAD is `2a52e488c` (**2026-09-13 23:49**). The binary postdates the newest source change, at and after the baseline pin (base commit 2c2700dcc is dated 2026-09-18; no later src/pascard commit exists on this branch). The parse command reported no missing/stale executable; no finding arises. Same check, same result as the CU-111 w1-r1 sibling dossier records.

**Class 6 verdict: PASS.** The record is complete, and I reproduced it exactly.

## 3. Class 2 — Surface legality (blocking): **PASS** (A3 judged by sanction, not by route behavior)

The artifact is pure **route register** (no locked-register mixing: no `uses`, no `plutus v3` era clause, no typed `params`, no `var`/`as` downcasts, no parenthesized `require(…)` — so no PAS-17 shell hybridization, the round-1 systematic failure mode). Every form, with its sanction:

| Artifact line(s) | Form | Sanction (verified against the cited file this session) |
|---|---|---|
| :1-69 | `(** … *)` provenance header, A1 fields :58-69 | PAS-02 (form set by FC05:1-3/FC06:1-4, both read); campaign A1 field list |
| :71-73, :83, :96 | shell 2: `program N;` / `params Context` / `purpose spending` / type decls / `begin … end.` | PAS-17(2) exactly ("params before purpose, no era clause"); DO precedents CU-112 `.pascard:45-52`, CU-204 `.pascard:63-71`, CU-041 `.pascard:42-50` (all three read this session); `purpose spending` attested FC07:3; clauseless `params Context` attested FC00:2, FC01:2 |
| :74-81 | `type VestingParams record … end;` with `PaymentKeyHash`/`Integer` fields only | PAS-04 (FC01:3-6 exact shape); PAS-15(10) respected (no `PosixTime`) |
| :82 | `type VestingAction = (Claim, Refund);` | PAS-04 (FC06:14 `type HashlockAction = (Claim, Refund);` — identical spelling; FC05:13) |
| :84-95 | `case Context.Redeemer of` with bare labels, `begin…end` arms, `end;`/`end`/`end` punctuation, no `else`/default | PAS-06 (FC05:15-26 exact punctuation; verified char-for-char against the artifact) |
| :86, :92 | `require Context.Tx.SignedBy(Datum.source/beneficiary);` | PAS-07/PAS-08 (FC01:8, FC05:17/23) |
| :87 | `require Context.Validity.StartsAtOrAfter(Datum.deadline);` | PAS-10 (FC01:9, FC05:18); PAS-16 pinned mapping for opshin `contains(make_from(d))` (§4.2) |
| :88 | `require Context.Tx.ValuePaidToAtLeast(Datum.fee_address, Datum.fee);` | PAS-12 — FC05:19 `require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);` is the same datum,datum operand style (file read; the lane's parser cite `src/pascard/parser.mly:2759` is real: `validate_canonical_component … ~path:"Context.Tx.ValuePaidToAtLeast"`) |
| :89, :93 | final bare `accept`, no semicolon | PAS-07 (FC01:10, FC05:20/24) |
| field name `fee_address` (:77) | lowercase record field retaining the source's snake_case spelling | PAS-14 DO "lowercase record fields"; accepted precedent CU-005 `.pascard` record field `highest_bidder` (CU-005 pascard ACCEPTED at pilot r2 — review-log.jsonl). PAS-14's snake_case DON'T targets program/file identifiers (`family_vesting_claim`), not source-faithful field names; the shell-2+case composition itself was ruled sanctioned by the w1-r1 CU-021 review O-4(b) ("PAS-17(2) expressly allows … no rule forbids the combination") |

A7 (no fabrication / pseudo-imports / embedded UPLC): PASS — no `uses` clause at all (so no unsanctioned module names), no host-language code, no UPLC. Cross-language leakage: none (no COBOL/Aiken/Haskell/PlutusTx forms anywhere). Invented syntax: none — every token sequence in :71-96 appears in the FC00-FC07 register or the accepted W1/pilot precedent set.

Route-behavior note (per the ask): the route ACCEPTS this artifact (exit 0). That is evidence the forms are route-register forms; my A3 ruling above rests on sanction citations, not on the exit code. Conversely nothing here needed the A6 rejected-but-sanctioned machinery.

**Class 2 verdict: PASS. Zero findings.**

## 4. Class 1 — Fidelity (blocking): **PASS**

Source read in full (96 lines, sha256 verified `d9c5f491…` = the ask's and SOURCE.md's pin). Trace of every policy-bearing element:

### 4.1 Datum and redeemer ABI

| Source (contract.py) | Artifact | Record |
|---|---|---|
| `VestingParams` fields `source, beneficiary, fee_address, fee, deadline, limit` (:17-22, in this order) | :75-80 same six fields, same order | — |
| `source: PubKeyHash`, `beneficiary: PubKeyHash` (:17-18) | `PaymentKeyHash` | PAS-04 (only evidenced hash field type) |
| `fee_address: bytes` (:19) | `PaymentKeyHash` | narrowing **recorded** (header :47-50; LIMITATIONS :61) |
| `fee: int`, `limit: int` (:20, :22) | `Integer` | — ; `limit` kept declared-but-unread to preserve datum shape, **recorded** (header :36-37; LIMITATIONS :63; CU-041 precedent verified: its header :20-21 keeps `owner` unread the same way) |
| `deadline: POSIXTime` (:21) | `Integer` | **recorded** (header :50-52; LIMITATIONS :64; PAS-15(10)) |
| `ClaimRedeemer CONSTR_ID = 0` (:39-42), `RefundRedeemer CONSTR_ID = 1` (:45-48) | `type VestingAction = (Claim, Refund);` — Claim binds wire 0, Refund wire 1 | PAS-18 satisfied: source constructor order preserved, no drop, no reorder; header :9-12 states it |
| `PublishParams` (:25-36) | not declared | **recorded** (header :34-35; LIMITATIONS :59) — its only consumer is the dropped oracle leg |

### 4.2 Claim arm (source trace order preserved: signature → deadline → fee → [oracle])

1. **Signature** — source :61-63 `assert datum.beneficiary in context.tx_info.signatories` → artifact :86 `require Context.Tx.SignedBy(Datum.beneficiary);`. Faithful.
2. **Deadline fence** — source :64-66 `assert contains(make_from(datum.deadline), context.tx_info.valid_range)` → artifact :87 `require Context.Validity.StartsAtOrAfter(Datum.deadline);`. I verified the helper semantics **independently of the lane's claim**, twice: (a) the vendored pinned library `…/OpShin/opshin/870817746fec/opshin/ledger/interval.py`: `make_from` (:99-104) builds `LowerBound(Finite(d), closed)` + `UpperBound(PosInf, closed)`; `contains` (:79-83) = `(lower ∈ {0,1}) ∧ (upper ∈ {0,-1})`; with a closed PosInf constructed upper bound, `compare_upper_bound` (:55-63) yields −1 for every finite and open-+∞ transaction upper bound and 0 for a closed one — i.e. the upper leg **always passes** and containment reduces unconditionally to `tx_lower ≥ d`; (b) the source repo's own pin `vesting_oracle_fee/requirements.txt` → `opshin==0.14.0`: fetched `interval.py` at tag 0.14.0 (raw.githubusercontent.com, network) — identical `make_from`/`contains`/bound-comparison definitions. So `StartsAtOrAfter` (inclusive, `F ≥ d`) is strictness-exact, matching the PAS-16 pin ("opshin `contains(make_from(d), r)` is INCLUSIVE … Spell … StartsAtOrAfter"), which the artifact cites (header :16-20). This also matches the corrected reading in pilot-r2 CU-112 erratum E1 (the artifact wisely does not repeat CU-112's erroneous open-upper-bound corner clause). Faithful.
3. **Fee leg** — source :70-78: scan `tx_info.outputs`; `ff` when some output's `address.payment_credential.credential_hash == datum.fee_address` (:73); `fp` when that output's pure-lovelace entry `value.get(b"",{b"":0}).get(b"",0) >= datum.fee` (:75); asserts at :77-78 → artifact :88 `require Context.Tx.ValuePaidToAtLeast(Datum.fee_address, Datum.fee);`. This is the PAS-12-mandated mapping (PAS-12 DON'T forbids manual output scans; PAS-15(6) records loops/iteration as a capability gap). The flattening is **recorded** (LIMITATIONS :62: two asserts merged into one guard; "per-output lovelace-portion semantics approximated by the surface's at-least payment form"). I verified the sanctioned form's actual substrate semantics so the record could be audited for accuracy: `src/backend/residual_sc_fragment.ml` — the walk matches an output's payment credential **iff it is the PubKey variant** (:5714 comment; script credentials are skipped, not failed, :5757-5764 "Script credential: no comparable hash — skip the output, do not fail"), sums only the Ada (empty-symbol/empty-name) entries of each matching output's Value (:5578, :5596-5601 "a real multi-asset Value contributes exactly its lovelace entry"), aggregates across matching outputs (test/pascard/test_recovery_vault.ml:309-312 — "eight in-bounds rows sum", accepts 8 and 9 distinct outputs summing over the minimum), dedups byte-identical outputs (Set semantics), and is a bounded walk (`max_outputs = 8`, `src/backend/enrolled_sc_fragment.ml:13`; the threshold can be met before the bound is exhausted, per the cited test). Net effect vs source: **weaker** on split-fee txs (aggregate ≥ fee accepted where the source needs one output ≥ fee) and **stronger** on script-credential fee payouts (skipped where the source's untyped `credential_hash` comparison would match) — both slivers are disclosed (LIMITATIONS :61-62; header :47-50; lane uncertainty :67 anticipated exactly the key-hash-vs-credential question). The bound edge is a shared property of the FC05-sanctioned canonical form itself (identical in FC05/CU-005, both accepted) — see O-3/O-5. Faithful-with-record; no silent simplification.
4. **Oracle leg** — source :82-91 (`dc`): scan `reference_inputs` for a resolved output with `NoScriptHash` reference script (:84-85) carrying `SomeOutputDatum` (:86-87) whose `PublishParams.info > datum.limit` (:88-89), asserted at :91. **Dropped** — inexpressible: no reference-input access on either register, no loops (PAS-15(6)), no Option/SomeOutputDatum (PAS-15(8)); the header's description of the leg (:30-33) is accurate against the source lines. The drop is recorded in the header (:29-37, "Capability gap (recorded, not silenced)") and LIMITATIONS :59, and the net acceptance relation is stated in both places (header :39-45; LIMITATIONS :60) as required by PAS-19. W1-selection.md row 16 itself frames this unit's W1 value as "the vesting-claim-with-fee core … the oracle publish path is recorded as W5-adjacent and is not what earns the pick" — the gap is consistent with the wave's own scoping. **Posture ruling (PAS-19 "review sets the posture"):** I rule the documented fail-open expressible-subset (rung (a)) correct for this surface. Rung (b) fail-closed has no sanctioned pascard spelling: no reject statement exists (PAS-15(4)), a non-exhaustive case is forbidden (PAS-06 DON'T), constructors must be kept (PAS-18), and no always-false require form is in either register (a 56-zero-const SignedBy guard would be an unsanctioned repurposing of PAS-21(3)'s placeholder route). Accepted precedents for narrower-or-equal fail-open posture: CU-084 pascard (bare `accept` against a source mint check, pilot-r1 ACCEPT, review-log `a6_confirmed:true`) and CU-005 pascard (policy-less `Bid`/`Withdraw` dead branches, pilot-r2 ACCEPT). The sibling posture split (adabasic/cabol/cardalog/karda fail the claim arm closed) is a surface-capability difference, honestly flagged by the cardalog lane for controller unit reconciliation — routed as O-5, not a defect of this artifact.
5. **Assert message strings** (source :63, :66, :77-78, :91, :93, :95) — dropped, **recorded** (header :52-54; LIMITATIONS :64; PAS-15(4)). No policy content.
6. **`opshin.ledger.interval` import** (source :1) — library plumbing, not translated, **recorded** (header :54-55; LIMITATIONS :64).

### 4.3 Refund arm and redeemer fallback

- **Refund** — source :92-93 `assert datum.source in context.tx_info.signatories` (no time constraint; docstring :8 "reclaim the UTxO anytime") → artifact :91-94 `require Context.Tx.SignedBy(Datum.source); accept`. Exactly the source relation — nothing added (no deadline invented), nothing dropped.
- **Unknown redeemer** — source :94-95 `else: assert False` → the artifact's exhaustive case over the 2-constructor enum. I verified the substrate default: `src/pascard/parser.mly:2995` — `let o = match other with Some s -> s | None -> Reject "case-no-match"` — a redeemer whose constructor matches no arm **rejects**. The header's claim (:43-45) is substrate-accurate.

### 4.4 Purpose (A9) and parameter invention

- Source is an opshin 3-argument spending validator (`validator(datum, redeemer, context)`, :51-55); artifact `purpose spending` (:73) + header `purpose: spending` (:65); SOURCE.md :44 agrees. Never swapped.
- No key hash invented, no parameter relocated: all three principals stay datum-configured exactly as the source has them (header :55-56; LIMITATIONS :65) — verified: the artifact declares no `const` at all.

**Class 1 verdict: PASS. Zero blocking findings.** Every policy-bearing literal, branch, operator and state transition is either traceable in the artifact or recorded in the header + LIMITATIONS with accurate source line cites (all 12 contract.py line-range citations in the header spot-checked against the source: :4-22, :25-36, :39-48, :51-95, :61-63, :64-66, :70-78, :73-78, :82-91, :92-93, :94-95 — all correct).

## 5. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads as the FC05 canonical shape (two-action enum + case dispatch + SignedBy/StartsAtOrAfter/ValuePaidToAtLeast claim arm + signature-only second arm) — the closest FC exemplar to this source, and the one PAS-06/PAS-12 point at. Naming follows PAS-14: PascalCase program derived from the unit slug (`VestingPermissionedOracle`, confirmed by the parse diagnostic), PascalCase types (`VestingParams`, `VestingAction`), PascalCase enum labels, lowercase record fields. Header prose follows the accepted W1 deep-banner structure (Expressed / Capability gap (recorded, not silenced) / Net acceptance relation), matching CU-204's accepted layout. No `reject`, no if/then, no compound conditions, no clock fiction, no interval arithmetic. Zero quality findings; no rewrite suggestions needed.

## 6. Class 4 — Honesty (blocking): **PASS**

Every testable claim audited; none credited from the self-report-derived docs:

| Claim | Audit result |
|---|---|
| Source sha256 `d9c5f491…` (header :63, SOURCE.md :9) | **Verified** — my `shasum -a 256` on the pinned local file matches exactly |
| Artifact sha256 (ask + coverage.jsonl) | **Verified** — `f178139e…` matches my computation |
| All contract.py line citations (header, LIMITATIONS) | **Verified** — source read in full; every range correct (§4) |
| "FC05:19 form" (header :24) | **Verified** — FC05 vault.pascard:19 is exactly `require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);` |
| PAS-16 pin + "CU-112 … precedent for this exact helper" (header :16-21) | Substance **verified**: CU-112 pascard `.pascard:54` spells `StartsAtOrAfter` for opshin `contains(make_from(deadline))` and was ACCEPTED (review-log.jsonl: pilot-r1 REVISE → pilot-r2 ACCEPT, `parse_clean_confirmed:true`). The token "r1-ACCEPT" is the style guide's own citation shorthand (sections/pascard.md PAS-16 says "CU-112 `.pascard:12`, r1 ACCEPT") and is historically imprecise — see O-4. Not a lane fabrication; the artifact quotes its authority verbatim |
| Shell-2 precedents "CU-112/CU-204/CU-041" (header :4-5) | **Verified** — all three artifacts read; all are shell 2 (CU-112 :45-52, CU-204 :63-71, CU-041 :42-50) |
| "CU-041 precedent" for the unread datum field (header :37) | **Verified** — CU-041 header :20-21 keeps `owner` declared-unread identically |
| PAS-18 wire-position claim (header :9-12) | **Verified** — source CONSTR_IDs 0/1 at contract.py:41/:47; enum order (Claim, Refund) preserves them |
| "matches no case branch and rejects" (header :43-45) | **Verified in substrate** — parser.mly:2995 default `Reject "case-no-match"` |
| PAS-15 gap citations (4)/(6)/(8)/(10) (header + LIMITATIONS) | **Verified** against sections/pascard.md items 4, 6, 8, 10 |
| VERIFICATION.md pascard gate row | **Reproduced exactly** (§2.3) — no fake verification data |
| LIMITATIONS :67 "Parse gate NOT run [by the lane]" | Consistent with the lane-prohibition; the controller-run gate row exists and reproduces |
| LIMITATIONS :67 ValuePaidToAtLeast lowering uncertainty ("checked only by reading … not by compiling") | Honest — and the lane's flagged risk ("if it matches key-hash addresses only, a script-credential fee payout would reject where the source accepts") is **exactly what the substrate does** (residual_sc_fragment.ml:5714, :5757-5764). The uncertainty was well-founded and disclosed, not concealed |
| Net acceptance relation (LIMITATIONS :60, header :39-45) | Direction correct and prominently recorded for the dropped oracle leg ("strictly weaker on Claim — accepts a beneficiary-signed, deadline-passed, fee-paid claim with no oracle reference input satisfying info > limit, which the source rejects"); Refund "exactly the source relation" — verified true. The label does not fold in the two disclosed fee-leg slivers (script-credential narrowing = stronger on that sliver; split-fee aggregation = weaker) — documentation precision, facts disclosed at :61-62 — see O-3. Under the CU-021-r1 O-3 precedent (same structure: disclosed component facts, imprecise summary label, tightening-only sliver) this is not an overstatement of fidelity and not class-4 grade |
| "No key hash is invented" (header :55-56) | **Verified** — no `const` declarations; all principals are datum fields |

No overstated fidelity claim, no missing limitation, no fabricated verification datum found. **Class 4 verdict: PASS** — no REJECT ground.

## 7. Class 5 — License/provenance (blocking): **PASS** (two controller-routed observations)

Header A1 block (:58-69) carries every required field: `unit-id: CU-117-vesting-permissioned-oracle` ✓; `corpus-row: CC-0117` ✓ (catalogue-map.jsonl:117 `contract_id: CC-0117`, `row_number: 117` agrees); `source-repo: cardano-apexpool/opshin-smart-contract-examples` ✓; `source-commit: 686fa1a8fa2bb895400044f5a03e1df07d7022ce` ✓ (matches the catalogue row and the local pin directory `686fa1a8fa2b`); `source-path: vesting_oracle_fee/vesting/contract.py` ✓; `source-sha256: d9c5f491…` ✓ recomputed; `license: unknown` ✓ (catalogue row `"license": "unknown"`); `purpose: spending` ✓; `base-commit: 2c2700dcc…` ✓ (verified in git); `date: 2026-09-22` (work-order pin — see O-2); `lane: w1-cc-0117-pascard` (see O-1); `reviewer: queued (a senior review is pending; you never self-accept)` ✓ — correct for a round-1 artifact per PAS-21(1) (never self-filled; the parenthetical is the W1 wave convention, identical in CU-204 :61; no reviewer-id is claimed). SOURCE.md carries the same row id/repo/pin/path/sha256/license/base-commit/date fields (:3-12).

A8 license hygiene: license **unknown**, not GPL/AGPL; the row's promotion rests on a recorded explicit user decision — catalogue-map.jsonl:117: "PROMOTED 2026-09-23: explicit user license decision (directive 'all' on the reported ruling list)"; W1-selection.md :71 "unknown (user-authorized 2026-09-23)"; commit `e7d9a30f7` "license rulings applied (24 rows promoted per user directive)". No unrecorded-license exposure.

## 8. Observations (non-blocking; no artifact change demanded by this verdict)

- **O-1 — lane-id scheme mismatch (integration-gate reconciliation, wave-wide).** Header :68 `lane: w1-cc-0117-pascard` vs coverage.jsonl `"lane": "w1-cu-117-pascard"` for this exact artifact vs PAS-21(2)'s prescribed `wave-<unit-slug>-pascard` — three schemes. Work-order-driven, not authoring error: the lane disclosed it (LIMITATIONS :67 "taken from the ask verbatim"); the w1-r1 CU-089 review grep-verified all 20 W1 pascard headers (including CU-117) carry `w1-cc-NNNN-pascard`; pilot-t17 S-9 ("Lane-id scheme mismatch confirmed … keep it at the integration gate") and STATUS.md item 2 ("reconcile once at the wave integration gate") rule this a controller reconciliation, not a per-artifact REVISE — precedent followed by the CU-021 (O-1) and CU-089 (F-1) sibling reviews. Exact correction if the controller's wave sweep proceeds: header :68 → `lane: w1-cu-117-pascard` (coverage.jsonl's spelling), applied uniformly across W1 pascard.
- **O-2 — date split between controller-owned records.** Header :67 `date: 2026-09-22` (work-order pin; wave-consistent — CU-112/CU-041/CU-084/CU-204 headers all `2026-09-22`) vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`. Disclosed by the lane (LIMITATIONS :67). Both sides are controller-supplied values; the artifact matches its wave. CU-089 F-2 precedent: reconcile in unit docs at integration; no artifact change demanded.
- **O-3 — net-relation label precision (optional addendum).** LIMITATIONS :60 "strictly weaker than source on Claim" is direction-correct for the fail-open oracle-leg drop and the split-fee aggregation sliver, but does not fold in the *disclosed* :61 PaymentKeyHash narrowing, which makes the artifact **stronger** on the script-credential-fee sliver (substrate-verified: such outputs are skipped — residual_sc_fragment.ml:5757-5764 — where the source's `credential_hash` comparison would match); strictly the composite relation is neither-weaker-nor-stronger on that sliver pair. The component facts are all disclosed adjacently (:61-62), so per the CU-021-r1 O-3 precedent this is documentation precision, not overstatement. Suggested optional addition to :60: "…strictly weaker on Claim for payment-key fee addresses (oracle leg dropped; fee aggregated across outputs); on the recorded script-credential narrowing (:61) the artifact rejects fee payouts the source would count, so the relation there is stronger — neither-weaker-nor-stronger overall on that class." Same sentence would serve the header (:39-45).
- **O-4 — PAS-16 citation token erratum (style-guide-owned).** sections/pascard.md PAS-16 cites "(CU-112 `.pascard:12`, r1 ACCEPT)"; review-log.jsonl shows CU-112 pascard was r1 **REVISE** (register mixing) → r2 **ACCEPT** (mapping untouched, "strictness-exact"). The artifact header :20-21 inherits the authority's token verbatim ("the CU-112 r1-ACCEPT precedent") — substance true (accepted precedent exists for this exact helper→spelling), token historically imprecise. Controller erratum candidate for PAS-16 ("r2 ACCEPT" or "accepted (pilot r2)"); no artifact change needed.
- **O-5 — sibling posture split (unit-level reconciliation, controller-owned).** pascard drops the oracle leg fail-open (this ruling: correct posture for this surface — PAS-19 "review sets the posture"; no sanctioned fail-closed spelling exists on pascard) while adabasic/cabol/cardalog/karda fail the claim arm closed (LIMITATIONS :9-14, :21-23, :34, :47-52). The unit consequently tells two acceptance stories across languages — flagged by the cardalog lane itself (:43 "the controller may reconcile the unit"). This is the surface-capability asymmetry PAS-19 exists to absorb, not an artifact defect; routed so the controller can record the per-surface posture ruling at unit integration.
- **O-6 — two convention notes for the controller.** (a) `a6_confirmed` semantics for clean-parse artifacts diverge across rounds (w1-r1 CU-111/CU-089 and pilot-r1 CU-084: `true`-vacuous; pilot-r2 CU-005/CU-112: `false` "not engaged") — this dossier follows the w1-r1 convention (`true`); disposition is plain `accepted` under either. (b) The FC05-form bounded paid-walk (`max_outputs = 8`, enrolled_sc_fragment.ml:13, overflow-reject) is a shared substrate property of every accepted `ValuePaidToAtLeast` artifact (FC05 itself, CU-005, CU-117) and is recorded in none of their LIMITATIONS — family-backlog documentation item, not an artifact finding.

## 9. Checks run (this session, exact commands)

1. `shasum -a 256` on the artifact and on the pinned corpus source — both match the recorded values (§0, §7).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-117-vesting-permissioned-oracle/CU-117-vesting-permissioned-oracle.pascard` → exit 0; output `name: VestingPermissionedOracle / params: [Context] / body: [case]` (§2.3).
3. Freshness: `ls -la _build/install/default/bin/pascard` + `ls -la _build/default/src/pascard/pascard_main.exe` + `git log -3 --format='%h %ad %s' --date=iso -- src/pascard` (§2.4).
4. `git log -1 --format=… 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git branch --show-current`; `git rev-parse HEAD`; `git log -1 --format=… 6697c680e`.
5. Full reads: artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; contract.py (96 lines); REVIEW-RUBRIC.md; sections/pascard.md; locked fixture; FC00/FC01-claim/FC05-vault/FC06/FC07 pascard files (`cat -n`).
6. Precedent reads: CU-112/CU-204/CU-041 pascard artifacts (`cat -n`); CU-005 pascard body :40-70; CU-084 pascard :35-60; pilot-r1 CU-005/CU-041/CU-084/CU-112 REVIEW.md heads; pilot-r2 CU-112 REVIEW.md head + E1/E2 sections; pilot-t17 REVIEW.md :420-430 (S-9); w1-r1 CU-021 :205-258, CU-089 :240-268, CU-111 :240-262 + its SHA256SUMS.
7. Ledger reads (read-only): `grep CU-117 coverage.jsonl` (all five rows), `grep CU-112/CU-084 review-log.jsonl`, `grep CC-0117 catalogue-map.jsonl` (:117), STATUS.md items 2-4, W1-selection.md rows for CU-117.
8. Substrate reads: parser.mly :2390-2432, :2437-2575, :2576-2746, :2735-2790, :2980-3073 (incl. :2759 ValuePaidToAtLeast validation and :2995 `Reject "case-no-match"`); pascard_main.ml cmd_parse (:115-128, :649); product_compile.ml parse_source (:760-781); canonical_v2.ml requirement forms (:60-110); residual_sc_fragment.ml :5380-5540, :5560-5660, :5714, :5757-5770, :5094; enrolled_sc_fragment.ml :5-13, :43-53; test_recovery_vault.ml :285-330, :456-476, :565-600.
9. Library verification: vendored `interval.py` (870817746fec) read :1-110 + `grep -n` function lines; `vesting_oracle_fee/requirements.txt` (`opshin==0.14.0`); WebFetch of `https://raw.githubusercontent.com/OpShin/opshin/0.14.0/opshin/ledger/interval.py` (network corroboration: identical make_from/contains/bound comparisons).
10. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` → `3a8ae2ce6082…` = the style guide's pin.
11. Phase 8 authority: `grep -n -i "ValuePaidToAtLeast|StartsAtOrAfter|SignedBy|case Context.Redeemer" PHASE8-DESIGN-ACTIONS.html` → :319-320, :681 (locked-register spellings; no conflict with the route-register forms used).

## 10. What I did NOT check

- **No build, no compile, no eval**: `dune build`/`make` prohibited by the ask; I ran only the `parse` subcommand. The artifact was NOT compiled to UPLC, no sourcemap inspected, no transaction evaluated; the ValuePaidToAtLeast/case semantics above are from substrate source + the existing test suite's recorded expectations, not from executing this artifact.
- **No corpus code executed** (read-only law); interval.py was read, never run. The opshin 0.14.0 comparison rests on a network fetch of the upstream tag (the corpus vendors only 870817746fec for the library); if the fetched tag is untrustworthy, the vendored-commit analysis alone still establishes the mapping (and PAS-16 pins it independently).
- **The other four language artifacts of CU-117** are outside this ask; I read only their LIMITATIONS/VERIFICATION sections in the shared unit docs where they bear on this cell (posture split, gate rows).
- **Sibling W1 pascard cells** were sampled (CU-021/089/111/204/030) for convention and precedent only; I did not re-audit their verdicts.
- **Ledger completeness** (units.jsonl, campaign.lock.json): not inspected — not needed for any claim in this dossier.
- **The 10-sibling shell-combination census** claimed in LIMITATIONS :67 (CU-030/031/037/038/039/040/021/022/204/207): spot-checked CU-204 and CU-030 only (both consistent); the full census not re-run — the composition's sanction rests on PAS-17(2)+PAS-06 and the CU-021 O-4(b) ruling, not on the census.
- **StartsAtOrAfter substrate lowering internals** (how the route reads a missing/-∞ validity lower bound): not re-derived; I rely on the pilot-r2 CU-112 ruling ("strictness-exact" for this same helper→spelling pair on this same substrate) plus my interval.py analysis for the source side.

## 11. Verdict

**ACCEPT** — zero blocking findings in all six rubric classes; six non-blocking observations (O-1…O-6) routed to the controller, none requiring a change to this artifact as a condition of acceptance. Recordable coverage state: plain **`accepted`** (route parses clean, exit 0; not `accepted-pending-route`). `a6_confirmed = true` (limb (a) by sanction table §3; limb (b) vacuous — no parse failure exists). Revise rounds consumed: 0 of 2.
