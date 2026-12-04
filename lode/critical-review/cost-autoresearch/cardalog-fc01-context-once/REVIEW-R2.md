verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 2, narrow. Author of the fix: **muse**. Experiment:
**cardalog-fc01-context-once**. Reviewed HEAD:
`7cccfc938c6b4b2cee959e24a1b22dafdd1ad87c`, branch
`family/cost-exp/cardalog-fc01-context-once`. The checkout began clean.

Scope: exactly `git diff d0e555903 7cccfc938` (the backend helper/interface,
CardaLog call site, regression test and Dune stanza), plus the CardaLog
experiment as a whole:
`git diff a50423328 7cccfc938 -- src/cardalog/residual_sc_narrowing.ml`.
The staging experiments are comparison context, not reopened reviews.

Evidence directory P:

```text
/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cardalog-fc01-r2-probes
```

**Findings**

**F1 resolved.** The emitted phase order on FC01 claim, FC01 port and FC07
port is now the baseline order:

```text
purpose gate -> ScriptContext/TxInfo tags and shapes -> datum envelope -> fields -> signer -> validity
```

FC07 has no validity leg. The new helper surrounds its entire envelope with
`with_decoded_context` (`src/backend/residual_sc_fragment.ml:3207`), forwarding
the caller's purpose, decoder site and context reject unchanged. CardaLog's
projected-datum path calls it at `src/cardalog/residual_sc_narrowing.ml:1944`.
The outer decoder therefore finishes its context checks before a datum fault
can stop evaluation. Fresh emitted-UPLC trace probes confirm this ordering.

All **1,026 round-1 pairs** were rerun against the supplied baseline UPLC:
**2,052 fresh pinned-pluc evaluations, zero verdict flips, zero rejection-kind
changes, zero tool/setup errors, and zero baseline rerun drift**. This includes
all 225 dual-invalid probes, including each row's 22 previously differing
cases, and every remaining round-1 probe. The original 110 rejection-kind
changes are gone.

| Program / accepting seed | Pairs | Baseline and fixed accept / check reject / evaluator reject | Former kind changes | R2 kind changes |
|---|---:|---:|---:|---:|
| fc01-cardalog-claim / vesting_claim | 206 | 67 / 65 / 74 | 22 | 0 |
| fc01-cardalog-claim / vesting_at_deadline | 206 | 66 / 66 / 74 | 22 | 0 |
| fc01-cardalog-port / vesting_claim | 206 | 67 / 65 / 74 | 22 | 0 |
| fc01-cardalog-port / vesting_at_deadline | 206 | 66 / 66 / 74 | 22 | 0 |
| fc07-cardalog-port / gift_locked | 202 | 81 / 56 / 65 | 22 | 0 |

`probes.json`, `probe-summary.json` and `raw/` retain the input hashes,
arguments, costs, exits and both diagnostics. Inputs were replayed from the
round-1 raw arguments and their hashes verified, rather than regenerated with
a possibly changed mutation generator. Baseline drift was checked against
round 1 for verdict, rejection kind, CPU and memory.

**The new helper retains the required checks and context ownership.**
`with_context_then_checked_spending_datum` retains the same five envelope
predicates as `with_spending_datum_checked`: Just tag, explicit Nothing
predicate, exact Maybe arity 1, datum constructor tag, and exact datum arity
(`residual_sc_fragment.ml:3309`, `:3324`, `:3335`, `:3354`, `:3358`).
The existing outer context decoder supplies the purpose and ledger shapes;
datum scalar projections still use `with_datum_field_in_decoded`.

The datum owner is the decoded context's owner (`:3290`); callback ownership,
metadata, scope and name collisions are checked (`:3295` onward). The
returned envelope remains owned by that context until the outer decoder
discharges it. Abstract interface types provide no new owner-forging or
datum-adoption entry point; escaped owned fragments cannot be finalized
(`:7670` onward). No process-global state or emitter registration was added.
All existing backend helper implementations are untouched: the backend diff
is additive. The only product caller is the CardaLog projected-datum path.
Bare redeemer, mint/authority and zero-projected-field fallbacks remain.

One nonblocking precision note: the named-field Maybe validator obtains the
datum head before checking the Maybe list's exact length, whereas the old
checked helper obtains it afterward. Exactly five probes, one empty-Just
mutation per accepting seed, consequently report `headList: empty list`
instead of `tailList: empty list`. Both are evaluator-fault rejections; no
predicate or rejection kind changes. These are recorded in
`diagnostic-detail-differences.json`. Acceptance here covers the requested
phase order and verdict/rejection-kind contract, not identical builtin-error
wording inside a malformed envelope.

**F2 accounting redone: every removed predicate has an earlier equal-value
evaluation.** The standalone signer and validity prefixes tested the
ScriptContext tag 0/exact 3 and TxInfo tag 0/exact 16. The retained outer
decoder now tests these same immutable context and TxInfo values before the
envelope and all uses (`residual_sc_fragment.ml:1434`, `:1449`, `:1464`,
`:1477`; removed prefixes originate at `:704` and `:6470`).

| Accepting path | equalsInteger | nullList | ifThenElse |
|---|---:|---:|---:|
| Each FC01 claim/port seed | 15 -> 11 | 12 -> 8 | 30 -> 22 |
| FC07 gift seed | 8 -> 6 | 8 -> 6 | 17 -> 13 |

Fresh probes instrument the actual emitted UPLC with trace calls and execute
it using the pinned pluc, without another evaluator. They verify these counts,
the removed comparisons' inputs `0,0`, the retained exact-arity predicates'
true results, and the corresponding branches. Zero-based original-builtin
event indices (excluding added instrumentation calls) are:

| Removed baseline predicate | FC01 baseline indices | FC07 baseline index | Retained fixed index |
|---|---|---:|---:|
| ScriptContext tag 0 | 88, 130 | 84 | 16 |
| ScriptContext exact 3 | 94, 136 | 90 | 24 |
| TxInfo tag 0 | 99, 141 | 95 | 28 |
| TxInfo exact 16 | 119, 160 | 115 | 50 |

Each predicate's branch is at index + 1. Source provenance identifies which
record each empty-list test checks; an equal empty-list result alone would
not prove dominance. `accounting.json` maps every removed predicate and branch
to its retained test, including decoded binder scopes. `accounting/` contains
the instrumented UPLC, catalogues, event lists and raw pluc output for all five
seeds and both sides. Instrumented costs are not used as measurements.

No Maybe Just/Nothing, datum tag/arity, scalar-kind, signer, or validity
business predicate disappears. Datum projections, the signer core and the
validity core remain the same. Record-redeemer sharing retains the original
constructor, field traversal and scalar decodes. Starting the new envelope
from validated context fields also removes its old extra context
`unConstrData`/`sndPair`, without removing a predicate. The complete accepting
walk reductions are 5/5/4 `unConstrData`/`sndPair`/`fstPair`, 45 tails and four
heads for FC01; 3/3/2, 19 tails and two heads for FC07.

**Costs beat baseline in both units.** Fresh uninstrumented evaluations
reproduce the author's figures:

| Program / seeds | Baseline CPU / memory | Fixed CPU / memory |
|---|---:|---:|
| FC01 claim, both accepting seeds | 29,734,652 / 86,000 | 19,403,281 / 60,044 |
| FC01 port, both accepting seeds | 29,734,652 / 86,000 | 19,403,281 / 60,044 |
| FC07 port / gift_locked | 17,692,509 / 51,462 | 12,809,354 / 39,064 |

All **347 accepting probes**, including accepted mutations and boundary
controls, have CPU and memory no worse than their paired baseline. These are
on-chain execution units from the same pinned evaluator, not compiler latency
or a newly qualified whole-language fee score.

**Output isolation holds for the manifest.** Freshly compiled all 71 manifest
programs through their public routes with the prebuilt HEAD compilers and
default O3. Compared their UPLC with the retained `d0e555903` build outputs:
**66 byte-identical, exactly the three expected programs changed, two
unchanged CardaLog compile gaps** (`fc04-cardalog-port`,
`fc06-cardalog-port`, `CLOG-E2001`). The 66 include every one of the 54
non-CardaLog programs and all 12 other successful CardaLog programs.
The three pre-existing AdaBasic gap declarations that compile successfully
also have identical output; their declarations were not changed here.
Existing compact UPLC sidecars agree for the unchanged CardaLog source-profile
programs as well. Sixty successful outputs additionally equal the supplied
baseline bytes, independently of the staging comparison.

Reference provenance limit: the author removed the staging reference build;
this review used its saved outputs from `/tmp/fc01fix/cmp/ref`, now copied
under `P/reference-artifacts/`. It did not rebuild staging. All three affected
staging outputs also match the round-1 pre-fix output byte for byte. For the
three affected cases, fresh recompilation with the supplied baseline binaries
exactly reproduces the baseline UPLC used for evaluation. `compile.json`
records argv, diagnostics, SHA-256 and byte comparisons; `provenance.json`
records HEAD and compiler/evaluator hashes.

**The five locked matrices remain one.** A fresh `guard.py matrix` evaluates
all five `locked-fc01-*` fixtures: 118 rows each, 590 evaluations. Each fixture
has 48 accepts and 70 explicit-check rejections. `guard.py equal --reference
locked-fc01-pascard` exits 0 with zero differing rows. All five fresh locked
UPLC hashes also equal their supplied baseline hashes. See `matrix.json`,
`equal.json`, `matrix-commands.json` and the captured stdout/stderr.

**The new test discriminates.** Ran the already-built
`test_fc01_context_order.exe`: **2/2 pass**. For a negative control, ran the
same test binary with the evaluator wrapper substituting the saved, authentic
envelope-first FC01 claim UPLC for the freshly compiled program, preserving
the test's original argument. The accepting test still passes; the dual-invalid
test fails, with `Type mismatch: unConstrData() failed: empty Data`:
**2 tried, 1 failure, 0 errors/timeouts**. This tests the actual regression
assertion against the faulty emitted behavior without rebuilding or editing
source. The wrapper always executes the pinned evaluator by absolute path.
`test-commands.json`, `test.{positive,negative}.stdout`, the OUnit logs and
`{positive,negative}.pluc.jsonl` retain the runs and argument dispatch.

**What I checked**

Read the round-1 dossier and probes, the author's fix report, both requested
diffs, the called context/envelope/field/signer/validity/redeemer builders,
ownership/finalization boundaries, the regression test and its Dune stanza,
and the relevant public CLI/profile and matrix harness. A read-only source
subreview corroborated the ownership and predicate accounting; the fresh
compiler/evaluator evidence above was collected by this review.

Commands below all completed successfully. `review_r2.py tests` expects and
checks the negative test binary's exit 1; all harness commands themselves
exit 0. P is the evidence directory above.

```sh
git diff d0e555903 7cccfc938
git diff a50423328 7cccfc938 -- src/cardalog/residual_sc_narrowing.ml
python3 -B "$P/review_r2.py" compile_all
python3 -B "$P/review_r2.py" probes
python3 -B "$P/review_r2.py" matrices
python3 -B "$P/review_r2.py" tests
python3 -B "$P/accounting.py"
git diff --check
```

Only evaluator used, always executed by absolute path:

```text
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

All subprocesses have explicit timeouts. No dune, lake, build, alternate
evaluator, source/test edit, commit, push or publication was performed.
Writes are confined to this dossier and P. Finite probes do not establish
behavior for arbitrary Data; the source dominance/ownership review explains
the preserved checks. This ACCEPT applies to the requested experiment and
fix, not whole-compiler qualification.
