verdict: REVISE
# PasCard strict validity closure review

reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Reviewed exactly `git diff 8bdb6fbb3..HEAD` on
`family/pascard-strict-closure`: `53fe57d879a3543a1309794f92f1faa44bb5e18c`
and `322dced7873d0ec7bfbd5820921130d7709d7014`. The diff changes two
decoders and two test files. Related unchanged code was read and probed
only to establish closure coverage and the stated preconditions. The
work orders, both author reports, and PAS-31 proposal were read.

The two added tag guards work on their intended paths. Acceptance is
blocked by incomplete coverage of the ruled whole-language contract and
missing closure shape checks. These are omissions relative to the work
order, not newly introduced acceptances. Ruling 9's separate language
laws remain accepted; ruling 16 supplies the closure requirement here.

No build, Dune, Lake, commit, push, or source/test change was made. The
only repository addition is this dossier. Generated probe artifacts are
in the user-designated scratch directory.

## The rule

The required closure values are exactly `Constr 0 []` and `Constr 1 []`.
Lower-bound semantics stay open `t + 1`, closed `t`. The canonical upper
lane stays open `t - 1`, closed `t`; `EndsBefore` compares strictly and
`EndsAtOrBefore` compares inclusively. No endpoint law was reopened.

In `src/pascard/ep_decode.ml:460`, the added `PLt(tag, 2)` runs after
`expect_data_tag` and `check_list_len(..., 0)`. It reuses the single
`un_constr` result. Tags outside the range run `reject_malformed`, the
explicit error term. The existing equality with `closed_tag` and the
effective endpoint calculation remain intact. The shipped
`src/pascard/lib/PlutusV3.pasunit:12` declares Open 0 and Closed 1.

In `src/pascard/validity_upper.ml:291`, the added comparison likewise
reuses the decoded tag and runs `reject` for tags at least 2. However,
the closure kind and zero-field checks asserted in the work order do
not exist on this lane. At line 298, `Vp.un_constr` directly invokes
`unConstrData` and discards `_cfields`. The purpose gate does not validate
the closure. Thus the ordering requirement is only met by the locked
lower decoder. Neither patch adds a second closure decode.

**Negative tags:** the nonnegative premise is valid for a closure taken
from a serialized ledger ScriptContext. Compact Data encodings represent
alternatives 0–6 and 7–127; the general constructor form uses an unsigned
64-bit alternative. The upstream decoder uses `decodeWord64`, so a
negative alternative cannot enter that way.
[Upstream Data encoding and decoder](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-core/plutus-core/src/PlutusCore/Data.hs).

The fixed evaluator independently rejects `constrData(-1, [])`, exit 6,
`Evaluation error: Constructor tag too large or negative`. A negative
textual Data constructor is a parse error, exit 2, `Constr tag must be
non-negative`. These are evaluator/parse results, not script checks.
Local pluc source confirms the `pluc_int_to_uint64` conversion before
encoding. Therefore `tag < 2` admits exactly 0 and 1 for these inputs.

The stronger statement that negative tags cannot occur in *any* Plutus
Data, or that *every* `constrData` implementation refuses them, is not
true without qualification. Upstream `Data.Constr` stores an Integer;
builtin variants D–G use Word64, while the other variants use Integer
directly. The repository's `Eval_reference` also constructs Data from an
unrestricted integer. This does not require adding a lower-bound test
to the range comparison on a CBOR-decoded context. It does require
narrower wording in the upper decoder comment.
[Upstream builtin variant implementations](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-core/plutus-core/src/PlutusCore/Default/Builtins.hs).

## Coverage

Searched `src/pascard` for closure names, closure field positions,
validity reads, constructor decodes, and shared validity builder calls.

| Decoder / PasCard entry | Status at HEAD |
|---|---|
| `ep_decode.ml:460`, `with_closure`, via `ep_lower.ml:168` | Strict kind, zero fields, and tag; changed here. |
| `validity_upper.ml:291`, `decode_upper_value` | Strict tag; missing kind and zero-field checks; changed here. |
| `output_datum.ml:492`, `closure_join` | Already strict **tag** via equality with 1 then 0; fields ignored and wrong kind faults; unchanged. |
| `canonical_v2.ml:1313` and further datum/redeemer/context cases → `Residual_sc_fragment.validity_starts_*` | Shared lower decoder remains permissive. |
| `v2_teaching_core.ml:350` → the same shared fragment | Same remaining tag gap. |
| `script_record.ml:199` → the same shared fragment | Same remaining tag gap. |
| `residual_sc.ml:16`, public lower-bound aliases → `Residual_sc_pred` | Separate shared lower decoder also compares only with tag 1; not changed. |

The shared fragment's actual decode is
`src/backend/residual_sc_fragment.ml:5096`, with its tag-only closed
test at line 5197. The separate predicate builder has the same pattern
in `src/backend/residual_sc_pred.ml:184`. These shared implementations
were inspected, not modified. Public canonical compilation proves that
the first remaining path is reachable. This is not just an unused
helper or a source-text inference.

The proposal's list of two decode places is incomplete even after its
separate mention of `closure_join`: PasCard also reaches these shared
decoders. Output-datum's existing tag strictness is confirmed, but it
does not establish the full zero-field Bool contract.

## Probes and never-looser

All independent CLI probe, matrix, and cost results below used exactly:

```text
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
pluc version 0.2.0
SHA-256: 83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8
```

The defective evaluator was not used. Define these command paths:

```sh
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P=$S/codex/eq/pascard-closure-probes
BASE=$S/bin-staging-r1
NEW=$S/eq/pascard-closure/r2/bindir
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
FIXED=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
```

Base compiler SHA-256:
`7f2d6f716b61463a3e32ff4866422a6852b11ed4347cadd88811c46c8f98c3b6`.
New compiler SHA-256:
`de3541e21c86084856edbfc42777b5efbff7cab1276a6720e4184562b77279fb`.
The new staging binary is byte-identical to
`_build/default/src/pascard/pascard_main.exe`.

Programs were freshly compiled with the existing executables using
`COMPILER compile SOURCE -o OUTPUT`; this does not build the compiler.
Every CLI value check used
`$FIXED --costs-stdout OUTPUT --arg ARGUMENT`, classified by the snapshot
harness's `evaluate_arg`, which requires an exact unit success and a
complete cost line. Arguments and outcomes are retained in the JSON
files below; no substring-only acceptance classifier was used.

Locked fixture and `LockedPascalRecord`, deadline 1000, signer present:

| Finite lower / closure | Base | HEAD |
|---|---|---|
| 1000 / `Constr 1 []` | accept | accept |
| 999 / `Constr 0 []` | accept | accept |
| 999 / `Constr 1 []` | reject/check | reject/check |
| 1000 / each of tags 2, 3, 7, 126, 127, 200, empty fields | accept | reject/check |

Canonical `EndsAtOrBefore(4999)`:

| Finite upper / closure | Base | HEAD |
|---|---|---|
| 5000 / `Constr 0 []` | accept | accept |
| 5000 / `Constr 1 []` | reject/check | reject/check |
| 4999 / `Constr 1 []` | accept | accept |
| 5001 / `Constr 0 []` | reject/check | reject/check |
| 5000 / each of tags 2, 3, 7, 126, 127, 200, empty fields | accept | reject/check |

These results reproduce every lower and upper DO/DON'T in PAS-31.
Evidence: `$P/value-probes.json` and freshly generated
`base/head-{locked,record,upper}.uplc`. The fixture and Pascal record
compile to identical UPLC within each version.

Discriminating coverage and shape probes, also with the fixed evaluator:

- Public `require Context.Validity.StartsAtOrAfter(1000);`: at lower
  1000, tags 2, 3, 7, 126, 127, 200 still **accept** on both compilers.
  Valid 0/1 boundary cases retain their meanings. Base and HEAD UPLC
  are identical, SHA-256
  `3f114fa8e03570df43e576037113467f5445bf82d776c93364bcdf34d719b397`.
  Evidence: `$P/canonical-lower.pascard`,
  `$P/canonical-lower-probes.json`.
- Upper lane: at upper 4999, both `Constr 0 [I 5]` and
  `Constr 1 [I 5]` **accept** at HEAD. At upper 5000, an `I 0` closure
  rejects with kind **evaluator**, not check. Evidence:
  `$P/upper-shape-probes.json` and `$P/value-probes.json`.
- Output-datum lane: a freshly compiled public TagGate reads an inline
  output datum tag 1000 as its lower fence. At lower 1000, empty tags 0
  and 1 accept, tags 3 and 200 reject/check, but tags 0 and 1 with an
  `I 5` field **accept**. An `I 0` closure faults in the evaluator.
  Evidence: `$P/output-datum-lower.pascard`,
  `$P/output-datum-probes.json`.
- The locked fixture and record reject nonempty closure fields and the
  wrong Data kind by explicit check. Evidence: `$P/value-probes.json`.

For the never-looser check, ran `guard.py matrix --bindir DIR --pluc
$FIXED --out $P/NAME-matrix.json --work $P/NAME-matrix.work`, once for
BASE and once for NEW, with all 13 PasCard manifest case selections:

```text
fc00-pascard-port, fc01-pascard-claim, fc01-pascard-port,
fc01-pascard-refund, fc02-pascard-port, fc03-pascard-port,
fc04-pascard-port, fc05-pascard-cancel, fc05-pascard-claim,
fc05-pascard-vault, fc06-pascard-port, fc07-pascard-port,
locked-fc01-pascard
```

Both matrix commands exited 0. Each covers 1,838 rows, with no
experiment errors. Snapshot source bytes were checked against this
worktree for every selected case: all match. `guard.py compare
$P/base-matrix.json $P/head-matrix.json --out $P/flips.json` exited 1
because it reports the one intended flip:

```text
locked-fc01-pascard
mutate.vesting_claim.root.0.7.0.1:wrong_tag
accept -> reject/check
```

This context's lower closure changes from tag 1 to tag 2. No reverse
flip or rejection-kind change occurs. The fixed locked matrix is
**base 49 accept / 69 reject; HEAD 48 accept / 70 reject**. Every one
of the 70 HEAD rejects is kind **check**. The complete manifest has
unchanged evaluator faults elsewhere; this is not a claim that all
manifest rejects are checks. The manifest gate passes the allowed
direction, but does not cover the omitted canonical lower or malformed
upper/D-P closure cases above.

## Cost

Ran the snapshot `measure.py --bindir DIR --pluc $FIXED --out
$P/NAME-cost.json --work $P/NAME-cost.work --case locked-fc01-pascard`
for BASE and NEW. Both exited 0. The measured accepting context is
`vesting_claim`. Protocol parameter SHA-256 is
`66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

| Metric | Base | HEAD | Increase |
|---|---:|---:|---:|
| CPU | 55,799,447 | 56,176,786 | 377,339 |
| Memory | 222,339 | 223,941 | 1,602 |
| Witness bytes | 2,033 | 2,047 | 14 |
| Fee, lovelace | 106,304.1004287 | 107,039.7419706 | 735.6415419 |

This reproduces the author report exactly, including the unrounded fee.
UPLC digests are base
`497e9ed8045c6f5c5df4baff660d53614a800777b18be65e725b87f121ab0bd4`
and HEAD
`27a50e91d236dd0091fb3e142a29451287d1035173f21b973bd2325d8f5796a9`.
The independently compiled worktree fixture has those same digests.

For nonnegative input tags, the added guard has the requested cheapest
structural form: one integer comparison and one lazy branch on the tag
already decoded. It needs no extra Data decode, second equality, or
Boolean OR. The locked guard is correct. The upper guard still needs
the missing shape preconditions. No global optimality claim or
benchmark of alternative compiler transformations is made.

## Tests

The added tests are value-level and discriminating:

- `test/pascard/test_ep_locked_m1.ml:439` compiles the fixture and Pascal
  record, checks the three lower boundary rows, and requires exactly
  `Reject "error term"` for tags 3 and 200.
- `test/pascard/test_tp_validity_upper.ml:542` compiles
  `EndsAtOrBefore(4999)`, checks both open/closed endpoint meanings and
  requires the exact error term for tags 3 and 200.

Both assertions would fail on BASE: the independent fixed-evaluator
probes of the same contexts accept there. New closure test tags are
only 0, 1, 3, 200; neither new test includes closure tag 2 or 7–126.
No behavior assertion was weakened and no interface/pin file changed
in the diff. The tests do not expose the missed lower routes or the
upper/D-P shape gaps.

Evaluator distinction: these repository tests use
`Cabol_backend.Eval_reference`, not pluc. A direct run of the existing
prebuilt `test_tp_validity_upper.exe` completed 12 tests, OK, exit 0;
that result is from **Eval_reference** despite the fixed pluc being
first on PATH. It is supplemental, not fixed-evaluator evidence. An
attempt to start `test_ep_locked_m1.exe` stopped before any tests with
`PASCARD_PUBLIC_CLI unset`, exit 2. It was not rerun, and is not claimed
as a test pass. All review verdict and cost probes use the fixed CLI
evaluator described above.

`git diff --check 8bdb6fbb3..HEAD` passed. The author's broader build,
test, install, sweep, and source-gate results remain author evidence;
they were not independently rerun.

## Register text

PAS-31 is the next unused numerical id: the register already contains
PAS-30 and no PAS-31, although later physical sections include older
ids. The proposal's id, syntax, endpoint arithmetic, all concrete
DO/DON'T verdicts, and the statement that output-datum rejects tags
other than 0/1 are verified. Both lower programs and the upper fence
were run with the fixed evaluator as described above.

Not every sentence is true as a description of HEAD. "PasCard decodes
a closure in two places" omits the shared lower paths. The universal
Bool/no-fields/error-term law is the intended ruling, not current
behavior on those paths or on malformed upper/D-P shapes. The
proposal must be corrected before application; its passing examples
must not be used as evidence of complete coverage. The register itself
was not edited.

## Findings and required changes

1. **High — remaining public lower-bound routes still accept non-Bool
   tags.** Apply ruling 16 to every PasCard-reachable lower decoder,
   including the `Residual_sc_fragment` callers listed above and the
   public `Residual_sc_pred` lower aliases. Preserve each route's
   existing endpoint law and use explicit rejection. Add discriminating
   value tests for the public canonical lower program: tags 3 and 200
   must reject with the error term while valid 0/1 boundaries stay
   unchanged. Keep tags 2 and 7–126 in fixed-evaluator probes. A fix
   must not silently change the other languages through a shared helper.

2. **High — full closure shape is not checked.** On the canonical upper
   lane, check Data kind before `unConstrData`, then require zero
   fields before the tag comparison, reusing the one decoded tag/fields
   pair. Route malformed kind and nonempty fields to the explicit
   reject. The unchanged output-datum closure reader has the same
   kind/arity gap and must also meet the ruled full Bool shape without
   changing its already-correct tag or endpoint behavior. Add value
   tests at accepting endpoints with `Constr 0 [I 5]`,
   `Constr 1 [I 5]`, and an integer closure, requiring the error term.
   Check the same preconditions on the remaining lower paths fixed
   under finding 1. These omissions predate the diff but contradict
   the explicitly requested complete rule.

3. **Medium — coverage and domain documentation overstate the result.**
   Correct PAS-31's decoder list to include the PasCard paths through
   shared lower decoders and describe verified behavior after fixes 1
   and 2. Preserve its passing DO/DON'T examples. Narrow the negative-tag
   comment in `validity_upper.ml:301` to CBOR-decoded ledger context
   tags; the fixed evaluator's behavior supports that domain, not a
   universal claim about all Data values and builtin variants. Rerun
   the fixed value probes and never-looser gate after the fixes and
   update the measured cost if the locked artifact changes.

## What I did not check

No compiler rebuild or independent binary-to-source qualification was
performed. Existing prebuilt binaries and their recorded hashes were
used, as requested. No full PasCard suite, installation, route sweep,
locked-source Make gate, Lean proof, live transaction, other-language
audit, or defective-evaluator rerun was performed. Some remaining
shared entry points are established by source inspection rather than
an individual value probe; the public canonical lower path has direct
fixed-evaluator evidence. No claim of production readiness or globally
minimum cost is made. Author evidence files and all source, tests,
registers, and commits were preserved.
