# WORK ORDER — CardaLog defect slice (M44–M46, L44–L53, RT-D1, LD-D2 bounded)

Worker: CAR.  Worktree: `…/cabol-cardalog-defects`.  Branch: `family/cardalog-defects`.
Base: `e57b844b4` (or later controller tag announced at dispatch).
Provider: gpt-6-astra (high).  Scheduler: `-j1`, sequential OUnit runs.

## Scope law

- ACL (write only): `src/cardalog/`, `test/cardalog/`, `examples/cardalog/`.
- Everything else is READ-ONLY. Substrate needs → STOP and report (M56's
  `Cabol_common.Hex.decode` is landing substrate-side; `src/cardalog/surface.ml:1496`
  and `checked.ml:362` hex copies switch to it in your lane — note its
  empty-input-rejected contract, which CHANGES today's empty-accepted
  behavior deliberately).
- LD-D4 (`pkh("…")` constructor; atoms-as-keys become parse errors) is a
  BREAKING grammar change pending user sign-off (GOAL §8) — NOT in this work
  order. Do not implement it.
- No attribution trailers. Conventional subjects referencing IDs.
- Never weaken an existing assertion (merge blocker).

## Test law (GOAL §3, every item)

Same-commit trio: `+` positive, `−` negative (refusal with right diagnostic),
`R` regression named `reg_<ID>_<slug>`. Pure notes say `R: n/a` explicitly.

## Items

### M44 — L5 pluc-cost tests skip unconditionally without pluc;
CABOL_REQUIRE_PLUC honored only in pascard/adabasic despite ARCHITECTURE.md
`test/cardalog/test_cardalog.ml:2960-2962`.
Fix: add the CABOL_REQUIRE_PLUC override in cardalog; keep skip semantics
identical to pascard/adabasic. ARCHITECTURE.md wording: report the exact
sentence; the controller applies it (substrate doc). `+` with pluc present
the cost tests run; `−` with CABOL_REQUIRE_PLUC=1 and no pluc the suite
FAILS (not skips); `R` reg_M44.

### M45 — fc03/fc05/relcore shell pluc (GNU timeout or none; stderr
discarded) vs `run_contained` in cardalog_main
`fc03_live_cps.ml:62-93`; `relcore.ml:2245-2258`. Fix: standardize on
`Pluc_process.run_contained`. `+` routes produce the same results through
the contained runner; `−` a failing/hung pluc is bounded with stderr
captured into the diagnostic; `R` reg_M45.

### M46 — Line-route fragment errors pinned at line 1; `signer_line` discarded
`cardalog_public_private.ml:189-192,246-250`. Fix: thread the real line.
`+` fragment errors report the signer's line; `−` line-1 pinning is gone
(assert on a repro whose error must land off line 1); `R` reg_M46.

### M45-adjacent substrate note — KAR worker standardizes karda on
Pluc_process in parallel; do NOT touch src/karda; your lane only.

### L44 — compile `--flagship` validated-then-ignored (documented GEN-8)
Fix: warn when ignored (stderr, naming the flag) or honor it — prefer the
loud warning per GEN-8 doc. `−` silence is the defect: `--flagship compile`
must warn; `+`/`R` reg_L44.

### L45 — line route has no compiled example
Add one compiled example under examples/cardalog/ exercising the line route.
`+` the example compiles via the CLI; `R` reg_L45 (the example is wired into
the lane suite).

### L46 — cardalog.ml:5-10 facade aliases not exported
Export the aliases honestly (or delete if dead). `+`/`R` reg_L46.

### L47 — cardalog_tooling.ml:1089 failwith + no top-level handler
(`cardalog_main.ml:860`)
Fix: typed error up to the CLI boundary with a diagnostic. `+` normal route
unaffected; `−` the failure becomes a diagnostic, not an unhandled
exception; `R` reg_L47.

### L48 — 6 guarded `Error _ -> assert false` refutation matches
Replace with typed internal errors carrying the Error payload. `−` the
impossible-now-refused path reports instead of crashing; `R` reg_L48.

### L49 — `check --family-diagnostic FILE` order-sensitive, undocumented
Fix: document the ordering AND make it order-insensitive if mechanical, else
document loudly at the point of use. `−` wrong order → clear diagnostic or
documented behavior; `R` reg_L49.

### L50 — legacy refusal code differs by entry (CLOG-LC2-E-LEGACY vs -E-SHAPE;
tooling.ml:1615-1624,1892-1895)
Fix: one code per semantic class, consistently. `+` both entries emit the
same code for the same class; `−` divergence is a test failure; `R` reg_L50.

### L51 — 4 near-identical fc0X cps skeletons + plan preludes + 3 line-sniffers
Factor the shared skeleton inside src/cardalog. `+` behavior identical
(parity pins across the four); `−` n/a; `R` reg_L51.

### L52 — test_tooling_cli.ml:244 vacuous `>= 0` assertion
Make the assertion real (exact expected value/shape). `+` the strengthened
assertion passes; `R` reg_L52 (the assertion itself).

### L53 — general-route plan prints only a stamp
Make plan print exactly what compile will lower, plus evidence (this is the
LD-D2 bounded first step: plan/compile share ONE canonical-plan builder in
src/cardalog; bounded = no new evidence). Replace or omit the not-real
`bounds.signatories` plan field per LD-D2. `+` plan and compile agree on a
golden pair; `−` the fabricated signatories field is gone or replaced by a
real one; `R` reg_L53.

### RT-D1 — Narrowing surface unreachable from `cardalog compile` —
bounded-auth claims `:- context(Ctx).` files and refuses with
CLOG-LC2-E-SHAPE, mis-describing the prelude as a "source query"
(runtime-verified C13/C14)
Bounded action: EITHER route narrowing files honestly (dedicated diagnostic
naming the route they need) OR archive the ports with an honest note in the
docs + a precise refusal. Do NOT build new evidence. `+` supported routes
unchanged; `−` a narrowing file gets the honest, specific refusal (never the
mis-describing E-SHAPE text); `R` reg_RT_D1 (C13/C14 repro text).

## Protocol

`-j1`, sequential OUnit, per-item commits, per-item report {ID, commit,
+/−/R names, suite result, blockers, deviations}. Controller reviews and
merges; you never merge to the controller branch.
