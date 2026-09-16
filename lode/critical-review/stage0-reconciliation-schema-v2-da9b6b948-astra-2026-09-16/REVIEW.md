**ACCEPT the exact enum correction for a controlled full-gate rerun.** The previous invalid-string finding is closed. For a census-derived open row, a present prior `embedded_inventory_status` now accepts exactly `open` or `reviewed`. All tested invalid values refuse both audits and `--write` without a traceback or output replacement. No blocking finding remains within this bounded correction. This verdict does not accept the complete schema-v2 package or exit Stage 0.

Reviewed candidate `da9b6b948653cfb3aedeb335a14cd59994db34d8`, tree `028005f2d8bce5a8bedcef5f880f8226284062d7`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, branch `controller/stage0-ledger-v2-correction-20260915`, on 2026-09-16. The candidate remained clean and immutable throughout review. The comparison base is `c3738951ef3efb7d010bf7b271f637956cecabc6`; the range includes intermediate commit `961ad11485575536426492a1a22ab57323cc7baa` and changes three files, with 28 insertions and eight deletions.

The [prior rejection](../stage0-reconciliation-schema-v2-c3738951e-astra-2026-09-16/REVIEW.md) establishes the failure being corrected. The current review instruction explicitly requires the present prior-state enum `{open, reviewed}` and rejection of `not-applicable` on the derived-open branch. That instruction supersedes the previous report's recommendation to retain the old `not-applicable` refresh behavior. The changed migration test follows this explicit boundary. Its previous acceptance assertion was not silently weakened. The two rewritten positive-audit assertions are equivalent for their unchanged `reviewed`/`open` control loop.

Applicable project instructions and the active five-language migration goal were inspected. Controller and candidate instruction bytes agree. No applicable `CONTEXT.md` was found on the reviewed paths or ancestors.

At `scripts/test/family/check_locked_surface_migration_ledger.py:1976`, the guard first establishes the derived-open branch and presence of the prior field. `_stable_string` checks `isinstance(value, str)` and nonemptiness before enum membership. Boolean short-circuiting prevents lists and mappings from reaching that membership operation. Invalid present values raise the existing structured `ValueError` before evidence is merged. The subsequent refresh membership is safe: present values are validated strings; omission yields hashable `None`; other derived states short-circuit before membership. Omission still regenerates the expected open state.

At line 2035, document validation applies the same exact enum check against the trusted expected row. Consequently, `not-applicable` can no longer bypass the public audits when the census derives an open embedded inventory. The CLI catches the merge refusal before encoding, temporary-file creation, or `os.replace`. No coercion, fallback, compatibility branch, broad catch, or invalid-evidence filtering was added.

Only `merge_evidence` and `validate_document` changed in the checker. Its adjacent audit enum and other enum checks remain unchanged. The shared schema, migration CLI and Makefile are byte-identical to the prior candidate. A separate non-embedded fixture still accepts its legitimate `not-applicable` status through all three real CLI routes. This is a different derived state, not an exception to the corrected prior-state enum.

The independent probe adapts the previous rejection reproducer, starting from `runtime_authority_fixture`, rather than the new embedded-status convenience fixture. It appends an OCaml comment containing the CABOL census markers, updates the exact source bytes and their dependent hashes, and commits the source at `src/cabol.ml`. The census derives `open`. A reviewed control records that the markers are only in the comment and supplies an empty program inventory. All seven public validations accept that control before export.

The retained scratch repository contains committed source, authority, catalog and preflight metadata. Its checker differs from the candidate in exactly four assignments: the two fixture authority/catalog paths and their SHA-256 pins. An AST comparison verifies that restriction. Its shared schema is copied byte-for-byte. Census derivation, document validation, evidence merge and publication remain real. Each status mutation changes only the submitted ledger; it does not repin the authority to admit the mutation.

| Submitted status on the derived-open row | `--stage0-audit` | `--audit` | `--write` |
|---|---|---|---|
| `reviewed`, with valid review evidence | 0 | 0 | 0; status and evidence retained |
| `open` | 1; inventory remains open | 1; inventory remains open | 0; status and evidence retained |
| omitted | 1; invalid status | 1; invalid status | 0; derived open state retained |
| All 19 invalid values below | 1; invalid status | 1; invalid status | 1; invalid-status refusal, output unchanged |

The invalid set is `not-applicable`, null, true, false, 0, 1, 1.0, -1, 1.5, empty string, a space, tab/newline whitespace, `invalid-status`, ` open `, `REVIEWED`, an empty list, `["open"]`, an empty mapping, and `{"status":"open"}`. These cover exact membership, empty and nonempty containers, numbers, booleans, whitespace and strings that would need normalization.

All 22 cases ran through all three subprocess routes twice: **132 completed observations**, with identical status/stdout/stderr across repeats. There were 122 refusals, including **38 rejected writes**. Every refusal preserved exact output bytes, SHA-256, byte count, inode and nanosecond mtime. Successful audits also preserved the file. No subprocess emitted `Traceback` or `EXCEPTION`. All 19 invalid cases included `invalid embedded_inventory_status`. The additional non-embedded control passed its three subprocess routes. All 22 direct-merge checks passed: 19 structured `ValueError` refusals and three correct controls.

For example, the first `not-applicable` write exited 1 with `invalid migration ledger: cabol:src/cabol.ml: invalid embedded_inventory_status`. Before and after, the ledger was 5,055 bytes, SHA-256 `494ffa210f4ab82c131fe9bb501b1d94db1e4f8859c4ce666212c138fe521987`, inode `245503756`, mtime_ns `1789548174307634483`.

The following checks ran serially from the candidate worktree using the existing Nix-store Python 3.12.10. Each used `PYTHONDONTWRITEBYTECODE=1`, `-B`, `set -o pipefail`, and a `tee` log. `$E` denotes the retained evidence directory below.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B \
  scripts/test/family/test_locked_surface_occurrence_schema.py \
  OccurrenceSchemaV2Test.test_merge_evidence_embedded_status_is_typed_before_membership \
  OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition
```

**Exit 0; two tests passed in 84.664 seconds, `OK`.** This includes the permanent repeated invalid-status CLI matrix and adjacent malformed-hash/disposition guards.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B "$E/probe.py"
```

**Exit 0; the independent matrix, adjacent control and direct merges all passed.** Each child subprocess has a 20-second timeout. There was no interrupted or partial collector.

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B \
  scripts/test/family/test_locked_surface_migration_ledger.py
```

**Exit 0; all 61 tests passed in 19.909 seconds, `OK`.** The existing 60-second suite bound was retained. The full occurrence gate was not run, as instructed. The combined Make target would run that full gate, so only its bounded migration-suite command and the requested focused selection were used. No dependency installation, compiler build or unrelated process signalling occurred.

The frozen cumulative scope remains exactly six files, with 6,355 insertions and 452 deletions against `6a7a18068`. `git diff --check 6a7a18068..HEAD` exits 0. Bases `6a7a18068`, `e69a2e01`, `185808340`, `0229f03b0`, `ec1079dac`, `a3adf1ccf`, `2bb047e54` and `c3738951e` are ancestors. All six worktree files match their committed blobs; their complete before/after snapshots are unchanged. AST inventory finds 61 distinct migration tests and 144 distinct occurrence tests, with no duplicate names. Package SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
0905810f266892efc23205357beac86daefdb8a7b6fe5fd054732818c7bb0318  scripts/test/family/check_locked_surface_migration_ledger.py
0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
8f6a7d326e8bf348cbc02f7550bc002de6614c20c47d3ac068aee869eb7f3961  scripts/test/family/test_locked_surface_migration_ledger.py
560ad67ee25717140bab37664b6063f4458d0a3cc02a12fb3a91d4bd05d7b85d  scripts/test/family/test_locked_surface_occurrence_schema.py
```

Both real migration ledgers are unchanged throughout this review:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

Evidence is retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-da9-review-ej7s_m_4
```

It includes the probe and log, exact submitted ledgers, all subprocess records, scratch repository, direct results, adjacent control, test logs, reviewed diff, AST checks and before/after snapshots. Key evidence hashes:

```text
2e80b6af16b3aded2594a2c345d60a9290822b840a0bee98315bf5e2d01a9647  probe.py
0ef5c529415e7f2b999a4724d357243bab857d000174bdc9f584228dfde95b7c  merge-status-results.json
ac3cf7074e77ee1e69ab650392bd974167487b4a433868e0c53d10e7a0335107  direct-merge.json
46907ec66f8d29f8f9faec6a41ea1b2f302560b9b62a1fde225b0e23a83a8b22  adjacent-enum-control.json
4051c29b142353d97d0638831883f41a310e7ad3aff2a22fc2e5ae954dca0629  summary.json
5de2e876e33f3dbf5e3c94659dc58d5210402dbb8a3d86b0e8ebc73bed55a7b7  focused-tests.log
87a03e788dad93b79f50621ab2263a5431d4d9ae19b9453df6df1953a0e8b9fc  migration-tests.log
e1fe3ab4914bf3012d72f50528e0db78a4ab537907bab8921e2c1a4914f3c64c  before.json
5087e62ea54500bf7d3c77ade0e083f0ee5f09ffb76c026c044581d626c00f35  after-tests.json
f2a3149d45c4be7b9f3291baf804a0da05365dea813bb7c419ba697f928d268b  static-evidence.json
```

Deferred **P** (real-source semantics/full census), **M** (complete migration-conflict qualification), **R** (permanent original 92-case acceptance matrix), and **A** (final independent original-package acceptance from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`) remain open. This status matrix does not close R. Prior full-gate results do not qualify this exact candidate. The next step is the serialized exact-candidate full gate, followed by the required cumulative acceptance review. No language census, source-language semantics, Stage 0 exit or Stage 1 work is accepted here.

Only this report is written and committed in the controller repository, initially inspected at `1ce8e8170f2a886b3a1d9337ac3af01aa79db94b` on `integration/four-language-completion-20260908`. Its pre-existing modified migration ledger remains untouched and unstaged. There was no candidate edit, integration, real-ledger publication, push or deployment.
