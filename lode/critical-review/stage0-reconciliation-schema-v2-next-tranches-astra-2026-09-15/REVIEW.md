# Frozen work order: constructor and direct-proof qualification

**Proceed with this bounded implementation tranche. The overall schema is not accepted.**

This is a read-only Astra design review of exact candidate
`6a7a180681c753c20078cd24215f36893d1d6674` in
`/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
The candidate remains clean and unchanged. The accepted 6a checkpoint resolves
only the preceding analysis/provenance permanent-test rejection.

The active locked-five-language goal, applicable project instructions, original
schema-v2 design, all ten preserved schema implementation/checkpoint reviews,
accepted 4ed checker review, and referenced Karda R8 rejection were consulted.
There is no applicable CONTEXT.md along the working paths. The goal tool returns
no separate active goal object; the goal file controls. `immutable-inputs.json`
records exact candidate file and preserved schema-review hashes.

This work order is for **Luna implementation, then fresh independent Astra
review**. It follows the current goal's provider rule. No GLM, ZCode, Sol,
frontend implementation, compatibility expansion, catalog enrollment, integration,
push, or deployment belongs to this tranche.

## 1. Reconstructed current failures

The historical “10 false accepts” are precisely the ten mutations below. The
original collector and results are preserved here as
`historical-probe_proof_bindings.py` and `historical-fdb-proof-results.json`.
They originally used the fdb-era runtime fixture. The new collector uses the
current `runtime_authority_fixture()` with all required runtime identities intact.

Every mutation below still returns **zero errors / status 0 through all seven
paths** at 6a. The positive control also passes every path. The result is 77 calls:
70 false accepts plus seven expected accepts, zero exceptions, zero ledger writes.

| ID | Exact mutation relative to the valid current fixture | Missing obligation |
|---|---|---|
| C01 | `producers[0].source_sha256 = "1" * 64` | Constructor source hash agrees with its resolved source and proof. |
| C02 | `producers[0].host_ref = "absent"` | Constructor host resolves and equals the proof's host. |
| C03 | `producers[0].type = "Other"` | Constructor, proof, and product have the same exact type. |
| C04 | `producers[0].output_ref = "absent"` | Constructor output resolves and equals the proof's output identity. |
| C05 | `producers[0].output_sha256 = "1" * 64` | Constructor output hash agrees with proof and exact output content. |
| C06 | Constructor `span = {byte_start:10000, byte_end:10001}` | Constructor span is a real nonempty range in its host. |
| C07 | Proof `constructor_span` gets the same out-of-bounds range | Proof span is valid and identifies that constructor. |
| C08 | `product_proofs[0].host_ref = "absent"` | Proof host resolves and agrees with constructor/source binding. |
| C09 | Proof `constructor = "Fixture.Data.Int 999"` while the host slice is `Fixture.Data.Int 0` | Declared expression bytes equal the enrolled host slice. |
| C10 | Constructor gets an `arguments` entry resolving to its own output product `data-zero` | Constructor input provenance participates in cycle checks. |

Seven independently exercised entry points:

1. `schema.validate_authority`;
2. the real `checker._load_catalog_authority`;
3. `checker.validate_document`;
4. `schema.audit_document(..., final=False)`;
5. `schema.audit_document(..., final=True)`;
6. `checker.main(["--repo", temporary_root, "--stage0-audit"])`;
7. `checker.main(["--repo", temporary_root, "--audit"])`.

Each public fixture has its own temporary Git source commit, preflight, authority,
catalog, and scratch ledger. Its physical host remains an OCaml `.ml` file at the
known CABOL-owned path `src/cabol.ml`. Expected rows come from the actual
`expected_document`. Each coherent malformed enrollment is separately repinned;
only fixture catalog/authority path/hash constants change in memory. Loaders,
expected-document construction, and audits are never replaced. Direct
`validate_document` uses matching expected metadata, so unrelated frozen-field
errors cannot establish rejection.

**Trust boundary:** these failures concern structural admission and subsequent
use of controlled malformed authority packages. They do not demonstrate that a
submitted ledger can replace the production catalog. Production trust-root bytes
and pins were not changed. C10 asserts impossible provenance; its contradiction
with the literal constructor is also invalid, but the independent graph obligation
must reject a faithfully represented cyclic producer graph as well.

The adjacent bounded probe finds 15 further malformed cases accepted on all seven
paths: conflicting `direct_construction_evidence`; an unrelated `compile-call`
selected as the direct-proof producer after removing the constructor registry;
proof and producer source references both redirected to non-host program bytes;
a foreign proof qualifier silently ignored; and deletion of producer kind,
source hash, host, span, type, output reference/hash or proof host, constructor
span, constructor text, or type. These are manifestations of the same missing
closed constructor-proof contract, not separate implementation tranches.

Current valid controls pass all seven paths (35 calls): unchanged constructor;
consistently renamed output identity with equal bytes; host `content_ref`; source
`content_ref`; and a separately identified equal-byte host selected consistently
by producer and proof. They prevent fixes based on hardcoded IDs, names, or inline
content only.

One exploratory alleged positive, a `content_ref` *inside another content_registry
record*, was rejected. That fixture removed the required encoding and also relied
on recursive registry resolution that the present format does not provide. It is
an invalid control, **not a product finding or a requirement to add recursive
content resolution**. Its original result remains in `adjacent/`. The corrected
source/host reference controls are retained in `controls/`.

## 2. Exact ownership and ACL

Controller must verify the worktree remains idle, clean, and based at the exact
SHA above before assigning it to one Luna writer. Continue the existing
controller task branch; preserve all earlier partials and evidence. Do not use a
frontend worktree or another writer's checkout.

Only these two files may change:

```
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

No checker, migrator, Makefile, production authority/catalog, ledger, frontend,
source fixture, or archived review edits. Inline small fixture builders in the
existing schema test module. Do not perform an unrelated module split during
this correctness tranche. If a concrete necessary correction falls outside this
ACL, retain the failing probe and obtain an Astra/controller scope decision;
do not bypass a public path or broaden the ACL silently.

## 3. Frozen structural trust rule

The shared checker verifies exact admitted structure and links. The independently
accepted language package remains responsible for constructor semantics and for
whether serialized result bytes actually denote the claimed typed result.
Matching hashes alone never proves a language-level transformation. Do not add
an OCaml interpreter, a constructor-name whitelist, a serializer, a general COPY
or formatter evaluator, a candidate-selected verifier command, or `trusted:true`
as a new trust root.

Use the existing v2 schema with one canonical direct-construction form:

```
product.direct_construction = {"proof_ref": <nonempty local proof ID>}
```

The product must have exactly one of its ordinary occurrence producer or this
object. Validate presence and shape, not truthiness. Reject null, Boolean,
number, string, list, empty/malformed objects, dangling references, and competing
live provenance facts. Do not add new alias adapters. The unreleased direct
proof path uses the canonical spelling; legacy/competing
`direct_construction_evidence` must not create a second interpretation.

A referenced direct proof must satisfy this contract:

- `producer` resolves **in this authority's producers registry**, not by trying
  both producers and occurrences for the same string. Ordinary application
  results continue to use ordinary `product.producer`. An actual application
  already modeled as an occurrence must not gain a second unchecked constructor
  interpretation through a direct proof.
- Producer kind is an explicit admitted `direct-constructor` or
  `language-sidecar`. Both kinds need the same exact provenance bindings below;
  relabeling a constructor as sidecar cannot bypass them. Apply this contract to
  producers used for direct products, not unrelated virtual-host derivation
  producers with a different role.
- Producer fields `source_ref`, `source_sha256`, `host_ref`, `span`, `type`,
  `output_ref`, and `output_sha256` are mandatory and typed. Proof fields
  `source_ref`, `source_sha256`, `host_ref`, `constructor_span`, `constructor`,
  `type`, `output_ref`, `output_sha256`, `owner`, and `work_package` are mandatory
  and typed. Proof `constructor` is the exact expression text, including for a
  language-sidecar constructor operation; it is not interpreted by this checker.
- Source, host, and output resolve through the owning authority's registries.
  Inline content and already-supported source/host content references work.
  No fallback by equal local ID, equal content hash, or candidate pathname.
  These local proof fields do not introduce foreign reference syntax; reject
  unsupported proof/producer namespace qualifiers instead of ignoring them.
- The constructor source record identifies the exact host bytes containing the
  expression. Its decoded bytes equal the selected host bytes. Its source hash
  agrees with both records. Other inputs are separate source/product arguments,
  not a substitute source record for the constructor expression.
- Producer and proof host identities match. Their expression ranges match,
  are nonempty, use integer bounds excluding Boolean values, and fit the
  decoded host. The exact host slice equals UTF-8 bytes of `constructor`.
  Preserve physical census ownership and existing virtual-origin checks.
- Producer, proof, and product type agree exactly; omitting proof type cannot
  inherit the product type and bypass this check. Where output content declares
  a type, it also agrees.
- Producer and proof output IDs agree and resolve to enrolled output content.
  Their SHA-256 values agree with its decoded bytes and declared hash/count.
  Output identity remains distinct from its hash: equal bytes do not make two
  selected IDs interchangeable without updating the actual links consistently.

A canonical direct-product producer has an explicit `arguments` inventory.
Each supplied input is a distinct indexed source or typed-product resolution with
its role and actual argument span inside the constructor expression. Use existing
source/product identity and content machinery; typed-product arguments use the
same enrolled namespace/type rules as occurrence arguments. Primitive literal
inputs may be captured as exact source-token records with a literal role; do not
claim those tokens are full CABOL programs. The scalar `0` in the existing
`Fixture.Data.Int 0` control must therefore have its own literal input record.
Do not silently omit inputs or interpret missing/null arguments as an empty list.
A genuinely nullary constructor has an explicit empty inventory and an
independently admitted nullary construction; no bare arity flag can erase a
known argument. Unsupported/unproved construction remains an exact open
consumer dependency, not a closed direct product.

Build complete provenance from ordinary occurrence inputs, direct-product
producer inputs, and declared product dependencies. Preserve every output of one
producer. Resolve nodes by `(authority, kind, local_id)`. Reject local self cycles,
multi-product cycles, and cycles mixing constructor, ordinary, local, declared,
and qualified edges. A chain using identical local IDs in different authorities
must remain valid. Do not run one incomplete graph locally and another incomplete
graph for catalog contexts. Share edge construction where practical.

This freezes the local producer/proof distinction rather than expanding a
compatibility surface. Existing fixtures that relied on a skeletal sidecar or the
ambiguous occurrence fallback must acquire faithful constructor records and actual
input spans, while preserving their original positive/negative semantic
assertions. In particular, retain a real cycle regression when repairing the
old direct-occurrence cycle fixture; an unrelated missing-field rejection must
not replace its graph assertion.

## 4. Minimum permanent TDD matrix

Add these named test methods (or equivalently explicit methods with a retained
case-ID mapping) to `OccurrenceSchemaV2Test`:

- `test_constructor_proof_public_matrix`;
- `test_constructor_proof_valid_controls`;
- `test_constructor_proof_argument_graph`.

Required coverage:

1. C01–C10 above as exact coherent mutations. Preserve their names in subtests.
2. All 15 adjacent cases described in section 1, with the new canonical positive
   fixture. Include both ordinary/direct producer supplied, neither supplied,
   missing/null/malformed direct-construction object, and unknown proof/producer.
3. Mandatory string/identifier fields: absent, null, true, false, integer, list,
   and map. Hash fields additionally test malformed hash and a well-formed wrong
   hash. Required spans: absent, null, malformed container, Boolean bounds,
   negative start, zero width, reversed bounds, and out-of-range end. Require
   structured errors, never Python exceptions.
4. Five valid controls above, plus a faithful nonempty typed constructor/sidecar
   chain and a genuine nullary constructor control. A constructor using source
   and typed inputs retains both roles. Shared checker acceptance is not a claim
   that a real language compiler ran during these fixture tests.
5. Producer-input graph: local self cycle; two-constructor cycle; mixed ordinary
   and constructor cycle; qualified cycle; declared/inferred mixed cycle;
   multiple outputs from one producer; valid DAG; and same local IDs across two
   enrolled authorities. Negative source spans and sink identities must remain
   accurate so the cycle diagnostic is the reason for rejection.
6. Fixed-catalog authority/proof substitution must reject without fixture
   repinning. Keep this distinct from separately controlled malformed-enrollment
   tests. A candidate cannot enroll its own replacement proof by hashing it.

Run C01–C10 and representative members of every additional semantic/shape family
through all seven paths listed above, using one actual temporary Git enrollment
helper where practical. Both CLI flags get independent assertions. For matrix
shape subcases that share exactly the same public guard, exercise the complete
shape set directly and retain list/map/null plus a valid case through each public
path; do not trade away the seven public-path C01–C10 rows. Exercise complete
qualified context through the real catalog loader as well as direct validation.

Every negative requires its intended constructor/proof/type/identity/span/cycle
diagnostic. `assertTrue(errors)` and `status != 0` alone are insufficient. Controls
require exactly zero errors/status on every path. Recompute semantic digests,
content metadata, receipt payload bytes whenever changed, authority/catalog
hashes, and fixture pins. Keep expected-document metadata coherent. Hash each
scratch ledger before and after public validation.

Independent Astra must disable each new semantic predicate narrowly, leaving
payload/hash/pin checks intact, and show its permanent test fails. Inject at the
selected public path so a failure in an earlier loader does not substitute for
both CLI paths. Remove all redundant implementations of the same predicate only
when needed to test that predicate; never disable an entire validator as the
sole sensitivity proof. Preserve exact mutation sources and valid controls.

## 5. Commits, gates, and stop boundary

**Red commit:** add faithful canonical constructor controls, case matrix, and
specific diagnostics before changing production checks. Correct only supporting
metadata in pre-existing fixtures whose semantic assertion remains unchanged.
Record the original 6a acceptance of C01–C10, exact red command output, and red
commit SHA. Do not call a pre-existing hash mismatch a red semantic regression.

**Green commit:** implement the frozen contract and graph edges in the schema
file only. No compatibility adapter or unrelated refactor. Run the focused tests,
then the existing pure Make gate once under the controller's campaign lease.
If refactoring is necessary, commit it separately and repeat affected gates.

Run from the task worktree, using the existing Nix-provided tools (no environment
change is needed). Exact focused commands after the named tests exist:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_proof_public_matrix
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_constructor_proof_argument_graph
PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-locked-surface-reconciliation-schema
git diff --check 6a7a180681c753c20078cd24215f36893d1d6674..HEAD
git diff --check
git status --short --untracked-files=all
git rev-parse HEAD
git diff --name-only 6a7a180681c753c20078cd24215f36893d1d6674..HEAD
```

The pure target currently runs 48 legacy tests plus 74 schema tests. Retain that
coverage and add the new matrix. Its recipes already bound legacy tests at 60s
and schema tests at 120s. Do not change timeout or semantic assertions to conceal
a failure. No Dune/Lean/compiler build or root ledger-generation target is needed
for this shared structural change.

Freeze exact red/green SHAs, full two-file diff, source/fixture hashes, all commands,
outputs and exits, and candidate clean status. Stop writer edits. A new Astra
high/xhigh reviewer must accept the immutable delta, reproduce the constructor
matrix with valid controls, inspect graph completeness and trust boundaries, and
perform the narrow sensitivity checks before any later tranche or integration.
A rejection goes back to Luna for a new bounded correction and fresh review.

Passing this gate means **constructor/direct-proof structural qualification
only**. It does not mean language-sidecar acceptance, observed real executions,
complete schema acceptance, Stage 0 exit, or migration-ledger closure.

## 6. Subsequent bounded tranches, not run here

Proceed sequentially from independently accepted commits. Freeze exact inherited
SHA and a separate ACL/work order for each; no automatic progression across an
unreviewed semantic change.

**P — Pinned real-source semantics.** Normally a tests-only tranche in the schema
test module; a small committed fixture manifest/helper is allowed only after
Astra freezes that additional ACL. Replace placeholder source tests using exact
Git bytes at `e6827f7ef3aca40b685f08f7de10c36af280540e` and actual application and
argument spans. Required four cases and provenance are already preserved in
`/tmp/schema-v2-correction-probes.zklvug6x/pinned-fixtures/manifest.json` and its
CABOL/Karda correction plans:

- `test/test_negative.ml`: actual `assert_compile_fails` application at
  bytes 5624..6010, source argument 5704..6010, decoded program 302 bytes.
  Parsing must succeed; the broad catch swallows its own `assert_failure`, so
  compile expectation is unknown, with an owned reason/dependency.
- `test/karda/test_installed_source_truth_client.ml`: the extracted generated
  client is a virtual host. `Narrowing.split` consumes the 103-byte source and
  requires `Ok (Some split)`. The later `Narrowing.compile` consumes the projected
  typed split plus its separate labeled path and requires `Invalid_argument`
  with the KARD-E2612 prefix. Keep complete result/projection types and both
  actual applications. A callee-only span is not an application.
- The separate hidden-public-symbol generated client in that same pinned file
  requires host-language compilation refusal and the asserted diagnostic. It is
  not a source-language Narrowing refusal.
- `test/karda/clients/ox_fl_w2_compile_located_client.ml:47`: exact empty source,
  nonempty application/literal spans, static expected Invalid_argument with the
  asserted message; unobserved until authentic receipt retained.

Verify full-file/blob hashes and extraction offsets, not string membership only.
Keep expectations, observations, guards, OR predicates, and swallowed handlers
separate. Pair faithful controls with coherent false product/phase/domain/span/
source mutations against an unchanged trusted source authority. Exercise source
projection, loader, document, and both audits. No large language census is enrolled
by these test fixtures. If a necessary schema representation is missing, freeze
that narrowly identified schema/test correction under Astra before implementation.
Astra must review source truth and mutation sensitivity before progression.

**M — One-shot migration conflicts.** Minimal ACL:
`migrate_locked_surface_reconciliation.py`, the existing schema test module, and
`locked_surface_occurrence_schema.py` only if its conversion function needs repair.
Retain red/green conflict tests for nested v1 consumer v2 outcomes, v2 containing
nested v1 reconciliation, `consumer_reconciliation` alias conflicts, and
contradictory top/nested v2 outcomes. Reject ambiguous live facts at every admitted
structural location; confine historical facts to the immutable migration envelope.
Validate malformed shapes and duplicate consumer identities rather than dropping
them. Pair coherent equal facts and deterministic conservative conversion with
these negatives. Input/output same-path, hard-link and symlink aliases must reject;
source input and pre-existing output stay unchanged on failure. Use actual
`--input`/`--output` CLI paths in temporary Git/scratch space with 20s child bounds.
A standalone supplied `trusted:true` receipt remains unverified; genuine later
qualification must use the independently enrolled authority, not migration's
opinion. This is one-shot unreleased data repair, not a new compatibility layer.
Astra reviews the exact conflict grammar, preserved bytes, deterministic output,
and valid controls before progression.

**R — Permanent original 92-case acceptance matrix.** Preserve the original case
identity/expectation set in
`/tmp/schema-v2-correction-probes.zklvug6x/expected-92.json`: 27 schema + 47 extra +
18 CLI cases. The source-faithful adaptations and strict set/count gate live under
`/tmp/schema-v2-faithful-matrix-7bs5c8ty/`. Port their intent into permanent tests;
do not run or depend on `/tmp` scripts from CI. Freeze a minimal test/helper/Make
ACL if the matrix needs its own module. Exact IDs, count, and expected set must
be checked. Retain source-valid positives, coherent resealed negatives, current
explicit runtime identities, and public-path invariance. An old fixture that lacks
now-required identities needs faithful metadata repair with preserved expectations,
not weaker validators or a changed expected result. Existing scoped constructor,
source, migration, graph, and shape matrices remain additional coverage; full92 is
not a replacement. Astra reviews exact case mapping and test sensitivity.

**A — Final independent schema acceptance.** Freeze the entire package from
`62c5ae19f9863b4fae6cfba67aece75ca65205fa` through the final candidate, including all
original seven-file ACL changes and later separately approved test files. Fresh
Astra xhigh review must audit the complete original design §§1–10, all preserved
findings and repairs, production pin/catalog boundary, all source/product/virtual
ownership, evidence/outcome semantics, dependency closure, migration conflicts,
permanent full92, and actual public loaders/CLI. Run the pure Make target and the
retained independent acceptance matrices under bounded controller scheduling.
Keep the known legacy CardaLog loader refusal distinct from language acceptance;
no obligation to add compatibility support is created. Preserve dirty production
ledger bytes. An immutable accepted report is required before controller-owned
integration; integration edits require focused re-review. Schema acceptance still
does not imply acceptance of any previously rejected language census or global
Stage 0 closure.

## 7. Evidence and commands actually run

From the frozen candidate worktree:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 \
  /tmp/schema-v2-next-design-6yvH8T/probe_constructor.py \
  --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 \
  --output /tmp/schema-v2-next-design-6yvH8T/historical10
# exit 0 collector: 11 cases, 77 calls; 10 false-accept cases on every path.

PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 \
  /tmp/schema-v2-next-design-6yvH8T/probe_constructor.py \
  --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 \
  --output /tmp/schema-v2-next-design-6yvH8T/adjacent --extras
# exit 0 collector: 17 cases, 119 calls; 15 malformed accepted cases;
# one invalid alleged control rejected, as explained above.

PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 \
  /tmp/schema-v2-next-design-6yvH8T/probe_constructor.py \
  --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 \
  --output /tmp/schema-v2-next-design-6yvH8T/controls --controls
# exit 0 collector: 5 valid cases, 35 calls; all expected accepts.
```

Use a fresh `--output` path to replay; each case intentionally retains its Git root.
Every Git subprocess has a 15s limit. Collectors exiting 0 means collection
completed, not that false acceptance is acceptable. Detailed results and fixture
bytes are in each output directory; root `.log` files retain stdout. All 231 calls
completed without exceptions or ledger writes. Candidate SHA/status were checked
again afterward. No Make/full suite, Dune, Lean, real compiler execution, pinned
source tranche, migration tranche, full92 tranche, or later acceptance tranche ran
in this design task. No checkout file or commit changed.
