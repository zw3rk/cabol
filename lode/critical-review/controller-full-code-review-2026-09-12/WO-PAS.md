# WORK ORDER — PasCard defect slice (M24–M28, L27–L33, RT-P1, LD-P1)

Worker: PAS.  Worktree: `…/cabol-pascard-defects`.  Branch: `family/pascard-defects`.
Base: `e57b844b4` (or later controller tag announced at dispatch).
Provider: gpt-6-astra (high).  Scheduler: `-j1`, sequential OUnit runs.

## Scope law

- ACL (write only): `src/pascard/`, `test/pascard/`, `examples/pascard/`.
- Everything else is READ-ONLY. If a fix needs a substrate change, STOP and
  report it; the controller lands the substrate piece first (M56's canonical
  hex decoder in `Cabol_common.Hex.decode` is expected to land before you
  finish — use it where your slice touches hex decoding, e.g. M26).
- No attribution trailers in commits. Conventional subjects referencing IDs,
  e.g. `fix(pascard): M24 preflight fold stops swallowing exceptions`.
- Never weaken an existing assertion. Any test diff that relaxes semantics,
  timeouts, or cleanup is a merge blocker.
- Commit at least once per item; the checklist tick lands with the controller
  merge, you record the test names in your report.

## Test law (GOAL §3, applies to EVERY item)

Each fixed item lands with, in the same commit:
1. `+` positive — corrected behavior proven end to end (real CLI or library
   route, not a stub).
2. `−` negative — the related failure mode is refused with the right
   diagnostic (code + location), not silently tolerated.
3. `R` regression — the original repro, named `reg_<ID>_<slug>` (file or
   OUnit case), asserted to keep passing.

Doc-only items (LD-P1) instead add the doc-lint/`+` note or an explicit
`R: n/a (doc)` note in the report.

## Items

### M24 — product_compile.ml:809,814 preflight token fold
`try … with _ -> init` swallows everything; `st @ [tok]` is quadratic.
Fix: narrow the catch to the intended failure, accumulate tokens
tail-recursively (cons + rev). `+` preflight succeeds on a normal source;
`−` an unexpected preflight exception now surfaces (typed or re-raised)
instead of silently degrading; `R` reg_M24.

### M25 — product_compile.ml:3651-3657,3788-3792 pluc via raw Sys.command
No timeout; duplicates the cost parser though a bounded runner
(`Flagship_process`) exists in the same library. Fix: route through the
bounded runner, drop the duplicated parser. `+` cost/flat still computed on
a pluc-availability-gated test (keep existing skip-if semantics); `−` a hung
or failing pluc invocation is bounded/refused, not wedged; `R` reg_M25.

### M26 — hex_bytes ×4 (v2_teaching.ml:11, v2_teaching_core.ml:29,
canonical_v2.ml:1122, dune preprocess inlining)
Replace the copies with the substrate decoder `Cabol_common.Hex.decode`
(controller lands it first; if it is not on your base when you get here,
STOP and report). Note its contract: EMPTY and odd-length input are
rejected. `+` a teaching-route hex literal still decodes; `−` empty and
odd-length hex refuse; `R` reg_M26 (the triple-copy shape must stay gone —
assert via the single canonical call site).

### M27 — product_compile.ml monolith / fixture builders in the public CMI
~1,500 lines of fixture builders are exposed via `pascard.mli:931-968`.
Fix: split fixtures into a non-public module (or test-support library).
Keep every existing consumer compiling. `+` public API shrinks while tests
still exercise the fixtures; `−` removed-from-CMI names are gone (compile
failure is the refusal); `R` reg_M27 (a public-surface census assertion —
e.g. the mli no longer advertises the fixture module — plus behavior pins).

### M28 — surface_bridge.ml:819-820 escaping Failure/Invalid_argument become
EOF-pinned PASC-P5-E010 parse errors
Fix: internal errors get a DISTINCT code (e.g. PASC-INTERNAL-*) and keep the
exception message, never mis-pinned EOF locations. `+` a parse error still
reports PASC-P5-E010 at its true location; `−` an internal Failure/Invalid_
argument surfaces as the new internal code with the original message, not
E010-at-EOF; `R` reg_M28.

### L27 — ambient parser refs (lock+reset verified)
Verify the lock/reset discipline; replace ambient mutable refs with explicit
passing where bounded. If the lock is genuinely required, document the
invariant in-code; `R` a concurrency-shaped regression test (two sequential
parses must not leak state).

### L28 — host_eval.ml:59 `not`-on-int divergence (host-only)
Align host eval with the chain's semantics. `+`/`R` reg_L28 pinning the
aligned result.

### L29 — surface_ast.mli:1-5 header falsely claims unconsumed
Fix the header comment. `R: n/a (doc)` in the report; commit touches only
the comment.

### L30 — client tests compile in examples/pascard/ in place
Move compiled outputs or the build out of the source tree (or clean them).
`+` the example still builds; `−`/`R` a check that the source tree stays
clean after a build (or the documented exclusion).

### L31 — legacy LOVELACE_LEQ/REQUIRE_VALUE_LEQ unconditional-accept
productions shipped (fenced)
Keep fenced but make the fence honest: refuse loudly outside the fence, or
delete. `+` canonical route unaffected; `−` outside the fence the legacy
form refuses with a named retirement diagnostic; `R` reg_L31.

### L32 — 35 skip_if sites can go green instead of red
Audit the skips: each must skip ONLY on its documented environmental
condition and record itself loudly. Convert any skip that hides a real
failure into a failing assertion. `+` report lists the sites audited and
their conditions; `R` at least one previously-silent site converted to an
assertion (reg_L32).

### L33 — [known] FC05 map-size pin churn
No code change. Verify the current pin matches the shipped artifact and
record "known, pinned at <value>" in the report. `R: n/a (known)`.

### RT-P1 — legacy-surface compile fails as generic PASC-P5-E010
"expected ';'"
Give legacy-surface sources a dedicated retirement diagnostic naming the
migration path (contrast AdaBasic's ABAS-CLI-LEGACY-RETIRE). `+` a legacy
program gets the retirement diagnostic with migration guidance; `−` the
generic E010 no longer appears for this class; `R` the review's captured
refusal text (P11) asserted against the new diagnostic.

### LD-P1 — docs state the closed-world recognizer scope
PasCard docs must state prominently that it is a recognizer with a closed
world, not a Pascal. Doc-only. Report includes the exact sections changed.

## Protocol

1. Work only inside the worktree. Run lane suites with `-j1` and
   `OUNIT_RUNNER=sequential`.
2. After each item: run the lane suite; record diff summary, test names,
   suite result, checklist ID.
3. Report back per item: {ID, commit hash, +/−/R test names, suite result,
   substrate blockers (if any), deviations}.
4. Do NOT merge into the controller branch; the controller reviews and
   merges.
