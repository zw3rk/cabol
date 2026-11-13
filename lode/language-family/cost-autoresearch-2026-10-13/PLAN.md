# Cost auto-research: plan

Status: PLAN with rulings (2026-10-13 and 2026-10-14). The harness and the
guard are built; no experiment has run. The user asked for this plan on
2026-10-13; six planning agents and the controller (Claude Opus 5.5) wrote
it. The user ruled on four of the open decisions on 2026-10-13 and on four
more on 2026-10-14 (sections "Rulings of ...").

Backlog entry: `DEBT-EP-PASCARD-COST` in `lode/DEBT.md`.

## Goal

An autonomous loop reduces execution CPU, execution memory and on-chain
script size of compiled contracts in all five languages (CABOL, AdaBasic,
PasCard, Karda, CardaLog). In each experiment an agent proposes one compiler
change; a script builds, measures, runs a correctness guard, and keeps or
discards the change. No experiment may remove a check.

The loop follows the performance rule of the shared agent rules: instrument,
measure, hypothesise, fix, measure again, validate. A code read gives a
hypothesis, not a result.

## What is measured so far

Measured 2026-10-13 by a planning agent; the CPU column was repeated by the
controller. Compilers: built from the staging branch at `32bd51f6c`.
Evaluator: `pluc` 0.1.0, `pluc --costs-stdout FILE --arg CONTEXT`. Program:
the locked vesting fixture `test/family/locked_fc01/family_vesting_claim.*`
(CABOL: a copy with the purpose paragraph, `TAG SPENDING` and one item per
script-info field). Context: spending, signed by the beneficiary, lower
validity bound after the deadline, one signatory.

| Language | UPLC text bytes | CPU | Memory | Malformed shapes rejected (of 13) |
|---|---|---|---|---|
| CABOL, `-O1` (default) | 50,147 | 25,030,723 | 89,504 | 11 |
| CABOL, `-O3` | 27,746 | 19,750,723 | 56,504 | 11 |
| AdaBasic | 74,127 | 30,938,223 | 117,689 | 10 |
| Karda | 63,183 | 31,118,398 | 114,552 | 10 |
| CardaLog | 95,994 | 40,776,743 | 151,170 | 10 |
| PasCard | 177,547 | 55,800,042 | 222,339 | 13 |

- **The sizes are UPLC text bytes.** The on-chain size is the flat encoding;
  it is not measured yet.
- **The strictness is not equal.** The 13 shapes are malformed variants of
  the datum, the `Maybe` wrapper and the spent reference. CABOL accepts an
  extra field in the datum and in the reference. AdaBasic, Karda and
  CardaLog accept the three malformed reference shapes; their fixture text
  does not constrain the reference. Only PasCard rejects all 13.
- **CABOL by level:** `-O0` 25.78 M CPU, `-O1` 25.03 M, `-O2` 21.24 M,
  `-O3` 19.75 M (memory 92.5 k, 89.5 k, 65.8 k, 56.5 k). The verdicts are the
  same at every level on the probe's rows.
- **Only CABOL has an optimization flag** (`-O LEVEL`, `--no-optimize`). The
  other four command lines have none. The optimizer and its levels O0 to O3
  are shared backend code (`src/cps/optimize.ml`, `src/uplc/optimize.ml`);
  each route sets a fixed level in code. The default is O1
  (`src/common/optimization_level.ml`). The backend raises a residual
  artifact without a source map to O3 (`[BE-OPT-FORCE]`,
  `src/backend/compile.ml`); the four new locked routes emit a source map and
  so run at O1.
- **Fixed work dominates.** With one signatory, 89% (CABOL `-O3`) to 95%
  (PasCard) of the CPU is outside the signer loop. An always-accept program
  (FC00) still costs 7.7 M (Karda) to 9.7 M CPU, because it checks the shape
  of the script context.
- **Signer loop:** each extra signatory before the beneficiary costs
  1.4 M (CardaLog) to 3.2 M (AdaBasic) CPU. AdaBasic rejects when the
  beneficiary is the ninth or later signatory: that is its approved list
  bound of 8.
- **The deleted PasCard route** gave 22.9 M CPU and 63 k memory at O3, and
  accepted 7 of the 13 malformed shapes.

To repeat one row: compile the fixture, then run `pluc --costs-stdout` with
the context as `(con data (…))`. `pluc` wants upper-case Data constructors;
the compilers print applied Data constants in lower case, and
`src/backend/pluc_process.ml` rewrites them.

## The setup

### 1. Harness

- One manifest of cases: program, language, context.
- Core tier: the five locked fixtures and the family contracts FC00 to FC07
  (up to 45 programs). Wide tier: corpus programs that have an accepting
  context; these must be found by trial, because the corpus ledger records
  the parse state only.
- One row per case: CPU, memory, flat bytes, witness bytes, text bytes,
  verdict, evaluator revision.
- The harness runs on compiled scripts and `pluc` only. It needs no OCaml
  build and takes about a minute. The cost model is deterministic, so the
  noise threshold is zero.
- Existing parts: `src/backend/pluc_process.ml` (cost line, flat size,
  double-CBOR size), `scripts/bench.sh`, `scripts/bench_opt_levels.sh`,
  `bench/baseline.txt`.
- Gaps: CABOL has no `cost` command; each language's `cost` command uses a
  different context; four languages have no optimization flag; contexts for
  FC02, FC04 and FC07 are missing; the 13 malformed shapes exist only in a
  review probe.
- Attribution inside one script needs new instrumentation. `pluc` prints no
  cost for a rejected run and no per-step trace. The in-tree evaluator
  (`src/backend/eval_reference.ml`) is uncosted; a per-builtin and per-term
  counter there gives relative attribution.

### 2. Guard

- A verdict matrix per program: six script purposes; accepting and rejecting
  contexts; malformed context, transaction, datum and reference shapes; and
  an automatic mutation of every field of an accepting context.
- The baseline compiler and the changed compiler must give the same matrix.
  A flip in either direction fails the experiment.
- Negative control: on identical source bytes and identical guard inputs,
  compare the baseline compiler with a deliberately faulty compiler that
  drops checks; the guard must report the resulting verdict flips and exit
  nonzero. The deleted PasCard route (compiler at `287036620`) and its
  historical declared-record source (`locked_declared_record` in
  `test/pascard/test_qr_locked_route.ml` at that commit) remain historical
  strictness evidence; a cross-source pair must be refused, and the old
  binary on the current locked source is not a negative control, because it
  emits identical UPLC. (Wording from the harness review of 2026-10-13.)
- One shared context library replaces about 20 private copies in the tests;
  `test/pascard/ep_test_context.ml` is the richest one today.
- The behaviour suites still run for each accepted batch.
- Limit: the guard cannot catch a dropped check for a shape that nobody
  listed and that no mutation produces.

### 3. Loop

1. A ranked list holds hypotheses. Each has a key, a profile row and a
   predicted gain. The script takes the first one whose key is not in the log.
2. One experiment runs in a warm worktree slot on its own branch.
3. A worker writes the change. It may not edit tests, the benchmark, the
   harness or the guard.
4. The script, not the worker, builds only the changed compiler binaries
   (`dune build -j 1`, bounded), then measures and runs the guard.
5. Keep: no program gets worse on any metric, and at least one language
   improves by 0.5%. A trade-off between metrics is held for the user.
   Otherwise discard.
6. One log row per experiment. A reviewer reads every kept change for
   dropped checks. A discarded change stays in the log, so nobody repeats it.
7. Budget: about one hour per experiment. A run stops after 8 hours,
   40 experiments, or eight experiments in a row without a keep.

Defences: programs that no work order names are measured too; the keep rule
applies per language; the script checks the hash of each measured binary; the
optimization level is fixed per row.

### 4. Pins

A change in generated code breaks pins that say nothing about correctness.

| Pin | Count | In an experiment |
|---|---|---|
| Golden UPLC files (`scripts/check_golden_uplc.sh`) | 115; 88 fail today | ignored |
| Source-map goldens | 86 | ignored |
| Example artifact pairs under `examples/` | 83 | ignored |
| Corpus ledger artifact digests (`coverage.jsonl`) | 770 rows | ignored |
| Exact sizes in envelope tests | about 20 numbers | ignored |
| Behaviour suites, ceilings, the accepted failure record | — | must hold |
| Locked fixture sources and their digests | 5 | never touched |
| Blaster proof artifacts | hundreds | out of the loop |

An accepted batch is re-baselined in one step (about 400 files) on the
campaign branch. The ledger step needs a new script.

## First candidates

Only row 1 has a measurement behind it (CABOL). The other rows come from a
code read and are hypotheses.

| # | Change | Where | Basis |
|---|---|---|---|
| 1 | Run the O2 and O3 passes on the mapped routes | backend | CABOL: 21% less CPU, 37% less memory |
| 2 | Reuse an already decoded field or list tail on the same path | new CPS pass | TxInfo is decoded 2 to 4 times in several languages |
| 3 | Hoist a forced builtin that is used two or three times | `src/uplc/optimize.ml` | one or two machine steps per use |
| 4 | Branch directly on the data-kind test | PasCard | about 17 tag tests on the vesting path |
| 5 | Emit no projection that nothing reads, where the check stays | CardaLog, PasCard | 15 of 16 field heads are unused per view |
| 6 | Fold a repeated test of one variable | CPS | AdaBasic tests the TxInfo tag twice |
| 7 | Decode the context once for all entry clauses | CardaLog | each clause decodes again |
| 8 | Self-application in place of the Z combinator | code generation | loops over long lists |
| 9 | `case` / `constr`, `dropList` | backend | needs proof that the evaluator and the protocol accept them |

The first three tests: a level sweep on the five fixtures (row 1; it needs an
optimization flag or an override on the four other compilers); row 2 on
Karda; row 3.

Out of bounds unless the user rules otherwise, because they change what a
script checks or how it fails:

- a builtin fault in place of an explicit test;
- no check of what the ledger already guarantees (context arity, TxInfo tag,
  16 fields);
- no check of data that the program does not read;
- an early exit of a signatory walk, or a change of AdaBasic's limit of 8.

## Order of work

1. Land the explicit-purpose staging branch. It is the base.
2. Build the harness, the guard and the shared context library; add an
   optimization flag (or an override) to the four compilers that have none.
   No change to generated code.
3. Take the baseline. Run the level sweep on all five languages. Run the
   negative control.
4. Settle the pins (see "Open decisions"), then start the loop.

## Rulings of 2026-10-13

The user ruled in session (asked by the controller with four questions):

1. **Strictness: equalize first.** Before the baseline, all five languages
   reject all 13 malformed shapes (malformed variants of the datum, the
   `Maybe` wrapper and the spent reference). Today PasCard rejects 13, CABOL
   11, AdaBasic, Karda and CardaLog 10. The four languages get more
   expensive first; then all are compared on equal checks. This changes what
   four compilers check; it is its own work package with review, before the
   loop.
2. **Keep rule: one fee score.** The loop judges a change by one number that
   combines on-chain size, CPU and memory with the protocol's fee prices
   (script size in bytes at the per-byte fee, execution units at the
   execution prices). A change may trade one metric for another when the
   score goes down. The harness still records the three raw metrics per
   program, and the log shows them next to the score.
3. **Byte pins: ignore on the branch, re-baseline per batch.** An experiment
   ignores byte pins on its own branch. Each accepted batch is re-baselined
   in one step with the user's word. The 88 failing golden UPLC files are
   re-baselined once at the start. Behaviour suites and the guard always
   hold.
4. **Scope: all five languages; Blaster is postponed.** The loop may change
   the shared backend, the UPLC optimizer, and the lowering of all five
   languages, the CABOL transform included. The Blaster proofs are out of the
   loop and are not kept in step for now; a later task brings them to the
   changed transform.

Consequences for the sections above:
- "Guard": the baseline matrix is taken after the equalization, so every
  language rejects the 13 shapes in it. The rule "a flip in either direction
  fails the experiment" then holds from that baseline.
- "Loop", step 5: the keep rule is the fee score, not "nothing gets worse".
  The score needs the protocol parameters as a pinned input (prices per
  memory unit, per CPU step and per byte; one fixed parameter set, recorded
  with each row).
- "First candidates" and "Out of bounds": unchanged. No experiment may
  remove a check; the equalization only adds checks.
- "Order of work": step 2 gains "equalize strictness in CABOL, AdaBasic,
  Karda and CardaLog" before the baseline of step 3.

## Rulings of 2026-10-14

The user ruled in session (asked by the controller in two batches of four
questions: rulings 5 to 8 after the first equalization round was measured,
rulings 9 to 12 after the first identical-matrix review, rulings 13 and 14
after the evaluator defect was found, rulings 15 to 17 later the same day):

5. **Strictness: identical matrices.** "Equal" means more than the 13 named
   shapes: on the guard's contexts of the locked vesting fixture (118 rows:
   the accepting context, the 13 malformed shapes, the generated mutations)
   all five languages give the same verdict and the same kind of rejection.
   The reference is PasCard's matrix: 48 rows accept, 70 reject, every
   rejection by an explicit check (the script's own error term), none by a
   builtin fault. No language rejects a row that PasCard accepts. After the
   first round (the 13 shapes) the rows that still differ from PasCard are:
   CABOL 34 (11 accepted, 23 builtin faults), AdaBasic 28 (1 and 27), Karda
   28 (4 and 24), CardaLog 27 (1 and 26); 38 distinct rows in all: the
   validity range (`root.0.7*`), the signatory list (`root.0.8*`), the kinds
   of the context, the transaction, the script info, the `Maybe` wrapper,
   the datum and its fields, and in CABOL the kinds of the reference's
   fields. Each language closes its rows by general laws of its boundary
   (the decode of context Data is total: a Data kind check before every
   unwrap, tag and exact field count for every record, an explicit reject
   for a malformed value), never by a special case for the fixture. The
   controller's scope for this round: the route that the locked fixture
   uses, for every program on it; older surfaces and the family contracts
   are measured and reported, not required to match in this round.
6. **Default level: O3 for all five compilers.** Measured fee of the vesting
   fixture at O1 / O2 / O3 in lovelace, before the equalization: CABOL
   40,805 / 30,144 / 28,180; AdaBasic 56,277 / 41,111 / 37,075; Karda 51,181
   / 34,227 / 31,157; CardaLog 68,071 / 59,784 / 55,664; PasCard 106,304 /
   87,880 / 83,048. No verdict changed at any level in 8,499 guard rows. Not
   measured: the precision of source maps at the higher levels. The change
   lands after the optimization flag (`-O LEVEL` on the four compilers);
   every byte pin and golden file moves once with it.
7. **Locked-surface migration ledger gate: retired.** The ledger and its
   authority files stay as historical records; the checker leaves the make
   targets (see `lode/DEBT.md`, DEBT-RC-MIGRATION-LEDGER-GATE).
8. **Worktrees: remove the merged, clean ones.** A worktree goes when its
   branch is fully merged into the integration branch and it has no
   uncommitted tracked change. Branches stay.

9. **Beyond the fixture: each language keeps its own law.** Asked after the
   first identical-matrix review (AdaBasic) listed differences on other
   programs: PasCard checks a datum field only when the policy reads it and
   AdaBasic checks every declared field; PasCard accepts unknown closure
   tags; AdaBasic checks the spent reference at every spending boundary and
   PasCard only when a datum is opened; PasCard checks a minting policy id
   and AdaBasic does not. Ruling: ruling 5 is met when the five fixture
   matrices are one. Beyond the fixture each language keeps its own law,
   stated in its register, with every known difference to PasCard recorded.
   A common boundary law can be its own package later, written as one
   document first.
10. **AdaBasic: no limit of eight signatories.** AdaBasic's general lowering
   rejected a signatory list longer than eight (the approved "MAX 8" of
   decision LD-A3); PasCard's locked route has no limit, so the two vesting
   fixtures differed on well-formed transactions with nine or more signers.
   Ruling: remove the limit; AdaBasic walks a list of any length. Found
   while applying it and NOT covered by the ruling: the same limit exists in
   AdaBasic's older routes, in PasCard's older route
   (`src/pascard/script_record.ml`) and in CardaLog's older surface
   (`src/cardalog/residual_sc_narrowing.ml`). The controller limited the
   change to AdaBasic's general lowering (the fixture's route), so that the
   family contracts of the three languages do not get a new difference; the
   older routes wait for a ruling.
11. **GLM lane tests: retired with the tooling** (`lode/DEBT.md`,
   DEBT-RC-GLM-LANE-TESTS).
12. **Register numbers: renumber the five colliding ones by script**
   (`lode/DEBT.md`, DEBT-RC-REGISTER-COLLISIONS).
13. **Evaluator: fix pluc first; round 2 does not land before.** The
   evaluator `pluc` 0.2.0 as pinned in `flake.lock` (zw3rk/pluc-private at
   `aff38dcc`, 2025-10-30) decides the kind of a Data value in `chooseData`
   from its first CBOR bytes with a wrong rule: constructor tag 2 selects
   the list branch and tags 7 to 126 the integer branch; `unConstrData`
   faults on tags 7 to 126. Found by the reviewer of the CardaLog round and
   confirmed by the controller with a three-line program. The kind checks
   of round 2 are right by the Plutus specification, but under this
   evaluator a well-formed REWARDING context (script info tag 2) is
   rejected: `test/contracts/blaster_stake_credential_current_stake_accepts_theorem_test.cabol`
   accepts with the base compiler and rejects with the round-2 compiler;
   PasCard's rewarding cast rejects on the base already. Ruling: round 1
   (it kind-tests only tag-0 records) and the optimization flag land now;
   round 2 goes on through review and lands only when pluc is fixed, the pin
   is moved and every matrix is rerun with a rewarding accept test per
   language. Found while applying it: pluc-private already has the fix
   (`54557eb8`, 2026-08-19); the work is a pin move over about 1,000
   commits and its fallout on cost numbers and pins.
14. **Signer limit: remove it everywhere.** Extends ruling 10 to the older
   routes of AdaBasic, PasCard, Karda and CardaLog (the family contracts
   FC03, FC05 and FC06 use them). One lane per language after the strictness
   batch; the code and the pins of the family contracts change.
15. **Evaluator pin: the tested revision.** flake.lock moves to pluc-private
   `d35af1cc` (2026-08-22), the revision the controller built and probed.
   It was only in the user's local clone; by the user's word the controller
   pushed that clone's master to pluc-private on 2026-10-14
   (`3c2c72a3..145732f0`; one extra commit of the user's from that morning,
   documents only, went out with it).
16. **Closure flags are strict in all five languages.** A closure is
   `Constr 0 []` (open) or `Constr 1 []` (closed); any other tag is rejected
   by an explicit check. PasCard and Karda change (they read every tag other
   than closed as open); AdaBasic, CABOL and CardaLog already work this way.
   Under the fixed evaluator the five fixture matrices are then one matrix
   again: 48 accept / 70 reject. Real transactions are not affected: the
   ledger only sends tags 0 and 1.
17. **An opt-in flag that trusts the ledger-built context, and flags for other
   guards.** Separate from `-O` (the levels keep every verdict on every
   input). With the flag a compiler does not re-validate values whose shape
   the ledger guarantees (the script context, the transaction and its
   fields, the validity range, the signatory list, the script info, the
   spent reference); the datum, the redeemer, the parameters and every other
   piece of user-chosen Data stay fully checked. Default off: the default and
   the identical-matrix ruling are unchanged. The user's note asks for
   flag(s) for other guards as well (the controller's reading: each class of
   run-time check the compilers emit gets its own opt-out flag; the classes
   and names are proposed, with examples, before the work starts). The guard
   gets a second profile in which only the rows a transaction can reach
   (datum, redeemer) must be identical across the five. Lands after the
   strictness batch; measured before and after.
18. **Three check classes get an opt-out.** From a survey of the five
   compilers (no compiler has a check switch today): `ledger-context` (shape
   checks of what the ledger builds: TxInfo, ScriptInfo fields, validity
   range and closure, signatories, spent reference), `fault-guards` (an
   explicit check in front of a builtin that fails anyway; the reject stays
   and only its kind changes from the error term to an evaluator fault) and
   `purpose` (the check that the script runs under its declared purpose; the
   user asked for it against the controller's advice, which was that the
   ledger builds a correct ScriptInfo for whatever purpose the script really
   runs under, so a wrong-purpose context can reach the script). The datum,
   the redeemer, the parameters and the program's own checks (REQUIRE,
   VALIDATE, clauses) always stay. CardaLog's clause-selection tests stay
   (a failed test there picks the next clause).

   Scope (user decision 2026-11-11): ruling 18 applies to scripts that
   declare or read a purpose. A script that declares no purpose (R1 in
   all five languages) compiles to `(lam ctx (con unit ()))` and accepts
   any argument, unchecked, under every flag; the `ledger-context`
   checks are not emitted for it because there is no ledger shape for
   the script to read. R2 (purpose-agnostic but context-reading, user
   decision 2026-11-12) keeps the envelope checks and additionally
   requires the ScriptInfo to be a constructor; its tag, arity and
   payload stay raw by design.
19. **Spelling: `--unchecked=CLASS[,CLASS...]`**, the same in all five
   compilers, independent of `-O`; an unknown class is an error that lists
   the known ones.
20. **Also an in-source form**, in each language's idiom (proposed
   spellings: CardaLog `:- unchecked(ledger_context).`, CABOL a
   CONFIGURATION SECTION clause, PasCard `{$UNCHECKED ...}`, new syntax in
   AdaBasic and Karda). Exact spellings and the precedence between the
   source and the command line are ruled with examples when the lane starts.
   Ruled the same day: each spelling follows its language's idiom; CABOL
   uses a CONFIGURATION SECTION clause (for example `CHECKING
   LEDGER-CONTEXT IS OFF.`); the others as proposed (PasCard a Free Pascal
   long switch `{$LEDGERCHECKS OFF}`, AdaBasic `PRAGMA SUPPRESS
   LEDGER_CONTEXT_CHECK`, a Karda header line ``unchecked:`ledgerContext;``,
   CardaLog `:- unchecked(ledger_context).`); each register states the final
   grammar. Precedence: a class is off when the source or `--unchecked`
   says so; `--checked=CLASS|all` turns classes back on and beats the
   source (an audit build is always possible). Visibility: one compiler
   warning per class that is off, with the location of the directive, and
   the list in the uplc.map and blueprint; the UPLC carries no marker.
21. **Remove all four list limits on the older routes**: signers (8, ruling
   14), outputs (8), inputs (64) and minting policies (64), the shared
   profile in `src/backend/enrolled_sc_fragment.ml`. A transaction with a
   ninth output or a 65th input is no longer rejected for its length. Same
   lanes as ruling 14. Measured before the work (merged compilers, fixed
   evaluator): the FC03 ports of PasCard, AdaBasic, Karda and CardaLog
   reject a valid transaction with nine signers (two authorized among
   them); CABOL's FC03 has no such limit (its `OCCURS 5` is the datum's set
   of keys; 12 signers accept).
22. **PasCard `bounded N` becomes an optional author cap.** Without
   `bounded`, the signer list is read in full; `bounded N` (any N of 1 or
   more) stays as a cap the author chooses, and more than N signers
   rejects. The FC03 port drops its forced `bounded 8`. Karda already takes
   an author-chosen maximum the same way.
23. **AdaBasic `UP TO n` on transaction-list loops becomes optional too**
   (the same rule as ruling 22). Omitted, `FOR EACH Output IN TRANSACTION
   OUTPUTS` reads the whole list; written, `UP TO n` is the author's cap.
   The four example sources that still wrote the forced 8 drop it: AdaBasic
   FC05 claim and the recovery vault (`UP TO 8`), PasCard
   `canonical_threshold_v2` and `shared_signer_count` (`bounded 8`).
24. **CardaLog entry clauses run in source order, made safe.** Found while
   making CardaLog's validity closure fatal (lane 10k): entry clauses used
   to run last clause first. They now run in source order (ordinary Prolog,
   as CLG-08 words it); helper clauses keep their order. So that no valid
   input turns from accept into reject because of the order, constructor
   reads inside library predicates (for example `tx_redeemer_constr/1` on
   an integer redeemer) fail instead of faulting. Cost moves between
   clauses (review measurement: each clause miss about 19.6M CPU and 77k
   memory; CU-214 RewardVote 42.1M to 22.5M CPU, CU-031 Withdraw 39.1M to
   58.7M).

## Rulings of 2026-10-17

Asked after the default-O3 lane measured what ruling 6 left open:

25. **Source maps at O3: land O3; map tests request -O1.** At O3 a source
    map keeps about half its binding names (locked fixtures: CABOL 235 to
    120, AdaBasic 235 to 108, Karda 221 to 104, PasCard 243 to 108,
    CardaLog 227 to 119) and about two thirds of its mapping data, because
    CSE, eta and float passes merge or drop the bindings the names point
    at. The maps stay valid V3 and consistent with the UPLC. The tests that
    pin map contents or generated-code shape check the lowering, so they
    request -O1 and keep their expectations; one test pins the O3 map
    coverage of each locked fixture. For full source maps, compile with
    -O1. The O3 statistics note on stderr is silenced (successful compiles
    stay silent).
26. **Compile time at O3: land now; a performance lane follows.** On the
    corpus the compiler is about 8 times slower at O3 (81 s at -O1, 638 s
    at O3 for all examples without CU-229; CU-132 32 s to 490 s). The
    latency is recorded in lode/DEBT.md and handled by a measure-first lane
    after the default lands.

The same lane found and fixed one O3 soundness defect: the CPS `shrink`
pass let an inlined body capture a variable at its use site, so the
CardaLog FC03 fixture pair accepted at O3 and rejected at O1 and O2.

Consequences:
- "Guard": the baseline matrix of the loop is taken after ruling 5 is met.
  From then on the five fixture matrices are one matrix, and an experiment
  that changes any row of any language fails.
- "Order of work": equalization round 1 (the 13 shapes) and the
  optimization flag land first; then, in parallel, the default level (ruling
  6) and equalization round 2 (ruling 5); then the baseline and the loop.

Asked after the first loop run kept and reviewed its first experiments:

27. **Merge reviewed keeps as they pass; batch 1 now.** The first two kept
    experiments landed after their dropped-check reviews accepted them:
    AdaBasic decode reuse (AdaBasic fee total -6.35% against the run-1
    baseline; fc06 htlc claim 35.8M to 27.6M CPU) and the CABOL contains
    walk (CABOL -1.22%; fc03 multisig 85.8M to 67.5M CPU). Run 1 keeps its
    own baseline; later keeps follow as batch 2, rebased onto batch 1, and
    the run-2 baseline is built after batch 2.
28. **The check rule stays strict.** A test the baseline makes stays on the
    same or an equal value even when an earlier test already decides it.
    Example: after `tag == Just` passes, the later `tag == Nothing` test can
    never fire, yet it stays (AdaBasic gave back 0.8 points: -7.16% became
    -6.35%). Reviewers check presence; they never have to prove that one
    test implies another.

29. **A single-program win also keeps.** The loop keeps a change when no
    program's fee rises and either one language total falls by at least
    0.5 % or one program (a case in one context) falls by at least 2 %.
    Example: adabasic-vesting-redescent took locked-fc01-adabasic from
    44.7M to 42.4M CPU (-5.3%) but moved the AdaBasic total by only
    -0.29 %, so run 1 discarded it; under this rule it is kept and goes
    through the same dropped-check review.

What the reviews found in run 1 (reviewer gpt-6.1-sol through the codex
CLI): the loop's guard (no verdict flip on the stored matrices) does not
catch a removed predicate, a changed rejection kind, or a decode moved onto
a path that never read the data. All four kept experiments needed a review
round: AdaBasic and PasCard dropped the Nothing tests; PasCard moved the
context decode ahead of the datum checks; the CABOL experiment's
decode-once caches changed the outcome of all six reviewer source
programs (five verdict flips, two of them wrong accepts, and one explicit
check turned into an evaluator fault), so only its sound contains-walk part
was kept.

## Run 1 results

Run 1 (baseline `b8c0dec22`, author muse, nine experiments) ended with
seven changes kept and landed after review. Three were kept by the loop.
Three more were lost to the PasCard stale-object build failure and kept on
re-judge (two of them under ruling 29). `cardalog-decode-reuse` and
`karda-decode-reuse` were judged again after their fixes, against the
batch-1 baseline (`42376adaa`); the others are against the run-1 baseline.

| Experiment | Kept by | Effect (CPU) | Review rounds | Landed |
| --- | --- | --- | --- | --- |
| adabasic-decode-reuse | loop | AdaBasic fee total -6.35 %; fc06 htlc claim 35.8M to 27.6M | 2 | batch 1, `42376adaa` |
| fc03-cabol-walk-reuse (part A only) | loop | CABOL fee total -1.22 %; fc03 multisig 85.8M to 67.5M | 2 | batch 1 |
| pascard-decode-reuse | loop | PasCard fee total -3.62 %; fc06 claim 25.4M to 16.3M, refund 35.6M to 31.7M | 3 | batch 2a, `2d497f59f` |
| adabasic-vesting-redescent | re-judge, ruling 29 | locked-fc01-adabasic vesting_claim 44.7M to 42.4M (fee -3.0 %) | 1 | batch 2a |
| cardalog-decode-reuse | re-judge | CardaLog fee total -3.93 %; fc06 claim 25.4M to 21.5M, fc01 vesting 33.6M to 29.7M | 2 | batch 2b, `5a69e92b7` |
| karda-decode-reuse | re-judge | Karda fee total -3.83 %; fc05 claim 54.1M to 48.0M, fc06 claim 25.3M to 20.9M | 2 | batch 2b |
| pascard-vesting-redescent | re-judge, ruling 29 | locked-fc01-pascard vesting_claim 46.24M to 43.85M | 2 | batch 2c |

Not kept: `cabol-vesting-reread` (CABOL -0.10 %, below both rules) and
`kind-test-unwrap-pairs` (the worker made no change).

Every kept experiment except the AdaBasic vesting change needed a fix
round. Each fix kept the baseline's tests and order and gave back part
of the saving. Example: CardaLog fell 4.61 % before its fix and 3.93 %
after it, because each program keeps one explicit Nothing test. The Karda fix
also removed the duplicate envelope that had made fc05 cancel cost 7.7 %
more CPU; after the fix no Karda row rises. The decode fixes share one
backend helper, `with_spending_datum_checked_in_context` (purpose gate,
then one checked Maybe/datum envelope, then the context decode).

The stale-object failure (`DEBT-RC-DUNE-PRIVATE-CMI`) is fixed in batch 2c.
`loop.py` keeps its one retry for that error form.
Run 2 starts from a new baseline after batch 2c and from a new
measurement of repeated walks and decodes at that baseline.

## Run 2 results

Run 2 (baseline `a50423328`, after run 1 landed; author muse, nine
experiments) started from a new measurement: `scripts/cost/reuse.py` over
all 84 accepting rows (84/84 exact against pluc) found that the remaining
repeats were ScriptContext/TxInfo re-decodes and pair re-projections for
each signer, validity, datum and redeemer read (5.5-6.7 % of accepting CPU
per language, CABOL 1.4 %). Five experiments were kept and landed:

| Experiment | Effect (fee, CPU) | Review rounds | Landed |
| --- | --- | --- | --- |
| pascard-family-context-once | PasCard -13.30 %; fc05 vault claim 56.4M to 33.2M, fc06 refund 31.7M to 21.6M | 1 | batch 3, `7c4fe6b78` |
| cardalog-fc05-context-once | CardaLog -8.56 %; vault claim 54.1M to 33.0M | 1 | batch 3 |
| cardalog-fc06-context-once | CardaLog -4.18 %; htlc claim 21.5M to 16.3M, refund 31.7M to 21.6M | 1 | batch 4, `6b4acb99d` |
| cardalog-fc01-context-once | CardaLog -6.83 %; fc01 29.7M to 19.4M, fc07 17.7M to 12.8M | 2 | batch 5, `18b407348` |
| cabol-context-once | CABOL -0.88 %; every CABOL program slightly cheaper | 3 | batch 6, `1640f56bd` |

Not kept: adabasic-context-once (fc07 gift fee rose 4.8 %), karda-fc01
(12 guard flips: it added an arity check the baseline lacks). Two more
(karda-constr-case, pascard-fc01) were discarded only because a test run
left objects under `test/` in the slot, and their changes were lost; they
run again in run 2b.

What the reviews and gates found:
- The savings exceeded the orders' decode-side bounds (PasCard about four
  times): each extra context decode also re-walked a fresh copy of the
  field list, which `reuse.py` counts as first visits. The removed walks
  re-read equal values, so the reviews accepted them; the measurement gap
  is in the backlog.
- cardalog-fc01 first ran the datum envelope before the context decode
  (110 rejection-kind changes) and was fixed with a context-first checked
  helper. The batch gate then found `test_b05_origins` failing: with one
  shared decode the `tx(Ctx, Tx)` goal owns no emitted Ctx use. User
  decision 2026-10-19: update the test rather than add code only for the
  map.
- cabol-context-once reused a stale TxInfo after a rebinding MOVE, then
  missed implicit writes (SEARCH indices, MOVE CORRESPONDING targets,
  REDEFINES bases, preamble shadowing), then captured names. User decision
  2026-10-19: a binder-identity check on the generated CPS; the last items
  were checked by the controller with the reviewer's probes.
- Reviews do not check source maps; the gates do. Batch gates also caught
  two timing flakes (`BudgetDeadlineTest`, `driver-d3`) that pass alone.

Harness changes in this run: `loop.py` saves every worker change as a
git-free archive before any decision (`loop.py restore` applies one), and
the PC-03 install test no longer writes objects into the tree.

## Run 2b results

Run 2b (baseline `6b4acb99d`; author muse) reran the run-2 candidates lost
to test leftovers and the two not kept, with narrowed orders. Two runs
lost experiments to ignored receipts under `test/family`; the controller
restored each saved worker archive and re-judged it with `loop.py judge`.

| Experiment | Effect (fee, CPU) | Review rounds | Landed |
| --- | --- | --- | --- |
| pascard-fc01-context-once | PasCard -4.79 %; fc01 claim/port cheaper | 1 | batch 7, `f67d7a539` |
| adabasic-context-once-no-fc07 | AdaBasic -15.29 % before the fix; fc01 29.8M to 25.0M, fc05 vault claim 53.8M to 38.8M, cancel 26.4M to 21.7M, fc06 refund 37.9M to 27.8M; fc06 claim and fc07 unchanged | 2 | batch 7 |
| karda-fc01-context-once-no-new-check | Karda -3.71 %; fc01 claim/port 24.5M to 17.7M | 1 | batch 8 |

Not kept: karda-constr-case.

What the reviews and gates found:
- adabasic first validated the context before the datum unwraps the
  baseline performs (48 rejection-kind changes) and moved the FC06 claim
  signer test before the hashlock (4). The fix keeps the baseline order;
  FC06 claim goes back to its baseline cost.
- The batch-7 gate found a duplicate generated site name on Karda's
  empty-legs datum route (the installed-API client test crashed) and a
  moved FC01 fingerprint; the site was renamed and the pin updated.
- Source maps: the PERFORM change moved two example maps to the PERFORM
  lines; the AdaBasic keep added a test stanza the registration guard had
  to list.

Harness changes in this run: slot preparation removes ignored files under
the protected roots, so a worker's test leftovers no longer get the next
experiment refused.

## Run 3 results

Run 3 (baseline r4 `587fdcaeb`; author muse; five experiments in about
three hours) started from a new measurement: `reuse.py` with the
equal-value re-walks (walks over a fresh copy of a re-decoded list now
count) and `attribute.py`, 84/84 rows exact. The measurement also showed
that half of the accepting CPU is CEK steps and that `ifThenElse` and
`tailList` chains dominate; that led to the PV11 lane below.

| Experiment | Effect (fee, CPU) | Review rounds | Landed |
| --- | --- | --- | --- |
| karda-constr-case-context-once-3 | Karda -14.43 %; fc05 vault claim 48.0M to 33.0M, fc06 refund 31.7M to 21.6M | 1 | batch 9, `5bdc7d498` |
| adabasic-checked-core-context-once | AdaBasic -1.01 %; fc02 hello 19.4M to 14.0M | 1 | batch 9 |
| karda-fc03-live-fused-walk-once | shared signer-count helper: -0.86M CPU on fc02 AdaBasic, fc03 Karda and fc05 Karda cancel | 1 | batch 9 |

karda-constr-case-context-once-3 started from the run-2b attempt (Karda
-13.72 %, discarded because the single-leg fc01 refund route got more
expensive) and keeps that route's direct read. Not kept:
adabasic-fc06-claim-context-reuse (worker timeout) and
narrowing-fc07-project-once (re-judged from its commit after a bytecode
refusal: fc07 gift 14.05M to 12.99M CPU, but the program fee fell only
1.43 %, below the 2 % rule).

## Run 4 results

Run 4 (baseline r8 `93fe731d1`; eleven steps) measured three hypotheses
from the baseline r8 size attribution (235,994 accepting bytes) and kept
two. Independent review gpt-6.1-sol: ACCEPT both, no blocking finding.

| Experiment | Effect (accepting fee) | Review | Landed |
| --- | --- | --- | --- |
| adabasic-const-bind-once | AdaBasic -3.34 % (0.162116 to 0.156705); fc03 port multisig_two program fee down >= 2 % | ACCEPT, no blocking finding | this branch (`c983b55aa`) |
| a4g-validity-one-compare | AdaBasic -1.27 %, CardaLog -1.15 %, Karda -1.86 %, PasCard -1.34 %; fc05 vault claim 50999.12 to 49547.58, cancel 47546.13 to 46143.05 | ACCEPT, no blocking finding | this branch (`42869721d`) |

adabasic-const-bind-once started from the port's 902 bytes with SignerB's
28-byte constant inlined five times and SignerA's three times (predicted
-0.2 %): a keyhash used more than once in an AdaBasic Boolean signer
REQUIRE is bound once as the partial application
`contains <pkh> signatories`. Trade-off on multisig_two: CPU 10156724 to
10396724 (+2.4 %), memory 39768 to 41268 (+1500).

a4g-validity-one-compare started from 4,432 duplicated validity bytes
(predicted about -1.0 %): the range check shared by AdaBasic, CardaLog,
Karda and PasCard emits one deadline compare whose bound the closure
flag chooses (`deadline <= closed ? lower : lower + 1`, strict likewise
with `<`), instead of one compare per closure branch. Guard: 8,963 rows,
zero accepting-fee increases, zero verdict flips. Sample measured
accepting rows (CPU and memory both down): fc05-adabasic-port
vault_family_claim -304000/-1900, fc05-cardalog-dispatch
vault_family_claim -304000/-1900, fc06-karda-refund refund_seller_2000
-320000/-2000.

Not kept: adabasic-or-tree-shared-fallback (a shared `contains` helper
in the prelude keyed off `orTree` tags, predicted -1.0 % from 2,316
duplicated bytes): the worker timed out, so it was not judged.

Next: re-measure on the new baseline after lane 28.

## PV11 results

Per decision 3 below, `family/pv11-case-droplist` (author muse; reviews
gpt-6.1-sol: round 1 REVISE, round 2 ACCEPT; landed in batch 10,
`35cbb9287`) rewrites at O3 `(force [ifThenElse c (delay a) (delay b)])`
to `(case c b a)` when both branches are failure-free values and `c` is a
known Bool, and k >= 3 nested `tailList` calls to `tailList (dropList
(k-1) x)`. Against baseline r5: 201 rows with no verdict, status or
rejection-kind change; accepting CPU -19.5 % (AdaBasic) to -23.0 %
(CABOL), total CPU -21.4 %, fee -12.0 %. 95 % of the accepting
`ifThenElse` calls became `case`. Next: `case` on pairs and lists
(`family/pv11-case-pair-list`): after PV11, pair projections are
7.7-16.6 % and list builtins 22-24 % of accepting CPU.

`family/pv11-case-pair-list` (author muse; reviews gpt-6.1-sol in three
rounds; landed in batch 11, `85352d76f`) adds at O3: a known pair
projected at least twice (one unconditionally) is destructured once at
its binder, and a Bool case on `nullList` of a known-list variable
becomes a list case with its head/tail reads bound. A scoped static type
judgement on complete name identity proves the scrutinee types. Against
the PV11 output: accepting fee CABOL -12.3 %, AdaBasic -4.1 %, CardaLog
-4.1 %, Karda -4.0 %, PasCard -3.5 %; all 84 accepting fees lower;
verdicts and matrices identical. Lessons: a first version replaced each
`fstPair`/`sndPair` by its own `case`, which cut CPU 11.5 % but raised
every fee (script bytes cost 44 lovelace each), so orders now state the
fee rule; the batch gate found a latent CSE scoping bug (an outer shared
definition bound outside a nested one it uses) that the new code
exposed, now fixed.

## Open decisions

1. **Default level.** Ruled on 2026-10-14 (ruling 6): O3 for all five.
2. **Author and budget.** By the user's role assignment of 2026-10-13:
   `grok` as implementer where appropriate, `gpt-6.1-sol` through `codex`
   as reviewer. The budget per run is not ruled; the plan's proposal
   (8 hours, 40 experiments, or eight experiments without a keep) stands
   until changed.
3. **Protocol version 11.** User decision of 2026-10-19: the compilers
   target Plutus V3 at protocol version 11 by default (van Rossem hard
   fork, mainnet since 2026-07-18). PV11 adds `case` on built-in values
   to UPLC and the `dropList` builtin (CIP-132); the fixed `pluc`
   (0.2.0) accepts both. The `family/pv11-case-droplist` lane implements
   them as one shared seam with O3-only `ifThenElse`->`case` and
   `tailList`-chain->`dropList` rewrites (landed, see PV11 results).
4. **Typical-transaction policy for O3 code factoring.** User decision
   of 2026-10-24: factor inside list walks and other re-entered code
   when the bytes saved cover the added steps for up to N = 32
   iterations per loop level. Transactions whose walked lists stay
   within that size always pay less; much larger batches may pay
   slightly more. Multiplicity of an occurrence is the product over
   its enclosing re-entrant contexts (32 per level, nested multiply);
   a lambda or delay bound once and used at m syntactic sites, none
   escaping, counts the sum of its use sites' multiplicities; an
   escaping or unenumerable lambda or delay counts as re-entrant
   (32 per level). Per-call cost is the measured 3k CEK steps for k
   parameters plus the 3-step definition binding, at 6.9236 lovelace
   per step; factor only if bytes_saved * 44 >= added steps * 6.9236
   * multiplicity. This replaces the round-3 bound inference (static
   counter bounds, name-based ledger-list kinds, protocol element
   sizes), which review round 2 shows is not a proof.

## Not checked

- Flat and CBOR sizes; cost per phase of one script.
- Whether PasCard's stricter checks explain its cost.
- Optimization levels other than the default for the four languages without
  a flag.
- The time of one incremental build and of one re-baseline.
- (Decided and checked 2026-10-19: the compilers target Plutus V3 at
  protocol version 11 by default; the fixed `pluc` (0.2.0) accepts
  `case` on builtin types and `dropList`, and the reference
  evaluator/cost tracer accept them with pluc-exact costs. See "3.
  Protocol version 11" under Open decisions.)
