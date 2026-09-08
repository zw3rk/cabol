# Independent Astra review of publication launcher R3

Disposition: **ACCEPT for the ordinary, bounded owned-process-group launcher scope**. Frozen R3 closes the confirmed R2 normal-leader/surviving-member cleanup gap. No remaining product defect was confirmed in this bounded review. This disposition does not qualify a compiler binary, source semantics, actual 169-invocation generation, sourcemap ownership, historical-audit acceptance, or artifact publication.

Exact reviewed source: `/private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r3/run-candidates.py`, SHA256 `554c4bb6407832616aac336b4c35c395f182ae1a76d0c94b35740256b438b146`.

Exact rejected predecessor: `/private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r2/run-candidates.py`, SHA256 `4453cca30c126873dc7c156e72e83218d010631c8de435bfb57d5e70bc12982f`. The earlier full review remains at `/private/tmp/cabol-completion-20260908/MAP-DRIVER-R2-INDEPENDENT-ASTRA-REVIEW.md`, SHA256 `b222ba6827458e4859dde22b0d2fc61a1b5e8a84470c2ecbc144b13ff6d2da71`.

The complete R2-to-R3 text delta and full resulting helper were inspected. The applicable project rules and Astra override from the R2 review remain in force. No frozen driver or author evidence was edited. All new controls and raw evidence are in the exclusive directory `/private/tmp/cabol-completion-20260908/map-driver-r3-independent-review`. Only bounded Python mocks and static reads ran. There was no build, real compiler invocation, binding, native gate, evaluator, real 169 generation, frontend edit, artifact application, push, or Blaster containment work.

## Delta and correctness assessment

Only `run_owned` changes relative to R2. After the leader's streams close, a successful group probe now enters cleanup even without timeout or interruption. TERM and KILL each have a five-second retirement/drain stage. The KILL stage waits for group retirement even if the leader and its streams have already finished. The leader's actual exit is preserved: cleanup of another member does not change exit 0 or an ordinary nonzero result into a synthetic failure code.

PermissionError is recorded as a signal/errno observation and means unresolved membership, never absence. A later ProcessLookupError can establish retirement. Persistent denial or a group that remains after both finite stages returns `cleanup_complete=false`; the caller gates then reject. The `signal_errors` observations remain in the saved raw result even when a transient probe failure later resolves. No change addresses any group other than the spawned group's identifier.

The R2 TERM/INT handling, spawn-window handling, first-signal retention, cumulative raw streams, result persistence before the tested failure gates, and signal-handler restoration remain intact. Both caller functions are AST-identical to R2. Generation still rejects ordinary nonzero, timeout, interruption, incomplete streams, or incomplete cleanup. The historical audit still preserves ordinary nonzero completion as evidence, while rejecting timeout, interruption, incomplete streams or cleanup. Source pins, map/ownership controls, semantic assertions, historical audit argv/hash, and the 169-invocation configuration are unchanged.

## Independent controls

Seven independently written controls pass. Five passed in the first attempt; two denial controls pass in a separate corrected run. A single over-specific review-test assertion from the first attempt remains preserved and explained below. The tests use actual Python leaders/members, plus explicit signal suppression or PermissionError seams for the negative controls. Members stay in the exact owned process group and close their captured streams using DEVNULL. Mock sleep lifetimes are at most 20 seconds.

Raw output deliberately includes NUL and non-UTF-8 bytes. Each control compares returned bytes against expected bytes, compares saved stdout/stderr byte-for-byte, compares the saved JSON with the returned result, checks restored TERM/INT handlers, and evaluates both exact source caller gates. The tests check that every attempted TERM/KILL addresses the recorded owned PGID.

| Independent control | Owned PGID | Leader exit | Streams complete | Cleanup complete | Helper seconds | Generation / audit gate |
| --- | --- | --- | --- | --- | --- | --- |
| alone | 42584 | 0 | true | true | 0.034954 | accept / accept |
| normal | 42600 | 0 | true | true | 0.120620 | accept / accept |
| nonzero | 42647 | 17 | true | true | 0.136452 | reject / accept |
| stubborn | 42692 | 0 | true | true | 5.133404 | accept / accept |
| suppressed | 44182 | 0 | true | false | 10.096059 | reject / reject |
| denied-running | 81963 | null (still running) | false | false | 10.404833 | reject / reject |
| denied-probe | 85127 | 0 | true | false | 10.222168 | reject / reject |

`alone` emits both streams and exits zero without a member; no TERM/KILL is sent. `normal` and `nonzero` leave a member behind and demonstrate the repaired behavior: R3 retires that member, keeps leader exit 0 or 17, and preserves the historical nonzero audit distinction. `stubborn` leaves a member that ignores TERM; R3 sends TERM then KILL, waits for retirement, and retains leader exit 0.

`suppressed` prevents the two destructive test signals from taking effect. The member remains during the ten-second cleanup budget; the saved result reports incomplete cleanup and both gates reject. `denied-running` deliberately denies signals while the leader and member are still running. After the 0.4-second execution limit and both cleanup stages, the saved result retains actual exit null, timeout true, incomplete streams, incomplete cleanup, and all observed partial output. Both gates reject. `denied-probe` denies signal 0 as well as TERM/KILL after the leader has exited. The helper retains exit 0 and complete streams, records errors for 0/TERM/KILL, and correctly reports incomplete cleanup rather than treating a denied probe as absence.

Natural transient signal-0/errno-1 observations also occurred in the independent normal, nonzero, and stubborn cases. They were saved and later resolved to absence. This confirms observed handling; it does not establish an operating-system root cause.

All owned leaders/members were absent after every control. For deliberately failed cleanup only, the reviewer first checked the exact PID, PGID, script path, and unique scratch-case path using bounded `ps` calls, then sent TERM to that verified owned group. The direct running mock was reaped. No unrelated process was signaled. Full identities, observed residues, reviewer signals, and final absence are retained in the result files.

## Retained review-test assertion failure

The first independent run passed alone, normal, nonzero, stubborn, and suppressed cases. Its denied-running case also passed the substantive checks for actual exit null, retained binary output, timeout, incomplete streams/cleanup, both caller rejections, and finite duration. It then failed an extra assertion that expected a signal-0 error between TERM and KILL.

That expectation was incorrect: the helper short-circuits its group probe while streams are incomplete and the direct child remains running. The actual attempted TERM/KILL errors were correctly retained. The source needed no change. The original script, failed result, streams, traceback and launch remain unmodified. The controller directed an accurate review-only expectation and a separate closed-stream probe-denial case. Those two cases ran in a fresh `corrected/` directory, passed, and kept all exit/stream/bound/cleanup/gate assertions. This was a test-harness correction, not acceptance of a broken program.

## Inherited controls and static verification

The five existing helper/caller mock scripts were copied byte-for-byte into the review scratch and inspected. Their ten helper cases and six caller cases then passed again against frozen R3. These are independent reruns of the supplied controls, not independent test designs. They cover normal zero/nonzero, timeout, parent TERM/INT, stubborn timeout, repeated parent signals, both Popen boundaries, terminal ProcessLookupError, and the ordinary-nonzero versus interrupted-zero caller distinction. The caller tests execute AST-extracted source recording/gate blocks around actual Python children; they do not execute full generation/verification. The terminal-race case deliberately injects ProcessLookupError after a real owned KILL.

The author seven group controls and their raw results were also inspected. Together with the reviewer controls, the review has 23 passing controls: seven independent group/failure cases, ten helper reruns, and six caller reruns. One additional failed review-test assertion is preserved as described above; it is not hidden within that count.

`python3 -B /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/static_check.py` returned 0. It checks exact original/R2/R3 driver hashes, establishes that only `run_owned` differs from R2 at AST level, calls configuration-only `inventory()` to verify 169 ordered invocations and 510 baseline paths, and confirms byte identity for all six configuration files and both templates across the three revisions. It also verifies every original preparation manifest entry (24), every frozen R2 entry (359), and every frozen R3 entry (260), including sizes and SHA256 hashes.

## Exact launches and outcomes

The saved launchers ran these commands sequentially with `subprocess.run(..., timeout=45)` for each suite. Marker waits are bounded at three seconds, process observations at two seconds, and reviewer cleanup/absence waits at three seconds. The helper uses its unchanged finite execution and cleanup deadlines. The first attempt intentionally stops at its retained assertion failure; no later case is claimed from that failed launch.

- `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12 -B /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/independent_controls.py`; exit 1; 26.160141 seconds; outer bound 45 seconds.
- `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12 -B /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/corrected/independent_controls.py`; exit 0; 20.881155 seconds; outer bound 45 seconds.
- `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12 -B /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/author-controls-copy/run-tests.py /private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r3/run-candidates.py /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/helper-rerun`; exit 0; 12.438462 seconds; outer bound 45 seconds.
- `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12 -B /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/author-controls-copy/caller-tests.py /private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r3/run-candidates.py /private/tmp/cabol-completion-20260908/map-driver-r3-independent-review/caller-rerun`; exit 0; 0.954388 seconds; outer bound 45 seconds.

The launch implementations themselves are preserved as `launch_controls.py` and `followup_launch.py` in the scratch directory. Existing case directories and markers are evidence; reruns should use fresh output directories.

## Evidence pins

The full author report `/private/tmp/cabol-completion-20260908/MAP-DRIVER-R3-OWNED-GROUP-REPAIR-RESULT.md` was read and verified at SHA256 `01a8dae2e4ac7ce8929e158c51b47fb5ef3054c14c8c09317ff03896a7bd06ba`. R3 `REPAIR-MANIFEST.json` is `a84c027eced493f1093ca06b618413e8acca5bf2147f1a17c8396efbe040df15`; `R2-TO-R3-DRIVER.patch` is `9043b74d4daa12d78da89b0f16c3148596cdf04e50a60ffb540892946196fed3`.

The author retained its earlier real PermissionError failures and exact intermediate source. Those preserved failures were read, and their files verified through the frozen manifest. The final author group result is `tests/group-green-2/RESULTS.json`, SHA256 `229289d8c5f2532fa2a18131d81e3ccf35dd32d092ce480e1115b58cf08f1838`; helper result `542cf364519f370e4c657a8e692e61db2e7680a53afc406cced7b4afb6c9f5a9`; caller result `d7bee6d0cbcc771483a9639c09cd1a2a5f03e8857b0564cc4b36c5325a8e5a3d`.

Review evidence below is relative to `/private/tmp/cabol-completion-20260908/map-driver-r3-independent-review`. The evidence manifest pins all review scripts and per-case raw outputs, including the failed assertion and corrected controls:

- `independent_controls.py`: `7ff3d0269ab6949e43f4b459c6c20b55aab4c080925a7c502371e0016d1c6789`.
- `INDEPENDENT-RESULTS.json`: `a6dac3bef4089c03b638d9a3bfa9c2fe48effc2667fc3785daf10f9ecbd2506e`.
- `corrected/independent_controls.py`: `c8dac8c60a8b71985bee361e2e4ce7a66ae6d13f5b149f13b45c9dd7ee86e08b`.
- `corrected/INDEPENDENT-RESULTS.json`: `338d1d542ccdec86c64c14753ae6a7584471251aaee217d6c31cbf4b34150391`.
- `helper-rerun/RESULTS.json`: `beed139d5ea1802eb359d674b9f2f861e5ebee47a5bfb8d89bdbce2a0658b6d7`.
- `caller-rerun/RESULTS.json`: `083fe14e627551ec27e9ff47477980b323c93d65c50b638b52a6ee97803048e3`.
- `LAUNCHES.json`: `c456d38fd4a215dce906cb76f64769456ee6e149a8e7471a9a23a5c1e75863e7`.
- `FOLLOWUP-LAUNCHES.json`: `9a0cf8c926e4fdc087ac21304dd06ae0122401e8695b01338f6d47da0af12b32`.
- `static_check.py`: `e18cfc95d66ddeed4db6edf21caf007d99f70071d62dac7cbc68651adbf7dd7c`.
- `STATIC-RESULTS.json`: `8842e24937e45aa2984a6bf302e12807ebc8e1307498ff571933c173edb5358d`.
- `EVIDENCE-MANIFEST.json`: `246ef9d28b6d1869efec81eb4c5ad15cb1dccc7162ae4770e70662e0fe246f98`.

## Proof limits

This review supports bounded cleanup and honest failure reporting for the tested ordinary owned group on this host. Persistent OS denial cannot be overcome by this helper; the proved behavior is finite attempts, retained evidence, and caller rejection. Mock denial/suppression explicitly exercises this failure path. Passing controls do not prove every scheduler/signal timing, a blocked operating-system spawn, stalled storage, or arbitrary process behavior.

Descendants that escape the owned group and uncatchable parent SIGKILL remain outside scope. No such containment claim is made. Native/compiler qualification, real 169 A/B generation, source-aware semantic/map review, historical-audit adjudication, and artifact acceptance remain controller-owned and require their separate gates. Within this scoped review, the R2 finding is closed at the exact frozen R3 hash above.
