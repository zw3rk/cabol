# WORK ORDER — Karda defect slice (M36–M43, L38–L43, RT-K1, RT-K2, LD-K4)

Worker: KAR.  Worktree: `…/cabol-karda-defects`.  Branch: `family/karda-defects`.
Base: `e57b844b4` (or later controller tag announced at dispatch).
Provider: gpt-6-astra (high).  Scheduler: `-j1`, sequential OUnit runs.

## Scope law

- ACL (write only): `src/karda/`, `test/karda/`, `examples/karda/`.
- Everything else is READ-ONLY. If a fix needs a substrate change, STOP and
  report; the controller lands the substrate piece first. (M56: the canonical
  hex decoder `Cabol_common.Hex.decode` is expected to land before you finish
  — `src/karda/surface.ml:346` is one of the copies; switch it and note its
  empty-input-rejected contract in your M37-adjacent edits.)
- LD-K1/K2/K3 (surface consolidation, purpose-from-type endpoint) are design
  actions pending user sign-off (GOAL §8) — NOT in this work order.
- No attribution trailers. Conventional subjects referencing IDs.
- Never weaken an existing assertion (merge blocker).

## Test law (GOAL §3, every item)

Same-commit trio: `+` positive, `−` negative (refusal with right diagnostic),
`R` regression named `reg_<ID>_<slug>`. Where an item is a pure doc/known
note, say `R: n/a` explicitly in the report.

## Items

### M36 — Parseable-but-unlowerable surface (Scan, Alignment, Generic_each,
All/Any reductions, FC03-plan lookup refused; Sum/`&`/`|`/sha256' DO lower)
`src/karda/typed.ml:363-372`; `src/karda/array_ir.ml:64-111`.
Fix: stop parsing unlowerable forms OR mark them loudly in docs; prefer
refusing at parse time with a precise "not lowerable, use X" diagnostic.
`+` every currently-lowering form still lowers (Sum, `&`, `|`, sha256');
`−` each unlowerable form refuses at parse with a named diagnostic (never a
late KARD-E2213 from the lowerer); `R` reg_M36 per form (the review's
`karda_anti_scan.karda` is the canonical scan seed).

### M37 — `canonical_array_staged` global ref + `assert false` read;
second global in `compile_stage_probe`
`src/karda/surface.ml:2012-2031,2624-2636`. Fix: thread state explicitly;
typed errors instead of assert. `+` staged compile works via explicit state;
`−` the assert path becomes a typed internal error; `R` reg_M37.

### M38 — Karda cost pluc via raw Sys.command, no timeout, `--arg '%s'`
quoting hazard (latent)
`src/karda/array_core.ml:2853-2928`. Fix: `Pluc_process.run_contained`
(backend bounded runner — substrate, read for you; if its API does not fit,
STOP and report). `+` cost path through the bounded runner; `−` a non-zero/
hung pluc is bounded with a diagnostic; `R` reg_M38 (quoting: an arg with a
single quote must not break the command).

### M39 — Three process/pluc harnesses family-wide
`src/karda/karda_tooling.ml:541-641`. Fix: standardize on `Pluc_process`.
`+` one harness remains; `−` n/a note; `R` reg_M39 (a run through the
single harness).

### M40 — karda_tooling collapses flat validator/serializer failure causes
to one generic message + blanket `with _`
`karda_tooling.ml:678,693,711-730`. Fix: propagate the cause. `+` a
validator failure reports its cause; `−` the generic-only message is gone;
`R` reg_M40.

### M41 — Leg-recognition skeleton duplicated narrowing_impl/script_argument_impl
(family policy related) `narrowing_impl.ml:1885-2147`; `script_argument_impl.ml:967-1114`.
Fix: shared parameterised recogniser inside src/karda. `+` both surfaces
recognize the same legs (parity test); `−` n/a note; `R` reg_M41.

### M42 — Karda MODE-conflict block ×3 + `compile_located`/`_for_output` dup
`src/karda/surface.ml:2704-2773,2925-2952,3000-3066`. Fix: hoist a helper.
`+` all three call sites behave identically (parity pins); `−` n/a note;
`R` reg_M42.

### M43 — [known] E2216 composition holes (datum-validity, threshold+validity)
`src/karda/surface.ml:2439-2453,2548-2562`. Bounded action: verify the two
holes are still exactly those two, and either implement the missing
composition IF it is mechanical, or keep documented-known with a precise
refusal naming the unsupported composition. `−` refusing loudly is the
deliverable if not implemented; `R` reg_M43 pins whichever you land.

### L38 — `let () = ignore raise_parse` (`surface.ml:341-344,1968`); unused
test value pins
Remove the dead top-level effect and unused pins. `R` build-level + note.

### L39 — 546-line env-gated self-test compiled into `cabol.karda`
Move the self-test out of the library (test-support or gate to a test-only
executable). `+` library no longer ships it; `−` n/a; `R` reg_L39 census.

### L40 — karda_cli_honesty.ml:170-203 classifier Error arms collapse to
Teaching_vector
Fix: distinct verdicts per Error arm. `+`/`−`/`R` reg_L40.

### L41 — smoke.ml karda/cardalog near-copies
(Karda side:) factor the shared skeleton or accept the copy with a sync
note; cardalog's copy belongs to the CAR worker — coordinate THROUGH THE
CONTROLLER, do not touch src/cardalog. `R` reg_L41.

### L42 — array_core.ml:2861-2876 pluc cost via `int_of_string` (uncaught
Failure on overflow)
Fix: bounded parse with a typed error. `+`/`−`/`R` reg_L42.

### L43 — [known] open family-qualification census tempers FC-port vectors
Known item: verify the census note is current; report `R: n/a (known)`.

### RT-K1 — `karda eval` faults with `Failure("error term")` (exit 1) on
canonical programs — fixture fidelity gap (runtime-verified K19/K20)
Feeds LD-K4 mechanics. Fix: eval must substitute the teaching fixture from
the source's own printed literals, or refuse with the existing exit-3
machinery — never a bare `Failure("error term")`. `+` a canonical program
evals with printed-literal fidelity; `−` when fidelity cannot be established
the refusal is the exit-3 diagnostic; `R` reg_RT_K1 (K19/K20 repros).

### RT-K2 — `--flagship` accepted-and-ignored by `karda compile`
(runtime-verified K22). Fix: refuse like `plan` does, or document loudly at
the point of acceptance (stderr warning naming the ignored flag). Prefer
refusing for consistency. `+` flagship route unaffected where honored; `−`
compile + `--flagship` refuses (or warns loudly) — never silent; `R`
reg_RT_K2 (K22 repro).

### LD-K4 — Eval: substitute the teaching fixture from the source's own
literals (printed) or refuse with the existing exit-3 machinery
This is the LD-K4 mechanics item (adjudicated as implementable without the
§8 sign-off since it does not change accepted surface): implement the
substitution. `+` eval output matches the source's own literals; `−`
mismatch → exit-3 refusal; `R` reg_LD_K4.

### PRE-CAMPAIGN-DRIFT — canonical FC01 public fingerprint pin is stale at
the campaign base (NOT caused by campaign work; controller-attributed)
`test/karda/public_compile_profile_suite.ml:897,900` pin 94e5e4e2… but the
artifact at the pristine campaign base `e57b844b4` hashes 48667f98… (the
controller reproduced the identical mismatch with no campaign changes —
attribution evidence in REMEDIATION-LOG.md). The drift predates the campaign
(probably the 2026-09-12 sha256+validity compose commits touching shared leg
builders). Fix: diff the current canonical FC01 artifact against the pinned
era, confirm the delta is exactly the expected compose change, then re-pin
94e5e4e2→48667f98 (and the mutant pin) with a recorded rationale in the
commit message — never a silent regeneration. `+` gate green with the new
pins; `R` the pin itself.

## Protocol

`-j1`, sequential OUnit, per-item commits, per-item report {ID, commit,
+/−/R names, suite result, blockers, deviations}. Controller reviews and
merges; you never merge to the controller branch.
