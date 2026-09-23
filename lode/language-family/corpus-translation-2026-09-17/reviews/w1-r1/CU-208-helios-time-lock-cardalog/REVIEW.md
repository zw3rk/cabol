# REVIEW — CU-208-helios-time-lock x cardalog (W1 review round 1)

**VERDICT: ACCEPT** — to be recorded `accepted-pending-route` (a6_confirmed: true; the
pre-lock `cardalog check` route rejects the locked surface, the rejection was reproduced
byte-identically this session, and every locked-surface form the artifact uses is
authority-sanctioned). Two non-blocking header reconciliation observations (R1-F1, R1-F2)
are routed to the integration gate per the pilot-t17 S-9 disposition; if the controller
instead rules them per-artifact defects, the exact one-line corrections are named below.

- Unit / cell: `CU-208-helios-time-lock` x cardalog (corpus row CC-0208, category Vesting / timelock, license unknown)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.clog` (100 lines)
- Artifact sha256 (recomputed this session): `07936be231b694795d80d5600d545b8c3e405147367d6477754cd1d04b8906f5` — matches the ask, `coverage.jsonl` CU-208/cardalog row, and the unit's records
- Review round: W1 r1 (campaign plan T-14/T-21); revise rounds used: 0 of 2
- Reviewer identity: model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch `integration/corpus-idiomatic-translation-20260917`
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes)
- Bias control (plan §9): the translator's self-report is not in the repo and was not requested or reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated strictly as claims and audited against primary evidence; none was credited as proof.

Source of record (read in full, 41 lines, never executed):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/wowica/helios-time-lock/877a24b54b6d/validator.hl`,
sha256 recomputed `6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893` — matches the ask, artifact header (`.clog:6`), SOURCE.md:9, and the `catalogue-map.jsonl` CC-0208 row. The pinned commit `877a24b54b6d…` matches `.corpus-provenance.json:6` of the checkout.

---

## 1. Class 1 — Fidelity: PASS (no findings)

Full source→artifact trace (source line numbers from `validator.hl` as read this session;
artifact line numbers from the `.clog`):

| Source element | Source lines | Artifact trace | Status |
|---|---|---|---|
| `spending time_lock` purpose + validator name | 1 | `% purpose: spending` (`.clog:8`); `spending_script/2` head (`.clog:81,95`); entry `time_lock/1` (`.clog:65,70,77,91`) | exact; purpose never swapped |
| `struct Datum {lockUntil: Time, owner: PubKeyHash, beneficiary: PubKeyHash}` | 3–7 | `time_lock_datum(LockUntil, _Owner, Beneficiary)` / `time_lock_datum(LockUntil, Owner, _Beneficiary)` (`.clog:82,96`) — source field order preserved | exact |
| `main(datum, ctx)` — no redeemer parameter | 18 | `_Redeemer` named ignore (`.clog:80,94`), recorded at `.clog:41-43` | exact |
| `tx = ctx.tx` | 19 | `TxInfo` bound in head (`.clog:79,93`) | exact |
| `hasTimeLockPassed = tx.time_range.is_after(datum.lockUntil)` | 20 | `tx_validity_start(TxInfo, From), From > LockUntil` (`.clog:84-85`) | exact on all finite bounds — independently re-derived below |
| if-arm: `traceIfFalse(…, tx.is_signed_by(datum.beneficiary))` | 22–24 | clause 1: `tx_signer(TxInfo, Beneficiary)` (`.clog:86`) | exact |
| else-arm: `traceIfFalse(…, tx.is_signed_by(datum.owner))` | 25–28 | clause 2: guard `LockUntil >= From` + `tx_signer(TxInfo, Owner)` (`.clog:98-100`) | exact complement of clause 1's guard on integers |
| `traceIfFalse` helper | 9–16 | elided; recorded at `.clog:55-58` and LIMITATIONS cardalog bullet 1 | honest elision — verified pure instrumentation: returns `test` unchanged, only prints on failure; acceptance relation unchanged |
| consts `TIME_LOCK/OWNER/BENEFICIARY/DATUM` | 31–41 | not translated; recorded at `.clog:59-63` and LIMITATIONS bullet 3 | verified deployment placeholders: `validator.js:29-32` (`changeParam("TIME_LOCK"/"OWNER"/"BENEFICIARY", …)`, line 29 is the `// Sets values for the Datum` comment); no hex literals fabricated anywhere in the artifact |

**Boundary semantics independently re-derived (not credited from the records).** The repo
pins `@hyperionbt/helios` `0.10.6` (`package-lock.json:23` — verified: line 23 is
`"version": "0.10.6"` in the dependencies block; node_modules block line 16 same). I
fetched `https://raw.githubusercontent.com/HeliosLang/compiler/v0.10.6/src/ir-defs.js`
(3750 lines; sha256 of fetched copy `836762fc40c2212585d7cab6bc908e69394477d55ed6a4ef565be84a8355c83a`):

- line 3103: `add(new RawFunc("__helios__timerange__is_after",` — the header's cited range 3103–3129 is exact;
- lines 3109–3111: `extType 0` (NegInf) → `false` — LIMITATIONS' cited range 3109–3111 is exact; routes to else-arm (owner), as LIMITATIONS says;
- lines 3113–3115: `extType 2` (PosInf) → `true` → if-arm (beneficiary);
- line 3119: closed lower bound → `lessThanInteger(t, bound)` i.e. `lockUntil < rawLower`;
- line 3120: open lower bound → `lessThanEqualsInteger(t, bound)` i.e. `lockUntil <= rawLower`.

Phase 8 authority LD-D1 (extracted from `PHASE8-DESIGN-ACTIONS.html` this session):
"`tx_validity_start/2` produces a ground arbitrary-precision integer, using the same
closed t and open t + 1 rules as the other frontends. It fails for an infinite or
malformed lower bound and supplies no sentinel."

Composition: closed bound b → `From = b`, source arm ⇔ `lockUntil < b` ⇔ `From > LockUntil`;
open bound L → `From = L+1`, source arm ⇔ `lockUntil <= L` ⇔ `lockUntil < L+1` ⇔ `From > LockUntil`.
So `.clog:85` `From > LockUntil` is the source's if-arm **exactly** for both bound kinds,
and `.clog:99` `LockUntil >= From` is its exact integer complement (the source's else-arm).
Infinite lower bound: source routes to an arm; cardalog `tx_validity_start/2` fails, both
clauses reject — strictly stronger, and LIMITATIONS cardalog bullet 2 says exactly that,
with the CLG-17-required net relation sentence ("neither weaker nor stronger … on all
finite validity lower bounds …; strictly stronger (rejects) only on infinite-lower-bound
transactions") — verified accurate, not overstated.

Robustness across the pin range: I also fetched v0.10.15 (`^0.10` newest; sha256 of fetched
copy `21de74a154f372ed8e700277fe91cf3ac9d4dc906dc211c28aa99959c4f0dde6`); `is_after` is at
line 3123 there with identical NegInf/PosInf/closed/open semantics — the strict mapping does
not depend on the 0.10.6-vs-0.10.15 resolution difference between this lane and the sibling
cabol lane.

Semidet check (CLG-03 / authority `export_validator/1` "one input with semidet success"):
the two clause guards `From > LockUntil` and `LockUntil >= From` are mutually exclusive on
ground integers, and `From` is single-valued via `tx_validity_start/2`, so at most one clause
can succeed — semidet preserved despite the two-clause branch form.

Corpus driver corroboration: `validator.js:23` `(new Date()).getTime() + 1000*60*5` confirms
`Time` is POSIX milliseconds (header `.clog:15` claim); `example/03-spend-success.sh:37` /
`02-spend-fail.sh:35` pass `--invalid-before ${currentSlot}` with `currentSlot=""` template
placeholders — no boundary tick pinned by the drivers, so the helper source (verified above)
is the decisive grounding, consistent with CLG-16's pin-by-helper rule.

No policy-bearing literal, branch, operator, or state transition is missing, altered, or
inverted without a LIMITATIONS entry. No silent simplification found.

## 2. Class 2 — Surface legality: PASS (no findings)

Form inventory, each matched against its sanction:

| Artifact form | Lines | Sanction |
|---|---|---|
| `%` provenance + explanation comments only | 1–63, 73–76, 88–90 | CLG-01; no `/*`, `#`, or slash comments anywhere (verified by scan) |
| `:- module(cu208_helios_time_lock, [time_lock/1]).` | 65 | fixture:1 form; module name = unit snake identifier, same convention as accepted CU-041 (`cu041_cardano_foundation_template_vesting_aike`) and CU-112 (`cu112_opshin_example_vesting`); CLG-02 |
| `:- use_module(cardano_plutus_v3).` | 66 | fixture:2; CLG-02 |
| `:- use_module(time_lock_datum_v1).` | 67 | fixture:3 pattern (`vesting_datum_v1`); `<contract>_datum_v1` convention (CU-112 `vesting_params_v1`); unresolvable-at-base-commit status recorded per CLG-15 last table row (LIMITATIONS bullet 4) |
| `:- plutus(v3).` / `:- export_validator(time_lock/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` | 69–71 | fixture:5–7 verbatim forms; CLG-02/03/13; directive order exact |
| Nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(time_lock_datum(…))))` | 77–83, 91–97 | fixture:10–17 pattern; CLG-03/CLG-04; `time_lock_datum/3` three-field shape follows accepted CU-041 `vesting_datum(LockUntil, Owner, Beneficiary)`/3 (CU-041 `.clog:84-93`) |
| Named ignores `_Redeemer`, `_TxOutRef`, `_Owner`, `_Beneficiary` | 80–82, 94–96 | fixture:13–14; CLG-05 (each once per clause, never rebound; policy fields bound) |
| `tx_validity_start(TxInfo, From)` | 84, 98 | fixture:19; CLG-07 ("Only `tx_validity_start/2` is attested on the locked surface") |
| `From > LockUntil` | 85 | CLG-16 DO spelling verbatim (CU-041 `.clog:92-93`, r1/r2 ACCEPT) — verified in CU-041 this session |
| `LockUntil >= From` | 99 | CLG-07/CU-112 `>=` family (CU-112 `.clog:92-93` `From >= Deadline`, r1 ACCEPT); reversed operand order attested (CLG-11 `2 <= Count`, FC03 `port.clog:13`); comparison after grounding |
| `tx_signer(TxInfo, Beneficiary/Owner)` | 86, 100 | fixture:18; CLG-06; no local re-declaration of imported relations |
| Two alternative clauses of the entry predicate as the branch form | 77–100 | CLG-08 ("one clause per case"; LD-D1 "a failing clause lets the next try"); no `->`, `;`, `!`, `once/1` |
| No facts, no hex literals, no aggregates, no helper directives, no inline schemas, no negation | — | CLG-10/11/12/15 discipline; nothing fabricated for the deployment consts (A7 clean: no pseudo-imports, no embedded UPLC) |

Forbidden-form scan (command in §7): zero hits in code lines for `->`, `;`, `!`, `\+`,
`not(`, `once(`, `findall(`, `forall(`, `bagof(`, `setof(`, `call(`, `=..`, `assert(`,
`retract(`, `/*`, `#`-comments, `PaymentKeyHash(`, `DIM`, `PIC`, `USES` — the ten matches
are all inside `%` comment prose (e.g. `.clog:29` "NegInf -> false"). No cross-language
leakage; no invented syntax; no dossier-draft forms.

Route behavior was NOT used as the legality test (per the ask and A6): the rejection stems
from the fixture's own `module/2` export-list `[` — the locked fixture itself fails the same
route at `1:33` with the identical diagnostic class (HARNESS.md baseline; style guide
"Read first" item 1). I verified the locked fixture's sha256 this session:
`a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — matches the style
guide's recorded value and `test/family/locked_fc01/manifest.json` cardalog entry (lines 17–22).

## 3. Class 3 — Idiomaticity: PASS (no findings)

Reads like the locked fixture and its accepted siblings: identical directive skeleton and
nested-head layout; policy-descriptive lowercase snake_case names, meaningful uppercase
variables (CLG-14); entry keeps the source validator's name `time_lock` (CLG-03: name free,
should describe the policy); per-clause comments cite exact source lines like the fixture's
single explanatory comment and FC05's header style (CLG-01); body goal order mirrors the
source's evaluation order (fence first, then signer — the source computes
`hasTimeLockPassed` at line 20 before the arm checks at 22–28), with the comparison after
grounding as CLG-07 requires. The pre-lock FC00–FC07 examples (`FC01-vesting/cardalog/claim.clog`
m8-narrowing style; `FC06-htlc-hashlock/cardalog/dispatch.clog:21-24`) were consulted for
layout/literal discipline only, per the style guide's two-strata rule — the artifact
correctly does not copy their entry/boundary spelling. `tx_validity_strict_after/1`
(FC06 dispatch:24) was available as the alternative CLG-16 spelling; the artifact's chosen
`From > LockUntil` is the CU-041-accepted spelling — equally sanctioned, no preference
finding.

## 4. Class 4 — Honesty: PASS (no findings)

Every testable claim in the cardalog records was audited against primary evidence; all
accurate, none credited as proof:

- Header citation `package-lock.json:23` → verified `"version": "0.10.6"` at that exact line.
- Header citation `validator.js:29-32` → verified (comment line 29 + three `changeParam` calls 30–32).
- Header citation Helios `src/ir-defs.js:3103-3129` + NegInf/PosInf behavior → verified line-exact by independent fetch (§1).
- LIMITATIONS citation `ir-defs.js:3109-3111` (NegInf → owner arm) → verified line-exact.
- LIMITATIONS citation `package.json:11` ISC and `.corpus-provenance.json:9` `license_files: []` → both verified exact.
- LIMITATIONS "corpus checkout contains no Helios compiler source" → verified (checkout has no `node_modules`; `dist/` holds only `.gitignore`; no `ir-defs*` anywhere in the checkout).
- LIMITATIONS "HARNESS.md baseline: today's checker rejects locked forms" → verified (HARNESS.md §Surface-baseline caveat).
- LIMITATIONS net-relation sentence → independently re-derived and confirmed (§1).
- LIMITATIONS "No compile/check was run, per lane law" → a negative claim about lane conduct, not verifiable from the repo; no contradicting evidence (coverage.jsonl shows the controller-run gate dated 2026-09-23).
- SOURCE.md cardalog: artifact path correct; "Purpose (source): spending" correct (validator.hl:1); "Provenance verified by lane: yes" consistent with my independent hash verification.
- No overstated fidelity: the artifact claims neither route acceptance nor resolvable datum modules; the pending-route posture is claimed exactly where A6/CLG-15 allow it.
- Lane uncertainties section honestly surfaces the ISC-vs-unknown license discrepancy and the lane-id convention conflict instead of hiding them.

## 5. Class 5 — License/provenance: PASS with two reconciliation observations (R1-F1, R1-F2)

A1 header census (`.clog:1-12`): unit-id ✓, corpus-row CC-0208 ✓, source-repo ✓,
source-commit ✓ (matches `.corpus-provenance.json:6` and catalogue row), source-path ✓,
source-sha256 ✓ (independently recomputed), license ✓ (`unknown` — matches catalogue-map
CC-0208 row), purpose ✓ (`spending` — validator.hl:1), base-commit ✓ (matches
`campaign.lock.json` `campaign_base_commit`), date ⚠ (R1-F2), lane ⚠ (R1-F1), reviewer ✓
(`queued` — correct for round 1 per CLG-19.1 and the ask; this artifact has had no earlier
review round).

A8 license hygiene: row license `unknown`; the catalogue row records the explicit user
promotion decision ("PROMOTED 2026-09-23: explicit user license decision (directive 'all'
on the reported ruling list)"), matching commit `e7d9a30f7` ("license rulings applied (24
rows promoted per user directive)"). Not GPL/AGPL; user decision recorded → hygiene satisfied.
The lane's ISC observation (npm wrapper `package.json:11`, no LICENSE file at the pinned
commit) is verified accurate and honestly flagged for controller reconciliation (R1-F3).

### R1-F1 (non-blocking, integration-gate reconciliation; S-9 class)
Header `.clog:11` `% lane: w1-cc-0208-cardalog` vs `coverage.jsonl` CU-208/cardalog row
`"lane": "w1-cu-208-cardalog"`. This is the identical mismatch class already adjudicated by
the whole-pilot review: pilot-t17 REVIEW.md:424–427 (S-9) — "Lane-id scheme mismatch
confirmed … (artifact headers `pilot-cc-NNNN-lang` vs coverage `pilot-cu-NNNN-lang`);
STATUS item 2 already queues the reconciliation — verified as real, keep it at the
integration gate." The pattern is wave-wide, not artifact-specific: every W1 `.clog` header
I sampled carries the work-order shape (CU-001 `w1-cc-0001-cardalog`, CU-021/022/025/026/030/031/037/038/039/040/042/061 `w1-cc-NNNN-cardalog`, pilot-reused CU-005/017/019/029/032/041/084 `pilot-cc-NNNN-cardalog`). The lane disclosed the conflict
(LIMITATIONS cardalog "Lane uncertainties": "CLG-19.2's unit-based convention would spell
wave-cu-208-helios-time-lock-cardalog — work order wins"). Note the conflict is three-way
(CLG-19.2 literal shape `wave-<unit-slug>-cardalog` ≠ coverage shape `w1-cu-208-cardalog` ≠
header shape `w1-cc-0208-cardalog`), so only a controller ruling can resolve it. Disposition:
integration-gate reconciliation per S-9. If the controller rules it a per-artifact defect,
the exact correction is: `.clog:11` → `% lane: w1-cu-208-cardalog` (the coverage.jsonl value).

### R1-F2 (non-blocking, integration-gate reconciliation; same class as R1-F1)
Header `.clog:10` `% date: 2026-09-22` conflicts with the campaign's own authoring record:
SOURCE.md:12 "Translation date: 2026-09-23"; coverage.jsonl CU-208 rows `"date": "2026-09-23"`;
authoring commit `6697c680e` dated 2026-09-23 13:03:14 +0900; W1 selection commit `d22c4a3d6`
dated 2026-09-23 09:36:35 +0900 (authoring cannot precede selection); artifact file mtime
Sep 23 12:58. The value is uniform across every W1 `.clog` header sampled (all
`% date: 2026-09-22`) — a work-order-pinned wave-wide token (2026-09-22 is also the
campaign Stage-0 record date in campaign.lock.json/HARNESS.md, and the date token this very
review's ask pins for the reviewer identity). Unlike the lane id, the date discrepancy was
not surfaced in the lane's uncertainties. Disposition: integration-gate reconciliation
alongside S-9; a single-artifact revise cannot deviate from a wave-wide pinned token without
a controller ruling. If the controller rules it a per-artifact defect, the exact correction
is: `.clog:10` → `% date: 2026-09-23`.

## 6. Class 6 — Parse evidence: PASS (no findings)

VERIFICATION.md cardalog section (lines 23–28) records: command
`dune exec cardalog -- check <artifact>` "(executed via _build/install/default/bin/cardalog)",
exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.clog:65:35-65:35: invalid character '['`,
at surface-baseline pin `2c2700dcc…` (VERIFICATION.md:4).

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.clog:65:35-65:35: invalid character '['
EXIT: 1
```

Byte-identical to VERIFICATION.md:28 and to the coverage.jsonl row's `diagnostic` field
(`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`). The
cited position is real: `.clog:65` is `:- module(cu208_helios_time_lock, [time_lock/1]).`
and column 35 is the `[` character (verified by extraction). That token is the locked
fixture's own module-list form (fixture:1 fails the same route at 1:33 with the same
`invalid character '['` per HARNESS.md/style-guide baseline), so the rejection stems from a
sanctioned form → A6 credit, not a defect.

### R1-F4 (informational — reproduction validity note)
Per law I did not run `dune build`/`make`; the existing binary `_build/default/src/cardalog/cardalog_main.exe`
has mtime Sep 14 08:45, earlier than the base commit's authoring date (2026-09-18 20:58 +0900).
Validity of attributing the reproduction to the pin: `git log --oneline 2c2700dcc..HEAD -- src/cardalog`
is empty and `git status --porcelain src/cardalog` is clean — no cardalog source change
between base and HEAD — and my output is byte-identical to the gate the controller recorded
at the pin on 2026-09-23. The binary did not report itself missing or stale.

## A6 determination

**a6_confirmed: true.**
(a) Every locked-surface form the artifact uses is sanctioned — form-by-form inventory in §2;
the single rejected token (`[` of the `module/2` export list, `.clog:65:35`) is the locked
fixture's own form (fixture:1, baseline error 1:33).
(b) The parse failure is reproduced this session (exact command + output above) and logged
in VERIFICATION.md with exit code, mechanical state, and first diagnostic at the baseline pin.

## Findings summary

| Id | Class | Blocking? | Content |
|---|---|---|---|
| R1-F1 | 5 | no (S-9-adjudicated class → integration gate) | header lane `w1-cc-0208-cardalog` vs coverage `w1-cu-208-cardalog`; wave-wide; disclosed by lane; three-way convention conflict needs controller ruling; exact correction named if ruled per-artifact |
| R1-F2 | 5 | no (same class/disposition) | header date `2026-09-22` vs SOURCE.md/coverage/git/mtime `2026-09-23`; wave-wide pinned token; exact correction named if ruled per-artifact |
| R1-F3 | 5 | no (informational) | row license `unknown` with recorded user promotion ruling; npm wrapper `package.json:11` declares ISC, no LICENSE file at pin (`.corpus-provenance.json:9`); lane flagged honestly; controller may reconcile the registry |
| R1-F4 | 6 | no (informational) | pre-existing binary mtime Sep 14 predates base-commit date; reproduction attributed to the pin because `src/cardalog` is unchanged base→HEAD, clean, and output is identical to the recorded gate |
| R1-F5 | 1 | no (positive verification record) | strict-fence grounding re-derived end-to-end from the pinned Helios v0.10.6 source (fetched), Phase 8 LD-D1, and CU-041:92-93; all artifact/LIMITATIONS line citations exact; no semantics drift in v0.10.15 |

No class-1/2/3/4 defect found. Verdict **ACCEPT**, to be recorded `accepted-pending-route`
(route rejects at the pre-lock surface; A6 satisfied).

## 7. Checks run (this session, exact commands)

1. `shasum -a 256 <artifact .clog> <corpus validator.hl>` → `07936be2…` / `6c604429…` — both match the records of the ask.
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.clog; echo EXIT: $?` → diagnostic `CLOG-LC2-E-PARSE …65:35-65:35: invalid character '['`, `EXIT: 1` — identical to VERIFICATION.md:28 and coverage.jsonl.
3. Full read: `validator.hl` (41 lines), artifact `.clog` (100 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, locked fixture `.clog` (20 lines), `sections/cardalog.md` (CLG-01..19), REVIEW-RUBRIC.md, HARNESS.md:1-60, FC01 `claim.clog`.
4. `awk 'NR==65 … substr($0,35,1)' <artifact>` → line 65 is the module directive; col 35 char is `[`.
5. Corpus citation spot-checks: `grep -n "0.10.6\|hyperionbt" package-lock.json` (lines 12,15,16,17,22,23,24); `grep -n "changeParam" validator.js` (30,31,32); `grep -n "license" package.json` (11: ISC); `grep -n "license_files" .corpus-provenance.json` (9: []); `sed -n '25,40p' validator.js`; `sed -n '20,26p'` + timing greps over `example/0*.sh`.
6. `curl -sL https://raw.githubusercontent.com/HeliosLang/compiler/v0.10.6/src/ir-defs.js` + `sed -n '3095,3135p'` → is_after definition line-exact (3103 start; 3109-3111 NegInf→false; 3113-3115 PosInf→true; 3119 closed `<`; 3120 open `<=`); same for v0.10.15 (`grep -n __helios__timerange__is_after` → 3123, identical arms). Fetched-copy hashes recorded in §1.
7. Phase 8 authority extraction: python3 tag-strip + context search over `PHASE8-DESIGN-ACTIONS.html` for `tx_validity_start`, `open bound`, `infinite`, `LD-D1`, `LD-D2` → LD-D1 contract text quoted in §1.
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…` matches style-guide record; `sed -n '17,24p' test/family/locked_fc01/manifest.json` → cardalog entry sha identical.
9. Precedent reads: CU-041 `.clog:80-93` (vesting_datum/3 + `From > LockUntil`) and directives; CU-112 `.clog:85-93` (`From >= Deadline`, vesting_params_v1) and directives; FC06 `dispatch.clog:20-26` (line 24 `tx_validity_strict_after`).
10. Forbidden-form scan over the artifact: `grep -nE -- '->|;|!|\\\+|\bnot\(|\bonce\(|\bfindall\(|\bforall\(|\bbagof\(|\bsetof\(|\bcall\(|=\.\.|\bassert\(|\bretract\(|/\*|^\s*#|PaymentKeyHash\(|\bDIM\b|\bPIC\b|\bUSES\b'` → 10 matches, all inside `%` comment prose; zero in code lines 65–100.
11. Ledger reads (read-only, never written): `grep CU-208 units.jsonl coverage.jsonl`, `grep CC-0208 catalogue-map.jsonl`, `cat campaign.lock.json` head; pilot-t17 REVIEW.md:415-445 (S-9 verbatim).
12. Header census: `grep "^% lane:\|^% date:"` over all `examples/corpus-idiomatic/cardano-2026-08-29/CU-*/*.clog` → wave-wide uniformity of `w1-cc-NNNN`/`pilot-cc-NNNN` shapes and `2026-09-22`.
13. Reproduction-validity: `git show -s 2c2700dcc` (2026-09-18 20:58 +0900); `git log --oneline 2c2700dcc..HEAD -- src/cardalog` (empty); `git status --porcelain src/cardalog` (clean); `git log --format=… -3 6697c680e` (authoring 2026-09-23 13:03 +0900); `ls -la` binary stamps.
14. `find` over the corpus checkout for `ir-defs*`/`node_modules` → none (LIMITATIONS claim verified).

## 8. What I did NOT check

- No `dune build`, no `make`, no parser/checker rebuild (ask law); no `cardalog plan`/`compile` beyond the single `check` route the ask names; no corpus code executed (read/list only).
- The Helios verification used the GitHub tag sources (v0.10.6, v0.10.15), not the npm tarball resolved by `package-lock.json`'s integrity hash — I did not download or hash-verify the tarball.
- The lanes' W1 work orders are not in the repo (only `WORK-ORDER-TEMPLATE.md`); the claim that the work order pinned the lane-id/date header values is inferred from wave-wide uniformity (check 12), the lanes' disclosures, and the S-9 record — not read directly.
- The negative claim "no compile/check was run by the lane" is not verifiable from the repo; reported as unverifiable, with no contradicting evidence.
- The `time_lock_datum_v1` product does not exist at the base commit; its field typing (two payment key hashes + POSIX integer) is verified only as convention-consistency with accepted CU-041/CU-112 headers — the real schema check belongs to the post-route gate (recorded pending-route gap).
- Sibling-language artifacts (.abas/.cabol/.karda/.pascard) and their LIMITATIONS/VERIFICATION sections: out of scope for this ask (read only where they carried cardalog-relevant context, e.g. the license and pin observations); their verdicts are other reviewers'.
- The controller-side act of recording the verdict (review-log.jsonl/coverage) — never touched, per law.
