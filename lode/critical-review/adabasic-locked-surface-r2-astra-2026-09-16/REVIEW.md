# AdaBasic locked-surface revision — independent R2 review

**REJECT — one P2 authority-consistency finding.** The revised AdaBasic block
and its checked meaning are sound within this design-only scope. Two live
passages in the same authority still require the retired `DATUM` declaration.
Correct those passages before accepting the revision as the single replacement
target. No frontend implementation or runtime qualification is accepted here.

Reviewed candidate: `98c0b90a7a5b3d92afd7e624508ea7ce4f84c969`, on
`integration/four-language-completion-20260908`, against its parent. Review date:
2026-09-16. This review changes only this report.

## Finding and exact corrections

**P2 — the authority still mandates the superseded datum declaration.**

- `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html:445–449`
  calls AdaBasic `DATUM ... REQUIRED` a **locked boundary form** and says to
  implement the listed forms. This is live normative prose, not a historical
  census quotation. It conflicts with the revised FC01 block, LD-A3, and the
  active goal. Replace the AdaBasic item with
  `SPENDING CONTEXT` plus general typed `DIM ... AS ... = ...` initialization.
- The same file at `697–698` lists current AdaBasic constructs as
  `CONTEXT, DATUM, REQUIRE` and omits `DIM`. Replace `DATUM` with `DIM` in that
  inventory. `Datum` remains the target-declared member used in `Ctx.Datum`;
  it must not remain a second declaration form.

These omissions can give a language worker conflicting implementation
requirements or preserve an unwanted compatibility surface. The focused gates
pass because the stale prose is outside the extracted locked block and LD-A3
acceptance rule. Gate success does not resolve this conflict.

After correcting the authority, regenerate the locked-fixture manifest and
Phase 8 action ledger through their owning generators. Refresh the authority
hash shown in the analysis HTML footer. The AdaBasic fixture bytes should stay
unchanged. Rerun the two focused Make gates and obtain focused re-review. No
migration-ledger edit or compatibility route is needed.

## Language-design assessment

The exact fixture keeps a BASIC-shaped sequence: an ordinary named
`VALIDATOR`, an explicit purpose-constrained context declaration, typed local
initialization with `DIM ... AS ... = ...`, apostrophe comments, typed `IN` and
comparison expressions, `REQUIRE`, `ACCEPT`, and `END` terminators. It introduces
no Pascal assignment or block syntax, COBOL comments or data descriptions,
Prolog clauses, or q application syntax. `USES` resolves one module per line.

Purpose comes from `SPENDING CONTEXT`; the validator name does not select an
ABI or purpose. The context binder receives its type from the declared target.
The datum is explicitly read through a declared context member and initialized
as a typed local. Neither `Ctx`, `ClaimDatum`, `Claim`, nor the FC01 statement
text supplies hidden semantics. The authority requires renamed-binder tests
and compositional declaration/expression checking. These are design obligations,
not runtime results from this review.

The declaration table and LD-A3 define the failure boundaries clearly:

| Case | Required result |
|---|---|
| Non-Spending ScriptInfo | Reject at `SPENDING CONTEXT`, before datum initialization or policy execution. |
| `Nothing` | Reject at the typed `DIM` initialization; no default or uninitialized local reaches policy. |
| Malformed datum | Reject at that initialization using the resolved exported type. |
| Unresolved or ambiguous datum type | Located checking error; LD-A3 associates it with the `DIM` statement. |
| Consistently renamed validator, context, and datum binders | Preserve meaning; source declarations and resolved members supply roles. |
| Wrong initializer/member/membership types | Located checking errors; the implementation gate explicitly requires these cases. |

Complete signer-list validation and checked finite `ValidityStart` semantics
remain intact. This commit adds no parser, checker, lowering, or compatibility
route. General initialization rules and runtime failure evidence remain future
implementation work under the active migration goal.

## Cross-file and byte evidence

- The HTML FC01 block, generated `.abas` fixture, analysis HTML locked code
  block, and independently written expected byte string agree exactly.
  The fixture is **363 bytes, 15 lines**, with four-space body indentation,
  LF line separators, no tabs or CR bytes, and no terminal newline.
  SHA-256: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
- The authority hash is
  `e3a14f1b8c59e906d09ef6eee9e97249f55381e850fc3291cc69ecdf2fd6f88a`.
  The fixture manifest and action ledger bind this exact hash. LD-A3 carries the revised
  declarations and failure rules; its implementation evidence remains empty.
- All five highlighted locked blocks in `FIVE-LANGUAGE-ANALYSIS-2026-09-16.html`
  decode to their exact fixture bytes. The four other language fixtures are
  byte-identical to the candidate's parent.
- The active `.goal` explicitly supersedes the former purpose-first validator
  and special datum declaration. It preserves the prohibition on identifier
  magic and compatibility branches.
- The AdaBasic R6 census work order, stored at
  `lode/critical-review/adabasic-stage0-census-r6-design-astra-2026-09-15/REVIEW.md`,
  correctly separates the historical pin from the current replacement target.
  The pinned former fixture at
  `e6827f7ef3aca40b685f08f7de10c36af280540e` is 362 bytes, SHA-256
  `4cdc8fc3746a514de3bd4d84b428a7fd63bd7a0cb138356bed9abbc137805ec8`.
  Its bytes equal the candidate parent's fixture. The work order preserves
  them as census evidence and explicitly forbids manufacturing replacement
  evidence or adding a compatibility path.
- The changed schema-marker test uses `VALIDATOR Claim` and
  `SPENDING CONTEXT Ctx`. Its assertion still requires an open embedded-source
  inventory. The analysis distinguishes current product examples and abandoned
  historical sketches from the revised locked block. The two authority
  passages identified above are the remaining live spelling contradictions
  found in the requested review scope.

## Verification and preservation

Commands and outcomes:

- `make test-locked-fc01-sources` — PASS; 3 unit tests and exact generated-source
  drift check.
- `make test-phase8-action-ledger` — PASS; 4 unit tests and 21-row authority
  comparison.
- `python3 -m unittest -q scripts.test.family.test_locked_surface_migration_ledger.LockedSurfaceMigrationLedgerTest.test_owned_host_with_source_markers_requires_inventory`
  — PASS; 1 test.
- `git diff --check 98c0b90a7^ 98c0b90a7` — PASS.
- Read-only Python byte/hash checks — PASS for the independent exact AdaBasic
  string, all five decoded analysis blocks, manifest lengths/hashes, authority
  hashes, unchanged sibling fixtures, and historical source-pin identity.

No compiler build, full schema gate, or runtime test was run: this was a bounded
design/evidence review, and the requested focused gates are sufficient for the
changes under review. Runtime qualification belongs to the implementation lane.

The pre-existing modified
`lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
was not edited or staged. Its SHA-256 before and after review was
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push was made.
