# Senior review (W1 round 1) — CU-154-plutus-apps-use-case-vesting × cardalog

**VERDICT: ACCEPT** — **a6_confirmed: true**. Recordable by the controller as
**`accepted-pending-route`** (rubric §5 / checklist A6): every locked-surface form
the artifact uses is authority-sanctioned (§4), and the pre-lock route rejection is
reproduced byte-for-byte and logged (§5). Zero scored findings in all six rubric
classes. Two controller-side advisories (O-1 lane-token scheme, O-2 header date
token — both wave-uniform template drift, graded per the CU-017-cardalog F-5 /
CU-019-cardalog O-1 precedent: systemic, not an artifact defect, do not spend a
revise round) and two trivial documentation notes (N-1, N-2) are recorded in §9.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.clog`
- Artifact sha256 (verified this session, matches the ask, the header-adjacent coverage row, and `coverage.jsonl` `"artifact_sha256"`):
  `154009d8eb6ed8ab0a5e27d9c1c52a384563e506374e27173e515cd6f6e52238`
- Review round: 1 of max 2 (rubric §4). `grep -c "CU-154" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `0`: no earlier round exists, so header `% reviewer: queued` (artifact:12) is the **correct** token per the ask and CLG-19.1 (never self-filled; filled only by the controller after ACCEPT).

## 0. Reviewer identity and bias control

- Reviewer model: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; review date 2026-09-22 (campaign identity per the dispatching ask); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (plan T-14/T-21).
- Reviewer is **not** the author (plan I-6/L-5). The lane's self-report is not in the repo and was **not** requested or reconstructed (bias control, plan §9). `SOURCE.md` and `LIMITATIONS.md` (including the "Lane uncertainties" paragraphs) were treated as controller-assembled claims: every testable claim was audited against the artifact, the source, the authorities, and my own command runs (§8); none was credited as proof.
- Writes this session: only this `REVIEW.md` and the sibling `SHA256SUMS`. No ledger, artifact, source, example, or `src/`/`test/` file was modified; corpus root opened read-only; no corpus code executed; no `dune build`/`make` run.

## 1. Materials and hash verification (all shasum -a 256, this session)

| File | sha256 | Expected | Result |
|---|---|---|---|
| artifact `.clog` | `154009d8…e52238` | ask + `coverage.jsonl` CU-154 cardalog row | ✓ match |
| source `Vesting.hs` (corpus pin `dbafa0ffdc1b`) | `fd3fe01e…709577` | ask + header:6 + SOURCE.md:9 + `units.jsonl` `"source_sha256"` | ✓ match |
| locked fixture `test/family/locked_fc01/family_vesting_claim.clog` | `a806be07…e22ff5` | `sections/cardalog.md:7-8` record | ✓ match |

Source read **in full** (235 lines) at
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs`.
Artifact read in full (158 lines; 125 `%` lines + directive/clause block 111-158). `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` read in full. Style authorities read in full: `sections/cardalog.md` (v1.1, CLG-01..CLG-19), the locked fixture, Phase 8 authority CardaLog sections (extracted text, LD-D1–LD-D4 + coverage rows), `REVIEW-RUBRIC.md`, `HARNESS.md`; pre-lock idiom comparators `examples/family/contracts/FC01-vesting/cardalog/claim.clog` and `FC05-vault-claim-cancel/cardalog/dispatch.clog`; accepted pilot cells CU-019/CU-017/CU-148 `.clog` + their r1/r2 review dossiers; W1 sibling CU-144 `.clog` (read for the artifact's own cross-references only — its verdict is another reviewer's).

## 2. Class 5 — License/provenance (blocking): **PASS** (advisories O-1/O-2)

A1 header block (artifact:1-12), campaign order, each value independently checked:

| Token | Value | Verification |
|---|---|---|
| `unit-id` (1) | `CU-154-plutus-apps-use-case-vesting` | directory + `units.jsonl` `"unit_id"` ✓ |
| `corpus-row` (2) | `CC-0154` | `units.jsonl` `"contract_id": "CC-0154"`, row 154 ✓ |
| `source-repo` (3) | `IntersectMBO/plutus-apps` | corpus checkout path + `units.jsonl` ✓ |
| `source-commit` (4) | `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` | checkout dir `dbafa0ffdc1b` + `units.jsonl` ✓ |
| `source-path` (5) | `plutus-use-cases/src/Plutus/Contracts/Vesting.hs` | file exists at that path, read in full ✓ |
| `source-sha256` (6) | `fd3fe01e…709577` | my `shasum -a 256` on the file ✓ (byte match) |
| `license` (7) | `Apache-2.0` | `units.jsonl` `"license": "Apache-2.0"`; repo `LICENSE` head = "Apache License / Version 2.0, January 2004" ✓; no GPL/AGPL lineage (A8 ✓) |
| `purpose` (8) | `spending` | source: `validate` is a `V2.TypedValidator` spending validator (`Scripts.mkUntypedValidator` wrap, :152-157; paid via `mustPayToTheScriptWithDatumInTx` :183-184/:192; spent via `spendUtxosFromTheScript` :224) ✓ |
| `base-commit` (9) | `2c2700dc…` | ask + `coverage.jsonl` `"baseline_pin"` ✓ |
| `date` (10) | `2026-09-22` | see O-2 (SOURCE.md:12 and coverage say 2026-09-23; wave-uniform) |
| `lane` (11) | `w1-cc-0154-cardalog` | see O-1 (`coverage.jsonl` says `w1-cu-154-cardalog`; wave-uniform) |
| `reviewer` (12) | `queued` | correct for round 1 (review-log has 0 CU-154 rows; CLG-19.1) ✓ |

Comment form: percent-only (CLG-01 ✓; no `/*`, `#`, or q-style markers — mechanical grep, §10 check 6). Era shell: source is Plutus **V2** (`import Plutus.V2.Ledger.Api`, source:49-50) rendered on the V3-only locked surface (`:- plutus(v3).`, `cardano_plutus_v3`); this is the surface-forced campaign convention with accepted pilot precedent — CU-148 (same repo, same pin, PubKey.hs also V2: its :33-35) was rendered in the identical V3 shell and **ACCEPT**ed at pilot r1 with no era note required (`reviews/pilot-r1/CU-148-…-cardalog/REVIEW.md:3`). Not a finding.

## 3. Class 1 — Fidelity (blocking): **PASS**

Full trace of the source's on-chain policy (line numbers are `Vesting.hs`, verified against the pinned file this session):

| Source element | Artifact rendering | Verdict |
|---|---|---|
| `validate` acceptance = `remainingActual Value.geq remainingExpected && txSignedBy` (:130-147; geq :140, signer :145) | entry body `owner_signed(TxInfo), unvested_value_preserved(TxInfo).` (artifact:157-158) — both conjuncts present, conjunction order acceptance-neutral | ✓ both conjuncts traceable |
| conjunct 1: `valueLockedBy txInfo (ownHash ctx)` (:134) `geq` `remainingFrom t1 + remainingFrom t2` (:136-138) | carried by `unvested_value_preserved/1`, declared :137-139, **no clauses** → entry matches no admissible context; inexpressibility recorded three ways (no tx-output/own-address relation; no Value type/`geq`/`+`/`-`/`zero`; no Value literal) in LIMITATIONS:36 and header:53-61 | ✓ recorded gap, never silent (CLG-15/CLG-17) |
| conjunct 2: `txSignedBy txInfo (unPaymentPubKeyHash vestingOwner)` (:145) | `owner_signed/1` :141-143 = imported `tx_signer(TxInfo, Owner)` + `vesting_owner(Owner)` (CLG-06 spelling, LOCK:18 shape) | ✓ translated in full |
| `vestingOwner` validator parameter (:93-97, applied :152-155) | deployment relation `vesting_owner/1` declared :122-124, clauseless, no key literal fabricated (CLG-19.3 disclosed-placeholder alternative; datum relocation declined with policy-change rationale — source datum is `()` and never read, :79-81/:132) | ✓ sanctioned disposition, recorded (LIMITATIONS:38) |
| tranche parameters (dates `POSIXTime` + amounts `Value`, :84-99) | no call site — they feed **only** the gapped conjunct (verified: `vestingTranche1/2` used only at :104-105 off-chain and :136-138); CU-019 marker-policy precedent (its header:29-31) | ✓ recorded gap (LIMITATIONS:39, header:47-51) |
| `availableFrom`/`remainingFrom`/`Interval.from d contains range` semantics (:107-116, :124-128) | mapping recorded, **not coded**: `tx_validity_start/2` + `From >= TrancheDate` (CLG-16 `>=` family), with pinned evidence — I re-derived it from the corpus pin `IntersectMBO/plutus@c3077e3665ff` `plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs`: `from` = :355-356 (`Interval (lowerBound s) (UpperBound PosInf True)`), `lowerBound` closed = :298-299, `contains` = :402-410 with `l1 <= l2 && h2 <= h1` at :410 and empty-contained guard at :404, `Ord (LowerBound)` via `inclusiveLowerBound` = :277-279, closed `t -> t` = :228 / open finite `t -> t+1` = :230. **Every cited line matches exactly.** `from d contains range` ⇔ `d ≤` effective lower bound ⇔ the LD-D1/CLG-16 normalization of `tx_validity_start/2` — the header's mapping claim is correct | ✓ recorded, verified against the pin |
| decision NOT to code a time goal (header:77-81) | sound: the source states no independent time conjunct; time enters only inside the value comparison. A coded `From >= Date` gate would reject source-accepted early spends that leave enough value locked (both-dates gate) and, on a first-date gate, accept between-dates drains the source rejects (:136-140). Coding it would invent policy in both directions | ✓ correct judgment (phrasing nit N-2) |
| datum `()` / redeemer `()`, both ignored (:79-81, :132) | `_Datum`/`_Redeemer` named ignores (artifact:153-154), schema still checks the positions (LD-D1); accepted precedent: CU-019 `_OwnDatum` (its r1 review §sanction table, ruled fidelity-required for ignored datums) and CU-148 `_Datum` (r1 ACCEPT) | ✓ |
| purpose: spending only; any other purpose = ordinary clause failure of the `spending_script` head (CLG-03/LD-D1) | head :150-156 is `spending_script(_TxOutRef, _Datum)` — purpose structural, **not swapped** (A9 ✓) | ✓ |
| edge deviations of the recorded mapping (infinite/malformed lower bound fails the relation where the source could still accept a full re-lock; empty range contained per Interval.hs:404 vs no emptiness notion) | LIMITATIONS:41 + header:73-77 — both verified against the pin (:404 guard read directly); immaterial under the reject-all entry; direction disclosed | ✓ honest, recorded |
| off-chain PAB half: endpoint schema :73-75, contract loop :173-181, `availableAt`/`InsufficientFundsError` :118-122/:213-218, builders :183-194/:198-234, address helper :159-160, error type :162-171, `mustValidateInTimeRange` :226, `mustBeSignedBy` :227 | untranslated by design; every cited line range verified correct against the source this session | ✓ recorded (header:97-105, LIMITATIONS:42) |

No policy-bearing literal exists in the source (all keys/dates/amounts are parameters); nothing fabricated. Posture: CLG-17 rung (b) fail-closed, correctly taken — accepting on the surviving signer conjunct alone would authorize withdrawing unvested funds (the unverified state transition the contract exists to prevent), which is exactly CLG-17(b)'s condition; the CU-144 parameter-starved distinction (deployment facts **cannot** complete this policy because the comparison itself has no surface spelling) is accurate against CU-144's own header:34-37. **Net acceptance relation stated** in both LIMITATIONS:37 and header:93-95 ("stronger than the source — every context is rejected"): verified — the entry's second goal has no clauses, so the entry has zero solutions; a strict (empty) subset of the source's acceptance; no widening witness exists.

## 4. Class 2 — Surface legality (blocking): **PASS** (A3 by sanction, not by route)

Functor/form inventory of the code section (artifact:111-158), each mapped to its sanction:

| Form | Sanction |
|---|---|
| `:- module(cu154_plutus_apps_use_case_vesting, [vesting_spend/1]).` (:111) | LOCK:1 shape; module name = unit snake id (CLG-02/CLG-14; CU-019/CU-148/CU-144 identical scheme) |
| `:- use_module(cardano_plutus_v3).` (:112) | LOCK:2; **no datum module imported** — source defines no datum schema (header:37-38); accepted precedent CU-148 (its :61-66, `()` datum, r1 ACCEPT). Not a CLG-02 "dropped directive": there is no datum module to import, and inventing one would be an A7 pseudo-import |
| `:- plutus(v3).` / `:- export_validator(vesting_spend/1).` (:114-115) | LOCK:5-6 (CLG-03) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:116) | LOCK:7 verbatim; bound is used (tx_signer/2 walked at :142) → not unused/duplicate/contradictory (LD-D2); structural, no numeric cap invented (CLG-13) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` × 3 (:122-139) | LD-D3 authority-sanctioned supplemental (Phase 8 extract: "Use Prolog-shaped directives… in and out… det, semidet, multi, nondet"); vocabulary published in `src/cardalog/syntax.mli:23-36` (`type_name = Integer | String | Named`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet`); type atoms `payment_key_hash`/`tx_info` are LD-D3's own example atoms; CLG-12-mandated LIMITATIONS note **present** (LIMITATIONS:43 — the exact note whose absence forced CU-019 r1 to REVISE) |
| modes/determinisms: `vesting_owner/1` in/semidet; `owner_signed/1` tx_info in/semidet; `unvested_value_preserved/1` tx_info in/semidet | LD-D3 "A signer test consumes a key, so it is in and semidet" ✓; semidet with zero clauses is consistent (at most one solution — CU-019 r1 ruling: "semidet with zero clauses is consistent"); no local re-declaration of imported relations or the exported entry (LD-D3/CLG-12) ✓ |
| clauseless declared predicates (`vesting_owner/1`, `unvested_value_preserved/1`) | ordinary Prolog within the authority form list; "no rule requires a declared predicate to have clauses" (CU-019 r1 sanction table, upheld at r2 ACCEPT); CLG-17(b) rejection path = ordinary clause failure (CLG-03/LD-D1); reject-all precedent CU-017 (r2 ACCEPT) |
| nested head `vesting_spend(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum)))` (:150-156) | LOCK:10-17 structure; arities context 0/3, Spending 1/2 (LD-D1); `_Datum` at the Maybe slot = composition of LOCK-attested forms (schema constructor + CLG-05 named underscore), accepted at CU-019 r1 (`_OwnDatum`, "fidelity-required" for source-ignored datums) and CU-148 (`_Datum`) |
| named underscores `_Redeemer`, `_TxOutRef`, `_Datum` — each once, never rebound; datum/redeemer not policy-bearing (source ignores both) | CLG-05, LD-D1 ✓ |
| bodies: conjunction only, mode-safe order (`tx_signer/2` grounds `Owner` before in-mode `vesting_owner/1` consumes it — key-first order would be an LD-D3 unbound-input violation for a clauseless in-mode relation, CU-019 r1 guard); no arithmetic → CLG-07 grounding vacuous | LOCK:18 shape, CLG-06, LD-D3 ✓ |

No banned forms: mechanical grep for `->`, `;`, `!`, `once/1`, `findall`, `forall`, `bagof`, `setof`, `\+`, `not(`, `assert`, `retract`, `call(`, `=..`, `/* */`, `#`, host-language `import/include/uses/purpose` directives → **no matches** in the code section (§10 check 6). No embedded UPLC, no pseudo-imports, no cross-language leakage (A7). No invented syntax to close the recorded gaps (CLG-15). **Route behavior was not used as the legality test** — the route at the base commit speaks the pre-lock surface (HARNESS.md baseline: the locked fixture itself fails `check` exit 1 with `invalid character '['`).

## 5. Class 6 — Parse evidence (blocking): **PASS** (reproduced byte-for-byte)

My own run this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.clog:111:47-111:47: invalid character '['
$ echo EXIT → 1
```

- Exit **1**; diagnostic **identical, byte-for-byte**, to `VERIFICATION.md:28` (command `dune exec cardalog -- check <artifact>` via `_build/install/default/bin/cardalog`, exit 1, state `parse-rejected-route-prelock`) and to the `coverage.jsonl` CU-154 cardalog row (`"parse_exit": 1`, `"parse_state": "parse-rejected-route-prelock"`, same diagnostic).
- Diagnostic span verified meaningful: artifact line 111 is `:- module(cu154_plutus_apps_use_case_vesting, [vesting_spend/1]).` and column 47 is the `[` of the export list — the same token class the route rejects in the locked fixture at `1:33` (HARNESS.md baseline 2026-09-22). The failure stems **only** from locked-surface forms, all sanctioned (§4) → this is A6 evidence, not a defect.
- The executable ran from the existing `_build/install` tree (no build performed — forbidden by the ask); it reported no missing/stale-executable condition and reproduced the controller-recorded baseline diagnostic exactly.

## 6. A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture, the Phase 8 authority (LD-D1–LD-D4), the style guide (CLG-01..CLG-19), or an accepted pilot precedent ruled on in prior review dossiers (CU-019 r1→r2 ACCEPT: clauseless declared predicate, `_OwnDatum` slot, LD-D3 vocabulary; CU-148 r1 ACCEPT: no-datum-module shell for `()`-datum sources, `_Datum`; CU-017 r2 ACCEPT: reject-all posture) — full table §4. (b) The parse failure is reproduced by me and logged in `VERIFICATION.md` (§5). Per rubric §5 the artifact qualifies as **`accepted-pending-route`**; it must not be weakened to satisfy the pre-lock route.

## 7. Class 3 — Idiomaticity (quality): **PASS**

Reads like the locked fixture extended by the accepted pilot cells: provenance-then-directives skeleton in LOCK order (§4); fixture's own head comment reused verbatim ("The head exposes the complete outer V3 path used by this validator", artifact:145 = LOCK:9); rationale comments one `%` line each, citing rule ids and source lines (CLG-01); naming lowercase snake_case and policy-descriptive (`vesting_spend`, `owner_signed`, `unvested_value_preserved`, `vesting_owner` — CLG-14); predicate indicators in exports/directives; no name-driven semantics (entry via `export_validator/1` only). No pre-lock residue (`:- context/1`, `script/2`, `member/2`, Mercury `pred … is …` declarations — FC01 `claim.clog:2-9`, FC02 style) appears. No class-3 findings; no rewrite suggestions owed.

## 8. Class 4 — Honesty (blocking): **PASS**

Every testable claim in SOURCE.md/LIMITATIONS.md (cardalog sections) audited; none credited as proof:

| Claim | Audit result |
|---|---|
| LIMITATIONS:36 value-preservation inexpressible (no tx-output/own-address relation, no Value algebra, no Value literal) | ✓ CLG-15 gap table (tx_output/2 pre-lock FC05 only — verified `FC05-vault-claim-cancel/cardalog/dispatch.clog:11,22`; count/2, sum/3 pre-lock only; no Value type anywhere in LOCK or authority) |
| LIMITATIONS:37 fail-closed, entry accepts no context; net relation "stronger than the source" | ✓ clauseless callee → zero solutions (§3); CLG-17 net-relation sentence present in LIMITATIONS **and** header (the pilot-t17 F-2/S-2 requirement) |
| LIMITATIONS:38 CLG-19.3/CU-019/CU-144 disposition; clauseless `vesting_owner/1`; no fabricated key | ✓ artifact:122-124 has no facts and no `pkh/1` literal; CU-019 header:24-31 is the cited precedent |
| LIMITATIONS:39 tranche params have no call site (CU-019 marker precedent) | ✓ source uses verified (§3); CU-019 header:29-31 verified |
| LIMITATIONS:40 time-fence mapping recorded not coded; Interval.hs pin citations | ✓ all six cited line ranges re-derived exactly from the corpus pin (§3) |
| LIMITATIONS:41 edge deviations, immaterial under fail-closed | ✓ :404 empty-interval guard read directly; direction reasoning correct |
| LIMITATIONS:42 off-chain half untranslated; line refs | ✓ every range checked against the source |
| LIMITATIONS:43 LD-D3 forms supplemental/not fixture-attested; traversal_bound fixture-attested | ✓ LOCK has no directive declarations; LOCK:7 has the bound; CLG-12 note requirement satisfied |
| LIMITATIONS:44 route rejects locked surface at base; lane ran no compiler | ✓ HARNESS.md baseline; my run reproduces the controller-recorded diagnostic (§5) |
| LIMITATIONS:45 reviewer left `queued`, no self-acceptance | ✓ artifact:12; review-log has no CU-154 rows |
| LIMITATIONS:47 disclosed uncertainties (Interval re-export hop rests on the import chain; siblings not read) | ✓ honest and accurate: `find` over the plutus-apps checkout returns no `Ledger/Interval.hs`, and its `cabal.project` resolves plutus via CHaP index-states (no git pin) — the hop is genuinely unverifiable from the sparse checkout and is disclosed as such; the pinned-semantics citations themselves I verified directly |
| SOURCE.md cardalog section: artifact path, purpose spending, "Provenance verified by lane: yes" | ✓ path exists with the recorded hash; purpose verified from source; header values and file hash are correct — which is what the provenance claim asserts |
| SOURCE.md shared block: row/repo/pin/path/sha/license/base | ✓ all independently verified (§2) |

No overstated fidelity claim, no missing limitation, no fake verification data found. The unit consistently **understates** rather than overstates (reject-all disclosed as strictly stronger; deployment-fact insufficiency disclosed). REJECT triggers absent.

## 9. Findings

Scored findings: **none** in any of the six classes. Recorded for the controller (none is an artifact defect; none spends a revise round):

- **O-1 (class-5 advisory, controller-side, systemic — CU-017-cardalog F-5 / CU-019-cardalog O-1 precedent).** Artifact:11 `% lane: w1-cc-0154-cardalog` vs `coverage.jsonl` `"lane": "w1-cu-154-cardalog"`. Both identify the same (unit × language × wave) lane; the divergence is wave-uniform — all 25 `.clog` headers carry row-based ids (`w1-cc-NNNN-cardalog` ×16, `pilot-cc-NNNN-cardalog` ×9; grep census §10 check 9), as do the four CU-154 sibling-language headers (`w1-cc-0154-<lang>`). Note for the integration gate: CLG-19.2 (STYLE-GUIDE v1.1, committed **before** W1 authoring: `e7d9a30f7` 2026-09-23 09:12 +0900 vs authoring `6697c680e` 13:03 +0900) pins unit-based ids "matching coverage.jsonl" and retires row-based header ids, and STATUS.md item 2's reconciliation queue predates W1 — so the wave-integration reconciliation must now cover the W1 headers too (or the dispatch template that produced them).
- **O-2 (class-5 advisory, controller-side, systemic).** Artifact:10 `% date: 2026-09-22` vs SOURCE.md:12 "Translation date: 2026-09-23" and `coverage.jsonl` `"date": "2026-09-23"`. Wave-uniform (all CU-154 siblings and all W1 `.clog` headers say 2026-09-22) while the W1 timeline is entirely 2026-09-23 (selection `d22c4a3d6` 09:36 +0900, authoring `6697c680e` 13:03 +0900) — the token appears to be a dispatch-template date, not the authoring date. A1 requires the translation date to be present (it is); reconcile token ↔ ledger once, wave-wide, at the same integration gate as O-1.
- **N-1 (trivial documentation note).** Header:34 cites "ValidatorTypes lines 79-82"; the instance block is :79-81 (:82 is blank). Substance (datum and redeemer are both `()`, both ignored) verified at :80-81/:132. Comment-citation off-by-one; no scored class touched (T-17 S-8 granularity class).
- **N-2 (trivial documentation note).** Header:79-81's counterfactual — "`From >= Date` goals would both reject source-accepted early spends … and accept source-rejected drains after the dates" — is exactly right for a first-tranche-date gate (between-dates drain: source rejects per :136-140, gate accepts) and for the family of date gates generally; a hypothetical **both-dates** gate alone would only over-reject (post-`tranche2` date the source accepts every owner-signed spend, since `remainingExpected = 0`), never over-accept. The operative decision the sentence justifies — coding no time goal because the source states no independent time conjunct — is correct under every reading (§3). No correction required; recorded so a future revise lane does not "fix" the artifact on a misreading.

## 10. Checks run (this session, exact commands)

1. `shasum -a 256` on artifact + pinned `Vesting.hs` — both match the ask/ledgers (§1).
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` — matches the style-guide record `a806be07…`; fixture read in full.
3. Full reads: artifact (158 lines), `Vesting.hs` (235 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `sections/cardalog.md` (v1.1), REVIEW-RUBRIC.md, HARNESS.md (baseline + A6 sections), Phase 8 CardaLog actions (LD-D1–LD-D4, text-extracted from the HTML), CU-017/CU-019/CU-148/CU-144 `.clog`, FC01 `claim.clog`, FC05 `dispatch.clog` (grep :11,:22), pilot r1/r2 review dossiers for CU-019/CU-017/CU-148 (verdicts + sanction tables), pilot-t17 REVIEW.md (§4a/§8 S-1..S-9).
4. **Parse gate (the ask's named check):** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.clog` from `/Users/angerman/Projects/zw3rk/cabol` → exit 1, `CLOG-LC2-E-PARSE …111:47-111:47: invalid character '['` — byte-identical to VERIFICATION.md:28 (§5).
5. Interval pin: `sed -n` line windows 225-235 / 270-285 / 295-300 / 350-360 / 398-412 of the corpus-pinned `PlutusLedgerApi/V1/Interval.hs` (c3077e3665ff) — every header citation matches exactly (§3).
6. Banned-form mechanical grep over the artifact (`->`, `;`, `!`, `once/findall/forall/bagof/setof/\+/not(/assert/retract/call(=/..`, `/*`, `#`, `import/include(/uses(/purpose(`) → no matches outside `%` comments; UTF-8 plain text; file ends `…(TxInfo).\n`.
7. Functor census of the code section (`awk NR>=111 | grep -o` head forms) → the §4 inventory, complete.
8. Ledgers, read-only: `coverage.jsonl` CU-154 rows (lane id, artifact hash, parse state, `review: queued (W1 round 1)`), `units.jsonl` CC-0154 row (row id, license, sha, wave), `STATUS.md` items 2/… (lane-id reconciliation queue), `review-log.jsonl` (`grep -c CU-154` → 0). **No ledger written.**
9. Lane/date token censuses: `grep -h "^% lane:\|^% date:"` over all `.clog` artifacts (34 files: 25 `w1-cc-*`, 9 `pilot-cc-*`, all `date: 2026-09-22`) and over the four CU-154 sibling headers (same scheme/date).
10. Provenance cross-checks: plutus-apps `LICENSE` head (Apache 2.0); `find` for `Ledger/Interval.hs` in the plutus-apps checkout → absent (LIMITATIONS:47 hop disclosure accurate); `cabal.project` source-repository-packages → plutus not git-pinned there (CHaP index-states).
11. Commit timeline: `git log -1 --format="%ci %s"` for `e7d9a30f7` (v1.1), `d22c4a3d6` (W1 selection), `6697c680e` (W1 authoring) — basis for O-1/O-2.
12. `src/cardalog/syntax.mli:20-40` — published type/mode/determinism vocabulary for the LD-D3 forms.

## 11. Not checked / out of scope

- **No semantic evaluation.** `cardalog plan/compile/eval` not run; the locked checker/schema products do not exist at the base commit (CLG-15 last row; CU-019 r1 §"not run" precedent). Mode/determinism and schema-validation adjudications here are reading-derived against LD-D1–LD-D3, not executed — unresolvable at base by construction, and the unit says so.
- **No build.** Forbidden by the ask; the existing `_build/install/default/bin/cardalog` ran without a missing/stale-executable condition and reproduced the recorded baseline diagnostic. I did not independently verify the binary's build provenance against `2c2700dc`.
- The exact CHaP-resolved plutus version behind plutus-apps `dbafa0ffdc1b` is not obtainable from the sparse checkout; the Ledger.Interval→PlutusLedgerApi.V1.Interval hop rests on the import chain, as the lane itself disclosed (LIMITATIONS:47). The cited interval semantics are the stable V1 equations and were verified against the corpus pin.
- Sibling-language CU-154 artifacts (`.abas/.cabol/.karda/.pascard`), cross-language posture reconciliation (CLG-18 — controller-owned), the W1 selection record, and other units' reviews: out of scope for this per-artifact review. CU-144 `.clog` was read only where CU-154's own header cross-references it.
- No ledger, artifact, or example file was modified; no campaign write of any kind.

## 12. Verdict and controller actions (A11/A12)

**ACCEPT — record as `accepted-pending-route`** (a6_confirmed true; pre-lock route rejects, forms sanctioned, failure reproduced and logged). Controller: re-verify the artifact hash unchanged, fill artifact:12 `% reviewer:` with this review's identity, set the coverage row state/verdict, append this verdict to `review-log.jsonl`. Carry O-1/O-2 into the wave-integration ledger↔header reconciliation (STATUS.md item 2 scope, now including CLG-19.2's retirement of row-based ids and the date token). Revise rounds used: **0 of 2**.
