# WORK ORDER — AdaBasic defect slice (M29–M33, MENV, L34–L37, RT-A1, LD-A1)

Worker: ABA.  Worktree: `…/cabol-adabasic-defects`.  Branch: `family/adabasic-defects`.
Base: `e57b844b4` (or later controller tag announced at dispatch).
Provider: gpt-6-astra (high).  Scheduler: `-j1`, sequential OUnit runs.

## Scope law

- ACL (write only): `src/adabasic/`, `test/adabasic/`, `examples/adabasic/`.
- Everything else is READ-ONLY. If a fix needs a substrate change, STOP and
  report; the controller lands the substrate piece first.
- LD-A4 (drop mandatory ELSE) is a GRAMMAR CHANGE and is NOT in this work
  order; it is deferred pending user sign-off (GOAL §8). Do not implement it.
- No attribution trailers. Conventional subjects referencing IDs.
- Never weaken an existing assertion (merge blocker).

## Test law (GOAL §3, every item)

Same-commit trio: `+` positive (corrected behavior end to end), `−` negative
(refusal with right diagnostic/code+location), `R` regression named
`reg_<ID>_<slug>`. Doc-only LD-A1: doc-lint note or `R: n/a (doc)`.

## Items

### M29 — `adabasic cost` discards diagnostics and compiles twice
`adabasic_canonical_cli.ml:1195-1197`; `adabasic_main.ml:764-773`.
Fix: keep diagnostics and compile once. `+` cost reports match compile
diagnostics; `−` a failing source surfaces its diagnostics in `cost` instead
of silence; `R` reg_M29.

### M30 — `adabasic eval` legacy-refusal exit code 2 (= documented reject
verdict); other commands use 1
Runtime-verified A6. Fix: legacy-refusal exits 1 like the other commands; 2
is reserved for the documented reject verdict. `+` reject verdict still
exits 2; `−` legacy refusal exits 1 with the legacy-retire diagnostic; `R`
reg_M30 (runtime-verified A6 shape).

### M31 — residual_sc_surface.ml 3,679-line monolith; 701/607/410-line
functions; `ci_equal` ×4
Fix: split per sub-surface; deduplicate ci_equal. Behavior-neutral: keep all
tests green without edits to their assertions. `+` suite green on the split
layout; `−` n/a note (no new refusal); `R` existing suite + one census
assertion (module count/size budget) reg_M31.

### M32 — doc rot: `adabasic.mli:1-5` "prototype"; `examples/adabasic/README.md`
retired-grammar; LANGUAGE-READINESS.md legacy route wording
(READ-ONLY: LANGUAGE-READINESS.md is controller-owned — report the exact
replacement sentence; the controller applies it. adabasic.mli and the
examples README are yours.) Fix all three texts. `R: n/a (doc)`.

### M33 — Basic_eval/Basic_eval_validation shipped public but are test-only
Fix: move to test support or implement the public contract honestly. Prefer
moving to a test-support sublibrary within your ACL. `+` public API no
longer advertises test-only modules while tests still pass; `−` the removed
public names are gone; `R` reg_M33 surface census.

### MENV — compatibility_check_envelope rewrites precise ABAS-E* codes to
generic ABAS-CHECK on compile/eval while `contract compile`/`check` keep
exact codes (runtime-verified A15)
`adabasic_canonical_cli.ml:1136-1155`; `adabasic_main.ml:362-368`.
Fix: retire the envelope or apply precise codes uniformly (precise codes
must win on EVERY route). `+` a known-failing source reports ABAS-E2101-class
code on compile, check AND eval routes; `−` the generic ABAS-CHECK no longer
appears where a precise code exists (assert on the A15 repro); `R` reg_MENV
capturing the archived verification-log refusal shape.

### L34 — surface.ml:965-972 vacuous `String.index 'M'` guard
Fix: make the guard test what it claims or remove it. `+`/`R` reg_L34.

### L35 — adabasic_contract_cli.ml:1363,1382 `""` fallback for missing map;
unreachable invalid_arg arms
Fix: honest fallback or a typed error; delete unreachable arms. `+`/`R`
reg_L35.

### L36 — surface.ml:2483-2510 legacy double-parse (test-only now; stale
claim at adabasic_main.ml:672)
Remove the dead double-parse and fix the stale comment. `+` suite green;
`R: n/a (dead code)` + the comment fix in the report.

### L37 — basic_types.ml:105-111 failwith on impossible fixture case
Replace with a typed error or prove unreachability by construction. `R`
reg_L37 or build-level assertion + note.

### RT-A1 — classifier conflates non-AdaBasic garbage with the retired legacy
surface (`%%% nope` → legacy-retire narrative; runtime-verified A16)
Fix: an explicit "not AdaBasic" verdict BEFORE the legacy check. `+` valid
AdaBasic classifies as AdaBasic; `−` garbage gets the not-AdaBasic verdict
(never the legacy narrative); `R` reg_RT_A1 with the `%%% nope` repro.

### LD-A1 — docs enumerate the missing Ada pillars (ranges/subtypes, mod/rem,
packages, generics) next to the Ada name
Doc-only, inside examples/adabasic/ (and adabasic.mli header if needed).
Report the sections changed. `R: n/a (doc)`.

### PRE-CAMPAIGN-DRIFT — three stale lane pins (controller-attributed;
reproduce at pristine base e57b844b4, evidence in REMEDIATION-LOG.md)
1. `a4g-fc03-cli` / help-and-complete-flag-isolation: `usage()` never
   enumerated the `--validator Claim` factory forms.
2. `a4g-fc05-cli` / command help: missing
   `adabasic compile-contract FILE.abas --validator Claim` help form.
3. `typed-immutable-const` / "REQUIRE source line is zero-based" pins
   `original_line = 4`; verify against current line reporting and re-pin
   if the compiler is right (or fix the reporter if wrong).
Each re-pin must land as its own commit with rationale; never silently
regenerate. `R` = the pin itself.

## Protocol

Identical to the family protocol: `-j1`, sequential runners, per-item
commits, per-item report {ID, commit, +/−/R names, suite result, blockers,
deviations}, controller reviews and merges.
