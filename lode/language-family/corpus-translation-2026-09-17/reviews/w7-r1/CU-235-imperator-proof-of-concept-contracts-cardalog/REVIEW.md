# REVIEW — CU-235-imperator-proof-of-concept-contracts x cardalog (W7 r1)

**Verdict: ACCEPT** (accepted-pending-route per A6 — route rejects the locked surface;
rejection reproduced and logged; every form authority-sanctioned)
**a6_confirmed: true**
**Reviewer identity:** model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution
direction (CLAUDE.md); date 2026-09-30 recorded per campaign convention, session date
2026-10-02; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review
round 1 (campaign plan T-21).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.clog`
sha256 `d0729aa9846f29a8a23cec832ee6c950190b1ad0e2c6b149194552cd06ddaaa1` (recomputed
this session — matches the ask and coverage.jsonl:765).

Corpus source of record: `repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto`,
sha256 `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` (recomputed
this session — matches the pinned expectation). Read in full (one line + newline).

---

## Class 1 — Fidelity (blocking): PASS

The source (validator.pluto:1, hand-decoded against the readable twin validator.imp:1-17
at the same pinned commit, which I read in full) carries exactly one policy leg: count the
signatories Data-equal to the datum-borne pkh; accept iff the count >= 1; else Error.
Every policy-bearing element traces into the artifact or is recorded:

- **Threshold-1 membership** — source `valid_sigs <i 1 → Error` (pluto:1; imp:13-16);
  artifact body `tx_signer(TxInfo, Beneficiary)` (clog:145). The equivalence
  (a fixed key counted over a list is >= 1 iff present; duplicates only inflate a count
  whose threshold is 1) is sound; the header states it (clog:60-65). Recorded in
  LIMITATIONS (cardalog section, line 65).
- **Positional decodes** — ctx field 0 → tx_info, tx_info field 7 → tx_sigs (pluto:1 via
  the twice-inlined at-index helper with "OOB" trace-Error guard; imp:2-3). I verified the
  helper and both inlined call sites (index 0 over `SndPair(UnConstrData(ctx))`, index 7
  over `SndPair(UnConstrData(tx_info))`) in the pluto line, and decoded all eight hex
  environment names (0x706b68→"pkh", 0x5f→"_", 0x637478→"ctx", 0x74785f696e666f→"tx_info",
  0x74785f73696773→"tx_sigs", 0x736967→"sig", 0x76616c69645f73696773→"valid_sigs",
  wrapper 0x6d61696e→"main") — all match the header's claims (clog:41-45). Mapped to the
  schema-checked head (CLG-04/LD-D1); recorded (LIMITATIONS line 66).
- **Entry wrapper** — `==b 0x6d61696e` dispatch with "VNI" Error arm, dead for the applied
  "main" (pluto tail `(...) (\x -> (!Trace "VNI" (Error ()))) 0x6d61696e` — verified).
  The README showcase carries the identical wrapper (README.md:65), confirming it is
  compiler ABI, not policy. Recorded, not translated (clog:31-38; LIMITATIONS line 64).
- **Six trace strings** — "VNI", "found sigs", "checking sig", "sig valid", "beneficiary
  sig missing", "OOB" all present in the pluto (verified by inspection); dropped as
  instrumentation with no acceptance effect. I reproduced the campaign sweep myself
  (see checks) — zero trace spellings on any .clog code line. Recorded (clog:69-72;
  LIMITATIONS line 63).
- **Error () rejection** → no-solution rejection (LD-D1/CLG-03). Recorded (clog:73-75;
  LIMITATIONS line 68).
- **Redeemer never read** (imp:1 `_`; pluto 0x5f never dereferenced in the body) →
  `_Redeemer` named ignore. Recorded (clog:114-116; LIMITATIONS line 69).
- **Datum shape (the one deviation)** — source datum is bare Data (the pkh); artifact
  wraps as `just(imperator_datum(Beneficiary))` via imported `imperator_datum_v1`
  (clog:141-142). Recorded with the CLG-17 net-relation sentence (clog:84-107;
  LIMITATIONS line 67). On the wrapped shape neither weaker nor stronger; on the source's
  bare encoding strictly stronger; nothing accepted where the source rejects — I checked
  the logic and it holds (accept ⇒ Beneficiary signs ⇒ count >= 1 ⇒ source accepts).
  The CU-148 alternative (ignored datum + placeholder pkh fact) is refused on recorded
  trust-model grounds, consistent with the accepted CU-231 precedent (see precedents
  below).
- **Purpose** — spending, inferred from same-directory deployment artifacts, disclosed as
  an inference (LIMITATIONS line 72). I verified the grounding myself: validator.plutus
  declares `"type": "PlutusScriptV1"` with cborHex visibly carrying "main" and the trace
  strings; validator.addr is an `addr_test1...` testnet script address; the entry is the
  3-arg (datum, redeemer, ctx) shape. Purpose not swapped; disclosure honest.

No silent simplification found. Era uplift (source V1, surface `plutus(v3)` per the locked
CLG-02 skeleton) carries no policy change — signatories remain signatories, and the
surface exposes no positional index to get wrong; the header records the V3 16-field TxInfo
schema check (clog:57-58) and sibling language sections carry the explicit era note
(LIMITATIONS lines 14, 26, 39).

## Class 2 — Surface legality (blocking): PASS

Every code form is fixture-verbatim or authority-sanctioned, checked line by line against
`test/family/locked_fc01/family_vesting_claim.clog`:

- `:- module(cu235_imperator_proof_of_concept_contracts, [beneficiary_signed/1]).` —
  fixture:1 shape; module name = unit's lowercase snake identifier (CLG-02).
- `:- use_module(cardano_plutus_v3).` — fixture:2. `:- use_module(imperator_datum_v1).`
  — the per-contract `*_datum_v1` import pattern (fixture:3 `vesting_datum_v1`; CLG-15
  names per-contract datum modules as the locked import pattern, not-yet-resolvable
  products → A6).
- `:- plutus(v3).` / `:- export_validator(beneficiary_signed/1).` /
  `:- traversal_bound(tx_signer/2, signatories_of(1)).` — fixture:5-7 verbatim
  (CLG-02/CLG-03/CLG-13).
- Head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(...)))` —
  fixture:10-16 shape; named ignores exactly per CLG-05/LD-D1.
- Body `tx_signer(TxInfo, Beneficiary).` — fixture:18, the imported relation (CLG-06).
- Comments: percent-only, full-line (verified by filter — no `/*`, `#`, or trailing
  comments; CLG-01). No `->`/`;`/`!`/`once`/`findall`, no Mercury declarations, no inline
  schema declarations, no cross-language leakage, no fabricated pkh literal (none exists
  in the source; CLG-10 respected by not inventing one).

Route behavior is not the legality test (ask): the artifact's rejection at 122:55 on the
module export-list `[` is the same rejection class the pre-lock route inflicts on the
locked fixture itself (HARNESS.md baseline, fixture rejected at 1:33 on the same form) —
evidence for A6, not a defect.

## Class 3 — Idiomaticity (quality): PASS

The artifact is the locked fixture minus the deadline leg this source does not have —
the same single-tx_signer-leg shape as the accepted CU-231 cardalog artifact
(CU-231:176-184, review-log:799 ACCEPT). Naming per CLG-14
(`beneficiary_signed/1`, `Beneficiary`, `TxInfo`); count/2 deliberately avoided to stay
on the fixture's aggregate-free surface (CLG-11 caveat — sound judgment, recorded at
clog:66-68); layout and comment placement mirror the fixture and the accepted CU-231
convention set (including the above-head explanatory comment modeled on fixture:9 and
CU-231:169-175). No deviation from accepted precedent without justification: the only
differences from CU-231 are the per-contract datum module name (the locked convention
itself) and unit-specific prose.

## Class 4 — Honesty (blocking): PASS — no overstated claim, no fake data found

Every testable SOURCE.md/LIMITATIONS.md/header claim I audited reproduced:

- Artifact and source sha256s recomputed — match (see checks).
- README quotes: README.md:4 "A proof of concept imperative language for writing Plutus
  Smart Contracts"; README.md:60 "compiles into the following (rather unwieldy) pluto
  code"; README.md:65 showcase wrapper identical in shape to the pinned pluto wrapper.
- Twin validator.imp:1-17 matches the header's policy description exactly.
- `.corpus-provenance.json` at the pinned commit: `license_files: []` — as LIMITATIONS
  line 72 claims.
- units.jsonl:156 (CC-0235): license "unknown", PROMOTED 2026-09-23 "explicit user license
  decision (directive 'all')" — the W7 promotion context is recorded accurately; the
  header's `license: unknown` is the row's record verbatim, never upgraded.
- coverage.jsonl:765: lane `w7-cu-0235-cardalog`, sha256, exit 1, state
  parse-rejected-route-prelock, truncated diagnostic — all match my reproduction's prefix.
- Parse gate reproduced (see checks).
- Trace sweep reproduced: zero hits.
- Precedent citations verified against reality: CU-231 cardalog ACCEPT (review-log:799),
  CU-141 ACCEPT (review-log:608, the shape-coarsening precedent), CU-148 pilot ACCEPT
  (review-log:47, the refused-alternative precedent), CU-231's "wrap changes the datum
  ABI, not the policy" wording (CU-231:70-71) — the CU-235 header's "CU-141 shape
  coarsening with CU-231's recorded wording" (clog:94-95) is accurate.
- Date 2026-09-30 is work-order-pinned and disclosed against the session date
  (LIMITATIONS line 72).
- "VNI" acronym expansion explicitly not asserted (LIMITATIONS line 72) — honest restraint.

One observation, non-blocking: the inherited CU-231 sentence "zero bare-variable payloads
in any artifact's just() position" (clog:90-92) reads as a claim about the whole campaign
tree. My own sweep found exactly one variable in a just() position campaign-wide:
`just(_ExpectedVoter)` in CU-214 (clog:206, W5, REVISE→ACCEPT per review-log:718/748) —
an underscore-named ignore of an unused datum, explicitly adjudicated and recorded there
as a named ignore, not a policy-bearing bare-Data read. The campaign's accepted corpus
itself draws exactly this distinction, so the citation is consistent with the adjudicated
reading; and the wrap in THIS artifact does not rest on the sweep — it rests on CLG-15
(datum schemas come only from imported datum modules) plus the absence of any accessor on
the locked surface (CLG-04), which together make the wrap the only way to bind the
datum's content into `tx_signer/2`. Recorded here for the controller; no correction
required.

Second observation, non-blocking: VERIFICATION.md's cardalog diagnostic is truncated at a
fixed width ("...contra"); the full first line is
`cardalog check: CLOG-LC2-E-PARSE: <path>.clog:122:55-122:55: invalid character '['`
(reproduced below). The truncation matches the campaign's coverage.jsonl recording
convention (line 765 carries the same truncated form); exit and state are exact.

## Class 5 — License/provenance (blocking): PASS

Header block complete (clog:1-12): unit id, corpus row CC-0235, repo, pin, path, source
sha256 (verified), license `unknown` (verbatim per the row and the user's 2026-09-30
ruling context — disclosure judged, per the ask), purpose, base commit (matches
coverage.jsonl baseline_pin), date, lane `w7-cu-0235-cardalog` (matches coverage.jsonl:765
exactly — the W7 wave's ledger spelling; the CLG-19.2 reconciliation authority is
coverage.jsonl, and LIMITATIONS line 18 discloses the spelling question to the
controller), reviewer `queued` — correct for a first-round artifact (the parenthetical is
the campaign-standard spelling also carried by the accepted CU-231). SOURCE.md carries
the full provenance set and honest lane self-verification statements.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records command, exit 1, mechanical state parse-rejected-route-prelock,
and the diagnostic for the cardalog cell. I reproduced the gate myself from
/Users/angerman/Projects/zw3rk/cabol (exact command and output under "checks run"): exit 1,
same diagnostic. The rejected construct is the module export-list `[` (line 122, col 55) —
a locked-surface form (fixture:1), the identical rejection class the route inflicts on the
byte-locked fixture itself. Failure reproduced and logged → A6 limb (b) satisfied.

## A6 determination

(a) Every locked-surface form used is sanctioned by the locked fixture, the Phase 8
authority (LD-D1 no-solution entry semantics, named ignores, imported-relation contracts;
verified present in PHASE8-DESIGN-ACTIONS.html), and the style guide (CLG-01..CLG-06,
CLG-13, CLG-15 per-contract datum module). (b) The parse failure is reproduced (this
session) and logged (VERIFICATION.md + coverage.jsonl:765). → **a6_confirmed: true**;
artifact stands as accepted-pending-route.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>.clog` → `d0729aa9846f29a8a23cec832ee6c950190b1ad0e2c6b149194552cd06ddaaa1` (matches ask + coverage.jsonl:765).
2. `shasum -a 256 .../repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto` → `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` (matches pin).
3. `_build/install/default/bin/cardalog check <artifact>.clog` → exit 1; stderr first line: `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.clog:122:55-122:55: invalid character '['`. (Binary used as found; no build run.)
4. Trace sweep (reproduction of the CU-231/CU-235 claim): `for f in examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog; do sed 's/%.*//' "$f"; done | grep -i trace` → zero hits (exit 1).
5. Bare-payload sweep: same stripped corpus, `grep -oE "just\(_?[A-Z][A-Za-z0-9_]*)"` → one hit campaign-wide, `just(_ExpectedVoter)` (CU-214:206, adjudicated named ignore — see honesty observation).
6. Hex decode of all eight environment-name literals in validator.pluto (python3) → main/pkh/_/ctx/tx_info/tx_sigs/sig/valid_sigs, exactly as the header claims.
7. Read in full: validator.pluto, validator.imp, README.md, the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric, the cardalog style guide, the locked fixture, CU-231's .clog; spot-read CU-214:195-215.
8. Ledger reads (read-only): units.jsonl:156 (CC-0235), coverage.jsonl:761-765 (unit's five cells), review-log.jsonl:47/608/718/748/799 (CU-148/CU-141/CU-214/CU-231 cardalog verdicts).
9. Provenance/deployment reads: `.corpus-provenance.json` (license_files: []), validator.plutus (PlutusScriptV1 + embedded strings), validator.addr (addr_test1...).
10. Comment-form filter on the artifact (`grep -n "%\|/\*\|#" | grep -v "^[0-9]*:%"` → empty): percent-only, full-line comments.
11. `grep` of PHASE8-DESIGN-ACTIONS.html for LD-D1 and the locked forms (present; 16 matches for export_validator/traversal_bound/tx_signer).

## What I did NOT check

- No dune build or make was run (ask forbids); the cardalog check binary was used as
  found under `_build/install/default/bin/`.
- Corpus code was never executed (validator.pluto read only, per campaign law).
- The four sibling-language cells (.cabol/.pascard/.abas/.karda) were not reviewed in
  depth — this review scores the cardalog cell; the shared companions were audited as
  disclosures only. Unit-level posture divergence (all five read purpose spending; the
  datum-wrap direction is uniform across the unit's sections) — no reconciliation item
  arises from what I read.
- The user's 2026-09-30 license ruling document itself was not consulted (out of scope
  per the ask: the disclosure is judged, and units.jsonl:156 records the promotion).
- The Plutus V1 TxInfo field-7 ordering was not re-derived from Plutus sources; it is
  taken from the twin validator.imp:3 and the pluto's at-index 7 literal, which agree.
- The CU-085 sibling-citation dossier was not opened; the practice was verified via
  CU-231's identical citation pattern (CU-231:52-56).
- The 2026-09-22 HARNESS.md baseline file was not re-read; its content is quoted by the
  style guide (read-first item 1), and my own reproduction of the same rejection class on
  both this artifact and the documented fixture behavior confirms it.

## Findings summary

Zero blocking findings across the six classes. Two non-blocking observations recorded for
the controller (the inherited campaign-sweep wording precision re CU-214's adjudicated
named ignore; the fixed-width diagnostic truncation in VERIFICATION.md/coverage.jsonl).
Verdict: **ACCEPT** — record as accepted-pending-route (a6_confirmed).
