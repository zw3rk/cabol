# AdaBasic Stage 0 R7 slice 23 — independent Astra review

**REJECT.** All 64 focused tests pass. The prior 21 malformed-shape
reproductions now refuse before reconstruction. All seven prior forged or
missing report-call projection variants refuse. Most prior effect and pattern
reproductions are corrected or retain a located obligation. However, the exact
ordinary-argument-order defect remains. Nearby complete checks still accept
false consumer proofs, lose real consumers without flow obligations, and crash
on malformed nested data. Obligation 1 remains open; obligations 2–8 remain
open. This is neither full-report nor integration acceptance.

Reviewed immutable candidate `7af4acfbf328b0152aece32809c91a5ed8a910d1` in
`/tmp/adabasic-stage0-r7-slice15-work`, based on slice 22 `e1bd65e`:
red `0a4d890`, fix `7af4acf`. The range changes the slice23 fixture,
`lib/checker.py`, `lib/virtual_hosts.py`, `lib/inventory.py`, the compiler-libs
helper source, and its four tracked build products. The candidate remained
clean and unchanged. Controller HEAD at preflight was
`97898498ba6c3c8dce5d6b71d4fad5d725f19dac`. Only this report is committed.

Authority read: supplied and on-disk global/project instructions, the locked
five-language goal, `STAGE0-WORK-ORDERS.md`, the baseline census rules in
`IMPLEMENTATION-WORK-ORDERS.md`, the Phase 8 AdaBasic fixture and checked
meaning, and the full slice22 rejection. No applicable `CONTEXT.md` was found.
Earlier physical duplicate-row acceptance is unchanged.

All semantic controls below use P for the retained accepted 167-byte legacy
AdaBasic source, and O for `"ordinary text"` (13 bytes). The evidence scripts
contain the complete source bytes. Each control is a runnable OCaml program,
exits 0, and is checked through production generation followed by a fresh
complete `check()`. Each complete check accepts and launches compiler-libs
once and AdaBasic once. No report repair supplies the consumer claim.

## P1 — effect selection still invents execution order and evaluates lazy bodies

These controls all print **13**, but their accepted reports claim that
String.length consumes P, without an unresolved-consumer-flow obligation:

```ocaml
String.length
  (try (fun _ _ -> ()) (failwith "left") (failwith "right"); O
   with Failure "left" -> P | _ -> O)

String.length
  (try ignore (failwith "left", failwith "right"); O
   with Failure "left" -> P | _ -> O)

String.length
  (try ignore [|failwith "left"; failwith "right"|]; O
   with Failure "left" -> P | _ -> O)

String.length
  (try ignore (lazy (failwith "oops")); O with Failure _ -> P)
```

The first is the unchanged slice22 reproduction. Replacing its handler with
`Failure "right" -> P` prints **167**, but the accepted report omits the P
consumer with no flow obligation. These order observations bind to the actual
OCaml 5.3.0 interpreter; the checker cannot assume an order its evidence has
not established.

`virtual_hosts.py:1047–1055` still selects the first effect from the argument
list. Lines 1171–1176 do the same for containers. Lines 1119–1128 treat generic
`expression` children as eagerly executed, which evaluates the body of `lazy`.
The new fallback to unknown at the end of `raises` does not protect generic
expression nodes already handled by this branch.

The short-circuit correction also precedes the declaration-binding check
(`virtual_hosts.py:1059–1074`). With `let (&&) a b = true`, the following
prints **167**, but its accepted report has no P consumer or flow obligation:

```ocaml
String.length
  (try ignore (false && failwith "oops"); O with Failure _ -> P)
```

The analogous shadowed `||` control with a `true` left operand has the same
failure. These are ordinary strict applications after rebinding. The existing
tests cover shadowed operators as Boolean conditions, but not this effect path.

Required correction: one compositional normal-value/exception/unknown result,
with exact AST execution roles and resolved primitive identity. Preserve an
obligation when operand order or an unsupported expression's effects are not
proved. Add paired complete-check regressions, including reversed handlers
and lazy versus eagerly evaluated bodies.

## P1 — guards and exception payloads do not use the current lexical environment

Each control below prints **13** while a complete report accepts a P consumer
with no flow obligation:

```ocaml
String.length
  (let a = true in match false with a when a -> P | _ -> O)

(* Prefix the next expression with: let msg = "oops" *)
String.length
  (let msg = "other" in
   try failwith msg with Failure "oops" -> P | _ -> O)

(* Prefix the next expression with:
   let msg = "oops"
   let f () = let msg = "other" in () *)
String.length (try failwith msg with Failure "other" -> P | _ -> O)
```

The paired guard control with outer `a = false` and scrutinee `true` prints
**167**, but the report has no P consumer and no flow obligation.

Verified causes:

- `virtual_hosts.py:950–966` evaluates the guard before installing the case
  pattern's bindings. It reads the outer `a` instead of the scrutinee binding.
- `result` builds `local_values_next`, but `raises` receives no environment.
  Its failwith path at lines 1077–1086 reads the separate outer `value_aliases`.
  Thus the inner `msg` binding does not control the raised payload.
- `literal_bindings` at lines 551–572 seeds that outer map from every earlier
  literal value-binding whose span ends before the call. It does not require
  lexical visibility. The unused function's local `msg` leaks into the map.

Required correction: pass the same declaration-keyed environment through
value evaluation, effects, pattern binding, guards, and handlers. Install case
bindings before guards. Do not seed local values from physical source order
alone. Preserve simultaneous-binding visibility while making these changes.

## P1 — exception declaration records do not establish nominal identity

The new helper emits exception declarations, but handler selection still uses
short textual names and one-step aliases. These complete-check false proofs
all print **13** and claim the P consumer without a flow obligation:

| Prefix | Expression |
| --- | --- |
| `exception Not_found` | `String.length (try raise Not_found with Stdlib.Not_found -> P \| _ -> O)` |
| `module M = struct exception Not_found end` | `String.length (try raise M.Not_found with Stdlib.Not_found -> P \| _ -> O)` |
| `exception One = Failure` followed by `exception Two = One` | `String.length (try failwith "oops" with Two _ -> O \| _ -> P)` |
| `module M = struct exception Failure of string end` | `String.length (try failwith "oops" with Failure _ -> O \| _ -> P)` |
| None | `String.length (try failwith "oops" with Failure "_" -> P \| _ -> O)` |

Two paired controls print **167**, but their accepted reports omit the P
consumer without a flow obligation: the locally declared Not_found caught by
that same local Not_found, and `exception Oops = Not_found` raised as Oops and
caught as Not_found.

`canonical_exception_name` (`virtual_hosts.py:511–512`) discards module paths.
`exception_pattern_name` (lines 514–538) finds declarations by short name and
preceding byte position, without a scope test. Fresh declarations receive
`<local:NAME>` rather than a declaration identity; aliases resolve only once.
The `raise` path (lines 1087–1094) bypasses even that limited declaration
resolution and emits the last textual path component. Thus values and patterns
do not use the same identity representation. The unused module's declaration
also changes an unrelated unqualified handler.

The last control has an independent payload defect: lines 745–748 decode the
literal string `"_"` to `_` and treat it as a wildcard. Constant values and
pattern variants must remain separate. Decoding bytes is insufficient when
the decoded value is then interpreted as pattern syntax.

Required correction: resolve raised values and handler constructors to the
same scoped declaration identity, transitively preserve alias identity, and
match typed pattern variants and byte payloads. Unresolved identity must yield
an obligation. The direct shadowed Failure and one-step alias tests now pass,
but they do not establish the general identity claim.

## P2 — nested shape validation still crashes and accepts malformed tables

The exact 21 shapes from slice22 now refuse with zero compiler-libs or AdaBasic
processes. Nearby shapes still fail:

| Mutation of an accepted concat report | Observed result |
| --- | --- |
| `typed_products = [null]` or `[42]` | AttributeError in `_wire_shape_errors`, `checker.py:386` |
| An application AST node's `detail.callee_location = null` | AttributeError at `checker.py:1424`, after compiler-libs and AdaBasic each run once |
| That callee location's `end = null` | Same late AttributeError |
| Invalid `rows[0].path = []` together with `typed_products = [null]` | Shape checker still throws after recording an earlier refusal |

The typed-product loop does not validate each row before `.get`. The AST shape
pass at `checker.py:240–264` omits `callee_location`, and complete checking
continues after the independent AST mismatch before dereferencing that field.

Other tiny full-check mutations accept malformed data with an empty error
list: `inventory.bindings = null` or `[42]`, an inventory row's `bindings =
null`, `inventory.interfaces = null`, top-level `bindings = [null]`, a binding
name changed to `[]`, `resolution_gaps = [null]`, and `counts`, `tools`, or
`replay_checks` changed to null. A program's `outcome = null` also accepts.
These observations concern schema closure; they do not claim completion of
the deferred semantic binding or typed-product census.

Every mutation repairs the report digest and clears both caches. The baseline
accepts. Stack traces and process counts are retained. Required correction:
validate each reachable variant and required nested field before graph access;
the shape validator itself must be total. Keep malformed tables distinct from
explicitly deferred semantic obligations. Do not silently accept arbitrary
shapes in retained evidence fields.

## Independently verified corrections and retained controls

- All 64 slice16–23 and virtual-host focused tests pass; `git diff --check`
  passes. The Makefile test target was not used because it rebuilds tracked
  helper products and discovers the heavyweight historical `test_r6` setup.
- All seven prior call mutations now refuse: scalar, invented and missing
  binding; invented callee kind, structural path and resolution; and added
  evidence source. Report calls have a closed field set and join these fields
  to the inventory. This confirms the reported projection correction, not a
  complete independent semantic binding proof.
- Previous nested unhandled/raising-handler tries, direct never-returning
  sequences, raising constructor/tuple/array initializers, and bad String.sub
  no longer claim the outer P consumer. The returning String.sub pair retains
  it. Preceding unknown matches and callback calls retain located obligations.
- Alias patterns, escaped/raw payload spellings, qualified Stdlib.Failure,
  the direct fresh Failure declaration, the direct exception alias, and simple
  pattern-shadow controls behave correctly. The let-bound payload and
  simultaneous-binding controls retain obligations where not proved. Unknown
  let-bound matches and unsupported earlier patterns remain unresolved.
- Direct, returned and discarded assemblies preserve their prior consumer
  behavior. Non-ASCII comments and prefixes preserve compiler byte spans.
  Split-byte separators match actual OCaml output. Invented assembly/source/
  virtual/parser/consumer projections and invalid byte arrays still refuse.
- Production generation followed by fresh complete checking accepts the tiny
  concat and no-call controls. A tiny labelled builder remains refused with
  `builder invocation chain`; no builder acceptance is claimed. Both retained
  A4G controls retain four derived rows and refuse with `missing independent
  replay`.
- An actual zero-second parser timeout does not poison the later 30-second
  parse. Mutating a returned parser result does not poison the cache. Two CLI
  processes run. Complete check valid → altered parser → identical valid is
  accept → refuse → accept.
- The retained tiny repository at `6454dda56cab3235b2dc5db52161e83f0bfa95ef`
  generates and checks with audit hooks denying every Git subprocess and every
  source-repository file open. Fresh check runs compiler-libs once and AdaBasic
  twice. This is bounded frozen-source evidence, not full obligation 6 closure.

## Commands, evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice23-astra-review-g5d5yenq/`.
It retains preflight identities/processes, scripts, raw outputs, runnable
OCaml controls, stack traces, and **452 observations**. Eleven prior scripts
were copied unchanged. Synthetic bundles have 186 paths with one nonempty
host. Source reports use production generation; adversarial full checks repair
the digest and clear both caches except the labelled cache sequence.

In the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_slice22 fixtures.test_slice23 fixtures.test_virtual_hosts -v
git diff --check e1bd65e..7af4acf
```

Both exit 0; 64 tests run in 1.811 seconds. Each script below runs sequentially
as `timeout --kill-after=5s 60 python3 -B SCRIPT.py > SCRIPT.out 2>&1`, except
`shape_trace.py`, which has a 30-second bound. All exit 0 within the bound.
Script success records observations; it does not mean the candidate passed.
The contained OCaml controls have ten-second subprocess bounds.

| Script | Observations | Results SHA-256 |
| --- | --- | --- |
| `probe.py` | 40 | `047b453dc70ba83637e7814953ad603f97f5da78db442facd8684d0ca01e4e09` |
| `semantic.py` | 38 | `a0636383ae0697486b3349ce5576ca6a2d34a4c150547c17236e1364a58d056c` |
| `projections.py` | 62 | `5cac0af4c983cf420b0cc77a25ff4258a0139b193cf78045347f604bfff50801` |
| `controls.py` | 23 | `8f4a6452cce43fead8092d5eeceba32d8f81e46e55a997b304da9bdca966773c` |
| `adjacent.py` | 18 | `b643635aa45441a41e9e161ef7a73cc64f2147c168f2402345d8c3f0a84c327f` |
| `new_flow.py` | 34 | `422bb132d3e4d1b0f1137b48d7bd8df774d97f8839a28207f7c5620443f2377f` |
| `new_projection.py` | 13 | `59de1166155dca1182037e4c5d435dab4f7d435e12de16c5e905963d83a59c32` |
| `residual.py` | 26 | `600c6555526205f925e8a2eb943c167d475eea53d35ad7435c22005253b2f1c9` |
| `nearby_flow.py` | 48 | `6d2982a8181cd89f36f16fba5a20b4d17c8aa354765860b6821857390309714c` |
| `nearby_schema.py` | 52 | `3a1e8a96a71f821a352ad252c50e967898d4196af6bc25150b9726d80ccae23f` |
| `projection_residual.py` | 14 | `aa367bbcfa17dda18ea5fc8a373bf5c953cce3c7973b681b6313440cf0bbec70` |
| `slice23_flow.py` | 52 | `9294b5b528f88ad0a6d6d6c3d2b7344503e52c37728b44c655647dc771f60c5e` |
| `slice23_schema.py` | 28 | `e39225236026c7dc92ce93790ada1537a54315a00bc20cf276cb82957a4bc76c` |
| `shape_trace.py` | 4 | `ceb76edf15816f4cfe1d38f26ef7462c60f1a96c9a671592a7995ea0f8fa370c` |

New script SHA-256 values:

- `slice23_flow.py`: `fed193d3a225787a46f6b14d794ddab38e1415d0ce63b7cef719b5d4a2bb697b`.
- `slice23_schema.py`: `2101dbe0a2bf512bf1db4c5fb8622f5c610cd3126b49cd818eae6272a03e9658`.
- `shape_trace.py`: `e961fd0e68dca9b690e4b47fde939125cec432a5b753535db5f6a425664e9790`.

Helper source SHA-256:
`6e9f91ba5a350fdabf66e69ad0937672048d6ff73dc4c8f77232affa1838f7de`.
Helper executable SHA-256:
`13ee4e2dc6f11c31734c30940f864a478544f8186bdbe8c89ccda2a9c9b1f9c0`.
Actual AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.
The tracked helper was used without rebuilding it.

No heavyweight lease was requested or used. No full generation, broad mutation
gate, Dune, corpus, or integration gate ran. The controller-reported heavy
`test_r6` timeout remains **inconclusive** and was not rerun. Earlier heavy
generation timeouts are also inconclusive. No performance cause is inferred.

## Next correction and unchanged boundaries

Replace the split textual effect/value logic with one scoped compositional
proof for the admitted AST subset. Exact declaration identity, pattern
variants, effect order and environments must reach both values and handlers.
Make unsupported cases located obligations. Complete schema validation before
reconstruction, including the validator's own loops. Freeze the corrected
candidate and rerun the paired tiny complete-check suite before fresh review
and any serialized broad gate.

The locked target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and general typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Declarations and resolved types
supply meaning; names do not. Actual CLI controls accept the legacy positive,
refuse the incomplete negative, and refuse the exact locked fixture at line 2:
`ABAS-E2101: TARGET requires a dotted target name`. This does not revise the
lock or qualify locked-language support.

All eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact reconstruction of builders, assemblies,
   generated inputs and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

The protected migration ledger was already dirty. It was never altered or
staged. Its observed SHA-256 remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
