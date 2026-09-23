# Senior review (W1, round 1) — CU-211-pebble-linear-vesting × CardaLog

**VERDICT: REVISE** — one blocking finding (F-1, class 1 fidelity-documentation with
class-4 adjacency): the artifact's boundary-slack premise mischaracterizes the pinned
pebble source's open-lower-bound behavior, and the CLG-17 net-relation sentence lists
"open lower bounds at or after start" among the classes where the artifact is *stronger*
than the source, when under the pin's actual semantics — and under the artifact's own
adjacent disclosure — that class is *weaker* (fail-open by a 1 ms tick). The defect is
documentation-only: the clause (`.clog:120-140`) is faithful and needs no change; exact
corrections in §7. Not `REJECT`: nothing is fabricated — the parse record reproduced
byte-identically, every sha256 and every line citation I tested verified true this
session, and the artifact discloses the real accepting behavior two paragraphs above the
mislabel; the error is an inverted analytical label, repaired via a revise round per
rubric §2 (the pilot F-2 precedent for a false direction claim).

**a6_confirmed: true** — every locked-surface form the artifact uses is sanctioned by the
locked fixture / Phase 8 authority / style guide (§2 inventory), and the route parse
failure is reproduced and logged (§6): `_build/install/default/bin/cardalog check …` →
exit 1, `CLOG-LC2-E-PARSE: …clog:120:40-120:40: invalid character '['`, byte-identical to
the `VERIFICATION.md` record. Because the verdict is REVISE the artifact may **not** be
recorded accepted-pending-route now; the F-1 corrections touch only `%` comment text and
the LIMITATIONS.md cardalog bullet, so this A6 determination carries to the revised
artifact provided no locked-surface form changes.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog` — 140 lines (`wc -l`), sha256 `e92aff3c399e2c8e3217a8cbfc637065866699db67990b02e6933e723846bd0a` (my `shasum -a 256`, this session) = the hash the review mandate names = `artifact_sha256` in the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-211 clog row (read this session, read-only).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble` — read IN FULL (105 lines) and hashed this session: sha256 `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5` = the mandate's expected hash = artifact header :6 = SOURCE.md. Corpus read and hashed only; never executed.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` — all read in full; every testable claim re-verified (§4, §5, §6).
- **Review state:** HEAD `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` (`git rev-parse HEAD`); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (re-read from `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` this session) = artifact header :9 = mandate.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-22; W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author (plan I-6/L-5).
- Bias control: the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md/LIMITATIONS.md are controller-assembled from that self-report; every claim below was checked against the artifact, the corpus pin (including the pin's own prelude type sources and off-chain driver), the locked fixture, the Phase 8 authority, the style guide, or the ledgers — never credited on assertion.
- Format disclosure: I read the sibling reviewer dossier `reviews/w1-r1/CU-204-vesting-cardalog/` (verdict header, §8, SHA256SUMS) for dossier format and wave-wide NB consistency only. Every CU-211 finding here derives from my own audit; F-1 is pebble-specific and was derived from the pin's `preludeTypesSrc.ts`, not from any sibling review.
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign ledger, `src/`, `test/`, `examples/`, `Makefile`, FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, locked-surface-migration dossier, artifact, or companion file was created, modified, or staged. No `dune build`, no `make`; the parse gate ran the pre-existing `_build/install/default/bin/cardalog` binary. No branch switch; git used read-only (`rev-parse`, `status`).

## 1. Class 1 — Fidelity (blocking): code faithful; one documentation inversion → REVISE-grade finding F-1

Source (`index.pebble`, all 105 lines read) traced element-by-element:

| Source element | Source line(s) | Artifact counterpart / record | Verdict |
|---|---|---|---|
| `contract LinearVesting`, single `spend claim(amount: int)` | :32, :42 | single spending clause `linear_vesting_claim/1` (.clog:125, :130-140); header `% purpose: spending` (:8) | purpose preserved, never swapped (A9) |
| `state Vesting {beneficiary, start, end, total, claimed}` | :34-39 | head pattern `just(vesting(Beneficiary, Start, _End, _Total, _Claimed))` (.clog:135-136), source field order; schema typing claim (pkh + four ints, .clog:106-112) corroborated by the pin's own driver `offchain/vesting.ts:7` `Constr(0, [ beneficiary:B, start:I, end:I, total:I, claimed:I ])` | faithful; three unused fields are named ignores (CLG-05), schema positions still checked (LD-D1) |
| `assert tx.requiredSigners.includes( beneficiary )` | :45 | `tx_signer(TxInfo, Beneficiary)` (.clog:138) | faithful (CLG-06; fixture:18) |
| `assert amount > 0` | :46 | unexpressible (no redeemer-pattern head on the locked surface); recorded header :62-66 + LIMITATIONS cardalog bullet 1 | recorded gap, no silent simplification |
| `const Finite{ n: txEarliest } = tx.validityInterval.from.boundary` | :52 (comment :48-51) | `tx_validity_start(TxInfo, From)` (.clog:139); infinite/malformed → relation failure with no sentinel (header :42-44; Phase 8 LD-D1 text extracted this session: "fails for an infinite or malformed lower bound and supplies no sentinel") | faithful for infinite bounds; the finite-open-bound documentation is inverted — **F-1** below |
| `vested(t)` clamp + truncating division | :55-59 (comment :28-30) | unexpressible: no `*`, `/`, or infix `-` in any canonical FC or corpus `.clog` (my census this session; the only infix arithmetic anywhere is CU-039 `.clog:178` `From > WaitTime + LockTime.` — exactly as header :69-70 claims); replaced by the derived strict gate `From > Start` (.clog:140) | recorded gap + derived necessary condition (soundness verified below) |
| `assert amount <= vested - claimed` | :61 | unexpressible (needs redeemer payload + arithmetic); recorded header :66-68, LIMITATIONS bullet 3; weaker post-start class disclosed header :94-99 | recorded |
| own-input find by `spendingRef`, `lockedNow` | :64-66 | unexpressible (no input relation attested; `tx_output/2` outputs-only pre-lock — CLG-11); recorded header :71-73, LIMITATIONS bullet 4 | recorded |
| exactly-one-script-input guard by payment credential (double satisfaction) | :68-73 | unexpressible (input enumeration + counting); recorded header :73-75, LIMITATIONS bullet 5 | recorded |
| `remaining = lockedNow - amount` | :75 | recorded header :76-77, LIMITATIONS bullet 6 | recorded |
| continuation legs: output find at own address, `lovelaces() >= remaining`, `InlineDatum` decode, five field equalities incl. `c2 == claimed + amount`, single-output count | :81-101 (:82-83, :85-92, :94-98, :101) | recorded header :77-82, LIMITATIONS bullet 6; the `claimed + amount` invariant claim verified against source :98 and driver `vesting.ts:112` (`vestingDatum({ ...s, claimed: s.claimed + amount })`) | recorded |
| leading comment block = documentation, not policy | :1-30 | header :117-118 | exact |

Every source-line citation in the artifact header was checked against `index.pebble` this
session; all are exact (:28-30, :34-39, :42-43, :45, :46, :49-52, :55-59, :61, :64-66,
:68-73, :75, :81-101, :82-83, :85-98, :98, :101, :1-30).

**Soundness of the derived gate (verified by me, not credited):** source acceptance
requires `amount >= 1 ∧ amount <= vested(t) − claimed` ⇒ `vested(t) >= 1` ⇒ (with
`claimed >= 0`) `elapsed > 0` ⇒ raw lower bound `> start`. The artifact's `From > Start`
over `tx_validity_start/2` (From = effective bound: closed t ↦ t, open L ↦ L+1 — Phase 8
LD-D1) accepts a superset of that class for both closed and finite-open bounds, so it
never over-rejects a source-accepting tx except the disclosed anomalous `claimed < 0`
deployment corner (source can accept at t ≤ start; artifact rejects — correctly labeled
*stronger*, header :56-59 and :100-101 first item). The `claimed >= 0` invariant is
corroborated by source :39 ("lovelace already withdrawn") and the continuation equality
:98 (with :46 `amount > 0`, claimed only rises), and the violating corner is disclosed
rather than assumed away. Posture = CLG-17 rung (a), derivation follows the cited twin
CU-042 (`.clog:33-45` — cited span verified exact: paragraph begins :33 "Derived strict
time gate", ends :45 "…rejects every t <= startTimestamp.").

**F-1 (blocking; class-1 fidelity documentation, honesty-adjacent; repairable → REVISE):**

The pin's own prelude encodes `ExtendedInteger = NegInf{} | Finite{n: int} | PosInf{}` and
`IntervalBoundary { boundary: ExtendedInteger, isInclusive: boolean }`
(`repositories/HarmonicLabs/pebble/9f1ee2edb7d8/packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts:220-228`,
read this session). The source destructures only `.boundary` (index.pebble:52): it rejects
±Inf bounds but **accepts a finite exclusive lower bound and reads the raw `n`, ignoring
the sibling `isInclusive`** (the source's own comment :49-51 uses "open lower bound"
loosely for `-inf`). Consequences:

1. Header :88-89 — "the source's Finite destructure rejects every open bound (source line 52)" — is false for finite exclusive bounds, which are exactly the class ("an open bound L >= Start", finite L) the same sentence contrasts against. The identical premise appears in LIMITATIONS.md cardalog bullet :44.
2. Header :100-102 — "Stronger on two classes the source can accept: the negative-claimed deployment-datum corner above, and open lower bounds at or after start" — is direction-inverted under **either** reading. Under the pin's semantics: the source can accept open L > start (raw-bound math), and the artifact accepts every open L ≥ Start (From = L+1 > Start) — a superset, i.e. *weaker*; they diverge exactly at open L = Start, where the source computes vested(Start) = 0 and rejects while the artifact accepts (fail-open 1 ms tick). Under the header's own (incorrect) premise: the source accepts no open bounds at all, and the artifact accepting them is again *weaker*, never stronger — and "classes the source can accept" would be vacuous. The sentence also contradicts the artifact's own boundary-slack disclosure (:89-90 "an open bound L >= Start passes here with From = L + 1") and the twin CU-042's correct accepted spelling (CU-042 `.clog:83-88`: "a raw open bound at exactly startTimestamp would pass here while the source's t = startTimestamp computes linearVesting 0 — the same 1 ms boundary-slack class"; CU-042's net sentence `.clog:71-79` keeps the stronger list to the pre-start surplus corner only).
3. The overall verdict "neither weaker nor stronger" (:94-95) survives correction — weaker: the post-start cap class **plus** the 1 ms open-bound tick; stronger: the negative-claimed corner — so the repair is documentation-only.

Exact corrections: §7 (F-1a/b/c).

## 2. Class 2 — Surface legality (blocking): PASS

Form inventory; A3 judged by sanction, not by route acceptance (mandate):

| Artifact form | Line(s) | Sanction |
|---|---|---|
| `%` line comments only (no `/*…*/`, `#`, q-style) | :1-118, :128-129 | CLG-01; fixture:9 |
| `:- module(cu211_pebble_linear_vesting, [linear_vesting_claim/1]).` | :120 | fixture:1; CLG-02 (unit lowercase-snake module name) |
| `:- use_module(cardano_plutus_v3).` | :121 | fixture:2; CLG-02 |
| `:- use_module(vesting_v1).` | :122 | fixture:3 pattern (per-contract datum module); CLG-02; sibling convention CU-112 `vesting_params_v1` (CU-112 `.clog:76`), CU-042 `vesting_config_v1`; fictional-module status disclosed (header :112-114, LIMITATIONS :45; CLG-15 product-schema row → A6 pending-route) |
| `:- plutus(v3).` / `:- export_validator(linear_vesting_claim/1).` | :124-125 | fixture:4-6; CLG-03 |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` | :126 | fixture:7 verbatim; CLG-13 |
| head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vesting(…5 fields…))))` | :130-137 | fixture:10-17; CLG-03/CLG-04 (purpose structural in head; deep pattern; ignored positions schema-checked) |
| named ignores `_Redeemer, _TxOutRef, _End, _Total, _Claimed` | :133-136 | CLG-05 (each used exactly once; the fields feed only recorded-gap legs, header :82-84) |
| `tx_signer(TxInfo, Beneficiary),` | :138 | fixture:18; CLG-06 |
| `tx_validity_start(TxInfo, From),` | :139 | fixture:19; CLG-07 |
| `From > Start.` | :140 | CLG-16 strict spelling ("`From > …` over `tx_validity_start/2`", CU-041 `.clog:92-93` r1/r2 ACCEPT — lines verified); one comparison, both sides ground after the relation call (CLG-07) |

No invented syntax; no cross-language leakage; no pseudo-imports; no embedded UPLC (A7 ✓).
Route behavior is not the legality test: the exit-1 diagnostic lands on the `[` of the
locked module export list at :120:40 — the same rejection class as the locked fixture's
own baseline (`HARNESS.md:74`: cardalog `check` — exit 1, `CLOG-LC2-E-PARSE … 1:33 invalid
character '['`; style-guide read-first item 1).

## 3. Class 3 — Idiomaticity (quality): PASS (nits non-blocking)

Reads as the accepted twin's family idiom: header architecture identical to CU-042
(provenance block → contract summary → expressible subset in source order → derived gate →
capability gaps → net relation → slack → datum-module/A6 note); directive skeleton and
clause layout replicate the locked fixture; naming per CLG-14 (lowercase snake predicates
and module, meaning-carrying uppercase variables, `name/arity` indicators). Every
cross-artifact citation I spot-checked is exact: CU-042 `.clog:33-45` (derivation), CU-041
`.clog:92-93` (strict spelling), CU-039 `.clog:178` (sole infix arithmetic — my
independent census over `examples/family/contracts/FC0*/cardalog/*.clog` and every
`examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` confirms the claim), CU-112
`.clog:58-60` + CU-204 `.clog:29,39` (1 ms slack class), CU-041 `.clog:49` + CU-112
`.clog:33-34` + CU-042 header (key-hash typing convention).

Nits (no rewrite demanded): (i) reviewer-field parenthetical "; you never self-accept"
(:12) diverges cosmetically from the sibling "(a senior review is pending)" (CU-042:12);
(ii) datum-module name `vesting_v1` follows the `<datum-type>_v1` convention (source state
type `Vesting`) while CU-041/CU-204 reuse the fixture name `vesting_datum_v1` — already
flagged by the lane ("controller may reconcile naming across the family", LIMITATIONS :48).

## 4. Class 4 — Honesty (blocking): PASS (F-1 scored under §1; not REJECT-grade)

Claims audited this session (none credited on assertion): artifact sha256 = mandate =
coverage row; source sha256 = mandate = header :6 = SOURCE.md; locked-fixture sha256
`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` = style-guide record =
campaign.lock.json digest; Phase 8 HTML sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
= campaign.lock.json `phase8_authority_digest`; every header source-line citation exact;
every precedent citation exact (§3); VERIFICATION.md cardalog record byte-identical to my
reproduction (§6); coverage.jsonl CU-211 clog row consistent (artifact_sha256, parse_exit 1,
parse_state `parse-rejected-route-prelock`, diagnostic, baseline_pin, review `queued (W1
round 1)`); arithmetic-unattested claim true by independent census; LD-D1
`tx_validity_start/2` semantics quotation exact (Phase 8 text extracted); driver
corroboration exact (`vesting.ts:7,36,61,112`). LIMITATIONS.md exists, is substantive,
states the net relation and posture choice per CLG-17's sentence law, and discloses the
naming/lane/date conventions (A10 ✓). The only untrue claims found are the F-1
premise/direction pair — contradicted by the artifact's own adjacent disclosure
(:89-90) and by the pin's type sources; that is an analysis mislabel, not fabricated or
fake verification data → REVISE per rubric §2 (pilot F-2 precedent: a false direction
claim corrected through a revise round, not rejection).

## 5. Class 5 — License/provenance (blocking): PASS (NB-1/NB-2 wave-wide notes)

A1 fields complete and correct (:1-12): unit-id; corpus row CC-0211; repo
HarmonicLabs/pebble; pinned commit `9f1ee2edb7d8a9e12093146bf0757118ac957ae1` (= the
snapshot directory name in the corpus pin); source path; source sha256 (verified); license
**Apache-2.0** — W1-selection.md:70 row 15 and the pin's own `LICENSE` file ("Apache
License Version 2.0", read this session); A8 ✓ (no GPL/AGPL). Base commit =
campaign.lock.json `campaign_base_commit`. Purpose `spending` = source `spend` (A9 ✓).
Reviewer field reads `queued` — correct for round 1 (mandate; CLG-19.1); no earlier review
round exists for this unit×language (dossier directory absent before this session).
- **NB-1 (wave-wide):** header lane `w1-cc-0211-cardalog` (:11) vs coverage.jsonl `"lane": "w1-cu-211-cardalog"` and CLG-19.2's unit-based id "matching coverage.jsonl". Same work-order-issued shape as every W1 sibling I checked (CU-204 header `w1-cc-0204-cardalog` vs coverage `w1-cu-204-cardalog`; CU-042 header `w1-cc-0042-cardalog`); disclosed by the lane (LIMITATIONS :46). The field is present and unambiguously traceable (wave W1, row CC-0211/unit CU-211, cardalog); class 5 judged PASS — a per-artifact fix would make this artifact the inconsistent one. Controller should reconcile wave-wide.
- **NB-2 (wave-wide):** header date `2026-09-22` (:10) vs SOURCE.md "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"`; disclosed (LIMITATIONS :46 — "taken verbatim from the work order"). Same split as the CU-204 sibling review records; neither value fabricated; controller bookkeeping.

## 6. Class 6 — Parse evidence (blocking): PASS — reproduced this session

VERIFICATION.md cardalog section (read in full): command `dune exec cardalog -- check
<artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE:
examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog:120:40-120:40:
invalid character '['`.

My reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog:120:40-120:40: invalid character '['
EXIT=1
```

Byte-identical to the recorded diagnostic. The span :120:40 is the `[` of the locked
module export list — the pre-lock route rejecting the locked fixture surface (the fixture
itself baselines the same rejection class, HARNESS.md:74), not an artifact defect (A5 ✓;
A6: reproduced + logged ✓). The binary pre-existed; no build was performed (mandate).

## 7. Blocking finding — exact corrections for the revise lane (documentation-only; clause :120-140 unchanged)

- **F-1a.** Artifact `.clog` :86-92 (boundary-slack paragraph): replace the premise "the source's Finite destructure rejects every open bound (source line 52)" with the pinned source's actual semantics — the destructure rejects **infinite** (NegInf/PosInf) bounds; for a **finite** lower bound it reads the raw `n` and ignores the sibling `isInclusive` (index.pebble:52 with the pin's `preludeTypesSrc.ts:220-228` `ExtendedInteger`/`IntervalBoundary`). Keep the (correct) consequence: a finite open bound L ≥ Start passes here with From = L + 1 while the source gates on vested(L) and rejects at L = Start (vested 0) — the CU-112/CU-204 1 ms **fail-open** slack class; infinite bounds are rejected on both sides (relation fails with no sentinel, LD-D1), as the artifact's own :42-44 already states exactly. CU-042 `.clog:83-88` is the accepted spelling to mirror.
- **F-1b.** Artifact `.clog` :100-102 (net relation): strike ", and open lower bounds at or after start" from the stronger list — the only stronger-than-source class is the negative-claimed deployment-datum corner. Reword to e.g. "Stronger on one class the source can accept: the negative-claimed deployment-datum corner above." and move the open-bound tick to the weaker side (e.g. append to the weaker sentence ":94-99 … and, by a 1 ms tick, finite open lower bounds at exactly start (boundary-slack paragraph)"). "Neither weaker nor stronger" (:94-95) stays valid as-is.
- **F-1c.** LIMITATIONS.md cardalog bullet :44 (controller-assembled file; revise lane/controller applies): same premise correction — the source's Finite destructure rejects infinite bounds and reads a finite open bound raw, ignoring `isInclusive` (line 52; pin `preludeTypesSrc.ts:220-228`), gating on vested(L). The consequence clause ("tx_validity_start/2 normalizes open L to L+1, so open bounds >= start pass here — the CU-112/CU-204 1 ms slack class") stays valid; bullet :43 (stronger on negative-claimed) is already correct and stays.

## 8. Non-blocking notes (controller reconciliation; not revise material)

- **NB-1** — lane-id shape, wave-wide, lane-disclosed (§5).
- **NB-2** — header-date vs SOURCE.md/coverage date bookkeeping, wave-wide (§5).
- **NB-3** — reviewer-field parenthetical wording nit (§3).
- **NB-4** — datum-module naming `vesting_v1` vs siblings' `vesting_datum_v1` reuse; lane-disclosed, controller may reconcile (§3).

## 9. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` artifact + corpus `index.pebble` → `e92aff3c…bd0a` / `8e1eee76…abf5` (both = expected values in the mandate, header :6, SOURCE.md, coverage row).
2. Read in full: artifact (140 lines), `index.pebble` (105 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cardalog.md` (CLG-01…CLG-19), locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (20 lines).
3. `shasum -a 256` locked fixture → `a806be07…2ff5` = style-guide record = `campaign.lock.json:locked_fixture_digests.family_vesting_claim.clog`.
4. `shasum -a 256` Phase 8 HTML → `454ed2ab…9bf4` = `campaign.lock.json:phase8_authority_digest`.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md (§6). No `dune build`, no `make`.
6. Read `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (base commit `2c2700dcc…`, digests, route baseline date) and the coverage.jsonl CU-211 rows (read-only; cardalog row quoted in §4).
7. Read pin `packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts:200-245` + `grep -n` (ExtendedInteger :220-224, IntervalBoundary :226-229, Interval :231-234) — the F-1 ground.
8. Grep pin `examples/linear-vesting/offchain/vesting.ts` (:7 datum Constr encoding, :36, :39, :61, :112 continuation `claimed + amount`).
9. Read pin `LICENSE` head (Apache License 2.0); `waves/W1-selection.md:70` (CC-0211 row: Apache-2.0, HarmonicLabs/pebble :: examples/linear-vesting/src/index.pebble).
10. Read CU-042 `.clog` :1-122 (twin: derivation :33-45, net relation :71-79, slack :83-88, directives :104-110); CU-041 `.clog` :49, :61-62, :85-98 (typing claim, `vesting_datum_v1`, strict spelling :92-93); CU-039 `.clog` :170-185 (:178 infix `+`); CU-112 `.clog` greps (:33-35, :58-60, :76); CU-204 `.clog` greps (:29, :39, :68-69).
11. Arithmetic census: `grep -EHn '^[^%]*([A-Za-z0-9_)] *[+*-] *[A-Za-z0-9_(]|[A-Za-z0-9_)] +/ +[A-Za-z0-9_(])'` over all `examples/family/contracts/FC0*/cardalog/*.clog` and all `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` → sole hit CU-039 `.clog:178` (header :69-70 claim verified; no `*`, `/`, or infix `-` anywhere).
12. Phase 8 LD-D1 passage extraction (python tag-strip + context print around `tx_validity_start`): "produces a ground arbitrary-precision integer, using the same closed t and open t + 1 rules… fails for an infinite or malformed lower bound and supplies no sentinel"; locked-form list and `export_validator/1` semidet contract also extracted.
13. `git rev-parse HEAD` → `6697c680e…`; `git status --porcelain` (read-only; confirmed my only additions are inside this dossier directory).
14. Header citation audit: every source-line and sibling-artifact citation in `.clog` :14-118 checked against the cited file (§1, §3).
15. Confirmed no earlier review round for this unit×language (`reviews/w1-r1/CU-211-pebble-linear-vesting-cardalog/` did not exist before this session's `mkdir -p`).

## 10. What I did NOT check

- No `dune build` / `make` / test suite run (mandate prohibition); the pre-existing `_build` binary was used as-is.
- Corpus code never executed; pin TypeScript read statically only. The claim that pebble's destructure accepts finite exclusive bounds is inferred from the pin's type sources + the source text/comment, not from running the pebble compiler.
- Work-order bodies are not committed to the repo (`waves/` holds selection files only) — the lane's "taken verbatim from the work order" claims (lane id, date) rest on wave-wide sibling consistency (CU-204/CU-042 headers), not on a work-order text I could read.
- The other four language routes for this unit (adabasic/cabol/karda/pascard) were not run or audited — outside this single-artifact mandate (their VERIFICATION.md entries were read only as context for the cardalog record).
- `cardano_plutus_v3` / `vesting_v1` schema modules are not resolvable products at the base commit (the disclosed A6 state) — schema typing claims were audited against the header, the pin's driver, and sibling convention, not against a compiled schema product.
- coverage.jsonl / campaign.lock.json are live controller-owned ledgers; their SHA256SUMS entries are as of my read this session and may drift under controller updates.
- Sibling-language artifacts (`.abas`, `.cabol`, `.karda`, `.pascard`) not audited beyond the cross-references cited above.
