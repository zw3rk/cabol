# D-L lane report — cardalog output-datum / continuation reads

Lane: **D-L** (`family/dl-gap01`, worktree `cabol-dl-gap01`), work order
`lode/language-family/gap-closure-2026-10-03/work-orders/WO-D-L.md`, common
laws `work-orders/COMMON-LAWS.md`. Implementing worker: GLM-5.3-Flash.
Date: 2026-10-03 (round 1); round 2 (review fixes) 2026-10-04. Branch
point: controller HEAD `ac04a625e` (W2 dispatch). Round-1 review:
`lode/critical-review/gap-closure-w2/dl/REVIEW.md` (verdict REVISE; one
blocking finding, two minor findings — all three fixed this round, see §1
commit `3f7bfff8e` and §6.5).

## 1. Summary

Closed the cardalog half of the **output-datum / continuation reads** gap
class (GAP-ANALYSIS §1 class 4; census-stage0 `output-datum-continuation`:
**86 cardalog bullets** of 375 family-wide) by extending the checked
reserved relation set of `src/cardalog/cardano_relations.ml` (the imported
`cardano_plutus_v3` relation registry) with three output-datum read
relations, mirroring the `tx_output/2` / V-L precedent. **Zero grammar
changes** — every new form is ordinary `pred` declarations plus ordinary
atoms/goals on the pre-lock checkable surface, so additive-only holds
trivially at the parser level.

Per the work order's dependency clause, the shared datum library
(`src/family_datums/`, lane D-S) **has not landed** at dispatch time
(verified: `ls src/family_datums` → no such directory in this worktree), so
this lane ships the **raw Constr field reads with inline declared field
types** — the field type is the relation's own spelling (`…_integer` /
`…_bytes`), never a resolved datum module. The dependency is recorded as a
finding (§6).

New surface:

| Relation | Declaration (exact, registry-enforced) | Kind |
|---|---|---|
| `tx_output_datum/2` | `(payment_key_hash::out, integer::out) is nondet` | enumerated external table: one (party, constructor tag) row per datum-bearing output |
| `tx_output_datum_integer/4` | `(payment_key_hash::in, integer::in, integer::in, integer::out) is semidet` | typed field read: ground (party, tag, index) key → the `Integer` Constr field value |
| `tx_output_datum_bytes/4` | `(payment_key_hash::in, integer::in, integer::in, string::out) is semidet` | typed field read: same key → the raw `B` bytes field as a `string` value |

Files touched: `src/cardalog/{cardano_relations.ml,.mli,reference_runtime.ml}`,
`test/cardalog/{test_output_datum_relations.ml (new),dune}`, and the
recomputed OX-H11 installed-interface digest pin in
`test/cardalog/test_ox_h11_installed_client.ml`. No grammar, no CLI route,
no other language, no substrate file touched.

Lane commits (on `family/dl-gap01`, base `ac04a625e`):

- `d8f66a4d8` — gap-closure(d-l): output-datum read relations for cardalog
  — registry, fixtures, table wiring.
- `2d9763a5e` — gap-closure(d-l): output-datum value-level test evidence
  (22 cases) + the per-party fixture-count walk fix.
- `1541b9212` — gap-closure(d-l): re-pin the OX-H11 installed
  cardano_relations.mli interface digest.
- `48ce66a58` — gap-closure(d-l): lane report.
- (`d3b0d1c19` — the round-1 review dossier commit, reviewer-authored.)
- `3f7bfff8e` — gap-closure(d-l round 2): review fixes —
  order-insensitive E2632 totals, query-goal read walk, declared-relation
  fixture span (findings 1–3 of the round-1 dossier).
- (this report refresh commit)

## 2. Semantics table

| Form | Surface spelling (declaration) | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| `tx_output_datum/2` | `pred tx_output_datum(payment_key_hash::out, integer::out) is nondet.` | Party = `payment_key_hash` output address; `integer` Constr tag | one (party, tag) row per output datum fixture row, Set semantics (identical rows collapse with duplicate provenance) | fixture rows materialize into the typed Set external table (`R.output_datums`), bounds enforced (`CLOG-E2511`); plain goals enumerate rows by unification with `External_typed` provenance | a **missing datum (Nothing) produces no row** — the read fails closed at the enumeration; malformed fixture structure fails analyze with located codes (§ below); declaration shape violations carry `CLOG-E2590..E2594` |
| `tx_output_datum_integer/4` | `pred tx_output_datum_integer(payment_key_hash::in, integer::in, integer::in, integer::out) is semidet.` | ground key: Party, Constr tag, field index | the `Integer` field value at that Constr position (exactly one solution per admissible key) | fixture rows materialize one (party, tag, index, value) Set row per integer field (`R.output_datum_integers`); the keyed semidet call is observed (`call_check`) and unification binds the Out value | **missing datum / wrong tag / out-of-arity index / wrong field type ⇒ no row ⇒ zero matches ⇒ the goal fails and the policy fails closed at the read** (semidet tolerates 0, the observed match_count is the evidence); a negative tag/index literal is a malformed read rejected at the literal's span (`CLOG-E2633`/`CLOG-E2634` — checked in rule bodies and top-level query goals alike); declaration codes `CLOG-E2595..E2599` |
| `tx_output_datum_bytes/4` | `pred tx_output_datum_bytes(payment_key_hash::in, integer::in, integer::in, string::out) is semidet.` | ground key as above | the raw `B` bytes field as a `string` value | one (party, tag, index, bytes) Set row per bytes field (`R.output_datum_bytes`), otherwise as above | as above with codes `CLOG-E2620..E2624` |

Fixture model (fail-closed law, located at the datum relation's
declaration span — the declared `tx_output_datum` relation first, then the
declared field-read relations, so a module declaring only
`tx_output_datum_integer`/`_bytes` still gets its own located diagnostic,
never the internal default span): one fixture row is `(party, tag,
fields)` where a field is `Datum_integer of Z.t` or `Datum_bytes of
string`. Malformed structure fails the analyze step: negative tag
`CLOG-E2628`; more than 8 fields `CLOG-E2629` (explicit enumeration
bound, LD-D3); datum supplied without the outputs fixture `CLOG-E2630`;
datum party not an outputs party `CLOG-E2631`; more datum rows than
outputs for a party `CLOG-E2632` (an output carries at most one datum;
each party's datum rows are **totaled across the whole fixture list** —
the interleaved listing `[(aaa,0),(bbb,0),(aaa,1)]` is the same fixture
as the grouped one and is rejected the same way); an ambiguous repeated
(party, tag) with different fields `CLOG-E2635`. Supplying
`~output_datums` without any of the three declarations is `CLOG-E2512`.
Out-of-model errors are unreachable by construction: the fixture
validation already guarantees at most one field row per (party, tag,
index) key, so the semidet reads can never observe a double match
(`CLOG-E2616`).

Mode discipline note: Out columns must be fresh variables, so a
next-owner equality check is stated through the **In position of a second
relation** (the CLG-10 constant-fact pattern), not a rebound Out —
tested both ways (§3).

Typed-literal law unchanged: `payment_key_hash` atoms/quoted 56-hex
literals join fixture parties exactly as in V-L; `string` is the raw-bytes
contract of a `B` field.

## 3. Test evidence

All commands run in this worktree with `DUNE_CACHE=enabled`, serialized
(`-j 1`, `OUNIT_RUNNER=sequential`).

- `dune build -j 1 src/cardalog` — green (library + mli in sync).
- `dune build -j 1 @install` — green (needed by the installed-client API test).
- New suite `dune exec test/cardalog/test_output_datum_relations.exe`
  (re-run on the round-2 tree, 2026-10-04):

```
Ran: 25 tests in: 0.20 seconds.
OK
```

  25 cases in three evidence classes (22 from round 1 plus the three
  round-2 review-fix tests marked ★):
  - (a) check-positive minimal modules ×3;
  - (b) concrete-case semantics ×10: the escrow-ladder vesting
    continuation (datum `Constr 0 [B next_owner, I 2500]`, policy bound
    2000) accepts and binds the field value; bound-not-met rejects with
    the failed comparison observed; **missing datum fails closed** (empty
    tag table); **wrong tag fails closed** (semidet call observed with
    `match_count 0`); **out-of-arity index fails closed**; **wrong field
    type fails closed** (both directions); concrete tag enumeration rows
    with `External_typed` provenance; the integer read materializes the
    typed field; the bytes read verifies the next owner through the
    agreed-owner fact's In position (positive + negative); Set collapse of
    duplicate identical datum rows with duplicate provenance;
    `validate_external_tables` rebuilds the tables;
  - (c) located diagnostics ×12: the full per-relation declaration matrix
    (arity/type/mode/determinism/bag = E2590–E2594 / E2595–E2599 /
    E2620–E2624); duplicates at the parse seam (`CLOG-E2100`, the V-L
    precedent — the registry's own E2625–E2627 guard the pre-checked
    seam); fixture malformations E2628–E2632 + E2635; ★ the **interleaved
    datum-row shape** `[(aaa,0),(bbb,0),(aaa,1)]` — accepted with two aaa
    outputs (all three rows admitted), rejected `CLOG-E2632` with one aaa
    output exactly like the grouped control (the E2632 total is
    order-insensitive, round-1 review finding 1); fixture without
    declaration E2512; **negative tag/index literals at their exact
    literal spans** (E2633/E2634, line+column asserted, in rule bodies);
    ★ the same located E2633 for a negative tag literal in a **top-level
    query goal** (`?- tx_output_datum_integer(contract, -1, 0, V).`,
    round-1 review finding 2); ★ E2628's span names the **declared
    field-read relation** (line/col + filename `dl.clog`, not the
    internal `<cardano-relations>` default span) when only
    `tx_output_datum_integer` is declared (round-1 review finding 3); the
    source-visible finite bound caps the materialized table (E2511);
    `explain` names the new limitation and tables; a source fact over a
    reserved datum relation stays refused (E2508).
- OX-H11 installed client: `dune exec
  test/cardalog/test_ox_h11_installed_client.exe` (re-run on the round-2
  tree, 2026-10-04) →

```
Ran: 2 tests in: 3.05 seconds.
OK
```

  with `cardano_relations.mli` re-pinned in round 1
  `9ab3d030e872451a4459a5875894a711 → 1dfcf3609267a639c6caac10bd533743`
  (the deliberately extended interface; same approved-extension precedent
  as the V-L/R-L re-pins recorded at the same site). Round 2 touched only
  the `.ml`, so the pin is unchanged and re-verified: `md5 -q
  src/cardalog/cardano_relations.mli` =
  `1dfcf3609267a639c6caac10bd533743`, and the client suite passes against
  it.
- Full suite `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec .
  dune test -j 1` — result recorded below (§3.1).

### 3.1 Full-suite result

Round-2 re-run on the fixed tree (2026-10-04, evidence of record):
`DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune test -j 1`
(full workspace): **exit 1 with exactly 11 failing case signatures, every
one of them a pre-existing failure recorded by the controller at the
campaign base** —
`lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`
("Merge gates demand: no NEW failing signature vs this record"):

```
constant provenance:6, constant provenance:7,
CPS producer seams:0, :1, :10, :11, :12, :13,
flagship-envelope:5, test_blaster_theorem_keywords:2, threshold-v2:15
```

`grep -oE "Error: [a-zA-Z0-9 _-]+:[0-9]+" /tmp/dl_r2_full_test.log | sort
-u` yields exactly those 11 signatures — **zero new failing signatures**,
and all are `test/backend` / blaster / pascard-family targets outside this
lane's ACL (identical to the round-1 run's set). Independent base-commit
proof from round 1 stands: a clean checkout of the branch base
`ac04a625e` (via read-only `git archive` to `/tmp/dl_base_check`, never
touching the controller repo) fails `test_constant_provenance` at the base
with 4 errors including the identical case 7 ("array producer/continuation
controls") — the failure pre-exists the lane. (Round-1 process note, kept
for honesty: that round's first full-suite attempt captured the exit code
of the `tail` pipe rather than dune's; it was discarded and re-run
properly — this round's single run above captured `echo "dune exit=$ec"`
directly.)

The cardalog language suite is fully green: `dune test -j 1 test/cardalog
--force` (forced re-run, re-confirmed on the round-2 tree, 2026-10-04) →
**exit 0, 53 test targets, 53 `OK` summaries, 0 FAILED**, including the
new `test_output_datum_relations` target (25 cases), the retained V-L
value-relation suite, R-L constr-redeemer suite, FC* ports, and the
OX-H11/OX-H12 installed-client suites.

### 3.2 Golden UPLC

Not run: the work order does not flag codegen impact, and correctly so —
this lane touches no UPLC lowering (the relations are checked +
reference-executed semantics; the residual/bounded-auth route is
untouched, and the general typed surface has no UPLC lowerer at base
commit — see §6 finding 3). Per COMMON-LAWS this section therefore records
the check as not applicable rather than skipped.

## 4. Fixture pin check

Byte digests identical before (2026-10-03T15:14:45Z) and after
(§4.1) the lane's changes:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, before == after (all five exit 1, the recorded pre-lock
baseline; cardalog's diagnostic is the HARNESS.md baseline
`CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['`):

| Route | Before | After |
|---|---|---|
| `cabol parse …cabol` | 1 | 1 |
| `pascard parse …pascard` | 1 | 1 |
| `adabasic parse …abas` | 1 | 1 |
| `karda check …karda` | 1 | 1 |
| `cardalog check …clog` | 1 | 1 |

(The first before-run used a zsh-unsplit variable and was re-run
correctly with explicit arguments; both runs are logged, the corrected one
is authoritative.)

### 4.1 After digests

Recorded 2026-10-03T16:20:40Z after the final round-1 code commit —
**byte-identical to the before digests** (same five sha256 lines as
above), and the five route exits with their diagnostics identical to
before:

```
cabol parse exit=1
pascard parse exit=1   (PASC-E2001 at 2:5)
adabasic parse exit=1  (ABAS-E2101 at 2:1)
karda check exit=1     (syntax line 1, column 1: unexpected character)
cardalog check exit=1  (CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '[')
```

### 4.2 Round-2 after digests

Re-recorded 2026-10-04 on the round-2 tree (after commit `3f7bfff8e`):
`shasum -a 256` of the five locked fixtures — again **byte-identical** to
the before digests (the same five sha256 lines as §4), and the five route
exits with their diagnostics identical to the baseline:

```
cabol parse exit=1     (syntax error at 10:36)
pascard parse exit=1   (PASC-E2001 at 2:5)
adabasic parse exit=1  (ABAS-E2101 at 2:1)
karda check exit=1     (syntax line 1, column 1: unexpected character)
cardalog check exit=1  (CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '[')
```

## 5. GAP-class retirement claim

- Census class **`output-datum-continuation`** (GAP-ANALYSIS §1 class 4,
  "Output-datum / continuation reads (354) + state threading"; census-stage0
  cardalog share: **86 bullets**): **narrowed, not retired.** The lane adds
  the datum half of the checked-relation family — output datum reads
  (tag + typed fields) on continuation outputs, with the fail-closed read
  semantics the census bullets ask for ("cannot verify their own next
  state… advancing arms key fail-closed after their expressible prefix").
  Remaining in the class for cardalog: the **typed datum-module half**
  (resolving `*_datum_v1` schema modules through the shared
  `src/family_datums/` library — lane D-S's product provisioning, also
  CLG-15's pending-route row) and any live ScriptContext decoding (the
  relations are fixture-materialized in the reference model).
- Backlog item unlocked (GAP-ANALYSIS §9, P1): "Output-datum reads on
  continuation outputs + datum-schema product provisioning | 354+144
  gaps; state machines" — this lane lands the cardalog read half.
- LIMITATIONS-bullet shape unblocked: "value reads on outputs" /
  "own-output datum / next-state reads" bullets on this surface can now
  translate the expressible prefix with
  `tx_output_datum(_)` + `tx_output_datum_integer/bytes(_)` continuation
  checks instead of recording the whole leg inexpressible (CLG-17 rung (a)
  replaces rung (b) for those legs). Exact census retirement counting is
  the controller's re-census at stage exit (goal §4).

## 6. Uncertainties / findings

1. **D-S dependency recorded (per the work order's fallback clause).**
   `src/family_datums/` does not exist at this worktree's base commit; the
   shipped surface is the raw-Constr fallback. When D-S lands, a typed
   field-access layer can resolve datum modules by name and this registry
   can gain the module-keyed spellings without touching the parse grammar.
2. **Party key is the pubkey convention.** As in V-L, outputs are keyed by
   `payment_key_hash`; the datum relations inherit that convention
   ("pubkey outputs where the language's conventions allow"). Own-script
   addressed outputs are not separately keyable until the I-* own-script
   identity substrate lands; "own script's outputs first" therefore
   degenerates to party-keyed reads here. Recorded as the same disclosed
   convention, not a new claim.
3. **No public CLI route lowers these programs.** Pre-existing at base:
   the default `cardalog compile/check` routes lower the bounded-auth
   specialization and the line surface only; general typed programs are
   checked + reference-executed through the library API
   (`Cardano_relations.analyze_source` → `Reference_executor.execute`),
   which is exactly how V-L shipped and tested its relations. Artifacts
   using the new forms are `accepted-pending-route` (A6) until route
   landing (Q-R). Nothing in this lane changed route behavior (§4).
4. **Bytes equality joins go through an In position, not a rebound Out.**
   The planner's mode discipline requires fresh Out variables
   (`CLOG-E2301` "non-fresh output"), so `pays_to(A,B) :- read(A,O),
   read(B,O).` is correctly refused; the sanctioned next-owner check is
   the agreed-owner fact pattern (CLG-10), tested positive and negative.
   A future string-equality comparison goal would be a separate,
   additive form and is not part of this lane.
5. **Test-suite stumbles, fixed, not worked around (two rounds).** The
   first full implementation had a per-party datum-count walk that
   double-counted a party's rows at close-out, producing a false
   `CLOG-E2632` on a two-party fixture; the E2632 test caught it and the
   walk was fixed in the same lane (commit 2). The round-1 review
   (`lode/critical-review/gap-closure-w2/dl/REVIEW.md`, finding 1,
   blocking) then caught the **residual order-dependence of that fixed
   walk**: it still counted each contiguous per-party run separately
   instead of totaling a party's rows across the whole fixture list, so
   the interleaved listing `[(aaa,0),(bbb,0),(aaa,1)]` with one aaa
   output was accepted while the identical grouped listing was rejected —
   the stated E2632 invariant did not hold unconditionally. Round 2
   replaced the run walk with an order-insensitive per-party fold over
   the validated list (commit `3f7bfff8e`) and added the interleaved
   shape as a test case asserted both ways (accepted with two aaa
   outputs, rejected with one). No assertion was weakened anywhere; the
   one deliberate test change vs. my own first draft was the bytes-join
   test, rewritten from a mode-unsafe shape to the sanctioned In-position
   fact join after the planner refused the former. Round-1 review
   findings 2 (query-goal diagnostic coverage) and 3 (fixture span
   fallback to the declared field-read relation) were fixed in the same
   round-2 commit, each with its own located-diagnostic test.
6. **Design alternative rejected:** making the field reads *computed*
   call-time relations (like `sum_output_asset`) was considered and
   dropped: materialized typed Set rows give the same fail-closed
   semantics through the existing unification machinery with zero new
   execution-path code, keep replay/provenance uniform with V-L tables,
   and make the at-most-one-per-key invariant a fixture-validation
   property instead of a runtime branch.

## 7. REGISTER PROPOSAL

Amendment to the **CLG-15** gap table in
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(adding the datum-read row beside the value-relation amendment; controller
applies — this lane does not edit register files):

> **CLG-15 amendment (D-L, 2026-10-03) — output-datum / continuation
> reads (pending-route, checked in the reference model).** The imported
> `cardano_plutus_v3` set carries three checked datum-read relations over
> the raw Constr datum a tx output carries:
> `tx_output_datum(Party, Tag)` (nondet; one row per datum-bearing
> output), `tx_output_datum_integer(Party, Tag, Index, Value)` and
> `tx_output_datum_bytes(Party, Tag, Index, Value)` (semidet keyed reads;
> the inline declared field type is the relation's own spelling — the
> stand-in until the shared `*_datum_v1` schema products resolve, per the
> pending-route row above). **Fail-closed law:** a read demanding a datum
> shape the output does not carry — missing (Nothing) datum, wrong tag,
> out-of-arity index, wrong field type — has no row, so the goal fails and
> the policy fails closed at the read, never a silent default. The
> fixture law is order-insensitive: a party's datum rows are totaled
> across the whole outputs-datum fixture list, at most one datum per
> output (violations are located `CLOG-E2632`). Tag/index
> must be non-negative literals or bound variables (negative literals are
> located check errors, in rule bodies and top-level query goals alike). Equality joins over read values go through an
> `In` position of a second relation (the CLG-10 fact pattern); Out
> columns are fresh-only. Party is `payment_key_hash`; every enumeration
> needs the relation's finite bound entry (CLG-13); comparisons only after
> the field variable is bound (CLG-07). Status: checked and
> reference-executed; **not yet lowered by a public CLI route** —
> artifacts using them are `accepted-pending-route` (A6).

Minimal DO example (`.clog`, pre-lock checkable module shape; the
escrow-ladder vesting continuation):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred tx_output(payment_key_hash::out, integer::out) is nondet.
pred tx_output_datum(payment_key_hash::out, integer::out) is nondet.
pred tx_output_datum_integer(payment_key_hash::in, integer::in, integer::in, integer::out) is semidet.
pred advance(integer::out) is semidet.
advance(NextDeadline) :-
  tx_output_datum(Continuation, Tag),
  tx_output_datum_integer(Continuation, Tag, 1, NextDeadline),
  NextDeadline >= 2000.
```

DON'T counter-examples:

```prolog
% DON'T: demand a datum shape without checking it exists — the read fails
% closed (policy failure), it never defaults:
assume_advanced(D) :- tx_output_datum_integer(nobody, 0, 0, D).   % no datum ⇒ no solution
% DON'T: negative tag/index literals (malformed read, located error):
bad(V) :- tx_output_datum_integer(contract, -1, 0, V).            % CLOG-E2633
% DON'T: rebind an Out column to join two reads (non-fresh output, CLOG-E2301):
pays_to(A, B) :- tx_output_datum_bytes(A, 0, 0, O),
                 tx_output_datum_bytes(B, 0, 0, O).               % state it through an In-position fact instead
```
