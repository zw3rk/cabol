# AdaBasic Stage 0 R7 slice 26 — independent Astra review

**REJECT integration.** The source-built candidate passes **87/87 focused
tests** and fixes several exact slice25 failures. Independent executable
controls still produce accepted false consumer proofs and omit real consumers
without obligations. Exception resolution does not yet implement lexical
scope, ordered opens, or nested module identity. Recursive wire validation
also remains incomplete. Obligation 1 remains open; obligations 2–8 remain
open. This is neither full-report nor Stage 0 acceptance.

Reviewed source candidate `2ec652ffde2a7c8b4752ffca408a58a3d8b6ed04`, branch
`family/adabasic-stage0-r7-slice26`, at
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice26`.
Base: `b81ed449eaf4d5b65f0cd397c8dfceb03dffd1ca`.
Commit order: `dce512b`, `4ab3346`, `bd2c273`, `3a3f241`, `fd4a02d`,
`2ec652f`. The range changes only `bin/ast_inventory.ml`,
`fixtures/test_slice26.py`, `lib/checker.py`, and `lib/virtual_hosts.py`.
No integration order is approved. Controller preflight HEAD was
`76318c42c84869c8d23ee570baa9581f1f3cf71f`.

Authority read: supplied/on-disk agent instructions, locked five-language
goal, Stage 0 work orders, baseline census requirements, Phase 8 AdaBasic
locked source and checked meaning, and the complete slice25 rejection.
No applicable `CONTEXT.md` was found. The locked source and prior physical
source acceptance are unchanged.

The controls below use **P** for the retained accepted **167-byte** legacy
AdaBasic program, and **O** for `"ordinary text"` (**13 bytes**). Evidence
scripts retain complete source bytes. Every semantic counterexample below
runs successfully on OCaml 5.3.0. Production generation and fresh complete
`check()` accept each report, with one compiler-libs and one AdaBasic process.
No consumer claims were repaired into these reports.

## P1 — opens still ignore lexical scope and shadowing order

This prints **13**, but its accepted report claims a P consumer at
`String.length`, with no unresolved consumer-flow obligation:

```ocaml
module A = struct exception E end
module B = struct exception E end
open B
open A
let n = String.length (try raise E with B.E -> P | _ -> O)
```

The paired handler `A.E -> P` prints **167**, but its report omits P's
consumer, again without an obligation. Swapping the declaration order is not
a substitute for applying the later open.

An open in a sibling module also leaks into the outer environment:

```ocaml
module M = struct exception Not_found end
module N = struct open M end
let n = String.length
  (try raise Not_found with M.Not_found -> P | _ -> O)
```

Actual result: **13**. Accepted report: P consumer, no obligation. Changing
the handler to `Stdlib.Not_found -> P` prints **167**, but loses that consumer
without an obligation. A separate `let open M in 1` control does not leak;
this does not establish the scope of structure opens.

The same error affects a later open that shadows a top-level exception:

```ocaml
module M = struct exception Not_found end
exception Not_found
exception Top = Not_found
open M
let n = String.length (try raise Not_found with Top -> P | _ -> O)
```

Actual result: **13**. Accepted report: P consumer, no obligation. The paired
`M.Not_found` handler prints **167**, but its consumer is omitted.

`opened_module_identities` (`lib/virtual_hosts.py:653–665`) collects every
earlier structure open into an unordered set. It checks neither ancestry nor
the end of the open's lexical scope. `exception_identity_for_name` then
chooses by exception declaration position (`:695–700`), which discards the
order of opens and their position relative to local declarations.

## P1 — own-module visibility and nested aliases still lose identity

An unqualified reference inside its own module is incorrectly treated as a
Stdlib constructor:

```ocaml
module M = struct
  exception Not_found
  let n = String.length
    (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
end
let n = M.n
```

Actual result: **13**. Accepted report: P consumer, no obligation. The paired
local `Not_found -> P` handler prints **167** and retains the edge, so that
positive alone does not prove constructor identity. At `:695–697`, a module
exception is admitted for an unqualified reference only if that module has
been opened; otherwise the Stdlib fallback at `:712–713` can select a false
identity. The resolver must include the enclosing module's declarations.

The direct `N = M` alias correction works for the exact slice25 case, but
nested members still collapse after rebinding the outer module:

```ocaml
module M = struct module N = struct exception E end end
module A = M
module M = struct module N = struct exception E end end
let n = String.length (try raise A.N.E with M.N.E -> P | _ -> O)
```

Actual result: **13**. Accepted report: P consumer, no obligation. Catching
`A.N.E` as itself prints **167** and retains the edge. The resolver records
the old M identity, but the next path segment is selected by parent path
spelling and latest declaration (`:609–638`, especially `:615` and `:625`).
It does not require the child to belong to the captured parent declaration.
The `is_ancestor_path` refactor identifies a declaration's enclosing module;
it does not repair this lookup.

Required correction: use a persistent declaration environment at each
occurrence. Open precedence, local declarations, enclosing structures, alias
capture, and nested child lookup must all use that environment and immutable
parent identities. Retain located obligations when identity is unresolved.
Do not add independent spelling exceptions for these examples.

## P2 — wire validation is still not recursive or total

All mutations below start from independent JSON serialization, repair the
report digest, and clear both caches before complete checking. The baseline
report accepts. `AST/CLI` gives the subprocess counts reached by each check.

| Serialized mutation | Result | AST/CLI |
| --- | --- | --- |
| Aggregate exception `inventory.bindings[i].node_id = []` | Refused; old crash fixed | 0/0 |
| Aggregate exception `node_id = null` or `42`; malformed `name`, `kind`, `scope_end`, `location`, `recursive`, `alias`, `exception_identity` from slice25 | Refused | 0/0 |
| Optional parameter `node_id = null`, `42`, or `[]` in all three binding projections | Refused | 0/0 |
| Per-host module `inventory.rows[i].bindings[j].alias = []` | **Accepted** | 1/1 |
| Same per-host row `exception_identity = []` | **Accepted** | 1/1 |
| Added binding `path = []` in top-level, aggregate, and per-host projections | **Accepted** | 1/1 |
| Resolution-gap `evidence_source.path`, `start_line`, or `detail` set to `[]` | **Accepted** | 1/1 |
| Top-level `resolution_gaps = [{}]` | **Accepted** | 1/1 |
| Added program `scope.lexical_owner = []` or `outcome.status = null` | **Accepted** | 1/1 |
| AST value-binding `detail.recursive = []` or application `ordinal = []` | Refused only after reconstruction | 1/1 |
| Call `source` or binding `evidence` nested `path`, `start_line`, or `detail` set to `[]` | Refused only after reconstruction | 1/1 |

Per-host binding validation stops before `alias` and `exception_identity`
(`lib/checker.py:415–432`), unlike the other two projections. Nested evidence
is only checked as a mapping (`:517–528`), and the AST checker does not check
the emitted `recursive` and `ordinal` scalars (`:256–309`). This does not meet
the required refusal before graph access. Unknown extra fields remain
unconstrained in several claimed projections.

The new aggregate validator is useful but does not establish a total schema.
Share exact binding and evidence validators across every projection; validate
actual producer variants and reject unsupported fields before reconstruction.
The retained invented string parameter node ID still accepts in all three
projections. Its semantic binding proof remains deferred under obligation 3;
this is separate from the malformed wire types above.

## Specific corrections and preserved behavior

With the helper rebuilt from this candidate's source:

- Exact lazy/assert AST tags fix direct, parenthesized, `begin…end`, and
  comment-wrapped slice25 controls. `assert true` retains its consumer;
  `assert false` suppresses it. A raising assertion condition remains an
  explicit `unsupported-try-handler` obligation, not a proved return.
- Compiler-decoded pattern bytes fix parenthesized strings, octal `\o377`,
  Unicode `\u{1F600}`, named quoted strings, and continued strings. Independent
  positive/negative controls also cover empty and decimal `\255` strings:
  all twelve run and produce the correct 167/13 result and consumer polarity.
- Ordinary, nested module, functor module, and nullable-name signature AST
  records now pass complete wire checking. This is schema acceptance only:
  the nested functor signature emits F/M/N AST records but no binding rows.
  `_symbols` still tests scalar `module-declaration` detail
  (`lib/inventory.py:188`), while the helper now emits a mapping. The complete
  signature/dependency graph remains obligation 7.
- Direct module aliases before later rebinding, simple nested aliases,
  simple opens, shadowed Stdlib constructors, and the prior unresolved-pattern
  false fallback now have the expected tested behavior. An unknown raised or
  handler module identity yields an obligation and no edge. The intentionally
  unbound `Missing` controls are syntax/obligation tests; they are not runnable
  OCaml programs.
- Sibling/module payload exclusion and nonconstant stale-binding invalidation
  retain their prior results. Nonconstant and unsupported payloads retain
  obligations rather than being asserted equal to stale literals.
- The actual OCaml 5.3.0 `String.sub` and `Bytes.sub` exception payload is
  `String.sub / Bytes.sub`. String.sub empty-pattern, actual-pattern, fallback,
  locally shadowed constructor, and `Stdlib.Invalid_argument` controls now
  select correctly. Authentic `Bytes.sub (Bytes.of_string "") 0 1` controls
  remain unresolved with `unsupported-try-handler`; they invent neither an
  empty payload nor a consumer. This does not prove complete Bytes value flow.
- Every prior helper-emitted binding-pattern variant with malformed nested
  `bindings`, plus tested guard/body identities, locations, and scope mappings,
  still refuses before either subprocess. Earlier source/virtual/parser/
  consumer projections and report-call mutations retain their refusals.
- Nested handlers, ordered guarded cases, competing argument/container
  effects, shadowed Boolean operators, nonreturning sequences, and
  direct/returned/discarded assemblies retain the recorded controls.
- Tiny concat and no-call generation/checking accept. The retained builder
  still refuses `builder invocation chain`; both A4G transform controls still
  refuse `missing independent replay`. These earlier obligations are not fixed.
- An actual zero-second parser timeout followed by a 30-second retry produces
  timeout then acceptance, with two processes. Returned-result mutation does
  not poison cache contents. Complete checking remains valid → altered parser
  → identical valid: accept → refuse → accept.
- Generation and fresh checking of the retained tiny repository at
  `6454dda56cab3235b2dc5db52161e83f0bfa95ef` still work with audit hooks denying
  every Git subprocess and every source-repository file open. Fresh checking
  runs compiler-libs once and AdaBasic twice. This bounded control does not
  close full obligation 6.
- The retained CLI accepts the legacy positive, refuses the incomplete
  negative, and refuses the exact locked fixture at line 2 with
  `ABAS-E2101: TARGET requires a dotted target name`. The authority still
  requires ordinary `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and
  general typed `DIM ClaimDatum AS VestingDatum = Ctx.Datum`. No name supplies
  hidden meaning.

## Commands, provenance, and limits

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice26-astra-review-at7gtw4x/`.
It retains source controls, scripts, raw outputs, preflight state, hashes, and
**842 raw observations**. Two malformed inherited lazy-comment controls and
their complete-check observations are excluded from semantic conclusions;
their corrected counterparts pass. Per-script JSON summaries were rebuilt
from each script's own retained stdout, so concurrent temporary summary-file
writes are not evidence. All 22 retained adjacent scripts and the three new
scripts exit 0; their script exit status records observations, not acceptance.

The checked-in helper executable is stale: it still emits the old lazy/assert
and scalar module-signature records. The initial direct focused run in the
candidate had **9 failures / 87 tests** in 21.033 seconds. The fresh helper
was built and tested in `EVIDENCE/candidate-built`, a private copy of the
frozen source, tests, inputs, and Makefile. Among copied tracked files, only
the four compiler products `.cmi`, `.cmx`, `.exe`, and `.o` differ; source
and tests were unchanged. Large historical generated reports were not copied.

Review execution correction: the first `make build` was mistakenly launched
in the candidate directory. Exactly its four helper products were immediately
restored from the pre-build review copy. No candidate source was edited.
The candidate ended git-clean at the original commit and executable hash.
All decisive source-built controls ran in the private copy. The interrupted
stale-helper runner is retained under `stale-helper/` and is not acceptance
evidence.

Exact source-built focused commands, in `EVIDENCE/candidate-built`:

```sh
make build
# recipe: timeout 120 ocamlfind ocamlopt \
#   -package compiler-libs.common,yojson -linkpkg \
#   -o bin/ast_inventory.exe bin/ast_inventory.ml

timeout --kill-after=5s 45 python3 -B -m unittest \
  fixtures.test_slice16 fixtures.test_slice17 fixtures.test_slice18 \
  fixtures.test_slice19 fixtures.test_slice20 fixtures.test_slice21 \
  fixtures.test_slice22 fixtures.test_slice23 fixtures.test_slice24 \
  fixtures.test_slice25 fixtures.test_slice26 fixtures.test_virtual_hosts -v
```

Build exit 0. Final focused run: **87/87 pass**, exit 0, **8.324 seconds**.
An intermediate run with an explicit `ADABASIC_CHECKER` environment override
had one failure in a test that deliberately expects an unavailable parser;
removing that review-only override restored the intended test setup.
`git diff --check b81ed449..2ec652f` in the candidate passes.
The broad Makefile `test` target was skipped because it discovers historical
`test_r6`; its required helper build was run separately as shown.

Adjacent commands in the same private copy:

```sh
timeout --kill-after=5s 900 python3 -B EVIDENCE/runner.py
timeout --kill-after=5s 90 python3 -B EVIDENCE/slice26_flow.py
timeout --kill-after=5s 90 python3 -B EVIDENCE/slice26_schema.py
timeout --kill-after=5s 90 python3 -B EVIDENCE/slice26_bytes_signatures.py
```

`runner.py` runs the 22 named prior scripts sequentially with
`timeout --kill-after=5s 60 python3 -B EVIDENCE/SCRIPT.py`, plus a 70-second
parent bound per script. OCaml controls have ten-second subprocess bounds.
Complete controls explicitly use the retained real AdaBasic executable and
clear both caches unless testing cache behavior.

| Evidence | SHA-256 |
| --- | --- |
| Helper source | `1019f60a308b095bbece42a4640914d142163311c30a01205068a9e8c01125c9` |
| Candidate tracked helper executable, before and after | `13ee4e2dc6f11c31734c30940f864a478544f8186bdbe8c89ccda2a9c9b1f9c0` |
| Fresh scratch helper executable | `29bf17dc7e986ed7b1f46c39b2e4fef2c73cb1c27b88d9d25fb3e966eeef36a3` |
| AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |
| New semantic output | `5a27f6338310c2909210f33a5d17ad7a7e7c32189ed92a6371f4648886826535` |
| New recursive-schema output | `51ce1217284976b4ff49269e6ae5e1f12c8b7b12378268a56cc0e2ad356f003f` |
| New bytes/signatures output | `6486eacf38400c426c4663200af42a75b7d95c22dae66142b3aef53fc73d5c8e` |

No heavyweight lease, full generation, giant `test_r6`, broad mutation gate,
Dune, corpus, or integration gate ran. Earlier full-generation/test_r6
timeouts remain inconclusive. No performance cause is inferred.

## Next correction and unchanged obligations

Correct the scoped declaration environment and recursive schema in the owning
isolated worktree. Add paired tests for the runnable controls above, rebuild
the helper from the frozen source, and repeat fresh review before a broad
gate or integration. The current package is rejected, not conditionally
accepted on the basis of its focused count.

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

Only this report is committed. The protected migration ledger was already
dirty and was never changed or staged. Its SHA-256 remained
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
