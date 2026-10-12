# RESIDUAL-CLOSURE 2026-10-05 — status ledger

Authority: `RESIDUAL-CLOSURE-2026-10-05.goal` (§0 success definition, §2
stage table). This ledger records stage state; the goal governs scope.
Predecessor: GAP-CLOSURE-2026-10-03 (CLOSED, `gap-closure-2026-10-03/CLOSE-REPORT.md`).

## Stage 0 (R0 baseline) — COMPLETE 2026-10-07

Campaign HEAD at baseline: `7b2b7f28f` (post-midnight-mre M2b/M3 book
commit). Campaign dir: `lode/language-family/residual-closure-2026-10-05/`.

| Item | Record |
|------|--------|
| Fixture pins | `fixture-pins-stage0.txt` — 5/5 sha256 verified at HEAD (locked fixtures byte-exact) |
| Fixture route baseline | all five locked fixtures PASS their routes (cabol/pascard/adabasic `parse`, karda/cardalog `check`, exit 0) — the QR-wave record holds; lanes record before/after, bytes AND exits unchanged |
| 770-row sweep baseline | `sweep-stage0-baseline.jsonl` — 770 HOLD / 0 IMPROVE / 0 REGRESS (154×5) |
| Gap census snapshot | `census-stage0.json` — 7,882 bullets (adabasic 1498, cabol 1480, cardalog 1653, karda 1572, pascard 1679); close re-census expected to DROP once R1 re-expression lands |
| Base-test-failures record | `base-test-failures.txt` — **17 signatures** (goal asked to re-confirm 13): the 13 gap-closure signatures all reproduce + 4 INHERITED at this HEAD, each with provenance in the record: adabasic-installed-api:{0,1,8} (stale syntax_ast.mli digest pins masked by the _build/install cache class, surfaced by the first fresh full build; owner: trivial re-pin, controller-booked) and lsp_compile_helper:5 (midnight-M2b map-evidence interaction, landed after the gap-closure close, never controller-gated; owner: midnight track ruling). NOT residual-lane regressions; merge gates demand no signature beyond these 17 |
| Lane machinery | `lane-merge.sh` adapted for res stages (branch `family/<slug>-res01`, dossier `lode/critical-review/residual-closure-<stage>/<slug>/`, outputs into this dir, base record = the 17-signature file) |
| R1 work orders | 12 lanes / 102 rows, class split verified == goal §0.1 (`work-orders/gen-r1.py`; WO-K1..K4, L1, L2a, L2b, C1, C2, CD, A1, P1). Defect ticket CD = cabol int_of_string on 2^63-1 (`src/parser/lexer.mll:230,258`). cabol substrate ACL = `src/parser/` + `src/cps/` + root test files (NOT `src/cabol/` — gap-closure script-gate lesson applied) |
| Script-review gate | r1-authoring workflow + WO package reviewed by fresh-context GLM-5.3 (senior-reviewer): REVISE → 2 blockers (untracked package; missing base record) + 1 major (residuals-report.html relative path) + 4 minors fixed (HARNESS.md path, lane-keyed provenance headings, base rev-parse guard); findings 1–3 resolved before submission. Round 2 (r1-review workflow + apply-dispositions.py): REVISE → F1 blocker (ROOT parents[4]→parents[3]) + F2/F3 majors (parse_exit int; verdict-line pin) + F7 minors fixed at ce390e1cd; focused re-gate **ACCEPT** (F1/F2 proven by execution, F3 cross-checked vs lane-merge parser; ledger byte-identical on no-op dry runs, both flip paths type-verified, tree restored clean). apply-dispositions.py dry-run found + fixed a reverse-direction os.replace that would have destroyed the ledger on first real use |

### Controller-booked (inherited, outside R1 lane scope)

- adabasic-installed-api digest re-pin (test/adabasic, 3 cases) — mechanical
  cleanup lane or fold into a later adabasic lane.
- lsp_compile_helper:5 midnight map-evidence expectation — midnight-track
  ruling (update expectation vs fix preview path); flagged to that track.

## Stage R1 (residuals) — AUTHORING COMPLETE 2026-10-07, reviews in flight

Authoring batch: 12/12 lanes done, 0 partial, 0 blocked (run
dwfrun-f472aec1; one provider stop on Flash-quota 1310 mid-flight, resumed
clean per user direction — journal replay, worktree edits preserved).
Worker-tallied dispositions: **49 accepted / 53 recorded-gap** of 102
(unverified until the review wave + merge gates). Per lane: K1 0/17
(all no-export postures, correct refusals), K2 0/14 (diagnosis corrected:
comment-only artifacts, route-selection KARD-E2400 — not list-traversal),
K3 11/13 (checker fix: exact-canonical module resolution for case-colliding
siblings, src/karda/locked_surface.ml:1445-1466), K4 5/9 (declared-field
alignments), L1 0/14 (strict-`<` = queued controller decision; arithmetic
premise falsified), L2A 4/4 (CLG-11 aggregates count/2 sum/3 shipped on
the check route), L2B 2/2 (mode-law artifact fixes), C1 13/13 (re-spellings
incl. TX-INPUT→TX-INPUTS reserved-word fix, two mis-diagnosed rows were
missing periods), C2 10/10 (re-leveling to 01/05/10 families), CD 1/1
(located literal-range refusals; Z-parse recorded-blocked on int-carrier
AST), A1 3/3 (stale class card — real blockers were ELSE-mandatory IF and
keyword collisions), P1 0/2 (all sanctioned shapes measured refusing).

Controller notes: register proposals collide as predicted (2×KRD-24, 2×CLG-23,
2×CBL-36) — controller numbering at stage exit; K1 found 6 artifacts with
stale pre-KRD-23 citations (left frozen, conclusions verified standing);
several lanes flag coverage.jsonl absolute-path rows (~43) making worktree
sweeps under-count IMPROVE (conservative; post-merge sweeps measure truth);
K3/L2A/CD touched compiler surface — closest review attention.

Review wave COMPLETE (run dwfrun-d5d6fcb9): **10 ACCEPT / 2 REVISE / 0
REJECT** — every reviewer re-ran routes/pins/suites/sweeps independently
(dossiers on lane branches under
`lode/critical-review/residual-closure-r1/<slug>/REVIEW.md`, verdict lines
pinned). REVISE:
- **K1**: sole blocker = dispositions/ledger path-spelling mismatch (8
  rows); resolved CONTROLLER-side by the ledger normalization (d5511ac6c) +
  flip-script reciprocal normalization — round-2 focused re-review ACCEPT
  (17/17 dispositions validate against the live ledger; dossier
  REVIEW-R2.md at 51c5a159a; lane branch untouched).
- **L2A**: new failing signature `ox-h11-installed-client:1` (public mli
  digest pin broken by the aggregates field; report's 17=17 claim false
  under --force, unmentioned) — Flash fix round dispatched per the
  gate-approved package (re-pin precedent 7df9a6c5d + provenance comment +
  mechanism-naming report correction; + 2 minors: stale manifest positions
  in dispositions, double-producer register wording).

Cross-cutting controller actions from the wave: ledger artifact keys
normalized repo-relative (225 absolute prefixes, sha/states verified —
d5511ac6c; fixes the worktree-sweep wrong-copy class and the flip-abort
class); apply-dispositions.py reciprocal normalization (collision-guarded,
focused-gate ACCEPT). Reviewer-flagged backlog (non-blocking): stale
'mechanical state' headers in some VERIFICATION.md; KARD-E2400 legacy
rendering without span; test_generated_properties property failure
reproduces at base (not a suite:case signature).

Process incident (recorded honestly): the first merge-drain attempt raced
a controller commit — the drain's `git merge --no-commit` for k2 was
consumed by a concurrent status-ledger commit, producing an accidental
merge commit with the wrong message (reset away; all six gates had run
green on that merged tree before the drain stopped at its own commit
step). Law recorded: no controller commits while a merge drain is active.

## R1 stage exit — 2026-10-07 (L2A closure pending)

- Merge drain: 11 ACCEPT lanes merged serially, all gates green
  (905f5e427); provenance-conflict resolver added to lane-merge.sh
  (8 shared-unit conflicts resolved mechanically).
- Scripted ledger flip with --verify: 98 rows terminal — 45 accepted
  (every row's route re-run, exit 0) / 53 recorded-gap (cf9c570a1).
- Boundary sweep: 770 HOLD / 0 IMPROVE / 0 REGRESS
  (sweep-r1-boundary.jsonl). Census-r1-exit: 7,972 bullets (+90 — the
  sharpened notes; close-time DROP expected after R2-R4).
- Registers applied with numbering audit: KRD-24/25/26, CBL-36/37/38,
  CLG-23/24, ABA-29 + amendments KRD-14, KRD-16, CBL-17, ABA-11, PAS-11,
  CLG-21 (9aed182ee); CLG-11 aggregates amendment deferred to L2A's merge.
- Readiness + corpus STATUS updated (fa4649e0e).
- CLOSED 2026-10-08: L2A fix round done (digest re-pinned through the
  test's own pipeline, mechanism-named report correction) → round-2
  focused re-review ACCEPT (b92ce8943) → merge b914fc288 (gates green,
  sweep IMPROVE exactly its 4 rows) → CLG-11 aggregates amendment applied
  (08c6b1907) → final flip with --verify (d00fb2237).
  **R1 final: 102/102 terminal — 717 accepted / 53 recorded-gap /
  0 pending; final sweep 770 HOLD / 0 IMPROVE / 0 REGRESS
  (sweep-r1-final.jsonl).**
- Reviewer-flagged for the controller backlog: reg-c07 lexer-columns
  flake flaked even isolated (no concurrent dune, no leftover temp file —
  worth a look); test/property GENERATED-PROPERTY-FAILED line while the
  suite still finishes OK in dune's accounting.

| Lane | Class(es) | Rows | State |
|------|-----------|------|-------|
| K1 | karda KARD-E2832 (checker) | 17 | pending dispatch |
| K2 | karda vector-empty (lowering) | 14 | pending dispatch |
| K3 | karda KARD-E2830 (checker) | 13 | pending dispatch |
| K4 | karda KARD-E2826 (checker) | 9 | pending dispatch |
| L1 | cardalog CLOG-LC2-E-PARSE (parser) | 14 | pending dispatch |
| L2a | cardalog CLG-11 (parser) | 4 | pending dispatch |
| L2b | cardalog CLOG-E3009 (checker) | 2 | pending dispatch |
| C1 | cabol CABOL-SYNTAX-ERROR (parser) | 13 | pending dispatch |
| C2 | cabol CABOL-PARSE-041 (parser) | 10 | pending dispatch |
| CD | cabol int_of_string defect | 1 | pending dispatch |
| A1 | adabasic ABAS-E2101 (parser) | 3 | pending dispatch |
| P1 | pascard PASC-E2001 + P5-E010 | 2 | pending dispatch |

## Stage R2 (lowering) — AUTHORING COMPLETE 2026-10-08, review wave gated

3/3 lanes done (run dwfrun-1805e798; one controller ruling mid-flight:
dwfq-1805e798-1 granted CO a scoped additive ACL amendment for the QR-era
test asserting the very gate its WO orders closed — flipped to three
value-level tests, failure set back to exactly the 17 base signatures):
- **CO shipped** — IS [NOT] OMITTED lowers to a Constr-tag presence probe
  (transform_expr.ml:2293/:2452); CEK truth table + located refusals;
  residuals recorded (OCCURS DYNAMIC / OPTIONAL need src/common ADT
  carriers — runtime fail-closed, register DON'Ts proposed).
- **AD shipped** — initialized DIM lowers via basic_datum_module.ml
  rewriting DIM …AS <Type> = Ctx.Datum into the WITH-DATUM shape with
  mined-set records; E2285-E2289/E2218 located refusals; CU-133 compiles
  end-to-end; 90 further .abas artifacts refuse past the DIM at their next
  honest boundary (tallies recorded — R4-class follow-on surface).
- **CL recorded-with-design** — CLOG-LOCKED-ROUTE closes per the R10 law:
  the lock is design-self-sealing (checker state carries no Constr tags;
  relation semantics live in hand ports); report-only diff carries the
  joint L+T+S redesign (datum-module products pinning tags, per-relation
  semantics table, locked_lowering stratum, sanctioned fixture-flip
  conditions). Compile exit unchanged (1) — no stealth patch.

Controller fixes from the wave: CLG-23 double-booking repaired
(bc4de9f39 — L2B's rule header renumbered to CLG-24). Backlog:
driver-d2/d3 route-timeout flakes are load-sensitive on this host and
defeat the one-rerun law (suite is controller-owned — needs bound
recalibration or a serialized-runner decision).

### R2 review wave (dwfrun-8b8a0b62): 1 ACCEPT / 2 REVISE / 0 REJECT

- **CL ACCEPT** (merged 600a8bc, gates green) — recorded-with-design
  verified TRUE (every load-bearing citation checked against code;
  register-proposal DO example run through both real routes; worker logs
  audited for the scoped-out failure-set gate). Controller numbering: CL's
  proposed CLG-24 applies as **CLG-25** (bc4de9f39 moved the tail).
- **CO REVISE** — HIGH correctness defect DEMONSTRATED by the reviewer
  through the full pipeline: the root-depth probe branch reads the wrong
  data's tag for always-present roots (SPENDING payload pre-unwrapped by
  the S-02A preamble; REDEEMER arbitrary Data) → silently-wrong 'omitted'
  on present TAG-1 payloads / Constr-1 redeemers, runtime error on
  integer redeemers (all compile-refused pre-lane); report/register
  describe a wrapper-tag mechanism the top level doesn't implement. Fix
  round: refuse-or-constant the always-present roots + edge value-tests +
  honest text corrections.
- **AD REVISE** — HIGH report honesty: "CU-133 compiles end-to-end" is
  false (check-clean only; pre-existing AD-independent CTX-CORE compile
  boundary — reviewer proved the plain WITH DATUM spelling refuses
  identically; the capability itself compiles for residual-owned bodies,
  67KB UPLC). Report-only fix + optional E2213 span-equality over-refusal
  fix. 3 INFOs (dead arm, shadowing corner, lazy USES — last disclosed).

Fix rounds (combined workflow, Flash) gated then dispatched; round-2
re-reviews follow, then merges + R2 exit.

### R2 CLOSED 2026-10-08

All three lanes merged with green gates: CL 600a8bc (ACCEPT round 1),
CO 396da14 (REVISE→fix→round-2 ACCEPT df34ed84d), AD 422855a (REVISE→fix→
round-2 ACCEPT 02aef76e2). Registers applied at merge: CBL-33 amendment
(59e34be37, corrected proposal), CLG-25 (8f1ec70f3, renumbered from the
drafted CLG-24), ABA-27 amendment + ABA-30 (b39cf8aea, fix-round versions
with the corrected DO and span-blind DON'T; duplicate header cleaned
c6d794f3f). COMMON-LAWS fixture-route baseline UNCHANGED (no compile-lock
retirement shipped — CL closed recorded-with-design). Final sweep
sweep-r2-final.jsonl: 770 HOLD / 0 IMPROVE / 0 REGRESS. Stage outcomes:
goal §0.2 items — cardalog compile = recorded-with-design (terminal),
cabol IS OMITTED = shipped, adabasic DIM = shipped.

### R3 CLOSED 2026-10-12 — all four purposes ×5 languages

Wave 2 lanes all merged (xc/xp/xk/xl via drain; xa at eb5d97d after the
Conway-table fix round b37adb707 + round-2 ACCEPT eb59804ea). Registers:
CBL-40/PAS-25 (case-insensitivity ruling)/KRD-28 + KRD-15(2) closure/
CLG-27 (9a1a4a52c) + ABA-32/33/34 corrected-Conway (5c5bbaf19). Final
sweep sweep-r3-final.jsonl 770/770 HOLD. 22 recorded-gap notes refreshed
(c34d674b6). Zombie-runner incident found+fixed (13 orphaned d2 trees
from the XA reviewer's scratch base-check, 3d18h of standing load — the
driver route-timeout flake class's persistent component).

## Stages R4–RC, final gate — R4 next (parameterization design review FIRST)
