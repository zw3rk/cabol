**Disposition: PASS for the exact private D3 logical-path repair. No blocking finding in this bounded delta.**

Independent Astra review, 2026-09-08. The repair closes the five detached artifact-path cases, including identical wrong paths in both A/B generations. This disposition covers the two-file repair only. It does not qualify a full40 envelope, accept historical evidence as fresh qualification, lift Wave 6, or qualify PREP_CEK.

**Exact scope and pins**

Cwd: `/Users/angerman/Projects/zw3rk/cabol-qualification-envelope-20260908`.

- Base: `974dbd1181af3d5f96f45ad72efc57c7cb3d0bef`
- Head: `360c01896f675cdf6ac4d26248de1c7bb61df0cc`
- Base tree: `e60d771a1841f692329c8003cd5cbd5385200bbc`
- Head tree: `4736b47eb01b379504c959edf4335421bc3f7b6e`
- `scripts/test/family/qualification_envelope.py`: 7 insertions, no deletions.
- `scripts/test/family/test_qualification_envelope.py`: 12 insertions, no deletions.

The initial and final checkout were clean at the exact head. No source edits, subagents, provider dispatches, native builds, compiler/evaluator execution, commits, or pushes occurred. All review writes are private evidence and this report. The direct Astra-only and bounded-review instructions controlled this task. Read the supplied global rules and repository `CLAUDE.md`; `AGENTS.md` is a symlink to that same file. The ancestor and relevant working-path scan found no applicable `CONTEXT.md` or additional nested rules. `RULES-SCAN.json` records the scan. The broad cfb review and campaign logs were not repeated.

The preserved exact patch is the output of:

```sh
git diff --binary --full-index 974dbd1181af3d5f96f45ad72efc57c7cb3d0bef..360c01896f675cdf6ac4d26248de1c7bb61df0cc
```

| Preserved file | SHA-256 |
|---|---|
| `exact.patch` | `5875e0f477928cb54ae807594529bebc979079c8519ae69b792650ee47d81406` |
| `base-qualification_envelope.py` | `0585db2b26a49f927ff96074e9a6cfcb2a01dbaebc3fd28b5e3a75a6ce146f76` |
| `head-qualification_envelope.py` | `405a2f9c731f6a4a0035cd9d278fa6f015858e2b788ad880d58bd9f0095e41c7` |
| `base-test_qualification_envelope.py` | `1526573e92676d9accca81d68cae1783f5c7c4329279cc6442ba102962d7c534` |
| `head-test_qualification_envelope.py` | `81de89cd3f30328ad7fd0362966193bdcf3fb845f1a31a1ca8531aca7aed7e73` |
| `PRESERVED-BEFORE-CHECKS.json` | `aa1f499f5f6b9dbf81bad71a419c42363f223dec271e845c93b3659a18164d24` |

The repair author's `repair.patch` is also preserved byte-for-byte under `preserved/author/`; its digest is `2d5d8ed7b6e9ed417e1e6ffb77aa4903cb21d94e1931d3fd559f30e8610f5394`. The independent `exact.patch` above uses an explicitly recorded full-index diff serialization; these are separate artifacts.

**Evidence preservation and independence**

Before running any unit or component validation, `preserve.py` copied 509 files (20,304,125 bytes). These include the original additional findings and five mutants, the repair author's retained originals/checks/attestation, the genuine 137-file component, source candidate, A/B publications, retained observations, invocation files, compiler binary bytes, and relevant source files. `PRESERVED-BEFORE-CHECKS.json` records source paths, copied paths, lengths, hashes, device/inode, and modification/change times. Copies are ordinary separate files; genuine originals were not rewritten, relabelled, or replaced.

The independent component runner was written for this review. It imports the head checker from this cwd and the exact parent checker from a `git show` snapshot. It does not execute the author's test script or reuse its conclusions. It loads the genuine retained data and calls `shape` plus `validate_route`. This is a component check, not the complete envelope CLI. Mutants change copied JSON metadata in memory and are written only within this review's evidence directory. Each component check asserts that its payload descriptor sequence is identical to the genuine sequence; the same unmodified payload byte dictionary is supplied throughout.

`INTEGRITY-AFTER.json` confirms all 509 original files and all copies retain their exact bytes. All 509 original file identities and modification/change times are unchanged. The source remains clean at the pinned head.

**Native producer mapping and code assessment**

The path equality is correct for the actual native qualification producer:

- `test/family/live_d123_composition_seam.ml:634` captures each successful output as `artifacts/` plus its checked leaf. Its normal capture calls at lines 1106–1126 select the five leaves below.
- `test/family/qualification_candidate_core.ml:114` exports the R2 `File_fact.path` unchanged as `logical_path`; lines 180–186 select the corresponding accepted R2 fields.
- `src/family_driver/driver_d3.ml:115` maps the accepted R2 files to `uplc`, `compact-uplc`, `source-map`, `fingerprint`, and optional `blueprint`.
- `src/family_driver/driver_d3_core.ml:604` checks output kind, leaf, and exact bytes, then emits `artifacts/<leaf>` with role `artifact:<kind>` at lines 618–619. `expected_publication_paths` at line 1581 independently constructs the same path/role mapping during validation.

The genuine A and B receipts both show:

| R2 JSON field | D3 role | Exact logical/publication path |
|---|---|---|
| `pretty` | `artifact:uplc` | `artifacts/out.uplc` |
| `compact` | `artifact:compact-uplc` | `artifacts/out.compact.uplc` |
| `map` | `artifact:source-map` | `artifacts/out.uplc.map` |
| `fingerprint` | `artifact:fingerprint` | `artifacts/out.fingerprint` |
| `blueprint` | `artifact:blueprint` | `artifacts/out.blueprint` |

`ACTUAL-ROLE-PATH-MAPPING.json` records all ten observations. Exact equality is appropriate here; basename equality would retain the detached-directory defect. The general R2 `File_fact.capture` API permits other canonical relative paths (`cabol_family_evidence.ml:1435`), while D3 normalizes its publication storage to `artifacts/<leaf>`. Therefore this assessment is specifically about this native producer's capture/export convention; it does not claim exact equality is a universal invariant for every possible R2 caller.

The new helper at `qualification_envelope.py:565` filters by the expected role and requires the resulting path list to equal exactly `[logical_path]`. This rejects no match, wrong path, another role's path, and multiple matches, including identical duplicates. Unrelated receipt rows and row order do not affect the match. At line 683 the helper runs for each present artifact in each generation, after the original receipt and payload bytes are checked. Existing `publication_files` checks validate receipt shape, original bytes, unique paths, unique roles, and complete inventory before this call. Optional artifact availability remains checked before dereferencing. Source and invalid-source paths continue through their separate native logical-path conversion.

The added paired test provides two positive cases and four negative cases: wrong path, another role's path, missing role, and duplicate role. The review independently extends these controls to all five roles, reversed inventory order, and both identical and differing duplicate paths.

**Commands and actual results**

All commands below ran in the stated cwd. Python and `timeout` were already supplied by `/nix/store`; no environment provisioning was needed. `run_checks.py` records exact argv, cwd, timeout, exit code, timing, and separate stdout/stderr files in `COMMANDS.json`.

```sh
make test-family-qualification-envelope
```

Exit `0`; wall time 0.149 s; outer timeout 130 s. Logs: `unit.stdout`, `unit.stderr`.

```sh
python3 -B /private/tmp/cabol-completion-20260908/private-d3-path-repair-independent-evidence/check_independent.py
```

Exit `0`; wall time 2.761 s; outer timeout 125 s. Logs: `independent.stdout`, `independent.stderr`.

```sh
git diff --check 974dbd1181af3d5f96f45ad72efc57c7cb3d0bef..360c01896f675cdf6ac4d26248de1c7bb61df0cc
```

Exit `0`; wall time 0.025 s; outer timeout 20 s. Logs: `diff-check.stdout`, `diff-check.stderr`.

The Make target invokes `timeout 120 python3 -B scripts/test/family/test_qualification_envelope.py`: **15 tests passed**, with 0.007 s reported by unittest. The independent runner also installs a 120-second alarm. `git diff --check` produced no diagnostics.

| Independent component control | Count | Parent result | Repaired result |
|---|---:|---|---|
| Genuine component, before and after | 4 total calls | PASS twice | PASS twice |
| Wrong path in A only, each artifact | 10 total calls | REJECT ×5 | REJECT ×5 |
| Wrong path in B only, each artifact | 10 total calls | REJECT ×5 | REJECT ×5 |
| Identical wrong path in both A/B, each artifact | 10 total calls | PASS ×5 (reproduced defect) | REJECT ×5 |
| Both A/B use another artifact role's real path | 10 total calls | PASS ×5 (reproduced defect) | REJECT ×5 |
| Original preserved ADDITIONAL-MUTANT-1..5 | 5 calls | Not rerun | REJECT ×5 |

These are **49 component validations**, all matching the declared expectations. Single-generation path changes fail with `R5 A/B artifact mismatch: <field>`. Identical both-generation changes reach the repaired join and fail with `R2 artifact logical path differs from its original D3 role: <role>`. Both-generation cross-role path substitutions fail at that same repaired join. `RESULTS.json` records every result and diagnostic. The 15 newly constructed A-only/B-only/both-path mutant files retain the exact metadata used.

The separate **40 helper controls** all passed: for each of five roles, two positives and six negatives cover wrong path, another role's path, unknown role, missing role, identical duplicate, and duplicate with a different path. Details are in `HELPER-CONTROLS.json`. Receipt mutation for missing/duplicate roles is tested at the helper seam only; the genuine original D3 receipts remain untouched.

Preservation and integrity commands were also run directly, both with exit 0 and a 120-second internal alarm:

```sh
python3 -B /private/tmp/cabol-completion-20260908/private-d3-path-repair-independent-evidence/preserve.py
python3 -B /private/tmp/cabol-completion-20260908/private-d3-path-repair-independent-evidence/verify_integrity.py
```

The three primary checks were launched through:

```sh
python3 -B /private/tmp/cabol-completion-20260908/private-d3-path-repair-independent-evidence/run_checks.py
```

**Limits and handoff**

This is an ordinary private repair review of 19 added lines. Runtime evidence is the retained historical Karda FC00 native A/B component, with all five artifacts present. No native producer rebuild, native API suite, fresh full40 run, absent-blueprint integration fixture, or full-envelope qualification was attempted. Those checks were outside the requested scope. The runtime checks establish the repaired path join on this component; source inspection establishes its correspondence to the current producer. They do not establish the origin of arbitrary rewritten D3 originals. The checker still relies on the stated original-owner/pair-member trust boundary.

No further check is needed to disposition this exact delta. Any later full40 qualification must use its own fresh, authorized producer/gate evidence. The five path findings are resolved for this repair; the broader cfb review's other findings and qualification conclusions are not reassessed here.

Full evidence: `/private/tmp/cabol-completion-20260908/private-d3-path-repair-independent-evidence`. `SEAL.json` records this report's SHA-256 and hashes every evidence file present at sealing, excluding the seal itself. The user-facing final response is separate from this report.
