# Stage 0 exit finite-red design — 2026-09-18

**Measured design only. No red test or production implementation is accepted by
this commit. The green writer ACL stays closed until an Astra-authored red commit
passes mechanical preflight and a different Astra records ACCEPT.**

Authority, in order: CURRENT STEERING in the five-language goal at
`caa84da9093edd1ffbfffd49c20704b1cf8b72c0`; `FINITE-RED-PROTOCOL-2026-09-18.md`;
`STAGE0-EXIT-DESIGN-2026-09-18.md` at
`76f34094e5504171f1f6693b7882acc7b74529ae`; then the remaining goal and Phase 8.
Current steering supersedes the protocol's older PasCard-first launch sequence:
PasCard S1 is closed; this package concerns the next real Stage 0 exit work.

Immutable measurement base: `/private/tmp/cabol-stage0-exit-caa84`, HEAD
`caa84da9093edd1ffbfffd49c20704b1cf8b72c0`. It remained clean before and after
measurement. The design worktree is separate, based on `76f34094e`.

Retained evidence root, abbreviated **E** below:
`/private/tmp/stage0-exit-finite-red-design-20260918`.
Every input, source pin, command record, stdout and stderr is retained there.
The dirty controller ledger was never a measurement input. No frontend, test,
production, ledger, fixture, occurrence-authority or corpus-goal file is changed.

## One seam and its exact boundary

**S0: physical source-consumer census plus candidate ledger → Stage 0
owner/disposition/exact-open-dependency exit verdict.** All 14 leaves exercise S0.
There is no language parser, syntax matrix, host resolver or runtime seam here.

The measurable existing public callable is
`check_locked_surface_migration_ledger.audit_document(document, repo=base)`.
The temporary adapter `E/measure_leaf.py` imports that exact committed module,
calls it once, and serializes its complete returned diagnostics as
`{"diagnostics": [...], "verdict": "accept" | "reject"}`. Exit is 0 for an empty
diagnostic list and 1 otherwise. It neither filters diagnostics nor patches any
function, constant, catalog or authority. It contains no replacement checker.

Each input is a complete, nonempty document with a separate
`stage0_exit_census` envelope. The envelope fixes the physical members and their
historical/current identities independently of the candidate `rows`; its
occurrence case retains the seven exact original host records. Existing
`audit_document` ignores this envelope. Its resulting false accepts for omitted
rows, owner deletion and identity drift are measured below, rather than hidden
behind a future command, import or option that does not exist.

The new dedicated gate must expose the same callable/return contract and read
the explicit physical census input. This makes the exact same input bytes and
assertions usable for red and green. The normal CLI must authenticate the full
frozen census below against Git/source bytes and current discovery. It must not
let a candidate ledger select a smaller fixture scope, substitute its own row
list as the expected set, or enroll an arbitrary census merely by hashing it.
The small fixture scopes are fixed test inputs, not a production scope override.

Keep the broad CLI and its current tests unchanged. Calling its existing
`--stage0-audit` option on the full repository reaches legacy authority failures
before census validation. Those failures are retained as open work; they are
not the red for these leaves. Direct use of its public callable is needed to
reach the owned-row behavior without those unrelated authority failures.

## Closed 14-leaf table

The source path in this table is the exact UTF-8 JSON input under E. Its hash
binds the whole input, including the physical census. `physical-source-pins.json`
separately binds all eight underlying real source/interface paths to the base.
No original physical source bytes are substituted or rewritten.

Every command below ran from the immutable base with
`PYTHONDONTWRITEBYTECODE=1`; exact argv arrays and the environment are also in
`commands.json`. The command exit/stdout/stderr columns are **observed base
facts**, not desired future output. Assertions are the fixed Stage 0 verdicts.
For negative controls, the paired input changes only the named dimension; no
future diagnostic text is invented as an oracle.

| ID | Polarity | Seam | Source path | Source SHA-256 | Exact command | Exit | Stdout SHA-256 | Stderr SHA-256 | Assertion | Base result |
|---|---|---|---|---|---|---:|---|---|---|---|
| L01 | + | S0 | `inputs/L01.json` | `2ac9865f724089d76575c0474292ad3835bffb2914eb2dba4a84d58a261d2b1d` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L01.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Two pinned physical consumers have owned rows. | `pass-control` |
| L02 | - | S0 | `inputs/L02.json` | `c70c16b83caddc4c2e04b5cad3a0de0d4ee34398fa9d0d57645a21f0863ad21d` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L02.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Omit the second row; retain the real anchor. | `fail-for-defect` |
| L03 | + | S0 | `inputs/L03.json` | `cdc375b064ff3521b16dc92eebf91fe4e996802d51627ffbf1898a906cfcaaca` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L03.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Retain the reviewed controller owner. | `pass-control` |
| L04 | - | S0 | `inputs/L04.json` | `54df2deb16d4dd5db70ff189a051c822d0b4bd2d31cd53f4c9ea6e204f18fefd` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L04.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Delete the row owner only. | `fail-for-defect` |
| L05 | + | S0 | `inputs/L05.json` | `c3741a43077d3e81280660d59441950995882cd118341dd7bd502f1d120f823e` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L05.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Retain supported-positive as the migration disposition. | `pass-control` |
| L06 | - | S0 | `inputs/L06.json` | `b9859fe8dcff6852ddedb39b100c06ff8740300aeeb60aadde24bd28b8bfd990` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L06.json --repo /private/tmp/cabol-stage0-exit-caa84` | 1 | `c736aa6ed5f0697c1a1f08032369f83cbaeb9bf416bfa885380bc25ffe4b5524` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Replace disposition with unreviewed only. | `pass-control` |
| L07 | + | S0 | `inputs/L07.json` | `6047ae60012d771e4187a0c70f3c17b1def9981ca709b7d1ee81ad38f511c603` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L07.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Retain the real unresolved replay-file obligation and immutable provenance. | `pass-control` |
| L08 | - | S0 | `inputs/L08.json` | `0699e99eac7ecd7f16e93937bdcea2304eea8dd54546d523602729f5faac7a9c` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L08.json --repo /private/tmp/cabol-stage0-exit-caa84` | 1 | `b706b4a03943ccd2ff32b610ebfde653a843b3c2dfeae54f0280e1ecd9f55059` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Remove row binding and provenance from that same obligation. | `pass-control` |
| L09 | + | S0 | `inputs/L09.json` | `34d4dbb8739510ebd43e66557389d63e0a4b8775ce515b5b57c28541192a9557` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L09.json --repo /private/tmp/cabol-stage0-exit-caa84` | 1 | `ea69591f936adc661e080efcf2f54b2bd4cfa6c7ed870a984f7c70963527dc78` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Enroll the real unscanned Midnight AST interface with exact unresolved impact. | `fail-for-defect` |
| L10 | - | S0 | `inputs/L10.json` | `453970efe0e4d8ceee3c2bb3953ed3df898de2890567668c793a3d263ea70dfa` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L10.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Omit only the AST interface row while its physical census entry remains. | `fail-for-defect` |
| L11 | + | S0 | `inputs/L11.json` | `c31fe14fdf047de844c72ebaa265f58d500a918f22c6e12d28668a14ecc744de` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L11.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Keep the physical source SHA-256 unchanged. | `pass-control` |
| L12 | - | S0 | `inputs/L12.json` | `f367ae91248dcefc1f13e46ef310c90d7eb6e5da7da2303182e029cb79499b26` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L12.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Replace only the source SHA-256 with 64 zeroes. | `fail-for-defect` |
| L13 | + | S0 | `inputs/L13.json` | `94f18b8aeba9b51a01d408b430d17b3efb143e03b44bdec470e26c40f484067a` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L13.json --repo /private/tmp/cabol-stage0-exit-caa84` | 1 | `fc6906f8d04e08a2f3677e579bcd3ef3f96801ef5fc9b46c62c8aa80fd707270` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=accept`; Retain the real host and all seven unchanged pinned records with an exact open reconciliation obligation. | `fail-for-defect` |
| L14 | - | S0 | `inputs/L14.json` | `75edb543e8f2eea159a1059257a4301a5f60c4dd15ab8e1a7b8ab22b954f8277` | `timeout 20 python3 /private/tmp/stage0-exit-finite-red-design-20260918/measure_leaf.py --checker /private/tmp/cabol-stage0-exit-caa84/scripts/test/family/check_locked_surface_migration_ledger.py --input /private/tmp/stage0-exit-finite-red-design-20260918/inputs/L14.json --repo /private/tmp/cabol-stage0-exit-caa84` | 0 | `e658931d8dc56be3b14f2b797fc5f4fbfd8e19f31017923c77f0fd441ee68f97` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `verdict=reject`; Omit only the physical host row; all seven pinned host obligations remain in the census. | `fail-for-defect` |

There are seven defect leaves: **L02, L04, L09, L10, L12, L13 and L14**.
The other seven are measured controls. All 14 stderr streams are empty. No leaf
timed out, failed setup/import, hit the deep CardaLog authority rejection, or
used an empty row set. No extra semantic leaves may be added during review.

The exact observed stdout bodies are in `transcripts/L01.stdout` through
`transcripts/L14.stdout`. L06 reports only
`shared:src/family_driver/driver_d3_core.ml: has no accepted disposition`.
L08 reports only `shared:src/midnight/replay_file.ml: malformed open dependency`.
L09 rejects the enrolled Midnight interface solely for six premature baseline
demands; L13 rejects the enrolled occurrence host solely for seven such demands.
Their missing-row siblings falsely accept. These are authentic semantic reds.

The complete-census pair uses `src/backend/compile.ml` and
`src/backend/residual_c01.mli`. The owner pair uses `driver_d2_core.ml`; the
disposition pair uses `driver_d3_core.ml`. The exact dependency pair preserves
the real unresolved obligation on `src/midnight/replay_file.ml`, adding an
explicit stable ID; its negative deletes only `row_id` and `evidence_source`.
The identity pair changes only `old_sha256` on
`src/uplc/span_final_complete.ml` to 64 zeroes.

L09 enrolls the actual `src/midnight/midnight_ir.mli` interface. Its declaration
at line 2375 is `val lower_program : Cabol_common.Ast.program -> t`, and the
live `src/midnight/dune` library lists the module and its common/parser/validation
dependencies. Its route, purpose, ABI, runtime and surface impact are unresolved;
the input records a specific source-bound impact obligation and no invented
baseline evidence. This explicit conservative ownership/disposition is a
migration obligation, not semantic qualification.

L13 retains `src/cardalog/bounded_auth_plan.ml` and all seven original records
whose `row_id` names that host. Its R2 dependency detail is retained verbatim
inside a source-bound open obligation. The obligation names the authority hash
and seven occurrence IDs and asks for actual span/reconciliation/baseline review.
It does not affirm that the old span geometry or semantic classifications are
correct. L14 removes only the host row. An altered-host-only negative is not
included: the current incomplete host baseline would mask its intended rejection.

The table does not assert final closure or establish the semantics of copied
historical row facts. It establishes only the owned physical census boundary.

## Frozen conservative physical closure

The concrete full manifest is `E/closure-manifest.json`, SHA-256
`4ad95f1ff51fd937d1a516b7a2b76750025c8c7c9c2c766626e71080fc5a9c23`. Its independently checked closure has
**3294 unique physical paths**, comprising the 2,282 historical
ledger paths and **1012 additional paths**. The additions are
mechanical enrollment work; the 44-file AST-reference result was only a lower bound.

This is a dependency-closed conservative physical superset, not a minimal
semantic call graph. Freeze every tracked physical file under `src/`, `test/`,
`scripts/`, `examples/`, `copybooks/`, `docs/`, `editors/`, `comparison/` and
`bench/`, plus the eleven listed root build/CLI/environment/workflow inputs,
the existing explicit `LIVE_LODE_PATHS`, and all original ledger paths. This deliberate superset retains orphan interfaces,
driver/template inputs and reference artifacts whose exact effect is unresolved.
It contains every local Dune source/module/interface under those roots, paired
interfaces, actual AST/parser/checker references, current scanner rows, all
standalone five-language sources outside documented historical fences, and all
866 occurrence-host records. External library packages remain named dependencies
of pinned Dune/Nix/opam inputs; they are not invented repository rows.

Each member records the actual current Git blob, SHA-256, byte count and immutable
reference. Added members retain source-root Git membership and exact root witness
lines, plus the support lane's Dune/module/interface/reference evidence where
available. This derives inclusion from physical repository inputs, not names as
evidence of language semantics. Every uncertain member has a row-bound open
impact question. The full `exclusions` list records each omitted tracked path and
its reason: historical/programme `lode/` material beyond pinned live ledger rows,
agent/provider process configuration, and root agent/format/ignore policies.
Migration control authorities under the lode fence remain authenticated inputs,
not a second consumer ledger. Legacy examples already present remain enrolled
with their historical dispositions; no legacy source is silently dropped.

Physical counts: `.envrc`=1, `.github`=1, `Makefile`=1, `README.md`=1, `USAGE.md`=1, `bench`=2, `cabol`=1, `cabol.opam`=1, `comparison`=144, `copybooks`=13, `docs`=36, `dune`=1, `dune-project`=1, `editors`=16, `examples`=451, `flake.lock`=1, `flake.nix`=1, `lode`=10, `scripts`=170, `src`=598, `test`=1843.

Additional path counts: `.envrc`=1, `.github`=1, `bench`=2, `cabol`=1, `cabol.opam`=1, `comparison`=144, `docs`=13, `dune`=1, `dune-project`=1, `examples`=15, `flake.lock`=1, `flake.nix`=1, `lode`=2, `scripts`=120, `src`=191, `test`=517.

The set includes 47 physical Dune files and 1083 OCaml source/interface/lexer/parser paths. Standalone language inputs: adabasic=33, cabol=526, cardalog=40, karda=24, pascard=80.


Independent verification: `E/closure-verification.json`, SHA-256
`fd066deaeb7306b834e5dd34261019f0d9db07a649e71b17651a931d473fe74d`. Retain the supporting source-derived closure
artifact and its generation/verification evidence listed in the manifest; their
exact digests are part of the retained bundle.


The manifest retains the old ledger identities and current immutable identities
as separate facts. The historical ledger's 2,282 row IDs and frozen fields must
not be rebased. The current scanner has 2,283 rows: its one additional row is
`shared:scripts/test/family/test_locked_surface_occurrence_schema.py`.
The locked AdaBasic fixture, Makefile and locked fixture manifest have changed
since the old census; preserve both their historical provenance and current pins.

The full occurrence obligation is the **866 unchanged records across 76 physical
host rows**, not only the seven-record table witness. Their pinned authority hash
is `1f4a74ca12a5c1d8a62bf087df372aa8180fbf8a5108711938c1b85c96baf796`.
Authenticate the catalog/authority bytes and retain every occurrence-to-host edge;
do not rewrite either authority or infer later assembly/product/runtime evidence.

The supporting candidate set had 3,312 paths. The exact reconciliation is
retained in `closure-manifest.json`: 20 programme/work-order/control paths remain
authenticated control/provenance inputs under the existing lode fence; the
conservative census additionally keeps the reference PDF and `lode/DEBT.md`.
`FAMILY-CONTRACT-COVERAGE.md` is included as an existing explicit live document.
Rejected historical work orders are not promoted into current corpus obligations.

Every added row is bound to its exact physical path, Git commit/blob, byte count,
SHA-256, source-derived inclusion evidence, controller owner and explicit
`supported-positive` physical migration disposition. That disposition means the
live physical consumer is retained for migration. It does not classify a
validator's purpose, ABI, parse outcome or runtime behavior. If impact is unknown,
record the exact cited dependency edge or interface use and the evidence needed
to review its migration effect. Preserve source/fixture distinctions already
recorded by the existing ledger.

The production writer must copy this frozen set mechanically into minimal ledger
extension metadata and rows. It may not rediscover a smaller set using the old
scanner, drop unresolved consumers, or invent source facts. The dedicated gate
must reject omissions, duplicate IDs/paths, invalid owner/disposition, unbound
obligations, source drift and lost occurrence-host coverage. It also compares
current physical discovery with the pinned set; a newly discovered physical
consumer must be retained and assigned before acceptance. Such a discovery is
closure repair, not permission to expand the 14-leaf semantic table.

The two authorized new gate/test paths do not exist at caa84. After creation,
enroll them using their real committed bytes and ownership before whole-package
acceptance. Likewise retain explicit current identities for authorized Makefile
or test-driver changes while preserving old historical pins. Commit source
changes before binding their Git provenance; never invent a future commit ID.

## Exact open work and the 406-dependency rule

`E/open-work.json` preserves all 3,535 direct row diagnostics and all 186 current
legacy-authority loader diagnostics on the unmodified base. The full broad
Stage 0 and final CLI transcripts are also retained. The old authority resolution
kinds are 314 program, 118 assembly, 367 external and 67 non-source. The 186
loader defects consist of a missing registry hash, 118 missing assembly-ID
resolutions and 67 rejected old non-source resolutions. They remain open.

Normalize **all 406** R2 obligations in the later green package: 171 CardaLog,
235 PasCard. This design changes none of them. For each original dependency at
index N, retain its complete old value as prior evidence and require:

- A stable ID formed from the actual row ID and original dependency index;
  exact `row_id`, responsible row `owner` and a bounded `work_package`.
- A row-specific `question` naming the pinned source/consumer, its actual
  unresolved fields and the relevant source construct/edge; include occurrence
  IDs and spans where the unresolved unit is an occurrence. A lane-wide R2 label
  or a generic unbound question is insufficient.
- A nonempty `required_evidence` description naming what the later owner must
  establish. It describes future evidence, never an unrun command's outcome.
- `evidence_source` bound to the actual row Git commit/path/blob and SHA-256;
  occurrence obligations also bind the unchanged authority hash and IDs.

Keep every `baseline_status` open. Do not fill unknown route, purpose, ABI,
grammar, extraction, runtime or impact fields from filenames, lexical markers,
test labels or source names. The same exact-open rule covers the 61 open embedded
inventories, 66 noncanonical corpus roles and 16 invalid embedded-program/review
pairs. Preserve their diagnostics until a source-backed repair or row-specific
correction obligation accounts for them. Broad final closure remains separate.

## Red author, green writer and verification ACL

The Astra red author may write only:

- New `scripts/test/family/test_locked_surface_stage0_exit.py`, copying the
  frozen 14 inputs/registry/assertions and exact input hashes from this design.
- `Makefile`, only the self-documenting `test-locked-surface-stage0-exit` target,
  its `.PHONY` entry and measured checker selection.

The red author must preserve the exact input bytes or reproduce them mechanically
from the pinned ledger/source bytes using the retained, hashed preparation code.
Verify every resulting input hash against the table before running it. The
registry is the literal L01–L14 order, never an inferred form list or generated
oracle. The input preparation and output serialization are plumbing; all verdicts
come from the selected production callable. Do not copy the temporary measurement
adapter as a stub whose artificial failure is called a red.

Proposed red-author commands, not claims that a nonexistent test already ran:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 scripts/test/family/test_locked_surface_stage0_exit.py --checker scripts/test/family/check_locked_surface_migration_ledger.py
git diff --check
```

Preflight must prove the exact two-path ACL; clean diff; 14 IDs in table order;
all source/census/physical hashes; all 14 callable invocations; serializable
expected/observed/verdict receipts; seven measured defects and seven controls;
no empty leaf set; and the bounded focused target failing for the listed defects.
No review before this preflight is green. A different Astra then reviews the
exact red commit. No green production writes before its recorded ACCEPT.

After acceptance, one isolated controller-dependency writer may write only:

- New `scripts/test/family/check_locked_surface_stage0_exit.py`: the read-only
  dedicated gate, compatible callable and full-census CLI.
- The new finite test file, only to select the new checker; its frozen inputs,
  registry and assertions remain unchanged.
- `Makefile`, only the finite target/`.PHONY`/checker selection above.
- `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`,
  only the reviewed additions, exact dependency normalization and minimal pinned
  extension metadata. Preserve old identities, evidence and open status.

The controller owns work orders, independent review, integration and status.
No other path is writable under this package. A need for another path is a stop
condition for a bounded ACL amendment. Neither the broad checker nor existing
tests may be edited. No frontend code, held tests, P25/A48/K33, authority rewriting,
fixture migration, S1/R19 reopening, Stage 1 semantics, push or deployment.

Green validation runs sequentially, with the same 14 assertions:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 make test-locked-surface-stage0-exit
PYTHONDONTWRITEBYTECODE=1 timeout 60 make test-locked-fc01-sources
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py
PYTHONDONTWRITEBYTECODE=1 timeout 60 make audit-locked-surface-migration-stage0
PYTHONDONTWRITEBYTECODE=1 timeout 60 make audit-locked-surface-migration-ledger
git diff --check
git status --short
```

The first three must pass. Keep both broad audits strict and preserve their
remaining failures as exact open work. An unchanged broad failure is not
whole-goal acceptance. No heavyweight language/Dune/Lean build is needed here.

Stop and return the design if a table hash, source pin, registry, physical closure
or authority binding differs; any leaf is masked by an unrelated failure; setup
or timeout is the only red; an input needs invented semantics; or acceptance
requires an oracle/fixture/ACL change. Review may reject a wrong/missing existing
leaf, not invent a new leaf matrix.

## Measured controls and evidence hashes

The FC01 drift target is a separate existing control, not one of the 14 leaves.
It passed: three unit tests and exact five-fixture comparison. The existing
ledger unit suite passed 61 tests. Both broad audits exited 2 authentically.
No language compilation, artifact behavior or final migration completion is
claimed by these results.

| Measured command | Exit | Stdout SHA-256 | Stderr SHA-256 |
|---|---:|---|---|
| `git status --porcelain=v1` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `timeout 60 make test-locked-fc01-sources` | 0 | `f459e53a2d6e0e6b1bd8b7c26a0655e9f6f4993983cd44e462e1ad1ae6f59fe8` | `86f472a15e6c024aeb0b2de9a7ac4daa3ec8e444a984360673fc0391c7665cc0` |
| `timeout 60 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `cb2d343f4c64995a5afddc0cc4871ed327a1b0333a6dfaa072f66fc30587d9bb` |
| `timeout 60 make audit-locked-surface-migration-stage0` | 2 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `e333cd61a8bef88d0fd821fbfe1278ed2c0e2d37874a9a8b38722f79c285aad2` |
| `timeout 60 make audit-locked-surface-migration-ledger` | 2 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `578da459ef2c7e2ef4cff5fb23b08ec2d8c09df0b7246e1c71982a46f28b3262` |
| `git diff --check` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `git status --porcelain=v1` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |

| Retained evidence under E | SHA-256 |
|---|---|
| `commands.json` | `48b6089d0cbd24b90ced5b06be87eb17dc94c14cc9131af516ff676b425b3d09` |
| `leaf-results.json` | `fcf12ddb1d6600dd164b74f95d3d8f38912056dc6ca8677c58a88c40297eeb10` |
| `registry.json` | `3363813a1ac78324f1b798bd50dd38dd8bd814717e7ac2412f6c00dd33ada6fd` |
| `measure_leaf.py` | `204dd5dd1dbeab4e086df50c6a038515ccab06f0da5fc52fdb2be67d033b7c56` |
| `prepare_inputs.py` | `b345b6554629d30406e7e309a00c81addce502e8d4725b614043152f8c68ad12` |
| `run_measurements.py` | `fe64c1b12c43282bb59cd0c99124dc3d438961eddc9115f1ed76ee59f6a4e5bd` |
| `physical-source-pins.json` | `4947164a96cf2a29fe5fc58ffdb94596e1c05de0c0cbf349122ea8b36676bd6b` |
| `source-hashes.json` | `a24db90ab7a90b08f914896853fecf3b60597cc93037eea921b31410a8ee4c27` |
| `open-work.json` | `065d0ee1c1b0dcebeeca4df1ce77dc0e18a85bb31ce92f46c8d77e56be50e1ea` |
| `closure-manifest.json` | `4ad95f1ff51fd937d1a516b7a2b76750025c8c7c9c2c766626e71080fc5a9c23` |
| `closure-verification.json` | `fd066deaeb7306b834e5dd34261019f0d9db07a649e71b17651a931d473fe74d` |
| `evidence-index.json` | `bed48a2622a4bec8a09cde4862b2f3535a8f108ac8fc40c282f0cf951bb8e378` |

`evidence-index.json` hashes every retained input, transcript, probe, source pin,
closure artifact and verification result. The commit's sole repository output is
this design. The controller preservation record separately binds the preexisting
dirty migration ledger and both Cardano corpus goal/plan files; no byte of those
files was written by this design task. Base HEAD/status evidence is retained in
`transcripts/base-head.stdout` and the before/after status streams.

Temporary verifier corrections for whole-file Dune hashes, per-edge source paths
and archived Dune copies are retained in supplementary transcripts and initial
verifier snapshots. They are analysis-plumbing failures, not semantic red leaves.
