# Independent Astra review of publication launcher R2

Disposition: **REQUEST CHANGES for frozen R2**. One concrete cleanup defect remains. The parent TERM/INT repair passes its supplied controls, and the two callers fail closed, but normal child completion can leave a member of the exact owned process group running. The controller and repair owner received the finding immediately. The controller accepted the finding and directed repair in a separate successor. This report does not approve that successor.

Reviewed original: `/private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep/run-candidates.py`, SHA256 `4a551cbd491c0c7389196b3a2a6c3e4f791a180083a97b72c76dfc46e04220a8`.

Reviewed successor: `/private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r2/run-candidates.py`, SHA256 `4453cca30c126873dc7c156e72e83218d010631c8de435bfb57d5e70bc12982f`. Both hashes matched before review and in the final static check. Neither driver was edited.

The review read the applicable project CLAUDE.md and the supplied AGENTS.md rules. No applicable CONTEXT.md was found along the working ancestors. Astra-only and bounded, small Python-only review restrictions were followed. All review writes are in the exclusive scratch directory `/private/tmp/cabol-completion-20260908/map-driver-r2-independent-review` and this requested report. No compiler, native build, real 169 invocation run, bind, artifact application, frontend edit, push, or Blaster containment experiment was performed.

## Finding: clean up surviving owned group members after normal leader exit

Location: frozen R2 `run-candidates.py:190` through `:205`, especially the cleanup condition at line 194.

`communicate()` can finish when the launched process exits and the captured pipes close, even while a descendant remains in the same process group. The helper then skips cleanup because neither timeout nor interrupted is set. Its final group probe correctly records `cleanup_complete=false`, but it returns without signaling or retiring the surviving member. Both callers reject this result, which prevents false acceptance; rejection does not complete the required owned-group cleanup.

The independent probe launches a Python leader in the helper's new session. The leader launches one Python member without creating a new session or changing the group. That member uses DEVNULL for stdout/stderr, records its exact PID/PGID, and sleeps for at most 12 seconds. The leader emits both streams, waits for the member marker, and either exits normally or stays alive for the paired timeout control. No descendant escapes its owned group.

Observed pair from `GROUP-RESULTS.json`:

| Control | Leader PID / PGID | Member PID / PGID | Raw leader exit | timeout / interrupted | streams / cleanup | Member after helper |
| --- | --- | --- | --- | --- | --- | --- |
| Normal leader exit | 24533 / 24533 | 24548 / 24533 | 0 | false / false | true / false | Alive; exact command observed |
| Timeout | 24576 / 24576 | 24590 / 24576 | -15 | true / false | true / true | Absent |

The normal helper returned after 0.171364 seconds. The timeout helper returned after 0.403030 seconds with a 0.4-second execution limit. Raw stdout and stderr were retained for both. The normal member's command, PID and PGID were checked using a bounded `ps -p 24548 -o pid=,pgid=,command=` call. Only then did the reviewer send SIGTERM to PGID 24533. A bounded follow-up observation confirmed that member was absent. The paired timeout control required no reviewer cleanup. This is a demonstrated defect in ordinary owned-group cleanup, not an escaped-descendant or parent-SIGKILL scenario.

Required correction: invoke bounded owned-group retirement whenever the helper still owns live group members, including after normal leader completion. Preserve the actual leader exit and streams. Preserve conservative cleanup failure reporting if retirement cannot be established. The successor should test normal zero and nonzero leader exits with a same-group member, ordinary no-member completion, timeout, and a member that requires the existing bounded escalation. Frozen R2 must remain preserved.

## Findings confirmed in the rest of the delta

The complete text diff and both full drivers were read. The only changed top-level AST functions are `run_owned`, `generate`, and `verify`. Inside the callers, the changes add the helper record prefix, remove duplicate raw stream rewrites, and strengthen the two termination gates. The source/configuration pins, UPLC byte equality, path inventory, map restrictions, source ownership controls, wrong-owner mutations, equal-value swaps, and unchanged historical audit hash/argv remain intact.

The helper installs non-throwing TERM/INT handlers before Popen and retains the first signal. Repeated handled signals during cleanup update state instead of interrupting cleanup. Spawn-before and spawn-after controls exercise both sides of Popen. The ProcessLookupError seam catches an injected terminal race after killing the real owned child. Actual child exit codes are retained; interruption is a separate field. Raw stdout/stderr and the helper JSON are written while the handlers remain installed, before the tested caller failure gates. Previous handlers are restored afterward.

Generation rejects ordinary nonzero exit, timeout, interruption, incomplete streams, or incomplete cleanup. The historical audit continues to retain an ordinary nonzero outcome as evidence, while rejecting timeout, interruption, or incomplete cleanup/streams. A child that exits zero on TERM is rejected by both tested caller blocks when the parent was interrupted. This distinction is preserved, not normalized.

The original root RED evidence was read at `map-driver-controller-review/RESULTS.json`, together with its probe, parent and child sources: original normal completion retired the child, while original parent TERM exited -15 and left the exact session child. Root retired that verified owned child. The author report also accurately separates its old-schema KeyError on the normal control from a behavioral failure.

## Executed review controls and exact outcomes

The reviewer independently wrote and ran:

`python3 -B /private/tmp/cabol-completion-20260908/map-driver-r2-independent-review/group_probe.py`

Exit 0 means the observation and exact cleanup probe completed; it is **not** a passing cleanup verdict. The normal case demonstrates the defect and the timeout case is its passing control. Each tested helper invocation uses a 0.4-second execution limit with the helper's finite cleanup graces; both mock processes have 12-second maximum sleeps, marker waits have 3-second limits, and each process observation has a 2-second subprocess timeout. The one-shot probe and markers are retained. A rerun should use a fresh scratch copy so old marker files cannot be mistaken for new readiness.

The reviewer copied the five supplied mock-control scripts byte-for-byte into `author-controls-copy/`, inspected them, and ran both suites sequentially against the frozen R2 driver. These are independent reruns of author controls, not independent test designs. Each suite had an outer `subprocess.run(..., timeout=45)` bound. The scripts use per-parent waits of 16 seconds, and signal only their own parents or verified owned children/groups. Exact launches:

- `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12 -B /private/tmp/cabol-completion-20260908/map-driver-r2-independent-review/author-controls-copy/run-tests.py /private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r2/run-candidates.py /private/tmp/cabol-completion-20260908/map-driver-r2-independent-review/helper-rerun`; exit 0; 13.762427 seconds; outer limit 45 seconds.
- `/nix/store/36mw05y4716wakn3j9zgbm7wp2bbdly2-python3-3.12.10-env/bin/python3.12 -B /private/tmp/cabol-completion-20260908/map-driver-r2-independent-review/author-controls-copy/caller-tests.py /private/tmp/cabol-completion-20260908/cps-seams-integrated-publication-proposal-prep-r2/run-candidates.py /private/tmp/cabol-completion-20260908/map-driver-r2-independent-review/caller-rerun`; exit 0; 2.154411 seconds; outer limit 45 seconds.

Helper results: **10/10 pass**: normal zero, ordinary nonzero, timeout, parent TERM, parent INT, stubborn timeout, repeated TERM/INT during stubborn cleanup, spawn-before, spawn-after, and terminal ProcessLookupError. Saved helper result/stream files agree, handlers restore, and no tested direct child residue was observed.

Caller results: **6/6 pass**: generation zero accepts, generation nonzero rejects, generation interrupted/child-zero rejects; historical audit zero and ordinary nonzero remain evidence, and interrupted/child-zero rejects. These execute the source's AST-extracted recording and gate blocks around real Python mock children. They do not run complete generation or verification. The expected historical audit argv and 120-second nominal limit are checked before mock substitution.

The reviewer also ran:

`python3 -B /private/tmp/cabol-completion-20260908/map-driver-r2-independent-review/static_check.py`

Exit 0. Both original and successor driver hashes match. All 24 original preparation manifest entries and all 359 R2 repair manifest entries match their recorded sizes and SHA256 hashes. All six configuration JSON files and both templates are byte-identical between original and R2. Calling only `inventory()` confirms 169 ordered invocations and 510 baseline paths. The AST comparison confirms no changed top-level node outside the helper and its two callers. These static results supplement the full manual delta inspection.

## Evidence pins

The author report `/private/tmp/cabol-completion-20260908/MAP-DRIVER-PARENT-CLEANUP-REPAIR-RESULT.md` was read in full and matches SHA256 `047319a6868128eba2ae55631b77169f6c929b94fc0e9485863d837e5d30bc09`. R2 `REPAIR-MANIFEST.json` matches `36de7f9eda07253d9b5ec6298194fc46dc5523623c934c073084cb9dcfa928d0`; the frozen repair patch matches its manifest pin `077f56c53f5f0ca61acfe20dbd0eac620b824dabdb5114bfad9084df45f14774`.

Review evidence below is relative to `/private/tmp/cabol-completion-20260908/map-driver-r2-independent-review`:

- `group_probe.py`: `c3b717acca515f1bed291fb6ba908cc3b31c6ab6cf87915cff6f6d1ebb32fd60`.
- `GROUP-RESULTS.json`: `29b2ed128faea29a2c132a0dfac7cafe3933b659f9ed5afebe75f31993f8fb23`.
- `normal.raw.json`: `c31904f051fab0f220a1daf85d920f57ce5934f400767000f033f1f91ed51b6e`.
- `normal.raw.stdout`: `548533e6534a0c386c1ea90c4b4a29faced1b065ede4f52da8de522e3c107f9d`.
- `normal.raw.stderr`: `89bc7d7bb87cc5bcb910ce1950321b33750980d612d598421aa624b9110874c1`.
- `timeout.raw.json`: `3d790a73e09f8e9c86be518dea9921a945327a2bc3601b66dc014557303a564d`.
- `timeout.raw.stdout`: `548533e6534a0c386c1ea90c4b4a29faced1b065ede4f52da8de522e3c107f9d`.
- `timeout.raw.stderr`: `89bc7d7bb87cc5bcb910ce1950321b33750980d612d598421aa624b9110874c1`.
- `static_check.py`: `9f73e65837e0942d50747774d79bc4bc6cb7927b0a275e401b210f5fa1e3b504`.
- `STATIC-FINAL.json`: `e482e27ce74cd25dd8ed787fede5db1f91922c205a6fdbb52edd4dc22e58df6f`.
- `RERUN-LAUNCHES.json`: `e8ecbe272d94b255edd3fa85bd3079a35cfc806b74b91b0b706197cac9de0d3b`.
- `helper-rerun/RESULTS.json`: `a6f187c92d228e0a1c2ee06a93ab49b8a5b7c0cdd40d27f7ae1b0c9bb727e9b2`.
- `caller-rerun/RESULTS.json`: `691136b4edb0e73cea5e0be747361df04bc7f5afa29c2d1fae3cc930ae9109d1`.

The supplied frozen final evidence also verified: `tests/green-2/RESULTS.json`, SHA256 `0f66eeb44de5d795e2ad44fa47453174708f60c77e64563aa4814c5c146d437d`; `tests/callers-2/RESULTS.json`, SHA256 `422193e07a3667ca1655c7e9f7170a4df299bb320ec205c08a2842c591e4b42b`; `tests/STATIC-RESULTS.json`, SHA256 `aed4def94e11c935ee39df409af2b31642e23cb691f276c1f75f03e6b0f2f71e`.

## Proof limits and next step

The passing controls establish tested TERM/INT handling, finite cleanup attempts, raw result retention, and caller rejection behavior for small Python children on this host. They do not prove arbitrary signal timing, a blocked operating-system spawn, unavailable storage, or all process-group schedules. The supplied terminal-race control deliberately injects ProcessLookupError after a real owned kill; it does not claim a naturally scheduled race. The provided tests checked direct-child retirement and did not include the same-group, closed-stream descendant exposed by the independent probe.

Escaped descendants and uncatchable parent SIGKILL remain outside this review. No unrelated process was signaled. No compiler, source semantics, sourcemap ownership, historical audit acceptance, native binary qualification, actual 169 A/B generation, or publication is qualified by these tests. The smallest next useful check is the separate successor's paired same-group controls plus the existing helper/caller suites, followed by a new hash-bound independent review. No additional concrete defect was confirmed in this bounded review.
