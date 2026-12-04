# REVIEW — CU-175-marlowe-example-guaranteed-coupon-bond x cardalog (W6 round 1)

- **Verdict: ACCEPT** (accepted-pending-route per plan A6 / rubric §5: a6_confirmed = true and the route rejects the locked surface)
- **a6_confirmed: true**
- Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30.
- Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified to exist: `git cat-file -t`
  → `commit`). W6 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.clog`
  (sha256 44c45d365f2d374b13a491b95beb7ed2adc7a3ba4b4a6c62760b6c4d886410bf, recomputed this session — matches the ask).
- Corpus source of record read IN FULL this session (343 lines): `…/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/coupon-bond-guaranteed.yaml`,
  sha256 recomputed = 4ee19fab42b15681e85e2164d5d3d13c66bb9f9891ec1732403edc86eb3b05d7 — matches the row pin.
- Bias control honored: no translator self-report was in the repo, requested, or reconstructed; SOURCE.md /
  LIMITATIONS.md claims were audited against reality and credited only where independently reproduced.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is traceable in the artifact or recorded as a carrier gap
in LIMITATIONS.md; I found no silent simplification.

- Five stage timeouts exact and correctly bound to their stages (source lines ↔ artifact fences):
  collateral `From < 1929587625000` (src 176 → clog 474), principal `< 1961123625000` (src 158 → 494),
  coupon-one `< 1992659625000` (src 156 → 514), coupon-two `< 2024195625000` (src 154 → 534),
  final `< 2055731625000` (src 152 → 556). Stage spans (37-177 / 54-175 / 77-157 / 100-155 / 123-153)
  match the yaml nesting read line-by-line this session.
- Amounts: Principal 50000000 (src 31-32), Interest 4000000 (34-35), collateral add(Principal,
  multiply(Interest,3)) = 62000000 (41-47), final add(Principal,Interest) = 54000000 (127-134) — the
  resolved sums corroborated by the driver's own Prepare amounts at src lines 203/226/257/280/303 =
  62000000/50000000/4000000/4000000/54000000 (sed-verified this session). Amounts ride the declared
  no-clause carriers, recorded in LIMITATIONS.md (cardalog bullet 1-2) — recorded, not silenced.
- Stage↔input pairing is faithful: each nested `when` has exactly one Deposit case (src `case:` lines
  38/55/78/101/124, all five `deposits:` — no notify anywhere), and each artifact clause pairs exactly
  one stage datum with exactly one tag (clog 465-558) — no cross-stage leakage, and the two identical
  coupon legs are correctly separated by stage datum (more faithful than the adabasic sibling's shared
  tag, which that sibling discloses for itself).
- Timeout paths: the stage-2 explicit refund of the intact 62000000 to the guarantor party (src
  158-175) and the four `close` continuations (153/155/157/175/177) are recorded as gapped timeout
  paths in the header (clog 280-292) and LIMITATIONS.md bullet 3; no accepting clause is invented for
  them. The custody-ledger reading (collateral survives to close; lender keeps it on default via
  refundOne) was re-derived against the pinned `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`
  this session — anchors verify exactly: `Close -> case refundOne …` :594, `paidAmount = min balance
  amountToPay` :607, `applyAction` EQUAL-match :683-685 + `addMoneyToAccount` :691, when-gate
  `if endTime < timeout` :623-624, `timeout <= startTime` takeover :627, ambiguity error :630.
- Driver checkpoint arithmetic in the header (84→22, 24→86, 72→22, 22→84, 42→92, 92→88→84→30) all
  matches the CheckBalance/Withdraw lines cited (197/220/326/342/243/334/251/274/297/320 — read in
  full this session).
- Purpose not swapped: spending, with the apply-by-spending justification (header 88-92, CLG-03/A9);
  the Mint op's delegation to the CLI one-time mint and the payout withdrawals' separate script are
  recorded subject-selection exclusions (CLG-18), identical in kind to the accepted CU-169/170/171/172
  cardalog siblings.
- W6 model-translation framing verified against `waves/W6-selection.md` (line 23-25 "model-translation
  tracks … the Marlowe contract definition, not raw Plutus"; row 175 listed at line 38). Fidelity was
  judged against the pinned Marlowe V1 semantics the artifact cites (all anchors reproduce) — not
  against a direct-Plutus-port expectation.

## Class 2 — Surface legality (blocking): PASS

- Directive skeleton matches the locked fixture (`test/family/locked_fc01/family_vesting_claim.clog:1-7`):
  `module/2` first with the unit's lowercase snake name `cu175_marlowe_example_guaranteed_coupon_bond`
  (clog 347-348), then `use_module(cardano_plutus_v3)` (349), the per-contract datum module
  `use_module(gcb_state_v1)` (350), `plutus(v3)` (352), `export_validator(guaranteed_coupon_bond_spend/1)`
  (353). No invented directives; no second module.
- Entry head is the fixture's deep pattern: `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(<stage>)))` (clog 465-471 etc.) — fixture:10-17 form; named underscore ignores, each used once
  per clause (CLG-05).
- Fences follow CLG-07: `tx_validity_start(TxInfo, From), From < Timeout` — imported relation, one
  comparison, both sides ground. Strict `<` direction is the source-own applicability direction
  (endTime < timeout, Semantics.hs:623), per CLG-16's by-source rule — same spelling accepted at the
  CU-169/170/171/172 cardalog round-1 reviews.
- Tag facts + `selected_*/1` selectors over `tx_redeemer_constr/1` (clog 428-452) are the FC05/FC06
  idiom quoted by CLG-08 (FC05 `dispatch.clog:17-21`); redeemer-pattern heads are not used, matching
  CLG-15's attestation boundary. Pending-route status of the dispatch idiom noted in LIMITATIONS.md.
- LD-D3 Prolog-shaped directives (`:- predicate/argument/determinism`, clog 362-421) are the
  authority-sanctioned supplemental forms (CLG-12), noted in LIMITATIONS.md as not fixture-attested.
- No `traversal_bound/2` — correctly omitted: no `tx_signer/2` goal exists, and an unused bound is a
  located error (CLG-13/LD-D2); same omission accepted at CU-169.
- Forbidden-construct scan (this session): `grep -n -E "/\*|\*/|->|;|!|findall|once\(|forall|bagof|setof|not\(|\\\\\+|assert|retract|call\("`
  over non-comment lines → no matches (rc 1). Comments are `%`-only (CLG-01). No cross-language
  leakage; no invented schema syntax; the datum module shape is the CLG-15 "product schema modules"
  pending-route row, not a fabricated inline schema.
- Route behavior was not used as the legality test, per the ask: the reproduced rejection (below)
  lands at 348:11 `invalid character '['` — the module export list, the same locked-form class as the
  fixture's own baseline rejection at 1:33 `invalid character '['` (style guide read-first item 1,
  HARNESS.md 2026-09-22).

## Class 3 — Idiomaticity (quality): PASS

- Layout, naming and idiom match the FC00–FC07 canon and the accepted same-wave cardalog convention
  (w6-r1 ACCEPT verdicts confirmed read this session for CU-169, CU-170, CU-171, CU-172): policy-
  descriptive snake_case predicates, tag facts, one clause per leg, fence after grounding, header
  modeled on FC05 `dispatch.clog:1-3` with the campaign provenance block first (CLG-01).
- No deviation from accepted precedent found. Observation (not a finding): the header cites "the
  CU-174 cardalog" as a convention source and CU-174's cardalog review is not yet on disk in w6-r1 —
  but every convention attributed to it (off-chain-scope, no-close-constructor, source-own-strict,
  declined-partial, fence-edge disclosure, payload-unreachable record) is independently established
  at the accepted CU-169/170/171/172 cardalog artifacts, which I read or grepped this session.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited; none overstated, none fabricated:

- Artifact sha256 and source sha256 recomputed this session — both match (SOURCE.md; header clog 6-7).
- "20x3 directives" (LIMITATIONS lane-uncertainty note): counted this session — 20 `:- predicate`,
  20 `:- argument`, 20 `:- determinism` (grep -c). Exact.
- Ten carriers "declared, no defining clauses" (LIMITATIONS bullet 1): verified by grep — each of the
  ten `*_honoured/1` / `*_relocked/1` / `*_paid_to_*` / `repayment_paid_to_guarantor/1` names occurs
  only in `%` comment lines and as body goals (e.g. clog 475-476, 495-496, 515-516, 535-536, 557-558);
  no defining clause exists. The artifact is therefore genuinely CLG-17(b) fail-closed.
- Net acceptance relation stated as required by CLG-17: "stronger than the source … rejects every
  context … nothing is accepted where the source rejects" (header 312-320; LIMITATIONS bullet 1) —
  and the claim is true given the clauseless carriers.
- Semantics.hs anchors cited in the header all reproduce at the pinned commit (see class 1) — the
  "read this session" claims are corroborated by the line-accurate citations.
- "No pkh anywhere in the yaml" / "no signer fields" / "all five cases are Deposits" — verified by the
  full source read. No `pkh/1` or identity literal is fabricated in the artifact (CLG-10/CLG-19.3).
- W6-selection.md quote and row-175 listing verified (grep, lines 23/25/38).
- VERIFICATION.md records command, exit 1, mechanical state parse-rejected-route-prelock and the
  diagnostic — reproduced below; nothing in it is fake.

## Class 5 — License/provenance (blocking): PASS

- Header block complete (clog 1-13): unit id, corpus row CC-0175, repo marlowe-lang/marlowe-cardano,
  pin 99f432d8ef9dbd1b52b7fa089254de15913b490f, path, source sha256, license Apache-2.0, purpose
  spending, base commit 2c2700dc… (exists per git cat-file), date 2026-09-30, lane w6-cu-175-cardalog
  (unit-based wave convention, same form as the accepted CU-169/170/171/172 headers), reviewer
  `queued` — correct for a first-round artifact per CLG-19.1 and the ask (queued-plus-reviewer-id
  only after an earlier round; this is round 1).
- Apache-2.0 row: no GPL/AGPL hygiene issue (A8). SOURCE.md fields match the artifact header.

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md cardalog entry records the mechanical gate: `cardalog check`, exit 1, mechanical
  state parse-rejected-route-prelock, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-175-marlowe-
  example-guaranteed-coupon-bond.clog…` (recorded truncated at display width).
- Reproduced this session from /Users/angerman/Projects/zw3rk/cabol:
  `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.clog`
  → output `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-175-marlowe-example-guaranteed-coupon-bond/CU-175-marlowe-example-guaranteed-coupon-bond.clog:348:11-348:11: invalid character '['`,
  **exit=1**. The recorded diagnostic is the exact prefix of this line — the failure reproduces.
- A6 determination: every locked-surface form the artifact uses is authority-sanctioned (class 2) AND
  the parse failure is reproduced and logged → **a6_confirmed = true**; the rejection is evidence of
  the pre-lock route, not a defect.

## Checks run (all this session, from the cabol root unless noted)

1. `shasum -a 256` on the artifact → 44c45d365f2d374b13a491b95beb7ed2adc7a3ba4b4a6c62760b6c4d886410bf (match).
2. `shasum -a 256` on the corpus yaml → 4ee19fab…b05d7 (match); full 343-line read of the yaml.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, CLOG-LC2-E-PARSE 348:11 invalid '[' (above).
4. Forbidden-construct grep (pattern above) over the artifact → no non-comment matches.
5. Directive census `grep -c` → 20/20/20.
6. Per-carrier grep → ten carriers, zero defining clauses.
7. Pinned Semantics.hs anchor sed/grep at `marlowe/src/Language/Marlowe/Core/V1/Semantics.hs`
   (:594, :607, :623-624, :627, :630, :683, :691) — all reproduce.
8. `sed -n '203p;226p;257p;280p;303p'` on the yaml → the five Prepare amounts 62000000/50000000/4000000/4000000/54000000.
9. `grep -n` on `waves/W6-selection.md` → model-translation note (23-25) and row 175 (38).
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → commit (read-only).
11. Read of the locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (20 lines) and of
    the sibling CU-169 cardalog artifact in full; verdict lines of the w6-r1 CU-169/170/171/172
    cardalog reviews (all ACCEPT) — precedent confirmation only.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the cardalog check binary at
  `_build/install/default/bin/cardalog` was used as-is and was current enough to produce the gate.
- I did not execute any corpus code, and I did not write anywhere outside this dossier.
- I did not audit the unit's other four language artifacts (separate reviews); sibling artifacts were
  read only as cardalog precedent context.
- I did not verify the lane's in-session process claims that are inherently unobservable from the
  repo (e.g. that the lane's display was corrupted and re-checked by byte-exact comparison); their
  checkable outputs (censuses, constants, line citations) were all re-verified independently here.
- Campaign ledgers (coverage.jsonl / review-log.jsonl / units.jsonl) were not read or touched; the
  verdict is recorded by the controller, not by this review.

## Findings

None blocking; no revise corrections required. Two non-blocking observations for the record:

1. VERIFICATION.md's cardalog diagnostic is stored width-truncated (ends `…guaranteed-coup`); the full
   line reproduces exactly as recorded above. No action needed — the truncated prefix plus exit code
   plus mechanical state unambiguously identify the gate.
2. The header cites CU-174 cardalog as a convention source while CU-174's cardalog round-1 review is
   not yet on disk; all cited conventions are independently established at the accepted CU-169/170/
   171/172 cardalog artifacts, so nothing rests on the unreviewed sibling.

Verdict: **ACCEPT** — record as accepted-pending-route (a6_confirmed = true, route rejects the locked
surface as reproduced above).
