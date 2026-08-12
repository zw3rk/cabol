# WORK ORDER — M-V5A additive generic schema and digest core

Date: 2026-08-12
Controller BASE: `ccf4127c292a797a3e79907c672d5b040ac0b4c9`
Worktree: `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812`
Branch: `audit/sample-parity-mv5a-20260812`
Budget: at most one implementation dispatch for this order; manager may issue
one materially changed repair order only after a diagnosed failure.

## Mission and boundary

Implement only the additive M-V5A generic schema/digest core. Use TDD. This
stage has no subprocess runner, receipt parser, supervisor, filesystem
qualification, synthetic 16/16 execution, default-manifest migration, report
regeneration, or public-cell promotion. It makes no live/process claim.

The accepted product remains schema v2, 0 `example`, 16 `test-only`, 0 absent,
and completeness RED. Preserve the current default manifest, checker, wrapper,
generated report, and their accepted tests byte-for-byte. Do not copy or repair
rejected M-V3/M-V4 candidate code. Read those dossiers only as failure evidence.

## Exact ACL

You may create or edit only:

- `scripts/test/family/sample_parity_schema.py` (new)
- `test/family/test_sample_parity_schema.py` (new)

No other tracked or untracked path may change. In particular, do not edit:

- `test/family/language_sample_parity.json`
- `scripts/test/family/check_language_sample_parity.py`
- `scripts/test/family/test_language_sample_parity.sh`
- `lode/language-family/SAMPLE-CONTRACT-PARITY.md`
- `Makefile`
- any FE, example, Blaster, goal, status, or dossier path.

## Read and verify before editing

Read the repository instructions, active M-V5 goal, complete parity work
orders, current v2 checker/manifest/report, and every M-V3/M-V4 dossier file.
Inspect the real parser entry points in the four `*_main.ml` files. Confirm:

- PasCard currently has `compile`, `check`, and `version`; no `evidence`.
- AdaBasic currently has `program compile`, `check`, and `version`; no
  `native evidence`.
- CardaLog currently has native `compile/check/eval/cost/...` with
  `--native bounded-auth`; no `evidence`.
- Karda currently has `compile`, `eval`, `cost`, and `version`; no native
  `evidence` contract is frozen in the reviewed remaining-work document.

Treat a future route from a reviewed work order as `planned`, never
`executable`. Do not invent a Karda evidence route or a uniform
`--compact --map --runtime-binding` interface. Do not use a token whitelist.

## Required public API

The new module must expose at least:

```python
validate_manifest_v3_generic(manifest, root) -> validated_plan
assert_current_repository_boundary(validated_plan, 0, 16, 0) -> None
```

Generic validation must not contain repository phase/count policy. It must
accept structurally valid plans with any count from 0 through 16 examples.
Only the separate boundary assertion checks exact counts. There is no fixture
flag, private bypass, environment authority, filename inference, or hidden
mode.

Use small immutable/frozen validated value types where practical. Fail closed
with one specific validation error type and precise paths/messages. Reject
booleans where an integer is required. Reject duplicate IDs and unknown keys.
Do not accept arbitrary JSON values where a typed value is required.

## Exact-key tagged facts

Implement exact-key tagged unions for:

- file input: exact relative path, byte length, lowercase SHA-256;
- arguments input: exact ordered argument list;
- Unit input: exact ordered public CLI token list;
- cost: either `measured` with strictly typed nonnegative CPU/memory and bound
  provenance, or `Uncosted` with a nonempty reason;
- each Flat fact (`raw`, `validated`, `double_cbor`): either `observed` with
  exact file/sidecar identity and provenance, or `Unavailable` with a nonempty
  reason.

Reject extra/missing keys, unknown tags, empty required values, absolute or
escaping paths, malformed digests, and non-canonical integer shapes. Unit has
no opposite-binding trial. Complete Unit identity includes group identity and
source identity, so the same `--input-unit` token is valid in two distinct
source groups.

## Checker-owned route profiles

Profiles are module-owned constants/value objects, not manifest-supplied argv.
Each profile has an exact ID, status (`executable` or `planned`), language,
version, executable prefix, ordered literal/placeholder tokens, placeholder
cardinality/positions, and natural output/sidecar policy. Validation resolves a
profile ID and does exact structural matching; it never accepts arbitrary
route tokens.

Freeze only routes proved by current parser source or exact reviewed work
orders. The reviewed future native routes may be represented as `planned`:

- AdaBasic: `program compile SOURCE -o ARTIFACT --source-map`; future
  `native evidence SOURCE --artifact ARTIFACT --map ARTIFACT.map --input-unit`.
- PasCard: `compile SOURCE --source-map -o ARTIFACT`; future
  `evidence SOURCE --artifact ARTIFACT --map ARTIFACT.map --input-unit`.
- CardaLog: `compile SOURCE --native bounded-auth -o ARTIFACT --source-map`;
  future `evidence SOURCE --native bounded-auth --artifact ARTIFACT --map
  ARTIFACT.map --tx-signer ARGUMENT`.

Existing parser-backed profiles may be `executable`. A profile containing a
future `evidence` selector must be `planned`. Planned profiles may validate a
future plan but must expose `executable=False` (or equivalent) so later normal
audit cannot execute them. Add an API/assertion that rejects planned profiles
for execution. Do not claim this stage executes any profile. Because the exact
Karda native evidence argv is not frozen, do not invent it; absence must fail
closed until a reviewed later work order adds it.

Tests must reject extra literals, wrong token order, executable/language/
subcommand drift, placeholder duplication/omission, hidden outcome flags, and
the old invented uniform interface. Tests must accept the three exact reviewed
planned shapes above and prove they remain non-executable.

## Authority graph and canonical digests

Use one documented canonical encoding and SHA-256 helper. Hashes are lookup
facts only; exact normalized structures remain authoritative. Include IDs in
their own authorities.

Group authority/digest must bind, at minimum:

- group ID;
- exact ordered/full source membership and every source file fact;
- compile profile ID and version/status;
- exact natural output roles and file facts/policies, including map policy;
- fingerprint policy/fact;
- cost and all three Flat policies/facts;
- serial and parallel determinism requirements.

Vector authority/digest must bind, at minimum:

- vector ID;
- group ID and full group digest;
- typed input;
- runtime profile ID/version/status;
- exact expected exit, typed outcome/classification, diagnostic policy;
- exact cost fact/policy.

Executed trial identity is separate and additionally binds trial ID plus the
actual substituted input. For file/arguments opposite trials, preserve the
original vector authority/digest and alter only the executed input. Unit
opposite trials must be rejected. Require complete group/vector reference-set
equality: no unreferenced group or vector, no internal ID/key mismatch, no
cross-sample/group lending, and all declared sources must belong to that
sample's source set.

FC equality must compare the exact file fact for every `(cell, vector-id)`
across all four languages and every sample, not only the first sample. Native
inputs may differ. A second-sample mutation must be detected.

## TDD and individually executable tests

Write red tests first, then implementation. The test file must support an
individual case selector, for example:

```text
python3 test/family/test_sample_parity_schema.py --case CASE_ID
python3 test/family/test_sample_parity_schema.py --list-cases
python3 test/family/test_sample_parity_schema.py
```

Each case must assert its intended positive result or exact rejection class
and diagnostic fragment. One generic exception cannot credit multiple laws.
At minimum include individual positives and negatives for:

1. generic 0-example and nonzero-example plans, plus separate 0/16/0 boundary;
2. generic count not hard-coded, wrong boundary rejected separately;
3. all tagged variants, unknown/extra/missing keys, bool-as-int;
4. same Unit token in distinct source groups accepted;
5. Unit opposite rejected; file and arguments opposite bind only executed input;
6. exact current/planned route shapes, planned execution rejection, invented
   uniform/wrong-order/extra/hidden route rejection;
7. every group/vector/trial digest component mutation changes its digest;
8. internal ID mismatch, unreferenced group/vector, source-set mismatch;
9. measured/Uncosted and observed/Unavailable typing/provenance;
10. FC equality across four languages, all cells/vectors, and second samples;
11. duplicate IDs and duplicate logical `(language, cell)` identities;
12. input manifest immutability (validation does not mutate caller data).

Build fixtures as ordinary data passed to the public generic API. No private
validator route, subprocess, fake CLI, PATH change, global mutable cache,
receipt fabrication, or process-control label is allowed in this stage.

## Required verification before commit

Run with hard timeouts and report exact exits:

```text
timeout 1200 python3 test/family/test_sample_parity_schema.py
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
timeout 1200 python3 scripts/test/family/check_language_sample_parity.py --completeness
python3 -m py_compile scripts/test/family/sample_parity_schema.py test/family/test_sample_parity_schema.py
git diff --check
```

The direct completeness command must exit 1 with exactly 16 RED cells. Also:

- prove the four accepted v2/default paths are byte-identical to BASE;
- strict duplicate-key parse the default JSON;
- scan for fixture/bypass/private mode, subprocess/process claims, fake tools,
  PATH mutation, global caches, attribution trailers, and out-of-ACL changes;
- run every structural negative individually, not only via the aggregate.

Commit only after all gates pass. Use one focused commit with no attribution
trailer. Do not push. If any required law cannot be implemented within this
ACL, stop and report the exact frontier; do not expand the ACL or weaken it.

## Final response

Report commit, changed paths, test commands/caps/exits, number/list of
individual cases, byte-identity proof for accepted v2 paths, current 0/16 RED
boundary, route-profile inventory/status, first residual frontier, clean
worktree status, and no-push confirmation.
