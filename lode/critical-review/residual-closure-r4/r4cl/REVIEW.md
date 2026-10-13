verdict: REVISE

# R4 census-class lane R4CL (list traversal) — independent review

reviewer: GLM-5.3 (residual-closure r4 census-class lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-r4cl-res01`, branch
`family/r4cl-res01`. Review object = the LANE side of
`a0cb5da33..HEAD`: commits `d111dfd9b` (cabol total-count probes),
`470c742fd` (karda count operator, pre-merge), `ac4f0b858` (corpus note
sharpening), `1f6c7ad21` (report), merge `bceed3edf` (parents
`1f6c7ad21` lane × `a0cb5da33` upstream), `ba894223e` (dated re-base
report section). Branch point `e582c2e00` verified
(`git merge-base 1f6c7ad21 a0cb5da33`). The landing side
(`a0cb5da33` and below) is upstream, not under review. Every check
below was executed in this session unless marked otherwise.

## Verdict in one paragraph

Both ships are real, additive, value-tested, and honestly reported; the
re-base merge is the correct resolution taken to the right extreme
(lane's parallel karda lowering dropped for the landed identical-
capability prim, disclosed in the dated section, tests migrated without
weakening); the census re-derives exactly; all gates I re-ran pass. One
fixable defect in the lane's own deliverable forces REVISE: the
REGISTER PROPOSAL §8 KRD-30 — the text explicitly offered as
"Verbatim, ready to paste" — still cites the retired diagnostic code
`KARD-E2828` (R4CL-REPORT.md:354), which the merged surface does not
emit for `count` misuse (it emits `KARD-E2905`, verified live and by the
lane's own migrated tests), does not state the landed KRD-06 shadowing/
ordering law its own tests pin, and words the operand law narrower than
the landed prim. A report-only edit fixes it; no code change requested.

## A. Law compliance — PASS

- Lane-side diff is exactly 12 files (`git diff --name-status
  a0cb5da33..HEAD`): `src/cps/transform.ml` (+44/−0),
  `src/cps/transform_v3_helpers.ml` (+55/−0), `.mli` (+13/−0),
  `test/test_call_cps.ml` (+280/−0), `test/karda/dune` (+4/−2, the
  mechanical names/modules list append of `test_karda_count_route`),
  `test/karda/test_karda_count_route.ml` (new, 459), CU-214/CU-230
  LIMITATIONS/VERIFICATION (bullet sharpening + provenance lines),
  `R4CL-REPORT.md`, `R4CL-dispositions.json`. All inside the WO-R4C-CL
  ACL (cabol substrate `src/cps/`, `test/test_call_cps.ml` named
  verbatim in the ACL, all-languages `test/<lang>/`, derived rows'
  docs, report + dispositions).
- No artifact bytes: zero files under `examples/` other than the four
  `.md` docs — accepted-row artifacts byte-frozen as claimed.
- Corpus ledgers/registers/fixtures untouched by the lane: the
  e582c2e00..HEAD history touches `test/family/locked_fc01/` only via
  landing commit `612f1c1e0` ("locked CABOL fixture states its
  purpose"); `git diff --name-only a0cb5da33..HEAD | grep -c
  locked_fc01` = 0. No `coverage.jsonl`/`STATUS.md`/
  `migration-ledger.json`/`sections/*.md`/`flake.nix` in the lane diff.
- Fixture pins verified now, all five byte-equal the LANDED stage-0
  record (`shasum -a 256`, `fixture-pins-stage0.txt`): cabol
  `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5`,
  pascard `3a8ae2ce…36196`, abas `964b9604…49d9`, karda
  `ad279f33…6153`, clog `a806be07…2ff5`. Five locked-fixture route
  exits all 0 (run by me, see runs below).
- No trailers: `git log a0cb5da33..HEAD --format="%B" | grep -iE
  "co-authored|signed-off|generated-by|reviewed-by|assisted"` → no
  matches. Authors all the configured identity (Moritz Angermann),
  no agent attribution. Never pushed: no upstream configured for the
  branch (`git rev-parse --abbrev-ref family/r4cl-res01@{upstream}` →
  fatal) and no remotes at all (`git remote -v` empty).
- Pinned-test changes are the one disclosed capability flip: the four
  karda count-refusal pins moved `KARD-E2828`→`KARD-E2905` (the landed
  surface's call-misuse code; same malformed sources, same line
  expectations, refusal posture kept), two tests added, value tests
  byte-identical (`git diff 1f6c7ad21 bceed3edf --
  test/karda/test_karda_count_route.ml`). `test/test_call_cps.ml` is
  pure extension (280 insertions, 0 deletions). No digest/API re-pins.
  Additive-only holds: dispatch keys unique (duplicate-key check on the
  call-handler table empty), no existing CALL spelling altered.

## B. Outcome honesty — PASS

- Census re-derived at the dispatch base: extracted the corpus at
  `e582c2e00` (`git archive`) to /tmp and ran
  `python3 scripts/test/family/gap_census.py --corpus-root …`:
  `units: 154  bullets: 8122`, `list-traversal 124` with per-language
  `cabo 52 / pasc 19 / adab 16 / kard 17 / card 20` — an exact match
  to the report's §2 table (and 52+19+16+17+20 = 124).
- Census sample: 15 list-traversal rows read across all five languages
  (CU-012/CU-013 cabol: "no list-length intrinsic (CBL-25)",
  length-delta/burn-count walks; CU-013/CU-042 adabasic: "no iteration
  or counting (ABA-13)", "no transaction-output access (ABA-08)";
  CU-026/CU-043/CU-052 pascard: PAS-15(8)/(9) Option/list access;
  CU-044/CU-052/CU-053 karda: "positional list.at with expect-Some
  unattested", KRD-15(4); CU-013/CU-042/CU-044 cardalog: "count/2 is
  pre-lock only", no input-field relations). The report's dominant-
  blocker table matches the rows; the mesh-edge exclusions (positional
  `list.at` bullets → R4PI class, value walks → CBL-31/KRD-20,
  CU-083's map rendering, CU-144 signer tables, CU-162/CU-165
  recursion) are named with reasons and visible in the sample rows.
- Key value-level tests re-run (tails below): `test_call_cps.exe`
  258/258 OK (report: 258 incl. the landing's +1 CBL-41 sample test);
  `test_karda_count_route.exe` 13/13 OK (report re-base: 13/13);
  `test_karda_locked_route.exe` 43/43 OK (report: 43);
  `dune test -j 1 test/karda/` exit 0.
- Shipped surfaces probed live, accept + located refusal, both
  shipping languages:
  - cabol: `dune exec --no-build cabol -- parse` on a contract using
    both probes → exit 0; `compile` → exit 0, wrote `.uplc`; the
    `USING`-param misuse contract → exit 1 with
    `refuse.cabol:22:8: count-tx-inputs takes no USING params and
    requires a RETURNING variable` (22:8 = the CALL sentence; the
    same location law the suite pins at 17:8 in its template).
  - karda: `dune exec --no-build karda -- check` on
    `n:count[datum`signers];…` → exit 0 (`ok`); the scalar operand
    `count[datum`threshold]` → exit 1 with
    `KARD-E2905 line 4, column 5-line 4, column 10: `count` counts a
    data list (a signatory list, Constr fields, or an unchecked list
    field); this argument is Integer` — located at the call span.
- Recorded postures: the one dispositions entry (CU-230 karda) is
  contract-valid JSON with all five fields; the ledger row is
  `recorded-gap` (the refreshable class) at the exact artifact path;
  the note names the exact blocking forms (BLS12-381 miller-loop/
  final-verify/mulMlResult/G2, positional indexing, tuple projection,
  element-wise folds, cons construction, recursion) and the unblocking
  stage (queued controller decision). No bare "honest residual"
  survives anywhere the lane touched. The three recorded-posture
  languages name register rows (CLG-15; PAS-15(6)/(8); ABA-13/08/20)
  and the WO's own future-campaign carrier condition.
- No flips claimed, none present: `R4CL-dispositions.json` carries 1
  entry, `recorded-gap` unchanged — consistent with the census sample
  (every sampled bullet's blocking set retains members the two ships
  do not touch: datum-table runtime length, positional indexing,
  element-wise policy folds, recursion).
- The §7.4 claim about apply-dispositions refusing non-flippable rows
  verified in the script: `apply-dispositions.py:75` builds the
  flippable set from honest-residual/recorded-gap rows only, so
  CU-214 (accepted) can carry no entry — LIMITATIONS-only sharpening
  is the lawful path.

## C. Re-base fidelity — PASS

- Merge `bceed3edf` parents verified `1f6c7ad21` (lane) × `a0cb5da33`
  (upstream). Files differing from BOTH parents:
  `src/cps/transform.ml`, `src/cps/transform_v3_helpers.ml`,
  `test/karda/dune`, `test/karda/test_karda_count_route.ml`,
  `test/test_call_cps.ml` — i.e. the both-sides-touched files that
  auto-merged. `src/karda/locked_surface.ml` is NOT in that set:
  `git diff a0cb5da33 HEAD -- src/karda/locked_surface.ml` is empty —
  resolved byte-exact to the landed file, exactly as the report and
  the merge commit message claim.
- The landed head really ships the count capability the lane's dropped
  edit would have provided: `a0cb5da33:src/karda/locked_ast.ml:288`
  (`LCount`), `locked_check.ml:609`
  (`TBytesList | TDataList | TUnknown -> (LCount lx, TInt)` — a
  SUPERSET of the lane's declared `TBytesList`/`TUnknown` union),
  `locked_prim.ml:52` (`expression_prims`), and
  `locked_emit.ml:361-380` + `:533-535` — the same
  never-inspect-elements fix walk (PTailList + `VInt 1` PAdd, null
  check in the walker; no HeadList/element untag). One spelling, one
  path; no parallel lowering re-added. Verified live at HEAD (accept +
  E2905 refusal above) and by the 13/13 suite.
- Test migration faithful, not weakening: the four non-list
  diagnostics assert the same malformed sources at the same lines with
  the landed code; the pre-merge compose test (prim call AFTER the
  `count` binding — legal under the lane's own implementation) was
  split into a prim-first compose check plus a NEW
  `diag-count-shadowed-prim` pinning the landed KRD-06 order law in
  the refusing direction; value tests byte-identical; 11→13 tests.
- Both sides present in the merged tree: lane ship intact
  (`transform.ml:3387-3424` `count_tx_inputs`/`count_tx_outputs`,
  dispatch entries at `:4268-4271`,
  `transform_v3_helpers.ml:5941-5986` `txinfo_list_count_lookup`);
  landing intact (TAG/purpose migration + the new
  `test_sp_samples_pass_purpose_validation` in `test_call_cps.ml`
  — the 257→258 delta; `src/pascard/ep_compile.ml` etc. present;
  purpose paragraphs in corpus `.cabol`, e.g. CU-214 `.cabol:8`
  `* purpose: spending`). The lane's `test/karda/dune` stanza survives
  identically.
- Dated re-base section documents the one text conflict and the gates
  re-run on the merged tree (R4CL-REPORT.md:382-466).
- Gates re-run by me on the merged tree: `dune build -j 1` exit 0;
  full cabol sweep exit 0 (`154 rows HOLD 154 IMPROVE 0 REGRESS 0`);
  driver-d2 solo exit 0 (`Ran: 50 tests in: 13.81 seconds. OK`) — the
  contention discrimination reproduces today, supporting the report's
  "zero standing NEW signatures" claim on that class.
- 18-signature record arithmetic consistent with the report's run-1
  account: 13 fired + 4 absent upstream-fixed
  (`adabasic-installed-api:{0,1,8}`, `pascard-pc03-installed-api:0` —
  landing improvements, absence is a PASS) + absent
  `reg-c07-lexer-columns:15` (TMPDIR class, absence a PASS) = 18
  accounted; non-base = 16 `driver-d2:*` + `reg-c07-lexer-columns:16`
  (the FIX3 sibling, same shared-temp class, solo-discriminated by the
  lane). NOT RUN by me: the full `dune test -j 1 --force` failure-set
  gate across the workspace (author ran it twice with solo
  discriminators; I substituted the targeted suites, the build, the
  d2 solo run, and the sweep). Sweeps for the other four languages
  not re-run by me; the author's committed-tree artifact
  `sweep-r4-r4cl-rebase-merge.jsonl` parses to 770 rows, all HOLD,
  corroborating the claim.

## D. Report + register — PASS except finding 1

- Report claims cross-checked against the diff hold: census numbers
  (exact), suite counts (exact), pin table (§5's cabol pin
  `e04afa5e…` is the pre-rebase pin, superseded and corrected by the
  dated section's `8d249a7e…`, verified byte-exact now), sweep counts,
  no-flip claim, dispositions content, commit list, ACL usage.
- Admitted limitations true and scoped: §7.3 driver-d2 (reproduced
  green solo by me), §7.4 (verified in `apply-dispositions.py:75`),
  §7.5 `count[tx[...]]` views refuse (pinned by the passing
  `diag-count-validity-view` test), §7.1/§7.2 self-reports of caught
  mistakes (posture consistent with the shipped tests). No hidden
  limitation found: the one capability difference vs the lane's
  pre-merge implementation (the KRD-06 shadowing order law) IS
  disclosed in the dated section and pinned in both directions by
  tests.
- REGISTER PROPOSAL present; this lane drafted **CBL-42** (cabol
  total-count probes `count-tx-inputs`/`count-tx-outputs`) and
  **KRD-30** (karda `count[...]` list-length operator). Tails
  verified: CBL-41 exists (`sections/cabol.md:1587`), KRD-29 exists
  (`sections/karda.md:1210`); CBL-42/KRD-30 not yet present in the
  register files (controller owns final numbers in the sibling race).

## Findings

1. **MEDIUM (fixable — the REVISE driver).** The verbatim-ready
   register text KRD-30 is stale against the merged surface it will
   govern. `R4CL-REPORT.md:354`: "refuse located (`KARD-E2828` — a
   view is a read, never a traversal)" — the merged surface emits
   `KARD-E2905` for count misuse (verified live: my scalar probe
   above; and the lane's own migrated pins,
   `test/karda/test_karda_count_route.ml:288,297,307,313`), and the
   report's own re-base section records E2828 as "retired for count by
   the prim path" (`R4CL-REPORT.md:409-410`) — so §8 contradicts the
   dated section. Two smaller gaps in the same proposal text:
   (a) it does not state the landed KRD-06 ordering law (a program
   VALUE binding named `count` shadows the prim; the `count[...]` call
   must precede it) that the landed surface enforces and the lane's
   tests pin (`test_karda_count_route.ml:258-281`); (b) its operand
   wording ("reads the length of a byte list") is narrower than the
   landed prim's actual law (byte lists, Constr/data lists, unchecked
   fields — `locked_check.ml:609`, and the live E2905 message). Fix:
   a report-only edit to §8 KRD-30 (E2905, the ordering-law DON'T,
   operand wording); CBL-42's text needs no change. No code, test, or
   gate change requested.
2. **INFO (no action).** Pre-rebase narrative in the main body
   (`R4CL-REPORT.md:55,148,179,192`) still describes the lane's
   original karda implementation (E2828 pins, the 11-test suite, the
   pre-merge compose shape). The dated re-base section supersedes each
   explicitly; read the dated section as governing. Recorded so the
   controller does not paste from §3/§4 for karda.
3. **INFO (no action).** §5's cabol fixture pin `e04afa5e…` is the
   pre-rebase pin; the landed pin `8d249a7e…` governs and is verified
   byte-exact at HEAD. The dated section carries the correction.

## Runs (commands and tails, this session)

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` → `BUILD_EXIT=0`.
- `_build/default/test/test_call_cps.exe` → `Ran: 258 tests in: 0.80
  seconds.` / `OK`, exit 0.
- `test_karda_count_route.exe` → `Ran: 13 tests in: 0.15 seconds.` /
  `OK`, exit 0; `test_karda_locked_route.exe` → `Ran: 43 tests in:
  0.84 seconds.` / `OK`, exit 0; `dune test -j 1 test/karda/` exit 0.
- `python3 scripts/test/family/route_sweep.py --langs cabol --out
  /tmp/r4cl-review-sweep-cabol.jsonl` → exit 0, `sweep: 154 rows
  HOLD 154 IMPROVE 0 REGRESS 0`.
- `_build/default/test/family_driver/test_driver_d2.exe` (solo) →
  `Ran: 50 tests in: 13.81 seconds.` / `OK`, exit 0.
- Five locked-fixture routes (correct `dune exec <lang> -- <sub>
  <file>` form): cabol/pascard/adabasic parse, karda/cardalog check —
  all `EXIT=0`. (A first loop attempt returned exit 1 for all five —
  my own quoting bug: dune treated the whole command string as one
  program name, `Error: Program 'cardalog check …' not found!`;
  corrected and re-run.)
- cabol surface probes: accept contract → parse exit 0
  (`Successfully parsed … Contract: R4CL-PROBE-ACCEPT`), compile exit
  0 (`CPS optimizations: 9 substitutions`, wrote `.uplc`); misuse
  contract → compile exit 1 with
  `refuse.cabol:22:8: count-tx-inputs takes no USING params and
  requires a RETURNING variable`.
- karda surface probes: accept → check exit 0; scalar refusal →
  check exit 1 with `KARD-E2905 line 4, column 5-line 4, column 10:
  `count` counts a data list (a signatory list, Constr fields, or an
  unchecked list field); this argument is Integer`.
- Census: `git archive e582c2e00 …` + `gap_census.py --corpus-root` →
  `units: 154 bullets: 8122`, `list-traversal 124` (52/19/16/17/20);
  15-row sample read.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.*` →
  five pins byte-equal `fixture-pins-stage0.txt` (cabol
  `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5`).

Not run by me (stated plainly): the full-workspace forced failure-set
gate `dune test -j 1 --force`; the four non-cabol language sweeps; the
pristine-`a0cb5da33` driver-d2 contention comparison (author's
discrimination accepted on the strength of my own solo rerun + the
moving-case-set evidence in the report).

## Why REVISE, narrowly

Everything with executable consequences — the two ships, the merge
resolution, the tests, the gates, the census, the dispositions —
verified clean at the scale the review mandate names. The single
defect sits in the one part of the report built for verbatim
transcription: pasting KRD-30 as-is would write a retired diagnostic
code into the style guide and omit a landed ordering law. That is a
fixable finding in lane-owned text; per the review standard, fixable
findings return REVISE. Requested fix: update §8 KRD-30 only (E2828 →
E2905, add the KRD-06 ordering DON'T, align the operand wording), then
re-submit; no other change is needed to reach ACCEPT.
