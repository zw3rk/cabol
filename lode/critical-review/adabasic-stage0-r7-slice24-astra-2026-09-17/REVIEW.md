# AdaBasic Stage 0 R7 slice 24 — independent Astra review

**REJECT.** All 70 focused tests pass. The prior argument-order proofs now
retain obligations, the directly tested scope/exception cases improve, and
the exact typed-product and callee-location crashes now refuse before graph
reconstruction. However, valid nested handlers now crash generation, valid
parameter/open records fail the new schema check, and adjacent complete checks
still accept false consumer proofs or omit real consumers without obligations.
Malformed nested evidence still crashes after compiler-libs runs. Obligation 1
remains open; obligations 2–8 remain open. This is neither full-report nor
integration acceptance.

Reviewed immutable candidate `50c786bf5c1de9b20880aa106d5448975c562449` in
`/tmp/adabasic-stage0-r7-slice15-work`, based on slice23 `7af4acf`:
red `eb5023d`, implementation `ec04913`, complete-check tests `50c786b`.
The range changes `fixtures/test_slice24.py`, `lib/checker.py`, and
`lib/virtual_hosts.py`. The candidate remained clean and unchanged. Controller
HEAD at preflight was `a2dbd9cf0cf1b01efac94e0c2b51be903d98b52f`.
Only this report is committed.

Authority read: supplied/on-disk agent instructions, the locked five-language
goal, Stage 0 work orders, baseline census rules in the implementation work
orders, the Phase 8 AdaBasic locked block and checked meaning, and the complete
slice23 rejection. No applicable `CONTEXT.md` was found. Earlier physical
source/duplicate-row acceptance is unchanged.

The semantic controls below use P for the retained accepted **167-byte**
legacy AdaBasic program and O for `"ordinary text"` (**13 bytes**). Evidence
scripts retain the complete source bytes. All cited OCaml controls run on
OCaml 5.3.0 and exit 0. Except where a generation crash or schema refusal is
explicitly reported, production generation followed by a fresh complete
`check()` accepts, launching compiler-libs once and AdaBasic once. The false
consumer proofs receive no unresolved-consumer-flow obligation. Reports are
not repaired to supply their consumer claims.

## P1 — new nested-handler crash and valid-report schema refusals

Both runnable controls crash **production generation**:

```ocaml
String.length ((try failwith "oops" with _ -> ()); P)

try String.length
  ((try failwith "oops" with _ -> failwith "again"); P)
with _ -> 13
```

Their actual results are 167 and 13 respectively. `raises` initializes
`handler_values` and `handler_bools` only inside `if guard_id is not None`
(`virtual_hosts.py:1316–1328`) but always passes them to the handler body
at line 1333. The resulting `UnboundLocalError` also interrupts the unchanged
slice23 `nearby_flow.py` at its previously passing raising-handler control.
Adding `when true` to the returning handler avoids the crash, and that paired
control generates and checks successfully.

Independently, these authentic source prefixes make an otherwise direct
`String.length P` report fail before reconstruction:

| Prefix | Refusal |
| --- | --- |
| `let id x = x` | `binding row 1 node_id` |
| `let f x y = x` | Missing `node_id` on both parameter rows |
| `open List` | `inventory opened_modules row shape` |

The paired `let f () = ()` and `module M = struct end` prefixes accept. The
parameter emitter in `inventory.py:178–182` does not emit `node_id`, whereas
`checker.py:333–342` now requires it on every top-level binding. The generated
`opened_modules` table contains strings, whereas the new generic loop at
`checker.py:136–144` requires mapping rows. This also changes the earlier
shadowed-operator, callback, builder, and A4G full checks: they now stop at
schema refusal rather than reach their previous semantic checks. The focused
slice24 operator tests inspect extraction only and miss this regression.

Required correction: initialize handler environments independently of guard
presence. Define and validate the actual variants emitted by the producer,
including parameters and module names. Add paired **complete** generation/check
regressions before claiming those evidence paths preserved.

## P1 — generic AST handling still invents execution

These complete checks falsely claim the P consumer while actual OCaml prints
13:

```ocaml
String.length
  (try ignore ((lazy (failwith "oops"))); O with _ -> P)

try String.length (assert false; P) with _ -> 13
```

The otherwise identical single-parenthesis `ignore (lazy ...)` control
correctly has no P edge. The `assert true` control prints 167 and correctly
has the edge. Thus source punctuation changes the proof of the same lazy
allocation, and a known nonreturning assertion is treated as returning.

`virtual_hosts.py:1243` identifies lazy allocation with
`^\(?\s*lazy\b`, which recognizes at most one leading parenthesis. The fallback
at lines 1247–1252 eagerly walks generic expression children. The compiler
helper classifies both lazy and assert nodes as generic `expression` nodes;
their children do not by themselves establish execution or normal return.
The value path has the same textual lazy classification at line 1121.

Required correction: emit and consume exact AST variants and execution roles.
Unsupported effects must remain obligations. Do not classify these constructs
from source-prefix regular expressions. Preserve the now-correct ordinary
argument/tuple/array order obligations and shadowed strict-operator effects.

## P1 — exception identities still fall back to short names

Each prefix/expression pair below prints 13 but accepts a P consumer:

| Prefix | Expression |
| --- | --- |
| `module M = struct module N = struct exception Not_found end end` | `String.length (try raise M.N.Not_found with Stdlib.Not_found -> P \| _ -> O)` |
| `module M = struct exception Not_found end` then `module N = M` | `String.length (try raise N.Not_found with Stdlib.Not_found -> P \| _ -> O)` |
| `module Stdlib = struct exception Not_found end` | `String.length (try raise Not_found with Stdlib.Not_found -> P \| _ -> O)` |

The paired alias control catching `N.Not_found` as `M.Not_found` prints 167,
but its accepted report omits the consumer without an obligation. Catching
`M.N.Not_found` as itself succeeds, but that does not distinguish its identity
from the incorrect fallback.

`module_qualifier` (`virtual_hosts.py:523–540`) keeps only the nearest module
name, not a resolved module path. `exception_identity_for_name` unconditionally
trusts the `Stdlib.` prefix at lines 546–547 and falls back to `stdlib:BASE`
for recognized short names at lines 578–579 even when an unresolved qualified
path was supplied. Module aliases and module shadowing therefore still
manufacture nominal identity. Direct local declarations, one-module qualified
declarations, and the simple transitive exception aliases from slice23 now
work; these adjacent cases show that the general identity claim remains open.

There is a second representation mismatch in the same effect channel:
`String.sub` raises `("Invalid_argument", "")` at lines 1235–1237, while
patterns now resolve to `stdlib:Invalid_argument`. Thus:

```ocaml
String.length
  (try ignore (String.sub "" 0 1); O
   with Invalid_argument _ -> O | _ -> P)
```

prints 13 but accepts a P edge. Changing the first handler to P and the
fallback to O prints 167 but loses the consumer without an obligation.
The valid `String.sub "x" 0 1` control correctly returns O.

Required correction: resolve constructors, module aliases, builtins, and
patterns to one declaration identity. Unknown identity is an obligation,
not a mismatch or a guessed Stdlib constructor. All primitive effects must use
that same representation.

## P1 — payload environments still use source order and stale bindings

These prefixes followed by
`String.length (try failwith msg with Failure "other" -> P | _ -> O)`
print 13 but accept a P consumer:

```ocaml
let msg = "oops"
module M = struct let msg = "other" end
```

```ocaml
let msg = "oops"
let ignored = let msg = "other" in ()
```

A sibling `if false then let msg = "other" in () else ()` also leaks the
unexecuted local payload. The reversed literals in the second prefix produce
167 but lose the P consumer without an obligation.

A distinct shadowing control also accepts a false proof:

```ocaml
let msg = "oops"
let msg = String.sub "other" 0 5
let n = String.length
  (try failwith msg with Failure "oops" -> P | _ -> O)
```

Actual OCaml prints 13. Changing the handler literal to `"other"` prints 167,
but the accepted report loses the edge. `literal_bindings`
(`virtual_hosts.py:599–644`) excludes function ancestors but still admits
bindings from earlier sibling expressions/modules. It also updates the map
only for constant RHS values, so a later nonconstant binding never invalidates
an older literal with the same spelling. Its keys remain textual names.

The direct inner-let and unused-function examples from slice23 are fixed.
They are not evidence of a lexical environment for every admitted case.
Required correction: carry one declaration-keyed environment through values,
effects, bindings, guards, and handlers. Do not seed it from physical source
order. Unknown new bindings must shadow stale known values.

## P1 — empty and byte payload patterns still lose exact matches

Both complete checks below print 13 and accept a P consumer:

```ocaml
String.length (try failwith "" with Failure "" -> O | _ -> P)
String.length (try failwith "\255" with Failure "\255" -> O | _ -> P)
```

Swapping P/O prints 167 but loses the consumer without an obligation. The
literal `"_"` versus wildcard correction from slice23 works, as does the
nonempty ASCII payload control.

`pattern_literal` returns an empty string, but line 820 uses
`pattern_literal(...) or pattern_shape(...)`, replacing that valid value with
its source spelling. For non-UTF-8 payloads, the raised value is decoded with
replacement (`virtual_hosts.py:1200`), while patterns still fall back to source
literal decoding: the helper's pattern nodes carry binding names, not constant
bytes (`bin/ast_inventory.ml:95–101`). These are different representations of
the same OCaml byte string.

Required correction: represent literal patterns as their AST variants and
exact bytes, including empty and non-UTF-8 strings. Keep absence separate from
an empty payload. Do not decode exact byte identity through replacement text.

## P2 — nested schema validation is still incomplete

The previous `[null]`/`[42]` typed-product rows, null callee location/end, and
combined early-error/product mutation now refuse with **zero** compiler-libs
or AdaBasic subprocesses. The retained preceding malformed-shape and call
projection controls continue to refuse.

Nearby mutations of accepted tiny reports still crash:

| Mutation | Result |
| --- | --- |
| Earlier literal value-binding AST `detail.bindings = null` or `42` | `TypeError` at `virtual_hosts.py:642`, after one compiler-libs process |
| Exception row `inventory.bindings[0].node_id = []` in a JSON-round-tripped report | `TypeError: unhashable type: 'list'` at `virtual_hosts.py:512`, after one compiler-libs process |

Both baselines accept. These failures occur during `check()` reconstruction,
before an AdaBasic process. The AST comparison has already run, but the checker
continues to graph access. `ast_node` does not validate the binding-name
variant, and inventory binding rows do not receive the top-level binding
field checks. JSON round-tripping is important: production dictionaries share
some row objects; real JSON does not. The round-tripped control changes only
the inventory row, so the top-level check cannot accidentally catch it.

Complete checks also accept these malformed retained fields with no errors:

- inventory row `bindings = null` or `[42]`;
- inventory binding `name = []`, `scope_end = []`, or `location = 42`;
- top-level binding `location = null` or `declared_at = []`;
- `counts.program_instances = []`, `tools.ast_parser = []`,
  `tools.sha256 = null`, or `tools.sha256["lib/checker.py"] = []`;
- `replay_checks.all = [null]`, `scope.ledger_used = [null]`,
  `determinism.execution_receipts_external = [null]`, or
  `programs[0].outcome.parse = []`.

Every mutation repairs the digest and clears both caches. The schema pass
must validate every reachable variant and nested field before reconstruction.
This does not claim closure of the deferred semantic binding or typed-product
census. Deferred meaning does not authorize arbitrary wire types.

## Preserved evidence and limits

- **70/70** slice16–24 and virtual-host focused tests pass in 0.796 seconds.
  `git diff --check 7af4acf..50c786b` passes. The Makefile test target was not
  used because it rebuilds tracked helper products and discovers the giant
  historical `test_r6` setup.
- Ordinary argument, tuple, and array competing effects now retain located
  obligations for both argument-order outcomes. Guard case bindings precede
  guard evaluation in the direct paired controls. Direct local/qualified
  exceptions, simple exception aliases, stale unused-function payloads, and
  literal-underscore controls improve as described above.
- Direct nonreturning sequences, raising tuple/array/constructor initializers,
  and bad `String.sub` initializers still avoid claiming a returning consumer.
  The corresponding returning controls retain it. Unsupported preceding
  matches and dynamic callees retain obligations. The callback extraction
  retains its obligation, but complete checking now refuses its parameter
  schema; do not report that as preserved complete-check acceptance.
- Direct/returned/discarded assembly controls, byte spans through non-ASCII
  prefixes/comments, split-byte separators, forged source/virtual/parser/
  consumer projections, and report-call projection refusals retain evidence.
- Tiny concat and no-call generation/check controls accept. Builder and both
  four-row A4G transform controls remain unaccepted, now stopping earlier at
  parameter schema errors. The earlier `builder invocation chain` and
  `missing independent replay` findings are preserved, not resolved.
- Actual zero-second parser timeout followed by a 30-second parse still yields
  timeout then accepted, with two CLI processes. Mutating a returned parser
  result does not poison the cache. Complete check valid → altered parser →
  identical valid remains accept → refuse → accept.
- The retained tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` still generates/checks with audit
  hooks denying **every Git subprocess** and **every source-repository file
  open**. Fresh check runs compiler-libs once and AdaBasic twice. This is
  bounded frozen-source evidence, not full obligation 6 acceptance.
- The actual CLI accepts the retained legacy positive, refuses the incomplete
  negative, and refuses the exact locked fixture at line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. The lock remains ordinary
  `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Names do not supply meaning.

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice24-astra-review-zjen4yue/`.
It retains preflight identities/worktrees/processes, fourteen unchanged prior
scripts, raw outputs, runnable controls, stack traces, and **567 observations**
in the result files below. Synthetic bundles contain 186 paths with one
nonempty host. Prior evidence remains in its original directory. An initial
new-runner split error and its duplicate observations were retained separately
as `slice24_flow-harness-initial*`; they are excluded from the 567 count.
The corrected runner preserves every remaining prior flow case after the
candidate's nested-handler crash.

Exact focused command, run in the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_slice22 fixtures.test_slice23 fixtures.test_slice24 \
  fixtures.test_virtual_hosts -v
git diff --check 7af4acf..50c786b
```

Each evidence script ran sequentially as
`timeout --kill-after=5s 60 python3 -B SCRIPT.py > SCRIPT.out 2>&1`.
The fourteen-script driver also had a 900-second outer bound. All scripts exit
0 except unchanged `nearby_flow.py`, which exits 1 on the verified candidate
crash. OCaml subprocesses have ten-second bounds. Exit 0 records observations;
it is not candidate acceptance.

| Script | Observations | Results SHA-256 |
| --- | --- | --- |
| `probe.py` | 40 | `ff02e31368c1dc822fe8753f027fb936dd84f0d78c6b1311234614e18403f6cc` |
| `semantic.py` | 38 | `896e88719bfbabae534b4d567d0d6a898e331de7b6eda57f8a2198833687fea1` |
| `projections.py` | 62 | `5cac0af4c983cf420b0cc77a25ff4258a0139b193cf78045347f604bfff50801` |
| `controls.py` | 23 | `95d009e1d5bb898333aeff20112a53fa1712b7ca3d470e4969b5757e360f3176` |
| `adjacent.py` | 18 | `1b29e351f5a3ad71dd871a9d999c52c60900bee5bc4ac3f3231b790181f51118` |
| `new_flow.py` | 34 | `fd86aeb332e0e7916ccdc8d9c54434156f86755b6f701a226d4c1b5afdf68fad` |
| `new_projection.py` | 13 | `59de1166155dca1182037e4c5d435dab4f7d435e12de16c5e905963d83a59c32` |
| `residual.py` | 26 | `600c6555526205f925e8a2eb943c167d475eea53d35ad7435c22005253b2f1c9` |
| `nearby_flow.py` | 20 | `3287de46fd72d131dac56a50bd2199ea0921988e107c9fd72ed541c4ae73b255` |
| `nearby_schema.py` | 52 | `1d0f882afd1a58de45eff9c0f7c163d3edf6a8a7812e12fb1cbbdc167a1d0f4e` |
| `projection_residual.py` | 14 | `5931c11d6910a0492013f1a4bb5f91e5b9fd002f81836e808dd0e19ce9b6b978` |
| `slice23_flow.py` | 52 | `68e06f0cd332f96a68e9e39c5b10978f305c28b36f64a643f2ee094b476a1b3d` |
| `slice23_schema.py` | 28 | `d91cb50ba562c0771a4744d8b14c1cfc799f6a145584fcc32e110db50eb72eb7` |
| `shape_trace.py` | 4 | `2fe909188204564d1448401188e99c7aac71e50ab520b417bbdfb4a020fb252d` |
| `slice24_flow.py` | 77 | `5cd5f63252999994f80166c486b644391d3832ad57a343a41ccfabc084492110` |
| `slice24_schema.py` | 27 | `d3a01cda8602f55a9b64080dd1e1ab13af5cb34d65aa8a0253f6d5d6880c9157` |
| `slice24_residual.py` | 24 | `4752a0e76b98ce650cf0cb652a397103699af3b90673cc5b1266f795c590e536` |
| `slice24_wire.py` | 15 | `0c35f196904465d1652f59d2cff59275d46f78eb589098e426b2232d6a2c1a90` |

New script SHA-256 values:

- `slice24_flow.py`: `b3f2d607715732cbb2b93d82e8e3786aff0d8550b57e980683a7a98308221ccf`.
- `slice24_schema.py`: `77b0a64a811b76426f760d9ed0c3cf285e86350351a2a7da498419db87e8141b`.
- `slice24_residual.py`: `8ecee97ed520c32bdfeed960e64607bedb5e03e1bdc98517905b1dbd677e4ef6`.
- `slice24_wire.py`: `b23eca1b96b9ce11d258038c9cb2db8a05e2d31928178747d978cea8dd0a97e7`.

Helper source SHA-256:
`6e9f91ba5a350fdabf66e69ad0937672048d6ff73dc4c8f77232affa1838f7de`.
Helper executable SHA-256:
`13ee4e2dc6f11c31734c30940f864a478544f8186bdbe8c89ccda2a9c9b1f9c0`.
AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.
The tracked helper was used without rebuilding.

No heavyweight lease was requested or used. No full generation, giant
`test_r6`, broad mutation gate, Dune, corpus, or integration gate ran.
Earlier full-generation and controller-reported `test_r6` timeouts remain
**inconclusive**. No performance cause is inferred.

## Next correction and unchanged obligations

The requested unified scoped normal-value/effect analysis is not delivered:
`result` and `raises` still maintain separate selection logic and environment
handling, with source-text fallbacks. Replace those paths with one compositional
result for the admitted AST variants; preserve unknowns as located obligations.
Use exact declaration identities and byte payloads throughout. First restore
valid generation/checking and make schema validation total over genuine wire
variants. Freeze the correction and rerun these paired tiny complete checks
before fresh review and any serialized broad gate.

All eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact reconstruction of builders, assemblies,
   generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

The protected migration ledger was already dirty. It was never altered or
staged. Its SHA-256 remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
