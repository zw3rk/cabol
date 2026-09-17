# AdaBasic Stage 0 R7 slice 21 — independent Astra review

**REJECT.** All 50 focused tests pass. The slice 20 assembly, producer and parser
projection mutations now refuse, including consumers and assemblies without a
virtual row. Direct assembly consumers and comments within the operation are
corrected. Full checking still accepts false consumer edges from textual control
flow, forged program construction facts, and invented assembly relations on
literals. Malformed report shapes still crash. Obligation 1 remains open;
obligations 2–8 remain open. This is neither full-report nor integration acceptance.

Reviewed immutable candidate `1c3f364f3acf734fff4dff3868488c3b34bf835b` in
`/tmp/adabasic-stage0-r7-slice15-work`, against slice 20 `9200aae`:
red `56234bf`, implementation `1c3f364`. The range changes only
`fixtures/test_slice21.py`, `lib/checker.py`, and `lib/virtual_hosts.py`.
The candidate remained clean and unchanged. Controller HEAD at preflight was
`69cfe34c0bb9b300783953261fa79b012192e7db`. Only this report is committed.

Authority read: supplied global and repository agent instructions; the locked
five-language goal; `STAGE0-WORK-ORDERS.md`; the Stage 0 baseline census rules in
`IMPLEMENTATION-WORK-ORDERS.md`; the Phase 8 AdaBasic fixture and checked meaning;
and the full slice 20 rejection. No applicable `CONTEXT.md` was found. Earlier
physical duplicate-row acceptance is unchanged.

## P1 — result proofs still use textual control flow and accept false edges

The helper is unchanged: `bin/ast_inventory.ml:15–19` still merges tuples,
arrays, sequences, conditionals and other variants into `expression`. The new
three-state evaluator still derives critical semantics from text. The following
are runnable OCaml controls, each executed with a ten-second bound. Let P be the
retained 167-byte accepted legacy AdaBasic source and O be `"ordinary text"`
(13 bytes). Every listed full report accepts after fresh compiler/parser caches.
Every false edge below has **no unresolved-consumer-flow obligation**.

| Expression or argument | Actual result | False proven consumer of P |
| --- | --- | --- |
| `String.length (try failwith "oops" with Failure "different" -> P \| _ -> O)` | 13 | String.length |
| `String.length (try if false then failwith "oops" else O with Failure _ -> P)` | 13 | String.length |
| `String.length (try let _ = failwith "oops" in P with _ -> O)` | 13 | String.length |
| `try String.length (failwith "oops"; P) with _ -> 13` | 13; String.length is never called | String.length |
| `try String.length (let _ = failwith "oops" in P) with _ -> 13` | 13; String.length is never called | String.length |
| `String.length (try raise (failwith "oops") with Failure _ -> O \| _ -> P)` | 13 | String.length |
| `String.length (if true && true then P else O)`, after `let (&&) _ _ = false` | 13 | String.length |
| Same with `\|\|` and `let (\|\|) _ _ = false` | 13 | String.length |
| `String.length (match false with true \| false -> O \| _ -> P)` | 13 | String.length |
| `String.length (try raise Not_found with Failure _ \| Not_found -> O \| _ -> P)` | 13 | String.length |
| `fst (13, (* ; *) P)` | 13 | fst |
| `fst (begin (13, P) end)` | 13 | fst |
| `Array.length (begin [\|O; P\|] end)` | 2 | Array.length |

Paired controls demonstrate the distinctions. `Failure "oops"` selects P and
returns 167. The unshadowed `true && true` selects P and returns 167. Removing
the semicolon comment from `fst (13, P)` removes the false edge and restores
`unsupported-expression-result`. Direct tuple and array controls also retain
that obligation. Adding an ordinary comment or `begin/end` must not change a
tuple or array into a result-preserving sequence.

The verified causes in `virtual_hosts.py` are:

- Lines 538–549 reduce patterns to their first textual name. Payloads and
  alternatives are discarded. Lines 655–685 and 698–721 can then select a later
  case after an earlier pattern that has not been proved not to match.
- Lines 551–582 treat names `&&` and `||` as primitive Boolean semantics
  without checking their resolved identity. The retained inventory explicitly
  resolves the shadowed `&&` to declaration
  `symbol:c5155967b8403a821b06d57d`; this evidence is available but ignored.
- Lines 641–643 classify any generic expression starting with `begin`, or
  containing a semicolon outside the narrow textual array prefix, as a sequence.
  A semicolon in a comment or string is enough. The last child becomes a
  purported result. Sequence result evaluation does not prove that preceding
  expressions complete normally.
- Lines 734–771 do not model evaluation effects. `raises` walks both if
  branches, skips let initializers, treats the text of a raise argument as an
  exception discriminator, and treats an unrecognized application as not
  raising. These rules can select a handler that OCaml does not execute or
  return a protected value whose initializer already raised.

Required correction: emit exact AST variants and child roles, and prove normal
completion, selected result and exception flow together. Resolve operators and
exception identities through bindings. Match the complete supported pattern;
stop with an obligation when an earlier case cannot be excluded. Unsupported
evaluation must have a located obligation without a proven consumer edge.
Do not add more text prefixes or name exclusions. Retain these actual OCaml
controls as paired **complete-check** regressions. Most new slice 21 semantic
tests only inspect `_consumer_edges`; that is insufficient as the acceptance
gate for this evidence checker.

## P1 — program projections still admit invented assembly and construction facts

Starting from a valid production concat report, each separate alteration below
still produces an empty full-check error list:

- Add `program.evidence_source = {"path": "invented"}`.
- Add `program.construction = {"form": "invented", "arguments": {"x": "invented"}}`.

Starting from a valid literal-only report, both separate alterations also accept:

- Add `program.assembly_id = "invented"`, despite no assembly existing.
- Add `program.construction = {"form": "located-replace-once", "before": "old",
  "after": "new", "base_program_id": "invented"}`. Its virtual construction
  projection remains the original empty object.

`checker.py:154–158` compares selected program fields, and its assembly ID join
only runs when the expected kind is `String.concat-assembly`. It has no complete
variant schema or canonical construction join for the program projection.
This is distinct from the now-correct embedded assembly and virtual-host checks.

Required correction: validate exact per-kind program evidence schemas, including
absent relations. Either reject fields that do not belong to a variant or
independently reconstruct their complete meaning. A dangling assembly ID or
contradictory construction must not survive on an otherwise accepted literal.

## P2 — malformed shapes still escape the new graph guards

The previous `program.assembly = 42`, `[1]`, `[]`, and `null` reproductions now
return structured refusals. These nearby complete-check cases still crash:

| Alteration to an accepted concat report | Result |
| --- | --- |
| `program.host_span = 42` | `AttributeError: 'int' object has no attribute 'get'` |
| `program.source_occurrence_id = []` | `TypeError: unhashable type: 'list'` |
| `virtual_host.virtual_host_id = []` | `TypeError: unhashable type: 'list'` |
| `program.consumer_provenance = null` | `TypeError: 'NoneType' object is not iterable` |
| `program.consumer_provenance = [42]` | `AttributeError: 'int' object has no attribute 'get'` |
| Top-level `source_values = null` | `TypeError: 'NoneType' object is not iterable` |
| Top-level `programs = null` | `TypeError: 'NoneType' object is not iterable` |

The valid baseline accepts, and `virtual_hosts = null` returns a structured
refusal. Each test repairs the report digest and clears caches.

`safe_key` calls `_program_structural_key` before its protection, so a malformed
span fails at `checker.py:23`. Line 195 rebuilds the same keys without the new
hashability protection. Virtual IDs are put into a set before their type is
checked. Outer graph refusals also do not prevent later `check()` loops from
iterating malformed programs, source values and consumers.

Required correction: validate the complete nested wire shapes before graph
access, and stop unsafe processing after a shape refusal. Do not substitute
`repr` keys for schema validation. Keep these full-check cases alongside the
now-passing malformed assembly controls.

## P2 — an unknown let-bound result loses its located obligation

Both controls below return 167 in OCaml and both full reports accept:

```ocaml
String.length (let x = P in x)
String.length
  (let x = (match Sys.opaque_identity true with true -> P | false -> O) in x)
```

The first has the correct consumer. The second has neither a consumer nor a
located flow obligation. The direct unresolved match, and the prior nested
match used as the let body, correctly retain `unsupported-match-scrutinee`.

At `virtual_hosts.py:611`, the binding's obligation is discarded. Only proven
aliases are retained; an unknown binding becomes absent, and the later
identifier becomes `nonflow` at lines 598–603. Preserve all three states and
their obligations through bindings instead of turning unknown into non-flow.
There is also a smaller completeness defect: `let a = true in if a then P else
O` becomes unresolved because Boolean values are stored by name at line 621
but read by node ID at lines 554–555 or from the unrelated empty outer mapping
at lines 562–563. This control retains an obligation, so it is not a false proof.

## P2 — comment-safe reconstruction is limited to the call text

The corrected comments between `String.concat` and its arguments now reconstruct
and retain direct and outer consumers. A comment in a referenced component's
binding still blocks the separate reconstructor:

```ocaml
let header = (* é *) "CONTRACT Review"
let n = String.length (String.concat "\n" [header; (* remaining P lines *)])
```

The retained fixture contains every remaining exact line of P. Without the
comment it produces one assembly and one virtual row. With the comment it
produces the same assembled bytes but zero virtual rows and
`missing-source-operation-evidence`. Both reports accept as partial evidence.
Extraction evaluates `_env_bytes(lexical, ...)`; virtual reconstruction still
uses `_env_bytes(text, ...)` at `virtual_hosts.py:1122`. The comment prevents
that regex-based environment from finding the component binding.

The new no-virtual-row consumer and assembly joins **do hold** on this actual
blocked fixture: invented assembly ID, changed producer, missing/invented
consumers, and extra embedded assembly evidence all refuse. Preserve this
control after fixing reconstruction. Resolve arguments from located AST nodes
and bindings, including comments in referenced definitions.

## Independently verified corrections and retained controls

- All 50 slice 16–21 and virtual-host focused tests pass.
- Production `generate()` followed by a fresh `check()` accepts the real concat
  call and no-call controls. Inventory and report call hosts agree; the concat
  host is `physical-host:c746c889caeccbea814b38c3`. Each fresh check executes
  compiler-libs once and AdaBasic once. No host repair is required.
- The previous simple ordered/guarded match and try cases, compound literal
  Boolean cases, duplicate patterns and nested unselected cases now have the
  correct consumers. Shadowed failwith has no false edge and has an obligation.
- Direct tuples/arrays and direct or let-body nested unresolved matches now have
  located obligations without false edges. The wrapper/binding bypasses above
  prevent general acceptance of those rules.
- Direct parenthesized concat and concat returned through a let now both record
  String.length and String.concat. The discarded concat retains only its own
  producer call, and a forged outer consumer refuses. String.sub remains a
  transformation with no false outer source consumer.
- ASCII and non-ASCII comment-prefix spans remain `[16,224)` and `[17,225)`.
  ASCII and non-ASCII string-prefix spans remain `[22,230)` and `[23,231)`.
  Every span matches the compiler application and original host bytes.
- Every slice 20 embedded assembly, program producer, source-value, top-level
  assembly, and parser mutation rerun now refuses. Invented or omitted producer,
  extra embedded assembly source/node, populated parser diagnostics, unknown
  parser fields and missing parser diagnostic all refuse. The historical extra
  parser field `diagnostics: []` is still explicitly permitted; this is not a
  fully exact parser schema.
- Split-byte separator output agrees with actual OCaml. Its AdaBasic refusal is
  a language diagnostic, not an encoding obligation. Invalid byte arrays and
  changed, omitted, duplicated or invented parser/encoding obligations refuse.
- Four A4G rows survive both with and without a preceding concat. Both full
  reports still refuse with `missing independent replay`; no transformation
  acceptance is claimed.
- A real parser timeout at zero seconds is followed by acceptance at 30 seconds.
  Returned-cache mutation does not poison the cache; two actual CLI processes
  execute. Full check valid → altered parser → identical valid remains
  accept → refuse → accept.
- The retained tiny repository at commit
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` generates and checks while audit hooks
  deny every Git subprocess and every source-repository file open. Fresh check
  executes compiler-libs once and AdaBasic twice. This is bounded frozen-path
  evidence, not full obligation 6 closure.

## Commands, retained evidence, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice21-astra-review-00_1583s/`.
It retains preflight identities, eight scripts, raw outputs, runnable OCaml
fixtures and 254 observations. Tiny synthetic bundles contain 186 paths and
one nonempty host. Reports use production generation. Every adversarial full
check repairs the content digest and clears compiler/parser caches except the
labelled cache sequence. Process counts accompany each completed full check.
The copied, labelled host-repair control only reassigns an already correct host.

In the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_virtual_hosts -v
git diff --check 9200aae..1c3f364
```

Both exit 0; 50 tests run in 0.866 seconds. Direct unittest invocation avoids
the Makefile's tracked helper rebuild and historical full `test_r6` setup.

Each script below was run sequentially by the following command, with its
evidence-directory absolute path and corresponding output path. All eight
exit 0 within the bound. Script success records observations; it does not imply
acceptance. Each `results.json` was saved separately after its completed run.

```sh
timeout --kill-after=5s 60 python3 -B SCRIPT.py > SCRIPT.out 2>&1
```

| Script | Observations | Results SHA-256 |
| --- | --- | --- |
| `probe.py` | 40 | `123c65dd0b757db8b0514776f890fb23450343da4d7b7cf8d9e4152f0bc688f0` |
| `semantic.py` | 38 | `5e1ce09d1077fe7348761b5ffeeff506eedb0e3f0957ad4806b98bae1801f944` |
| `projections.py` | 62 | `b670348e37ab8890b6d2c5d379e374c4c2843f50b7be92844034cd76eb6ad633` |
| `controls.py` | 23 | `918318e30a312bb83ac941197ae5a4fa96ab0babdac0c588165ae5be690eff35` |
| `adjacent.py` | 18 | `4eda741027110ec1cd6d736f67529a966b640edb5aeae49799f61bd51bae43ee` |
| `new_flow.py` | 34 | `0bfe49ff2c87b6cfb6c503757308436c238e8eb524df7e074dd88b238cb41978` |
| `new_projection.py` | 13 | `dc6e1408f3bfe0519b07aaeb8489f59023b51efb095c4af717761df1e14f8ad7` |
| `residual.py` | 26 | `065dea29fb873a1bc010c2e9bab732f003d08057c27300c6c4cf7102e837ee37` |

Results filenames are the script stem followed by `-results.json`. The five
copied script hashes match those recorded in slice 20. New script hashes:

- `new_flow.py`: `6c2d4430865c36554bf187a0b836a2c8257a29bc21fa4f541276f90f195b8e41`.
- `new_projection.py`: `4e8e5d3d6d531146b7e2eed67b172eeb42d4ebe48e2863c20aefe74310e69f92`.
- `residual.py`: `5d1f4a678871b9f050d3d46854918717b380f2fc9cfa7d7c2e7bd33b093bf409`.

Helper source SHA-256:
`1777390e0cd1056e4e0d7fb2893ab9023953b1d0afe2ceaf0dae4b2598b23d2a`.
Helper executable SHA-256:
`eb40604f65a2f600aa9a55a1f43aa0b3160ee5301d7319d9c7c6c8b2bd30e3a7`.
Actual AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.
These match the retained independently rebuilt-helper and CLI evidence; no
helper rebuild was needed.

CardaLog held the heavyweight lease. No full generation, full `test_r6`, broad
mutation gate, Dune, corpus, or integration gate ran. The earlier reported
45-second heavy generation timeout remains inconclusive and was not rerun.
No performance cause is inferred. The next useful gate is the bounded paired
complete-check suite for the concrete findings above on a newly frozen candidate.

## Next correction and unchanged boundaries

Replace textual flow classification with exact AST variants, binding identities,
patterns and evaluation effects. Preserve unresolved facts through local bindings.
Validate exact evidence schemas before every graph access. Reconstruct assembly
dependencies from located source nodes. Freeze the corrected candidate and obtain
fresh independent review before requesting a serialized broad gate.

The locked target remains ordinary `VALIDATOR Claim`, explicit
`SPENDING CONTEXT Ctx`, and general typed
`DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Declarations and resolved types
supply meaning; names do not. Actual CLI controls accept the legacy positive,
refuse the incomplete negative, and refuse the exact locked fixture at line 2:
`ABAS-E2101: TARGET requires a dotted target name`. This does not revise the lock
or qualify locked-language support.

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

The protected migration ledger was already dirty. It was never altered or staged.
Its before/after SHA-256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
