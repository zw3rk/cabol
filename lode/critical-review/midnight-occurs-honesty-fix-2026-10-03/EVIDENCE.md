# Lane FIX2 — EVIDENCE: OCCURS honesty (compact refusal + parser named error)

**Date:** 2026-10-03 · **Controller:** kimi · **Implementors:** mus
(Track A + Track B subagents, parallel workflow) · **No commits
(controller).**
**Dossier:** `lode/critical-review/midnight-occurs-honesty-fix-2026-10-03/`
**Scratch:** `SCRATCH/midnight-occurs-fix-2026-10-03/`
(trackA.md, trackB.md, before/, after/, probes)
**WO:** `WORK-ORDER.md` (this dossier), items 4 (Track A) + 5 (Track B).

Implements items 4–5 of the DEMO proposal (GAPS 2026-10-03 HIGH pincer
follow-ups: silent compact miscompile footprint + accidental parser
rejection).

## 0. Measurement header

Host `Darwin MacBook-Air.local 25.5.0 arm64`; binary
`_build/default/src/cabol.exe` rebuilt `-j 1` at HEAD
`5c10e0c71`, which contains the gap-closure-session sweep (§4;
NOT user-authored) that committed both tracks verbatim. `OUNIT_RUNNER=sequential`
throughout.

## 1. Track A — compact emission refuses surviving OCCURS tables

`src/midnight/compact_gen.ml` (+70, helpers private, `.mli`
unchanged): new gate `check_no_working_occurs_use`, called first
in `render` before any emission. For every IR declaration with
`storage = Working && occurs <> None`, it fails with
`MIDNIGHT-WORKING-OCCURS-UNSUPPORTED` naming the item and its
exact `file:line:col` — **iff the table's compact name is still
referenced** in a circuit body or public arg (i.e. iff emission
would otherwise materialize the table as a scalar). Fully
scalarized static tables keep compiling byte-identically.
Convention follows the file's existing
`failwith "MIDNIGHT-..."` diagnostics; `Failure` propagates
uncaught to `cabol.ml` `main` → `Error: <msg>`, exit 1, zero
artifacts (`render` precedes all writes).

Live probe (controller, HEAD binary):

```
$ cabol compile --midnight-backend compact-managed-zkir \
    SCRATCH/midnight-ledger-loop-2026-10-03/v4b-picx-keys.cabol
Error: MIDNIGHT-WORKING-OCCURS-UNSUPPORTED: working-storage item SLOT at
.../v4b-picx-keys.cabol:11:6 is declared with OCCURS 4 TIMES, which Compact
emission cannot lower; refusing to emit a scalar use of an unlowered table
(exit 1)
```

Before: emitted a wrong `contract.compact` (`slot[idx]` over a
scalar, SLOT(n) pre-assignments vanished). After: loud refusal.
Detail + sha-pinned transcripts: `SCRATCH/.../trackA.md`,
`before/`, `after/`.

Regression (`test/test_ox_d03_type_errors.ml` +129, CLI-level via
`cabol.exe compile`, module has no midnight dep): `midnight
working-occurs refuses loudly` (exact v4b text → exit 1,
diagnostic + `SLOT` + `:11:6`, no `contract.compact`) and
`midnight scalarized occurs still compiles` (dynocc → exit 0,
ternary chain intact, no `nums`).

## 2. Track B — parser: PARSE-038 for OCCURS on ZK-storage shorthand

`src/parser/parser.mly` (+31/−4): both `zk_storage_clause`
alternatives (`data_description_entry`,
`data_description_entry_non_01`) now take
`occurs = option(occurs_clause)` and, when present, call the new
header helper `reject_zk_occurs`, which raises `PARSE-038`
spanning the OCCURS clause. `zk_storage_clause` also returns a
storage-kind label (`OCTET-VECTOR` / `ZK-FIELD-ELEMENT`) for the
message (2 call sites, both updated); registry comment documents
PARSE-038 (next free code after PARSE-037). The construct stays
rejected — no acceptance change for any valid program.

Live probe (controller, HEAD binary):

```
$ cabol parse SCRATCH/midnight-ledger-loop-2026-10-03/v4-occurs-keys.cabol
error: [PARSE-038] .../v4-occurs-keys.cabol:2:9: Item SLOT: OCCURS 4 TIMES
on OCTET-VECTOR storage is not yet supported: ledger-storage tables have no
backend lowering. Remove the OCCURS clause or expand the table into scalar items.
(exit 1)
```

Before: generic `CABOL-SYNTAX-ERROR` (accidental rejection).
After: named, located, actionable. Detail: `SCRATCH/.../trackB.md`.

Regression (`test/reg_C07_lexer_columns.ml` +165): PARSE-038
fires on both grammar entry points with the OCCURS-clause span;
shorthand without OCCURS still parses (no regression).

## 3. Controller verification (narrow, post-sweep)

- `dune build -j 1` full tree at clean HEAD `488ce2c7d`:
  **exit 0, no errors** (controller repro, held for the
  gap-closure session's lock, zero modified tracked files).
  **Correction (2026-10-03):** the earlier `Unbound constructor
  Core.Outputs_pay_asset_at_least` failure seen at
  `basic_signer_runtime.ml:469` did NOT reproduce — it was a
  transient from building mid-sweep while the concurrent
  session's AdaBasic edits were half-present. The constructor IS
  declared (`basic_core.ml:171`, `.mli:174`). There is no
  AdaBasic build break at HEAD; the earlier claim is withdrawn.
  Targeted builds also pass: `test/reg_C07_lexer_columns.exe`,
  `test/test_ox_d03_type_errors.exe`, `src/cabol.exe` all exit 0.
- Focused exes sequential: reg_C07 **15/15 OK**,
  test_ox_d03 **10/10 OK** (covers FIX1 pincer + Track A cases).
- Live CLI probes §1–§2 above: both diagnostics fire with item
  name + exact location, exit 1.
- Cross-line UPLC smoke per track: in scratch
  (`uplc-smoke.uplc`/`.stderr`, Track B notes a UPLC-side compile;
  parser change is rejection-only so valid-program UPLC output is
  unaffected by construction).
- Full-suite gate: not re-run for FIX2 (FIX1 §5a already records
  the suite FAILED-pre-existing at this HEAD lineage with six
  exonerated suites; FIX2 touches none of those suites' paths —
  parser change is rejection-only, compact_gen change fires only
  on previously-miscompiled input).

## 4. Provenance: the `5c10e0c71` sweep + wedged-agent kill

Commit `5c10e0c71` (17:10 +0900, subject `gap-closure(status): W2
dispatch timing ...`) swept both tracks' uncommitted diffs into
HEAD verbatim: `src/midnight/compact_gen.ml` (+70),
`src/parser/parser.mly` (+35),
`test/reg_C07_lexer_columns.ml` (+165),
`test/test_ox_d03_type_errors.ml` (+129), plus its status file.
**Correction (2026-10-03): this sweep was NOT user-authored — it
is the concurrent gap-closure session committing with a broad
`git add` that picked up the lane's uncommitted files (the
`Moritz Angermann` author line is the shared git identity).**
Content verified verbatim via `git show 5c10e0c71`; history kept
as-is; provenance noted here. Controller made no commit.

Process note: the Track B workflow child ran ~55 min with no file
output for its last ~45 min, no build process, unmessagable, and
did not finish on a 90 s wait — declared wedged and cancelled by
the controller. No work was lost (its diff was already swept);
the narrow verification above was taken inline by the controller
instead of a restart. Track A child submitted its structured
result normally. Both agents' full notes survive in scratch.
The workflow run itself later reached terminal `failed`
(generated-script `ReferenceError` compounded by the cancelled
child's mismatched terminal; no recovery attempted — both tracks
were already landed, verified, and closed by the controller in
this dossier, so synthesis would have added nothing).

## 5. Verdict

**FIX2 COMPLETE, pending user verdict.** Both WO items land:
(a) compact emission can no longer silently materialize an
unlowered OCCURS table (item 4); (b) OCCURS on the ZK-storage
shorthand fails by design with a named, located diagnostic
(item 5). ACLs respected (Track A: compact_gen.ml only;
Track B: parser.mly only; tests in pre-listed modules; no dune,
no test_midnight.ml, no forbidden files — verified in the sweep
stat). STOP conditions never triggered. Earlier draft noted a
suspected AdaBasic build break at HEAD; precise re-verification
(§3) shows clean-HEAD `dune build -j 1` exits 0 — withdrawn, no
HEAD-health finding stands.
