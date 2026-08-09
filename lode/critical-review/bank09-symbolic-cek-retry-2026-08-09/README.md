# Bank-09 Wave-10R wrapper qualification — deferred at R0

**Date:** 2026-08-09

**Classification:** **DEFERRED**

**Controller branch:** `audit/2026-06-17-findings`

**Goal base:** `838974b975199b8422d25cec9b0e07e4add336b4`

Wave-10R stopped at its first fail-fast gate. The proposed replacement
descendant RSS/timeout wrapper passes its advertised nominal suite, including
cleanup after an observed `setsid` escape, but it is not fail-closed before the
first successful process-table observation. R0 is **FAIL**; no implementation
was accepted, R1 was not created, and bank-09 H1 was not attempted.

## Decisive negative

The manager injected a deterministic process-table failure after `Popen` and
after an independently instrumented fixture had created:

- root PID `21914`;
- escaped `setsid` child PID `21915`; and
- escaped grandchild PID `21916`.

The failure occurred before the wrapper's first successful process snapshot.
The wrapper returned status `126` / `wrapper_supervision_failure`, but its
evidence contained:

```text
root_identity: ""
cleanup_actions: ["root_reap_pending"]
survivors: []
```

Independent identity checks found all three exact processes still alive after
the wrapper returned. The manager then killed only those three probe identities
and verified that none remained. The fatal receipt, fixture events, and
pre-launch ledger are preserved under `evidence/fatal-preobserve/`.

This is a containment failure, not merely incomplete reporting. A wrapper that
cannot establish cleanup may not be used to substantiate later 1 GiB/2 GiB
resource claims.

## Why the nominal suite was insufficient

The candidate's normal tests did exercise real process-group escape after the
tree had already been observed:

- two `setsid` timeout trees returned `124`, classified both escapees, and
  reported no survivors;
- two injected failures after observation returned `126` and reported no
  survivors;
- success, command failure, RSS breach, malformed executable, ledger refusal,
  PID-reuse, and PGID controls passed;
- the manager's full nominal suite exited 0 in approximately 8.7 seconds;
- the fresh Sol-xhigh reviewer reran it with exit 0 in 9.334 seconds.

Those positives do not cover failure between launch and the first successful
observation. The new negative therefore correctly overrides Luna's nominal
qualification.

## Independent review findings

Fresh Sol-xhigh review returned **FAIL** and confirmed four trust defects:

1. The root begins with an empty identity sentinel. If the first process-table
   read fails, cleanup has no verified identity and signals nothing. The empty
   sentinel can also adopt a PID-reused replacement.
2. Cleanup does not rediscover and identity-register descendants or private
   group members created between the last monitoring observation and cleanup.
3. A final liveness/process-table exception is recorded but need not convert a
   nominal outcome into supervision failure. Unknown liveness can therefore be
   represented like an empty survivor set.
4. After cleanup/reaping, the available child return status is not copied into
   `raw_child_status`.

## Luna lane disposition

The primary Copilot Luna adapter ran from `09:21:17` to `09:21:29 +0700` and
exited 1 because its monthly quota was exhausted. The authorized Codex Luna
fallback used the same `gpt-5.6-luna`, implementation mode, and high effort;
it ran from `09:21:54` to `09:43:03 +0700` and exited 0.

Luna left exactly three untracked candidate files in the isolated worktree:

- `scripts/fixture_descendant_tree.py`
- `scripts/run_descendant_rss_timeout.py`
- `scripts/test_run_descendant_rss_timeout.sh`

The branch and worktree remain at the goal base with no commits, no tracked
diff, and no accepted files. The candidate source is preserved under
`evidence/failed-source/` for diagnosis only and must not be integrated.

No Lean, Lake, preparation, proof, or generated-code command ran in R0. The
heavyweight ledger therefore never started.

## Minimum next correction

A future R0 retry must begin with this exact pre-first-observation negative and
must not touch R1 until all of the following are proved:

1. Capture and validate the original root identity without an empty wildcard;
   never adopt a replacement after the original root exits.
2. Rediscover and identity-register the complete descendant closure and exact
   private-group members before TERM, throughout the grace period, before KILL,
   and during final verification.
3. Treat inability to observe or verify liveness as cleanup failure—never as
   `survivors: []`.
4. Convert every post-launch observation/verification exception to status 126
   and preserve the reaped child status.
5. Independently prove the root, escaped child, and grandchild are gone in both
   pre-observation and post-observation injected-failure tests.

## Evidence integrity

`evidence/DIGESTS.txt` records the SHA-256 and byte count of every other
preserved evidence file. The fallback Luna stderr is stored as lossless gzip;
the original was
3,526,772 bytes with SHA-256
`cca1652c51f5cf1c4d212c59560ff9785635a523fe9e6f6a8c38edd15e0a511f`.
Model responses are process evidence, not formal proof evidence. The exact
post-return liveness observation and cleanup are manager-observed facts; the
fixture identity events and contradictory wrapper receipt are raw-preserved.

## Claim boundary

- R0 wrapper: `FAIL`
- R1 named-root core: `SKIPPED / not created`
- H1: `DEFERRED; not falsified`
- symbolic CEK implementation: `not-started`
- `.prop`/`.exec` bridge: `absent`
- `productClosed`: `24/24 unchanged`
- `universalLiftRebuild`: `6/7 unchanged`
- `bank09UniversalLift`: `trusted-digest-only`
- `freeLeaf`: `hard-deferred-by-proof`
- `newValidOrFalsifiedClaim`: `false`
