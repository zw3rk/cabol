# T-C LANE REPORT — cabol validity upper bound + strict fences

Lane T-C, gap-closure 2026-10-03 (stage W2). Worktree `cabol-tc-gap01`,
branch `family/tc-gap01`, branch point `ac04a625e` (controller HEAD at W2
dispatch). Common laws: `work-orders/COMMON-LAWS.md`. Work order:
`work-orders/WO-T-C.md`.

## 1. Summary

**What was added.** The cabol inclusive upper-bound validity fence

```
VALIDATE TIME-RANGE IS AT OR BEFORE <operand>.
```

(`<operand>`: a LINKAGE datum field — bare or `FIELD OF RECORD` qualified —
a WORKING-STORAGE variable, or an integer literal; POSIX milliseconds), with
the WO-T-C fixed semantics: accept iff the transaction validity range's
effective inclusive upper endpoint is `<=` the bound, and **fail closed on a
non-finite upper bound** — `NegInf`/`PosInf` make the fence FALSE, realised
as the fence's own `TError` at the statement's source location. Never a
wall-clock read (none exists, CBL-19), never a sentinel integer (a sentinel
would fail OPEN).

The strict mirror `VALIDATE TIME-RANGE IS BEFORE <identifier>.` already
existed (`ValidateTimeBefore`, `src/cps/transform_validate.ml:401` at base)
and is **byte-for-byte unchanged** — its accept/reject relation and its
lowering are pinned by new tests (see §3), including its infinite-bound
corner, which rejects via a runtime `headList` error on the empty Extended
field list (fail-closed, but not the fence's own diagnostic — see §6.2).
The readable upper endpoint stays `FUNCTION TX-VALID-TO()` /
`CALL "tx-valid-to" RETURNING WS-END` (commit `3b93b07ee`, registry row
`src/cps/transform.ml` under `("tx-valid-to", tx_valid_to)`) — **reused,
not re-added, not shadowed**; a new value-level test pins its
closure-decoded semantics (strict upper `v` reads `v-1`, closed reads `v`).

**Design note (ACL).** The shared `validate_type` ADT lives in
`src/common/ast.ml`, which is outside this lane's ACL
(`src/cps/`, `src/parser/`, three test files, this report). The new spelling
therefore desugars in the parser (`src/parser/parser.mly`, new additive
production) into the new `validate-time-at-or-before` entry of the CALL
registry (`src/cps/transform.ml`), lowered by
`Transform_validate.validate_time_at_or_before_fence` (new, exported via
`src/cps/transform_validate.mli`). This reuses the registry mechanism the
W1 V-C lane used for its probes. Consequences are recorded in §6.1.

**Files touched** (all inside the ACL):

- `src/parser/parser.mly` — one additive production (desugar); no existing
  production changed; no new parser conflicts (§3, evidence e7).
- `src/cps/transform_validate.ml` — `validate_time_at_or_before_fence`
  (new function + section doc comment; moved above `transform_validate`
  so the registry adapter can call it). No existing lowering touched.
- `src/cps/transform_validate.mli` — signature export.
- `src/cps/transform.ml` — registry adapter `validate_time_at_or_before`
  (exactly one USING bound, no RETURNING; misuse raises via the Located
  channel, V-C convention) + one dispatch row.
- `test/test_call_cps.ml` — 11 value-level tests + shared harness
  (`tc_eval` compiles through the FULL pipeline and evaluates the compiled
  UPLC on hand-built V3 ScriptContexts via
  `Cabol_backend.Eval_reference.evaluate_validator_with_data`).
- `test/test_call_statement.ml` — CALL-surface parse test for the fence
  primitive.
- `test/test_features.ml` — desugar-shape test + additive-only guard that
  `IS BEFORE` keeps its `ValidateStmt (ValidateTimeBefore _)` shape.
- `lode/language-family/gap-closure-2026-10-03/lanes/TC-REPORT.md` — this
  report.

**Commits.**

- `b29a25892` gap-closure(tc): inclusive upper-bound validity fence (IS AT OR BEFORE)
- `845cb826a` gap-closure(tc): value-level tests for the IS AT OR BEFORE fence
- `acc45a6be` gap-closure(tc): fence CALL misuse refuses via the Located channel
- (this commit) lane report

## 2. Semantics table

| Surface | Argument types | Return | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `VALIDATE TIME-RANGE IS AT OR BEFORE <operand>.` (new) | integer operand, POSIX ms: LINKAGE field (bare or `F OF R` qualified), WS variable, or integer literal | statement (unit; continues on accept) | navigates `txInfo.validRange` (TxInfo field 7) → UpperBound `Bound` → `Extended`, checks the Extended constructor tag: non-`Finite` ⇒ fence FALSE (`TError` at the statement location); `Finite v` ⇒ decodes the Bound closure boolean via the shared `bound_effective_endpoint` (closed "valid through v" ⇒ effective end `v`, strict ⇒ `v-1`) and accepts iff `effectiveEnd <= bound` (`lessThanEqualsInteger`) | reject-on-malformed, no defaults: non-integer literal bound refused at compile time (`Located`, statement's file:line:col); missing bound = located parse error; non-finite (NegInf/PosInf) upper bound = fail-closed reject via the fence's own error term |
| `VALIDATE TIME-RANGE IS BEFORE <identifier>.` (pre-existing; pinned unchanged by this lane) | identifier | statement | unchanged `ValidateTimeBefore`: `effectiveEnd < bound` (`lessThanInteger`), same closure arithmetic | non-finite upper bound: runtime `headList` error on the empty Extended field list — the tx still REJECTS (fail-closed) but the diagnostic is the unlocated runtime error, not the fence's own (§6.2) |
| `FUNCTION TX-VALID-TO()` / `CALL "tx-valid-to" RETURNING WS-END.` (pre-existing, commit `3b93b07ee`; reused, not re-added or shadowed) | none | the effective inclusive upper endpoint as an integer (strict upper `v` ⇒ `v-1`, closed ⇒ `v`) | `Transform_v3_helpers.valid_to_lookup` (unchanged) | runtime error on non-finite bounds (unchanged); caller is expected to enforce Finite bounds at the wallet layer (doc comment at base) |

Bounds are POSIX ms throughout; a closed upper bound `t` means "valid
through `t`". Both fences read the same closure-decoded effective endpoint,
so `IS BEFORE t` ≡ `IS AT OR BEFORE (t-1)` on every input — the two-tick
equivalence the boundary tests pin.

## 3. Test evidence

All builds/tests serialized per the host-load law (`DUNE_CACHE=enabled`,
`-j 1`). Commands actually run in this lane, with tails:

**e1. Full serialized build**

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1
(no output; exit 0)
```

**e2. Full test suite**

```
$ DUNE_CACHE=enabled direnv exec . dune test -j 1     # full tree
... (many suites) ...
Ran: 26 tests in: 6.39 seconds.
OK
.
Ran: 1 tests in: 6.48 seconds.
OK
(exit code 0 — the whole tree green, including the 3 ACL suites)
```

**e3. ACL suites, individually**

```
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_call_cps.exe -j 1
Ran: 153 tests in: 0.67 seconds.          # 11 new tc_* tests included
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_features.exe -j 1
Ran: 20 tests in: 0.15 seconds.           # 2 new parse-shape tests included
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_call_statement.exe -j 1
Ran: 5 tests in: 0.12 seconds.            # 1 new CALL-surface test included
(no FAILED lines in any run)
```

The 11 new value-level tests in `test_call_cps.ml` (full pipeline
parse → CPS → backend, evaluated on hand-built ScriptContexts with the
Interval spliced into `txInfo` field 7):

- `test_tc_at_or_before_boundary_ticks` — closed upper bounds t-1/t/t+1
  (accept/accept/reject) and strict upper bounds v=t/t+1/t+2
  (accept/accept/reject; effective ends 999/1000/1001) against WS bound
  1000.
- `test_tc_strict_vs_inclusive_one_tick` — identical contexts, one-tick
  discrimination: closed bound == t ⇒ inclusive accepts, strict rejects;
  strict bound with effective end == t ⇒ same split.
- `test_tc_infinite_upper_bound_fail_closed` — PosInf and NegInf upper
  bounds yield the fence's OWN error term (`"error term"` after codegen
  strips the message); this assertion witnesses the Extended-tag gate — a
  gate-free lowering would crash with `"headList: empty list"` instead.
- `test_tc_strict_fence_infinite_corner_fail_closed` — the pre-existing
  strict fence rejects on PosInf/NegInf (fail-closed property pinned;
  current diagnostic is the runtime headList error, §6.2).
- `test_tc_literal_bound_fence` — integer-literal bound ticks.
- `test_tc_fence_cps_shape` — inclusive lowers to `lessThanEqualsInteger`
  (≥1; `bound_effective_endpoint` duplicates its continuation into the
  strict/closed branches) with no `lessThanInteger`; the untouched strict
  fence keeps `lessThanInteger` with no `lessThanEqualsInteger`.
- `test_tc_fence_reject_is_located` — the fence's `TError` is wrapped in
  `TLocated` carrying the fence statement's exact file:line:col
  (asserted line = statement line, col = 8, filename = the parsed file).
- `test_tc_malformed_bound_located` — a string-literal bound refuses at
  compile time with the `Located` diagnostic at the statement.
- `test_tc_missing_bound_parse_error` — `... IS AT OR BEFORE.` is a
  located parse error on the statement's line.
- `test_tc_call_misuse_located` — direct `CALL "validate-time-at-or-before"`
  misuse (no USING / plus RETURNING) refuses with the Located diagnostic.
- `test_tc_valid_to_readable_endpoint` — `FUNCTION TX-VALID-TO()` moves
  the closure-decoded endpoint: strict upper 1001 reads 1000 (accept at
  limit 1000), strict 1002 reads 1001 (reject), closed 1000 reads 1000
  (accept).

**e4. CLI probe** (`/tmp` scratch contract with the new spelling)

```
$ ./_build/default/src/cabol.exe compile -I copybooks -o fence.uplc fence.cabol
CPS optimizations: 1 substitutions
Wrote fence.uplc
```

**e5. Golden UPLC corpus gate — PRE-EXISTING RED AT BASE, zero delta from
this lane**

```
$ DUNE_CACHE=enabled direnv exec . make test-golden-uplc
FAIL always_accept - UPLC differs from golden        # aborts at first mismatch (pipefail)
```

Demonstrated pre-existing at the branch base `ac04a625e` (worktree
detached, same binary pipeline): enumerating the whole corpus manually,

```
base:      total=96  fails=96   (ALL sourced goldens stale at base)
T-C branch: total=96  fails=96   — fail sets IDENTICAL, name for name
```

and, decisively, **the compiled outputs themselves are byte-identical
between base and this branch for all 96 sourced goldens**
(`diff base-output branch-output` → 96 identical, 0 differing). The golden
corpus is stale against the post-W1-merge tree and its regeneration
(`make update-golden-uplc` → writes `test/golden/`) is outside this lane's
ACL — a controller step. This lane changes no existing program's
compilation.

**e6. IS BEFORE clean-decode experiment (not committed)** — temporarily
rewiring `ValidateTimeBefore` through the clean Extended-tag fence and
recompiling `test/contracts/time_validation_test.cabol` changes
`test/golden/time_validation_test.uplc` by a 1040-line diff (recorded to
/tmp during the lane; reverted). This is why the strict fence's
infinite-corner cleanup cannot land inside this lane's ACL (§6.2).

**e7. No new parser conflicts**

```
$ menhir --explain parser.mly        # at base ac04a625e, standalone
conflicts: 11, token profile: 11 x "Token involved: NOT"
$ _build/default/src/parser/parser.conflicts   # with the T-C grammar
conflicts: 11, token profile: 11 x "Token involved: NOT"   (state numbering only differs)
```

(The committed `src/parser/parser.conflicts` was already stale before this
lane — it still lists an RPAREN conflict absent from the current grammar;
not touched, see §6.5.)

**e8. Fixture pin check** — see §4.

## 4. Fixture pin check

Before the work and after the final commit — digests byte-identical
(`diff` of the two captures: empty), all five route exits 1 before AND
after (the pre-lock route rejections, unchanged — this lane is not the
route-landing lane):

```
$ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol    (matches the CBL LOCK pin in sections/cabol.md)
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Route exits (identical before/after):

```
cabol    -- parse …cabol    -> exit 1   (CABOL-SYNTAX-ERROR …:10:36, Unknown keyword '0' — HARNESS baseline)
pascard  -- parse …pascard -> exit 1
adabasic -- parse …abas    -> exit 1
karda    -- check …karda   -> exit 1
cardalog -- check …clog    -> exit 1
```

## 5. GAP-class retirement claim

Census (`census-stage0.json`): `validity-upper-bound` — cabol **9**
limitation-bullet hits; `strict-upper-infinite-fences` — cabol **33** hits.

**Narrows both classes** (full retirement requires the corpus re-translation
round, which is controller/corpus-lane work — this lane lands the surface
the bullets say is missing):

- The recurring bullet shape "no validity upper-bound spelling on the
  locked surface" (e.g. CU-005 `LIMITATIONS.md`:11,45,80 "valid_before …
  unexpressible: no validity upper-bound spelling"; CU-111 :12,42
  "RequireBefore … inexpressible: no locked or pre-lock relation exposes
  the validity upper bound"; CU-112 :52 "the always-true +infinity
  upper-bound containment is not expressible") becomes expressible: strict
  via the now-pinned `IS BEFORE` (vodka `valid_before` mirror per
  CBL-27), inclusive via the new `IS AT OR BEFORE` (opshin
  `contains`-style inclusive upper leg), both with the fail-closed
  infinite-bound law the CU-112 interval-corner bullets itemise
  (CU-111 :27 "NegInf upper accepts in the source and rejects here;
  PosInf upper matches (both reject)" — the new inclusive fence now
  rejects BOTH infinite corners explicitly).
- The `strict-upper-infinite-fences` bullets' fail-open/fail-closed
  corner analysis gets a sanctioned, tested fence family whose infinite
  behaviour is FALSE-by-construction rather than crash-by-accident
  (inclusive) or crash (strict, documented).
- Unblocked LIMITATIONS shape: "valid_before/valid_before_or_at rendered
  with `VALIDATE TIME-RANGE IS [AT OR] BEFORE <bound>` (CBL-52);
  net acceptance relation exact on finite closed/strict upper windows;
  non-finite upper bounds reject (fail-closed)".
- Still pending-route (NOT this lane): the locked qualified verb header
  `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS …` (LOCK:50-51) —
  this lane's fence takes a plain operand (qualified datum fields
  included), but the qualified VALIDATE subject syntax remains a locked
  form rejected by the pre-lock route.

## 6. Uncertainties / findings

1. **AST desugar (ACL-driven design).** A native
   `ValidateTimeAtOrBefore` constructor would belong in
   `src/common/ast.ml` (+ exhaustive matches in `src/common/ast_pp.ml`,
   `src/lsp/lsp_utils.ml`) — all outside this lane's ACL. The landed
   desugar keeps the surface spelling and semantics; consequences: (a)
   `ast_pp` renders the parsed node as `CALL "validate-time-at-or-before"`
   (no existing program affected; roundtrip tests green); (b) under a
   MIDNIGHT target the new spelling refuses at CPS time with the
   registry's Located "takes exactly one USING bound" diagnostic rather
   than a validate-specific message (it parsed nowhere before, so
   additive-only holds); (c) the direct CALL spelling of the primitive is
   additional accepted surface (same pattern the V-C lane's probes set).
   If the controller prefers a native constructor, the migration is:
   add the constructor + the two match arms, repoint the parser production
   — the lowering (`validate_time_at_or_before_fence`) moves unchanged.

2. **Strict fence's infinite corner (documented, not "fixed").**
   `ValidateTimeBefore` on a NegInf/PosInf upper bound crashes at the
   `headList` of the empty Extended field list — fail-closed (the tx
   rejects) but not the fence's own located diagnostic. The clean decode
   (Extended-tag gate, as the new fence does) was implemented and
   demonstrated (§3 e6): it changes `test/golden/time_validation_test.uplc`
   (1040-line diff), and `test/golden/` is outside the lane ACL — the
   gate `make test-golden-uplc` is the H6 corpus check and must stay
   green-on-unchanged, which it cannot be at this branch point anyway
   (e5: all 96 sourced goldens stale at base). **Controller follow-up**:
   land the tag-gate rewire of `ValidateTimeBefore` together with the
   overdue golden regeneration; the new fence's lowering is the template
   and the fail-closed property is already test-pinned either way.

3. **Lower-bound infinite corner (out of lane scope).** `ValidateTimeAfter`
   (`IS AFTER`) has the same headList-crash shape on a NegInf LOWER bound.
   WO-T-C scopes this lane to the upper-bound corner ("the
   infinite-upper-bound corner"); the mirror cleanup belongs with the same
   controller golden-regeneration pass as §6.2.

4. **No golden for the new form.** COMMON-LAWS asks for goldens of new
   forms "regenerated mechanically"; `test/golden/` is outside the ACL, so
   no golden was added. The compiled probe (§3 e4) is quoted here as the
   reference output; adding `tc` goldens is part of the controller's
   golden pass. In their place the lane's value-level guarantee is the
   full-pipeline eval suite (§3 e3), which is stronger than a byte golden
   for semantics.

5. **Committed menhir artifacts stale before this lane.**
   `src/parser/parser.conflicts` (and `parser.automaton`) in the tree
   predate the current grammar (they list an RPAREN conflict the grammar
   no longer has). Not touched (not needed for any gate; outside the
   spirit of an additive lane to re-promote generated artifacts). The
   lane's conflict evidence (§3 e7) compares freshly generated conflicts
   at base vs with the change: identical 11 × NOT profile.

6. **The `bound_effective_endpoint` duplication.** The closure-branch
   helper duplicates its comparison continuation into the strict/closed
   branches (so the inclusive fence emits two `lessThanEqualsInteger`
   sites, exactly as the existing `IS AFTER`/`IS BEFORE` fences emit two
   `lessThanInteger` sites). That is the established shape of this
   machinery; not a correctness concern, noted for size review.

## 7. REGISTER PROPOSAL

*(controller applies; register file untouched by this lane per COMMON-LAWS)*

**Amendment to CBL-18** (append to the rule text):

> Upper-bound fences mirror the lower-bound pair: `VALIDATE TIME-RANGE IS
> BEFORE` is the strict reading (vodka `valid_before`: effective upper end
> `< t`), `VALIDATE TIME-RANGE IS AT OR BEFORE` the inclusive reading
> (effective upper end `<= t`); see CBL-52 for the finite-bound law.

**New rule CBL-52 — Validity upper-bound fences and the finite-bound law.**

> **CBL-52 — Upper-bound fences are `IS BEFORE` (strict) and
> `IS AT OR BEFORE` (inclusive); they are FALSE on a non-finite upper
> bound.** The upper fence reads the transaction validity range's
> effective inclusive upper endpoint — a closed upper bound `v` counts as
> "valid through v" (endpoint `v`), a strict upper bound `v` as endpoint
> `v-1` — and compares it against a POSIX-ms bound operand: `IS BEFORE t`
> accepts iff `endpoint < t` (the vodka `valid_before` mirror, per
> CBL-27's helper-pinned strictness), `IS AT OR BEFORE t` accepts iff
> `endpoint <= t`. A fence demanding a finite upper bound is FALSE when
> the interval's upper bound is `NegInf`/`PosInf` — fail-closed, never a
> wall clock (CBL-19), never a sentinel integer. The endpoint also stays
> readable as a value via `FUNCTION TX-VALID-TO()` /
> `CALL "tx-valid-to" RETURNING WS-END` (closure-decoded).
>
> DO (strict, vodka-templated units — CU-005/CU-112 valid_before shape):
>
> ```cobol
> VALIDATE TIME-RANGE IS BEFORE EXPIRY OF VESTING-DATUM.
> ```
>
> DO (inclusive — opshin `contains`-style upper leg, WS bound):
>
> ```cobol
> VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY.
> ```
>
> DON'T: approximate an upper fence with the lower-bound readings
> (`IS AFTER`/`IS AT OR AFTER` read the range's START, CBL-27 — a
> one-tick-to-infinite fail-open swap); DON'T test the fence's direction
> by hand-rolling `FUNCTION TX-VALID-TO() < t` arithmetic — the bare
> lookup errors (rather than reading FALSE) on infinite bounds, while the
> fence spellings own the fail-closed decode; DON'T spell the strict
> reading as `IS AT OR BEFORE` (or vice versa) — the helper's pinned
> strictness chooses the spelling, never the translator's convenience.

**CBL-25/CBL-26 annotation** (the gap-law lists stay, with this row
narrowed):

> Row narrowed 2026-10-04 (lane T-C): the validity upper bound is no
> longer a CBL-25 gap — `IS BEFORE` / `IS AT OR BEFORE` (CBL-52) express
> the strict/inclusive upper fences with fail-closed infinite handling.
> The locked qualified subject form (`VALIDATE TIME-RANGE OF TX-INFO OF
> SCRIPT-CONTEXT IS …`, LOCK:50-51) remains pending-route.
