## Verdict

A clean-room Stage-0 census is ready to implement. It must not reuse either rejected branch.

Live facts at review time:

- Controller: `audit/2026-06-17-findings`
- HEAD: `958d732f56addf65d255c2adabffd584a2ea2def`
- Tracked worktree: clean
- Untracked worktree: extensive unrelated material; preserve it
- Scoped tracked corpus:
  - 107 frontend sources
  - 8 CABOL family references
  - 115 total census rows
  - 10 tracked Aiken reference sources outside the canonical cells
- Canonical cells: 32
- Accepted level: 32/32 at L0; no reviewer-backed L1 evidence exists
- Legacy authority remains `0/16 example`, `16/16 test-only`, `0/16 absent`
- `bba60c7e` and `3d21abfa` remain rejected forensic branches.

The rejected design was 332,486 bytes and 9,949 JSON lines. It repeated policies, vector schemas, evidence states, and 32 cell structures. Its checker also constructed much of its own expected content. That let internally consistent false statements pass until human review found them. The repair repeated the same failure mode.

The replacement should be an authored, normalized manifest. The checker must validate it. The checker must never generate its expected semantic content.

## 1. Minimal authority

Create one canonical file:

```text
test/family/family_contract_coverage.json
```

Use strict JSON with duplicate-key rejection. Use normalized row tables instead of repeated nested objects:

```json
{
  "schema": {"name": "cabol.family-contract-coverage", "version": 1},
  "columns": {
    "sources": ["id", "path", "bytes", "sha256", "kind", "language",
                "scope", "classification", "policy", "variants",
                "true_to_form", "duplicate_of", "discovery", "route",
                "command", "invalid_source", "artifact_set",
                "source_level", "first_gate"],
    "implementations": ["id", "policy", "language", "variant", "source_ids",
                        "declared_level", "first_gate", "evidence_ids"],
    "cells": ["policy", "language", "declared_level", "first_gate"],
    "vectors": ["id", "policy", "variant", "class", "expected", "base",
                "mutations", "boundary", "resource_bound", "case"],
    "references": ["id", "ecosystem", "policy", "path", "bytes", "sha256",
                   "status", "counts_toward_32", "provenance",
                   "qualification", "first_gate"]
  },
  "policies": [],
  "vector_rows": [],
  "source_rows": [],
  "implementation_rows": [],
  "cell_rows": [],
  "reference_rows": [],
  "route_profiles": {},
  "artifact_profiles": {},
  "gates": {},
  "karda_identity": {},
  "legacy_snapshot": {},
  "digests": {}
}
```

Required properties:

- Each of the 115 scoped tracked files appears exactly once.
- Every row contains live byte length and SHA-256.
- There is no filename-derived policy promotion.
- Associations to FC00–FC07 are explicit.
- `unexplained` is a valid diagnostic classification, but Stage-0 PASS requires zero unexplained rows.
- Duplicate rows name one earlier canonical path. Duplicate chains and cycles reject.
- Route, command, parser/checker/IR/backend stages, and artifact facts live in referenced profiles, not repeated per row.
- Exactly 32 cell rows exist in contract-major, language-minor order.
- Required variants are implementation rows beneath a cell. Cell level is the minimum derived level over its variants.
- A missing required variant derives L0.
- The stored cell level and first gate must equal the checker’s derivation.
- No source or cell receives L1 from file existence, successful compilation, a digest, a filename, or a candidate association.
- CABOL and Aiken references are in the same manifest but always have `counts_toward_32=false`.

Suggested size guards:

- Manifest: at most 180,000 bytes and 3,000 lines.
- Checker plus self-tests: at most 1,600 lines.
- Generated report: at most 80,000 bytes.

These are materially smaller than the rejected authority while retaining every required fact.

## 2. Exact frozen policies

Use typed constants shared by all vector adapters. Use valid 28-byte credential and policy values, a 32-byte transaction ID, and exact integers. Human source may use symbolic names if its reviewed adapter binds them to those exact constants.

| ID | Topology and exact policy |
|---|---|
| FC00 | One SPENDING validator. After a valid V3 SPENDING envelope, return Success Unit. Datum payload and redeemer Data are unused and must have noninterference vectors. |
| FC01 | Two artifacts: `claim` and `refund`. Compile-time beneficiary, custodian, and deadline. Claim requires beneficiary signature and `lower >= deadline`. Refund requires custodian signature only. There is no invalid-action vector because action is selected by artifact topology. Cell level is the minimum of Claim and Refund. |
| FC02 | One SPENDING validator. Compile-time owner. Redeemer is exactly Plutus `B` containing the 13 UTF-8 bytes `Hello, World!`. Owner signature is also required. Datum payload is unused. |
| FC03 | One SPENDING validator. Compile-time distinct `a1/a2/a3`, threshold 2. Count distinct authorized signers present in `txInfo.signatories`. Duplicate runtime signers cannot inflate the result. Signatory cap 8 is a resource/profile boundary, not policy semantics. |
| FC04 | One MINTING policy. Compile-time authority `TxOutRef`. Current policy ID comes only from Minting ScriptInfo. The authority input occurs exactly once. The current-policy map contains exactly one raw TokenName entry and its quantity is exactly 1. TokenName is not configured: any singleton TokenName is valid. A second current-policy entry, including quantity zero, rejects. Unrelated other-policy assets are allowed. |
| FC05 | One SPENDING validator with redeemer dispatch: `Claim = Constr 0 []`, `Cancel = Constr 1 []`. Compile-time beneficiary, custodian, deadline, and minimum. Claim requires beneficiary signature, `lower >= deadline`, and `paidTo beneficiary >= minimum`. Cancel requires custodian signature. Every other action or arity rejects. |
| FC06 | One SPENDING validator. Datum is `Constr 0 [B buyer; B seller; B hashlock32; I deadline]`. Redeemer is `Claim = Constr 0 [B preimage]` or `Refund = Constr 1 []`. Claim requires `SHA-256(preimage) = hashlock` and buyer signature. Preimage length is unrestricted. Refund requires `lower > deadline` and seller signature. Equality rejects; deadline+1 accepts. Unknown action rejects. |
| FC07 | One SPENDING validator. Compile-time beneficiary. Beneficiary signature is the only policy conjunct. Datum and redeemer payloads are unused and receive noninterference vectors. |

V3 boundary:

- ScriptContext: `Constr 0 [TxInfo; Redeemer; ScriptInfo]`
- Spending ScriptInfo: tag 1, arity 2
- Minting ScriptInfo: tag 0, arity 1
- Wrong purpose uses another known purpose tag.
- Wrong-tag uses an unknown tag and is distinct from wrong purpose.
- Wrong arity tests both too-short and too-long forms.

FC04 resolution is explicit: there is no fixed TokenName. An alternate singleton name must accept. A configured `token_name` field is a schema error.

FC06 resolution is explicit: `AFTER` is strict. Seller-negative vectors must start from the accepted deadline+1 case and mutate only the signer. A seller-negative at equality is invalid because it mutates two gates.

## 3. Vector model

Runtime vector classes are only:

- `semantic`: correct-purpose, structurally valid inputs that test policy behavior.
- `abi`: wrong purpose, wrong ScriptInfo, or hostile malformed Data.
- `resource`: an explicit implementation/profile cap with exact cap and input.

Evidence failures are not policy vectors. They belong to checker/evidence mutation tests and produce `evidence-error`.

Runtime expected outcomes are only:

- `success-unit`
- `validator-failure`

`Unsupported`, non-unit success, timeout, missing artifact, parser failure, and unclassified tool output are evidence errors. They cannot satisfy a validator-failure vector.

Each mutation vector names:

- one accepted or baseline vector;
- the exact dimensions changed;
- the expected outcome.

This makes isolated conjunct tests machine-checkable.

Required semantic controls include:

- FC00: accept; datum noninterference; redeemer noninterference.
- FC01 Claim: equality accept, deadline−1 reject, missing beneficiary, wrong beneficiary, payment noninterference.
- FC01 Refund: custodian accept, missing/wrong custodian, time/payment noninterference.
- FC02: exact message+owner; wrong message; missing `!`; extra NUL; missing/wrong owner.
- FC03: `[a1,a2]`, `[a1,a2,a3]`, `[]`, `[a1]`, `[other]`, `[a1,a1]`, `[a1,a1,a2]`, `[a1,a2,other]`.
- FC04: valid singleton; alternate TokenName singleton; valid own plus unrelated policy; missing authority; absent own entry; two own entries; quantities −1, 0, 2; current-policy mismatch.
- FC05: equality Claim accept; each Claim conjunct mutated alone; branch noninterference; Cancel accept/missing/wrong signer; unknown action.
- FC06: matching empty and nonempty arbitrary-length preimages; wrong hash; missing/wrong buyer; Claim time noninterference; Refund equality reject; plus-one accept; minus-one reject; missing/wrong seller based on plus-one; Refund claim-data noninterference; unknown action.
- FC07: beneficiary accept; missing/wrong beneficiary; datum, redeemer, and unrelated-context noninterference.

For every required variant, derive and require a boundary matrix containing:

- wrong purpose;
- unknown ScriptInfo tag;
- short ScriptInfo arity;
- long ScriptInfo arity;
- malformed outer ScriptContext;
- malformed consumed TxInfo/ScriptInfo fields.

Do not store a second hand-authored matrix. Generate it from vector `boundary` fields. This prevents vector/matrix drift.

## 4. Evidence levels

Levels are derived, never trusted directly.

- L1 requires all required variant sources, exact live source facts, human-authored classification, `true_to_form=true`, a PASS review binding source digests to the frozen policy root, and no deprecated/fixture/duplicate source.
- L2 requires L1 plus a route receipt binding the exact source bytes to the public located parser, checker, typed native IR, lowering, and shared backend. All stages and route IDs must appear. Privileged scanners, exact-policy switches, direct AST construction, host-folding, and filename/comment dispatch are disqualifying.
- L3 requires L2 plus one retained artifact per required artifact topology, one reviewed ABI adapter, the exact policy/vector digests, all normalized vector outcomes, the complete purpose/ScriptInfo matrix, and proof that all vectors for one artifact used that same artifact digest.
- L4 requires L3 plus exact invalid-source evidence, source map, atomic coherent artifact set, typed receipt, public bounded command, serial identity, aggregate 8-worker identity, clean rebuild identity, and path/publication gates.

Every accepted review record must bind:

- reviewed commit;
- reviewer identity/model;
- PASS verdict;
- dossier path, bytes, and SHA-256;
- policy root;
- exact source and evidence digests.

A worker cannot cite its own implementation response as independent acceptance.

## 5. Karda classification

The manifest must contain exactly these prohibited form IDs:

```text
table-statement
row-statement
schema-statement
threshold-statement
constraint-statement
table-assert-statement
sum-column-call
```

The checker must use a small lexical scanner:

- process UTF-8 source line by line;
- recognize quoted strings and `\"`/`\\`;
- ignore `#` and `%` comments outside strings;
- tokenize identifiers and parentheses;
- compare keywords case-insensitively;
- detect `SUM ( identifier )` with arbitrary spaces;
- treat only exact `ASSERT <string> IN SIGNERS` with no trailing tokens as the retained directive form;
- classify any other statement beginning `ASSERT` as table-form;
- never classify words inside strings/comments.

Required positive detections:

- `TABLE`, `ROW`, `SCHEMA`
- table `THRESHOLD`, `CONSTRAINT`, and `ASSERT`
- `SUM(x)` and `SUM ( x )`
- lowercase and mixed-case forms
- `ASSERT "ben" IN SIGNERS EXTRA`

Required non-detections:

- `% TABLE t`
- `# SUM(x)`
- strings containing every prohibited word
- `sum: 1`
- `LET SUM IS 1`
- exact `ASSERT "ben" IN SIGNERS`

Census consequences:

- Every table-shaped Karda source is `deprecated`, not true-to-form, has no FC association, and stays L0.
- Directive sources are compatibility fixtures, not true-to-form Karda and not FC candidates.
- No Karda source becomes true-to-form without the named array-identity gate and independent review.
- `ASSERT(table-form)` must appear in the generated disabled-syntax report.
- The census classifier does not prove that the public compiler rejects tables. The separate Karda implementation gate still does that.

## 6. Reference roles

CABOL and Aiken never increase the 32-cell count.

Reference statuses:

```text
accepted-exact
candidate-exact-unqualified
approximate
illustrative-uncompiled
rejected
absent
```

Current safe starting statuses:

- Aiken FC00: candidate exact, unqualified.
- Aiken FC01: approximate; Claim-only and strict deadline.
- Aiken FC02: illustrative, uncompiled.
- Aiken FC03: approximate; datum threshold and duplicate inflation.
- Aiken FC04: candidate exact, unqualified.
- Aiken FC05–FC07: absent.
- No complex-suite Aiken reference is accepted.
- CABOL FC04: rejected until the matched-entry quantity bug is fixed.
- CABOL FC05: rejected as the wrong policy.
- CABOL FC06: approximate because it fixes preimage length to 32 bytes.
- Other CABOL rows remain candidate or approximate until live policy qualification.

A reference row must include provenance and qualification fields even when unavailable. Missing provenance or compile receipt prevents `accepted-exact`.

## 7. Digest transcript

Use `hashlib.sha256`, not custom cryptography.

Canonical payload:

- UTF-8 JSON;
- sorted object keys;
- compact separators;
- arrays retain order;
- reject floats, duplicate keys, NaN, and unknown fields;
- domain-separated and length-framed.

Required roots:

- `policy_digest`: ID/version, purpose, topology, configuration, ABI, relevance matrix, rule, components, and derived purpose/ScriptInfo matrix.
- `vector_schema_digest`: vector columns, class meanings, outcome meanings, mutation model, resource-bound schema.
- `vector_digest`: policy digest, schema digest, and every ordered vector field, including `base`, `mutations`, `boundary`, and `resource_bound`.
- `corpus_digest`: source rows, implementation rows, cells, routes, references, and legacy snapshot.
- `semantic_root`: all eight policy and vector roots in stable FC00–FC07 order.

The checker contains one reviewed `EXPECTED_SEMANTIC_ROOT_SHA256`. Updating both the manifest and that constant requires explicit review.

## 8. Path rules

For every source, review, receipt, command file, and reference path:

- nonempty repository-relative POSIX path;
- no absolute path, `.` or `..` component;
- no empty component or repeated slash;
- no backslash or NUL;
- normalized spelling must equal the stored spelling;
- exact membership in `git ls-files -z`;
- every path component checked with `lstat`;
- no symlink component and no symlink final target;
- final target must be a regular file;
- no duplicate path across incompatible roles;
- live bytes and SHA-256 must match.

Do not rely on `Path.resolve()` alone.

## 9. Mandatory isolated mutations

At minimum, self-tests must prove rejection of:

1. duplicate JSON key;
2. unknown key or row-width mismatch;
3. missing, duplicate, extra, or reordered cell;
4. missing or extra tracked source;
5. stale byte length or hash;
6. absolute, traversal, normalized-different, untracked, directory, file-symlink, and parent-symlink paths;
7. unexplained source;
8. filename-only FC association;
9. duplicate target cycle or wrong digest;
10. reference with `counts_toward_32=true`;
11. invalid vector variant;
12. missing accept coverage for a variant;
13. missing any wrong-purpose/ScriptInfo boundary category;
14. boundary vector attached to the wrong variant;
15. evidence failure placed in runtime vectors;
16. semantic/ABI vector with a resource bound;
17. resource vector without exact cap/input;
18. FC00 datum/redeemer noninterference changed to rejection;
19. FC03 duplicate signer inflation;
20. FC04 fixed `token_name` added;
21. FC04 alternate singleton TokenName changed to reject;
22. FC04 unrelated other-policy asset changed to reject;
23. FC04 second zero-valued own entry changed to accept;
24. FC06 equality changed to accept;
25. FC06 deadline+1 changed to reject;
26. FC06 missing/wrong seller based on equality instead of plus-one;
27. FC06 seller negative mutating both time and signer;
28. missing Karda table-assert form;
29. Karda keyword inside comment/string false-positive;
30. spaced `SUM ( x )` false-negative;
31. exact signer directive false-positive;
32. signer directive with trailing junk false-negative;
33. L1 declared without review evidence;
34. one required variant promoted while its sibling is absent;
35. L2 declared from a privileged route;
36. L3 receipt with wrong vector/policy digest;
37. L3 vectors using different artifact digests;
38. Unsupported or non-unit success counted as validator failure;
39. L4 missing any source-map, invalid-source, receipt, parallel, or clean-build fact;
40. `Uncosted` promoted to measured;
41. generated Markdown drift;
42. any byte change to the legacy authority;
43. direct completeness unexpectedly green.

Each mutation must change one property and assert the exact diagnostic category.

## 10. Exact files and targets

ACL:

```text
Makefile
test/family/family_contract_coverage.json
scripts/test/family/check_family_contract_coverage.py
scripts/test/family/test_family_contract_coverage.py
lode/language-family/FAMILY-CONTRACT-COVERAGE.md
examples/family/contracts/FC*/SPEC.md
examples/family/contracts/FC*/STATUS.md
examples/family/README.md
examples/family/PORTFOLIO.md
examples/family/DEFECTS.md
examples/family/EXPOSE.md
```

Do not edit:

```text
test/family/language_sample_parity.json
scripts/test/family/check_language_sample_parity.py
scripts/test/family/test_language_sample_parity.sh
lode/language-family/SAMPLE-CONTRACT-PARITY.md
src/{pascard,adabasic,karda,cardalog}/**
test/{pascard,adabasic,karda,cardalog}/**
examples/{pascard,adabasic,karda,cardalog}/**
any CABOL/Aiken source
docs/family-site/portfolio.html
```

Make targets:

```make
test-family-contract-coverage-audit
test-family-contract-coverage-self-test
test-family-contract-coverage
generate-family-contract-coverage
check-family-contract-coverage-generated
```

`test-family-contract-coverage` is intentionally RED until all 32 cells are L4:

- direct checker exit: 1
- Make wrapper exit: 2
- report: exactly 32 cells, 32 L0, 0 L1–L4

Audit, self-test, and generated identity must exit 0.

## 11. PASS-ready Luna manager work order

```markdown
WORK ORDER: C32-SPEC-CENSUS-V1-CLEANROOM

Create a fresh isolated controller worktree from the recorded live controller
HEAD. Record BASE, branch, status, worktrees, and active processes. Preserve all
unrelated controller and lane dirt. Never reset, clean, stash, overwrite, push,
deploy, or add attribution trailers.

Rejected tips bba60c7e and 3d21abfa are forensic evidence only. Read their
preserved reviews. Do not copy source, generated JSON, test bodies, or commits
from either branch.

ROLE

You are the Luna middle-manager. Dispatch gpt-5.6-luna as the implementation
workhorse for this controller-owned lane. Inspect its complete response, diff,
commits, logs, and residual dirt. Independently rerun every gate. A worker does
not accept its own work. Final semantic acceptance requires a fresh Sol-xhigh
read-only review.

ACL

- Makefile
- test/family/family_contract_coverage.json
- scripts/test/family/check_family_contract_coverage.py
- scripts/test/family/test_family_contract_coverage.py
- lode/language-family/FAMILY-CONTRACT-COVERAGE.md
- examples/family/contracts/FC*/SPEC.md
- examples/family/contracts/FC*/STATUS.md
- examples/family/{README,PORTFOLIO,DEFECTS,EXPOSE}.md

No frontend source/test/example paths. No CABOL/Aiken source edits. Keep the
legacy four files byte-identical.

ARCHITECTURE

Implement one authored normalized JSON authority. Do not generate the manifest
from checker constants. Do not use filename hints as policy associations.
Represent source, implementation, cell, vector, and reference tables as compact
row arrays with declared columns. Share route/artifact profiles by ID.

At the recorded base, enumerate exactly the live tracked scope:
- examples/{pascard,adabasic,karda,cardalog}/** with owned extensions;
- examples/family/contracts/FC*/{pascard,adabasic,karda,cardalog,cabol}/**;
- tracked comparison/**/*.ak references.

Expected starting census at the reviewed base is 107 frontend sources plus
8 CABOL family references = 115 rows, and 10 Aiken reference sources. Recompute
and stop if live HEAD differs. Do not force these counts.

All 32 canonical cells start L0. No existing source has accepted reviewer-backed
L1 evidence. Completeness must remain expected RED.

Freeze the exact FC00–FC07 semantics, topology, ABI, vector taxonomy, strict
FC06 AFTER rule, FC04 any-singleton-TokenName rule, and per-variant purpose /
ScriptInfo matrix from the approved architecture review. Use semantic, ABI, and
resource runtime classes only. Keep evidence failures outside policy vectors.

Implement derived L0–L4 levels and derived first missing gates. Required
variants use minimum-level cell semantics. CABOL/Aiken references always have
counts_toward_32=false.

Implement the exact Karda lexical classifier:
TABLE, ROW, SCHEMA, statement THRESHOLD/CONSTRAINT/table ASSERT, and SUM(column)
are deprecated CardaSQL material. Ignore comments and strings. Accept only exact
ASSERT <string> IN SIGNERS as the retained compatibility directive shape, but
mark it non-true-to-form and noncanonical. Include table ASSERT explicitly.

Use strict safe tracked paths, no symlinks, live byte/hash checks, normalized
domain-separated SHA-256 transcripts, and one reviewed semantic-root lock.

TDD STAGES

S0 — Baseline and RED controls
- Record BASE and the four legacy hashes.
- Add isolated structural tests for every mandatory mutation.
- Demonstrate RED for the absent census and the known Karda/FC04/FC06 defects.
- Stop if a proposed mutation changes more than one property.

S1 — Compact schema and live inventory
- Add strict loader, exact keys/row widths, safe paths, 115-row census, route
  profiles, references, 32 cells, and zero unexplained rows.
- Stop if any source needs filename inference or cannot be classified.
- Enforce manifest <=180000 bytes and <=3000 lines.

S2 — Policy, ABI, vectors, and digests
- Add exact FC00–FC07 policies and structured mutation vectors.
- Derive purpose/ScriptInfo matrices; never duplicate them manually.
- Add semantic-root and transcript-scope tests.
- Stop on any ambiguity or CABOL/reference-driven policy weakening.

S3 — Evidence-level derivation
- Implement synthetic schema fixtures for L1–L4 promotion controls.
- Keep the real census at 32 L0.
- Stop if a digest, compile exit, source file, or one variant can promote a cell.

S4 — Generated truth
- Generate FAMILY-CONTRACT-COVERAGE.md and the eight SPEC/STATUS pairs from the
  manifest.
- Reconcile README/PORTFOLIO/DEFECTS/EXPOSE with links and honest L0 claims.
- Generate twice and require byte identity.
- Do not edit the comparison HTML in this lane.

S5 — Independent manager verification
Run, each with a hard timeout and full live output:

  timeout 120 python3 -m py_compile \
    scripts/test/family/check_family_contract_coverage.py \
    scripts/test/family/test_family_contract_coverage.py

  timeout 300 make test-family-contract-coverage-self-test
  timeout 300 make test-family-contract-coverage-audit
  timeout 300 make check-family-contract-coverage-generated

  timeout 300 python3 \
    scripts/test/family/check_family_contract_coverage.py --completeness
  # expected direct exit 1, exactly 32 L0

  timeout 300 make test-family-contract-coverage
  # expected Make exit 2

  timeout 1200 nix develop -c make test-language-sample-parity-self-test
  timeout 1200 nix develop -c make test-language-sample-parity-audit
  timeout 1200 nix develop -c make check-language-sample-parity-generated
  timeout 1200 nix develop -c make test-language-sample-parity
  # expected Make exit 2, unchanged 0/16/0

  git diff --check
  strict JSON duplicate-key parse
  ACL scan
  prohibited attribution scan
  legacy byte/hash comparison

STOP CONDITIONS

Stop and report DEFERRED if:
- any scoped source remains unexplained;
- any real cell derives above L0;
- FC04 token-name or FC06 strict-time semantics remain ambiguous;
- table ASSERT is omitted or the Karda lexer fails a context control;
- a path/symlink mutation passes;
- any legacy byte changes;
- completeness goes green;
- the manifest exceeds the compact bounds;
- the implementation recreates a checker-generated expected manifest;
- a timeout or unauthorized path change occurs.

COMMITS

Make focused commits:
1. RED mutation tests and schema skeleton.
2. Compact census and path/Karda validation.
3. Frozen policies, vectors, digests, and evidence derivation.
4. Generated docs and reconciled status.

Do not commit rejected intermediate product code. Preserve raw worker evidence
outside product paths when needed.

FINAL REPORT

Report BASE/tip, commits, manifest bytes/lines, exact counts, L0–L4 counts,
Karda classification counts, reference statuses, semantic root, all commands
and exits, expected-RED results, skipped checks, residual dirt, independent
review status, and no-push/no-deploy confirmation.
```

This design is ready for Luna implementation and then a fresh Sol-xhigh review. No files were edited or pushed.
