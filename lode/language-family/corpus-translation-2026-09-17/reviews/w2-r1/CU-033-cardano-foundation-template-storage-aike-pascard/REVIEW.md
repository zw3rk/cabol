# VERDICT: ACCEPT — CU-033-cardano-foundation-template-storage-aike × pascard (W2 review round 1)

- **unit_id:** `CU-033-cardano-foundation-template-storage-aike`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.pascard`
- **artifact sha256 (recomputed by me):** `c82425e402035d73740c658743ca0f09d8a242d258606ad83578b81ff602e1b9` — matches the ask's pin exactly
- **verdict:** `ACCEPT` — recordable coverage state **`accepted`** (plain, **not** `accepted-pending-route`): the route parses the artifact clean (exit 0, reproduced by me), so A6's pending-route machinery is not engaged
- **a6_confirmed:** `true` — limb (a): every form the artifact uses is authority-sanctioned (§3 sanction table, each form cited to a register precedent + PAS rule); limb (b) vacuous: there is no parse failure to reproduce or log — the gate exits 0 both in the controller's recorded run (VERIFICATION.md:39-42) and in my independent run (§2.2). Convention: follows the w1-r1 sibling rulings (CU-117, CU-111, CU-089: `a6_confirmed=true` for clean-parse sanctioned artifacts).
- **blocking findings:** 0 in all six classes
- **non-blocking observations routed to the controller:** 3 (O-1…O-3, §8) — none demands a change to this artifact as a condition of acceptance
- **revise rounds consumed:** 0 of 2

---

## 0. Reviewer identity and bias control

- Model: `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning `max`. Review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Date: 2026-09-22 (ask-pinned review identity date; environment clock at run: 2026-09-26). W2 review round 1 (campaign plan T-21).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present and an ancestor of HEAD (`git merge-base --is-ancestor` → true; `git log -1` → `2c2700dcc 2026-09-18`).
- Repo state during review: branch `integration/corpus-idiomatic-translation-20260917`, HEAD `908fdbacc72c54f25a4438a6d71754546eabaf98` (`git branch --show-current`, `git rev-parse HEAD`). No branch switch, no `git add`/`commit`, no `dune build`/`make` run.
- I am an independent senior reviewer, not the author lane (plan I-6, L-5). The translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims: every testable claim in them was audited against the artifact, the pinned source, the style authorities, the substrate code, and the ledgers — none was credited as proof (plan §9 bias control).
- Write discipline: my only writes are this REVIEW.md and the sibling SHA256SUMS inside `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-033-cardano-foundation-template-storage-aike-pascard/`. Campaign ledgers (`coverage.jsonl` under `corpus-idiomatic/cardano-2026-08-29/`) were **read only** to verify recorded claims and were not written. No file under `examples/corpus-idiomatic/` was modified. No corpus code was executed — the corpus source was read and hashed only.

## 1. Materials read in full

| Material | Path |
|---|---|
| Artifact (50 lines) | `examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.pascard` |
| Companions | same dir: `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` |
| Corpus source (18 lines, read in full) | `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/storage/onchain/aiken/validators/storage.ak` |
| Corpus license | `…/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT, Copyright (c) 2025 Cardano Foundation) |
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` |
| Style authority (PAS-01…PAS-21, v1.1) | `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md` |
| Locked exemplar | `test/family/locked_fc01/family_vesting_claim.pascard` (sha256 `3a8ae2ce6082…` recomputed — matches the pin recorded in sections/pascard.md:10) |
| Route-register exemplars | `examples/family/contracts/FC02-hello-owner/pascard/port.pascard`, `FC07-gift-simple/pascard/port.pascard` (read in full); FC00/FC01 forms cited from the style guide's verbatim quotations |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (grepped: :319-320, :681 show locked-register `require(SignedBy(ctx.TxInfo, …))` spellings; nothing contradicts the route-register forms used here) |
| Gate law | `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` (parse routes :17-36; A5/A6 surface-baseline caveat :45-71) |
| Wave selection | `lode/language-family/corpus-translation-2026-09-17/waves/W2-selection.md` (:74 CU-033 row; :102, :106 mechanism notes) |
| Precedent artifact | `CU-019-cardano-foundation-template-factory-aike.pascard` (read in full — the 56-zero const + purpose-pinning precedent this artifact cites) |
| Precedent dossier | `reviews/w1-r1/CU-117-vesting-permissioned-oracle-pascard/REVIEW.md` (dossier format; the divergent obiter on the 56-zero device — §8 O-2) |
| Ledger (read-only) | `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (all five CU-033 rows) |
| Substrate (read-only) | `src/backend/residual_sc_fragment.ml` (:891-930 `signer_present_core`, :965-1020 signatories wiring), `src/pascard/parser.mly` (:605, :681-722 SignedBy acceptor strings) |
| Convention surveys | `grep` over all 58 campaign `.pascard` headers: `lane:` and `date:` fields (§7, §8 O-1/O-3) |

## 2. Class 6 — Parse evidence (blocking): **PASS**

### 2.1 VERIFICATION.md record (audited, not credited)

`VERIFICATION.md:39-42` records for pascard: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), **exit 0**, mechanical state **parsed-clean**, diagnostic `name: CardanoFoundationTemplateStorage | params: [Context] | body: [require; accept]`.

### 2.2 My reproduction (the ask-named command, run this session, from /Users/angerman/Projects/zw3rk/cabol)

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.pascard
name: CardanoFoundationTemplateStorage
params: [Context]
body: [require; accept]
EXIT=0
```

Byte-identical content to the VERIFICATION.md pascard entry (exit 0; all three diagnostic lines, including the first diagnostic line `name: CardanoFoundationTemplateStorage` named in the ask; VERIFICATION.md's `|` is its line-joining convention). The coverage.jsonl row for this artifact agrees (read-only): `"parse_exit": 0, "parse_state": "parsed-clean", "gate_verdict": "OK"`. The four sibling-language rows (adabasic/cabol/cardalog/karda exit 1, `parse-rejected-route-prelock`) are consistent with VERIFICATION.md:9-36 and with the A5/A6 law (HARNESS.md:56-60) — context only, not my cell.

### 2.3 Executable freshness (no build run — prohibited; none needed)

`_build/install/default/bin/pascard` → symlink to `_build/default/src/pascard/pascard_main.exe`, exe mtime **Sep 14 08:44**; `git log -3 --format='%h %ad %s' --date=iso -- src/pascard` → newest reachable src/pascard commit is `2a52e488c` (**2026-09-13 23:49**). The binary postdates the newest source change; the base commit (2026-09-18) introduced no src/pascard change. The parse command reported no missing/stale executable; no finding arises.

**Class 6 verdict: PASS.** The record is complete, and I reproduced it exactly.

## 3. Class 2 — Surface legality (blocking): **PASS** (A3 judged by sanction, not by route behavior)

The artifact is pure **route register** (no `uses`, no `plutus v3` era clause, no typed `params`, no `var`/`as` downcasts, no parenthesized `require(…)`) — so no PAS-17 shell hybridization, the round-1 systematic failure mode. Every form, with its sanction (each cited file verified this session):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-41 | `(** … *)` provenance header carrying the A1 field block (:2-13) | PAS-02 (form set by FC06:1-4); campaign A1 field list |
| :43 | `program CardanoFoundationTemplateStorage;` | PAS-01 (FC00:1 `program FamilyAlwaysAccept;`); PAS-14 (PascalCase from unit slug) |
| :44, :45, :47, :50 | **PAS-17 shell 2 exactly**: `params Context` → `purpose spending` → `const` → `begin … end.`, no era clause | PAS-17(2) verbatim ("Params-before-purpose, no era clause — `program N;` / `params Context` / `purpose spending` / optional `const` or `type` declarations / `begin … end.`"); DO precedent CU-019 `.pascard:37-44` (read — identical clause order with the same typed const) |
| :45 | `purpose spending` | PAS-03 (FC07:3 attested); matches the source's spend purpose (A9) |
| :46 | `const unspendable: PaymentKeyHash = "00…00";` (56 lowercase hex zeros) | PAS-08 route register (FC02:3 `const owner: PaymentKeyHash = "0ee8…";` — same typed-const shape); PAS-14 (56-hex bare lowercase key-hash literal; lowercase scalar const name — `owner`, `cust` precedent); PAS-21(3) DO is the verbatim spelling (CU-019 `.pascard:40`) |
| :48 | `require Context.Tx.SignedBy(unspendable);` | PAS-08 route register (FC02:6 `require Context.Tx.SignedBy(owner);`, FC01-claim:8 — identical predicate with a const operand); PAS-07 (one condition per line, ending `;`) |
| :49 | final bare `accept`, no semicolon | PAS-07 (FC01:10, FC02:8) |

A7 (no fabrication / pseudo-imports / embedded UPLC): PASS — no `uses` clause at all, no host-language code, no UPLC, no Aiken/Haskell/COBOL forms. Cross-language leakage: none. Invented syntax: none — every token sequence in :43-50 appears in the FC00–FC07 register or the CU-019 precedent.

**Composition note (the one novelty).** The *composition* — a SignedBy guard whose operand is the 56-zero const, deployed as an always-unsatisfiable fail-closed device — appears in no register example; the lane says so itself (LIMITATIONS:60 "no locked artifact has spelled an unsatisfiable guard before") and discloses it as judgment with the posture handed to review (header :31). A3 judges forms, and both component forms are sanctioned verbatim; PAS-19(b) is the authority that demands this composition here (§4.2). The w1-r1 CU-117 dossier (:114) contains an obiter calling a hypothetical 56-zero-const SignedBy guard "an unsanctioned repurposing of PAS-21(3)'s placeholder route" — that aside was made while rejecting rung (b) for a *different* unit where an expressible subset existed; here no expressible subset exists and rung (b) is mandatory (§4.2). I rule the composition sanctioned-with-disclosure and route the cross-dossier divergence to the controller as O-2.

Route-behavior note (per the ask): the route ACCEPTS this artifact (exit 0). My A3 ruling rests on the sanction table above, not on the exit code.

**Class 2 verdict: PASS. Zero findings.**

## 4. Class 1 — Fidelity (blocking): **PASS**

Source read in full (18 lines; sha256 `b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3` recomputed by me — matches the ask, header :7, SOURCE.md:9). The whole validator is:

```
spend(_datum: Option<RegistryDatum>, _redeemer: Data, _output_ref: Data, _tx: Data) {
  fail @"Storage UTxOs are immutable and cannot be spent"   (storage.ak:11-13)
}
else(_) { fail @"Invalid purpose for storage validator" }   (storage.ak:15-17)
```

Trace of every policy-bearing element:

### 4.1 The spend arm — unconditional fail (storage.ak:11-13)

Policy content: **the acceptance set on spending is empty**. No literal, branch, or operator conditions anything — the arm fails unconditionally. The artifact renders this as `require Context.Tx.SignedBy(unspendable); accept` (:48-49) with `unspendable` = the 56-zero key hash (:46).

I verified the fail-closed argument independently, at three layers:

1. **Substrate semantics** — `Context.Tx.SignedBy(h)` lowers to a genuine membership walk over the transaction's signatories: `signer_present_core` (residual_sc_fragment.ml:891-930) unlists `TxInfo.signatories` (:930, field wiring :972 `~field_index:P.TxInfo.signatories`), walks head/tail comparing each entry with `PEqualsByteString` against the target hash (:919-920), **errors (rejects) on nil** (:911), succeeds only on an exact byte match (:915). No vacuous-true path exists.
2. **Ledger derivation** — signatories are computed by the ledger from the witness set's vkeys (`blake2b-224(vkey)`), not user-supplied. Membership of the all-zero 28-byte hash requires a vkey preimage of zero under blake2b-224 — computationally infeasible (~2^224). The header's claim (:25-28, "no valid ledger transaction can carry a verified witness for the all-zero key, so the signatory set can never contain it and the artifact accepts nothing") is accurate.
3. **Acceptance relation** — source spending: ∅ (unconditional fail). Artifact spending: {tx : zero-hash ∈ signatories} = ∅ in practice. **Identical**, as recorded (LIMITATIONS:57, header :28-29). Neither weaker nor stronger; not a posture compromise.

The fail trace string `@"Storage UTxOs are immutable and cannot be spent"` is a diagnostic, not policy; it dropped with the fail statement, and the record (LIMITATIONS:51) cites storage.ak:11-12, which spans it. No silent simplification.

### 4.2 Posture ruling (PAS-19: "review sets the posture")

Rung analysis for a reject-all source on a surface with no reject statement (PAS-15(4)):

- **(a) expressible-subset faithful translation: impossible.** The entire policy is the fail; there is no expressible accepting or conditional leg to keep. A bare `accept` shell would be rung (c), not (a).
- **(b) fail-closed: taken, and correct.** Guard the single accepting path with evidence no valid transaction can present. The unsatisfiable SignedBy guard is the only composition of sanctioned forms that achieves this on this surface (no `reject` exists — PAS-15(4); a manifestly-false comparison form exists in no register; `MintsExactlyOne()` is satisfiable by a spending tx that also mints, so it would NOT be fail-closed). The device is disclosed in the header (:21-31) and LIMITATIONS (:51-52) as judgment, with review explicitly named as posture owner (:31). I confirm rung (b) and the spelling.
- **(c) documented fail-open: forbidden here.** PAS-19(c) is restricted to no-op-ish accept sources (the CU-084 case); this source is reject-all, so fail-open would invert the policy — a fidelity break. The lane correctly declined it (LIMITATIONS:60).

### 4.3 The else(_) arm (storage.ak:15-17)

Fails every non-spend purpose. The surface has no multi-purpose dispatch: a `program` is single-purpose. Recorded (LIMITATIONS:53; header :32-34); the purpose pinning is the `purpose spending` clause (:45) plus header `purpose: spending` (:9). The cited precedent is real: CU-019's header states "The Aiken else branch, which fails every other purpose, is the purpose pinning of this artifact" (CU-019 `.pascard:24-25`, read). Per the ask's own fidelity rule, a dual/multi-purpose source translated to its expressible purpose with the rest recorded as a gap is acceptable when honestly recorded — it is.

### 4.4 Discarded parameters and the import

- `_datum: Option<RegistryDatum>` (storage.ak:11) — discarded by the source (underscore-bound), `use storage/types.{RegistryDatum}` (:6) is the source's own datum module, outside the pinned path. Artifact binds no datum schema, declares no record, decodes nothing (:43-50) — recorded (LIMITATIONS:54; header :35-40). Faithful: decoding a datum the source never reads would add policy.
- `_redeemer`, `_output_ref`, `_tx: Data` (storage.ak:11) — discarded, unread by any policy; unmapped — recorded (LIMITATIONS:55).
- Design comments (storage.ak:1-4, 9-10) — carried as header narrative (:15-20), marked non-executable (LIMITATIONS:56). I verified the narrative against the source comments: accurate (append-only registry, mint-time gating, hard-coded fail as the design).

### 4.5 Purpose (A9)

Source validator's expressible purpose is spending; artifact `purpose spending` (:45) + header (:9); SOURCE.md:44 agrees. Never swapped.

**Class 1 verdict: PASS. Zero blocking findings.** All four source line-range citations in the header/LIMITATIONS (storage.ak:1-4, 9-10, 11-12, 15-17) verified correct against the source.

## 5. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads as the canonical minimal shell 2 — FC02 with the redeemer-message guard removed; CU-019 with the mint guard removed. Naming follows PAS-14: PascalCase program derived from the unit slug (`CardanoFoundationTemplateStorage`, confirmed by the parse diagnostic), lowercase typed scalar const (`unspendable`). Layout follows PAS-07 exactly (one guard per line ending `;`, final bare `accept`). The header carries the A1 block plus a thorough strategy/datum-ABI narrative per PAS-02. Register consistency is strict (route register throughout; no era clause — the PAS-17(2) DO shape). Zero quality findings; no rewrite suggestions.

## 6. Class 4 — Honesty (blocking): **PASS**

Every testable claim audited; none credited from the self-report-derived docs:

| Claim | Audit result |
|---|---|
| Source sha256 `b48a15ad…` (header :7, SOURCE.md:9) | **Verified** — my `shasum -a 256` on the pinned local file matches exactly |
| Artifact sha256 `c82425e4…` (ask) | **Verified** — matches my computation |
| All storage.ak line citations (header :17-20, :35-36; LIMITATIONS:51, :53) | **Verified** — source read in full; :1-4 and :9-10 are the design comments, :11-12 the spend arm + fail, :15-17 the else arm — all correct |
| "no reject or fail statement (PAS-15(4))" (header :22-23; LIMITATIONS:51) | **Verified** — sections/pascard.md PAS-15(4) and PAS-07 DON'T ("`reject` appears in no PasCard fixture or example") |
| CU-019 purpose-pinning precedent (header :34) | **Verified** — CU-019 `.pascard:24-25` states exactly this for its own else branch |
| 56-zero const = PAS-21(3) form (header :30-31; LIMITATIONS:52) | **Verified** — PAS-21(3) DO cites CU-019 `.pascard:40`, the identical spelling. The artifact discloses the use is a fail-closed device, **not** a source value and **not** an authorization (header :30-31) — no overstatement |
| Unsatisfiability claim (header :25-28) | **Verified sound** — substrate membership semantics (§4.1.1) + blake2b-224 preimage infeasibility; disclosed as judgment, handed to review (header :31) |
| Net acceptance relation "identical to the source (both accept nothing)" (LIMITATIONS:57; header :28-29) | **Verified true** on the spending purpose (§4.1.3) |
| "Parse gate not run (lane law L-4)" (LIMITATIONS:58) | Consistent with the lane prohibition and with VERIFICATION.md recording the controller-run gate — no contradiction; the recorded gate reproduces (§2.2) |
| VERIFICATION.md pascard gate row (exit 0, parsed-clean, diagnostic) | **Reproduced exactly** (§2.2) — no fake verification data |
| SOURCE.md fields (row CC-0033, contract, category Data/state, W2, repo, pin, path, license MIT) | **Verified** against W2-selection.md:74 and the corpus repo (LICENSE = MIT, Cardano Foundation 2025) |
| "RegistryDatum lives outside this unit (storage/types)" (header :39-40; LIMITATIONS:54) | **Verified** — storage.ak:6 `use storage/types.{RegistryDatum}`; the pinned path covers only storage.ak |

One mechanism imprecision, not a finding: LIMITATIONS:60's parenthetical ("ed25519 verification against the zero point fails, so phase-1 rejects any tx carrying such a witness") argues a secondary mechanism; the load-bearing and correct argument is the header's (the zero *hash* can never enter the signatory set — a blake2b-224 preimage question, independent of ed25519 point validity). Both mechanisms independently suffice and the direction is correct; the sentence sits inside a disclosure paragraph explicitly flagged as judgment ("The fail-closed device is judgment, not evidence-copied"), not in a fidelity claim. Routed as O-3(b).

No overstated fidelity claim, no missing limitation, no fabricated verification datum found. **Class 4 verdict: PASS** — no REJECT ground.

## 7. Class 5 — License/provenance (blocking): **PASS** (one controller-routed observation)

Header A1 block (:2-13) carries every required field: `unit-id` ✓; `corpus-row: CC-0033` ✓ (W2-selection.md:74 agrees); `source-repo: cardano-foundation/cardano-templates` ✓; `source-commit: cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (matches the local pin directory `cbc86fc5d5a2`); `source-path: storage/onchain/aiken/validators/storage.ak` ✓; `source-sha256` ✓ recomputed; `license: MIT` ✓ (verified against the corpus repo's LICENSE file — permissive, no GPL/AGPL, no A8 exposure); `purpose: spending` ✓; `base-commit: 2c2700dcc…` ✓ (verified in git, ancestor of HEAD); `date: 2026-09-24` — the W2 wave convention (my survey: 12 of the W2 pascard headers carry 2026-09-24; the wave committed 2026-09-26 in `908fdbacc`); `lane: w2-cu-0033-pascard` — wave-consistent spelling (all 24 W2 headers carry the 4-digit `w2-cu-NNNN-pascard` form) but see O-1; `reviewer: queued` ✓ — correct for a round-1 artifact per PAS-21(1) (never self-filled) and per the ask ("`queued` is correct" absent an earlier round).

A8 license hygiene: MIT, verified at the source; no decision record needed.

## 8. Observations (non-blocking; no artifact change demanded by this verdict)

- **O-1 — lane-id scheme mismatch (integration-gate reconciliation, wave-wide).** Header :12 `lane: w2-cu-0033-pascard` (4-digit) vs coverage.jsonl `"lane": "w2-cu-033-pascard"` (3-digit) for this exact artifact vs PAS-21(2)'s prescribed `wave-<unit-slug>-pascard` — three schemes again. Wave-wide and uniform: my grep of all 58 campaign pascard headers shows every W2 header uses the 4-digit form (`w2-cu-0033` … `w2-cu-0212`), every W1 header the same pattern (`w1-cu-0001` …), every pilot header `pilot-cu-NNNN`. Precedent: w1-r1 CU-117 O-1 and pilot-t17 S-9 ruled the analogous W1 mismatch a controller wave-integration-gate reconciliation, not a per-artifact REVISE. Exact correction if the controller's wave sweep proceeds: header :12 → `lane: w2-cu-033-pascard` (coverage.jsonl's spelling, per PAS-21(2)'s "matching coverage.jsonl" clause), applied uniformly across W2.
- **O-2 — cross-dossier posture divergence on the 56-zero fail-closed device (controller normalization).** w1-r1 CU-117 REVIEW.md:114 (obiter, a unit with an expressible subset) calls the 56-zero-const SignedBy guard "an unsanctioned repurposing of PAS-21(3)'s placeholder route"; this dossier (§3 composition note, §4.2) rules it the *mandatory* PAS-19(b) spelling when the whole policy is inexpressible reject-all — the situations differ (subset exists vs none), but the two dossiers read the same rule oppositely. Controller may want a one-line PAS-19/PAS-21(3) clarification ("the placeholder const is sanctioned both as an instantiation placeholder and as the operand of an intentionally unsatisfiable fail-closed guard, with header disclosure"). No artifact change: the device is disclosed and, on this unit, correct.
- **O-3 — two precision notes (optional addenda, companion-side).** (a) Header :11 `date: 2026-09-24` (wave convention; authoring window) vs SOURCE.md:12 "Translation date: 2026-09-26" (controller assembly/commit date, `908fdbacc`) — same W1 pattern (CU-117 O-2): reconcile in unit docs at integration; the artifact matches its wave. (b) LIMITATIONS:60's ed25519-zero-point parenthetical — direction-correct but the zero-hash preimage argument is the load-bearing one (§6). Cosmetic.

## 9. Checks run (this session, exact commands)

1. `shasum -a 256` on the artifact → `c82425e40203…` (matches the ask); on the pinned corpus source → `b48a15ade761…` (matches the ask, header :7, SOURCE.md:9).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.pascard` from `/Users/angerman/Projects/zw3rk/cabol` → exit 0; output `name: CardanoFoundationTemplateStorage` / `params: [Context]` / `body: [require; accept]` (§2.2).
3. Freshness: `ls -la _build/install/default/bin/pascard` (symlink target) + `ls -la _build/default/src/pascard/pascard_main.exe` (mtime Sep 14 08:44) + `git log -3 --format='%h %ad %s' --date=iso -- src/pascard` (newest 2a52e488c 2026-09-13 23:49) (§2.3).
4. `git log -1 --format='%h %ad' --date=short 2c2700dcc…` (2026-09-18); `git merge-base --is-ancestor 2c2700dcc… HEAD` (true); `git branch --show-current`; `git rev-parse HEAD` (`908fdbacc…`); `git log -- … CU-033…pascard` (added in `908fdbacc`, 2026-09-26).
5. Full reads: artifact; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; storage.ak (18 lines); corpus LICENSE; REVIEW-RUBRIC.md; sections/pascard.md; locked fixture; FC02 + FC07 pascard ports; CU-019 pascard artifact; CU-030 pascard body (:30-60); w1-r1 CU-117 REVIEW.md + SHA256SUMS; W2-selection.md CU-033 rows.
6. Convention surveys: `grep -h 'lane:'` and `grep -h 'date:'` over all 58 `examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard` headers; `grep -l` for the 56-zero literal across campaign pascard artifacts (10+ hits, incl. CU-019/CU-021/CU-037-039).
7. Ledger reads (read-only): CU-033 rows of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (all five languages; pascard `parse_exit 0 / parsed-clean / gate OK / verdict null / reviewer null`; lane spellings).
8. Substrate reads: `src/backend/residual_sc_fragment.ml` :891-935 (`signer_present_core` — full membership walk read), :965-1020 (signatories field wiring); `grep -n "SignedBy" src/pascard/parser.mly` (:605, :681-722).
9. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.pascard` → `3a8ae2ce6082…` = the style guide's pin (fixture unmodified).
10. Authority greps: `grep -n -i "SignedBy\|require Context.Tx" PHASE8-DESIGN-ACTIONS.html` → :319-320, :681 (locked-register spellings; no conflict); `grep -n "parse\|A5\|A6" HARNESS.md` (:17-36 routes; :45-71 baseline caveat).

## 10. What I did NOT check

- **No build, no compile, no eval**: `dune build`/`make` prohibited by the ask; I ran only the `parse` subcommand. The artifact was NOT compiled to UPLC, no sourcemap inspected, no transaction evaluated. SignedBy semantics were verified by reading the substrate lowering (residual_sc_fragment.ml:891-930), not by executing this artifact.
- **The blake2b-224 zero-preimage infeasibility** is a standard cryptographic assumption (2^224 work), asserted from ledger design (signatories are hashes of witness vkeys), not re-derived from a ledger spec document in this session.
- **The other four language artifacts of CU-033** are outside this ask; I read only their rows in the shared VERIFICATION.md/coverage.jsonl where they bear on consistency (all parse-rejected-route-prelock, gate OK — consistent).
- **Sibling W2 pascard cells** were surveyed for header conventions (lane/date/const usage) only; I did not re-audit their verdicts (all still `queued`/null).
- **Ledgers not inspected**: `units.jsonl`, `campaign.lock.json`, `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md` — not needed for any claim in this dossier beyond what coverage.jsonl and W2-selection.md provided.
- **mint.ak** (the paired beacon mint policy referenced in storage.ak:1-4) is outside the unit's pinned path; I did not read it. Its non-translation is recorded at unit level (cardalog LIMITATIONS:32) and is consistent with the pinned-path scope.

## 11. Verdict

**ACCEPT** — zero blocking findings in all six rubric classes; three non-blocking observations (O-1…O-3) routed to the controller, none requiring a change to this artifact as a condition of acceptance. Recordable coverage state: plain **`accepted`** (route parses clean, exit 0; not `accepted-pending-route`). `a6_confirmed = true` (limb (a) by the §3 sanction table; limb (b) vacuous — no parse failure exists). Posture confirmed per PAS-19: rung (b) fail-closed via the disclosed unsatisfiable SignedBy guard is the correct and only sanctioned rendering of this reject-all source; the acceptance relation on the spending purpose is identical to the source (∅ = ∅). Revise rounds consumed: 0 of 2.
