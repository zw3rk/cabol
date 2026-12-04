# C32 census R4 clean-room architecture decision

Date: 2026-08-14

Role: cleared-context, read-only architecture review

Controller base reviewed: `4d6e8c4f962ccd68907f3619482fa4939b796599`

Rejected R3 worktree reviewed only as forensic evidence:
`/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r3-20260814`

## 1. Verdict

R3 is rejected. Do not salvage its checker, manifest, tests, generated blocks,
or commits.

A materially different R4 is ready for one bounded implementation attempt. The
essential change is not another rewrite of the same duplicated authority. R4
must split two kinds of truth at their natural boundary:

- `test/family/family_contract_coverage.json` is the one canonical
  machine-readable **census**. It records live files, explicit ownership
  assertions, implementation topology, 32 cells, reference classifications,
  equality groups, and declared levels which the checker recomputes.
- `scripts/test/family/check_family_contract_coverage.py` owns the frozen
  **semantic kernel**: exact policies, typed base inputs, normalized case
  patches, derived ABI cases, evidence rules, and expected semantic root. It is
  executable reviewed law, not a second census manifest.

The manifest must not repeat the 130 expanded vectors. It stores only the
checker-derived vector counts and roots as assertions. The semantic root hashes
the fully materialized typed inputs, not their compact templates. This keeps
one canonical census honest and removes the R3 source of both drift and size
failure.

This interpretation satisfies “one canonical machine-readable manifest.” It
does not create a second JSON/YAML vector authority. If the requirement is
instead interpreted to mean that all expanded typed vectors must also be copied
into that manifest, do not implement R4: the current 224,662-byte result has
already falsified that design under the 180,000-byte cap.

## 2. Evidence inspected and exact R3 frontier

I read the active goal, global and project instructions, every file in
`lode/critical-review/family-contract-census-cleanroom-2026-08-14/`, both R3
work orders, both Luna attempt records, both R3 commits, and the complete
uncommitted R3 diff.

### 2.1 Live controller facts

At controller base `4d6e8c4f`:

- PasCard sources: 49
- AdaBasic sources: 22
- Karda sources: 19
- CardaLog sources: 17
- frontend sources: 107
- family CABOL references: 8
- total census source rows: 115
- tracked `comparison/**/*.ak` references: 10
- equal-byte source groups: 8, each with two members
- canonical cells: 32
- accepted C32 census: absent

The four legacy authority hashes still equal:

- `04af6ce1f88f27bc38b48b7f822ff3697fac335721acfec245b0785501e8190f`
- `4d24d6c83088d49ba357f7de6704d71051bf6e206047b1f524f7baa08f4bf713`
- `2e93172e52d12015a1eca270381e631cf8d3dba9809c9f52a1ac53cefb5fa650`
- `af92349e5e94ead06f3247cadcd589efba121d46c8cf089097ecb1751d36e95c`

A fresh public Karda probe reproduced the parser blocker:

```text
timeout 60 dune exec --no-build -- karda compile \
  examples/karda/table_threshold.karda -o <temporary>/table.uplc
exit 0; output 1,163 bytes; stdout: stamp=[HOST-FOLD] ok
```

Thus the census may classify retired table sources, but it must still say that
the public compiler accepts them at this reviewed base. Census classification
is not parser-removal evidence.

### 2.2 Luna attempts

Attempt 1:

- started `2026-08-14T07:53:30Z`
- finished `2026-08-14T08:22:23Z`
- dispatcher exit 0
- commits `0949cdfb` and `12a5e593`
- response: 1,379 bytes,
  SHA-256 `9d62c7ff1026dc549c6d6969e46a31109de0c2e8e3a337e56ec9e9662034db3b`
- events: 3,365,290 bytes,
  SHA-256 `53d842fd0ab56449bcbf81c50c4eb037685996a22375f3844b049b21dad8b16`
- stderr: 97,487 bytes,
  SHA-256 `563ca0b1263799e90df7c5fced178637698f7d16185af9acdc16a253ef665dd4`

Attempt 1 reported 71 semantic plus 54 ABI cases and green local gates. Manager
inspection found labels instead of complete typed inputs and issued the second
work order.

Attempt 2:

- started `2026-08-14T08:25:53Z`
- finished `2026-08-14T08:55:53Z`
- dispatcher exit 124 after the 1,800-second cap
- no final response and no commit
- events: 565,132 bytes,
  SHA-256 `089a39a168c16a76d61c19f8b3e46a7613e49fd1665aa5075e91cf6ad9fb410b`
- stderr: 1,724 bytes,
  SHA-256 `f9f8f63deefeb06266d1680c21beb6c2e2554f96aaf021460d68a45163b435ea`

The timeout left uncommitted changes. It is not acceptance.

### 2.3 Reproduced R3 failures

The uncommitted R3 state contains:

- checker: 753 lines / 72,977 bytes
- self-test: 268 lines / 15,345 bytes
- checker plus self-test: 1,021 lines, within the 1,600-line cap
- manifest: 224,662 bytes, above the 180,000-byte cap
- manifest vectors: 126
- checker vectors: 126 = 72 semantic + 54 ABI

The vector IDs now match, but the vector values do not. The normal audit gives:

```text
AUDIT-ERROR: VECTOR: manifest vectors do not equal checker-owned vectors
exit 2
```

The self-test then fails at its first unrelated mutation because the unchanged
manifest/vector mismatch is reached first. Almost every vector differs in
`base`, `boundary`, or `case`; this is not one stale digest.

The following named frontier is confirmed:

1. The checker and manifest vector authorities have drifted apart.
2. Copying full typed vectors into both places expanded the manifest from the
   first attempt's 121,899 bytes to 224,662 bytes.
3. R3 contains 72 semantic and 54 ABI typed case objects, but several objects
   modify fields which the policy does not consume.
4. `fc04-missing-authority` and `fc04-duplicate-authority` modify
   `input.authority`, while the actual authority source is TxInfo inputs. The
   TxInfo input list remains unchanged.
5. `fc06-wrong-hash` modifies a separate `input.hash`, while the actual
   hashlock remains in the datum.
6. `fc06-refund-claim-data-noninterference` changes the datum deadline from
   1000 to 1001 while the accepted refund lower bound is 1001. Deadline is a
   refund input, so this creates the rejecting equality boundary rather than a
   noninterference case.
7. `comparison_aiken_inventory()` exists but is never consumed by reference
   validation. Ten hard-coded paths can therefore masquerade as a derived live
   inventory.
8. generated reports hard-code eight CABOL and ten Aiken references instead of
   rendering the independently recomputed counts.
9. the evidence attack matrix is incomplete.

### 2.4 Additional blocking defects found in R3

R4 must also correct these independently reproduced defects:

- FC03 `[a1,a1,a2]` is marked `validator-failure`. It has two distinct
  authorized signers and must succeed.
- FC03 `[a1,a2,other]` is marked `validator-failure`. It still has two distinct
  authorized signers and must succeed.
- FC07 “unrelated context noninterference” replaces the beneficiary signer with
  the custodian and expects success. That changes the only policy conjunct. It
  is not noninterference.
- FC02 keeps the message in `input.message` instead of the actual redeemer
  bytes. FC05 and FC06 likewise keep action/preimage/hash aliases outside the
  real redeemer/datum.
- ScriptInfo has an authored `arity` field separate from its field list. Plutus
  Data has no such independent arity. Short/long controls must change the real
  constructor field list.
- the pure L3 fixture requires a distinct artifact root for every vector. L3
  requires the opposite: all vectors for one implementation variant must run
  against the same retained artifact digest, with distinct input/result facts.
- every pure vector result is reported as `unit`, including negative vectors.
  L3 must compare each observed normalized outcome with that vector's expected
  `success-unit` or `validator-failure`.
- only six evidence mutations are generated. They do not cover commit
  ancestry, reviewer independence, source blobs, result taxonomy, complete
  vector IDs, same-artifact identity, ABI adapter binding, or the full L4 fact
  set.

These defects mean R3 is not a near-green candidate. Repairing it in place
would preserve the wrong object model and duplicated authority.

## 3. R4 authority split

### 3.1 What the manifest owns

The manifest owns observed and authored census facts:

- exact live tracked paths, byte counts, and SHA-256 values;
- explicit classification and FC association assertions;
- required implementation/source associations;
- 32 cell assertions;
- reference status assertions;
- equality-group assertions;
- unqualified route/artifact profiles;
- declared L0-L4 levels and first gates;
- computed root/count assertions;
- legacy byte locks and the Karda blocker assertion.

### 3.2 What the checker owns

The checker owns normative meaning:

- FC00-FC07 policies and topology;
- exact constants;
- exact typed base ScriptContext values;
- semantic case IDs, expected outcomes, and isolated patches;
- the six ABI transforms;
- evidence role schemas and promotion rules;
- path/language derivation;
- root transcripts;
- the reviewed expected semantic root.

The manifest cannot add, remove, or redefine a vector. It can only assert:

```json
"semantic_assertion": {
  "semantic_cases": 76,
  "abi_cases": 54,
  "total_cases": 130,
  "policy_roots": ["..."],
  "vector_schema_root": "...",
  "vector_root": "...",
  "semantic_root": "..."
}
```

The checker recomputes every value above. A mismatch is an invalid authority,
exit 2. There is no `vector_rows` key.

### 3.3 Why this remains one canonical manifest

There is exactly one file which answers “what files and cells exist, who owns
them, and what level do they have?” The Python checker is analogous to a schema
and verifier. It is not an alternative inventory. The policy/vector table is
reviewed program logic which every future receipt must bind through the
semantic root.

Do not add `family_contract_vectors.json`, a generator-owned expected manifest,
or a second registry. That would recreate the same two-authority problem.

## 4. Typed semantic kernel

### 4.1 Canonical Data representation

Use only five recursive constructors in the reviewed transcript:

```text
B(hex-even-lowercase)
I(arbitrary-precision signed integer)
Constr(nonnegative-tag, ordered fields)
List(ordered items)
Map(ordered key/value entries)
```

The canonical JSON transcript can encode these as compact arrays:

```json
["b", "0011"]
["i", 1000]
["c", 0, []]
["l", []]
["m", [[["b", "bb..."], ["m", []]]]]
```

Reject unknown constructors, booleans in integer positions, floats, odd or
non-hex bytes, negative constructor tags, duplicate map keys, and malformed
row widths. There is no generic string value such as `missing`, `wrong`,
`baseline`, `changed`, `isolated`, or `arbitrary-data` in a typed input.

Use the actual V3 outer layout already frozen by `src/common/plutus_v3.ml`:

```text
ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
TxInfo         = Constr 0 [16 ordered fields]
Spending       = Constr 1 [TxOutRef, Maybe Datum]
Minting        = Constr 0 [CurrentPolicyId]
```

Use the actual TxInfo positions: inputs 0, outputs 2, mint 4, validity 7,
signatories 8. Value is a nested `Map PolicyId (Map TokenName Integer)`, not a
constructor-shaped stand-in. TxOutRef is `Constr 0 [B txid; I index]` inside
each actual input. Arity is always `len(fields)`; it is never stored separately.

The fully materialized vector contains one ScriptContext Data tree. It has no
shadow `message`, `authority`, `action`, `preimage`, `hash`, `purpose`, or
`arity` field. Every semantic selector resolves into that tree.

### 4.2 Compact code tables

Define immutable checker-owned tables:

```text
BASES[base_id] -> complete ScriptContext Data
CASES -> (id, policy, variant, class, expected, base_id,
          zero-or-one Patch, boundary, resource_bound)
Patch -> (dimension, selector, exact_before, exact_after)
```

The materializer must:

1. deep-copy the named complete base;
2. resolve the symbolic selector to one actual tree path;
3. prove the live value equals `exact_before`;
4. prove `exact_after != exact_before`;
5. apply exactly one patch, or no patch for an independent accepted base;
6. validate the complete resulting tree;
7. hash the complete materialized case, including base ID, patch transcript,
   full input, expected outcome, boundary, and resource field.

A selector names one semantic dimension, for example
`tx.inputs`, `tx.mint`, `tx.signatories`, `tx.validity.lower`,
`context.redeemer`, `spending.datum.hashlock`, or `scriptinfo.fields`. A case
which must change two gates is a distinct complete base, not a two-patch
mutation. The accepted FC06 nonempty preimage/hash pair is such a base.

### 4.3 Exact case corrections and completion

Keep the reviewed 72 semantic-case coverage, correct its actual meaning, and add
four schema controls required by the active goal before computing a new root.
The R4 lock is 76 semantic plus 54 derived ABI cases.

The semantic counts remain:

| Policy | Cases |
|---|---:|
| FC00 | 3 |
| FC01 | 10 |
| FC02 | 8 |
| FC03 | 8 |
| FC04 | 12 |
| FC05 | 13 |
| FC06 | 16 |
| FC07 | 6 |
| Total | 76 |

Required corrections and invariants:

- FC00: mutate the actual Spending datum and context redeemer. Both arbitrary
  payload changes accept.
- FC01 Claim: base has beneficiary and lower 1000. Deadline 999, missing/wrong
  beneficiary each change one consumed field. Payment noninterference changes
  only paid value. Refund base has custodian; time and payment controls change
  only fields unused by that artifact.
- FC02: the exact 13 bytes `Hello, World!` are the context redeemer `B` value.
  Missing `!`, extra NUL, and wrong bytes mutate that redeemer. Datum
  noninterference changes the actual Spending datum. Add
  `fc02-redeemer-wrong-data-shape`, replacing `B` with `Constr 0 []`, and
  require rejection.
- FC03: rename the two misleading R3 IDs and set the expected outcomes for
  `fc03-a1-a1-a2-accept` and `fc03-a1-a2-other-accept` to `success-unit`.
  `[a1,a1]` remains rejection. Every credential is exact 28-byte data.
- FC04: authority cases mutate only TxInfo inputs. Mint cases mutate only the
  actual nested Value. Current policy comes only from Minting ScriptInfo.
  Alternate singleton TokenName and unrelated-policy assets accept. A second
  current-policy key counts even at quantity zero and rejects.
- FC05: Claim and Cancel are real context redeemers `Constr 0 []` and
  `Constr 1 []` in one validator implementation. Unknown action and wrong arity
  mutate the real redeemer. Claim branch noninterference must modify a genuinely
  non-consumed field, not a still-consumed time/payment gate.
- FC06: the hashlock is only datum field 2; preimage is only Claim redeemer
  field 0. Wrong-hash changes the datum hashlock. Refund bases always start with
  seller and lower 1001. Equality and minus-one change only lower. Missing/wrong
  seller change only signatories. Refund claim-data noninterference changes only
  buyer or hashlock, never the datum deadline. Add three rejecting shape cases:
  `fc06-datum-wrong-arity`, `fc06-claim-redeemer-wrong-arity`, and
  `fc06-refund-redeemer-wrong-arity`.
- FC07: datum and redeemer controls change those fields. Unrelated-context
  noninterference keeps the beneficiary signer and changes an actual unused
  TxInfo field such as fee or transaction ID.

The 54 ABI cases are derived as 9 required implementation variants times 6
categories:

```text
wrong-known-purpose
unknown-scriptinfo-tag
short-scriptinfo-fields
long-scriptinfo-fields
malformed-outer-scriptcontext
malformed-consumed-txinfo-or-scriptinfo-field
```

Each ABI transform starts from one accepted complete base, changes one real Data
node, and expects `validator-failure`. Wrong purpose changes only the known tag.
Short/long cases replace the actual ScriptInfo field list. Malformed consumed
fields replace a real consumed field with a well-formed but wrong Data type.

Unused Data payloads have no malformed value: every Plutus Data constructor is
valid input and noninterference is the correct property. The four additions
above cover the fields whose policy declares a narrower datum/redeemer shape.
Do not silently overload one of the existing IDs or claim that the six
universal ABI cases cover these policy-specific shape failures.

## 5. Compact census schema

Use strict normalized JSON with these root keys only:

```json
{
  "schema": {"name": "cabol.family-contract-coverage", "version": 4},
  "columns": {
    "sources": ["id", "path", "bytes", "sha256", "classification",
                "policy", "variants", "true_to_form", "equivalence_group",
                "route_profile", "invalid_source", "artifact_profile",
                "declared_level", "first_gate"],
    "equivalence": ["id", "sha256", "canonical_source_id", "member_ids"],
    "implementations": ["policy", "language", "variant", "source_ids",
                        "declared_level", "first_gate"],
    "cells": ["policy", "language", "declared_level", "first_gate"],
    "references": ["id", "path", "bytes", "sha256", "policy", "status",
                   "provenance", "qualification", "first_gate"]
  },
  "source_rows": [],
  "equivalence_rows": [],
  "implementation_rows": [],
  "cell_rows": [],
  "reference_rows": [],
  "route_profiles": {},
  "artifact_profiles": {},
  "semantic_assertion": {},
  "inventory_assertion": {},
  "legacy_snapshot": {},
  "karda_boundary": {}
}
```

Compression rules:

- language, scope, and kind are derived from path and extension. They are not
  authored columns which can be relabeled.
- discovery is the checker-owned `git ls-files -z` rule. It is not repeated per
  row.
- all current routes use one `unqualified` profile with null public command and
  empty stages. It claims no parser/backend qualification.
- all current artifact sets use one `none` profile.
- the 8 equality groups are stored once each. A group defines the symmetric
  relation `a ~ b` for every pair of members. Do not repeat every member list in
  every source row.
- CABOL/Aiken do not carry a `counts_toward_32` field which could be changed.
  Their exclusion is checker law.
- the 130 expanded vectors are absent.
- compact row arrays retain strict width and field types.

Expected size before implementation: the first R3 manifest was 121,899 bytes
with 125 untyped vectors. As a forensic measurement, removing only
`vector_rows` and its column description from the current 224,662-byte R3 JSON
produced 45,826 canonical bytes. Removing the columns R4 derives and the
per-source repeated equality members produced a rough 35,498-byte projection.
This is not reusable source, but it shows substantial headroom below 180,000
bytes. Freeze a stricter warning at 140,000 bytes and a hard failure at 180,000
bytes.

## 6. Inventory, language identity, equality, Karda, and references

### 6.1 Live enumeration

Derive the exact source set from `git ls-files -z` and fixed path/extension
rules. Require manifest paths to equal that set exactly. Derive all rendered
counts from the resulting objects.

The report renderer receives one typed `InventoryCounts` value:

```text
frontend_by_language, frontend_total, cabol_total, aiken_total,
source_total, cell_total, equality_group_total
```

There must be no literal `8` or `10` in report code for CABOL/Aiken counts.

`comparison_aiken_inventory(tracked)` must feed reference validation directly:

```text
set(reference.path) == set(comparison_aiken_inventory(tracked))
```

The manifest still authors each Aiken reference's policy/status/provenance, but
cannot substitute another tracked file or omit a live `.ak` file.

### 6.2 Equal-byte relation

Recompute SHA-256 groups from all 115 source bytes. Select every group with two
or more members. The exact recomputed set must equal `equivalence_rows`.

For each row require:

- content digest equals the row digest;
- exact member IDs, sorted by validated path;
- exactly one canonical member;
- canonical member is the first sorted member;
- at least two members;
- no member in two groups;
- no singleton, missing, extra, or unequal member.

Because one group row defines all member pairs, symmetry is structural rather
than an optional one-way source link.

### 6.3 Karda boundary

Run the token-aware classifier only after language is derived as Karda. It must
ignore quoted strings and `#`/`%` comments, honor `\"` and `\\`, recognize
statement-leading TABLE/ROW/SCHEMA/THRESHOLD/CONSTRAINT/ASSERT, and recognize
`SUM ( identifier )`.

Every detected table row must have exactly:

```text
classification = deprecated
policy = null
variants = []
true_to_form = false
no implementation ownership
declared_level = L0
```

The exact `ASSERT "ben" IN SIGNERS` compatibility fixture is still
noncanonical and non-true-to-form. Other names or trailing tokens are table
assert syntax. The report must state the fresh observed blocker until the
separate accepted Karda no-table lane proves public parser rejection.

## 7. Evidence trust boundary and pure L0-L4 derivation

### 7.1 Production evidence source

The manifest does not contain evidence truth. For each
`policy/language/variant`, production derives a fixed evidence key and looks for
tracked evidence at checker-owned paths. The current
`ACCEPTED_EVIDENCE_ROOTS` map is empty, so every real implementation remains
L0.

A future accepted root must be added in reviewed checker code and bind:

- exact fixed evidence path and bytes;
- distinct role;
- actual Git commit object and ancestor relation;
- exact `git show <commit>:<path>` source blob;
- source, policy, vector, adapter, artifact, result, and publication roots;
- reviewer identity, PASS verdict, independent model/session;
- dossier and raw response as distinct tracked regular files;
- no symlink or unsafe path.

The production CLI has no manifest override, evidence-root override,
`--allow-synthetic`, environment injection, or test flag.

### 7.2 One pure derivation function

Use one pure function for production and tests:

```text
derive_level(implementation, validated_sources, EvidenceSnapshot,
             accepted_root_map, required_vectors) -> LevelAndGate
```

Production supplies an externally parsed, recomputed snapshot. Unit tests may
construct typed snapshots and a test accepted-root map in memory. No test
snapshot is reachable from the production CLI.

Derivation:

- L0: no accepted independent source review for every source in the required
  topology.
- L1: exact source/policy/vector/root review accepted.
- L2: L1 plus exact source bytes through public located parser, checker, typed
  native IR, lowering, shared backend, and one retained artifact per required
  implementation variant. No privileged switch or hidden scanner.
- L3: L2 plus reviewed ABI adapter and one result fact for every checker-owned
  vector for that variant. Every result binds the same retained artifact digest
  and a distinct typed input/result receipt. Observed normalized outcome equals
  expected outcome.
- L4: L3 plus located invalid source, coherent UPLC/map/receipt artifact set,
  receipt-last atomic publication, public bounded commands, source map,
  serial/8-worker/clean identity, safe destination/path controls, and honest
  cost classification.

Cell level is the minimum over required variants. FC01 requires both Claim and
Refund. FC05 has one validator implementation.

### 7.3 Required evidence attack matrix

Test every frontier through the same derivation function and test the most
important forgeries through the normal audit:

L1 attacks:

- root absent from accepted map;
- fake/nonexistent/non-ancestor commit;
- FAIL or worker-self review;
- source blob/path/digest mismatch;
- policy/vector/semantic root mismatch;
- dossier and raw response aliased;
- ordinary README used as review evidence.

L2 attacks:

- missing/reordered route stage;
- unlocated parser/checker diagnostic;
- privileged route, filename/comment dispatch, direct AST, host oracle;
- source bytes differ from reviewed bytes;
- missing artifact or artifact set mismatch;
- Unsupported, timeout, non-unit success, or unclassified status.

L3 attacks:

- missing, duplicate, or extra vector ID;
- wrong expected or observed normalized outcome;
- malformed output counted as validator rejection;
- policy/vector/adapter root mismatch;
- one vector uses another artifact digest;
- all vectors use one fake result fact;
- vector input/result receipt collision;
- incomplete six-way ABI matrix;
- wrong purpose or language/profile in receipt.

L4 attacks:

- any required fact absent;
- same file fills two roles;
- invalid source is unlocated or not tied to exact source capability;
- source map/UPLC/receipt generation mismatch;
- partial artifact survives a failure;
- receipt not written last;
- symlink, traversal, pre-existing destination, or alias path;
- serial, parallel, or clean identity differs;
- `Uncosted`/`Unavailable` claimed as measured;
- public command unbounded or private-only.

Normal-audit forgery:

- a fake commit, arbitrary hashes, ordinary README, fake route, fake result,
  and fake publication claiming non-synthetic L4 must never promote. It must
  produce L0/ineligible or a typed evidence error according to whether the
  forged bundle is merely unaccepted or malformed.

## 8. Digests and trust

Use `hashlib.sha256` with canonical UTF-8 JSON, sorted object keys, compact
separators, ordered arrays, a domain tag, and an eight-byte payload length.

Compute:

- per-policy roots from exact policy, purpose, topology, configuration, actual
  ABI, rules, and components;
- vector-schema root from constructors, case fields, mutation rules, outcome
  taxonomy, and resource taxonomy;
- vector root from fully materialized ordered cases, not templates alone;
- semantic root from stable FC00-FC07 policy roots plus vector roots;
- inventory root from path-derived source objects and equality groups;
- corpus root from sources, implementations, cells, references, profiles, and
  legacy snapshot.

The checker contains one reviewed `EXPECTED_SEMANTIC_ROOT`. The manifest mirrors
all roots. Updating cases and the lock in one worker pass is not acceptance; a
fresh independent semantic review must inspect the materialized transcript and
approve the new root.

Trusted boundary:

- Git tracked-file membership and actual bytes;
- Python standard-library JSON/path/hash/Git subprocess results;
- checker-owned semantic/evidence law;
- independently reviewed semantic-root and accepted evidence-root locks.

Untrusted assertions:

- manifest levels, counts, roots, language labels, evidence IDs;
- generated Markdown;
- worker responses and dispatcher exit;
- receipt contents until externally bound and recomputed.

## 9. Error classes, Make boundary, and generated documents

Direct exits:

- 0: valid and complete for the selected command;
- 1: valid census, honestly below 32 L4 under `--completeness` only;
- 2: schema/type/path/Git/digest/evidence/generated/internal error.

`--audit` exits 0 for the valid 32-L0 census. `--completeness` exits 1 and
prints exactly one:

```text
EXPECTED-INCOMPLETE: L0=32,L1=0,L2=0,L3=0,L4=0
```

Invalid input prints exactly one `AUDIT-ERROR:` and no incomplete marker. The
GNU Make wrapper may return 2 for both nonzero direct classes, but must preserve
exactly one mutually exclusive marker. Unknown direct exits are audit errors.

Preserve the manual bytes in exactly these 20 durable documents:

- `examples/family/{README,PORTFOLIO,DEFECTS,EXPOSE}.md`
- eight `SPEC.md` files
- eight `STATUS.md` files

Add exactly one bounded generated block to each. Store checker-reviewed hashes
of the manual bytes after stripping the block. Generation may replace only the
block. Cap each block at 4,096 bytes. The primary
`FAMILY-CONTRACT-COVERAGE.md` remains fully generated and is capped at 80,000
bytes.

`--check-generated` checks all 21 real paths. The drift test must mutate a real
generated block, run the actual production subprocess, observe exit 2 category
`GENERATED`, and restore exact bytes in `finally`. It must also prove that a
manual-region mutation rejects. Generate twice and require byte identity.

## 10. TDD implementation stages

### S0 — bounded feasibility spike, no product commit

From a fresh worktree, write only temporary prototypes under a manager-owned
temporary directory:

1. enumerate the 115/10 live inventory;
2. encode all 76 corrected/completed semantic plus 54 derived ABI
   materializations;
3. serialize the compact census without vector rows;
4. measure manifest and checker/test projected lines;
5. print three corrected sample vectors: FC04 missing authority, FC06 wrong
   hash, FC06 refund claim-data noninterference.

Gates:

- projected manifest <= 140,000 bytes;
- no shadow semantic fields;
- actual TxInfo/Datum/Redeemer paths change;
- projected checker plus tests <= 1,600 lines.

If any gate fails, stop before product editing. This prevents a fourth
ceremonial rewrite.

### S1 — RED schema/inventory/equality tests

Add tests first for strict JSON, exact live sets, path-derived language,
Aiken/CABOL dynamic counts, equality groups, Karda lexical boundary, and
manifest size. The baseline is RED because no R4 authority exists.

### S2 — typed semantic kernel

Implement Data constructors, complete bases, selectors, patches, materializer,
six ABI transforms, canonical transcript, and semantic locks. Add a test for
every semantic ID and every ABI category/variant. Add explicit R3-regression
tests for the six named alias/mutation defects, the FC03/FC07 outcomes, and the
four new malformed datum/redeemer cases.

### S3 — compact census

Author the 115 source, 8 equality, 36 implementation, 32 cell, and 10 reference
rows. Do not generate associations from filenames. Validate all live bytes and
paths. Require 32 honest L0 cells.

### S4 — evidence derivation

Implement the pure derivation function, empty production root map, fixed-path
loader, and full attack matrix. Run the forged-L4 case through normal audit.
Production stays 32 L0.

### S5 — generated truth and Make exits

Append bounded blocks without changing manual regions, create the primary
report, add exact Make targets, test real drift, marker separation, repeated
generation, and legacy byte identity.

### S6 — independent acceptance

Run all bounded gates, then obtain a fresh cleared-context Sol xhigh review of
the manifest, materialized 130-case transcript, source associations, equality
groups, evidence rules, docs, exact exits, and claims. No integration before a
PASS.

## 11. Caps and stop conditions

Hard caps:

- manifest <= 180,000 bytes and <= 3,000 physical lines;
- warning/expected target <= 140,000 bytes;
- checker plus self-test <= 1,600 physical lines;
- primary generated report <= 80,000 bytes;
- each of 20 generated blocks <= 4,096 bytes;
- individual Python/Make census command <= 300 seconds;
- Luna dispatch <= 1,800 seconds, maximum two materially different attempts;
- no frontend, CABOL/Aiken source, HTML, receipt, optimizer, or legacy parity
  authority changes.

Stop DEFERRED, do not repair around the gate, if:

- the compact no-vector feasibility manifest exceeds 140,000 bytes;
- exact consumed Data paths cannot be stated from current V3 authority;
- any vector needs a shadow field or changes two policy dimensions;
- the frozen policy reviewer cannot settle the malformed datum/redeemer set;
- semantic materialization cannot fit within the 1,600-line total;
- a path-derived live source/reference set differs and cannot be explained;
- any Karda table source retains policy/variant/implementation ownership;
- public Karda acceptance is hidden or mislabeled as removal;
- an equal-byte group is not representable by the symmetric group table;
- one manifest assertion can add a vector or promote a level;
- a forged evidence bundle promotes through the normal CLI;
- same-artifact-across-vectors is not enforced at L3;
- invalid authority reaches exit 1 or an incomplete marker;
- generation changes manual document bytes;
- any legacy byte changes;
- any timeout, cap breach, ACL escape, or unauthorized product change occurs.

Architecture falsifiers which justify **not implementing R4**:

1. Stakeholders require all fully expanded vectors inside the one census
   manifest. The 180,000-byte cap and that interpretation are incompatible on
   current evidence.
2. The accepted V3 ABI cannot produce one canonical raw ScriptContext Data
   representation for all four adapters. In that case the vectors need a
   separately reviewed normalized-domain design before a census checker.
3. The production evidence authority cannot expose fixed-path,
   content-addressed roots independently of manifest assertions. In that case
   R4 may land only as 32-L0 inventory and must omit future promotion code.
4. The feasibility spike shows the implementation needs more than 1,600 lines
   even before docs and attacks. In that case first approve a cap or a reviewed
   module split; do not hide code outside the measured files.

## 12. Paste-ready Luna work order

```markdown
# WORK ORDER: C32 census R4 compact semantic-kernel clean room

Create a fresh isolated controller worktree from the manager-recorded current
HEAD. Record BASE, branch, status, worktrees, processes, and legacy hashes.
Rejected R1/R2/R3 code, commits, generated JSON, tests, and worktrees are
forensic-only. Read their preserved reviews, not their implementation. Do not
copy, cherry-pick, adapt, or finish them. No frontend work. No optimizer. Never
push/deploy/reset/clean/stash. No attribution trailers.

ROLE AND BUDGET

Use gpt-5.6-luna high as implementation workhorse. Maximum two materially
different attempts, each timeout 1800. The manager independently reviews every
diff and test. Fresh Sol xhigh acceptance is mandatory. Dispatcher exit 0 is
not acceptance.

ACL

- Makefile
- test/family/family_contract_coverage.json
- scripts/test/family/check_family_contract_coverage.py
- scripts/test/family/test_family_contract_coverage.py
- lode/language-family/FAMILY-CONTRACT-COVERAGE.md
- examples/family/{README,PORTFOLIO,DEFECTS,EXPOSE}.md
- examples/family/contracts/FC*/{SPEC,STATUS}.md

Do not edit legacy parity authority, frontend src/test/examples, CABOL/Aiken
source, receipts, drivers, docs/family-site, or optimizer code. `.luna-wo` and
caches are not commits.

ARCHITECTURE

One strict compact JSON census records sources, equality groups,
implementations, 32 cells, references, profiles, declared levels, roots, legacy
hashes, and Karda blocker. It has NO vector_rows. Language/scope/kind come only
from validated path+extension. Aiken inventory comes from live
comparison/**/*.ak. CABOL/Aiken counts are rendered from live objects.

The checker owns exact policies and vectors. Build one raw Plutus Data tree per
input with B/I/Constr/List/Map only. Use ScriptContext Constr 0, 16-field TxInfo,
Spending Constr 1, Minting Constr 0, and nested-map Value. No shadow message,
authority, action, preimage, hash, purpose, or arity fields.

Use checker-owned BASES plus CASES(base_id, zero-or-one exact patch). Materialize
and hash complete typed inputs. Freeze exactly 76 semantic cases plus 54 ABI
cases (9 variants x 6): the corrected R3 72 plus FC02 wrong redeemer Data shape
and FC06 wrong datum, Claim-redeemer, and Refund-redeemer arities.

Explicit regressions: FC04 authority changes TxInfo inputs; FC06 wrong hash
changes datum hashlock; FC06 refund noninterference keeps deadline/lower at the
accepted +1 relation and changes only claim data; FC03 a1,a1,a2 and
a1,a2,other accept; FC07 unrelated-context keeps beneficiary; ScriptInfo arity
is field-list length; FC02/FC05/FC06 use real redeemer/datum fields.

Store only semantic counts/roots in manifest. Checker recomputes. Equality rows
store one symmetric group each. Karda table rows are deprecated, policy null,
variants [], unowned, false true_to_form, L0. Exact ben directive remains a
noncanonical compatibility fixture. Report the live public-parser acceptance
blocker.

Production evidence comes only from fixed checker paths and an empty accepted
root map at this base. Implement one pure L0-L4 derivation used by production
and tests. Test snapshots are in-memory only; no CLI/env synthetic switch.
L3 requires all exact outcomes from one retained artifact digest per variant,
not one artifact per vector. Complete the full L1-L4 attack matrix and the
normal-audit fake-L4 attack.

STAGE S0 — FEASIBILITY BEFORE PRODUCT EDITS

In a manager temporary directory only, materialize all cases and a compact
manifest prototype. Print sizes and the exact FC04/FC06 corrected examples.
STOP if manifest >140000 bytes, projected checker+self-test >1600 lines, or any
case uses a shadow field/multi-dimension mutation. Do not begin S1 on failure.

STAGE S1 — RED TESTS

Write strict schema/path/inventory/reference/equality/Karda/size tests. Include
path relabel, Aiken substitution, dynamic report counts, all equality attacks,
real symlink gates, and Karda context controls.

STAGE S2 — SEMANTIC KERNEL

Implement typed Data, bases, patches, materializer, exact 76+54 cases, and
domain-separated roots. Test every semantic ID and every ABI category/variant.
No manifest may add/remove/redefine a case. Freeze expected semantic root only
after the full transcript passes review preparation.

STAGE S3 — CENSUS

Author exact live rows. Expected preflight at recorded base: 49/22/19/17
frontend =107, CABOL 8, source total 115, Aiken 10, equality groups 8,
implementations 36, cells 32. Recompute and stop on drift. All real cells L0.

STAGE S4 — EVIDENCE

Implement empty-root production loader plus pure derivation. Cover fake commit,
self-review, aliased review files, source/policy/vector/adapter mismatch,
privileged/incomplete route, result taxonomy, missing/duplicate/extra vectors,
same-artifact identity, ABI completeness, and every L4 fact. A forged ordinary
README/arbitrary hashes/fake receipt through normal audit must not promote.

STAGE S5 — GENERATED TRUTH

Preserve manual bytes in 20 docs and add one <=4096-byte generated block each.
Fully generate the primary report. Check all 21 paths. Mutate an actual block
and manual region through the production subprocess, require GENERATED exit 2,
and restore exact bytes in finally. Generate twice byte-identically.

DIRECT EXITS

- audit valid incomplete: 0
- completeness valid incomplete: 1 and exactly one EXPECTED-INCOMPLETE with
  L0=32,L1=0,L2=0,L3=0,L4=0
- invalid: 2 and exactly one AUDIT-ERROR, no incomplete marker
- Make nonzero: exit 2 but preserve exactly the matching one marker

CAPS

- manifest hard <=180000 bytes/3000 lines; target <=140000
- checker+self-test <=1600 lines
- report <=80000; each generated block <=4096
- each command timeout 300; legacy suites timeout 1200
- legacy four hashes exact

VERIFY

timeout 120 python3 -m py_compile \
  scripts/test/family/check_family_contract_coverage.py \
  scripts/test/family/test_family_contract_coverage.py
timeout 300 make test-family-contract-coverage-self-test
timeout 300 make test-family-contract-coverage-audit
timeout 300 make check-family-contract-coverage-generated
timeout 300 python3 scripts/test/family/check_family_contract_coverage.py \
  --completeness
# expected 1
timeout 300 make test-family-contract-coverage
# expected Make 2, EXPECTED-INCOMPLETE only
timeout 1200 nix develop -c make test-language-sample-parity-self-test
timeout 1200 nix develop -c make test-language-sample-parity-audit
timeout 1200 nix develop -c make check-language-sample-parity-generated
timeout 1200 nix develop -c make test-language-sample-parity
# expected Make 2, unchanged 0/16/0
git diff --check

Also report explicit normal-audit fake-L4, invalid nested type through Make,
real generated drift, language relabel, Aiken substitution, equality symmetry,
Karda lexer/parser blocker, corrected FC03/04/06/07 vectors, all vector IDs,
caps, ACL, attribution, legacy hashes, and repeated generation.

COMMITS AND CLAIMS

Use focused commits: RED/schema; semantic kernel; compact census/evidence;
generated docs. Do not commit failed candidates, caches, or work orders.
Acceptance at this base is 32/32 L0 only. No coverage counter moves. Report
BASE/tip/commits, sizes/counts/roots, commands/exits, skipped gates, review
status, residual dirt, and no-push/no-deploy.
```

## 13. Recommendation

Authorize one clean R4 Luna attempt using the work order above. The mandatory S0
feasibility spike is the guard against a fourth ceremonial rewrite. Do not let
the worker inspect R3 source. Do not integrate any R4 result until the manager
reproduces the vector aliases, evidence attacks, exit classes, and size gates,
and a fresh Sol xhigh reviewer approves the complete materialized semantic
transcript.

R4 success is a trustworthy 32-L0 baseline. It does not promote a frontend,
close the Karda parser boundary, or change any coverage counter.
