**REJECT for full-gate rerun.** The correction closes the unhashable-status traceback, but does not meet the requested invalid-string refusal boundary. Nonempty invalid status strings still cause `--write` to publish a refreshed ledger and discard submitted inventory evidence. Correct that boundary before scheduling the expensive full gate.

Reviewed exact candidate `c3738951ef3efb7d010bf7b271f637956cecabc6`, tree `391a45ee9611ebbb2ecb59993b4613deb606e716`, in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, branch `controller/stage0-ledger-v2-correction-20260915`, on 2026-09-16. The narrow delta from `2bb047e54ea4d3ca6a9b718ec43e0885d2e9c308` is two files, 104 insertions and one deletion. Candidate files were not edited.

Applicable `CLAUDE.md`, the active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, the [cumulative rejection](../stage0-reconciliation-schema-v2-2bb047e54-cumulative-astra-2026-09-16/REVIEW.md), and the [previous gate receipt](../stage0-reconciliation-schema-v2-2bb047e54-full-gate-2026-09-16/GATE-RESULT.md) establish the review boundary. Candidate and controller instruction bytes agree. No applicable `CONTEXT.md` was found on the reviewed paths or ancestors.

1. **P2 — reject invalid enum strings before evidence merge instead of refreshing them into a valid status.**

   At `scripts/test/family/check_locked_surface_migration_ledger.py:1976–1986`, the new guard calls `_stable_string(previous_status)`. That helper accepts every nonempty string. With a census-derived `embedded_inventory_status: "open"`, a submitted `"invalid-status"` or `" "` therefore passes the guard. It then satisfies `previous_status not in {"open", "reviewed"}`. The retained branch at lines 1989–1994 drops the submitted status, inventory reviews and programs. `--write` exits 0 and atomically replaces the output with the derived `"open"` status, without a diagnostic. Both audits reject the same original submitted bytes as `invalid embedded_inventory_status`.

   This is a verified incomplete correction against the requested invalid-string refusal criterion. It is not an additional unhashable-value exception and is not claimed to be semantic closure or a newly introduced historical regression. The refresh logic already existed. The new guard simply leaves this malformed input able to enter it.

   The added test at `test_locked_surface_occurrence_schema.py:2153` covers null, booleans, numbers and containers but no invalid nonempty strings. Its direct-merge and CLI matrix therefore does not guard this case.

   Required correction: for a present status on the census-derived open branch, check both string type and membership in the supported prior-state enum before the dependent refresh decision. Preserve the designed omitted-status behavior and valid `open`, `reviewed`, and `not-applicable` refresh behavior. Add paired direct-merge and real CLI tests for `"invalid-status"`, whitespace, and the empty string. Refusals must have the established diagnostic, ordinary nonzero exit, no traceback, and unchanged existing output. Do not coerce strings, silently filter invalid evidence, or use a broad catch.

The independent reproducer starts from the retained `runtime_authority_fixture`, not the newly added convenience fixture. It appends `(* IDENTIFICATION DIVISION. PROCEDURE DIVISION. *)` to the real OCaml host, updates the host and exact source bytes, constructor/proof/predicate source hashes, row hash/byte count and semantic digest, and commits the host at `src/cabol.ml`. The independent census derives `open`. Its reviewed control records that both markers occur only in the comment and supplies an empty program inventory. All seven public validations accept that control before export.

The scratch repository retains its committed source, authority, catalog and preflight. The subprocess checker differs from the candidate only in the two fixture authority/catalog path constants and their two SHA-256 pins; the shared schema is copied byte-for-byte. Expected-document derivation, source census, validators, merge and publication are real. Each mutation changes only the submitted ledger status, or omits it. No candidate-authority repinning is used to admit a malformed submitted status.

| Submitted status | `--stage0-audit` | `--audit` | `--write` |
|---|---|---|---|
| `reviewed` | 0 | 0 | 0; reviewed evidence retained |
| `open` | 1; inventory remains open | 1; inventory remains open | 0; open retained |
| `not-applicable` | 0 | 0 | 0; fresh census changes it to open |
| omitted | 1; invalid status | 1; invalid status | 0; derived open retained |
| null, true, false, 0, 1, 1.0, empty string, list, mapping | 1; invalid status | 1; invalid status | 1; structured invalid-status refusal |
| `" "`, `"invalid-status"` | 1; invalid status | 1; invalid status | **0; evidence dropped and output replaced** |

Every case was repeated. There are **92 completed subprocess observations**: 80 from the initial bounded collector and 12 from a list/object continuation, with the first two list audit observations intentionally repeated. All 72 completed refusals preserve SHA-256, byte count, inode and nanosecond mtime. Successful audits also preserve the file. Status, stdout and stderr match across repeats. No completed product subprocess returned `Traceback` or `EXCEPTION`. The initial collector's outer timeout interrupted a further list-audit invocation; no result is claimed for that incomplete child.

For the first `"invalid-status"` write, the original SHA-256 was `b47aaf82ead89150012b38ad8daa9bc05613727aefd004a341a34823413043b6` (5,055 bytes, inode 245180432, mtime_ns 1789546129407836681). The successful write produced `0bad2dd9b976fe29aeb838dda1a6b4b8c6b20f45a1edf0f0b88e9479f3032d15` (4,844 bytes, inode 245180989, mtime_ns 1789546131514814093). The repeated write produces the same output hash and another replacement inode. The exact input ledgers and stdout/stderr are retained.

Direct merge independently confirms `ValueError` with `invalid embedded_inventory_status` for null, true, false, 0, 1, 1.0, empty string, list and mapping. Omission returns the expected open row. Reviewed/open values survive. `not-applicable`, whitespace and `invalid-status` all currently yield the derived open row; the last two are the finding.

The corrected membership operation is now type-safe for JSON values on the relevant open branch. Omission yields hashable `None`; non-open derived rows short-circuit before membership. An AST inventory of every membership expression in `merge_evidence` found no second enum/status membership. The remaining operations use a constant string against the validated previous dictionary or iterate its JSON object keys against constant field sets. Row IDs are validated before `old_by_id` indexing. Adjacent audit enum checks guard their membership with `_stable_string`. The patch introduces no coercion, compatibility branch, fallback, or broad catch. It retains the filtering branch, which is appropriate for valid prior `not-applicable` evidence but still receives invalid nonempty strings.

Retained-package inspection checked shared row/reconciliation validation, the common strict JSON decoder, trusted expected-document derivation, write error handling and encoding-before-publication, the migration CLI, and Makefile bounds. Those four other package files are byte-identical to the previous exact gate. Existing constructor/provenance, source, graph and receipt obligations remain outside this narrow correction; they are not newly accepted by this report. AST inventory finds 61 distinct migration tests and 144 distinct occurrence tests, with no duplicate names. No test or assertion was edited during review.

Commands used the existing Nix-store Python 3.12.10, `PYTHONDONTWRITEBYTECODE=1`, `-B`, and `set -o pipefail` for logged pipelines:

```sh
timeout --kill-after=5s 180 python3 -B "$E/probe.py"
timeout --kill-after=5s 60 python3 -B "$E/remaining-probe.py"
```

The first collector exited **124** after 80 complete observations; it is not an overall passing collector. The continuation exited **0** with 12 complete observations. Each child has a 20-second bound. The completed observations above are recorded individually, rather than inferred from a collector exit.

```sh
timeout --kill-after=5s 180 python3 -B   scripts/test/family/test_locked_surface_occurrence_schema.py   OccurrenceSchemaV2Test.test_merge_evidence_embedded_status_is_typed_before_membership   OccurrenceSchemaV2Test.test_public_audits_reject_malformed_embedded_hash_and_disposition   OccurrenceSchemaV2Test.test_graph_keeps_every_product_produced_by_one_occurrence   OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash   OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

**Inconclusive, exit 124; no unittest completion summary.** This focused selection overlapped the initial independent collector. No pass or comparative timing conclusion is claimed.

```sh
timeout --kill-after=5s 60 python3 -B   scripts/test/family/test_locked_surface_migration_ledger.py
```

**Inconclusive, exit 124; 56 progress dots, no completion summary.** This 61-test suite ran after the collector continuation, without another review-owned suite. A following `uptime` observed host load averages **106.67, 85.85, 65.41**. No unrelated process was signalled. The original gate timeout remains unchanged; a complete current migration-suite pass still needs a serialized rerun after contention drops.

```sh
timeout --kill-after=5s 60 python3 -B   scripts/test/family/test_locked_surface_occurrence_schema.py   OccurrenceSchemaV2Test.test_graph_keeps_every_product_produced_by_one_occurrence   OccurrenceSchemaV2Test.test_runtime_bindings_use_full_enrolled_identity_and_hash   OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
```

**Exit 0; three tests passed in 6.565 seconds, `OK`.** The full occurrence gate was not run. No surviving review-owned test process remained after bounded commands finished.

Identity checks pass. The exact commit/tree match the request. Bases `6a7a18068`, `e69a2e01`, `185808340`, `0229f03b0`, `ec1079dac`, `a3adf1ccf` and `2bb047e54` are ancestors. The cumulative diff still contains exactly six files, now 6,332 insertions and 449 deletions; `git diff --check 6a7a18068..HEAD` exits 0. All six working files match their committed blobs. Candidate status is clean before and after. Package SHA-256 values:

```text
9f3aed96f76e24d33b20f9dfcb8ea89e838189488faa06958f53323c7a39d926  Makefile
b1bf628bae73df41b7c85dd62e4262e7223176b1c9fa770cfae8463411e9d42d  scripts/test/family/check_locked_surface_migration_ledger.py
0e60b092bb49f5017fc323c71be8df775777b37cf6e152c358a0e848def1c458  scripts/test/family/locked_surface_occurrence_schema.py
0f973543757e22122a9606377489f8086a361aec108568bdbb5ec57907745d33  scripts/test/family/migrate_locked_surface_reconciliation.py
186102cf53a53c6976c2922575e42e80c7140208053dfee4fa9c29f732889ea9  scripts/test/family/test_locked_surface_migration_ledger.py
5032a2f499497ecb859de23cb23ca77ca090aaf29e76fe17bb4e2f17b0fbd876  scripts/test/family/test_locked_surface_occurrence_schema.py
```

The previous gate receipt SHA-256 is `4bc2291567b4782a5e7d7dff8403bb07e644cadb083dcf5826d5646976b34d25`. Its six recorded hashes match the actual `2bb047e54` blobs, and its tree is `389d6cd56eeaeeb6d94b9139c053b2c73235cabb`. Four package hashes remain equal; checker and occurrence-test hashes changed. Its successful 61/143 result **does not qualify this 61/144 candidate**. Both real ledger hashes still match that receipt, and both complete snapshots are unchanged throughout this review:

| Ledger | SHA-256 | Bytes | Inode | mtime_ns |
|---|---|---:|---:|---:|
| Controller | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` | 11628007 | 233350408 | 1789392383807807861 |
| Candidate | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` | 10818856 | 235623338 | 1789419258054154698 |

Evidence is retained outside both worktrees at:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-c373-review-dcexdc0y
```

Here `$E` in the commands denotes that exact path. It contains both collector scripts/logs/results, the committed scratch fixture, exact submitted ledgers, direct-merge results, repeat summary, membership inventory, test logs, before/after snapshots, Git identity and gate binding. Key evidence hashes:

```text
17f2477e1392e16dad0fa1a237fde828567495db6db194163c93f6ba0949368d  probe.py
2a3c33c54e4f6a5cdb5a7317314142f1c8f5fabca36fcffae0b5b08446c8a8ff  remaining-probe.py
691e057c2eb4551c911d6ecbec01af67e8e5fb7f53f39875c67da3e4d8a3bce3  merge-status-results.json
b74aa01acd632ef452e51e77b225e2cfef3f75e73599e4deeb4c6a3a30ae6057  remaining-status-results.json
e6a9a933c147dcea4c39be91734bdaddb69014cf00efa5389cb3a1ca9cafa317  direct-merge.json
06f0d3d7c4d25749d62a811805b31165ff9504f2733907741a5fc13c4895c7a7  summary.json
ea615a10c0df8522ea5816287864f49d4a820a59942e4840960802b4732c2fb7  identity-before.json
ea615a10c0df8522ea5816287864f49d4a820a59942e4840960802b4732c2fb7  identity-after.json
9d86be51d10acc743b3af51d8add5719dbc695e77da4a11597f437e84039894d  gate-binding.json
```

Deferred **P** (real-source semantics/full census), **M** (complete migration-conflict qualification), **R** (permanent original 92-case acceptance matrix), and **A** (final independent original-package acceptance from `62c5ae19f9863b4fae6cfba67aece75ca65205fa`) remain open. The 92 subprocess observations here are this status matrix, not deferred R. No language census or Stage 0 exit is accepted; Stage 1 is not authorized. Structural agreement, source hashes and fixtures do not independently accept source-language semantics.

Only this report is written and committed in the controller repository, initially inspected at `1f392bba25b04c81912541b559a55399bbeb8c26`. Its pre-existing modified migration ledger and untracked `lode/FIVE-LANGUAGE-ANALYSIS-2026-09-16.html` are preserved. No candidate edit, integration, real-ledger publication, dependency installation, Dune/Lean build, push or deployment occurred. Fix the invalid-string boundary, repeat the smallest affected checks under controlled load, obtain bounded review, then schedule the exact-candidate full gate and cumulative acceptance review.
