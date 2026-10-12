# Rules for every implementation lane

These rules apply to the four work orders `WO-EP-CABOL.md`,
`WO-EP-ADABASIC.md`, `WO-EP-PASCARD.md` and `WO-EP-KARDA.md`. The work order
gives the goal, the milestones, the write list and the test command. This
file gives everything else.

You implement one work order alone, headless, in your own git worktree.
Nobody answers questions during the run. A reviewer reads your branch
afterwards.

## Decide, do not ask

- Where the work order leaves a choice open, take the simplest option that
  meets its stated checks. Note the choice in the report.
- Where the work order marks a spelling *provisional*, keep it in one place
  so that it is cheap to rename.
- Do not dispatch other agents. The project rule files (`AGENTS.md`,
  `CLAUDE.md`) address a controller, not you. Where they differ from the work
  order, the work order wins.

## The purpose rules in one place

A Plutus V3 script gets one argument,
`ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]`. The purpose of a
validator is the shape of `ScriptInfo` it requires: Minting 0, Spending 1,
Rewarding 2, Certifying 3, Voting 4, Proposing 5.

- **R1, no purpose: no context.** The program cannot read the transaction,
  the redeemer or the script info. The compiled script ignores its argument.
  It accepts or rejects in any role.
- **R2, any purpose: the raw context.** The program may read the transaction
  and the redeemer. The script info is an unnarrowed value. A purpose-specific
  read (datum, own input, policy id, credential, certificate, voter, proposal)
  is a located error unless the program first narrows the script info. The
  compiled script has no purpose check.
- **R3, no implicit purpose.** No compiler assumes spending.
- **A named purpose** accepts under its own shape and rejects each of the
  other five and a malformed script info.

## Baseline first

Before you change code, build at the base. Record, for the locked fixture and
for each of the language's 154 corpus files, the exit code and the first
diagnostic code of the commands the work order names. Keep the list in your
test directory or in the report. After every milestone: a file that passed
still passes. A file that failed may start to pass. List every change.

## Tests

- **Tests first.** For each behaviour write the failing test, then the code.
  Every new check has an accept case and a reject case.
- **Evidence is a verdict on a concrete script context.** Compile through the
  same steps as the public CLI command, then evaluate with
  `Cabol_backend.Eval_reference.evaluate_validator_with_data`. A source-text
  match or a parse result is not evidence for run-time behaviour.
- **Contexts.** `Cabol_kernel.Sc_fixture` builds spending and minting
  contexts. Nothing shared builds the other four or a malformed script info.
  Copy the helpers from `test/pascard/test_gen10_context_purpose.ml:99-171`
  (`known_purposes`, `script_info_of_purpose`, `context_of_purpose`) into one
  test helper module of your own.
- **The six-purpose matrix.** R1 and R2 scripts accept under all six shapes;
  R1 also under a malformed script info. A named purpose accepts under its
  own shape, and rejects each other shape and a malformed one.
- **Existing behaviour stays.** Every existing test of your language passes,
  except the assertions that the work order makes false. Change only those,
  and list each in the report. Never weaken an assertion to hide a failure.

## Code

- **Less code.** Prefer the direct solution. New code goes into new modules
  of at most about 1,000 lines each. Do not grow a file that is already over
  that size; move out what you rework. The `dune` files list modules by name,
  so add each new module there.
- **Diagnostics** are located and carry stable codes. Use one new code range
  and list the codes in the report.
- **Not yours:** `src/kernel`, `src/backend`, `src/family_datums`,
  `src/family_driver`, `src/family_evidence`, `test/family`, and every other
  language's directories. `src/common` is the CABOL lane's alone. If you need
  something from code that is not yours, write a helper in your own directory
  and name it in the report. Never edit `src/common/plutus_v3.ml`; a test
  pins its bytes.
- **Never edit** the five locked fixtures in `test/family/locked_fc01/` or the
  design authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
  Where your work needs a changed fixture text, use a copy in your own test
  directory and put the exact new text in the report.
- **Corpus files** under `examples/corpus-idiomatic/` are not yours, unless
  the work order says so.

## Builds

This host is shared, and other lanes build at the same time.

- Use `dune build -j 1` only. Put `timeout` in front of every build or test
  command. Run one heavy command at a time.
- Build one target while you work. Run the lane's test command at the end of
  a milestone, not after every edit.
- A timeout under load is not a test failure: rerun the smallest affected
  test once.
- Do not run the whole repository's tests. Never run `lake` or `lean`. Never
  signal a process you did not start.

## Git and sandbox

- Commit after each working step, on your branch only. Your sandbox cannot
  reach the signing key, so commit with `git -c commit.gpgsign=false commit`.
  The controller signs the branch afterwards.
- Never push. No attribution trailers in commit messages. Do not touch other
  branches or worktrees.
- You can write only inside your worktree. `dune`, `ocaml` and `git` are on
  the PATH. Install nothing. If a tool is missing, record it and continue
  with what does not need it.

## Report and progress

One report file, named in the work order, at most 120 lines.

- **The top is a `## Progress` section.** Its first line is exactly one of
  `Status: IN PROGRESS`, `Status: DONE` (every milestone is done) or
  `Status: BLOCKED` (you cannot continue; say why). Below it, in at most 20
  lines: the steps done, the step in work, the next steps. Update and commit
  it with every step. A run can end at any time, and a later session reads
  this section to continue.
- **A commit is a checkpoint, not a stopping point.** Do not end your turn
  after one step. Go on to the next step at once. End only when the status is
  DONE or BLOCKED.
- **The rest of the report,** per milestone: what works, what is refused,
  each changed assertion, each provisional spelling, the commands you ran
  with their results, and open problems.
- **No ceremony.** No evidence folders, checksum files, ledgers or extra
  documents.

## Stuck twice, shrink

If two attempts at one step fail, make the step smaller, write down the
concrete blocker, and continue with what does not depend on it. The first two
milestones of each work order are the minimum useful result.
