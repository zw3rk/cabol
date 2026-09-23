# REVIEW — CU-211-pebble-linear-vesting x adabasic (W1 round 1)

**Verdict: ACCEPT** (recordable as `accepted-pending-route`: a6_confirmed = true, route rejects locked forms — reproduced below).

- Reviewer identity: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; review date 2026-09-22 (ask-specified identity date); W1 review round 1 (campaign plan T-14/T-21).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.abas`
  sha256 `ed4de418203a7129017b150501182592dde8dd21c0ec47d7eabaa8bb6472f59c` — verified with `shasum -a 256`, equals the ask's value and the `coverage.jsonl` row's `artifact_sha256`.
- Corpus source of record: `HarmonicLabs/pebble @ 9f1ee2edb7d8`, `examples/linear-vesting/src/index.pebble`, local snapshot
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble`
  sha256 `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5` — verified with `shasum -a 256`, equals the corpus row's expected value, the artifact header (`:6`), and `units.jsonl`.
- Bias control: the translator's self-report was not requested or reconstructed; SOURCE.md/LIMITATIONS.md were treated as claims under audit, credited nowhere as proof. Every testable claim was checked against artifact bytes, source bytes, the style authorities, the Phase 8 authority, the ledgers (read-only), or the work-order generator.

---

## 1. Fidelity (blocking) — PASS

The source is a single-purpose **spending** validator (`spend claim(amount: int)`, index.pebble:42) on state `Vesting` (index.pebble:34-39). Purpose preserved: header `' purpose: spending` (`.abas:8`), `SPENDING CONTEXT Ctx` (`.abas:70`). No purpose swap.

Every policy-bearing leg of `claim` is either rendered or recorded; line citations in the artifact and LIMITATIONS were each checked against the source bytes:

| Source leg (index.pebble) | Where traceable |
|---|---|
| signer membership `requiredSigners.includes(beneficiary)` (:45) | artifact `.abas:41-43` (expressible leg deliberately not rendered), `.abas:76-77`; LIMITATIONS adabasic bullet 7 |
| `amount > 0` (:46) | `.abas:76`; LIMITATIONS bullet 2 (redeemer payload inaccessible) |
| `Finite{n}` lower-bound destructure, open/`-inf` rejection (:49-52) | `.abas:44-48`, `.abas:77-78`; LIMITATIONS bullet 4 (deviation recorded; see Observation O-3) |
| `vested(t) = total*(t-start)/(end-start)` clamped (:55-59) | formula restated verbatim `.abas:17-18`, `.abas:78-81`; LIMITATIONS bullet 3 |
| entitlement cap `amount <= vested - claimed` (:61) | `.abas:79-81`; LIMITATIONS bullet 3 |
| own-input lookup + `lockedNow` (:64-66), `remaining` (:75) | `.abas:29-31`, `.abas:32-33`; LIMITATIONS bullets 5-6 |
| exactly-one-script-input by payment credential (:68-73) | `.abas:23-25`, `.abas:81-82`; LIMITATIONS bullet 5 |
| continuation re-lock: output at own address, `lovelaces >= remaining`, inline-datum decode, five field equalities incl. `claimed + amount`, exactly-one-output (:81-101) | `.abas:21-25`, `.abas:83-88`; LIMITATIONS bullet 6 |
| state shape, five fields (:34-39) | schema note `.abas:55-63` (PascalCased; type mapping PubKeyHash→PaymentKeyHash, POSIX-ms ints→PosixTime, lovelace ints→Int) |
| single redeemer variant `claim` (:42) | `.abas:90-95` (CASE ELSE totality, unreachable for the source's own type) |

No policy-bearing literals exist in the source (all parties/amounts come from the state); none embedded — consistent with ABA-16/FAM-2. No silent simplification found.

**Posture (ABA-22):** rung (b) fail-closed. The claim arm's entitlement and re-lock legs are wholly inexpressible (redeemer payload, arithmetic, input/output/value/inline-datum access — all confirmed unsanctioned, see §2/§4); a signature-only claim would let the beneficiary drain the full UTxO ahead of schedule — an unverified state transition — so `REJECT "claim cannot be verified"` (`.abas:89`) is the correct rung, matching the ABA-22 DO exemplar CU-017 (accepted pilot round 2; `coverage.jsonl` review field; its `.abas` has **zero** `REQUIRE` lines — checked with `grep -c REQUIRE` → 0 — so not rendering the expressible signer leg before an unconditional REJECT matches the accepted pattern; a dead REQUIRE would dress reject-all up as partial policy). CASE ELSE carries its own message per the CU-017/LD-A4 ladder (`.abas:95`).

**Net acceptance relation** (required by ABA-22): stated in the artifact (`.abas:50-53`) and LIMITATIONS bullet 1 — artifact accepts nothing; source accepts a non-empty subset (e.g. any fully-vested beneficiary-signed exact claim); ∅ ⊂ non-empty ⇒ strictly stronger on every (datum, redeemer, tx) triple. Correct at the bytes: both SELECT arms REJECT, and a missing/malformed datum rejects at the DIM before any policy statement (LD-A3, Phase 8 lines 723-728).

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture / Phase 8 authority / style guide (evidence tiers, `sections/adabasic.md`):

| Form (artifact line) | Sanction |
|---|---|
| apostrophe comment lines (:1-63, :75-88, :91-94) | LD-A3 (Phase 8 :698 "Apostrophe and REM introduce comments"); ABA-02/ABA-18; fixture :9 |
| `CONTRACT FamilyPebbleLinearVesting` … `END CONTRACT` (:65, :98) | fixture :1,:15; ABA-01 |
| `TARGET PlutusV3` (:66) | fixture :2; LD-A3 table (Phase 8 :717); ABA-03 (dotted `Cardano.PlutusV3` is the retired pre-lock spelling, FC00 `port.abas:2`) |
| `USES VestingDatumV1` (:67) | fixture :3; LD-A3 (Phase 8 :718); ABA-03 DO names this exact module |
| `VALIDATOR LinearVesting` … `END VALIDATOR` (:69, :97) | fixture :5,:14; LD-A3 (Phase 8 :719 — name has no ABI effect); ABA-04 |
| `SPENDING CONTEXT Ctx` (:70) | fixture :6; LD-A3 (Phase 8 :720); ABA-04 |
| `DIM VestingState AS VestingDatum = Ctx.Datum` (:71) | fixture :7; LD-A3 (Phase 8 :721, :726 "general typed-local form"); ABA-07. Avoids the CU-017 pilot-r1 F-1 pitfall (module name in type position): exported type `VestingDatum` used, not `VestingDatumV1` |
| `SELECT CASE REDEEMER` / `CASE Claim` / `CASE ELSE` / `END SELECT` (:73-74, :90, :96) | LD-A4 supplemental example, verbatim shape (Phase 8 :752-761); ABA-12 |
| `REJECT "claim cannot be verified"` / `REJECT "unsupported redeemer"` (:89, :95) | ABA-06 (quoted-message form); LD-A4 (:756-758 — "unsupported redeemer" is the authority's own string); ABA-22 one-message-per-inexpressible-leg |

No pre-lock forms (no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no dotted TARGET, no in-file `TYPE`), no sibling-language leakage, no invented syntax, no embedded UPLC (A3/A7). One surface throughout (ABA-19). Four-space indent per level, no tabs (scanned), one statement per line (ABA-18). Only line >80 chars is `:6` (81) — the indivisible source-sha256 token, identical to the accepted CU-017 header; `_` continuation is unsanctioned (ABA-20), so no shorter legal spelling exists. Not a finding.

Route behavior was treated as evidence, not as the legality test (ask §2; HARNESS.md "Surface-baseline caveat" :45-63): the rejection below stems from the sanctioned locked `TARGET PlutusV3` spelling, not from any unsanctioned construct.

## 3. Idiomaticity (quality) — PASS

- Structure mirrors the accepted CU-017 exemplar byte-for-byte in shape: banner comment → skeleton → DIM with rationale comment → SELECT CASE ladder with per-arm source-obligation comments → CASE ELSE → closers (CU-017 `.abas:21-70` vs artifact `.abas:65-98`; same indentation: CASE at 8, statements at 12, `END SELECT` at 4).
- Naming follows ABA-17 and the wave census: `FamilyPebbleLinearVesting` fits the `Family<Source><Phrase>` house pattern (census of all corpus `.abas`: FamilyHeliosFaucet, FamilyPlinthVesting, FamilyOpshinVesting, …); PascalCase local `VestingState`; `CASE Claim` PascalCases the source's lowercase `claim` constructor per ABA-17/LD-A4's own example — disclosed in LIMITATIONS lane-uncertainties.
- FC00-FC07 cross-check: FC examples are pre-lock and authoritative for naming/layout/idiom only (style-guide tier 3); where they conflict (dotted TARGET in FC00, `MATCH … WHEN` in FC05) the artifact correctly follows the fixture. ABA-06's citation `FC05 port.abas:25 REJECT "unknown vault action"` verified at the byte.
- The 50-line banner is substantive provenance/fidelity documentation (per-arm source obligations, deviation record, net relation, schema note) — the house pattern for fail-closed corpus artifacts (CU-017 likewise). No rewrite suggestions; nothing non-idiomatic found.

## 4. Honesty (blocking) — PASS

Every testable LIMITATIONS/SOURCE.md claim was audited; none credited as proof:

1. "artifact accepts nothing / strictly stronger" — true at the bytes (§1).
2. "redeemer amount inaccessible; only bare SELECT CASE variant selection sanctioned (ABA-20)" — ABA-20 table row 2 confirms ("Selection sanctioned (LD-A4); type declaration/other access unattested"); LD-A4's example binds no payload. True.
3. "no sanctioned integer arithmetic (*, /) anywhere on the locked surface (no fixture or Phase 8 authority instance)" — verified: fixture contains only `IN` and `>=`; full Phase 8 AdaBasic section (`AdaBasic actions` :696 → `CardaLog actions` :765) contains no arithmetic instance (regex scan; all `*`/`division` hits fall in the CABOL/CardaLog/Karda/PasCard sections, e.g. CABOL's `COMPUTE WS-TOTAL = WS-A * WS-B` :468). True.
4. Boundary-deviation bullet — recorded and moot under fail-closed; the lane itself flagged "Pebble's Boundary typing … inferred from the source's own comment … not from pebble's type definitions" as an uncertainty for the reviewer. I resolved it against the pinned snapshot — see Observation O-3. The disclosure was honest and warranted; nothing was asserted as verified that wasn't.
5. "no transaction input access or list counting / no output/value/inline-datum access" — ABA-08 (only `Ctx.Signers`, `Ctx.ValidityStart` sanctioned; inventing context fields is DON'T) and ABA-20 (iteration, value/payment predicates = gaps). True.
6. "signer leg deliberately not rendered … (CU-017 pattern)" — CU-017 `.abas` has 0 REQUIRE lines (grep-verified); accepted pilot-r2. True.
7. "USES VestingDatumV1 is a campaign stand-in … no schema products resolve at this base" — verified: no provider of `VestingDatumV1` anywhere under `src/` (repo-wide grep; the only `VestingDatum` hits are pre-lock `DATUM TYPE` test strings in `src/adabasic/residual_sc_legs.ml:33-34`). The fixture itself uses the same module name, so the spelling is sanctioned (ABA-03 DO) while the non-resolution is honestly disclosed. True.
8. "verification route not run — forbidden to this lane; controller-owned" — consistent with the work-order generator (`.zcode/workflow-drafts/w1-authoring.dwf.ts` lane prompt: "do NOT run builds, parsers, or any compiler — the controller verifies") and with VERIFICATION.md's controller-gate framing. True.
9. SOURCE.md fields vs ledgers (read-only): `units.jsonl` CU-211 row — license `Apache-2.0`, category `Vesting / timelock`, wave tag `W0-candidate`, completeness `complete-source`, repo/commit/path/sha256 all equal SOURCE.md and the header; `waves/W1-selection.md` lists row 211 among the 24 selected (and explains the W0-candidate-tagged picks). "Provenance verified by lane: yes" is a lane-process claim I cannot observe; the underlying fact (source hash equals the pinned value) I verified independently. No overstatement found.
10. No fake verification data: VERIFICATION.md's diagnostic is byte-identical to my own reproduction (§6), and its `coverage.jsonl` row agrees (parse_exit 1, same diagnostic, gate_verdict OK, baseline_pin `2c2700dc…`).

No class-4 finding ⇒ no REJECT ground.

## 5. License/provenance (blocking) — PASS (two controller-side observations)

Header (`.abas:1-12`) carries all twelve work-order-mandated tokens in order: unit-id `CU-211-pebble-linear-vesting`; corpus-row `CC-0211`; source-repo `HarmonicLabs/pebble`; source-commit `9f1ee2edb7d8a9e12093146bf0757118ac957ae1`; source-path `examples/linear-vesting/src/index.pebble`; source-sha256 (independently verified); license `Apache-2.0`; purpose `spending`; base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; date `2026-09-22`; lane `w1-cc-0211-adabasic`; reviewer `queued`.

- License hygiene (A8): Apache-2.0 — not GPL/AGPL, no user-decision dependency. (`units.jsonl` records Apache-2.0 directly; CC-0211 is not among the license-promoted rows — W1-selection.md names those as CU-061/117/164/208.)
- `reviewer: queued` is correct: `grep -c CU-211 review-log.jsonl` → 0 prior entries; this is the first review round (ABA-24(1): lanes write `queued`; only the controller fills it after ACCEPT).
- All values match the corpus row and ledgers, except the two observations below.

**Observation O-1 (class 5, controller-side, wave-systemic — lane id).** Header `:11` `lane: w1-cc-0211-adabasic` is CC-row-based and does not match this cell's `coverage.jsonl` row `lane: w1-cu-211-adabasic`; ABA-24(2) requires unit-based ids "matching coverage.jsonl" and retires CC-row-based header ids (S-9). Verified cause: the controller's work-order generator mandates the value verbatim — `.zcode/workflow-drafts/w1-authoring.dwf.ts:106` (`const laneId = "w1-" + u.contract_id.toLowerCase() + "-" + lang`) and the lane prompt's header-token mandate ("lane " + laneId). Census: all 24 W1 adabasic headers carry `w1-cc-NNNN-adabasic` (grep over `examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas`). The pilot wave had the identical mismatch and pilot-t17 S-9 adjudicated it: "verified as real, keep it at the integration gate" (pilot-t17 REVIEW.md:424-427); plan L-7 (:258) bars lanes from editing the registry, and a revise lane cannot lawfully alter what the work order dictated. Adjudicated as an observation for controller reconciliation at the W1 integration gate — not an artifact finding. (Consistent with sibling w1-r1 treatment, e.g. CU-164-adabasic O-1.)

**Observation O-2 (class 5, controller-side — date).** Header `:10` `date: 2026-09-22` vs SOURCE.md "Translation date: 2026-09-23" and `coverage.jsonl` `date: 2026-09-23` (authoring commit `6697c680e` is 2026-09-23 13:03). Verified cause: generator constant `.zcode/workflow-drafts/w1-authoring.dwf.ts:10` (`const DATE = "2026-09-22"`), mandated verbatim in the header tokens. The lane disclosed the discrepancy in LIMITATIONS ("Header date 2026-09-22 as the ask specifies, though authored 2026-09-23") — honest compliance with a controller-side inconsistency. Same adjudication as O-1: controller reconciliation, wave-wide.

**Observation O-3 (class 1/4 adjacent, non-blocking — boundary-typing clarification).** The artifact (`.abas:44-48`) and LIMITATIONS bullet 4 state "the source's Finite destructuring rejects an open lower bound (index.pebble:49-52)". That sentence faithfully restates the source's own comment, whose gloss equates "open" with `-inf` ("a tx with `-inf` as its lower bound proves nothing"). I verified pebble's actual typing in the pinned snapshot (`packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts:220-234`): `ExtendedInteger` is `NegInf {} | Finite { n: int } | PosInf {}`, and inclusivity is a **separate** field (`IntervalBoundary { boundary, isInclusive }`) that index.pebble never reads. So the source's destructure rejects only infinite bounds; a *finite exclusive* lower bound destructures to its raw `n` (no rejection), while LD-A3's `Ctx.ValidityStart` would yield `n + 1 ms` (Phase 8 :735-740). The true source-vs-locked deviation class is therefore a 1 ms effective-bound difference on finite exclusive bounds (as the sibling pascard lane pinned), not a rejection difference; infinite-bound rejection is identical on both sides. The lane had flagged precisely this as inferred-not-verified, the artifact never evaluates `ValidityStart` (unconditional REJECT arms), and LIMITATIONS already records the item as "moot under fail-closed" — zero behavioral consequence, honest disclosure, and LIMITATIONS.md is controller-owned text I may not edit. Recorded here so the controller can refine the wording at the integration gate; no artifact correction required, no revise round warranted.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.abas:66:1: [ABAS-E2101] TARGET requires a dotted target name
```

My reproduction (this review, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.abas:66:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit. Artifact line 66 is `TARGET PlutusV3` — the locked spelling (fixture :2; LD-A3 Phase 8 :717); the route demands the retired dotted pre-lock form (ABA-03 DON'T, FC00 `port.abas:2`), exactly the HARNESS.md surface-baseline caveat. `coverage.jsonl` row agrees (parse_exit 1, same diagnostic, `parse-rejected-route-prelock`, gate_verdict OK).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (§2 table — fixture, Phase 8 LD-A3/LD-A4, style-guide rule ids); the rejection stems solely from the sanctioned `TARGET PlutusV3` spelling, not from any unsanctioned construct. (b) The parse failure is reproduced by me and logged in VERIFICATION.md. The artifact qualifies for `accepted-pending-route`, re-verifiable at the wave integration gate.

---

## Checks run (all executed during this review, 2026-09-22/23 session)

1. `shasum -a 256` on artifact → `ed4de418…f59c` = ask/coverage value. PASS.
2. `shasum -a 256` on local corpus source → `8e1eee76…abf5` = corpus row/header value. PASS.
3. `shasum -a 256` on `test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…49d9` = style-guide/campaign.lock.json digest; fixture read in full. PASS.
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md (full output in §6). PASS (as A5/A6 evidence).
5. `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources match the Phase 8 authority", exit 0. PASS.
6. Full reads: artifact (98 lines), index.pebble (105 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/adabasic.md` incl. v1.1 (ABA-01..ABA-24), REVIEW-RUBRIC.md, locked fixture, CU-017 `.abas` (header + full validator), FC00 `port.abas:1-12`, FC05 `port.abas:20-30`.
7. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, text-extracted): LD-A3 body :696-743 (TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM table, DIM rejection law, Ctx.Signers/IN, ValidityStart semantics :735-740), LD-A4 :745-762 (SELECT CASE REDEEMER supplemental example); arithmetic-instance scan of the AdaBasic section → none.
8. Ledgers, read-only (never written): `coverage.jsonl` CU-211×adabasic row (sha, lane, parse fields, gate_verdict, review "queued (W1 round 1)"); `units.jsonl` CU-211 row; `catalogue-map.jsonl` CC-0211 grep; `review-log.jsonl` (`grep -c CU-211` → 0; CU-017 r1 REVISE→r2 ACCEPT rows); `campaign.lock.json` fixture digest.
9. Work-order generator `.zcode/workflow-drafts/w1-authoring.dwf.ts:1-15,100-130` — DATE constant :10, laneId formula :106, verbatim header-token mandate.
10. `grep -rn VestingDatumV1 src/` → no schema product provides it (stand-in claim true); `grep -c REQUIRE` CU-017 `.abas` → 0; lane-header census over all corpus `.abas` (24× `w1-cc-NNNN-adabasic`); tab scan (none) and >80-char scan (only `:6`, 81, indivisible hash token).
11. Pebble pinned snapshot read-only: `preludeTypesSrc.ts:210-240` (ExtendedInteger/IntervalBoundary typing, O-3). No corpus code executed anywhere in this review.
12. Every source line citation in the artifact (index.pebble :34-39, :42, :45, :46, :49-52, :55-61, :64-73, :72-73, :81-101) checked against the source bytes. All accurate.

## Not checked / out of scope

- No `dune build`/`make` run (forbidden by the ask); the pre-existing `_build/install/default/bin/adabasic` binary was used as-is — its staleness relative to current `src/` cannot be excluded without building, but its diagnostic matches the controller's 2026-09-23 gate run byte-for-byte, and a missing/stale executable did not occur.
- Sibling-language artifacts of CU-211 (.cabol/.clog/.karda/.pascard) — other reviewers' scope; consulted only where LIMITATIONS cross-references were needed to adjudicate the adabasic claims (pascard's preludeTypesSrc pin, O-3).
- The lane's internal process ("Provenance verified by lane: yes") — unobservable; underlying facts independently verified instead.
- The translator's self-report — not in the repo; not requested or reconstructed (bias control).
- Pebble compiler semantics beyond the pinned type declarations — corpus code was never executed.
- Off-chain driver constr tags — irrelevant to this artifact (the locked surface embeds no tags; unlike the cabol sibling, nothing to ground).
- Wave-level STATUS.md reconciliation state — controller-owned; not read for this verdict beyond the S-9 precedent in pilot-t17.

## Findings

- Blocking findings: **none** in all six classes.
- Observations (controller-side, no artifact edit, no revise round): **O-1** lane-id header vs coverage.jsonl mismatch (work-order-mandated, wave-systemic, S-9-parked); **O-2** header date vs authoring date (work-order-mandated, lane-disclosed); **O-3** boundary-deviation wording refinement (pebble `Finite` accepts finite exclusive bounds raw; true deviation is the 1 ms LD-A3 offset; moot under fail-closed; LIMITATIONS is controller-owned).

## Disposition

ACCEPT → the controller may record CU-211×adabasic as **accepted-pending-route** (a6_confirmed = true; route rejection reproduced and logged per A5/A6), fill the header `reviewer` field per A11/A12, and carry O-1/O-2/O-3 into the W1 integration-gate reconciliation.
