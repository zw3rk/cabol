# WORK ORDER — property harness: midnight-proof-runner-replay-schema iteration 72 mock-delegation drift

**Date:** 2026-10-02 · **Implementor:** mus · **Controller:** kimi ·
**No commits.** GAPS OPEN (`lode/GAPS.md`, "2026-10-02 property harness
— midnight-proof-runner-replay-schema fails at iteration 72 despite
full mock delegation"). Lane B of the two-lane sequential queue —
start only after lane A
(`midnight-pure-circuit-fail-closed-2026-10-02`) is reported and its
suite runs are done.

## Defect

`test_generated_properties.exe` property
`midnight-proof-runner-replay-schema`, iteration 72, scenario
`verified-ledger-vector-success`: `compileResult.hasErrors expected
false but got true`. Dumped diagnostics: the environmental gate pair
(`MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY` + `...-FAILED`)
despite full mock delegation configs (fake serializer/proof-tool/
runner) that the scenario expects to satisfy the gate
(`scenario_official_success = true`). Iterations 0–71 pass in the same
environment. Proven pre-existing and flip-campaign-independent
(lexer-revert, lane-stash, flip-pin controls all reproduce identically
— flip+verify LANE 6 dossier
`lode/critical-review/property-renderers-rootcause-2026-10-02/` §5).
Full-harness-green is BLOCKED on this lane.

**Ranked suspects (from the L6 dossier):**

1. **Mock-delegation drift (prime):** the fake configs no longer
   satisfy a gate link — suspect a recently-added/tightened link
   (digest binding? lifecycle check?). Supporting: the dump shows ONLY
   the two gate diagnostics, no validation errors, so the generated
   program itself is clean.
2. **Scenario-program drift:** the generated
   `verified-ledger-vector-success` program trips a new validation
   refusal — disfavored (no validation diagnostics), re-check after
   mocks are refreshed.
3. **Environmental dependency:** an uncovered PATH/network input —
   disfavored (sibling mock scenarios 0–71 pass).

## Missions

1. **Deterministic narrow repro:** find the exact exe invocation /
   filter / seed that reaches iteration 72 without running the whole
   harness (`OUNIT_RUNNER=sequential`); document the command in
   EVIDENCE.md.
2. **Root-cause, convicted with evidence:** identify which gate link
   the fakes fail to satisfy. Method: diff the gate's current link set
   against what the fake serializer/proof-tool/runner configs provide;
   `git log -S`/`-G` on the gate checks vs the mock setup to find when
   they diverged. No speculative fixes — convict one suspect or
   promote a new one with evidence.
3. **Fix, mock-side or gate-side as evidence dictates — NO weakening:**
   if the gate link is correct, bring the mocks up to contract; if the
   evidence convicts a GATE bug (fix belongs in `src/midnight/**`),
   document the conviction and STOP — controller reviews before any
   gate-behavior change.
4. **Re-run:** replay-schema green through its full iteration range;
   then the FULL property harness green — or an honest STOP with the
   next masked failure + ranked suspects (further failures may sit
   behind this one).
5. **Docs:** GAPS entry → RESOLVED (leave commit ref placeholder) or
   updated with the next masked failure; dossier EVIDENCE.md with
   repro command, root-cause, fix, and run logs.

## Acceptance

- Deterministic repro documented; root-cause convicted with evidence;
  fix with zero assertion/gate weakening; replay-schema full-range
  green; full harness green or honest STOP; dossier complete.
  Controller then independently re-verifies (own replay-schema run +
  diff review for weakening) and commits.

## Boundaries

Writes: `test/property/**`, `lode/GAPS.md`, this dossier.
`src/midnight/**` only after controller sign-off on a convicted gate
bug. No commits. Load discipline: `-j 1`, sequential OUnit, full
harness only when 5-min load < 40. Lane A's commits may land mid-lane
(controller-owned); rebase your mental model, not the tree — report
any interference.
