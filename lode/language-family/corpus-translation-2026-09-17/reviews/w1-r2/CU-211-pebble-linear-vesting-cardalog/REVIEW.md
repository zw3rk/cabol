# Senior re-review (W1, round 2 — FINAL) — CU-211-pebble-linear-vesting × CardaLog

**VERDICT: ACCEPT** — the single round-1 blocking finding (F-1, F-1a/b/c) is applied
exactly and completely; the corrected documentation is now true against the pin's own
type sources; the clause and directives are byte-identical to the round-1-reviewed
bytes (which round 1 already ruled faithful); and all six rubric classes pass on my
own re-verification this session. Per the round-2 verdict law the controller records
**accepted-pending-route** (a6_confirmed + route rejects; parse not clean by design at
the base-commit pre-lock route).

**a6_confirmed: true** — every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (§2), and the route parse failure
is reproduced by me and logged in VERIFICATION.md (§6): exit 1,
`CLOG-LC2-E-PARSE: …clog:127:40-127:40: invalid character '['`, byte-identical to the
VERIFICATION.md cardalog record and to the re-review mandate's expected first line.
The `[` is the locked module export list on :127 (awk-confirmed: char at 127:40), the
same rejection class as the locked fixture's own baseline (style-guide read-first
item 1; HARNESS.md baseline 2026-09-22).

- **Artifact under review:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog`
  — 147 lines (`grep -c ""`), sha256 `035f3b4b7ee0ef369bd2d591e5a017c64cbaca5f0a18af8193b4ff950835c8f9`
  (my `shasum -a 256`, this session) = the re-review mandate's hash = the
  `coverage.jsonl` CU-211 cardalog row's `artifact_sha256` (row re-read this session,
  read-only). Committed at HEAD `fccd5ef18` ("W1 revise round 1 (L-5)"); working tree
  clean for `examples/` per `git status`.
- **Round-1 pinned bytes recovered and verified:** `git show
  9b33b9e12:examples/…/CU-211-pebble-linear-vesting.clog | shasum -a 256` →
  `e92aff3c399e2c8e3217a8cbfc637065866699db67990b02e6933e723846bd0a` = the round-1
  dossier's recorded artifact hash (same hash at `f7948f224`). The round-1→round-2
  delta is exactly three `%`-comment hunks (`git diff 9b33b9e12 HEAD -- <artifact>`);
  the directive block and clause (:127-147 revised) are untouched.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble`
  — read IN FULL (105 lines) and hashed this session: sha256
  `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5` = the mandate's
  expected hash = artifact header :6 = SOURCE.md :9. Read and hashed only; never executed.
- **Companions audited (none credited as proof):** SOURCE.md, LIMITATIONS.md,
  VERIFICATION.md — all read in full; every testable claim re-verified (§4).
- **Review state:** HEAD `fccd5ef18fd99835c4a56497da0551b9ca217d13` (`git rev-parse
  HEAD`); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (`campaign.lock.json` `campaign_base_commit`, re-read this session) = artifact
  header :9 = SOURCE.md :11.

## Reviewer identity

- Model: GLM-5.3-Flash (Z.AI individual coding plan, the session model), fresh
  context; review date 2026-09-22 (the mandate's stated review date; header date and
  campaign dates differ — see §5/NB-2). W1 RE-REVIEW round 2 (T-21/L-5, final round),
  after controller-applied revise-round-1 corrections. Reviewer is not the author
  (plan I-6/L-5). Interim reviewer per the user's 2026-09-23 direction while the
  qwen3.8-max quota is exhausted (resets 2026-10-04); round-1 review of this artifact
  was qwen3.8-max (`review-log.jsonl:178`, read this session).
- Bias control: the translator's self-report is not in the repo and was not requested
  or reconstructed. SOURCE.md/LIMITATIONS.md are controller-assembled from that
  self-report; every claim below was checked against the artifact, the corpus pin
  (including the pin's prelude type sources and off-chain driver), the locked
  fixture, the Phase 8 authority, the style guide, or the ledgers — never credited
  on assertion.
- Format disclosure: I read the round-1 dossier
  (`reviews/w1-r1/CU-211-pebble-linear-vesting-cardalog/REVIEW.md` + SHA256SUMS) —
  required to verify the corrections — and the completed sibling round-2 dossier
  `reviews/w1-r2/CU-021-cardano-foundation-template-htlc-aiken-cardalog/REVIEW.md`
  (verdict header, §1 C5 ruling) for wave-wide round-2 consistency only. Every
  finding here derives from my own audit this session.
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No
  campaign ledger, `src/`, `test/`, `examples/`, `Makefile`,
  FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, locked-surface-migration
  dossier, artifact, or companion file was created, modified, or staged. No
  `dune build`, no `make`; the parse gate ran the pre-existing
  `_build/install/default/bin/cardalog` binary. No branch switch; git read-only
  (`rev-parse`, `status`, `show`, `diff`, `log`).

## 0. Round-1 corrections — all three applied exactly (verified against the round-1 pinned bytes)

Diff basis: round-1 blob `e92aff3c…` (re-hashed from git by me) vs current
`035f3b4b…`. The diff is three comment hunks; **no code change**.

- **F-1a (artifact boundary-slack paragraph) — APPLIED EXACTLY.** Revised :87-98 now
  states the pin's actual semantics: "the source's Finite destructure rejects
  infinite (NegInf/PosInf) bounds and, for a finite lower bound, reads the raw n
  while ignoring the sibling isInclusive (source line 52, with the pin's
  preludeTypesSrc.ts:220-228 ExtendedInteger/IntervalBoundary), gating on vested(L)"
  — and keeps the (correct) consequence: finite open bound L ≥ Start passes with
  From = L + 1 while the source rejects at L = Start (vested 0), the CU-112/CU-204
  1 ms **fail-open** slack class; infinite bounds rejected on both sides (relation
  fails, no sentinel, LD-D1). This is the round-1 §7 F-1a text, followed. I verified
  the new citations myself: `preludeTypesSrc.ts` — `export struct ExtendedInteger`
  at :220 (`NegInf{}` :221, `Finite { n: int }` :222), `export struct
  IntervalBoundary` at :226 with `isInclusive: boolean` at :228; `index.pebble:52`
  destructures only `.boundary`. Soundness re-derived by me: at closed t the source
  accepts iff t > Start (vested > 0 needs elapsed ≥ 1), exactly the artifact's
  `From > Start`; on finite open L the artifact accepts L ≥ Start while the source
  can accept L > Start (raw-bound math) — divergence exactly at L = Start, fail-open
  by one 1 ms tick, as now written.
- **F-1b (net relation) — APPLIED EXACTLY.** Revised :100-108: the stronger list is
  reduced to "Stronger on one class the source can accept: the negative-claimed
  deployment-datum corner above." (the round-1 suggested wording, verbatim), and the
  open-bound tick moved to the weaker side: "and, by a 1 ms tick, finite open lower
  bounds at exactly start (boundary-slack paragraph above)." "Neither weaker nor
  stronger" (:100-101) retained, as round 1 ruled it may be. The negative-claimed
  corner remains correctly labeled stronger: with claimed < 0 the source can accept
  at t ≤ Start (vested 0, amount ≤ −claimed) while the artifact rejects every
  t ≤ Start (`From > Start` fails).
- **F-1c (LIMITATIONS.md cardalog bullet) — APPLIED EXACTLY.** LIMITATIONS.md :44 now
  reads "the source's Finite destructure rejects infinite bounds and reads a finite
  open bound raw, ignoring isInclusive (line 52; pin preludeTypesSrc.ts:220-228),
  gating on vested(L)", with the consequence clause (tx_validity_start/2 normalizes
  open L to L+1; open bounds ≥ start pass — CU-112/CU-204 slack class) retained;
  bullet :43 (stronger on negative-claimed) unchanged, as round 1 required.
- **Bonus consistency fix (correct, not scope creep):** the same false premise also
  lived in the header summary (round-1 :25-26 "that also rejects open bounds");
  revised :26-27 fixes it identically ("rejects infinite bounds and takes a finite
  bound's raw n, ignoring isInclusive (line 52; pin preludeTypesSrc.ts:220-228)") —
  the same root cause F-1a already cited, so completeness demands it.
- **A6 carry condition met:** round 1 conditioned carrying its A6 determination on
  "no locked-surface form changes". The git diff shows none — directives and clause
  byte-identical; only `%` comment text moved (net +7 lines, which shifts the parse
  diagnostic from :120:40 to :127:40, see §6).

## 1. Class 1 — Fidelity (blocking): PASS

Source (`index.pebble`, all 105 lines read this session) traced element-by-element;
the round-1 fidelity table re-verified where its rows live in unchanged text, and the
changed paragraphs re-checked against the pin:

| Source element | Source line(s) | Artifact counterpart / record | Verdict |
|---|---|---|---|
| single `spend claim(amount: int)` | :32, :42 | single spending clause `linear_vesting_claim/1` (.clog:127, :137-147); header `% purpose: spending` (:8) | purpose preserved, never swapped (A9) |
| `state Vesting {beneficiary, start, end, total, claimed}` | :34-39 | head pattern `just(vesting(Beneficiary, Start, _End, _Total, _Claimed))` (.clog:142-143), source field order; schema-shape claim corroborated by the pin's driver `offchain/vesting.ts:7` `Constr(0, [ beneficiary:B, start:I, end:I, total:I, claimed:I ])` (re-read this session) | faithful; unused fields named ignores (CLG-05), schema positions still checked |
| `assert tx.requiredSigners.includes( beneficiary )` | :45 | `tx_signer(TxInfo, Beneficiary)` (.clog:145) | faithful (CLG-06; fixture:18) |
| `assert amount > 0` | :46 | unexpressible (no redeemer-pattern head on locked surface, CLG-15); header :63-67 + LIMITATIONS cardalog bullet :37 | recorded gap |
| `Finite{ n: txEarliest } = tx.validityInterval.from.boundary` | :52 (comment :49-51) | `tx_validity_start(TxInfo, From)` (.clog:146); infinite/malformed → relation failure, no sentinel (header :43-45; Phase 8 LD-D1 text re-extracted this session: "It fails for an infinite or malformed lower bound and supplies no sentinel") | faithful; corrected finite-open documentation now matches the pin (F-1a, §0) |
| vested(t) clamp + truncating division | :55-59 (comment :28-30) | unexpressible (no `*`, `/`, infix `-` attested — my census re-run this session post-revision, sole arithmetic hit CU-039 :178); replaced by derived strict gate `From > Start` (.clog:147) | recorded gap + derived necessary condition (sound, re-derived §0) |
| `assert amount <= vested - claimed` | :61 | unexpressible (redeemer payload + arithmetic); header :67-69, LIMITATIONS :39; weaker post-start class disclosed header :101-105 | recorded |
| own-input find / `lockedNow` | :64-66 | unexpressible (no input relation; `tx_output/2` outputs-only pre-lock, CLG-11); header :71-74, LIMITATIONS :40 | recorded |
| exactly-one-script-input guard by payment credential | :68-73 | unexpressible (input enumeration + counting); header :74-76, LIMITATIONS :41 | recorded |
| `remaining = lockedNow - amount`; continuation legs (output find, `lovelaces() >= remaining`, `InlineDatum` decode, five equalities incl. `c2 == claimed + amount`, single-output count) | :75, :81-101 (:82-83, :85-92, :94-98, :101) | recorded header :76-82, LIMITATIONS :42; the `claimed + amount` invariant re-verified against source :98 and driver `vesting.ts:112` (`claimed: s.claimed + amount`) | recorded |
| leading comment block = documentation | :1-30 | header :124-125 | exact |

Every source-line citation in the revised header checked against `index.pebble` this
session; all exact (:26-30, :34-39, :42-46, :52, :55-59, :61, :64-66, :68-73, :75,
:81-101, :85-98, :98, :101, :114-119 conventions, :124-125).

## 2. Class 2 — Surface legality (blocking): PASS

Form inventory re-judged by sanction (not route acceptance), against the locked
fixture (re-read, 20 lines), the style guide (CLG-01…CLG-19, re-read), and Phase 8
(LD-D1/LD-D3 passages re-extracted):

| Artifact form | Line(s) | Sanction |
|---|---|---|
| `%` line comments only | :1-126 | CLG-01; fixture:9. My grep for `/*` and `#` comment forms over the artifact: no hits (exit 1) |
| `:- module(cu211_pebble_linear_vesting, [linear_vesting_claim/1]).` | :127 | fixture:1; CLG-02 (unit lowercase-snake module name) |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(vesting_v1).` | :128-129 | fixture:2-3 pattern (per-contract datum module); CLG-02; `<datum-type>_v1` convention (CU-112 `vesting_params_v1`, CU-112 .clog:35 — verified); fictional-module status disclosed (header :113-121, LIMITATIONS :45; CLG-15 product-schema row → A6) |
| `:- plutus(v3).` / `:- export_validator(linear_vesting_claim/1).` | :131-132 | fixture:4-6; CLG-03; semidet entry contract (Phase 8: "a solution accepts; no solution rejects") |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` | :133 | fixture:7 verbatim; CLG-13 |
| head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vesting(…5…))))` | :137-143 | fixture:10-17 shape; CLG-03/CLG-04 (purpose structural in head; deep pattern; ignored positions schema-checked) |
| named ignores `_Redeemer, _TxOutRef, _End, _Total, _Claimed` | :140-143 | CLG-05; grep-confirmed each used exactly once in code |
| `tx_signer(TxInfo, Beneficiary),` / `tx_validity_start(TxInfo, From),` | :145-146 | fixture:18-19; CLG-06/CLG-07; Phase 8 LD-D3 ("relations imported from cardano_plutus_v3 … already carry checked signatures") |
| `From > Start.` | :147 | CLG-16 strict spelling over `tx_validity_start/2` — the source's own math requires strictly-after-start (vested > 0 needs elapsed ≥ 1); CU-041 `.clog:92-93` precedent re-read this session (`From > LockUntil.`) |

No invented syntax; no cross-language leakage; no pseudo-imports; no embedded UPLC
(A7 ✓).

## 3. Class 3 — Idiomaticity (quality): PASS

The revised paragraphs preserve the accepted twin's family idiom (CU-042 header
architecture); no new constructs were introduced by the revision (comment-only diff).
Every cross-artifact citation in the revised header re-verified this session:
CU-042 `.clog:33-45` (derivation paragraph — re-read, begins "% Derived strict time
gate:" at :33); CU-041 `.clog:92-93` (strict spelling); CU-039 `.clog:178` (sole
infix arithmetic — my census re-run over `examples/family/contracts/FC0*/cardalog/*.clog`
and every `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` post-revision
returns exactly one hit, `From > WaitTime + LockTime.`); CU-112 `.clog:35`
(`vesting_params_v1`) and :57-60 (1 ms slack record); CU-204 `.clog:29, :37-39`
(t+1 ms normalization slack). Naming per CLG-14. No rewrite demanded.

## 4. Class 4 — Honesty (blocking): PASS

Claims audited this session (none credited on assertion):

- Artifact sha256 = mandate = coverage row (`035f3b4b…`); source sha256 = mandate =
  header :6 = SOURCE.md :9 (`8e1eee76…`); round-1 bytes re-hashed from git =
  round-1 dossier pin (`e92aff3c…`).
- Locked fixture sha256 `a806be07…2ff5` = style-guide record (:7-8); Phase 8 HTML
  sha256 `454ed2ab…9bf4` = `campaign.lock.json` `phase8_authority_digest`; base
  commit `2c2700dcc…` = `campaign.lock.json` = header :9 = SOURCE.md :11.
- The corrected F-1a/F-1b/F-1c claims are true against the pin's own type sources
  (§0) — the round-1 inversion is gone, and no new overstated claim was introduced.
- Driver corroboration re-read (`offchain/vesting.ts:7` datum encoding, :112
  continuation `claimed + amount`).
- VERIFICATION.md regenerated and states "regenerated after W1 revise round 1";
  its cardalog diagnostic is byte-identical to my reproduction (§6).
- coverage.jsonl CU-211 cardalog row (read-only) consistent: revised `artifact_sha256`,
  `:127:40` diagnostic, `parse_exit 1`, `parse-rejected-route-prelock`,
  `review: "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"`,
  `revision: w1-r1-revise (2026-09-23)`.
- review-log.jsonl :178 (read-only): round-1 verdict REVISE, `a6_confirmed: true`,
  reviewer `qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh context)` —
  provenance chain intact.
- LIMITATIONS.md exists and is substantive; the cardalog section states the net
  relation and posture per CLG-17's sentence law and discloses naming/lane/date
  conventions (A10 ✓). No missing limitation found; no fake verification data.

## 5. Class 5 — License/provenance (blocking): PASS

Header :1-12 complete and correct: unit-id; corpus row CC-0211; repo
HarmonicLabs/pebble; pinned commit `9f1ee2edb7d8a9e12093146bf0757118ac957ae1` (=
snapshot directory `9f1ee2edb7d8`); source path; source sha256 (verified); license
**Apache-2.0** — pin's own `LICENSE` head re-read this session ("Apache License /
Version 2.0, January 2004"); base commit = lock digest; purpose `spending` = source
`spend` (A9 ✓). A8 ✓ (no GPL/AGPL).

- **Reviewer field at round 2:** reads plain `queued (a senior review is pending; you
  never self-accept)` (:12). This is correct under the campaign's own governing rule
  for this exact field — CLG-19.1: "written `queued` by lanes and filled ONLY by the
  controller … after ACCEPT … never self-fill" — so a revise lane must not stamp a
  reviewer id into the header. The round-1 review provenance the mandate's
  "queued-plus-reviewer-id" phrasing points at is durably recorded where the campaign
  records it: `review-log.jsonl:178` (verdict REVISE, reviewer qwen3.8-max,
  a6_confirmed true) and the coverage row ("REVISE (W1 round 1) — corrections
  applied; round-2 re-review queued"). Wave-wide consistency confirms: the completed
  sibling round-2 review `reviews/w1-r2/CU-021-…-cardalog/REVIEW.md` (ACCEPT) ruled
  the identical header state correct at round 2 ("The required datum remains
  correct: `queued`, no self-filled reviewer id"), and the sibling's artifact header
  is byte-identical in this field. I record this reconciliation explicitly so the
  controller sees the mandate phrase was considered, not missed. Not a finding.
- **NB-1 (carried, wave-wide):** header lane `w1-cc-0211-cardalog` (:11) vs
  coverage.jsonl `"lane": "w1-cu-211-cardalog"` and CLG-19.2's unit-based id — same
  work-order-issued shape as every W1 sibling; disclosed (LIMITATIONS :46). Present
  and unambiguously traceable; controller reconciliation, not revise material (same
  ruling as round 1).
- **NB-2 (carried, wave-wide):** header date `2026-09-22` (:10) vs SOURCE.md
  "Translation date: 2026-09-23" and coverage `"date": "2026-09-23"`; disclosed
  (LIMITATIONS :46). Neither value fabricated; controller bookkeeping.

## 6. Class 6 — Parse evidence (blocking): PASS — reproduced this session

VERIFICATION.md cardalog section (read in full): command `dune exec cardalog -- check
<artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog:127:40-127:40: invalid character '['`,
file dated "2026-09-23 (regenerated after W1 revise round 1)".

My reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.clog:127:40-127:40: invalid character '['
EXIT=1
```

Byte-identical to the recorded diagnostic and to the mandate's expected first line.
`awk 'NR==127 {print substr($0,40,1)}'` → `[` — the span is the `[` of the locked
module export list on :127 (`:- module(cu211_pebble_linear_vesting, [linear_vesting_claim/1]).`),
i.e. the pre-lock route rejecting the locked fixture surface, the fixture's own
baseline rejection class — not an artifact defect (A5 ✓; A6: reproduced + logged ✓).
The +7 line shift vs round 1 (:120:40 → :127:40) is exactly the comment growth from
the F-1a/F-1b corrections — mutually corroborating evidence that the gated bytes are
the reviewed bytes. The binary pre-existed; no build was performed (mandate).

## 7. Non-blocking notes (controller bookkeeping; not revise material)

- **NB-1** — lane-id shape, wave-wide, lane-disclosed (§5).
- **NB-2** — header-date vs SOURCE.md/coverage date split, wave-wide (§5).
- **NB-3** — datum-module naming `vesting_v1` vs siblings' `vesting_datum_v1` reuse;
  lane-disclosed (LIMITATIONS :48), controller may reconcile (unchanged from round 1).
- **NB-4 (context only, outside this mandate):** the unit-shared LIMITATIONS.md also
  carries pascard-section revisions (its PAS-19 net-relation bullet now cites
  `offchain/e2e.ts:58`, `offchain/preprod.ts:50`) applied under the pascard
  artifact's own round-1 mandate; those claims belong to the pascard round-2 review
  and I did not audit them.

## 8. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` artifact → `035f3b4b…c8f9` = mandate = coverage row; corpus
   `index.pebble` → `8e1eee76…abf5` = mandate = header :6 = SOURCE.md.
2. `git show 9b33b9e12:<artifact> | shasum -a 256` → `e92aff3c…` = round-1 dossier
   pin (also at `f7948f224`); `git diff 9b33b9e12 HEAD` on artifact + three
   companions → the exact round-1→round-2 delta (three comment hunks; LIMITATIONS
   F-1c bullet; VERIFICATION regeneration; shared pascard-section note; SOURCE.md
   unchanged).
3. Read in full: artifact (147 lines), `index.pebble` (105 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cardalog.md`
   (CLG-01…CLG-19), locked fixture (20 lines).
4. `shasum -a 256` locked fixture → `a806be07…2ff5` = style-guide record; Phase 8
   HTML → `454ed2ab…9bf4` = `campaign.lock.json:phase8_authority_digest`.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md and the mandate; `awk` confirms char 127:40 =
   `[`. No `dune build`, no `make`.
6. Pin `preludeTypesSrc.ts` `grep -n` + `sed -n '200,245p'` → `ExtendedInteger`
   :220-224 (`NegInf{}` :221, `Finite { n: int }` :222), `IntervalBoundary` :226-229
   (`isInclusive` :228) — the F-1a citation `:220-228` exact.
7. Pin `offchain/vesting.ts` :7 (datum `Constr(0, [B,I,I,I,I])`) and :110-114
   (`claimed: s.claimed + amount`) re-read; pin `LICENSE` head re-read (Apache 2.0).
8. Python tag-strip extraction of Phase 8 LD-D1: "tx_validity_start/2 produces a
   ground arbitrary-precision integer, using the same closed t and open t + 1 rules
   … fails for an infinite or malformed lower bound and supplies no sentinel";
   ordinary-Prolog form list and `export_validator/1` semidet contract also
   extracted.
9. Precedent re-reads: CU-042 `.clog:33-45`; CU-041 `.clog:90-95`; CU-039
   `.clog:176-180`; CU-112 greps (`vesting_params_v1` :35, slack :57-60); CU-204
   greps (slack :29, :37-39).
10. Arithmetic census re-run post-revision (`grep -EHn` over all FC0*/cardalog and
    all corpus `*.clog`) → sole hit CU-039 :178.
11. Read-only ledger reads: `coverage.jsonl` CU-211 cardalog row (revised sha +
    `:127:40` diagnostic + round-2 queue state); `review-log.jsonl` :176-180
    (round-1 verdicts incl. :178 cardalog REVISE by qwen3.8-max);
    `campaign.lock.json` (base commit, phase8 digest).
12. Foreign-comment grep (`/*`, `#`) over the artifact → no hits; ignore-variable
    grep → each of the five `_`-names exactly once in code.
13. Sibling round-2 consistency read: `reviews/w1-r2/CU-021-…-cardalog/REVIEW.md`
    (ACCEPT; C5 ruling on the identical reviewer-field state) + sibling artifact
    header :12.
14. `git rev-parse HEAD` → `fccd5ef18…`; `git status` read-only (examples/ clean;
    my only additions inside this dossier directory).

## 9. What I did NOT check

- No `dune build` / `make` / test suite run (mandate prohibition); the pre-existing
  `_build` binary was used as-is.
- Corpus code never executed; pin TypeScript read statically only. The finite-open
  bound semantics is grounded in the pin's type sources + the source text, not from
  running the pebble compiler.
- The other four language artifacts for this unit (adabasic/cabol/karda/pascard)
  were not run or audited — outside this single-artifact mandate (their
  VERIFICATION.md rows and the shared LIMITATIONS.md were read only as context; the
  pascard-section revision noted in NB-4 was not audited).
- `cardano_plutus_v3` / `vesting_v1` schema modules are not resolvable products at
  the base commit (the disclosed A6 state) — schema typing claims were audited
  against the header, the pin's driver, and sibling convention, not against a
  compiled schema product.
- coverage.jsonl / campaign.lock.json / review-log.jsonl are live controller-owned
  ledgers; their digests are as of my read this session and may drift under
  controller updates. I never wrote to them.
- Work-order bodies are not committed to the repo — the lane/date "verbatim from the
  work order" claims rest on wave-wide sibling consistency, not on a work-order text
  I could read (same as round 1).
