# Stage 0 exit: owned consumer census and exact open dependencies

**Status: frozen acceptance design; production writer ACL remains closed until
an Astra-authored finite red is measured, committed, and independently accepted.**
This document does not claim Stage 0 acceptance or whole-goal completion.

Authority: CURRENT STEERING and Stage 0 in
`../GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`,
`FINITE-RED-PROTOCOL-2026-09-18.md`, `STAGE0-WORK-ORDERS.md`, and
`../../critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
Current steering supersedes the older Stage 0 host-evidence launch order.

Reviewed base: `caa84da9093edd1ffbfffd49c20704b1cf8b72c0`, read-only at
`/private/tmp/cabol-stage0-exit-caa84`.
Evidence: `/private/tmp/stage0-exit-acceptance-astra-20260918/`.
The controller's dirty migration ledger was not an analysis input. Its contents
must not be copied into a candidate as accepted evidence.

## Acceptance boundary

Stage 0 exits when the five locked fixtures have exact drift checks and every
live source or source consumer has an owned disposition. Exact open dependencies
are allowed. Missing rows are forbidden.

The fixture comparison decodes HTML entities and compares the resulting UTF-8
code-block bytes with the corresponding fixture. Preserve all source whitespace,
indentation, comments, declaration order, spelling, and terminal-newline state.
The manifest binds the whole HTML authority and all five fixture hashes. Passing
this gate proves source identity, not frontend compilation or artifact behavior.

The consumer census includes standalone and embedded sources, public and
installed interfaces and commands, AST/lowering consumers, build and driver
consumers, examples, copybooks, diagnostics, artifacts/maps/goldens, family
evidence, documentation, and editor/LSP consumers. Physical ownership must not
depend on finding a language-looking token in the consumer.

A row needs a stable unique ID, immutable source provenance, an owner, a work
order, and one of the goal's dispositions: supported-positive,
supported-negative, legacy-migration-input, historical-evidence, or
approved-removal. Approved removal needs its actual approval. Historical and
legacy fences must be explicit. Preserve supported contract behavior; a
well-formed validator that rejects a runtime vector is not a parse/check-negative
source and cannot become only a retirement diagnostic.

An unknown route, ABI, purpose, grammar requirement, runtime outcome, embedded
assembly, or impact remains an exact open question. No identifier, filename,
lexical marker, test label, or artifact name supplies semantic evidence. Existing
ownership/disposition entries are migration obligations, not proof of execution.

## Measured base evidence

All commands ran with `PYTHONDONTWRITEBYTECODE=1` in the immutable review tree.

| Command | Result |
|---|---|
| `timeout 60 make test-locked-fc01-sources` | Exit 0; 3 tests passed; all five exact fixture comparisons passed. |
| `timeout 60 make test-locked-surface-migration-ledger` | Exit 2; all 61 unit tests passed; the real ledger checker rejected the old pinned CardaLog authority. |
| `timeout 60 make audit-locked-surface-migration-stage0` | Exit 2; authentic authority and row-evidence diagnostics. |
| `timeout 60 python3 -u /private/tmp/stage0-exit-acceptance-astra-20260918/inventory_probe.py` | Exit 0 after a reviewer-script correction; old/current scanner census and frozen identity comparison retained. |
| `timeout 20 python3 /private/tmp/stage0-exit-acceptance-astra-20260918/omission_probe.py` | Exit 0; 44 omitted physical source/interface candidates with explicit CABOL AST/parser/checker references. |
| `git diff --check` and `git status --short` | Exit 0; review worktree remained clean. |

The initial inventory probe had a reviewer-script `KeyError: question`. Its
transcript is retained; it is not a product failure or a semantic red.

The tracked ledger has 2,282 rows. Every row has an owner and accepted
disposition; every baseline remains open. Its row set and all frozen identity
fields exactly match its old census
`e6827f7ef3aca40b685f08f7de10c36af280540e` under the existing scanner.
The same scanner at the reviewed base finds 2,283 rows: its sole new row is
`shared:scripts/test/family/test_locked_surface_occurrence_schema.py`.
Three existing sources changed after the old census: the locked AdaBasic
fixture, `Makefile`, and the locked fixture manifest. Preserve their old-byte
provenance; current bytes are separate evidence.

**That scanner is not a complete consumer census.** Its root/extension/token
selection omits real AST consumers. Direct proof:

- `src/midnight/midnight_ir.mli:2375` exports
  `lower_program : Cabol_common.Ast.program -> t`.
- `src/midnight/midnight_ir.ml:13704` lowers the program's declarations,
  paragraphs, and entry points.
- `src/midnight/dune` declares the live `cabol.midnight` library with
  `cabol.common`, `cabol.parser`, and `cabol.validation` dependencies.
- Both the implementation and interface are absent from the ledger and return
  `None` from `classify_candidate`.

The 44-file list below is a verified lower bound on omitted candidates, not a
claim that a reference search closes the dependency graph. Merely adding the
single new scanner row cannot establish Stage 0 completeness.

The tracked CardaLog occurrence authority has 866 occurrences across 76 host
rows; all 76 host rows already exist. Its resolution kinds are 314 program,
118 assembly, 367 external, and 67 non-source. Its hash matches the accepted pin.
The current stricter loader produces 186 errors: one missing registry hash,
118 missing assembly-ID resolutions, and 67 rejected old non-source resolutions.
The old authority generator cannot produce the later semantic evidence by
rerunning its copying operation. Preserve those bytes and occurrence identities.

The direct row audit produces 3,535 diagnostics. The public command also reports
the 186 authority defects and Make's failed-target line. These are real failures,
but the unconditional complete-baseline and complete-embedded-inventory demands
exceed the current Stage 0 exit contract when exact open work is present.

There are 406 old R2 dependencies without row ID, question, or source provenance:
171 CardaLog rows and 235 PasCard rows. The ledger also retains 61 open embedded
inventories, 66 noncanonical corpus-role values, and 16 invalid embedded-program/
review pairs. Keep these unresolved facts visible; do not advertise them as
accepted semantic evidence.

### Evidence hashes

| Evidence | SHA-256 |
|---|---|
| `REVIEW.md` | `9c7832ca987c3addeae9526c77acd0147de21400853dbbae60543fa538c01011` |
| `commands.json` | `a42c2803b42ad250b84a545c77cbcdee6c766e6983fa67aaf72679a0d6fff2c6` |
| `inventory.json` | `97063c58b25e93d07461dbcd22321a194dbb115d876ae60d3e1e59dab254faf7` |
| `omissions.json` | `29c114abc583358aab6e3edc052545fecf61b522e4735788e4c73597521d7b8d` |
| Tracked base `migration-ledger.json` | `e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9` |
| Tracked CardaLog authority | `1f4a74ca12a5c1d8a62bf087df372aa8180fbf8a5108711938c1b85c96baf796` |
| Phase 8 HTML | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` |

`source-hashes.json` and `SHA256SUMS.json` retain the remaining source, fixture,
probe, and transcript hashes. The independent inventory and omission probes are
retained beside their output. Their conclusions can be reproduced from the named
immutable base; temporary evidence is not a new repository authority.

## Direct architecture correction

Add a dedicated Stage 0 exit gate. Leave the existing broad checker, Stage 0
audit, final audit, and their tests unchanged. The new gate proves census
identity, ownership, dispositions, and exact open work. It must not suppress the
strict audit's errors or relabel its old authority as semantically reconciled.

Keep one migration ledger. Preserve its old source bytes/hashes/references and
all prior evidence. Add the smallest explicit metadata for a pinned extension
census if needed; do not silently rebase historical identities to current bytes
or introduce a second inventory truth store. New rows must bind their own actual
immutable source identity. Verification is read-only.

The dedicated gate must authenticate the authority/catalog bytes and retain every
known occurrence-to-host obligation. Its ownership check does not require the
later assembly/product/semantic reconciliation to be complete. Record the exact
old-authority schema and reconciliation defect as open work on the affected
owned rows, with the authority hash and relevant occurrence IDs. Do not invent
assembly IDs, typed products, runtime facts, or success receipts.

### Consumer closure before writer dispatch

Astra/controller design freezes the concrete physical consumer set before Luna
receives the implementation order:

1. Start from the reviewed public frontend/compiler roots and live Dune
   library/module declarations. Follow their source and interface dependencies
   and known clients, including reverse AST consumers such as Midnight and
   Blaster. Include paired `.ml`/`.mli` interfaces, build stanzas, and source-map
   interfaces.
2. Reconcile this closure with the old pinned rows, every current standalone
   language source, reviewed lane manifests, the known 866 occurrence records,
   the one new scanner row, and the 44 omitted candidates below. Retain any
   conservative physical consumer whose impact is unresolved.
3. Bind each retained path to actual pinned bytes, its owner, a disposition,
   and evidence of why it is in the consumer closure. An unresolved impact is
   a precise open dependency. It is not a reason to omit the path or infer a
   contract's meaning.
4. Commit the reviewed path set and provenance in the bounded work order or
   existing ledger metadata. It must be source-derived, not a guessed list.
   The writer mechanically enrols that set. The new gate detects omissions,
   duplicates, identity drift, and unaccounted new consumers.

This is a conservative physical-file census. It requires neither exhaustive
OCaml value-flow proof nor a new host-evidence resolver. Discovery outside the
frozen set must be retained and assigned before acceptance, not silently omitted
and not turned into another semantic leaf matrix.

### Normalize the 406 dependencies

Normalize every CardaLog/PasCard R2 dependency in this package. Each obligation
must have a stable ID, exact `row_id`, responsible `owner`, bounded
`work_package`, row-specific `question`, `required_evidence`, and immutable
`evidence_source`. Use the existing row's actual source provenance; include an
occurrence ID/span when that is the unresolved unit.

Preserve the former dependency detail and prior evidence. Leave
`baseline_status` open. A route, purpose, ABI, extraction, grammar, or behavior
question may stay unresolved. Required evidence describes what a later owner
must establish; it never claims that the command already ran. A lane-wide R2
label or an unbound generic question is insufficient.

Other stale role/embedded-evidence defects must receive exact correction
obligations or factual repairs within the accepted scope. Do not make fabricated
semantic repairs to satisfy the stricter audit.

## Finite TDD package

Use one public Stage 0 ownership/completeness seam with 8–16 closed leaves.
Astra authors the tests and exact source inputs, measures the immutable base,
commits the leaf table and raw evidence, and completes mechanical preflight.
A different Astra accepts that exact red commit before the production ACL opens.
Luna copies the committed contract; it does not invent oracles from this prose.

The closed table must cover paired controls for complete census versus missing
rows, valid ownership/disposition versus invalid ownership/disposition, exact
open obligations versus unbound obligations, source identity versus drift,
AST-only consumer enrolment versus omission, and pinned occurrence-host coverage
versus missing or altered input. Exact unresolved work is a positive Stage 0
case and remains insufficient for strict final closure. Reuse the already
passing five-fixture drift target; do not create a new language syntax matrix.

The red must exercise existing production behavior. A test harness can accept
an explicit checker command and run the base's existing
`check_locked_surface_migration_ledger.py --stage0-audit`; green runs the same
unchanged assertions against the new dedicated gate. Record the exact argv in
each measured leaf. A missing future script/flag/import, setup failure, timeout,
or unrelated authority error masking the intended assertion is not semantic red.
Do not invent a stub whose intentional failure is presented as the base defect.

Proposed finite-test driver interface, to be committed by the Astra red author:

```sh
# Red: exact immutable base behavior, with measured positive/negative inputs.
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_stage0_exit.py --checker scripts/test/family/check_locked_surface_migration_ledger.py --checker-arg=--stage0-audit

# Green: identical committed test inputs/assertions, new dedicated checker.
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_stage0_exit.py --checker scripts/test/family/check_locked_surface_stage0_exit.py
```

These are the proposed driver commands, not commands already executed in this
read-only review. The author must implement and measure them before dispatch.
The red result must fail for the named Stage 0 defect; each control must reach
its intended seam. Any necessary fixture/interface adjustment is made by the
Astra author before the table is frozen, not improvised by Luna.

## Exact writer ACL after red acceptance

One isolated task worktree; one controller-dependency writer. The ACL is:

- `scripts/test/family/check_locked_surface_stage0_exit.py`: new read-only
  dedicated exit gate.
- `scripts/test/family/test_locked_surface_stage0_exit.py`: the committed finite
  contract only; no oracle changes during green implementation.
- `Makefile`: only the self-documented `test-locked-surface-stage0-exit` target,
  its `.PHONY` entry, and selection of the measured checker command.
- `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`:
  reviewed additional rows, exact dependency normalization, and minimal pinned
  Stage 0 identity metadata. Preserve prior evidence and open status.

No other path is writable. Controller owns work-order design, review,
integration, and status changes. Any need for another path requires an explicit
bounded ACL amendment. Do not edit the broad checker or existing tests.

## Acceptance commands

Run sequentially in the isolated candidate and again in independent review:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 make test-locked-surface-stage0-exit
PYTHONDONTWRITEBYTECODE=1 timeout 60 make test-locked-fc01-sources
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py
PYTHONDONTWRITEBYTECODE=1 timeout 60 make audit-locked-surface-migration-stage0
PYTHONDONTWRITEBYTECODE=1 timeout 60 make audit-locked-surface-migration-ledger
git diff --check
git status --short
```

The first three gates must pass. The two old broad audits remain strict. Retain
their exact remaining failures and bind them to explicit still-open work; their
failure is not whole-goal acceptance. The diff must remain inside the exact ACL.
Independent Astra acceptance must verify the complete consumer closure, not only
its row total. No heavyweight language/Dune/Lean build is needed for this package.

## Non-goals and prohibitions

- No P25, A48, K33, “complete previous review,” host-evidence leaf mill, or
  enlargement of accepted PasCard S1.
- No held-test packet, no reopening CABOL R19, and no changes to existing oracles.
- No frontend implementation, language source/example migration, shared Stage 1
  semantics, FC01 compilation, or artifact/runtime qualification in this package.
- No edits to Phase 8 HTML, locked fixtures, occurrence authority/catalog, or
  historical evidence to manufacture agreement with a stricter schema.
- No inference of semantic roles from names/spellings, fabricated baseline or
  replacement evidence, omitted difficult consumers, or unapproved removals.
- No status promotion beyond the exact accepted Stage 0 contract, no push, and
  no deployment. Preserve unrelated controller dirt, including the migration
  ledger and external Cardano corpus goal/plan while this design is committed.

## Omitted candidate lower bound

The following paths were absent from the tracked ledger and contained explicit
CABOL AST/parser/checker references at the reviewed base. Full hashes and source
line evidence are in `omissions.json`. Review dependency closure; do not treat
this search result as a complete or semantically classified inventory.

- `src/backend/backend_input.ml`
- `src/backend/backend_input.mli`
- `src/backend/cps_builder.ml`
- `src/backend/diagnostic.mli`
- `src/backend/residual_line_dsl.ml`
- `src/backend/residual_sc_fragment.ml`
- `src/backend/residual_sc_fragment.mli`
- `src/backend/residual_sc_pred.ml`
- `src/blaster_model_internal.ml`
- `src/blaster_operand_internal.ml`
- `src/blaster_predicate_internal.ml`
- `src/blaster_scaffold_internal.ml`
- `src/blaster_spec_internal.ml`
- `src/blaster_theorem_internal.ml`
- `src/blaster_theorem_model_internal.ml`
- `src/blaster_validation_internal.ml`
- `src/cli_support.mli`
- `src/midnight/backend.ml`
- `src/midnight/backend.mli`
- `src/midnight/compact_gen.ml`
- `src/midnight/direct_zkir_boundary.ml`
- `src/midnight/direct_zkir_boundary.mli`
- `src/midnight/direct_zkir_comparison.mli`
- `src/midnight/direct_zkir_draft.mli`
- `src/midnight/direct_zkir_encoder_input.mli`
- `src/midnight/direct_zkir_plan.ml`
- `src/midnight/direct_zkir_plan.mli`
- `src/midnight/direct_zkir_raw_artifact.mli`
- `src/midnight/direct_zkir_raw_encoder.mli`
- `src/midnight/direct_zkir_raw_preview.mli`
- `src/midnight/direct_zkir_raw_text.mli`
- `src/midnight/direct_zkir_wire_program.mli`
- `src/midnight/field_policy.ml`
- `src/midnight/field_policy.mli`
- `src/midnight/input_adapter.ml`
- `src/midnight/input_adapter.mli`
- `src/midnight/midnight_ir.ml`
- `src/midnight/midnight_ir.mli`
- `src/midnight/replay_file.mli`
- `src/test_field_paths.ml`
- `src/uplc/source_map_v3_writer.ml`
- `src/uplc/span_final_complete.mli`
- `src/uplc/uplc_ast.ml`
- `src/uplc/uplc_ast.mli`
