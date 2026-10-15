# Lane D-A report — adabasic output-datum / continuation reads

Worktree `/Users/angerman/Projects/zw3rk/cabol-da-gap01`, branch
`family/da-gap01`, base `ac04a625e` (controller HEAD at W2 dispatch).
Work order: `work-orders/WO-D-A.md`; laws: `work-orders/COMMON-LAWS.md`.

## 1. Summary

Closed the adabasic half of the **output-datum / continuation reads** gap
class with two typed predicate builtins in REQUIRE position, on the
canonical CONTRACT surface, additive-only:

- `CONTINUATION_DATUM_INT_AT_LEAST(party, tag, arity, field, bound)` — the
  escrow-ladder vesting leg: some output paid to `party`'s pubkey
  credential carries an inline datum `Constr tag` with exactly `arity`
  fields whose field `field` (0-based) decodes as an Integer `>= bound`.
- `CONTINUATION_DATUM_BYTES_EQUAL(party, tag, arity, field, expected)` —
  the continuity leg: the declared field decodes as bytes equal to
  `expected`.

Per WO-D-A design constraint 2, the continuation datum's shape is declared
**inline** (positional Constr reads; the field type is declared by the
builtin variant) because the shared datum-module library
`src/family_datums/` (lane D-S) had **not landed at dispatch** — verified
before implementation (`ls src/family_datums/` → No such file or
directory). This is recorded as a dependency finding, not a blocker.

Files touched (all inside the ACL):

- `src/adabasic/basic_core.ml` / `basic_core.mli` — two new checked Core
  expression nodes (`tag`/`arity`/`field` are compile-time checked
  literals; `field < arity` is static).
- `src/adabasic/basic_check_intrinsic.ml` — recognition, operand typing,
  located diagnostics ABAS-E2262..E2271 (next free codes, checked against
  `src/adabasic` before assignment), FUNCTION-name collision reserves.
- `src/adabasic/basic_datum_residual.ml` (new, 878 lines) — the residual
  lowering through `Cabol_backend.Cps_builder` into the shared No_fields
  backend; mirrors the merged lane V-A module's walker structure.
- `src/adabasic/adabasic_canonical_cli.ml` — constant-normalization
  traversal + dispatch chain slot between the V-A route and the purpose
  split.
- `src/adabasic/basic_core_explain.ml`, `basic_core_residual.ml`,
  `basic_function_graph.ml`, `basic_eval.ml`, `basic_eval_validation.ml`,
  `basic_signer_runtime.ml` — the six existing total-match sites over
  `Core.expr_node`, extended exactly as lane V-A extended them.
- `src/adabasic/dune` — module registration (library + private_modules).
- `test/adabasic/test_da_continuation_datum.ml` (new) + `dune` stanza.

Commits on `family/da-gap01`:

1. `9708eb4c4` — gap-closure(D-A): adabasic continuation output-datum
   reads — check + residual lowering
2. `93008cb3b` — gap-closure(D-A): value-level tests for the continuation
   output-datum reads
3. (this commit) — lane report

## 2. Semantics table

| Form | Surface spelling | Argument types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| Continuation bound leg | `CONTINUATION_DATUM_INT_AT_LEAST(Party, Tag, Arity, Field, Bound)` in REQUIRE position | Party: PaymentKeyHash (56-hex literal or live own-datum field); Tag/Arity/Field: non-negative integer literals (Field < Arity); Bound: non-negative Integer literal or Integer/PosixTime live own-datum field | Boolean | Bounded any-output scan of `TxInfo.outputs` (enrolled MAX 8): per TxOut decode `Constr 0 [Address, Value, OutputDatum, Maybe Script]`, match the Address pubkey credential against `Party`, then require `OutputDatum = Constr 2 [d]` (inline), `d = Constr Tag` with exactly `Arity` fields, and `UnIData(field Field) >= Bound`. | Fail-closed. Matching-party output with NoDatum (Constr 0) or DatumHash (Constr 1) errors (reject); wrong tag/arity errors; non-integer field errors; a well-shaped unsatisfied field continues the scan; exhausting outputs fails the leg; output-list overflow errors (never truncates). Bound read from a field carries the runtime non-negative guard; negative literal bounds rejected at check. |
| Continuity leg | `CONTINUATION_DATUM_BYTES_EQUAL(Party, Tag, Arity, Field, Expected)` in REQUIRE position | Party: as above; Tag/Arity/Field: as above; Expected: byte-typed live own-datum field (PaymentKeyHash/TxId/ByteString) — no literal spelling (ABA-16/FAM-2) | Boolean | Same scan; the declared field decodes via `UnBData` and `PEqualsByteString(Expected, field)` ends the scan at success. | Fail-closed identically on the mandatory read; byte equality is exact (prefix/suffix reject). |

Both forms live only in REQUIRE legs of a SPENDING validator whose body
decodes its own datum once (`WITH DATUM AS <record>`, optionally under
`WITH … SCRIPT AS SPENDING`) — the body shape both prior residual routes
own. The own datum's declared fields must all be byte- or integer-typed
(same rule as the V-A and CONTEXT routes). Integer/PosixTime comparison is
on-chain `PLte`; byte comparison is `PEqualsByteString`.

## 3. Test evidence

All commands run serialized (`-j 1`, `DUNE_CACHE=enabled`) on this
worktree, per the host-load law.

New value-level suite (`dune exec ./test/adabasic/test_da_continuation_datum.exe`,
8 OUnit cases; final output):

```
........
Ran: 8 tests in: 0.16 seconds.
OK
```

Coverage per WO-D-A definition of done: (a) positive semantics on concrete
continuation cases (inclusive `>=`, scan-continues-to-satisfying-output,
other-party non-count, literal party + literal bound; bytes continuity vs
own-datum field, changed-party reject, partial-bytes reject); (b)
fail-closed (NoDatum, DatumHash, wrong declared tag, wrong declared arity,
wrong field type both variants, enrolled 8-output bound overflow with a
satisfying 9th output unreachable, script-credential outputs skipped never
read); (c) located diagnostics — 11 code+line+column assertions
(ABAS-E2262/E2270 arity at the call column, E2263 party type, E2264 tag,
E2265 arity operand, E2266 field operand, E2267 static field-range,
E2268 bound type, E2269 negative bound, E2271 bytes-equal
literal/type refusals — all at the exact operand columns). A mixed
D-A + older-CONTEXT body fails closed with the CONTEXT route's located
"unsupported REQUIRE in CONTEXT validator" diagnostic.

Serialized build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
exit 0.

Full suite: `DUNE_CACHE=enabled direnv exec . dune test -j 1` (whole
repository, background-captured, `/tmp/da-full-test.log`): 91 test
suites, **86 OK**, 5 executables reporting failures — every failing
signature is in the campaign's recorded base-failure set:

| My run | Recorded base set (`gap-closure-2026-10-03/base-test-failures.txt`) |
|---|---|
| constant provenance:6, constant provenance:7, CPS producer seams:0/1/10/11/12/13, threshold-v2:15, flagship-envelope:5, test_blaster_theorem_keywords:2 | identical rows, plus `a4g-fc05-residual:12` and `pascard-pc03-installed-api:0`, which **pass** on this lane's tree |

So: **no new failing signature**; two recorded base failures no longer
fire. Per COMMON-LAWS the pre-existing breakage is additionally
demonstrated at this lane's own base commit: a detached clean checkout of
`ac04a625e` (scratch worktree `/tmp/da-base-check`), built and tested with
`DUNE_CACHE=enabled nix develop --command bash -c 'dune build -j 1 &&
dune test -j 1 test/backend test/pascard'`, reproduces exactly the same
backend/pascard failure signatures (constant provenance:6/7, CPS producer
seams:0/1/10/11/12/13, flagship-envelope:5, threshold-v2:15; capture
`/tmp/da-base-test.log`). The `test_blaster_theorem_keywords:2` signature
was not covered by that scoped rerun (different test directory); it is
covered by the campaign's reviewer-verified base record and this lane's
diff cannot reach it (§6 item 4).

All adabasic suites pass on the lane tree, including the pre-existing
suites that exercise every route my dispatch slot sits between
(`test_va_value_predicates`, CONTEXT/FC05/FC06 residual suites, installed
API baselines).

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (recorded at start) and after (recorded after the final build):
**byte-identical**.

| Fixture | sha256 (before = after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the register's evidence-tier-1 pin) |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits (exact commands from COMMON-LAWS), before = after = the
recorded baseline (exit 1 on every route):

- `dune exec cabol -- parse …cabol` → exit 1
- `dune exec pascard -- parse …pascard` → exit 1
  (`PASC-E2001` at 2:5)
- `dune exec adabasic -- parse …abas` → exit 1
  (`family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted
  target name`)
- `dune exec karda -- check …karda` → exit 1
- `dune exec cardalog -- check …clog` → exit 1 (`CLOG-LC2-E-PARSE`)

The locked surface still rejects exactly as before; this lane adds
accepted surface only and is not the route-landing lane.

## 5. GAP-class retirement claim

- **GAP-ANALYSIS-2026-10-02 §1 class 4** — "Output-datum / continuation
  reads (354) + state threading (344) — state-machine contracts … cannot
  verify their own next state, so advancing arms key fail-closed after
  their expressible prefix": this lane retires the **adabasic half** of
  the class — an advancing arm can now state its continuation condition
  (next-state bound leg + party-continuity leg) instead of keying
  fail-closed.
- **GAP §2 register row** — `ABA-20 (adabasic)`: "no output/other-datum
  reads" — this row is now narrowed (see REGISTER PROPOSAL: amended in
  place, constructs still missing for other-datum shapes are listed
  honestly).
- **P1 backlog row** ("Output-datum reads on continuation outputs +
  datum-schema product provisioning, 354+144 gaps; state machines") — the
  read half is shipped for adabasic; the datum-schema product half remains
  lane D-S's.
- **LIMITATIONS-bullet shape unblocked**: the
  "cannot read the continuation output's datum, so the next-state field is
  unverifiable" bullet family (the vesting-ladder/escrow
  continuation-verifiability bullets in the adabasic LIMITATIONS corpus)
  is expressible; artifacts can now translate those legs faithfully
  instead of recording them fail-closed per ABA-22 rung (b).

## 6. Uncertainties / findings

1. **Lane D-S dependency (expected, non-blocking):** `src/family_datums/`
   has not landed at dispatch (verified `ls` before implementing). Per
   WO-D-A constraint 2 the lane ships raw positional Constr field reads
   with the field type declared inline by the builtin variant. When D-S
   lands, a typed-module spelling can layer on top without changing these
   forms' semantics.
2. **Lane I-* dependency (expected, non-blocking):** own-script outputs
   are not addressable — matching the running script's own credential
   needs ScriptInfo reference resolution (substrate lane I-*, not landed).
   The scan therefore keys on the datum's party (pubkey outputs "where the
   language's conventions allow" — ABA-15/16: parties are read from the
   decoded datum, never invented). A script-credential output is skipped,
   never read. Once I-* lands, an own-output spelling can compose with the
   same walker.
3. **Design alternative rejected:** a first-class value projection
   (`DIM NextDeadline AS PosixTime = CONTINUATION_DATUM_FIELD(…)`) needs a
   deterministic witness-selection semantics for the any-output scan
   (which output, when several match?) that the surface does not have;
   inventing one would not be additive-honest. Typed predicate builtins
   keep the form in REQUIRE position per the WO style constraint and match
   the V-A precedent.
4. **Base-commit cross-check:** the scratch-worktree rerun at `ac04a625e`
   required `nix develop` (direnv blocks the un-trusted `/tmp` `.envrc`;
   a PATH-only environment lacks the findlib configuration). The rerun
   reproduced the backend/pascard failure signatures on the clean base;
   the campaign's independently reviewer-verified record
   (`base-test-failures.txt`, confirmed 2026-10-03 at `1f60b1cfe`) remains
   the authoritative full base-failure set. My diff touches only
   `src/adabasic/**` and `test/adabasic/**` (git diff --stat against the
   base), so the failing suites' inputs cannot be affected by this lane.
5. **Structural advisory, not introduced silently:** compiling a D-A body
   emits the pre-existing `BE-UPLC-STRUCT-W` post-opt advisories (deep
   nesting 114 levels, 137 builtin applications) — the same advisory class
   the V-A value-predicate walks emit; artifact size remains comparable to
   the V-A legs (50,385 chars for the two-field smoke datum vs the V-A
   four-field legs). No new warning class was introduced.
6. **Pre-existing code-collision noted, not touched:** `ABAS-E2253..55`
   are used both by lane V-A (value predicates) and by the older
   redeemer-SELECT checker (`basic_check.ml`). Lane D-A avoided the
   collision entirely by allocating from `ABAS-E2262`.

## 7. REGISTER PROPOSAL

Controller applies to
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`.
Numbering continues after ABA-24.

---

**ABA-45 — Continuation output-datum reads (typed predicates in REQUIRE
position).** An advancing arm may verify its own next state through two
sanctioned typed predicates over the transaction outputs' inline datums:
`CONTINUATION_DATUM_INT_AT_LEAST(Party, Tag, Arity, Field, Bound)` and
`CONTINUATION_DATUM_BYTES_EQUAL(Party, Tag, Arity, Field, Expected)`.
`Party` is a `PaymentKeyHash` (a decoded datum field, or a 56-hex string
literal per the SIGNER_PRESENT precedent); `Tag`/`Arity`/`Field` are
non-negative integer literals declaring the continuation datum's shape
inline (`Field < Arity`, statically checked) until datum modules are
resolvable products; `Bound` is a non-negative integer literal or an
Integer/PosixTime datum field; `Expected` is a byte-typed datum field —
byte literals carry no spelling (ABA-16/FAM-2). The predicates accept iff
some output paid to `Party`'s pubkey credential carries an inline datum of
exactly the declared shape whose declared field satisfies the comparison.
The datum read on a matching output is mandatory: NoDatum, a hash-only
datum, a wrong tag or arity, or a field that fails to decode at the
declared type fails the validator (fail-closed — never a silent default,
WO-D-A constraint 3); a well-shaped unsatisfied field continues the scan;
the output walk is bounded by the approved enrolled profile (8, overflow
errors). DO (`gap-closure-2026-10-03` lane D-A exemplar,
`test/adabasic/test_da_continuation_datum.ml`):

```basic
WITH DATUM AS VestingDatum
    REQUIRE CONTINUATION_DATUM_INT_AT_LEAST(Beneficiary, 0, 2, 1, LockUntil)
    REQUIRE CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, Beneficiary)
    ACCEPT
END WITH
```

DON'T: a missing-datum default (`CONTINUATION_DATUM_*` treating an output
without an inline datum as unsatisfied-and-skipped — the read is a policy
failure), a string literal at the `Expected` position
(`CONTINUATION_DATUM_BYTES_EQUAL(Beneficiary, 0, 2, 0, "…")`), a field
index at or beyond the declared arity, or reading outputs by inventing an
own-script identity (lane I-* surface not landed).

**ABA-20 register row amendment** (row "no output/other-datum reads" in
the ABA-20 gap table): the continuation half is retired by ABA-45 —
remaining honestly in the row: non-continuation arbitrary output-datum
reads (no per-output positional addressing, no value-projection binding of
a continuation datum to a local), other-datum reads outside the
any-output pubkey scan, and datum-module-typed (non-inline-declared)
shapes until lane D-S's products land.

---
