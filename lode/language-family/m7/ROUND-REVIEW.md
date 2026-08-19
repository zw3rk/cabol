# m7 datum-binding round — dispatch incident and lane reviews

## Dispatch incident: every lane was fired twice (controller error)

The four work orders were dispatched twice into the same four worktrees.

What happened: the first dispatch used `nohup … &` from the controller shell.
Its log files stayed empty and a `pgrep` for the worktree paths returned
nothing, so the batch was read as dead and a second batch was issued through
the harness's own background mechanism. The first batch was in fact alive —
zcode buffers its output until it finishes, and the `pgrep` pattern matched
the worktree path rather than `zcode.cjs`, so it found nothing. Two workers
were then live in each worktree at once.

This is a controller process failure, not a lane fault, and not a defect in
the dispatch scripts. Two agents writing one worktree can corrupt both runs;
that it did not is luck plus one lane's care.

The Karda lane caught it: its second worker saw files changing under it
mid-session (`family_policy.mli` already modified at first read, a diff
growing from 180 to 236 lines between checks, a test file appearing while it
read the tree), stood down rather than writing, waited for the first worker
to commit, and then verified that commit independently. That is the correct
response and it is why Karda's result is trustworthy.

**Rules for next time.** Confirm liveness by the thing being run
(`pgrep -f zcode.cjs`), not by the argument path. Treat an empty log as no
evidence either way, because the tool buffers. Never re-dispatch into a
worktree without first proving the previous worker is gone.

## Karda — accepted (commit b2dde3de)

Verified by the controller rather than taken from the lane's report:
`test_datum_bound.exe` 8/8, `make test-karda` green, and `make test` exit 0
with the C32 census PASS after merging. Only `src/karda` and `test/karda`
were touched; nothing under `examples/`, no backend edits, no trailers.

Syntax landed, simpler than the work order proposed:

```
signed: datum.beneficiary in tx.signatories
unlocked: tx.validity.from >= datum.deadline
ok: signed & unlocked
require["vesting claim failed"] ok
```

Scalar membership replaces the proposed `[datum.beneficiary]` / `int'` / `+/`
/ `>= 1` chain: a threshold over one element can only be one, so the count
machinery stated nothing the membership did not. Accepted.

The decisive test is the right shape — one `compiled ()` artifact evaluated
against six contexts, including accept for a `cust` datum signed by `cust`
and reject for a `cust` datum signed by `ben`. A baked-in constant cannot
produce that pair, which is the whole point.

### Two deviations, both recorded rather than waved through

1. **The datum shape is fixed, not source-declared.** The work order asked
   that a source declare the shape; the commit fixes
   `datum.beneficiary : PaymentKeyHash` and `datum.deadline : PosixTime` in
   `family_policy_schema` with indices 0 and 1 fixed in the lowering. The
   lane's argument is that the work order itself fixes the V3 datum shape.
   That is true but not the whole story: the backend takes any field index
   and either element type, so a source-declared shape is supportable today.
   Accepted for this round, open as a follow-up — the family ports cannot
   honestly claim "declares its datum" until it lands.

2. **A mistyped field reports as unknown.** Through `compile_located`,
   `datum.deadline` used where a signer is expected surfaces as E2001
   "unknown projection" rather than a type error. Located, so the route still
   qualifies, but the code misdescribes the fault. Follow-up.

## AdaBasic — accepted (commit 07e14bb9)

Verified by the controller: `test_a4j_datum_bound.exe` 6/6, and `make test`
exit 0 with census PASS after merging. Only `src/adabasic` and
`test/adabasic` were touched.

Syntax landed as proposed, with the declaration given a sharper meaning than
the work order specified: the element kind pins the field index, so `KEYHASH`
binds field 0 and `TIME` binds field 1 of `Constr 0 [B; I]`. Either may be
declared alone, at most one of each, and declaration order does not matter.
Literal legs still compose — a literal `HAS_SIGNER cust` beside
`HAS_SIGNER DATUM.beneficiary` requires both signatures.

The lane found a routing hazard worth recording: the canonical parser's
`HAS_SIGNER` / `VALUE_PAID_TO` arms would have taken `DATUM.beneficiary` for
a literal signer name before the scanner that owns the declaration ever saw
it. `surface.ml` now refuses DATUM-operands in those two arms so such sources
fall through to the scanner and get a located error. That is the same
canonical-route-is-more-permissive-than-the-scanner shape this lane has been
caught by before.

### Its test was better than the substrate's, and has been adopted

`no-beneficiary-baked-into-artifact` asserts that the bytes of `ben`
(`62656e`) and `cust` (`63757374`) do not occur anywhere in the emitted UPLC,
and that `equalsByteString` does — a direct statement of "nothing is baked
in". The outcome matrix alone would still pass if a constant were embedded
and simply never matched, so this is the stronger property. It has been
copied into `test/backend/test_residual_sc_fragment.ml` so every lane
inherits the standard rather than only the one that thought of it.

### Backend API findings from this lane

No misfits. Three notes, all accepted as accurate: the binder-in-scope
callback removed any need for `datum_field_binder` precomputation; the
automatic S-02 gate made the Minting rejection free; and `index` plus
`datum_element` can name datum shapes the current `Sc_fixture` cannot build,
so if the datum ever grows past `Constr 0 [B; I]` a shape-naming helper would
stop four lanes hand-pinning indices separately.

## PasCard — accepted (commit 9f098736)

The lane that did this work was the first-batch worker; the second-batch one
died on a 429 with `retry-after: 12635`, so there was no report from the
worker whose commit this is until the buffered `nohup` log was read. (Those
logs did capture output after all — they were merely buffered, which is the
same fact that caused the double dispatch.) The commit was verified from the
tree regardless: `make test-pascard` green, the decisive test read directly,
and `make test` exit 0 with census PASS after merging. ACL clean.

Syntax landed close to the proposal, adjusted to PasCard's existing grammar
rather than adding declaration shapes:

```
program Vesting;
type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
params Datum: VestingDatum; Context
purpose spending
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtAfter(Datum.deadline);
  accept
end.
```

A one-line record header because that is PasCard's existing record grammar;
`PubKeyHash` because that is its existing spelling. `Datum.field` resolves to
a 0-based record index at parse time. The datum parameter is surface-only —
the residual reads the datum out of the ScriptContext, so `Datum` never
becomes a runtime parameter, which is worth knowing when reading the source.

### Backend findings from this lane, and what was done about them

1. **Literal and bound legs in one program were not pinned.** The API allows a
   constant-taking leg inside a `with_datum_field` body, but no test said so,
   so the lane could not distinguish intended composition from an accident of
   the types and walled the mix out of its frontend. That was the right call
   under the uncertainty, and the gap was the controller's.
   **Closed:** `test/backend/test_residual_sc_fragment.ml` now pins
   "datum-bound composes with a literal leg" — a datum-named beneficiary who
   must be co-signed by a fixed custodian after the datum's deadline. The
   literal bytes appear in the artifact and the bound ones do not, and both
   halves are exercised independently. PasCard may lift its restriction; the
   AdaBasic lane already permits the mix and is consistent with this.
2. **`datum_element` has exactly two members**, so only PubKeyHash and
   PosixTime fields can be bound. The lane made its frontend strict rather
   than let a source state what the backend cannot decode. Correct; the
   element set grows when a contract needs it.
3. **Sites carry synthetic line numbers on this route**, because PasCard plans
   carry no spans end to end. Located parse diagnostics are unaffected, but
   datum-binding legs are not source-mapped and the Wirth pretty-printer
   refuses to round-trip a datum-bound program rather than emit something
   unparseable. Honest, and a real limit on this route's L2 story.

## CardaLog — accepted (commit 8d5462bd)

Verified by the controller: `make test-cardalog` green, `make test` exit 0
with census PASS after merging, ACL clean (`src/cardalog`,
`test/cardalog` only).

```prolog
datum(beneficiary(B)::bytes, deadline(D)::int).
tx_signed_by(B).
tx_lower_bound(D).
:- residual_sc.
```

Two deliberate refinements over the proposal, both good. The `::bytes` /
`::int` annotations exist because the backend decode has to be chosen at
compile time, and CardaLog's main surface already annotates with `::`, so
this reads natively and sharpens the wrong-type diagnostic. Uppercase-initial
variables follow Datalog convention, and lowercase operands keep their literal
reading — so an uppercase operand in a program with no `datum(...)` fact still
reads as a literal and pre-existing programs are untouched.

A declaration on its own, with no legs, is a valid shape gate: it enforces the
spending purpose and the datum shape and accepts a well-formed context. That
falls out of the design rather than being bolted on, and the lane noticed it
was load-bearing rather than incidental.

The lane also reported a bug of its own making: its first attempt reversed the
field list, so the beneficiary read field 1 and the artifact decoded the
deadline integer as bytes. The compile-once test caught it immediately. Worth
recording because it is evidence the required test shape does the work it was
asked to do — an outcome-only test with per-case recompilation would very
likely have hidden it.

### Backend finding: each binding re-walks the context, and here is the cost

`with_datum_field` walks ScriptContext to ScriptInfo to Maybe to datum once
per declared field, so a two-field datum pays that prefix twice. The lane
suggested a `with_datum_fields` variant that walks once and binds several.

Measured rather than estimated, same policy at O3, flat-encoded bytes:

| program | flat bytes | delta |
|---|---|---|
| both operands literal | 1,183 | — |
| one bound field | 1,266 | +83 |
| two bound fields | 1,341 | +158 |

So binding costs 83 bytes for the first field and 75 for the second, and the
duplicated walk is most of that second 75 — about 5.6% of the finished
program. The lane's "roughly halve the datum cost" is about right: 158 would
become something near 90.

Real, quantified, and not urgent. Recorded as a follow-up rather than fixed
in this round: a multi-field variant is a better shape once a contract needs
more than two fields, and nothing in the family corpus does yet.
