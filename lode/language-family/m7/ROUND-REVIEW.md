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

# m7 round two — the script argument as a record

## AdaBasic — accepted (commit faa6ed3c)

Verified: 11/11 in `test_a4k_scriptcontext_record.exe`, `make test` exit 0
after merging, ACL clean.

```
PLUTUS V3
PURPOSE SPENDING
DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME
CONTEXT AS SCRIPTCONTEXT OF VestingDatum
REDEEMER IGNORED
REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary
REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline
ACCEPT
```

The substantive change over the previous round is that **fields are positional
by declaration order**, replacing the frozen KEYHASH=0 / TIME=1 mapping. That
is what makes this record projection rather than a bespoke declaration that
happened to name the vesting shape, and it is the point of the round.

Two additions the work order did not ask for and should have. `DATUM IGNORED`
is the datum-side ignore marker, symmetric with `REDEEMER IGNORED`: under
spending a source must address the datum one way or the other. Under minting
*any* datum line is refused, because that purpose's ScriptInfo carries only a
CurrencySymbol — there is no datum argument to read or to ignore. That is the
narrowing working as intended.

The version seam is real rather than asserted: the declared version threads
into `Backend_config.target`, and the test pins that V1/V2 surface the
**backend's** `BE-E011` while a missing declaration is the frontend's own
located `ABAS-SC-RECORD`. Those two failures being distinguishable is what
shows the seam is wired.

### The bug that justifies the no-baked-constant check

The lane's first cut took literal signer operands from the **case-folded**
token list, so `HAS_SIGNER cust` baked `#43555354` — "CUST" — into the UPLC.
Every outcome test would have passed, because the fixtures were case-matched;
the deployed script would have rejected the real key.

The assertion that caught it is the one adopted from this same lane last
round. It has now paid for itself twice, and this is a sharper case than the
first: the program was not merely carrying a constant it should not have, it
was carrying the *wrong* constant, and no amount of accept/reject testing
against consistent fixtures would have shown it.

### Backend findings — both accepted, both deferred to one API pass

1. **`guard_purpose` is a two-way sum.** The grammar accepts all six V3
   purposes but the gate can only express Spending and Minting, so Rewarding,
   Certifying, Voting and Proposing are refused in the frontend. The refusal
   is honest but now lives in four frontends; it belongs next to the target
   refusal, as a third variant or `Guard_other of purpose`. The kernel already
   maps all six purposes to their ScriptInfo tags, so the gate has what it
   needs.
2. **No bound-integer equality leg.** `REDEEMER AS TIME` reaches
   `validity_starts_at_or_after_bound`, but "the redeemer must equal exactly
   N" is only expressible by abusing `dispatch_redeemer_int`, which is
   branch-shaped and takes compile-time tags. A `bound_int_equals` fragment
   would make exact-value redeemers first-class.

Deferred rather than fixed immediately because three lanes are still running
against the current API. Extending a sum type mid-flight risks breaking their
builds for no gain; both land in one pass once all four are in.

## CardaLog — accepted (commit 4e7df4e7)

Verified: `make test-cardalog` green (34 in the residual suite, 202 overall),
`make test` exit 0 after merging, ACL clean.

```prolog
:- plutus(v3).
:- purpose(spending).
datum_type(vesting_datum, beneficiary(B)::bytes, deadline(D)::int).
redeemer(_).
tx_signed_by(B).
tx_lower_bound(D).
:- residual_sc.
```

The proposal parsed verbatim. Three additions, each of which the work order
should have anticipated:

- **`redeemer(...)` in three forms** — the ignore, a bare binding
  (`with_redeemer_value`, for FC02/FC06 shapes), and record fields
  (`with_redeemer_field`). A redeemer is not always a record and the surface
  now says so.
- **`_` as a skipped position inside a field list.** Fields are positional, so
  without this, error-on-unused would make field 1 unreachable unless field 0
  were also used. A small thing that falls straight out of combining
  positional fields with unused-binding reporting, and would have been an
  irritating hole.
- **The previous round's `datum(...)` syntax is not superseded** — it compiles
  unchanged, with a coexistence test proving the two build distinct artifacts,
  and mixing them is a located error.

### The sharpest test of the round

`datum(_)` is proved to mean *not consulted* by substituting a ScriptInfo that
carries `Nothing` — a Spending context with no datum at all — and asserting
the program still accepts, while the `datum_type` program fails closed on that
same context. That is the machine-level statement of the ignore marker, not
the absence of a leg. The version seam is likewise asserted by the
diagnostic's **origin being `Backend`**, which is a stronger check than the
code string alone.

### Backend finding: a minting policy of pure signature checks has no cheap gate

`signer_present*` records `Guard_spending`, and the only entry points that
record `Guard_minting` are a redeemer binding or a mint fact.
`with_decoded_context ~purpose:Guard_minting` would install the gate but pays
for a full TxInfo decode the program does not otherwise need, and
`with_redeemer_value` cannot stand in because it decodes the redeemer and so
rejects integer ones. So `:- purpose(minting). redeemer(_). tx_signed_by(ben).`
is a located frontend refusal rather than a compiled program.

This is the same root as the AdaBasic finding — the purpose gate is reachable
only as a side effect of legs that want something else — seen from the other
side. The API pass wants a gate-only entry point: a `purpose_gate ~purpose`
that composes without a decode, so a program can state its purpose at its true
cost.

Minor, recorded: site `stable_name`s must be unique per scope with no API
help, so every frontend hand-rolls index suffixes for repeated legs.

## Karda — accepted (commit 276da82a)

Verified: `test_script_argument.exe` 14/14, `test_datum_bound.exe` 8/8,
`make test` exit 0 after merging, ACL clean.

```
plutus: v3
purpose: spending
datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]
redeemer: _

signed:   datum.beneficiary in tx.signatories
unlocked: tx.validity.from >= datum.deadline
require["vesting claim failed"] signed & unlocked
```

One change from the proposal: braces became brackets, because Karda's lexer
has no braces and bracket-with-semicolon is the language's literal shape.
Declaration lines are their own syntactic class, parsed before the expression
grammar, so a bracket on a declaration line cannot collide with an array
literal.

This closes the deviation left open in round one. The declaration now
*derives* the typed schema and field order fixes the datum index each
projection lowers to — the hardcoded `datum.beneficiary` / `datum.deadline`
schema entries are gone. Karda was the lane that had fixed the shape rather
than declaring it; it no longer does.

### Four backend findings, all real

1. **No purpose-only entry point.** Same root as the CardaLog finding: the
   Minting gate is recordable only through `with_redeemer_*` or
   `minting_policy_is`, so a redeemer-less minting policy of literal legs is
   unstateable and refused (`KARD-E2512`) rather than miscompiled.
2. **`with_decoded_context`'s guard precedence is the opposite of
   `finish`'s.** It lets a guard already carried by the callback win over its
   declared `~purpose`, while `finish` keeps the outermost explicit guard —
   the rule the work order states and the one the backend test pins. Nesting a
   signer-carrying fragment under `with_decoded_context ~purpose:Guard_minting`
   therefore yields a Spending-gated program despite the outer declaration.
   Karda's route never nests that way, so nothing is wrong today; two
   contradictory precedence rules in one API is a trap for the next frontend
   and the controller owns it.
3. **A bare redeemer value cannot be referenced by name.**
   `with_redeemer_value` exists but a name-based surface has nothing to bind
   it to, so it only feeds exact-bytes legs. Record redeemers work; a bare
   `redeemer: PaymentKeyHash` is refused with a message saying why.
4. **A test helper made assertions unfalsifiable.** See below.

### The vacuous-assertion bug, and who is responsible for it

Round one's `test/karda/test_datum_bound.ml` defined:

```ocaml
let contains needle haystack =
  let rec loop i =
    i + n > String.length haystack   (* true on overrun *)
    || (String.sub haystack i n = needle)
    || loop (i + 1)
```

Running off the end yields `true`, so `contains` always returned true and
every `contains needle message` assertion passed with the needle absent. The
lane found it, fixed it, and reported it; the honest suite still passes, so
the assertions were correct in substance — they simply were not being
checked.

The controller merged that helper without reading it. The lesson is not
about Karda: a helper whose failure mode is "always true" cannot be caught by
running the suite, because a green suite is exactly what it produces. Test
helpers that decide assertions need reading, not running.

Audited after the fact: the backend, AdaBasic and CardaLog helpers all return
`false` at the boundary, and a scan of `test/**/*.ml` for the inverted shape
finds no other instance. Blast radius was one file.

## PasCard — accepted (commit f88a5ac7)

Verified: `make test-pascard` green, `make test` exit 0 after merging, ACL
clean. Slowest lane of the four, and for a structural reason: PasCard is the
only surface carrying a Menhir grammar, a separate recursive-descent path and
a pretty-printer, so a new declaration form has to be taught to all three.
19 files, +2122.

```
program VestingRecord;
plutus v3
purpose spending
type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
params Context: ScriptContext of VestingDatum
redeemer _
begin
  require Context.Tx.SignedBy(Context.Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);
  accept
end.
```

`of <Record>` is optional — a program that never reads the datum omits it —
and `redeemer` became a family: `_` ignores, `redeemer Claimant: bytes|int`
binds.

The lane reported `make test` failing at `karda_migration:8: no installed
table artifact`. That is stale `_build` install residue in its worktree, the
same thing two lanes hit last round; the controller's merged tree runs green.

### The finding worth keeping: a typo must not become a literal

PasCard deliberately keeps the literal-plus-bound mix — which the backend
pins as supported — *outside* the record surface, and refuses bare-identifier
operands (`PASC-E2308`). The reasoning is worth recording because it
generalises: in a surface where `Context.Datum.beneficiary` is a binding
reference, admitting a bare identifier as a literal key means a misspelled
binding name silently becomes a baked-in constant. The program still
compiles, still passes outcome tests against matching fixtures, and rejects
the real key on chain.

That is the same failure the AdaBasic case-folding bug produced by another
route, and the same one the no-baked-constant assertion catches after the
fact. PasCard's answer prevents it at the grammar instead. If per-deployment
cosigners are wanted in this surface, the safe way in is a quoted-string
operand (`SignedBy("cust")`), which the grammar can already distinguish.

## The API pass (commit 4808e560)

Five findings arrived across the four lanes; three concerned the purpose gate
and were closed together.

1. **Six purposes, not two.** `guard_purpose` and `Purpose_gate.purpose`
   carried only Spending and Minting, so four frontends each wrote the same
   located refusal for the other four V3 purposes. The gate checks a
   constructor tag and a field count; every purpose has both. All six now.
2. **`declare_purpose`.** The gate was reachable only as a side effect of a
   leg that wanted something else, so a minting policy of pure signature
   checks could not state its purpose at its true cost. CardaLog and Karda
   both refused to compile one rather than mis-gate it. The gate alone is now
   an entry point.
3. **The precedence rules disagreed.** `finish` keeps the outermost explicit
   guard; `with_decoded_context` let its callback's guard beat the `~purpose`
   it requires, so a mandatory declaration was silently ignored. They now
   agree. Behaviour-preserving for every existing caller, since all pass a
   purpose matching their inner legs; the case it fixes is the one AdaBasic's
   record surface hits.

Left open, deliberately:

- **A bound-integer equality leg** (AdaBasic). "The redeemer must equal
  exactly N" is only expressible by abusing `dispatch_redeemer_int`, which is
  branch-shaped and takes compile-time tags. Additive, wanted, not urgent.
- **A bare redeemer value cannot be referenced by name** (Karda). Record
  redeemers work; a name-based surface has nothing to bind a whole-redeemer
  value to. Partly a surface question rather than an API one.
- **Site `stable_name` uniqueness has no API help** (CardaLog), so every
  frontend hand-rolls index suffixes for repeated legs.
