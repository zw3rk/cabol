# AdaBasic Stage 0 R7 slice 25 — independent Astra review

**REJECT.** All 78 focused tests pass. The exact nested-handler crash,
parameter/open schema regressions, direct lazy/assert cases, simple module
identities, payload scope leaks, and empty/decimal-byte patterns improve.
However, nearby runnable controls still accept false consumer proofs and omit
real consumers without obligations. The previously reported serialized
inventory-binding crash remains. Genuine module-signature AST records still
fail the schema. Obligation 1 remains open; obligations 2–8 remain open. This
is neither full-report nor integration acceptance.

Reviewed immutable candidate `b81ed449eaf4d5b65f0cd397c8dfceb03dffd1ca` in
`/tmp/adabasic-stage0-r7-slice15-work`, based on slice24 `50c786b`:
red `a8bbed2`; corrections `a8eb5dd`, `719652c`, and `b81ed44`.
The range changes only `fixtures/test_slice25.py`, `lib/checker.py`, and
`lib/virtual_hosts.py`. The candidate remained clean and unchanged. Controller
HEAD at preflight was `bd158d90036cb8e8e69038d977847ac563addba1`.
Only this report is committed.

Authority read: supplied/on-disk agent instructions, the locked five-language
goal, Stage 0 work orders, baseline census requirements in the implementation
work orders, the Phase 8 AdaBasic locked block and checked meaning, and the
complete slice24 rejection. No applicable `CONTEXT.md` was found. Earlier
physical-source and duplicate-row acceptance is unchanged.

The executable controls below use P for the retained accepted **167-byte**
legacy AdaBasic program and O for `"ordinary text"` (**13 bytes**). Evidence
scripts retain complete source bytes. Every cited runnable counterexample exits
0 on OCaml 5.3.0. Unless a schema refusal is stated, production generation
followed by fresh complete `check()` accepts, with one compiler-libs and one
AdaBasic subprocess. False or missing edges below have **no** unresolved
consumer-flow obligation. Consumer claims are not repaired into the reports.

## P1 — source wrappers still change execution proofs

All four controls print 13 but receive an accepted P consumer:

```ocaml
String.length
  (try ignore (begin lazy (failwith "oops") end); O with _ -> P)

String.length
  (try ignore ((* note *) lazy (failwith "oops")); O with _ -> P)

try String.length ((begin assert false end); P) with _ -> 13

try String.length (((* note *) assert false); P) with _ -> 13
```

The paired direct/double-parenthesis lazy controls now correctly return O
without a P edge. Direct `assert false` also correctly suppresses the edge;
`assert true`, both direct and within `begin…end`, prints 167 and retains it.
A comment containing `)` before `lazy` reproduces the false edge too.

The helper still collapses `Pexp_lazy` and `Pexp_assert` into generic
`expression` (`bin/ast_inventory.ml:16–22`). The new
`strip_outer_parentheses` scans source characters (`virtual_hosts.py:507–531`),
and `raises` still uses `normalized.startswith("lazy")` / `startswith("assert")`
at lines 1408–1410. Other generic nodes eagerly visit their expression children
at lines 1421–1426. Neither a textual prefix nor structural containment proves
that a lazy body executes or an assertion returns.

Required correction: emit exact AST variants and explicit child execution roles.
Use one compositional normal-value/effect analysis; preserve unsupported effects
as located obligations. More source-prefix normalization does not establish
these semantics.

## P1 — exception identity is still a spelling-based environment

These accepted controls print 13 but claim P:

```ocaml
module M = struct exception Not_found end
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

```ocaml
module M = struct exception Not_found end
module N = M
module M = struct exception Not_found end
let n = String.length
  (try raise N.Not_found with M.Not_found -> P | _ -> O)
```

The first is the unchanged slice24 `module-open-raised` control, now able to
reach semantic checking after the open-row schema correction. Catching its
unqualified raised exception as `M.Not_found` prints 167, but the accepted
report silently omits the P consumer. For the shadowed-module example,
catching `N.Not_found` as itself correctly prints 167 and retains the edge.

`exception_identity_for_name` skips every qualified declaration for an
unqualified reference (`virtual_hosts.py:645–646`) and falls back to Stdlib at
lines 663–664. It does not apply the opened-module environment. Meanwhile
`module_aliases` maps path spellings to path spellings at lines 567–577;
`canonical_module_path` resolves those spellings, then exception selection
chooses the latest source declaration at line 649. `N` therefore follows the
later rebinding of `M` instead of retaining the declaration it captured.

An unknown pattern identity is still treated as a definite mismatch
(`virtual_hosts.py:970–973`). This creates another false proof:

```ocaml
module M = struct
  module N = struct exception Not_found end
  module A = N
end
let n = String.length
  (try raise M.N.Not_found with M.A.Not_found -> O | _ -> P)
```

Actual result: 13. Accepted report: P edge, no obligation. Reversing the role
so the unresolved `M.A.Not_found` is raised does retain an obligation; that
asymmetry does not justify the false pattern mismatch.

Required correction: resolve references, module aliases, opens, shadowing, and
constructors through immutable declaration identities in the environment at
each occurrence. Unknown identity must propagate an obligation. The simple
nested-module, direct module-alias, and shadowed-Stdlib cases from slice24 now
pass, but do not prove the general identity rule.

## P1 — exact pattern bytes and primitive payloads remain unsound

The new decoder fixes empty strings and decimal `\255` matches, but these
complete checks print 13 and accept a P edge:

```ocaml
String.length (try failwith "oops" with Failure ("oops") -> O | _ -> P)
String.length (try failwith "\o377" with Failure "\o377" -> O | _ -> P)
String.length
  (try failwith "\u{1F600}" with Failure "\u{1F600}" -> O | _ -> P)
String.length (try failwith {x|oops|x} with Failure {x|oops|x} -> O | _ -> P)
```

A pattern containing the equivalent OCaml backslash/newline continuation also
falsely falls through. Paired parenthesized and octal controls with P in the
matching handler print 167, but lose the consumer without an obligation.

`pattern_literal_bytes` (`virtual_hosts.py:675–717`) still decodes source text.
It handles only an unwrapped ordinary string or unlabelled quoted string, a
subset of escapes, and falls back to the escaped character. The helper emits
binding names but no constant bytes for pattern nodes
(`bin/ast_inventory.ml:95–101`). These representations disagree for authentic
OCaml strings. Emit compiler-decoded byte payloads and exact pattern variants;
do not reimplement part of the OCaml lexer in the consumer analysis.

The String.sub constructor identity correction also exposes an invented
payload. The retained `slice23_flow.py` control:

```ocaml
String.length
  (try ignore (String.sub "" 0 1); O
   with Invalid_argument "" -> P | _ -> O)
```

prints 13 but now accepts P. On the actual pinned runtime, the exception
payload is `String.sub / Bytes.sub`, verified by executing the operation and
printing its caught payload. A paired empty-pattern fallback and a handler
matching the actual payload both print 167 but lose P without obligations.
`virtual_hosts.py:1398–1400` fabricates `b""` as the payload. The wildcard
`Invalid_argument _` controls now work, including a locally shadowed constructor
versus `Stdlib.Invalid_argument`; this proves the constructor correction only.
If a primitive's payload is not established, preserve unknown payload evidence
instead of asserting an empty byte string.

## P2 — the schema still misses a reachable table and rejects a genuine variant

The unchanged slice24 JSON-round-trip control still crashes:

```text
inventory.bindings[exception_row].node_id = []
TypeError: unhashable type: 'list'
```

This occurs at `virtual_hosts.py:537–541` after one compiler-libs subprocess
and before AdaBasic. The digest is repaired and both caches are cleared.
`checker.py:348–368` validates top-level bindings, and lines 401–424 validate
per-host bindings. The aggregate `inventory.bindings` table receives only a
mapping-row check; its field types remain unchecked. Real JSON has independent
rows. Python `deepcopy` preserves shared-object aliases and can make tests
mistakenly exercise one of the other two validators.

Independent serialized mutations still **accept** aggregate exception
`node_id = null` or `42`, `name = []`, `kind = null`, `scope_end = []`,
`location = 42`, `recursive = []`, `alias = []`, and
`exception_identity = []`. The optional parameter `node_id` follow-up also
misses this table: `null`, `42`, and `[]` accept there, while the same mutations
in top-level and per-host parameter rows refuse before either subprocess.
Authentic parameter rows without `node_id` accept. An invented string node ID
accepts in all three projections; semantic binding identity remains deferred,
but malformed wire types cannot be excused by that deferral.

Other newly tested AST field mutations (`module-binding.name/alias`,
`exception-declaration.name/alias`, `module-open.path`,
`value-binding.recursive`, and `constant.string_delimiter` set to lists) reach
compiler-libs and AdaBasic before returning AST-evidence mismatch. They do not
meet the requested refusal **before graph access**. Retained unvalidated
fields such as binding `path`, extra resolution-gap rows, and extra scope or
outcome fields still accept.

The opposite error affects genuine module signatures:

| Authentic source | Complete check |
| --- | --- |
| `val id : int -> int` in an interface | Accepts |
| `module M : sig end` in an interface | Refuses `inventory rows row 185 ast node` |
| `module type S = sig module M : sig end end` before direct `String.length P` | Same refusal; actual program prints 167 |
| `module _ = struct end` before direct `String.length P` | Accepts |

The helper emits scalar `detail = "M"` for `module-declaration`
(`bin/ast_inventory.ml:129–133`), while `ast_node` always requires a mapping
(`checker.py:264–265`). The schema must describe genuine producer variants,
including nullable names, instead of imposing one generic shape.

Positive progress is specific and verified: setting `detail.bindings` to null
or 42 now refuses before either subprocess for value bindings, function cases,
and **every helper-emitted binding-pattern kind**: variable, constructor,
pattern, alias, tuple, constraint, record, and or. Nested guard/body identities,
guard/body locations, scope mappings, per-host binding tables, retained typed
product rows, and the earlier callee-location mutations likewise refuse early.
Known counts/tools/hash/replay/scope/determinism/outcome field corrections from
slice24 now refuse early. The required total schema is still incomplete.

## Preserved evidence and limits

- **78/78** slice16–25 and virtual-host focused tests pass in **0.997 seconds**.
  `git diff --check 50c786b..b81ed44` passes. The Makefile test target was not
  used because it rebuilds tracked helper products and discovers the giant
  historical `test_r6` setup.
- Nested returning/raising handlers, guarded-handler pairing, genuine parameter
  and open records, direct lazy/assert, simple nominal exceptions and aliases,
  sibling/module payload exclusion, empty/decimal-byte patterns, and wildcard
  String.sub handlers now survive complete generation/checking. A nonconstant
  rebinding invalidates the stale literal and retains an obligation on both
  matching and nonmatching controls.
- Ordinary argument/tuple/array competing effects retain obligations. Shadowed
  strict Boolean operators, case-guard bindings, nonreturning sequences,
  container initializers, callback obligations, and direct/returned/discarded
  assembly controls retain their tested behavior. Earlier byte-span, split-byte,
  source/virtual/parser/consumer projection and report-call refusals remain.
- Tiny concat and no-call generation/check controls accept. Builder complete
  checking still refuses `builder invocation chain`; both four-row A4G
  transform controls still refuse `missing independent replay`. The temporary
  parameter-schema obstruction is fixed, not those earlier obligations.
- Actual zero-second parser timeout followed by a 30-second parse still yields
  timeout then accepted, with two CLI processes. Returned-result mutation does
  not poison the parser cache. Complete check valid → altered parser → identical
  valid remains accept → refuse → accept.
- The retained tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` still generates/checks with audit hooks
  denying **every Git subprocess** and **every source-repository file open**.
  Fresh checking runs compiler-libs once and AdaBasic twice. This bounded
  frozen-source evidence does not close full obligation 6.
- The actual CLI accepts the retained legacy positive, refuses the incomplete
  negative, and refuses the exact locked fixture at line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. The lock remains ordinary
  `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`. Names do not supply meaning.

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice25-astra-review-eiiykb5k/`.
It retains preflight identities/worktrees/processes, eighteen unchanged prior
review scripts, four new scripts, raw outputs, runnable controls, and stack
traces. There are **745 raw observations**; four observations from two initially
malformed lazy-comment harness sources are excluded from candidate conclusions.
Their corrected runnable counterparts are in `slice25_adjacent.py`.
Synthetic bundles have 186 paths and one nonempty host. Prior evidence remains
in its original directory.

`evidence-index.json` binds all 22 result files, script hashes, observation
counts, and script exit statuses. Its SHA-256 is
`0fb86c8676f16b999cec6865905ee8a92b462176539744a5c51b01aa273bc3f6`.
Selected result identities:

| Results | Observations | SHA-256 |
| --- | --- | --- |
| `slice23_flow-results.json` | 52 | `054f9953b809c81ed0062ca0d0b1d7427918a56e13e29f81fcaf54cd04255b39` |
| `slice24_wire-results.json` | 15 | `569fc3b3541ce57b9aa2cd9efc4502d46d89f6215c3eec51a17ee38b3b84d326` |
| `slice25_flow-results.json` | 54 | `afa45e0ad715797e21a064fe70534224770ba3dd1cf399edbf0be8d1cf7a69cf` |
| `slice25_schema-results.json` | 59 | `a882b47ebd3ad46c9fa6f14b4ca1360f8fb13466a2560d8a7e043affda936618` |
| `slice25_adjacent-results.json` | 29 | `0766f1f89455f452daa9c6c8cbfb09e80d3261f28f2842aa240073c1da5d2215` |
| `slice25_sub-results.json` | 5 | `484d875d86c63b48da73a3f21b71102090956c0cd64434fc3d6e26a9c3a65908` |

Exact focused command in the unchanged candidate:

```sh
timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_slice22 fixtures.test_slice23 fixtures.test_slice24 \
  fixtures.test_slice25 fixtures.test_virtual_hosts -v
git diff --check 50c786b..b81ed44
```

The eighteen-script `runner.py` ran sequentially under
`timeout --kill-after=5s 900 python3 -B EVIDENCE/runner.py`.
Each prior script used
`timeout --kill-after=5s 60 python3 -B EVIDENCE/SCRIPT.py`.
The four new scripts were run sequentially as
`timeout --kill-after=5s 90 python3 -B EVIDENCE/SCRIPT.py`, with a 100-second
parent-process bound per script. All 22 scripts exit 0; `runs.json` and
`slice25-runs.json` retain those statuses. OCaml controls have ten-second bounds.
Script exit 0 records observations; it is not candidate acceptance.

Helper source SHA-256:
`6e9f91ba5a350fdabf66e69ad0937672048d6ff73dc4c8f77232affa1838f7de`.
Helper executable SHA-256:
`13ee4e2dc6f11c31734c30940f864a478544f8186bdbe8c89ccda2a9c9b1f9c0`.
AdaBasic executable SHA-256:
`311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af`.
The tracked helper was used without rebuilding.

No heavyweight lease was requested or used; CardaLog retained that lease.
No full generation, giant `test_r6`, broad mutation gate, Dune, corpus, or
integration gate ran. Earlier full-generation and controller-reported
`test_r6` timeouts remain **inconclusive**. No performance cause is inferred.

## Next correction and unchanged obligations

First make the schema total over the actual compiler-helper variants and all
three independently serialized binding projections. Then replace the remaining
textual lazy/assert and pattern decoding with exact AST variants/bytes and a
unified scoped normal-value/effect result. Module aliases must retain declaration
identity at their declaration site; opens and shadowing must resolve at each
reference. Unknown constructor or payload identity cannot select a fallback as
if mismatch were proven. Freeze that correction and rerun these paired tiny
complete checks before fresh review and any serialized broad gate.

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
