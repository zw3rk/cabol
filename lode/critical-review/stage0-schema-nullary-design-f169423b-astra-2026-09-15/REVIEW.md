**Keep nullary direct construction open in the current two-file tranche.** A candidate-local classification record cannot establish an empty input inventory. Admission needs an independently accepted language producer and an immutable inventory selected through the controller's trust boundary. Neither exists in the inspected path.

Inspected clean SHA: `f169423b00a2ab558254c981a49563473465a26d` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. Authority: applicable repository instructions, preserved e551 review, and the frozen constructor/direct-proof work order in `stage0-reconciliation-schema-v2-next-tranches-astra-2026-09-15/REVIEW.md`. No applicable `CONTEXT.md` was found. This is a bounded design assessment, not acceptance of the tranche or the complete schema.

1. **What the current code proves and fails to prove**

`locked_surface_occurrence_schema.py:1344–1374` compares the candidate's producer/proof fields with another record in the candidate's evidence registry. It requires that record's `argument_spans` to equal `[]`. The comparison establishes internal agreement; it does not establish source truth.

At lines 158–303, `_evidence_map` authenticates content length/hash and checks identity fields. Only `kind="receipt"` requires canonical JSON payload equality with outer facts. A `classification` may carry arbitrary content. `trusted=True`, `tool="constructor-admission"`, a matching source hash, and owner/work-package labels do not identify an independently admitted producer. Changing the content to canonical JSON would bind its bytes to its claims, but would not make the claims true.

A fresh bounded direct-validation probe kept the host and expression `Fixture.Data.Int 0` unchanged:

| Case | `validate_authority` result |
|---|---|
| Honest literal argument at bytes 95–96, selecting `literal-zero` | `[]` |
| Empty producer arguments; classification retains known argument span | Intended erasure error |
| Empty producer arguments **and empty classification argument spans** | **`[]` — false acceptance** |
| Same empty claim, with arbitrary classification content | **`[]` — false acceptance** |
| Same-byte new `kind=literal` source ID substituted for `literal-zero` | **`[]`** |
| Same-byte `kind=program-source` substituted while role changes to `source` | **`[]`** |

The current negative test covers an inconsistent pair, not the coherent forgery. The two source controls also establish that bytes/kind checks do not freeze the expected source identity or role. These are direct-path observations only; this design task did not replay the seven public paths.

The production loader already has a useful independent boundary: `check_locked_surface_migration_ledger.py:841–900` checks a code-pinned catalog hash and each authority's enrolled hash. That prevents candidate replacement **after enrollment**. It does not make a coherent, newly enrolled false classification true. A fixture that repins its own mutated authority is a structural-admission test, not evidence that production catalog trust was bypassed. `validate_authority` without an independent context also inserts the supplied root into its context at lines 1076–1079; that default is not an admission decision.

2. **The future explicit evidence contract**

Use one complete input-inventory certificate for both nonnullary and nullary construction. Nullary is derived from an accepted inventory with zero source-level operands, not a separate candidate flag. A zero-operand value reference or partial application is not automatically a nullary construction; the language producer must establish the operation form and resolved constructor declaration. Context/import dependencies remain present even when operands are empty.

The following is a proposed exact record shape, requiring a separately frozen producer/enrollment package before production admission:

| Field | Required value and check |
|---|---|
| `schema` | `cabol.family.constructor-input-inventory/v1` |
| `subject` | Exact `{namespace, kind:"producer", local_id}`; matches the direct-proof producer |
| `proof_ref`, `product_ref` | Exact local enrolled proof and product identities; no spelling/hash fallback |
| `source` | `{source_ref, sha256, bytes}` for the complete expression-host source; equals enrolled decoded source identity/content |
| `host` | `{host_ref, sha256, bytes}`; equals the selected physical or authenticated virtual host |
| `expression` | `{syntax_id, span:{byte_start,byte_end}, text_sha256}`; exact independently inventoried occurrence, nonempty in-bounds integer span, and host-slice hash; proof `constructor` remains exact display text only |
| `operation` | `{language, form:"direct-construction", declaration_ref, result_type}`; declaration is an enrolled namespaced source/import identity, not its printed name; type matches producer/proof/product |
| `arguments` | Ordered complete array of the entries below, including every source-level operand and its role; never infer missing/null as `[]` |
| `support_inputs` | Exact ordered identities and digests for source/virtual derivations, signatures, imports and configuration used by the semantic producer |
| `producer_identity` | `{tool_id, tool_commit, toolchain_sha256, configuration_sha256}` matching the controller-admitted producer configuration; descriptive fields alone do not confer trust |
| `source_pin` | The independently enrolled source/census pin |

Each argument entry has `index`, `role`, `syntax_id`, `span`, and `resolution={namespace,kind,local_id}`. The role and index come from the accepted inventory. Labelled/optional operands need their exact label in that inventory when the source language has labels. Typed-product inputs additionally bind the enrolled product type. Source inputs bind `content_sha256` and one explicit derivation:

- `origin={kind:"host-slice",host_ref,span,sha256}` for an exact raw token/source slice; or
- `origin={kind:"language-derivation",derivation_ref}` for decoded literals, assembled source or other transformed values, with independently accepted input/output links.

Do not force decoded string/program bytes to equal raw quoted tokens or variable-reference bytes. The current literal-zero case is a raw token and can use `host-slice`. A typed-product argument uses product provenance, not equality between serialized result bytes and its source expression.

Serialize the whole inventory as strict canonical JSON with declared hash/count. Reject duplicate keys, unknown fields, malformed spans and duplicate/missing identities. Parse the **evidence JSON**, never `proof.constructor`. If outer fields duplicate payload facts, require exact equality; preferably reference the immutable payload once. Replace the use of generic `classification/not-applicable` for this capability with this explicit inventory contract. `not-applicable` must not be interpreted as nullary.

This certificate shape supplies an auditable statement, not a truth oracle. The required independent trust chain is below.

3. **Trust and enrollment rules**

- The controller selects an already independently reviewed language producer, exact toolchain/configuration and source pin. The candidate supplies no executable, verifier command, admission predicate, trusted flag or authority override.
- The producer parses/typechecks the actual host language and supplies the complete expression/argument inventory and constructor identity. Its independently accepted checker or reviewed source evidence establishes completeness and nullary form. Shared schema code only checks records, identities and provenance; it does not infer arity from bytes, whitespace, names, or a constructor whitelist.
- Enroll the exact inventory bytes through the existing externally pinned catalog **after** the language package and its evidence are accepted. The catalog entry's actual reviewed capability must cover this inventory/operation, not merely have a nonempty `review_reference` string. No self-reference to the candidate's changing authority hash is needed inside the payload; the catalog owns that hash externally.
- The candidate's evidence reference is a lookup key into that admitted set, not permission to create or replace an admission. Compare the full argument vector and selected source/product identities with that accepted inventory. Missing admission fails closed. Supplied `trusted_authorities` from a test fixture are controlled test input, not proof of real enrollment.
- Mutating candidate arguments and candidate evidence together must not mutate the accepted inventory or its pin. A replacement inventory requires a new controller-owned review/enrollment decision. If all trust anchors are intentionally replaced with attacker facts, no structural hash checker can recover source truth; that is exactly why independent producer acceptance is required.

With the accepted `Fixture.Data.Int 0` inventory retaining argument 0 at bytes 95–96 and `literal-zero`, the empty vector differs and rejects. A true nullary control can pass only against its own independently admitted complete zero-operand inventory. No name-based special case is involved.

4. **Source identity is stronger than byte equality**

An argument's identity is the full enrolled `(authority, kind, local_id)` selected at an exact source occurrence, with its admitted role and origin. Its byte digest is an additional binding, not its identity. Two `0` literals, two equal-byte hosts, or a program-source and a token can share bytes while having different provenance. A duplicate candidate record with `kind=literal` does not inherit the admitted argument link.

Compare candidate selectors to the accepted inventory and require the source record's admitted origin to match that occurrence. Do not fix the present counterexample with a literal-ID whitelist or by requiring only `kind=literal`: both merely move candidate-controlled labels. Consistently renamed IDs or a different equal-byte host can be valid under a separately accepted complete enrollment. They are not interchangeable under an unchanged enrollment. This preserves the frozen renamed-output and equal-byte-distinct-host positive controls when all their actual links are correctly and independently enrolled.

5. **What fits the present two-file tranche**

The authorized files remain `scripts/test/family/locked_surface_occurrence_schema.py` and `scripts/test/family/test_locked_surface_occurrence_schema.py`.

Within that boundary, reject empty-argument direct products lacking independently admitted inventory. Since the current path supplies no such admission and the tranche excludes a producer/catalog change, **do not admit any closed nullary direct product yet**. Retain the real source host/expression and represent its consumer input with the existing open resolution and an owned dependency. Give the dependency the exact row/consumer, owner/work package, source reference/span and question: establish complete constructor operands, resolved nullary form and typed result. Final audit must continue to reject unresolved dependencies. Do not fabricate a dummy input, output, ordinary producer or observed classification to obtain green tests.

The draft inventory decoder can be tested as a pure structural contract in these two files if useful, but it cannot activate admission by taking trust from the same candidate. Threading a new independently verified admission capability through all public paths and enrolling a real producer requires a separately approved package; it must not be hidden inside the two-file correction.

The frozen work order requested a genuine admitted-nullary positive. Until that admission exists, record it as an explicit owned dependency and request a controller work-order decision acknowledging the boundary. Do not silently relabel a synthetic classification positive as genuine qualification. Structural certificate positives and eventual real nullary admission are separate claims.

No automatic data migration or production catalog/ledger edits belong here. Existing false nullary assertions retain their raw evidence as unverified; their consumer closure stays open. Nonempty constructor input/source/namespace repairs continue within the original tranche. This decision does not waive the remaining e551 graph, public-helper or sensitivity requirements.

6. **Required controls for the correction and later admission**

- Honest nonempty `Fixture.Data.Int 0`, then deletion of argument 0 with owner labels, `trusted:true`, and coherently forged empty evidence; each false admission must reject for the intended missing/contradictory inventory reason.
- Arbitrary evidence bytes; canonical payload/outer-fact disagreement; changed tool/config/source/span/host; missing/foreign/duplicate admission identities. Canonical self-consistency alone must not qualify evidence.
- Same-byte different literal identity, same bytes at another occurrence/host, and role/kind substitution under unchanged enrollment; preserve valid independently enrolled consistent renames/hosts.
- Raw token versus decoded/derived source, source plus typed-product inputs, partial application, shadowed constructor name and context-dependent form. Unsupported semantics remain open.
- A synthetic, independently supplied immutable inventory can test the structural zero-vector equality branch; explicitly label it a unit contract. A production nullary positive additionally requires the accepted producer/enrollment package.
- Under a fixed catalog, replacement proof/inventory/authority bytes must fail their pin. Separately controlled coherent enrollment tests must demonstrate that the source-semantic producer/checker rejects an invented empty inventory. Keep these two experiments distinct.
- Exercise the seven public paths with coherent metadata, exact zero-error positive controls, intended diagnostics, independent CLI exit assertions and unchanged scratch ledger bytes. Narrowly disable each semantic predicate to show that the corresponding permanent negative detects its removal.

Executed only read-only Git/file inspection and this bounded pure probe:

```sh
timeout --kill-after=5s 20 python3 -B /tmp/schema-nullary-design-astra/probe.py > /tmp/schema-nullary-design-astra/probe.log 2>&1
```

Exit 0 means all six observations were collected; four coherent admission/source substitutions still falsely accept as detailed above. Evidence: `probe.py`, `probe.log`, `probe-results.json`, all six exact candidate JSON files, and `manifest.json` in `/tmp/schema-nullary-design-astra`. No public-path replay, full test suite, compiler, Dune or Lean build ran. No repository files, ledger, catalog or commits changed. No build/test lease was requested or held.
