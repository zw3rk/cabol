# Blaster completion plan

**Updated** 2026-12-15

**Applies to:** current integration HEAD and successors
**Authoritative product state:** **0/24 product-closed**

`lode/BLASTER_STATUS.{json,md}` is the machine authority for the corpus. All
retained canonical proof receipts are stale or legacy-unsealed. The seven
refinement fixtures are pattern-closed, not product-closed. Historical 24/24
claims remain evidence of earlier runs only.

This file is the current execution plan. The previous August wave log remains
available in Git history and in its linked dossiers under
`lode/critical-review/`. Do not use an old wave statement as current status.

## v0.3.0 verification replay · 2026-12-15

**0/24 product proofs closed.** The pilot revision is `950f64ec1`. Earlier
24/24 preparation (17 direct, 7 refinement) is separate from proof closure.
The pilot gate remains open, so the rest of the proof matrix did not run.
No canonical product receipt changed. Bank-09 and Bank-10 retain reverse-only
transport.

### Scope and checks

The existing model uses physical LINKAGE arity and inclusive interval bounds.
An open upper 11 ends at 10, so deadline 10 fails the strict comparison.
The nullary matcher still applies just the Unit thunk, preserving returned
lambdas and outer captures. This replay changed only vesting proof steps
across 24 generated trees. All theorem statements, hypotheses and 72 Flat,
UPLC and CBOR hex files matched the preceding generation byte for byte.
The updated tree pin passed 24/24 and the generator suite passed 479/479.

A repeated symbolic list Case now selects a CEK state before a single
reference run. Dispatch has already consumed one step. Both cons arguments
remain on the real stack, so partial application and exhausted fuel follow
the reference machine. Symbolic `unValueData` uses the pinned decoder and
binds the successful Value once. Only that branch executes the continuation.
An unknown outer constant still goes through the reference builtin.

| Pilot | Distinct prepared expression nodes | Distinct reference runs |
| --- | ---: | ---: |
| vesting | 2,158 → 1,385 | 18 → 9 |
| nft-sale | 1,079 → 817 | 5 → 4 |
| bank | 4,914 → 3,069 | 64 → 32 |

The 51 base CEK differential cases and the symbolic module built. Lean
checked all three list representations, arbitrary branch counts and stacks,
the recursive spine at 39 and 80 steps, and the Value split for arbitrary
Data, stack and remaining fuel. Concrete lookups covered key order, misses,
zero quantities and duplicates. The three checked dispatch and recursion
theorems use only `propext`, `Classical.choice` and `Quot.sound`. The axiom
policy passed all 70 modules.

### Phase measurements

Run `python3 scripts/profile_blaster_phases.py PROJECT FRESH_DIRECTORY` after
building Prepared and Obligations. The scratch overlay records monotonic
events without producing proof evidence. These single 175 s probes ran on a
contended host. Timings exclude startup and include tactic setup through
entry to Blaster optimization. A truncated phase gives only a lower bound.

| Pilot | Previous profile | Revised profile |
| --- | --- | --- |
| vesting | 167.8 s in tactics, 236 goals, no Blaster | 33.8 s in tactics, 30.5 s optimizing, 4.9 s sweeping, stack overflow 4.9 s into translation |
| nft-sale | 26.5 s in tactics, about 143 s optimizing, no SMT | 9.7 s in tactics, 64.7 s optimizing across two goals, 1.4 s translating, 1.5 s solving |
| bank | 168.7 s in tactics, no Blaster | 171.5 s in tactics, 20 goals at redeemer simplification, no Blaster |

Splitting the projected interval matches reduced vesting's range goals
from 236 to 2. nft-sale now has one explicit Value result split and no
residual builtin step. The scratch solver reported a counterexample. A
separate Lean check by definitional equality, with no axioms, isolated a
domain mismatch. For the singleton ADA map with quantity 2^127,
`validTxOutValue` returns true and `unValueData` returns
`unValueData: quantity out of bounds`. Both accept 2^127 − 1. This is a
local predicate check. It does not certify a complete context witness.

### Sealed replay at matrix limits

Each target ran serially under a 3,600 s outer cap with the normal 10 s
solver limit. All three direct runs built Prepared and Obligations.
The ledger links their three content-addressed `proof-attempt-v1` records.
The lift log has a separate deep-pin stamp. No run emitted a completion.

| Target | Result |
| --- | --- |
| vesting | Lean exited 134 with stack overflow even at 262,144 KiB of thread stack. |
| nft-sale | Blaster reported `Falsified` at 228:4. The exact output Value from this model also reproduced the quantity mismatch in Lean without axioms. |
| bank | Theorems hit the outer cap. |
| bank UniversalLift | The rebuild hit the outer cap after PinnedConversion, Obligations and Prepared built. |

The two timeouts are inconclusive. The long builds did not include the
profiling overlay, so the last phase measured at 175 s cannot be assumed to
account for the whole hour.

### Next verification steps

1. Replay the entire nft-sale solver model against the reference CEK and
   source predicates. Resolve the quantity domain explicitly before changing
   any theorem. Keep the canonical PV11 checks intact.
2. Trace translation depth in vesting to locate the stack overflow. Increasing
   the thread stack alone did not resolve it.
3. Measure the bank redeemer splits and simplify projected facts before
   expanding additional constructors. Recheck both bank targets before
   extending the matrix.

## Non-negotiable boundaries

1. **Preserve the frozen CABOL surface.** Do not change the CABOL lexer,
   parser, grammar, public syntax, or migrated corpus syntax for this work.
   Resolve findings in Blaster validation, lowering, generated Lean, runner,
   and evidence tooling. A syntax change requires a separate red test, design
   review, and explicit user approval.
2. **No claim inflation.** Product closure requires current proof evidence;
   pattern closure, structural checks, old receipts, and dry runs do not count.
3. **No weaker theorem to recover closure.** Do not strengthen hypotheses,
   weaken conclusions, remove residual checks, or weaken mutation and
   anti-fake-close controls merely to make a proof finish. Any theorem-domain
   change requires an explicit reviewed explanation.
4. **Bound every Lean/Lake command.** Use the repository timeout wrappers.
   Keep heavyweight builds serial with small job limits. Preserve timed-out or
   contended runs as inconclusive attempts.
5. **Evidence fails closed.** A missing, legacy, ambiguous, or mismatched input
   binding makes a receipt ineligible for product closure.
6. **Do not repin generated identities blindly.** Review and explain every
   generated-tree delta before accepting new hashes.

## Completion claim

The current campaign can claim **24/24 product-closed** only when all of the
following are true at one exact source revision:

- all fast Blaster checks pass;
- the generator identity baseline represents reviewed current output;
- each of the 24 rows has a fresh sealed proof-run-v3 receipt;
- each refinement row also has a current input-bound UniversalLift receipt;
- receipt validation binds the exact CABOL, generated Lean, dependency,
  toolchain, runner, log, completion record, and theorem object inputs;
- no row is stale, legacy-unsealed, vacuous, structurally ineligible, or open;
- the generated status registry passes drift and vacuity checks;
- a fresh independent review accepts the final receipt set and claim wording.

This claim still does **not** mean Aiken byte equivalence, automatic source
localization, full validator safety, full multi-script behavior, or complete
residual coverage of every named bug.

## Dependency order

```text
B0 freeze current truth
  -> B1 repair evidence trust
  -> B2 repair fast gates
  -> B3 settle theorem-model semantics
  -> B4 renew generated identity baseline
  -> B5 run the 24-row proof campaign
  -> B6 regenerate and review the product claim
  -> B7 synchronize documentation

B8 maintainability follows closure unless a smaller change is required by
B1-B4. Bank-09 free-leaf research is a separate deferred lane.
```

## B0 — Freeze the truthful baseline

- [ ] Record the campaign source revision and dirty-tree disposition.
- [ ] Confirm `python3 scripts/blaster_status.py --check-drift` passes.
- [ ] Confirm `python3 scripts/blaster_status.py --check-vacuity` passes.
- [ ] Preserve the current 0/24 registry before changing receipt logic.
- [ ] Keep all old canonical receipts as historical inputs or archive them by
      the existing receipt rules; never mutate them into current receipts.
- [ ] Record failed proof attempts outside canonical valid receipt paths.

**Exit:** the campaign starts from a reproducible 0/24 state with no current
24/24 statement.

## B1 — Repair the evidence trust boundary

### B1.1 Product receipt v3 and shared provenance

- [ ] Version the common provenance boundary used by both product and
      UniversalLift receipts.
- [ ] Bind the proof runner, provenance implementation, and reviewed generator
      revision identities on both paths.
- [ ] Prove that the sealed generated inputs came from that reviewed generator
      revision.
- [ ] Add runner, provenance-implementation, and generator mutation negatives
      for both receipt paths.
- [ ] Keep arbitrary extra Lake targets ineligible for product evidence.

### B1.2 UniversalLift receipt v2

- [ ] Define a versioned UniversalLift receipt schema.
- [ ] Bind the exact CABOL source digest.
- [ ] Bind the generated project manifest and all proof-relevant generated
      Lean inputs.
- [ ] Bind the complete deep-pin Lean source closure, including pin companion,
      Lift, UniversalLift, and imported local modules.
- [ ] Bind `lean-toolchain`, `lakefile.lean`, `lake-manifest.json`, dependency
      source trees, proof-tool derivation, runner identity, and command target.
- [ ] Bind one successful bounded log, its terminal completion record, and the
      fresh theorem-object digest from the same run.
- [ ] Make `blaster_status.py` reject legacy or digest-only UniversalLift
      receipts for product closure.
- [ ] Do not retain the current trusted-digest-only Bank-09 exception as a
      product-closing path.
- [ ] Make UniversalLift explicitly use the same fresh-object removal,
      eligible-tool, provenance, and terminal-completion controls as product
      proofs.

### B1.3 Evidence mutation tests

- [ ] Starting from a valid fixture receipt, mutate each sealed input class and
      require `universalLift=false` and `productClosed=false`.
- [ ] Cover CABOL source, generated Lean, deep-pin source, pin companion,
      toolchain, dependency, runner, completion record, log, and theorem object.
- [ ] Add missing-field, wrong-schema, mixed-run, and copied-receipt negatives.
- [ ] Retain a positive test for a fully sealed current receipt.

### B1.4 Proof-policy closure

- [ ] Define checked theorem roles before extending the axiom target list.
- [ ] Forbid `sorryAx` and undeclared axioms in every role.
- [ ] Preserve strict constructive checks for pattern finals.
- [ ] Record and review the actual `Blaster.Tactic.blasterProven` dependency of
      product-SMT pin companions and lifts. Do not present these roles as
      axiom-free or make constructive rewrites an implicit renewal prerequisite.
- [ ] Add approved-role positives and unexpected-axiom negatives, including
      transitive imports.
- [ ] Run bounded live transitive axiom checks for every generated product final
      and each wired lift theorem during B5.
- [ ] Require the complete expected declaration set, zero process exit, and the
      reviewed role-specific axiom allowlist. Missing, partial,
      unexpected-axiom, or failed output fails the gate.
- [ ] Retain each live check log and bind its declaration, theorem role, policy
      version, and theorem-object digest to the corresponding campaign evidence.
- [ ] Add paired live-check tests for successful output, partial output followed
      by process failure, missing declarations, and an unexpected transitive
      axiom.
- [ ] Replace the directory-wide `deep_pin` heartbeat exemption with an exact
      reviewed allowlist.
- [ ] Make a missing required deep-pin module fail instead of becoming
      optional by path convention.

**Exit:** no old or source-unbound UniversalLift result can help close a row;
mutation tests demonstrate this property.

## B2 — Repair the fast gates

### B2.1 Known red and false-green gates

- [ ] Point the product-integrity heartbeat check at the current generator
      implementation rather than the three-line public facade.
- [ ] Point the flake dependency-pin check at the current pin definitions.
- [ ] Validate the complete `BLASTER_CTF_CASES` selector before any work.
- [ ] Reject unknown, duplicate, empty, whitespace-only, and malformed case
      identifiers.
- [ ] Add a regression where one valid and one unknown case must fail and name
      the unknown case.
- [ ] Separate hermetic receipt/provenance unit tests from Nix realization.
- [ ] Add an integration prerequisite that realizes `blaster-proof-tools`
      once, or fails with a precise prerequisite diagnostic.
- [ ] Repair the prepared-CEK matrix proof-tool environment handoff across its
      `env -i` boundary.
- [ ] Add paired tests: the exact approved tool identity reaches the real
      runner boundary; missing or wrong identities fail before Lake.
- [ ] Treat the current full prepared-CEK matrix as a qualification run, not a
      receipt writer, until B5 supplies immutable artifact retention and
      receipt publication.

### B2.2 One fast aggregate

- [ ] Add a self-documenting `test-blaster-fast` Make target.
- [ ] Include the OCaml generator suite, status drift, vacuity, status self-test,
      selector tests, manifest validator and runner,
      workspace lock, prep-CEK qualification and matrix unit checks, structural
      integrity, pin fidelity, residual structural checks, and axiom policy.
- [ ] Make status self-tests accept an honestly open or stale corpus registry.
      Test valid-receipt classification with isolated fixtures rather than
      requiring completed live corpus proofs.
- [ ] After B1 changes receipt eligibility, regenerate the honestly open
      registry and then require its drift check to pass.
- [ ] Keep generator identity outside the aggregate until B4 renews its
      baseline; add it to the required aggregate immediately after B4 exits.
- [ ] Keep tests that need realized Nix outputs in a clearly named integration
      subtarget rather than disguising them as hermetic unit tests.
- [ ] Run the fast aggregate in CI.
- [ ] Label structural checks as structural; do not describe them as live Lean
      proofs.

**Exit:** the implemented hermetic gates are green from a documented clean
environment, an honestly open registry passes, and a bad requested selector
cannot be ignored. Generator identity becomes a required green gate at B4;
live theorem axiom checks run with B5 proofs.

## B3 — Settle theorem-model semantics without changing CABOL syntax

### B3.1 `OCCURS` bounds

- [ ] Write a red theorem-model test with `OCCURS 1` and a relevant second
      transaction element.
- [ ] Run the case with and without `ASSUME VALID LEDGER CONTEXT`.
- [ ] Add equivalent nested policy-map and token-map tail cases.
- [ ] Compare the generated Lean interpretation with the existing CABOL-to-UPLC
      runtime behavior.
- [ ] State whether each predicate denotes the full ledger collection or the
      existing bounded CABOL view.
- [ ] Fix Blaster lowering or add a source-located Blaster eligibility error if
      the frozen source cannot be modeled soundly. Do not change the grammar or
      rewrite migrated contracts to hide the mismatch.

### B3.2 Partial-operation behavior

- [ ] Differentially test malformed Data, failed conversions, invalid indices,
      and out-of-range fields against CEK behavior.
- [ ] Where UPLC fails, preserve failure in the Lean model or require an
      explicit validated precondition. Do not silently substitute `0`, `""`,
      empty data, or an empty list.

### B3.3 Internal Lean names

- [ ] Test CABOL theorem identifiers that coincide with Lean keywords.
- [ ] Encode or quote generated Lean declaration names internally, or issue a
      source-located Blaster validation error. Do not narrow CABOL syntax.

### B3.4 Test and scope rule

- [ ] Give every fix a failing-case and correct-case test.
- [ ] Cover relevant and irrelevant collection tails, in-range and out-of-range
      operations, valid and malformed Data, and ordinary and Lean-keyword
      identifiers.
- [ ] If the result is an eligibility error, prove that valid neighboring cases
      remain eligible.
- [ ] Audit operations exercised by the 24 rows first. Track broader language
      model coverage separately unless a shared defect affects corpus soundness.

**Exit:** focused tests establish that the generated theorem has the same
relevant behavior as the compiled frozen CABOL source.

## B4 — Renew the generated identity baseline

- [ ] Locate retained baseline trees or reconstruct them from the recorded
      baseline source revision and generation command in an isolated checkout.
- [ ] Require every reconstructed tree to match its existing expected hash
      before treating it as the baseline.
- [ ] Retain baseline and candidate trees, generation metadata, and reviewed
      file diffs.
- [ ] If reconstruction fails, record the gap and obtain an explicit
      baseline-replacement review; do not silently repin.
- [ ] Generate all 24 projects at one clean source revision.
- [ ] Diff every generated tree against the retained baseline.
- [ ] Classify each delta by the source change that caused it.
- [ ] Reject unexplained changes, especially in Spec, Prepared, Theorems,
      manifest metadata, tool pins, and proof targets.
- [ ] Update the 24 expected hashes only after the review is complete.
- [ ] Run `make test-blaster-generator-identity` twice from clean generation and
      require identical results.

**Exit:** generator identity is green and represents reviewed semantics, not a
mechanical repin.

## B5 — Run the current 24-row proof campaign

### B5.1 Campaign driver and immutable retention

- [ ] Prepare one resumable receipt-aware 24-row driver, or a controller-owned
      ledger that invokes the existing direct and refinement targets without
      manual omission risk, before any proof execution.
- [ ] Validate the requested row set exactly before execution.
- [ ] Consume the committed per-row profiles and caps. Remove the direct
      driver's blanket 1800-second override.
- [ ] Add positive cap tests for CTF-07 and Bank-13 at 3600 seconds and a
      negative cap-drift test.
- [ ] Allocate immutable per-attempt logs and proof workspaces.
- [ ] Retain every artifact referenced by a canonical receipt under a documented
      campaign retention policy.
- [ ] Resume only after validating the complete retained evidence.
- [ ] Add a regression: successful receipt, then failed retry; the earlier
      receipt and every referenced artifact remain valid and byte-unchanged.
- [ ] Record start/end revision, tool identities, per-row command, timeout,
      outcome, receipt path, and failure-attempt path.
- [ ] Implement, test, independently review, and commit the driver, cap
      handling, and retention changes before freezing the proof revision.

### B5.2 Freeze and qualify the proof revision

- [ ] Pin the final clean source revision and build the Nix proof
      tools/dependencies once.
- [ ] Require B1-B4 and the committed B5.1 tooling green before starting
      heavyweight proofs.
- [ ] Rerun the required fast checks at that exact revision.
- [ ] Run the bounded `test-blaster-prep-cek-census`,
      `test-blaster-prep-cek-semantics-nix`, and
      `test-blaster-prep-cek-mutation-nix` qualification gates.
- [ ] Use controller scheduling, serial fixture execution, `-j 1` where
      applicable, and the committed per-case timeout caps.
- [ ] Confirm disk, memory, and workspace-lock preconditions.
- [ ] If proof-relevant source changes later, record a new revision and
      revalidate every affected item of evidence.

### B5.3 Direct rows

- [ ] Run the receipt-writing direct matrix for all 17 direct fixtures.
- [ ] Require one current proof-run-v3 receipt per row.
- [ ] Preserve each failure or timeout as an attempt without overwriting a
      valid canonical receipt.

### B5.4 Refinement rows

- [ ] Rebuild the seven UniversalLift paths under the B1 schema.
- [ ] Run the corresponding product theorem for each refinement row.
- [ ] Require both current UniversalLift and product-proof evidence.
- [ ] Treat Bank-09 like every other row for evidence eligibility. Its
      free-leaf research may remain deferred, but a legacy digest cannot close
      the product row.

**Exit:** every row has current evidence or is explicitly open. A partial run
must report its actual fraction and must not inherit closure from an old run.

## B6 — Regenerate and review the claim

- [ ] Run `make blaster-status`; do not edit generated registries manually.
- [ ] Run status drift, vacuity, anti-fake-close, evidence freshness, axiom, and
      generator identity gates again.
- [ ] Confirm all 24 CABOL and generated-input hashes match the proof receipts.
- [ ] Confirm direct/refinement classification and residual floors are intact.
- [ ] Obtain a fresh-context independent review of the receipt set, status
      calculation, exceptions, and final claim wording.
- [ ] Restore a 24/24 claim only after an ACCEPT verdict. Otherwise retain the
      exact lower count and open reasons.

**Exit:** the registry and prose state the same independently reviewed result.

## B7 — Synchronize documentation

- [ ] Update `lode/STATE.md` and the corpus write-up with the exact campaign
      revision, receipt versions, results, and remaining limits.
- [ ] Mark old 24/24 passages in `GAPS.md`, `ROADMAP.md`, and historical review
      summaries as superseded rather than current.
- [ ] Correct the CTF-02 rejection note to 1 and Bank-06 to 2 in the residual
      document and source comments that carry the old counts.
- [ ] Clarify Bank-09 product evidence separately from free-leaf research.
- [ ] Keep the restored claim limited to exploit acceptance under authored
      hypotheses.

**Exit:** a reader cannot mistake historical closure, structural policy, or a
deferred research result for current product proof.

## B8 — Maintainability after product closure

- [ ] Remove the `DUMP2:` test diagnostic.
- [ ] Split `test_blaster_theorem.ml` by validation, lowering, scaffolding, and
      evidence behavior while preserving all tests.
- [ ] Split pure receipt/provenance logic from shell orchestration after adding
      characterization coverage.
- [ ] Make generated-project publication transactional: stage, validate, then
      replace the destination.
- [ ] Define and test reused-output behavior when a new source has no theorem.
- [ ] Remove unbounded raw Lake commands from the generated README.
- [ ] Propose a narrow `blaster_gen.mli` separately. Adding it is an
      approval-gated breaking API change.

## Separate deferred research

The Bank-09 free-leaf CEK Halt, automatic source localization, byte-identical
Aiken equivalence, stronger residuals for partial fixtures, and multi-script
end-to-end theorems are valuable but are not hidden prerequisites for this
campaign. Start each as a separately reviewed goal. Do not extend proof caps or
run unbounded Lean jobs to fold them into receipt renewal.

## Required verification commands

Fast checks should be exposed by `make test-blaster-fast`. Until that aggregate
exists, the current components include:

```sh
nix develop -c dune exec -j 1 -- test/test_blaster_theorem.exe -runner sequential
nix develop -c make test-blaster-generator-identity
nix develop -c make test-blaster-status
nix develop -c make test-blaster-ctf-driver
nix develop -c make test-blaster-manifest-validator
nix develop -c make test-blaster-manifest-runner
nix develop -c make test-blaster-workspace-lock
nix develop -c make test-blaster-prep-cek-qualification-unit
nix develop -c make test-blaster-ctf-prep-cek-matrix-unit
nix develop -c make test-blaster-product-integrity-structural
nix develop -c make test-blaster-pin-fidelity
nix develop -c make test-blaster-axiom-allowlist
```

Heavy proof commands must remain bounded. The existing entry points include
`make test-blaster-direct-matrix-nix`, the focused per-fixture `*-nix` targets,
`make test-blaster-universal-lift-rebuild-nix`, and the bounded prepared-CEK
matrix. The existing full prepared-CEK matrix is a qualification run, not a
receipt writer, until B5.2 is complete. Do not run heavyweight targets
concurrently on the shared host. Pass the required small Dune job limit through
aggregate targets.

## Lane 93 r5 outcome (2026-11-16, merged main f15e8565b: lanes 95 + 97)

> Lane observation, not product evidence — authoritative product state stays
> **0/24** (`lode/BLASTER_STATUS.json`; all receipts stale/legacy-unsealed).

Branch `family/blaster-triage-20261114` merged main (lane 95 datum-less
spends: ignorers accept a Nothing datum; lane 97 paid-to sums count every
output) and reran the 22 Falsified-vacuous-by-S-02A rows plus the 5
Timeout-upstream-Theorems-solver rows under the merged generator and
compiler (bounds: prep-fuel 10000, solver-timeout 3 with t=30 follow-ups
for the two remaining timeouts, maxHeartbeats 80000000, per-module lake
bound 1200 s). Full 27-row table: lane report
`T/muse/btriage-r5/report.md` (scratch).

- 25 of the 27 rerun rows are now Valid, including both r4 Theorems
  burners (`output-address-lovelace-total` proves in 76 s,
  `reference-input-address-lovelace-total` in 105 s) and the r4 t=3
  burner `count-signatures-in-function` (35 s). 0 Falsified: no
  counterexample in any row, so no compiler accept/reject defect.
- 2 rows stay Timeout-upstream-Theorems-solver:
  `bitwise-bytestring-function` and `function-datum-hash` burn the full
  1200 s Theorems bound at solver-timeout 3 AND 30 (true secs
  1260/1234 and 1240/1351; Prepared + Obligations fast both times; no
  counterexample, no tactic error). t=120 not run.
- Incidental (reproducer regeneration, same bounds): `threshold-signatures`
  and `append-bytestring` (r4 OTHER tactic-incompleteness) now prove at
  t=3 and t=30 (61-144 s); the r4 silent-non-closure no longer
  reproduces under lane 95. The upstream limitation is still
  demonstrated with pre-lane-95-compiler projects archived in the R4
  reproducer dir. `external-parameters` (R2) and
  `input-address-lovelace` (R3) still fail byte-identically (tactic /
  SMT-printer upstream defects). The 8 BitVec/Fin preprocessing
  rejections (bit-bool, bls-bool, bytes-alias, bytestring-to-integer,
  construct-bytes, index-bytestring, integer-to-bytestring,
  slice-bytestring) rerun under the merged compiler: all 8 still fail
  fast with the identical upstream `BitVec`/`Fin` instance-parameter
  rejection (rc=1, 26-132 s) — stay OTHER-upstream-tactic.
- The 45 Prepared-hang rows were not rerun (out of scope); R1 confirms
  the hang mechanism persists under the merged compiler (Spec 6.5 s,
  Prepared burns 1200 s on the 5673 B policy-id program).
- Four upstream reproducers committed under
  `lode/blaster-upstream-reproducers/` (R1 hang, R2 predqualifier, R3 SMT
  printer, R4 incompleteness with pre/post-lane-95 projects). Not filed
  upstream (user decision 2026-11-14).
- Lane-merge pin debt absorbed with evidence: lanes 92/95 changed 14/24
  generator-identity trees (11 pure codegen: uniform +7/+8 FLAT bytes of
  the lane-95 ignorer dispatch; 3 lane-92 canonical-spelling renames);
  re-pinned in one signed commit after proving BASE==pins 24/24.
  Identity gate green again.

Truthfully: Prepared is not proved for the 45 hang rows, and no proof
exists for the 2 Theorems-timeout rows — they are classified upstream
limits with reproducers, not Valid claims. 0 compiler accept/reject
defects: no Falsified row shows a program accepting what it must reject
or vice versa.

## Lane 93 r4 smoke-triage outcome (2026-11-14)

> Lane observation, not product evidence — authoritative product state stays
> **0/24** (`lode/BLASTER_STATUS.json`; all receipts stale/legacy-unsealed).

Generator `9d9ebff80` (keeps every obligation hypothesis; Fable review
r2-r3 ACCEPT) plus output-identical cleanup `1234d5454` corrected the
r3 record: 45 rows previously listed Valid
on a monotone argument were Valid under the r1 generator only. All 45
were rerun under HEAD at r2 bounds (prep-fuel 10000, solver-timeout 3,
maxHeartbeats 80000000, per-module lake bound 1200 s). Full 128-row
table: lane report `T/muse/btriage-r4/report.md` (scratch).

- 44 Valid under HEAD (11 from r2/r3 HEAD runs + 33 r4 reruns).
- 22 Falsified-vacuous-by-S-02A: Lean counterexamples use ScriptInfo
  datum None, which real pluc rejects at the preamble check; pending
  lane 95 ("ignorers accept"), not merged as of this note. Lean
  predicate and codegen untouched.
- 45 Timeout-upstream-Prepared-hang (optimizer spin; smallest confirmed
  fixture policy-id-accepts, 5673 B; reproducer R1).
- 5 Timeout-upstream-Theorems-solver on keeps-enlarged goals:
  output-address-lovelace-total + reference-input-address-lovelace-total
  burn the full bound at solver-timeout 3 (r3 exclusive), 30 and 120;
  bitwise-bytestring, count-signatures-in, function-datum-hash burn at
  t=3 (shared slot; exclusive confirmation queued). No counterexample
  demonstrated for any of the five; final word waits on the lane-95
  merge+rerun.
- 12 OTHER-upstream-tactic/solver, all with archived reproducers
  (`T/btriage/r4/upstream/`, not filed): R1 Prepared hang, R2
  `createPredQualifierAppAux` on the opaque ScriptContext->PubKeyHash
  external, R3 unescaped non-ASCII OWNER-ADDRESS bytes in the SMT string
  literal, R4/threshold + append-bytestring silent `unsolved goals`
  non-closure identical at solver-timeout 3 and 30 (tactic
  incompleteness, not solver timeout), 8x `BitVec`/`Fin` "instance
  parameters not supported" on kept byte/BLS-model hypotheses.

Truthfully: Prepared is not proved for the 45 hang rows, and no proof
exists for the 5 Theorems-timeout and 12 OTHER rows — they are classified
upstream limits with reproducers, not Valid claims. 0 compiler
accept/reject defects: no Falsified row shows a program accepting what
it must reject or vice versa.
