verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

## Findings

1. **P2 — Interrupted sleeps discard the retry delay.**
   `src/common/secure_os_stubs.c:140-144` calls
   `(void)nanosleep(&pause, NULL)` and examines neither its return value nor
   `errno`. An `EINTR` therefore consumes an observation round without
   completing the 1 ms spacing. Repeated signals can exhaust the 100 rounds
   while the child is still in the exit-visibility window this change is
   intended to tolerate. This fails the requested handling of `EINTR` on
   `nanosleep`. POSIX explicitly permits an interrupted sleep to return early
   and makes the remainder available through the second argument:
   [nanosleep specification](https://pubs.opengroup.org/onlinepubs/9799919799/functions/nanosleep.html).

   An OS-only probe on this Darwin host made the same 99 native 1 ms sleep
   calls with no remainder handling: without signals they took 0.146264 s;
   with a 0.2 ms interval timer, all 99 returned `EINTR` and took 0.019871 s.
   This demonstrates the sleep behavior, not execution of the production
   helper under signals. The production defect follows directly from the
   unchecked call. The existing stage suite never intercepts or interrupts
   `nanosleep`.

2. **P2 — The retry admits permanent errors whenever either query says ESRCH.**
   At `src/common/secure_os_stubs.c:125-145`, `gone` is an OR and there is no
   separate check for a definitive error from the other query or from
   `waitid`. For example, `getsid = -1/EPERM`, `getpgid = -1/ESRCH`, and
   `waitid = 0/si_pid=0` consume all 100 attempts rather than failing fast.
   With the query errors reversed, the function eventually returns ESRCH
   instead of the definitive EPERM. Similarly, a permanent `waitid` failure
   such as ECHILD is retried 100 times and its error is masked by the final
   query-based return at lines 147-151. These examples are source-level
   control-flow deductions, not additional executed stage scenarios.

   Scenario 7 tests only EPERM paired with a successful group query, so it
   misses the mixed-error path. Scenario 5 now explicitly requires 100
   failed `waitid` calls for an EINTR result; it establishes bounded rejection
   but does not establish fail-fast behavior for permanent wait errors.
   These paths still reject absent a valid proof; I found no acceptance of
   a possibly live child in the parent's session.

3. **P2 — The DEBT closure overstates the implementation's timing and error policy.**
   `lode/DEBT.md:1118-1124` says the rounds are spaced 1 ms apart,
   definitive answers fail fast, and about 100 ms is the worst case.
   Findings 1 and 2 contradict the first two claims. The current code bounds
   the observation count at 100 and requests at most 99 sleeps of 1 ms;
   scheduling can make elapsed time longer. POSIX permits that scheduling
   delay, and the uninterrupted native probe above exceeded 100 ms.
   Describe the requested sleep budget separately from elapsed wall time.
   The logged suite counts and repeated-run results are supported, as
   detailed below.

### Exact change list

- Handle `nanosleep` results explicitly. Complete the remaining delay after
  EINTR within a monotonic deadline/bounded interruption policy, and handle
  other sleep errors explicitly. Keep the maximum of 100 observation
  rounds; do not replace this with an unbounded EINTR loop. Add a
  deterministic stage regression for interrupted sleep and its bound.
- Reject non-ESRCH session/group errors immediately even when the other
  query reports ESRCH. Reject permanent `waitid` errors immediately and
  return the relevant error while retaining the observation fields. Define
  any `waitid` EINTR retry explicitly and keep it bounded. Add regressions
  for both mixed EPERM/ESRCH query orders and a permanent wait error,
  checking attempt counts, diagnostics, and exactly one kill/reap on
  failure. Preserve both existing acceptance proofs and the late-exit case.
- Update the DEBT closure and adjacent timing comment to match the fixed
  error/interruption policy and distinguish the finite attempt/requested
  sleep budget from a hard wall-clock guarantee. Retain the verified
  historical test results with their existing provenance.

## What I checked

- **Scope and identity:** independent round 1 review of implementer muse's
  exact `git diff 0d6920e24..HEAD`, on `family/spawn-race` at
  `c45c48c3602612ed35accc7354a166ec2f62c3b9`. Base:
  `0d6920e24555eba2c64b4303bc143a6717148d90`. The two reviewed commits are
  `f6595d78efde253abff08dffac1897159efe0e08` and
  `c45c48c3602612ed35accc7354a166ec2f62c3b9` (seven changed files).
  Read the supplied work order, implementer report, applicable agent
  instructions, C guidelines, surrounding spawn/cleanup/FFI code, and all
  changed tests. No build, dune, lake, commit, or product-source edit.
- **Security property:** confirmation is reached only after successful spawn
  attribute setup and `posix_spawn` with `POSIX_SPAWN_SETSID`. The only two
  success returns require either `getsid(pid) == pid` and
  `getpgid(pid) == pid`, or successful
  `waitid(P_PID, pid, ..., WEXITED | WNOHANG | WNOWAIT)` with
  `si_pid == pid`. An empty wait observation is never a proof. There is no
  reap during confirmation: an unreaped child retains its identity, so PID
  reuse cannot substitute another process while that condition holds.
  WNOWAIT preserves the exit status for the caller's later reap. The
  failure path still kills that PID and retries its `waitpid` cleanup on
  EINTR, unchanged by the diff. These conclusions assume the stated owned,
  unreaped child; concurrent external reaping is not newly guaranteed by
  this patch. Reference semantics:
  [POSIX spawn attributes](https://pubs.opengroup.org/onlinepubs/9799919799/functions/posix_spawn.html),
  [status consumption and WNOWAIT](https://pubs.opengroup.org/onlinepubs/9799919799/functions/V2_chap02.html#tag_16_12).
- **C and diagnostics:** the retry counter is finite and cannot overflow;
  all new stack objects have fixed size; `siginfo_t` is zeroed before
  inspection. Query/wait errno is cleared and saved around each call, so
  a sleep's errno does not contaminate the next observation. The complete
  existing diagnostic fields remain, with `attempts` added. The fixed
  384-byte buffer uses `snprintf` and accepts its result only when
  nonnegative and strictly smaller than the buffer. Format specifiers
  match the casts/types. I found no introduced VLA, unsafe string copy,
  buffer overflow, or undefined behavior. The test stanzas retain
  `-std=c11 -Werror=vla -pedantic -Wall -Wextra`. Supplied build logs contain
  no warnings, but contain no compiler invocations either; I did not
  independently reproduce warning-clean compilation under the no-build
  instruction.
- **Existing executable provenance:** production C and both test C/ML
  sources byte-match their `_build/default` copies. Recorded source and
  executable SHA-256 values in `runs.json`. This is a check of the available
  artifacts, not a fresh rebuild.
- **Independent executable runs:** ran
  `timeout 190 python3 <probes>/run_tests.py`. It sequentially invokes the
  existing absolute paths
  `_build/default/test/secure_spawn/test_spawn_stages.exe` and
  `_build/default/test/secure_spawn/test_spawn_immediate.exe`, each with
  `-runner sequential -no-cache-filename -output-file <probes>/<suite>-ounit.log`
  and a 90 s subprocess timeout. Both exited 0: stages **9/9**, 0.45 s;
  immediate **2/2**, 3.69 s (OUnit reported times). The stage suite covers
  ESRCH/empty wait followed by exit on observation 4, exhaustion at 100,
  wrong session, standalone non-ESRCH query error, live private session,
  initial spawn failure, interrupted wait, and partial query transition.
  Its failure cases check owned-child kill/reap counts and stage diagnostics.
- **Authentic immediate exits and later reaping:**
  `spawn_immediate_stubs.c` includes the production C source without OS
  interception. Its passing executable confirms 2,000 real immediate-exit
  spawns; each exact PID is reaped with exit status 0. The final PID absence
  check also passes. The live-session case checks both IDs against the PID,
  then kills and reaps the child. The passing real test establishes this
  route; it does not count how many spawns used the exit-proof fallback.
  The deterministic stage covers that fallback without reaping.
- **Additional native probe:** ran
  `timeout 10 python3 <probes>/native_delay.py`; exit 0. It uses ctypes to
  call the host's `nanosleep`, with a timer confined to its own process.
  Results are in `native-delay.json`, with the limits noted in finding 1.
- **Implementer evidence inspected, not rerun:** checked `report.md`,
  `load-matrix.sh`, `load-summary.log`, `load-matrix-driver.log`,
  `run-stages.log`, `run-immediate.log`, both build logs, and all 15
  `load-r{1..5}-{d2,d3,opt}.log` files in the supplied implementer directory.
  Every repeated log reports OK with the stated 50/27/8 tests. All five
  summary records report zero exit codes for all three suites. The script
  launches three suites concurrently, satisfying the at-least-two load
  condition. Saved the log cross-check in `implementer-logs.json`.
  `git diff --check 0d6920e24..HEAD` also passed.

`<probes>` is
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/spawn-race-probes/`.
All review-run outputs are confined there. The only worktree addition is
this requested dossier.
