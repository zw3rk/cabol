# RECOVERY WORK ORDER — B-T0-R3 S1 bounded repair after rejected Luna attempt 1

**Issued:** 2026-08-10

**Status at issue:** draft pending fresh cleared-context Sol-xhigh approval.
Luna attempt 2 is forbidden until that review returns an unambiguous PASS.

**Lane:**
`/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3`

**Branch:** `blaster/bank09-prefix-trace-r3-20260810`

**Base and current HEAD:**
`75edfa6f57a205caa20293b3fea91bdfcaf7cb93`

**Worker if approved:** `gpt-5.6-luna`, mode `impl`, effort `high`, second and
final implementation attempt for this lane.

## 1. Purpose and non-negotiable history

This is a narrow recovery order for S1 only. It does not replace or amend the
historical record of attempt 1.

Attempt 1 violated the intended greenfield red-first sequence: it edited the
candidate, did not run `s1-red`, then consumed `s1-green` and `s1-repair` on
the same unchanged environment failure. Both commands exited 127 because the
dispatch environment did not contain `lake`. The commands did not launch Lean,
but both charges remain consumed under the original failed/malformed-command
law. The breach is a permanent process deviation and must appear in every
future report. Never state or imply that the original S1 TDD gate passed.

This recovery uses the rejected attempt-1 candidate itself as a real regression
subject. A manager-owned red oracle first demonstrates the independently found
defects against the byte-frozen rejected candidate. Luna may edit only after
that red passes. Luna then gets one consolidated post-repair S1 matrix.

This recovery may at most establish `RECOVERY-S1-PASS`: the S1 structural and
consumer controls pass after a bounded repair, with the original TDD deviation
retained. It cannot establish B-T0 `PASS-DIAGNOSTIC`; cannot authorize S2, S3,
S4, or S5; cannot change a semantic counter; and cannot erase attempt 1.

## 2. Read completely before any action

Read in full:

1. `.glm-wo/bank09-t0-r3/WORK-ORDER.md`;
2. `.glm-wo/bank09-t0-r3/LUNA-ATTEMPT-1-REVIEW.md`;
3. `.glm-wo/bank09-t0-r3/luna-attempt-1-response.md`;
4. the two preserved ledger rows named below;
5. `.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py`;
6. `.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py`;
7. `.glm-wo/bank09-t0-r3/RECOVERY-EVIDENCE-MANIFEST.json`;
8. all nine ACL files in their current rejected state; and
9. every preserved Sol response, including the first recovery `REVISE` and
   the later review approving this exact revision.

The original work order remains authoritative except where this document
explicitly narrows S1 recovery. It is never broadened.

## 3. Immutable evidence and rejected-candidate binding

Do not edit, replace, chmod, rename, truncate, or delete any file below:

- `.blaster-lake-cache/bank09-t0-r3-runtime/ledger/s1-green.json`
  - SHA-256:
    `797e88b4fdfd8c55a6a052023d4e57885bcf160840a8ede7d31307d29d33cd4c`
  - charge 1, exit 127;
- `.blaster-lake-cache/bank09-t0-r3-runtime/ledger/s1-repair.json`
  - SHA-256:
    `c5388422d66ac16e8d5fcffe05cd2add97c18a80eefef08b51387fbfac78a04d`
  - charge 1, exit 127;
- `.glm-wo/bank09-t0-r3/luna-attempt-1/` and its raw prompt, metadata, and
  stderr;
- `.glm-wo/bank09-t0-r3/luna-attempt-1-response.md`;
- `.glm-wo/bank09-t0-r3/LUNA-ATTEMPT-1-REVIEW.md`; and
- every S0 review and acceptance file.

The manager-owned red oracle binds this exact rejected candidate:

| Path | Attempt-1 SHA-256 |
|---|---|
| `Makefile` | `974f11499bfe22f8e748e9225a5d2deababfc655a15515b817b3050d4f771a38` |
| `scripts/run_blaster_manifest.sh` | `a31b977c9cfd440bf22711fb8fff395420293e52fb0bec04b1e6015f269072ef` |
| `scripts/test_blaster_manifest_runner.sh` | `98a34773aac4c7e7029064f13e8259e1183636ffe0b71edbc32dfa91ccf91978` |
| `scripts/blaster_cek_prefix_overlay.py` | `daafda62685eb6c52ef7c465ccbf4eed0587dcce4712060db112032366fb6433` |
| `scripts/validate_blaster_cek_prefix_trace.py` | `7065e49988b4f8d614cbe9f34eb10deb936fd9b472530a914ae36cee72d91ff0` |
| `scripts/test_blaster_cek_prefix_trace.sh` | `20dc6b3bf291f8ebf85732cb70c3ab041a201245854bcc3212962ab5f4fddbf5` |
| `scripts/run_blaster_bank09_prefix_trace.sh` | `9790c07ea0e711d01e697318f697b4cf8ee52f736fd4b961574f706b1c896669` |
| `scripts/cabol_prefix_obs.lean.fragment` | `ad209c0f4fdf8e6a9278dec5b8e69ca4e62e592d646e231beb6630a75a3c6e76` |
| `scripts/cabol_prefix_selftest.lean.fragment` | `13f971567591fcbc511cfb441bdb49364f5915540f11bd53cebea5d45c1b1169` |

Any mismatch before the recovery red is a stop, not a reason to update the
oracle. No implementation edit is allowed before the red command completes
with its exact expected red result.

## 4. Exact ACL

Luna may edit only the original nine paths:

1. `Makefile`
2. `scripts/run_blaster_manifest.sh`
3. `scripts/test_blaster_manifest_runner.sh`
4. `scripts/blaster_cek_prefix_overlay.py`
5. `scripts/validate_blaster_cek_prefix_trace.py`
6. `scripts/test_blaster_cek_prefix_trace.sh`
7. `scripts/run_blaster_bank09_prefix_trace.sh`
8. `scripts/cabol_prefix_obs.lean.fragment`
9. `scripts/cabol_prefix_selftest.lean.fragment`

Everything under `.glm-wo/`, `lode/`, `.blaster-lake-cache/ledger/`, the
frozen workspace snapshot, controller worktree, dependencies, product outputs,
and all other repository paths is read-only. Runtime outputs written by the
approved runner under ignored
`.blaster-lake-cache/bank09-t0-r3-runtime/` are the sole exception. Luna must
not commit.

## 5. Manager environment preflight and dispatch environment

The manager, not Luna, must run this exact noncharged read-only preflight before
dispatch:

```bash
/etc/profiles/per-user/angerman/bin/timeout 120 /usr/bin/python3 \
  /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py
```

The manager-owned script runs the frozen bounded
`/run/current-system/sw/bin/nix develop --command ...` argv recorded in its
source. It starts from a closed environment containing only the exact PATH
below, explicitly unsets `ELAN_TOOLCHAIN`, `LEAN_SYSROOT`, `LEAN_PATH`, and
`LAKE_HOME` both outside and inside `nix develop`, changes to the frozen
workspace, and uses `command -v` plus `elan which` to bind both proxy and
selected toolchain paths. It never invokes `lean`, `lake`, generated Lean, or
preparation. Expected exit is 0 and exact stdout is
`CABOL_PREFIX_RECOVERY_PREFLIGHT_PASS`.

It exclusively creates
`.glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT-RECEIPT.json`, recording exact outer
and inner argv, closed environment, start/end UTC, stdout/stderr, exit, and
`invokedLean=false`. A pre-existing receipt, mismatch, or timeout stops
recovery before dispatch. The script is pinned at SHA-256
`a5ddf4d93593a57a9481aaefc35a867beda8c406c86b4833c5d77fdbde9b7f0c`,
refuses execution from a copied path, and verifies through `/bin/ps` that its
actual parent command is the exact frozen absolute timeout argv. The red oracle
independently validates the exact receipt key set, both parseable ordered UTC
timestamps, parent command, and every other receipt field. Do not consume a
slot to diagnose PATH again.

If and only if preflight and Sol review pass, dispatch attempt 2 with:

```text
PATH=/nix/store/csjjw37irpwbs3am2nz75kxbz3kdjd28-elan-4.1.1/bin:/etc/profiles/per-user/angerman/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/usr/bin:/bin:/usr/sbin:/sbin
HOME=/Users/angerman
USER=angerman
LOGNAME=angerman
TMPDIR=/tmp
KICKBACKS_TMUX=1
ELAN_TOOLCHAIN=<unset>
LEAN_SYSROOT=<unset>
LEAN_PATH=<unset>
LAKE_HOME=<unset>
```

Luna must verify the preflight receipt and `command -v lake` / `command -v
lean` against the frozen proxy paths without running either executable before
the recovery red. Any mismatch stops without a charge.

## 6. Frozen remaining budget and conservative elapsed accounting

There is no cap increase and no new slot.

Consumed forever:

- `s1-green`: conservatively account the full original 120,000 ms reservation;
- `s1-repair`: conservatively account the full original 120,000 ms reservation.

Although both exit-127 commands actually returned quickly, their defective
ledgers omitted elapsed measurements. Charging the full reservations avoids
inventing favorable timing data.

Only these unused original slots remain:

- `s1-red`;
- `s1-matrix`.

Each remaining command receives a 55,000 ms reservation and a 50-second inner
process cap. Thus the worst-case recovered S1 accounting is:

```text
120,000 + 120,000 + 55,000 + 55,000 = 350,000 ms <= 360,000 ms
```

The global S1--S4 accounting uses the same conservative 350,000 ms total,
within the original 1,560,000 ms cap. The 10,000 ms S1 remainder is not a new
slot and may not be used. No unchanged failure may be rerun.

Recovery attempt 2 retains the original 1,800-second outer dispatcher cap and
the original 3,600-second two-attempt total cap. The manager will preserve the
actual dispatcher timestamps. These dispatcher caps are separate from charged
command elapsed accounting.

## 7. Exact command 1 — rejected-candidate recovery red

Before any Luna edit, run exactly:

```bash
/etc/profiles/per-user/angerman/bin/timeout 55 /usr/bin/python3 /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py \
  --root /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3 \
  --ledger-root /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-runtime/ledger
```

This is the original unused `s1-red` slot, administratively charged even
though the red oracle is pure Python and invokes no Lean. This is intentionally
more conservative than hiding the red outside the ledger.

The oracle must atomically create `s1-red.json` only after verifying:

- current HEAD/branch;
- all nine attempt-1 hashes;
- both consumed ledger hashes and exits;
- the exact ledger root and exact initial JSON row set
  `{s1-green.json,s1-repair.json}`;
- absence of `s1-red.json` and `s1-matrix.json`;
- the frozen workspace is a physical non-writable directory;
- the complete snapshot identity, manifest/toolchain hashes, and the live
  PlutusCore, Blaster, and CardanoLedgerApi HEADs;
- exact staged-empty, unstaged tracked-dirty, and product-untracked ACL sets;
- every file/digest/size in the frozen manager evidence manifest;
- the exact preflight receipt contract; and
- the 240,000 ms conservative stage/global elapsed carry-forward.

The exact expected ordered diagnostics are:

```text
RECOVERY_RED_ORIGINAL_RED_FIRST_BREACH
RECOVERY_RED_INSTALLED_BODY_DIGEST_LITERAL
RECOVERY_RED_FAILURE_RECEIPT_SCHEMA
RECOVERY_RED_LEDGER_INCOMPLETE
RECOVERY_RED_SLOTS_NOT_EXECUTED
RECOVERY_RED_CONSUMED_SLOT_MAKE_TARGET
CABOL_PREFIX_RECOVERY_S1_RED_CONFIRMED
```

Expected exit is 41 and `oracleMatch=true`. Any missing, reordered, additional,
or differently classified diagnostic is a failed red and stops recovery. Exit
0 is a failed red. The oracle must record start/end UTC, monotonic elapsed,
the literal outer `/etc/profiles/per-user/angerman/bin/timeout 55
/usr/bin/python3 ...` argv separately from the
exact Python child argv, reservation, carried stage/global totals, actual exit,
expected oracle, observed oracle, and before/after totals atomically under the
shared `.recovery-s1.lock` ledger lock. It rejects any root, ledger-root, or
argument deviation. `oracleMatch` additionally requires measured elapsed no
greater than 55,000 ms. Its expected exit 41 counts as a successful red charge.

This is a behavior-connected red, not a source-string inventory. Against the
byte-frozen candidate it must:

- invoke the real `publish_success` twice with structurally different installed
  graphs and observe the same incorrect installed-body digest; both inputs must
  be complete valid mapped-success fixtures accepted by the unmodified
  `validate_success`, with exact `TypedRoot`-shaped `exprRoot`/`typeRoot`
  identities and structurally distinct node graphs;
- invoke the real `publish_failure` and observe the wrong published schema;
- execute the exact rejected harness in an isolated shadow repository, observe
  its real incomplete ledger row and advertised-command nonexecution, without
  touching the canonical lane ledger;
- invoke `make -n test-blaster-bank09-prefix-trace` through the real Makefile and
  observe selection of the consumed `s1-green` slot; and
- derive the historical red-first breach from preserved ledger timestamps.

The candidate hash gate ensures these behaviors are observed from the rejected
attempt-1 bytes. The manager red script also refuses a copied script path and
verifies through `/bin/ps` that its actual parent is the exact frozen absolute
timeout command. A repaired candidate cannot be substituted for the red.

## 8. Required repair

After—and only after—the exact red passes, repair the current candidate in
place. Preserve the architecture and all original S1 requirements. At minimum:

### 8.1 Installed-body digest binding

- Remove the hard-coded empty installed-body graph.
- Compute `installedBodyCanonicalSha256` from the exact canonicalized installed
  declaration value graph carried in the validated live payload.
- The receipt preimage must be derivable from the published artifact; the
  validator must rederive it rather than trust a supplied digest.
- A runtime-produced fixture with a different installed graph must produce a
  different installed-body digest.
- Changing only an asserted digest while holding the graph fixed must reject.
- No `reprStr`, pretty-printer text, pointer identity, or hash-only equality.

### 8.2 Failure receipt schema

- Raw failure input remains `cabol-cek-prefix-failure-v1`.
- Published failure receipt schema is exactly
  `cabol-cek-prefix-failure-receipt-v1`.
- Success artifact, success receipt, raw failure, and failure receipt schemas
  remain distinct and reject cross-use.

### 8.3 Full atomic ledger and budget enforcement

Repair `scripts/test_blaster_cek_prefix_trace.sh` so every supported slot owns
one real, exact command rather than reserving theatrically. The recovery matrix
must verify without launching S2/S3 that the runner:

- uses POSIX `flock(LOCK_EX)` on the canonical persistent
  `.blaster-lake-cache/bank09-t0-r3-runtime/ledger/.recovery-s1.lock`, exactly
  the protocol used by the manager red oracle, and same-directory temporary
  file + fsync + atomic replace + directory fsync for every ledger transition;
- records schema, slot, stage, exact top-level command, exact expanded argv,
  UTC prelaunch/start/end, monotonic elapsed ms, per-command limit, charge 1,
  launched flag, exit/status, expected and observed oracle, oracleMatch,
  stage/global totals before and after, pending reservations, workspace pin,
  runner identity, and environment phase;
- refuses an existing slot, unknown slot, changed immutable ledger, cap
  overrun, forbidden argv, workspace drift/writability, and concurrent double
  reservation before process launch;
- treats the carried `s1-green` and `s1-repair` rows as immutable full-120s
  reservations for recovery accounting;
- cannot reset, migrate, normalize, rewrite, or fill in those rows;
- launches exactly one underlying charged subprocess for a launched slot;
- never maps a reserved-only row to success; and
- implements the original S3 pair reservation logic in code, exercised only by
  bounded pure-Python temporary-ledger tests. It must not launch S3.

### 8.4 Consumed-slot-safe Make target

`make test-blaster-bank09-prefix-trace` must be a repeatable, noncharged
validation target. It must not select `s1-green`, `s1-repair`, or any charged
slot. It may run bounded shell/Python syntax, frozen evidence validation, and
already-produced artifact validation only. If the required produced inputs are
absent, fail clearly without reserving a slot.

Charged execution remains an explicit manager-only action through the runner.

### 8.5 All original S1 controls

The repair must make the original S1 matrix real and connected. It must cover:

- compiled closed and open expressions;
- nested lambdas, levels, literals, projection, and earlier-binder type refs;
- loose bvar, unknown fvar, later-binder forward ref, mvar, level mvar, local
  let, and `.mdata` exact rejection codes;
- exact-duplicate interning and same-hash/different-payload collision safety;
- alpha stability and independent-node-order stability;
- malformed, truncated, trailing, duplicate, and unknown raw field rejection;
- exclusive output collision;
- deterministic canonical bytes;
- installed-body graph/digest binding;
- distinct correct raw/published failure schemas;
- shell/Python syntax, prohibited-identity scan, ACL scan, and
  `git diff --check`.

Do not weaken any oracle because the current Lean fragment fails. Diagnose and
repair within the remaining command budget or stop.

## 9. Exact command 2 — consolidated recovery S1 matrix

After source repair and bounded noncharged shell/Python checks, run exactly
once:

```bash
CABOL_PREFIX_TEST_PHASE=recovery-matrix \
/etc/profiles/per-user/angerman/bin/timeout 55 /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/test_blaster_cek_prefix_trace.sh \
  --charged s1-matrix
```

The exact single charged subprocess launched by that command is:

```bash
/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/run_lake_timeout.sh 50 -- \
  lake env lean \
  /Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/scripts/cabol_prefix_obs.lean.fragment
```

It runs with cwd:

```text
/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3/.blaster-lake-cache/bank09-t0-r3-test-workspace-frozen
```

No second Lean, Lake, generator, preparation, `nix develop`, or product command
may be hidden inside the top-level command. The matrix's remaining checks are
pure shell/Python and execute in the same top-level process after the single
Lean exit 0.

Exact success oracle:

- underlying Lean exit 0;
- every named §8.5 control reports pass individually;
- exact terminal stdout line
  `CABOL_PREFIX_RECOVERY_S1_MATRIX_PASS`;
- top-level exit 0;
- `s1-matrix.json` reports `oracleMatch=true` and complete atomic accounting;
- carried ledgers remain byte-identical; and
- no other ledger row appears.

Any timeout, nonzero Lean exit, missing control, extra Lean/generator process,
ledger mutation, schema mismatch, digest mismatch, or cap crossing is the first
exact frontier. Do not rerun `s1-matrix`; no repair slot remains.

## 10. Explicit prohibitions and stop rules

- No S2, S3, S4, or S5 command or generated output.
- No overlay generation or generated `PreProcess.lean`.
- No bank-09 preparation, product replay, Theorems, PreparedDeep,
  PropSpecDeep, Obligations, UniversalLift, or CEK semantic claim.
- No slot reset, deletion, rename, alias, migration, or ledger rewriting.
- No cap increase and no use of the unused 10 seconds.
- No second matrix, unchanged retry, hidden subprocess, or bundled Lean calls.
- No changes outside the nine-path ACL.
- No `reprStr`, `toString`/pretty-print identity, pointer identity, hash-only
  equality, global observation state, fabricated `.done`, or log parsing.
- No sorry, admit, axiom, unsafe proof escape, native oracle, or product
  behavior change.
- No commit, push, deployment, or attribution trailer.

Stop `FAIL-IMPLEMENTATION` when a deterministic implementation/control defect
remains after the single matrix. Stop `DEFERRED-MEASUREMENT` on timeout,
environment/tool availability, cap exhaustion, or a measurement that cannot be
completed. Neither classification is falsification.

## 11. Required Luna report

Report:

- start/end HEAD, branch, and status;
- explicit acknowledgement of the original red-first breach;
- hashes of the two preserved ledgers before and after;
- exact manager red command, output, exit, elapsed, and ledger digest;
- every changed path and ACL audit;
- exact matrix top-level and underlying argv, environment, cwd, start/end,
  elapsed, exit, and full ledger digest;
- every S1 control individually;
- installed-body digest preimage and mutation result;
- failure receipt schema result;
- ledger race/cap/duplicate tests;
- lightweight commands and exits;
- first exact frontier;
- remaining dirt; and
- explicit no-S2--S5/no-commit/no-push/no-deployment confirmation.

Dispatcher exit 0 is never acceptance.

## 12. Manager acceptance and honest classification

After Luna returns, the manager independently inspects the complete response,
metadata, stderr, diff, ledgers, and all runtime outputs; reruns only bounded
noncharged checks; and obtains a fresh cleared-context Sol-xhigh complete-diff
review. The manager does not rerun the charged matrix.

Only all gates passing permits this exact statement:

> `RECOVERY-S1-PASS`: the rejected attempt-1 S1 candidate was subjected to a
> manager-frozen regression red and passed one consolidated bounded post-repair
> S1 matrix. The original greenfield red-first gate was breached and remains a
> permanent process deviation. No S2--S5 gate or B-T0 diagnostic artifact has
> passed.

This statement may support a separately authorized future S2 work order. It
does not retroactively turn original S1 into a clean TDD pass and does not
change any product or formal claim.
