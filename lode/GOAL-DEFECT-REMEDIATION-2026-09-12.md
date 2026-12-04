# GOAL: Defect Remediation Campaign — 2026-09-12 reviews

Status: APPROVED-FOR-PLANNING (execution may start in a fresh session; LD-*
design actions need user sign-off before code lands — see §8).
Working set: `lode/critical-review/controller-full-code-review-2026-09-12/CHECKLIST.md`
(stable IDs: C1-C3, H14, H1-H12, M1-M62, MENV, L1-L62) plus the language-design
actions `FAM-1/2`, `LD-*`, `RT-*` from
`lode/critical-review/language-idiomaticity-review-2026-09-12/REPORT.html`.

---

## 0. THE PROMPT (paste into a fresh session to start the campaign)

> Read `lode/GOAL-DEFECT-REMEDIATION-2026-09-12.md` and execute it as the
> controller. The defect list is
> `lode/critical-review/controller-full-code-review-2026-09-12/CHECKLIST.md` —
> every item must end resolved (fixed) or explicitly deferred with a rationale
> into `lode/GAPS.md`/`lode/ROADMAP.md`. Substrate defects (parser,
> preprocessor, cps, uplc, backend, kernel, lsp, midnight, tests harness,
> Makefile/CI) you implement yourself in the controller cwd. Family-language
> defects (pascard, adabasic, karda, cardalog) are implemented by one worker
> subagent per language, each in its own isolated task worktree under its ACL,
> dispatched by a bounded WORK ORDER — never in the controller cwd, never two
> workers on one cwd. Every fixed defect MUST land with three tests: a positive
> test (the corrected behavior), a negative test (the refusal/diagnostic), and
> a regression test (the original repro, named after the checklist ID, e.g.
> `reg_C2_redefines_free_var.ml`) so no defect can ever silently return.
> Between waves run three SEPARATE quality phases with independent subagents:
> Validation (does the fix implement the checklist item as written?),
> Verification (run the real CLIs/tests and the archived review evidence —
> does reality match?), and Regression (all new tests present, wired into
> gates, and the full suite green under the campaign scheduling rules).
> Do not weaken any existing semantic, timeout, or cleanup assertion. Land the
> gate wiring (H6, H9, H10) early so every later test actually runs in CI.

---

## 1. Mission

Resolve every open item in the 2026-09-12 consolidated defect checklist and
lock each fix in place with permanent tests, without regressing any existing
behavior. Success is: checklist fully ticked or explicitly deferred, devshell
build green, `dune build @runtest` green, `make test` identity/census/parity
gates green and wired into CI, and every defect ID reproducible by a named
test that fails if the defect is reintroduced.

Non-goals: new language features, performance work, and any LD-* design change
that alters a language's accepted surface without prior user sign-off (§8).

## 2. Roles (hard law — inherits AGENTS.md)

| Role | Who | Owns | May touch |
|------|-----|------|-----------|
| Controller | this session | substrate + coordination | `src/parser`, `src/preprocessor`, `src/cps`, `src/uplc`, `src/backend`, `src/kernel`, `src/lsp`, `src/midnight`, `src/common`, `test/` (substrate suites), `Makefile`, CI, `lode/` |
| PAS worker | subagent #1 | PasCard slice | worktree `…/cabol-pascard-defects` branch `family/pascard-defects`; ACL `src/pascard`, `test/pascard`, `examples/pascard` |
| ABA worker | subagent #2 | AdaBasic slice | worktree `…/cabol-adabasic-defects` branch `family/adabasic-defects`; ACL `src/adabasic`, `test/adabasic`, `examples/adabasic` |
| KAR worker | subagent #3 | Karda slice | worktree `…/cabol-karda-defects` branch `family/karda-defects`; ACL `src/karda`, `test/karda`, `examples/karda` |
| CAR worker | subagent #4 | CardaLog slice | worktree `…/cabol-cardalog-defects` branch `family/cardalog-defects`; ACL `src/cardalog`, `test/cardalog`, `examples/cardalog` |
| Validators / verifiers / regression auditors | independent subagents per phase | QA only | read-only + test runs |

Rules inherited from AGENTS.md, restated because they bind this campaign:
- **CABOL itself has no FE lane** — the root language is the substrate, so all
  CABOL-language defects (C1, M1-M12, LD-C*, and the parser/preprocessor L
  items) are controller work. The four workers cover the family languages only.
- Never implement FE packages in the controller cwd; never run two workers on
  one cwd; never dispatch to retired shared lanes. One task-qualified worktree
  and branch per worker (names above), created fresh from the current
  integration branch at campaign start.
- Provider: per the 2026-09-08 AGENTS.md override, implementer/reviewer
  subagents run on the campaign provider (gpt-6-astra); GLM-5.3 adjudication
  subagents are authorized for disputed/tricky review calls, as used in the
  2026-09-12 reviews. Do not dispatch real GLM/zrun/Sol jobs.
- Scheduling: serialize heavyweight builds (`-j1`), sequential OUnit runners,
  preserve interrupted runs as inconclusive, never weaken semantic/timeout/
  cleanup assertions, never signal unrelated user processes.

## 3. The test law (applies to EVERY defect, no exceptions)

For checklist item X, the fixing commit must include, in the same change:

1. **`+` positive test** — proves the corrected behavior works end to end.
   Example (C2): the `01 Y REDEFINES FULL PIC 9(4)` program compiles through
   the backend, and numeric extraction returns the correct digits for H1.
2. **`−` negative test** — proves the related failure mode is refused with the
   right diagnostic (code + location), not silently tolerated. Example (MENV):
   a compile failure reports its precise `ABAS-E2101`-class code, not
   `ABAS-CHECK`, on every route.
3. **`R` regression test** — the original defect repro, verbatim, named
   `reg_<ID>_*` and asserted to keep passing. The 25 authored contracts in
   `lode/critical-review/language-idiomaticity-review-2026-09-12/contracts/`
   and the captured refusal texts in that review's `verification/*.log` are
   the canonical seeds (e.g. `cabol_anti_column.cabol` → `reg_C1_column_cliff`,
   `karda_anti_scan.karda` → `reg_M36_scan_refusal`).

Additional test rules:
- A defect whose fix is "delete dead code" gets an `R` test only when a
  behavior is observable (e.g. L4: the findlib link test stops referencing
  `Ast_printer`); otherwise a build-level assertion suffices — but say so in
  the checklist tick.
- Doc-only fixes (M32, M4, M62, L23, L29, L60, LD-C6, LD-A1, LD-P1) get a
  `+` test in the doc-lint sense where one exists (README/spec cross-checks),
  otherwise an explicit `R: n/a (doc)` note in the tick.
- Tests are wired into the default gates in the same commit (dune `(test)`
  stanzas, or the Makefile/CI targets restored by H6/H9/H10). A test that no
  gate runs does not count.
- No existing assertion may be relaxed to make a fix pass. Review diffs of
  `test/` in every merge for weakened assertions (this is an explicit merge
  blocker).

## 4. Phases

### Phase 0 — Preflight (controller, no workers)
1. Fix **H14** (two doc comments) → devshell `dune build -j1` green. This is
   the gate for everything else.
2. Baseline snapshot: `dune build @runtest --force` result, `make test`
   targets list, current checklist tick state. Record in the campaign log.
3. Create the four worker worktrees/branches (§2).
Exit: build green from clean in the devshell; baseline recorded.

### Phase 1 — P0 criticals (controller; worker lanes idle)
C1 (preprocessor error propagation), C2 (fresh-var), C3 (`Z.fdiv` fold).
Each with `+`/`−`/`R` tests per §3. C3's pins go into
`test/backend/test_constant_provenance.ml` (negative operands) and an R test
asserting fold/eval agreement (`fold(-7/2) = eval(-7/2)`).
Exit: P0 ticked; runtest green.

### Phase 2 — HIGH wave (controller substrate + gate wiring)
Order: H1 → H2/H3 (VByteString purge completion) → H4 → H5 (decide: expose or
documented carve-out; exposing string builtins needs a small CPS surface —
controller scope) → H7/H8 (LSP) → **H6 + H9 + H10 gate wiring immediately
after**, so Phase 3+ tests run in CI.
Note H6 wiring will likely surface golden drift from C3/H1-H3 fixes: re-pin
goldens via the restored `regression_test.sh` gate with a recorded rationale
per file (never silently regenerate).
Exit: HIGH ticked; CI runs the restored gates; golden re-pins documented.

### Phase 3 — Language waves (4 workers in parallel, controller merges)
Each worker receives its checklist slice as a bounded WORK ORDER (file:
`lode/critical-review/controller-full-code-review-2026-09-12/WO-<LANG>.md`,
to be written by the controller from the checklist rows below) plus the test
law (§3) and its review-evidence paths (verification logs + contracts):

| Worker | Checklist slice |
|--------|-----------------|
| PAS | M24-M28, L27-L33, RT-P1, LD-P1 (doc only) |
| ABA | M29-M33, MENV, L34-L37, RT-A1, LD-A1 (doc only), LD-A4 (drop mandatory ELSE — grammar change: see §8 sign-off) |
| KAR | M36-M43, L38-L43, RT-K1 (eval fidelity per LD-K4 mechanics), RT-K2, LD-K4 |
| CAR | M44-M46, L44-L53, RT-D1 (first step: honest refusal/archive decision), LD-D2 (plan/compile single builder — bounded: no new evidence), LD-D4 (`pkh("…")` constructor) |

Worker protocol per item: implement → add `+`/`−`/`R` tests → run own lane
suite (`-j1`, sequential) → report per-item: diff summary, test names, suite
result, checklist IDs. Controller: review each worktree (correctness, ACL
scope, no weakened assertions), merge, tick checklist with commit hash.
Contract with workers: substrate files are read-only to them; if a fix needs
a substrate change (e.g. M56 shared hex decoder lands in `cabol.common`), the
worker stops and reports; the controller lands the substrate piece first.
Exit: all four slices merged; per-language suites green.

### Phase 4 — Validation phase (independent subagents; read-only)
One validator subagent per language lane + one for substrate, each given the
merged diffs and the checklist rows: verify each fix implements the item as
written (right anchor, right semantics, no scope creep), and that every item
has all three test classes or an explicit n/a note. Output: per-item verdict
VALID / PARTIAL / MISSING with evidence. Any PARTIAL/MISSING returns to its
owner (worker or controller) before Phase 5.

### Phase 5 — Verification phase (ground truth)
Independent of Phase 4's validators. Re-run the review evidence end to end:
the 92 verification invocations from
`language-idiomaticity-review-2026-09-12/verification/*.log` against the fixed
tree (expected deltas only where the checklist predicted them), the H14
devshell build, `dune build @runtest --force`, and the restored H6/H9/H10
gates. Compare against the archived logs; every unexpected delta is either a
regression (fix it) or an intended change whose rationale must already be in
the checklist tick. Exit: all 92 re-runs explained; gates green.

### Phase 6 — Regression phase (never again)
Independent auditor subagent: for every checklist ID, locate the named
`reg_<ID>_*` test (or the explicit n/a note), confirm it (a) exists, (b) is
wired into a gate that CI runs, (c) actually fails if the fix is reverted
(spot-check by reverting 5 sampled fixes locally and observing the R tests
fail — never push the reverts). Output: a coverage table appended to the
checklist. Exit: 100% coverage or documented deferral.

### Phase 7 — MEDIUM/LOW substrate sweep + doc rot (controller)
M1-M23, M47-M62, MENV substrate parts, L1-L26, L54-L62, plus doc fixes (M32,
M4, M62, L23, L29, L60, LD-C6, LD-A1, LD-P1) and hygiene (M57, M58, L58, L59,
L60). Batch by area with the same test law (R tests where behavior is
observable, else build-level assertion + note).
Exit: checklist fully ticked or deferred-with-rationale.

### Phase 8 — Design actions (requires user sign-off, see §8)
FAM-1, FAM-2, LD-C1-C7 (except doc/doc-adjacent items already done), LD-K1-K3,
LD-P2-P4, LD-A2-A4, LD-D1-D3. These change accepted language surface and are
breaking changes (memory rule 7): each lands as its own user-approved work
order, with migration notes, spec/doc updates, and retirement diagnostics —
never silently.

## 5. Campaign log & bookkeeping
- Single log: append-only `lode/critical-review/controller-full-code-review-2026-09-12/REMEDIATION-LOG.md`
  (phase entries, per-item: ID → commit hash → test names → gate result).
- The checklist file is the single source of truth for item state: tick in the
  same commit as the fix; deferrals copy the item into GAPS/ROADMAP first.
- Commit discipline: no attribution trailers; conventional subjects referencing
  IDs (`fix(cps): C2 dangling mod_result fresh var + reg test`).
- Regular commits (at least per phase) per the standing progress-tracking rule.

## 6. Definition of done (whole campaign)
1. `nix develop -c dune build -j1` green from clean.
2. `dune build @runtest --force` green; restored `make test` gates green; CI
   runs build, runtest, golden-diff, family_driver suites, and the three
   identity/census/parity gates without `continue-on-error`.
3. CHECKLIST.md: every item `[x]` (fix) or moved to GAPS/ROADMAP with rationale.
4. Every fixed ID has `reg_<ID>_*` (or documented n/a) wired into CI, audited
   by Phase 6.
5. REMEDIATION-LOG.md complete; both review reports annotated with a
   "remediated at <hash>" header.

## 7. Risk register (abbrev)
- Golden drift from C3/H1-H3 codegen fixes → re-pin via the restored gate with
  per-file rationale (H6 wiring deliberately lands before Phase 3).
- LD-A4/LD-D4 change accepted surface → §8 sign-off, migration diagnostics.
- Worker/substrate coupling (M56, MENV envelope lives in two files) →
  controller lands substrate first; workers rebase.
- Load/timeout flakiness → scheduling rules; inconclusive ≠ failed; rerun the
  smallest affected gate.

## 8. User sign-off ledger (fill before Phase 8)
- [ ] LD-A4 drop mandatory ELSE (grammar change)
- [ ] LD-D4 `pkh("…")` constructor; atoms-as-keys become parse errors (breaking)
- [ ] LD-K1/K2 Karda surface consolidation (breaking)
- [ ] LD-P2/P4 PasCard type-section merge + subrange promotion (breaking)
- [ ] LD-C1/C3/C4 CABOL lexer/linkage/builtin-canonicalization (behavioral)
- [ ] FAM-1/FAM-2 family-level adoption
