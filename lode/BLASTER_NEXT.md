# Blaster completion plan

**Updated** 2026-12-18

## v0.7 defensive verification progress

The vesting safety specification now decodes the finite endpoint inside the
ledger lower-bound wrapper. `CabolBlasterSafety.DecoderChecks` checks this
specification independently of contract witnesses. Shared `assetQty` now
searches every token under a matching policy, including the second token.
The separate repaired vesting contract uses an inclusive lower-time fence
and checks the raw lower timestamp, preserving `Safe` for open bounds too.
Its concrete evaluator evidence is in `BLASTER_FIXED_SAFETY_STATUS.{json,md}`;
universal compiled-UPLC `safety_holds` is still pending. The 120-cell family
replay matrix and the other repaired programs are not completed.

Focused validation: `make test-blaster-safety-decoders` checks 12 Lean
specification theorems (axiom union: `propext` only);
`python3 scripts/check_blaster_fixed_vesting.py` checks seven cases in each
evaluator. `make test-blaster-status` passes with 15 recorded closures and
0 live closures in this worktree; `python3 scripts/test_blaster_generator_identity.py`
passes 24/24. Run with the pinned Lake and pluc tools on PATH; the compiler
was built with `nix develop -c dune build -j 1 src/cabol.exe`.

The existing 24 baseline safety receipts describe the earlier revision;
they were not regenerated after these specification/helper changes. Do not
treat the old 24/24 safety summary as fresh evidence for this revision.
The product-closure registry and generator-identity expectations are unchanged.

Read-only decoder audit findings still requiring work before a complete
safety-predicate validity claim:

- CTF03 owner decoding drops malformed entries and defaults malformed datums
  to an empty owner list. Bank00/10 balance decoding defaults malformed data
  to zero; Bank01 owner decoding defaults missing owners to empty bytes;
  Bank03 balance decoding also defaults to zero. These can mask decode failure.
- Bank04/07 account-token presence checks do not validate a positive quantity.
- `atScript` compares the full address including absence of a staking
  credential. CTF05 counts unrelated funding inputs as filled offers.
  Confirm intended semantics before changing these predicates.
- Bank02 and Bank06 predicates contain fixed identifiers; arbitrary-context
  universal claims require context-derived identifiers or explicit scope.

**Current product state** is **15/24** at signed proof revision `a83ba3f52`:
9 direct proofs and 6 refinements. All 15 products and all 6 UniversalLifts
were rebuilt and resealed after the runner cache-freshness fix `3019dd35d`
invalidated the previous runner identity. The fresh status gate first rejected
those stale receipts; no evidence check was relaxed. New immutable attempts
use fresh imported scripts, vendor-only dependency caches, the official writer
and live classifier. Every product and lift final was separately checked to
use only `propext`, `Classical.choice` and `Quot.sound`. Nine rows remain open.

## Integrated verification replay

Each row below passed Prepared, Obligations, Theorems, Diagnostics and
the product axiom check. The allowlist remains `propext`, `Classical.choice`
and `Quot.sound`. The limits remain 10,000 CEK steps, 10 seconds per
direct solver call and 3,600 seconds per manifest or lift. Wall times
exclude lift generation and receipt verification.

| Fixture | Attempt | Direct wall seconds | Product proof |
| --- | ---: | ---: | --- |
| nft-sale | 19 | 98.3 | Direct |
| vesting | 16 | 256.9 | Direct |
| treasury | 3 | 147.2 | Direct |
| tipjar | 7 | 117.6 | Direct |
| mutual-exclusion | 3 | 29.3 | Direct |
| increase | 5 | 28.9 | Direct |
| cheques | 4 | 288.8 | Direct |
| free-pass | 5 | 479.6 | Direct |
| almost-there | 6 | 1336.6 | Direct |
| bank | 14 | 54.2 | UniversalLift |
| lifecycle | 6 | 70.1 | UniversalLift |
| misconfiguration | 6 | 39.0 | UniversalLift |
| no-mint | 6 | 67.3 | UniversalLift |
| self-collision | 4 | 63.6 | UniversalLift |
| transfer | 8 | 93.7 | UniversalLift (reverse only) |

### Verification checks

* The live registry agrees on 15 products at the proof revision. Earlier
  runs under host load sometimes timed out in Nix resolution before a proof
  started or while recording a successful run. For the final registry
  check, resolve the pinned tools once in the status process before
  classifying the rows. A failed resolution is inconclusive.
* A fresh external clone of signed evidence commit `05ebb984b` passed
  `timeout 900 make test-blaster-status` and
  `timeout 3600 make test-blaster-fast`. It verified 15 recorded products
  with zero live proof workspaces and stayed clean. The fast gate built the
  local compiler and passed all 481 generator tests, 69 status/receipt tests,
  the 70-module structural check and 24/24 byte-for-byte project identities.
  Neither gate constitutes a proof run. The first nested-clone fast attempt
  stopped before compilation because Dune discovered the parent project;
  moving the clone outside the repository resolved it without code changes.
* Nine rows are open. Only the 15 rows in the table above were resealed
  for this revision. Earlier failures in the ledger describe their original
  runs, not new solver verdicts.

### Changes to proof generation

* **Mutual-exclusion.** The phase trace stalled during substitution of a
  dependent output. Destructuring the output directly and exposing the
  bounded input spine let the kernel reach the comparison. The three
  scans reuse one credential decision. Both Boolean branches must close.
  The isolated build of Theorems took 47 seconds with the input split.
  Leaving the spine opaque had exhausted the 1,200-second diagnostic run.
* **Treasury.** Project the unique matching companion before rewriting
  the three dependent counts. This leaves both input orders and both
  credential constructors for the other input. Head reduction exposes
  the pending data-list operation and continuation without changing fuel.
  The isolated generated Theorems build took 144 seconds.
* Against `819780af5`, only Prepared and Theorems for these two rows
  changed. The two updated generator pins cover those proof edits. All
  24 obligation modules and all 72 compiled artifacts match. The output
  split, companion projection and CEK replay use kernel-checked equality.
  Both attempts retain the original solver fallback.

### Separately qualified fixtures

* Treasury has one spending input and one matching companion input.
  Self-collision has two account inputs and a distinct input.
* Misconfiguration, no-mint, self-collision and transfer use 28-byte
  policy keys. Bounded searches include the non-ADA entry where required.
* Transfer requires a negative datum on the first account output. Moving
  it to the second output fails both the reference and prepared evaluations.
  The ordering premise alone leaves all three compiled artifacts identical.
* Each of the five revised domains has a concrete Lean inhabitant and a
  successful reference CEK replay. These checks establish non-vacuity.
  Only the admitted receipts above count toward product closure.

### Model and compiler checks

* **nft-sale.** The prior solver trace left the singleton input opaque.
  A concrete completion preserving the printed fields reproduced the old
  quantity mismatch in both the reference and prepared CEKs. A separate
  33-byte policy key exposed a second mismatch. The output predicate now
  requires positive PV11 Int128 quantities through 2^127 − 1 and at most
  32 bytes for both policy and token keys, including later entries.
  QuantityReplay checks the adjacent boundaries and the rejection witnesses.
* **vesting.** The former bounded membership search allowed 300 sorted
  signers with a match at position one. The reference CEK needed 17,198
  steps, beyond the fixed 10,000. The compiler and Lean now constrain the
  physical cardinality of all 11 TxInfo collections. Fixed OCCURS requires
  exactly its declared length. DEPENDING ON binds the raw count within the
  inclusive range. Map counts are outer entry counts. SignerBounds checks
  rejection at 0, 11 and 300 and success at 1 and 10 for the concrete inputs.
  The proofs admit 10 and exclude 11 and 300 with only standard axioms.
* The authorized change intentionally regenerated all 24 Flat, UPLC and
  single-CBOR artifacts. All 72 differ from the pre-OCCURS generation.
  The generator identity gate passed 24/24. The selected 15 OUnit suites
  passed 995/995, including the 479 generator checks. Both optimization
  levels compiled all 58 migrated sources, including two source-map copies.
  All 86 map variants and 97 sourced UPLC goldens matched. The UPLC runner
  skipped 18 entries without matching sources. The CALL budgets passed.
  The 51 CEK differential cases, symbolic module and 70-module axiom
  allowlist passed.

### Optimizer measurements and proof strategy

`scripts/profile_blaster_phases.py --windows` instruments only a scratch
optimizer. Its 8,192-transition windows count entries, including cache hits.
The sums of distinct terms below are per window, not global cardinalities.
Host contention and interpreter overhead make the wall times unsuitable
for before/after speed ratios.

| Probe | Full windows | Opaque/recursive entries | Sum of distinct entries |
| --- | ---: | ---: | ---: |
| nft-sale, initial | 128 | 77,773 | 15,123 |
| bank, direct | 25 | 13,608 | 4,683 |
| bank, PinSpec | 1,083 | 791,862 | 129,910 |

* **vesting.** The old six goals were two redeemer tails times three
  signer spines. The first three solver calls spent 10.357, 10.264 and
  10.094 s after 134,067, 136,311 and 139,388 optimizer transitions.
  The kernel proof splits the two interval endpoints and every permitted
  signer spine. It uses the original membership proof for missed comparisons
  and requires definitional equality for both continuations after a match.
  Closed endpoints need the integer lemma `finish - 0 = finish`.
* **nft-sale.** The old dispatch shortcut guessed a matcher with 91
  alternatives. Lean's matcher selects all 93 PV11 constructors with and
  without the result argument. The dispatch test passed in the patched
  workspace, including symbolic and underapplied controls. This alone
  did not prevent generic evaluator expansion. There were still 258
  sampled paths containing UTF-8 operations. Exposing the first recursive
  list tail removed them from the next trace. Both residual goals reached
  translation (2.484 and 1.893 s) and exhausted the solver allowance
  (10.063 and 10.064 s). The generated proof now uses induction on
  arbitrary canonical currency and token lists and projects the address
  through the Data round trip. It does not bound nested Value maps.
* **bank.** Propagating a branch's exact list constructor into captured
  environments reduced observed visits from 6,679 at the probe cutoff
  to 3,104 on completion. A third full visit hit a 440-second preparation
  cap. Specializing only its nil arm still left PinSpec at the 510-second
  cap. Instead the shared tactic normalizes each CEK state before unfolding
  the next step. Lean checks the resulting definitional equality and both
  directions of the pin proof. During transport only, the applied program
  is locally irreducible to prevent the binder-name linter from evaluating
  the residual again. The linter stays enabled.

The cold standalone CEK gate hit its 900-second base-build limit.
On warmed dependencies, 51 base checks, the symbolic checks and both
six-cell legacy profiles passed. The repeated-spine regression compares
the reference evaluator at 16 and 64 fuel. The manifest runner tests passed.

### Current open-row diagnostics

* **Twin-bank:** At `afe42a011`, `test/blaster_witness/TwinBankDomain.lean`
  proved that the complete one-policy hypotheses imply `False`, with only `propext`
  and `Quot.sound`. The canonical output Value starts with ADA. The declared
  one-policy scan therefore returns zero for the native account token, while
  source hypothesis 7 requires a total of one. All output spines, including
  arbitrary tails, are covered. This is an empty-domain diagnostic, not a
  product proof. The user has now approved input/output policy bounds 1→2,
  preserving all runtime checks and rejection assertions. The repair is
  applied. Fresh Prepared and Obligations builds passed (Prepared took
  848 seconds within the 900-second cap on a contended host). The replacement
  diagnostic proves the complete repaired hypotheses for a canonical
  ADA-plus-native context, using only the three standard axioms. The
  reference CEK accepts the positive control at 10,000 steps and explicitly
  rejects the negative balance control; the rejection trace retains the
  final state to exclude fuel exhaustion. A further checked witness satisfies
  the complete repaired hypotheses with
  512 sorted native policies after the account token. The bounded reference
  evaluator returns `Error`, while the state-preserving 10,000-step replay
  is still in `Eval` or `Return`. This is a verified fuel blocker, not an
  explicit rejection; the small control accepts. Both inhabitants use only
  the three standard axioms. Keep this row open without restricting nested
  Values. The old UniversalLift also describes a superseded two-input shape
  and ASCII policy key, and the v08 PinSpecModel attempt failed; neither
  qualifies the repaired row.

* **Free-mint:** `test/blaster_witness/FreeMint.lean` proves the complete
  generated hypotheses for two concrete contexts (zero and 512 earlier
  sorted, 28-byte mint policy keys), using only the three allowed standard
  axioms. The reference CEK accepts the small control. At exactly 10,000
  steps the large control returns the bounded evaluator's `Error`, while
  replaying the same steps without discarding the last state leaves `Eval`
  or `Return`. This is fuel exhaustion, not an explicit rejection. Mint
  policy position is unbounded in the current hypotheses. The prepared
  residual is noncomputable and was not claimed as a separately executed
  check. Keep this row open under the current executable and fuel policy.

* **Lending:** At `afe42a011`, `test/blaster_witness/LendingDomain.lean`
  proved that the complete two-output hypotheses imply `False`, using only
  the three allowed standard axioms. The output cap is two and both outputs must use the
  lending script credential. The first borrower must also receive a payment,
  but its credential tag is constrained to PubKey. These addresses cannot
  match. The user has now approved output bound 2→3, preserving the two
  script continuations, distinct borrower payment, and every runtime check.
  The repair is applied. `LendingDomain.lean` proves the complete hypotheses
  for all six output permutations, with the current script spending the
  second input, using only the three standard axioms. The reference CEK
  accepts each at 10,000 steps. Missing-payment and four-output controls
  explicitly reject even with a state-preserving replay. A separate scratch
  control also proves the complete hypotheses and accepts with 100 extra
  canonical policies in the borrower payment; this is not an arbitrary-domain
  fuel proof. The unchanged generated Theorems attempt was stopped after
  about 10m40s while sampled in optimizer/evaluator activity, with no solver
  verdict (exit 143, not the 3,600-second timeout). Qualification remains
  inconclusive; no receipt has been issued for the new bound.

At the previous signed milestone, `test/blaster_witness/run.sh` passed for twin-bank,
lending and free-mint after fresh Prepared/Obligations builds. Each printed
axiom set is a subset of the three allowed standard axioms. The local
compiler build (`timeout 600 nix develop -c dune build -j 1 @install`) and
`timeout 1800 nix develop -c make test-blaster-fast` passed: 481 generator
tests, 24/24 unchanged generated project trees, and 15 recorded/live
products. Temporary files stayed in this worktree. The first fast run exposed
parent-Git discovery in the no-metadata fixture; setting
`GIT_CEILING_DIRECTORIES` to the task's `TMPDIR` isolated it, and the full
rerun passed. No new product receipt was issued.

### Approved bounds generation

The fresh baseline matches all 24 committed generator identities. After the
approved repairs, only twin-bank and lending change. Their Flat, UPLC and
single-CBOR triples change with the bounds; the other 22 triples and complete
generated projects are identical. Twin-bank adds the second policy branch in
its quantity premises. Lending adds the third output to cardinality and payment
premises; the existing generator selects its three-output proof strategy.
Only these two reviewed generator identities are updated.

### Imported-script cache freshness

The repaired twin-bank scratch build exposed Lake replaying a copied
`Prepared.olean` after its CBOR changed: `#import_uplc` does not register that
external artifact in Lake's dependency graph. Discarded that replay as evidence.
Signed commit `3019dd35d` makes both runner paths remove `Prepared.olean` and
`Prepared.ilean` before building, retaining dependency package caches. The
manifest-runner and shared-workspace lock/cache regressions pass. Direct scratch
`lake` commands bypass this safeguard: clear the generated module cache after
replacing artifacts, or use a fresh project with vendor-only caches. New product
qualification must use fresh imports and the unchanged standard-axiom audit.

### Next verification steps

1. Purchase-offer now checks the nested asset width against the declared
   record. Lean proves that the example satisfies the hypotheses exactly
   when the two asset fields have no suffix, both with ADA alone and with
   100 additional sorted policies. The reference CEK halts on the small
   example and rejects a third field. On the wider output it is still
   evaluating at 10,000 steps. The source predicate inspects one policy
   and one token, but the compiled fold continues through the entire Value.
   Run `test/blaster_witness/run.sh` after Prepared and Obligations to
   reproduce both checks. All compiled scripts are unchanged.
   Keep this row open with the user-selected wider output domain. Do not
   restrict canonical outputs to ADA-only singleton values.
2. Qualify the approved lending repair. Keep twin-bank and free-mint open
   for the verified fuel blockers above.
   Core's fresh Prepared and Obligations builds pass. The scratch output-only
   proof in `.blaster-lake-cache/repair/v07/Core.lean` reaches the payment
   comparisons but remains incomplete and has no product receipt. Preserve
   both two- and three-output shapes, every permitted payment position, and
   arbitrary canonical nested Values when continuing this proof.
3. Recheck tipjar-v2, multisig-v2, multisig-v3 and king.
   Assigned metavariables now instantiate before translation. A translated
   goal alone is insufficient evidence of closure.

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
- [ ] Preserve the original 0/24 registry before changing receipt logic.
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

- [x] Add a self-documenting `test-blaster-fast` Make target.
- [x] Include the OCaml generator suite, status drift, vacuity, status self-test,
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
- [x] Label structural checks as structural; do not describe them as live Lean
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

> Historical lane observation. See the current registry for product closure.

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

> Historical lane observation. See the current registry for product closure.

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
