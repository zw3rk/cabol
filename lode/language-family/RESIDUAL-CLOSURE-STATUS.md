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

## Stage R4 (census classes) — parameterization CLOSED 2026-10-13, census-class wave MERGED 2026-10-13

Close report: `residual-closure-2026-10-05/CLOSE-REPORT.md`.

### R4 parameterization, P0 to P3

Design review first (`3fcd4369f`, GLM-5.3, 2026-10-12): taxonomy of 593
bullets (the goal says 583; the stage-0 census class holds 222). Decision:
compile-time parameter application from a deployment sidecar (option i-a).

| Part | Lanes | Reviews | Merge | Register | Result |
|------|-------|---------|-------|----------|--------|
| P0 substrate | `r4p0` | ACCEPT (`e252cf443`) | `34d75870d` | shared law SUB-PARAM-1 (`2f3660193`) | `Backend_config.script_params`, apply step, hash after apply (`f8fd322bf`) |
| P1 spellings | `r4p1a` `r4p1c` `r4p1k` `r4p1l` `r4p1p` | 4 ACCEPT; `r4p1c` REVISE (`b8efd738c`) then ACCEPT (`49b9d6dc4`) | `b0c2e10c0` `ed6874f3f` `4b2d96ce0` `8b3ef6d38` `a9f0677dc` | ABA-35, CBL-41, KRD-29, CLG-28, PAS-26 (`cf3946747`, `605f2a7bc`) | five spellings; sweep 770/770 HOLD; close `4dc72497f` |
| P2 re-expression | `r4p2a` `r4p2c` `r4p2k` `r4p2l` `r4p2p` | `a`, `l` ACCEPT; `c`, `k`, `p` REVISE then ACCEPT (`463b72323`, `507ad78ae`, `aaee41e2e`) | `128c7c424` `845e175f9` `3e3aba408` `4e2a84016` `f4f0a0655` | ABA-36 new; amendments to CBL-41, PAS-26, KRD-29, CLG-28 | 0 flips; 26 note refreshes (`5e5eafa67`, `d1bd32512`, `2f69eed17`); sweep 770/770 HOLD; close `47ab2c7a2` |
| P3 posture | `r4p3` | REVISE (`606af5437`) then ACCEPT (`148c814c6`) | `8b9c5fddd` | none | 69 bullets / 21 units at recorded posture (round 1 counted 62 / 16); 3 karda note refreshes (`b7480bf7c`); close `e312a5250` |

All reviews of P0 to P3 were by GLM-5.3 (dossier headers). Controller ruling
`9a7f03162` (2026-10-13): `reg-c07-lexer-columns:15` enters the base record
(18 signatures); it was introduced by the `r4p1c` merge and depends on a
shared temp path.

### R4 census-class wave (six lanes)

| Item | Record |
|------|--------|
| Authoring | WO package and dispatch `9b3ff3834`, workflow `02758c5e8`, gate fixes `e582c2e00`; six lanes `r4mv`, `r4mo`, `r4ri`, `r4pi`, `r4cl`, `r4bs`, each ship-or-record per language |
| Re-base | The explicit-purpose landing (`a0cb5da33`, `295f9c27e`) arrived while the lanes were open. Re-base wave `b2b6a2588`: one merge per lane. Text conflicts only in `r4cl` (`locked_surface.ml` module split) and `r4bs` (byte views ported, `f731d08c2`) |
| First-round reviews | GLM-5.3, fresh context: `r4mv` ACCEPT (`2af3884b8`), `r4mo` ACCEPT (`453c972e4`), `r4ri` ACCEPT (`c52f209f3`), `r4pi` ACCEPT (`e1297326f`), `r4cl` REVISE (`7ba3f2a7a`), `r4bs` REVISE (`900b3a27d`). Review-gate fix `99ed75cd1` (full 40-character base sha) |
| Provider stop | 2026-10-13 16:14 JST, in the serial merge. `r4mv` (`7c5ddcb9d`) and `r4mo` (`f38fb6570`) merged by the ZCode session; the `r4ri` merge was half done |
| Takeover | Claude Opus 5.5 controller; reviewer gpt-6.1-sol (codex CLI); implementers grok-4.7 and Claude Sonnet 5.5 agents. `lane-merge.sh` test step repaired (`864d2141c`) and made to read the latest review round (`79ab6489a`) |
| Merges after the takeover | `r4ri` `91fecb22b`; `r4pi` `47440c66d`; `r4cl` `8a40d44ae`, three rounds (REVISE, REVISE, ACCEPT `194906b66`); `r4bs` `1f6910765`, four rounds (REVISE, REVISE, REVISE, ACCEPT `5b193257e`), 135 rows / 36 units |
| Karda fixes | `f633e1d24` and `2336d13d6`, author grok-4.7, both ACCEPT (`6a23b103e`, `44c45a2ef`); merged `43b329d4d` |
| Register numbers | 20 entries, final numbers in merge order: `r4mv` CBL-42 PAS-27 ABA-37 KRD-30 CLG-29; `r4mo` CBL-43; `r4ri` CBL-44 KRD-31; `r4pi` CBL-45 PAS-28 ABA-38 KRD-32 CLG-30; `r4cl` CBL-46 KRD-33; `r4bs` CBL-47 PAS-29 ABA-39 KRD-34 CLG-31 (`lanes/R4-CENSUS-REGISTER-NUMBERS.md`). Applied `3d3a9956e` after review REVISE (`38acec7f1`), fix `39a69fc07`, ACCEPT (`27a3de9e0`); 129 draft-number citations rewritten |
| Ledger notes | `304036d10`: 33 entries refresh the notes of 24 karda rows; 717 accepted / 53 recorded-gap unchanged. Five `r4mv` entries not applied (protection rule); 187 entries for accepted rows skipped |
| Base record | `daecdb2e2`: PasCard interface digests re-pinned; `adabasic-installed-api:0/1/8` and `pascard-pc03-installed-api:0` leave the record; 14 signatures remain |
| Full forced test run | Candidate tree (the two explicit-purpose follow-up batches merged onto `73214fc97`): 438 suites, 8,416 tests, 14 failing signatures, all in the base record |

Process note: the merge-gate script read only the tail of the test output
from its creation (`c28eeb4ee`) until `864d2141c`. Merges up to `r4ri` had no
full test check from the script. See the close report, process record.

Outcome per class: mint-field views shipped in five languages; map operations
shipped in cabol; reference inputs shipped in cabol and karda; list traversal
shipped in cabol and karda; byte operations shipped in karda; positional I/O
at recorded posture in all five (cabol already holds the carrier). No
coverage row changed state.

## Stage RC (corpus closure) — COMPLETE 2026-10-13

| Goal 0.6 / 0.5 item | State | Commit and numbers |
|---------------------|-------|--------------------|
| H-3 conventions | done | `74abda132`: 210 artifacts in 67 units; 146 lane-padding changes, 73 purpose-separator changes; route result unchanged for all 210; header dates not rewritten (no rule). Goal counts 118 / 76 / 103 differ from the tool's plan |
| N-1 VERIFICATION.md re-baseline | done | `f3af38a33`: 707 of 770 blocks in 154 units; before it, 614 blocks said `parse-rejected-route-prelock` while 717 ledger rows are parsed-clean; 0 ledger mismatches; four cardalog `accepted-locked-check` blocks kept |
| CU-045 and CU-057 baselines | done | inside `f3af38a33` (CU-045 cabol, CU-057 cardalog) |
| Ledger digests | done | H-3 updated 210 rows; `14841e8f9` refreshed 114 more (cabol 96, karda 12, cardalog 3, adabasic 3); all digests match |
| Tools | merged | N-1 tool (`8fee69545`) and H-3 tool (`077761a6f`): three review rounds, nine findings in round 1, ACCEPT `ccde214f9`; merge `ce7b594be`. Ledger tool (`f225fcaba`, `6e58b884b`): ACCEPT `ffff6fbb3`; merge `d65e16ae4`. Reviewer gpt-6.1-sol |
| Register collisions and CU-128 (N-3) | done | merge `2b411b91f` (`9ab1e111f`, `26b2508d8`, `aa9adf033`). PAS-23 stays with lane I-P, lane D-P is PAS-30. CLG-20 stays with lane RL, I-L is CLG-32, T-L is CLG-33 (three entries). 11 ledger notes changed CLG-20 to CLG-33. CU-128 PasCard and CardaLog notes corrected (window ends strictly before the deadline). Review (gpt-6.1-sol, one dossier `residual-closure-rc/renumber/REVIEW.md`): Item A passes; Item B REVISE with one exact text, applied verbatim. Five collisions recorded, not renumbered (CBL-31, ABA-25, KRD-20, PAS-22, KRD-21; `DEBT-RC-REGISTER-COLLISIONS`) |
| CC-0125 Hydra `deposit.ak` (goal 0.5) | done | unit `CU-125-hydra-on-chain-scripts`, merge `c3b7b2c00`, ledger rows `b6ba44a38`. Author grok-4.7; reviewer gpt-6.1-sol, three rounds (REJECT, REVISE, ACCEPT). cabol, cardalog, adabasic `accepted`; karda, pascard `recorded-gap`. The catalogue row stays `deferred-capability-gap-kzg-layer2` with a cross-reference note. Ledger: 775 rows, 720 accepted, 55 recorded-gap, 155 units |

Backlog found during RC is in `lode/DEBT.md`, section "Residual-closure
takeover: findings of 2026-10-13".

## Final gate — CLOSED 2026-10-13

| Item | Record |
|------|--------|
| Explicit-purpose follow-up batches | Landed on the integration branch 2026-10-13 with the user's word (register commit `13d63031e`): PasCard header-order and sidecar-type rulings; sidecar value type rule `BE-PARAM-TYPE` (AdaBasic, Karda, CardaLog, `Apply_params.check_types`); amendments to KRD-29, PAS-26, ABA-35, CLG-28 |
| 775-row boundary sweep | `route_sweep.py` at `b6ba44a38`: 775 HOLD, 0 IMPROVE, 0 REGRESS (155 per language). Result file `sweep-final.jsonl` |
| Gap census re-run | 8,472 bullets in 155 units (stage 0 7,882 in 154; R1 exit 7,972). Per language: adabasic 1,508, cabol 1,500, cardalog 1,854, karda 1,877, pascard 1,733. File `census-final.json`. The census rose in every class; the goal expected a drop. Reading of the controller: the script counts all bullets under unit notes, including the census and posture sections the R4 lanes appended and the new unit, so it measures the size of the recorded notes, not capability |
| Fixture pins | 5 of 5 match the pins in `lane-merge.sh`; the cabol pin is the one changed by `612f1c1e0` |
| Full forced test run | candidate merge `0c74910ab` (batches on `73214fc97`): 438 suites, 8,416 tests, 14 failing signatures, all in the base record |

- Final full forced run on the gated head `39e8afc07` (2026-10-13, `dune build -j 1`, then `dune test -j 1 --force`): the build passes on the first try; 438 suites, 433 OK, 8,416 tests; 13 failing signatures, all in `base-test-failures.txt` (14 entries); no new signature. `reg-c07-lexer-columns:15` is in the record and passes.
- Gated head: `39e8afc07` (integration branch `integration/corpus-idiomatic-translation-20260917`). The commit that adds this report and the two result files (`sweep-final.jsonl`, `census-final.json`) follows it and changes documents and result files only.
