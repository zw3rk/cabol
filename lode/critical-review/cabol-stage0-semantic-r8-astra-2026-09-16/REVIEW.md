# CABOL Stage 0 semantic census R8 — independent Astra review

Date: 2026-09-16. Verdict: **ACCEPT within the submitted partial-tranche
scope**. Both R7 blockers are repaired. Exact integer spans reject the
previous float aliases. Semantic refusals and setup/tool failures have
distinct exit codes, and the foundation mutation now has a valid positive
in the same fixture. No blocking finding remains in this bounded review.
This acceptance does **not** close CABOL Stage 0. The candidate correctly
retains `accepted: false` and its three open execution dependencies.

Reviewed package: `/tmp/cabol-baseline-r4-semantic-work`.
Pinned source commit: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
Prior rejection: [R7 review](../cabol-stage0-semantic-r7-astra-2026-09-16/REVIEW.md).

| Input | Verified SHA256 |
| --- | --- |
| `semantic-tranche.json` | `140cf84aecee4fc062106d461596626a825bdb061c11e564e73c6e9525efdfaf` |
| `MANIFEST-semantic-r8.json` | `5e6afb04d99f7d20091c529453a3620f7e4d0db50167afe8c1efb56b1647502d` |
| `VALIDATION-semantic-r8.json` | `90e3ebf92a4467f68ecefee83c490aebf17e4c7c13d476ade2d229049c745312` |

All 27 manifest file hashes and all nine receipt evidence links match.
The local foundation copy and the original file at
`/tmp/cabol-baseline-r4-foundation-r8-astra-hard-fix/MANIFEST-r8.json`
both have the pinned digest
`b6b32d5e0bc812be4617fc86372228d00413bbdf36e4721ae46ce198ce7a6d86`.
Regeneration in a separate review copy is byte-identical. The supplied
package was neither edited nor used as a build directory.

## R7 repairs and adjacent fault checks

At `check_semantic_tranche.py` lines 57–74, recursive type checking now
requires two-element lists with exact Python `int` elements for the AST
span fields. `bool` and integral `float` elements do not satisfy that
contract. The named byte offsets and lengths retain their exact-integer
checks. Generic `span` fields can also hold evidence objects elsewhere in
the schema; full-record checks enforce the correct representation at each
such path. In particular, a malformed body span rejects before slicing.

A fresh recursive inventory finds all **18 AST span representations**,
covering **81 concrete arrays / 162 offsets**:

| Container | Span fields | Concrete arrays |
| --- | --- | ---: |
| `consumer.builder_binding` | `identifier_span`, `value_binding_span`, `value_expression_span` | 3 |
| `consumer.format_literal` | `span` | 1 |
| `consumer.instances[].producer` | `identifier_span`, `value_binding_span`, `value_expression_span`, `occurrence_span`, `argument_zero_span`, `format_span`, `body_span` | 56 |
| `consumer.assertions[]` | `span`, `builder_span` | 16 |
| `consumer.diagnostic_formatter` | `identifier_span`, `value_binding_span`, `value_expression_span`, `occurrence_span`, `literal_span` | 5 |

For each representation, an unchanged candidate first passes in a complete
review fixture. Five separate variants then replace all repeated spans of
that representation with integral floats, a Boolean element, a one-element
list, a three-element list, or an object. All **18 positives pass** and all
**90 negatives return exit 3 with `SEMANTIC_MISMATCH`**. This is grouped
coverage of the repeated spans, not 162 isolated offset tests.

A separate direct test of the unchanged schema function covers every
integer and Boolean group: all **40 numeric-alias groups reject**. Those
groups contain all 212 integer leaves and all ten Boolean leaves. The
unchanged candidate passes the schema function before each alias probe.

At lines 418–424, failed isolated compilation and execution now raise
`RuntimeError`. The CLI at lines 542–551 maps `AssertionError` to exit 3
and other exceptions to exit 2. The shipped negative predicate at
`test_semantic_tranche.py` line 284 requires exit 3 as well as the semantic
marker; arbitrary stderr text no longer establishes a semantic refusal.

Fresh complete fixtures establish normal positives before these faults:

| Fault with an otherwise unchanged candidate | Result |
| --- | --- |
| Remove the foundation from a fixture whose path contains both `AssertionError` and `SEMANTIC_MISMATCH` | Exit 2, `FileNotFoundError` |
| Isolated `ocamlc` exits 17 and prints both misleading markers | Exit 2, `RuntimeError` |
| Isolated `ocamlc` exceeds its internal 10-second timeout | Exit 2, `TimeoutExpired` |
| Compiler succeeds but its isolated executable exits 19 | Exit 2, `RuntimeError` |
| `ocamlfind` exits 17 and prints both misleading markers | Exit 2, `RuntimeError` |
| Git exits 17 and prints both misleading markers | Exit 2, `CalledProcessError` |
| Candidate file contains malformed JSON | Exit 2, `JSONDecodeError` |

None satisfies the shipped semantic-negative predicate. Coherent
foundation substitution, using the R7 invented bytes and their matching
candidate digest, returns exit 3 after an authentic positive in that same
fixture. Replacing only the local foundation also returns exit 3. These
checks preserve the distinction between unavailable evidence and false
semantic evidence; they do not assert a proof over every possible tool
fault.

The shipped loop at `test_semantic_tranche.py` lines 268–284 first runs the
original candidate against the authentic foundation in each selected
fixture. It changes the foundation only after the positive for index 36.
Thus the former separately handled foundation mutation receives the same
positive-before-negative treatment as the other 54 mutations. The shipped
compiler guard also has a same-fixture positive. The missing-foundation
guard is a separate setup test and is excluded from the semantic count.

## Receipt and split-run audit

Independent extraction of the immutable test constructors yields exactly
55 distinct mutation documents. Indices 0–35 retain the prior cases,
index 36 is the coherent foundation substitution, and indices 37–54 cover
the 18 span representations above, exactly once each. The receipt's ranges
are zero-based and half-open:

| Range | Intended mutations |
| --- | ---: |
| `[0,10)` | 10 |
| `[10,20)` | 10 |
| `[20,30)` | 10 |
| `[30,37)` | 7, including the foundation mutation |
| `[37,47)` | 10 span mutations |
| `[47,55)` | 8 span mutations |
| `[55,55)` with `SEMANTIC_TEST_SETUPS=1` | 0 semantic mutations; 2 setup guards |

The ranges contain every index 0–54 once, with no gap or overlap. The
receipt arithmetic is correct: **55 semantic refusals (exit 3), two setup
failures (exit 2), and 56 complete mutation/compiler-fixture positives**.
The last count is 55 mutation positives plus the compiler-guard positive;
it excludes the package-level checks at the start of each invocation.

The authenticated test log contains seven aggregate PASS lines, matching
the six mutation ranges and one setup-only invocation. It does not contain
individual case records or per-range labels. This review audited the
constructors, range commands, loop, hashes and aggregate receipt, then
replayed focused samples. It did not independently rerun all 55 submitted
mutations as a campaign.

The retained `inconclusive-monolithic.log` explicitly excludes the earlier
terminated `timeout --kill-after=5s 420 make -j1 semantic-test` attempt.
That attempt appears in neither the accepted command list nor the counted
mutation evidence. No monolithic suite was run during this review.

## Recursive schema and retained semantic evidence

The new inventory has **635 nodes**: 73 objects, 100 arrays, 240 strings,
212 integers and ten Booleans. Its **178 normalized groups** comprise
29 object groups, 32 array groups and 117 scalar groups. Every concrete
path and type matches the R7 inventory. The candidate differs from R7 only
in the schema version. The builder likewise changes only that version;
the independent OCaml witness is unchanged. A complete checker diff
confirms that the earlier source, AST, route, vector, product, dependency
and projection validation is retained.

The R7 review's recursive field-by-field map remains applicable with its
span-type gap removed. This review re-read those checks against the new
inventory. All record keys and semantic metadata remain constrained by
exact key sets, complete equality, or independent reconstruction:

| Record groups | Rechecked contract |
| --- | --- |
| Root, foundation, scope | Exact fields, source/schema pins, literal false acceptance, authenticated foundation path/digest, exact two four-entry scope lists. |
| Hosts | Five distinct canonical IDs and paths, exact kinds, pinned Git blobs, lengths and hashes; no supplied source bytes are trusted. |
| Source, purpose, procedure, linkage, line evidence | Exact host edge, `SPENDING`, complete physical lines, exact linkage boundaries/digest, five distinct ordered declaration selections. |
| Builder binding, format literal, instances, producers | Exact key sets and AST records; eight distinct call-derived identities; complete body/result bytes, hashes and lengths; exact call-to-argument-zero edges. |
| Assertions, diagnostic formatter, assertion helper | Eight exact ordered assertion edges, diagnostic role and literal false producer flag, all five diagnostic spans, exact helper meaning and pending parser status. |
| Route, vectors and their arguments, build registration | Complete command and three-line invocations, exact argv/redirections, labels, raw contexts, Booleans, hashes, registration occurrence and pending execution descriptions. |
| Product, open dependencies, projection | Exactly one product with five canonical host edges, all three exact dependency rows and ordered blocking fields, all five exact projection rows. |

Cardinality and order checks remain intact. Hosts and instances are the
two unordered identified collections; independently reversing both still
passes. Assertion edges, linkage selections, route words, vectors,
dependency rows and fields, and projection rows retain their checked
orders. Thirteen sampled earlier mutation cases, each paired with an
unchanged positive, all return exit 3. The sample covers host identity,
the nearby diagnostic formatter, coherent body swapping, route truncation,
duplicated vectors, expectations, Dune evidence, duplicate
linkage selections, invented products, dependencies, foundation metadata
and numeric Booleans.

Independent source replay reconstructs the five physical hosts from the
pinned Git commit: the 3,601-byte CABOL contract, 43,841-byte OCaml consumer,
10,116-byte Dune input, 359,303-byte integration script and 25,886-byte
retained UPLC golden. All canonical host IDs, blob hashes and lengths
match. A separate `splitlines(keepends=True)` scan checks the complete
purpose `[164,197)`, procedure `[1445,1472)`, Dune registration
`[2860,2882)`, linkage `[1186,1445)` and compile-command
`[187892,188101)` spans and hashes. All five selected linkage lines match.
This is a selected layout, not a complete declaration census.

The separately compiled compiler-libs witness again emits 531 records:
247 literals, 87 bindings and 197 applications. The builder identifier,
binding and expression spans remain `[32725,32741)`, `[32721,33470)` and
`[32742,33470)`. The format literal span is `[32764,33465)`; its decoded
value is 697 bytes with SHA256
`d6cc0033e8eb040efee8643e801c55a3fb68df863de4d69c589f23a539c43183`.

All eight direct calls retain their exact assertion/call/body-literal
edges. Independent compilation and execution of each raw OCaml literal
slice reproduce every complete result and its hash. Body lengths are
`[27,29,90,35,37,30,33,32]`; result lengths are
`[722,724,785,730,732,725,728,727]` in source order. Source inspection
confirms that `assert_parses` accepts `Ok _` from `Parse.parse_string` and
sends `Error err` through `Parse.format_error` to the separate error
formatter and `assert_failure`. The diagnostic formatter is not a source
producer. These are source and assembly facts; CABOL parser acceptance
has not been replayed.

The full compile-command occurrence still contains the 14 source-level
words after `dev_run`, including the source and golden paths,
`--source-map --source-map-file "$MAP_SINK" -O ${OPT_LEVEL:-1}`, and the two
redirections `>/dev/null` and `2>&1`. Independent reconstruction checks
their exact order and bytes. Shell expansion and status remain pending.

The four complete source-level `run_test` invocations retain spans
`[188199,188404)`, `[188658,188852)`, `[188852,189046)` and
`[189046,189242)`, their exact hashes, labels, artifact arguments and raw
`build_spending_ctx` / `build_txinfo` expressions. Their redeemers are
`Constr 0 [I -1]`, `Constr 0 [I 0]`, `Constr 0 [I 5]` and
`Constr 0 [I -2]`; the source expectations are respectively
`true`, `false`, `false`, `false`. No shell or evaluator execution follows
from those records.

The product still links the source assembly to the canonical source,
consumer, build, route and retained-golden hosts while explicitly leaving
the compiler artifact link pending. The three dependency identities remain
`dep:cabol-parser-execution`, `dep:cabol-uplc-route` and
`dep:cabol-runtime-vectors`, owned by the CABOL lane under
`semantic-replay`. Their complete questions, evidence requirements,
blocking fields and reason codes match the intended open obligations.
All five projection rows retain `candidate-projection` status.

## Commands, evidence and limits

All commands ran in the separate review directory or its package copy.
Only bounded Python checks, compiler-libs helper builds and isolated
literal assemblies ran. The source probe was re-read and reused from the
R7 review; its R8 results are freshly generated. The focused review driver
was written separately and does not change the supplied checker.

- `timeout --kill-after=5s 120 make -j1 semantic-check`: exit 0;
  byte-identical regeneration, independent checker and receipt checks pass.
- `timeout --kill-after=5s 90 python3 -B source-probes.py`: exit 0;
  five pinned blobs, physical lines, 531 AST records and eight isolated
  assemblies pass. Helper compilation is bounded at 20 seconds and each
  isolated compile/execution at 10 seconds.
- `timeout --kill-after=5s 120 python3 -B focused-probes.py spans`: exit 0;
  18 CLI positives and 90 semantic refusals; 40 direct schema-alias groups
  reject. Every CLI invocation has a 35-second bound.
- `timeout --kill-after=5s 120 python3 -B focused-probes.py faults`: exit 0;
  six CLI positives, seven setup failures and two foundation semantic
  refusals. The compiler timeout is an intentional fault injection.
- `timeout --kill-after=5s 120 python3 -B focused-probes.py samples`: exit 0;
  13 paired earlier semantic mutations reject; the reordered-collections
  positive also passes, for 14 positives total.
- `MUTATION_START=36 MUTATION_END=38 timeout --kill-after=5s 120 python3 -B test_semantic_tranche.py`:
  exit 0; the exact shipped foundation and first span mutation pass their
  positive/negative contracts.
- `MUTATION_START=55 MUTATION_END=55 SEMANTIC_TEST_SETUPS=1 timeout --kill-after=5s 120 python3 -B test_semantic_tranche.py`:
  exit 0; the exact shipped compiler and missing-foundation setup guards pass.

Raw evidence is retained under
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/cabol-semantic-r8-independent-review-54ckmnpv`.
It includes immutable start/end hashes, R7-to-R8 diffs, recursive inventories,
mutation range/path coverage, all numeric-alias groups, the focused driver,
each fixture and its stdout/stderr, per-run results/logs, the source probe,
pinned blobs, compiler-libs records, isolated sources/executables and source
and assembly summaries. Candidate-only mutation fixtures intentionally omit
the receipt, as the supplied tests do; immutable package authentication is
checked separately.

This review does not repeat the full R7 178-group wrong-value audit or run
the full R8 mutation campaign. It combines the unchanged recursive
validation audit, fresh all-span probes, sampled earlier mutations,
adjacent setup faults and fresh source/assembly replay. No observed setup
failure is counted as a semantic refusal.

The accepted partial evidence remains five physical hosts, eight complete
source assemblies and assertion edges, one complete compile-command
occurrence, four source-level runtime assertions, one retained golden and
five projection rows. Parser acceptance, generated-artifact reproducibility,
exact UPLC/Flat/CBOR and source-map producers, CEK outcomes, shell execution
and status propagation, whole-host classification, global route coverage,
and the remaining source/copybook/consumer/shared-dependency census remain
open. This tranche does not close the 526 source/copybook obligations,
qualify PREP_CEK, lift Wave 6, or establish Stage 0 completion.

The migration ledger was already modified when review began. It was not
edited or staged. Its starting and ending SHA256 is
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
The three supplied input hashes and all package file contents remain
unchanged at review end. Only this report is included in the review commit.
No push was performed.
