# Independent Astra review: scratch phase9/10 driver

Two concrete failure-path defects were reproduced. Both concern preserving orchestration evidence. No extraction field-name mismatch was found in the current interfaces inspected. Actual-data extraction remains untested and necessary.

This is a read-only driver review, not a qualification verdict, current-root source review, or artifact acceptance. No driver/repository source was edited; no build, compiler, evaluator, full34/full40, provider dispatch, additional agent, or push was run. All written controls are explicitly TEST-ONLY. No qualification candidate bundle or reviewer acceptance was fabricated.

Reviewed driver: `/private/tmp/cabol-completion-20260908/final-qualification-run-prep/run-final-phases-9-10.py`, 332 lines, SHA256 `d7fed956bddc20e7fbe1c1da66ec7b46dde5e1d14bb8d6c87ba06c021cab4a7c`. The full `FINAL-PHASE9-10-DRIVER-HANDOFF.md` was read and retained verbatim.

Evidence: [final-driver-independent-evidence](final-driver-independent-evidence/). `SOURCE-PROVENANCE.json` binds full byte snapshots of the script, handoff, and touched runner/checker/native interfaces. Review began at root HEAD `34815d32677a8cc62c7881747e58918803d53e7d`, tree `b9410dca752d566766825a79f39e7f8e0ccb5924`. HEAD advanced during review to `8fe3ebca9150a062049347199311b5487b1ce56c`, tree `3584dee5277765cc01d8f2520829f7befd55191a`; every snapshotted input remained byte-identical at recheck. Both status captures show existing untracked `_build_final/`, `_build_iso/`, `_build_iso2/`, and `_build_iso3/`. This checkout is not the final clean compiler pin. M1 repair and final pin selection remain controller work.

## Findings

### 1. P2 — Malformed publisher JSON aborts raw retention and suppresses both checker calls

Driver lines 98–108, especially 103; callers at 276–277 and 283.

`retain_run_state` copies a file and immediately parses it with `envelope.loads` before proceeding to the next file. A truncated `candidate-a.publisher.json` therefore raises after copying only `RUN-UNACCEPTED.json` and candidate A's publisher. Candidate B's publisher, the roots file, and the install receipt are not copied, and `RAW-RUN-STATE.json` is not written.

This is relevant to the current native write interface: `qualification_producer.ml:20–30` rewrites the open publisher file in place with `lseek`, a write loop, `ftruncate`, and `fsync`. An interruption during that rewrite can leave incomplete JSON. Only this write interface was inspected; no producer architecture review was repeated. Its bytes and provenance are in `source-followup-qualification_producer.ml` and `PRODUCER-WRITE-INTERFACE.json`.

On the phase9 failure path, that exception also bypasses `DRIVER-FAILED.json`. On inspect, it prevents both direct checker calls, even when the run attestation itself is readable. The actual checker is designed to turn malformed publisher input into child exit 1: `qualification_envelope.py:270–271, 939–941`. The driver instead fails in its preliminary retention step, so it has no checker exit to retain for either side.

The original files survive; this is not evidence of deletion. The defect is incomplete capture and classification. Roots and install receipts remain at shared repository paths that the native owner writes again (`test_live_d123_composition.ml:45–49, 87–88, 781, 1484`). A later owner run can replace the uncopied bytes. This matters specifically for the promised preservation of interrupted/failed state.

Paired raw controls:

- `TEST-ONLY/retention-False.json` and `retention-True.json`: valid JSON copies five inputs plus the aggregate record; the truncated case copies only two inputs. Both original trees remain retained under `retention-valid/` and `retention-truncated/`.
- `TEST-ONLY/RUN-FAILURE-PAIRED.json`: one mocked phase9 failure in each case; valid input produces `DRIVER-FAILED.json`, truncated input does not. Phase9 is an explicit stub and invokes no Make/native command.
- `TEST-ONLY/inspect-truncated-publisher.json`: zero checker calls. The companion `inspect-1-2.json` and `inspect-2-1.json` controls record both calls when retention inputs are readable.

Smallest repair: copy every available state file independently before optional parsing; record parse/read errors per file without discarding other captures. Always record the phase9 failure outcome. With a readable run attestation, allow the real checker to classify a malformed publisher independently for each side. Retention/parser errors must still block successful extraction; they must not become Confirmed.

### 2. P2 — A post-command Git failure loses the completed child's result record

Driver lines 75–80, especially 77.

The `finally` block calls `git_state(repo)` before hashing streams or writing `<phase>.result.json`. If that query raises—for example, its explicit 30-second Git timeout expires—the result file is never written. The in-memory child exit has already been assigned, but the persistent start record still has `exit: null`. The same hole applies to a checker that actually returned 0, 1, or 2, and it can also hide a launch/wait exception recorded only in memory.

Paired control: `TEST-ONLY/finalizer-False.json` versus `finalizer-True.json`. Both run only a harmless Python child that prints `TEST-ONLY completed child` and exits 0. With a successful injected source query, `child.result.json` exists. With an injected `subprocess.TimeoutExpired` at the post-command query, the raw stdout remains but no result record exists. Full raw files are retained under `finalizer-False/` and `finalizer-True/`.

Smallest repair: persist the actual child status and stream facts independently of post-command source verification. Catch and record the verification error, preserve available evidence, then fail closed. A failed source check must not replace the actual child exit or make it unrecoverable.

## Interface and control checks

- **One native run, no retry:** the driver has one phase9 call. Inspect has no branch back to phase9. The current Make target builds its owner once and calls `run_qualification_candidate.py` once; that runner has one `d123-complete-with-full40` invocation with `[exporter, '-runner', 'sequential']` and root cwd. The driver checks exactly one such attested command, no `-only-test`, child exit 0, and final producer `UNACCEPTED` before extraction. No native command was executed in this review.
- **Exit semantics:** direct checker arguments match its actual CLI. Checker exit 0 means validated and publisher Confirmed; exit 2 means validated but publisher Uncertain; rejection is exit 1. The driver preserves ordinary child exits rather than interpreting Make exit 2. Harmless actual Python children returned 0/1/2 with separate complete stdout/stderr and matching result records. Repeating a command label was rejected without changing its existing files. Mocked inspect pairs `(0,2)`, `(2,0)`, `(2,2)` returned 2; `(1,2)` and `(2,1)` returned 1. Both calls were observed in each readable-state case, and none wrote review-input or READY files.
- **Native fields and paths:** the actual roots producer writes `test/family/d123_live_roots.json` in the caller's root, with `attempted`, `gen_a_vectors`, `gen_b_vectors`, and `routes`; each row has `route_profile_id`, A/B `publication_input_root_*`, and `reproducibility_root`. These match extraction lines 138–159. The install receipt path is also correct. The native summary spelling matches the driver's full40 literal. The current suite contains 34 cases; the driver additionally requires the raw `Ran: 34 tests` and standalone `OK` summary.
- **Python extraction fields:** actual `ROUTE`, `GENERATION`, `TYPED_PROVENANCE`, `EXECUTION`, `SOURCE_MANIFEST`, `REFERENCE`, and `MACHINE` shapes support the fields accessed by extraction. In particular, `execution['A'/'B']['compiler_observations']`, `compile.source_path`, `reference_observations[].outcome_kind`, and both Boolean `observed` arrays exist. `load_bundle` returns the four values the driver unpacks. Checker output supplies `confirmed`, the three census counts, route/source/review-key joins, eight review roots, and `public_l4_core` under the names consumed.
- **Exact census:** pure checks against the current manifest found 40 routes, 40 distinct selected sources, 52 bound sources, 53 total sources, 13 unselected sources, and one unbound source. The frozen expected labels are `success-unit` and `validator-failure`; the driver's Boolean comparison to `success-unit` is correct. Paired true/false controls confirm its mismatch calculation. Outcome-kind counts remain separately visible; this does not convert a closure/unsupported result into a validator rejection.
- **Raw pair and acceptance boundary:** `compare_candidates` checks complete flat filename sets and byte equality for every file, including completion; the checker separately validates descriptors and inventory. The driver retains full candidate/provenance structures and source53 census, creates no review verdicts, and leaves every product UNACCEPTED. Confirmed publisher durability is not reviewer acceptance. These are source/interface observations, not an end-to-end extraction result.

## Commands and limits

All controls used Python `-B`; no repository Make target or native program was run. The initial control batch executed:

```text
python3 -B /private/tmp/cabol-completion-20260908/final-driver-independent-evidence/TEST-ONLY/run_controls.py
```

Exit 1: 13 of 14 controls passed. The remaining control contained a review-harness mistake: it expected frozen label `failure` instead of `validator-failure`. The original failed control and traceback are preserved. This was not a driver defect. It was resolved in a separate pure control, without changing the initial evidence or any repository test:

```text
python3 -B /private/tmp/cabol-completion-20260908/final-driver-independent-evidence/TEST-ONLY/schema_followup.py
python3 -B /private/tmp/cabol-completion-20260908/final-driver-independent-evidence/TEST-ONLY/run_failure_controls.py
```

Both exited 0. `SCHEMA-FOLLOWUP.json` records the actual labels, four paired mismatch checks, and exact census; `RUN-FAILURE-PAIRED.json` records the failed-phase9 preservation counterexample and its positive control. The control runners use exclusive output leaves; preserve them and use a fresh TEST-ONLY location for any repeat.

No complete valid candidate was fabricated to exercise the extraction success path. Final actual full-envelope extraction, complete A/B byte inventory, live roots joins, actual 80/80 cases and 568/568 vectors, source53 observations, and source-pin checks still require the eventual single authorized real run. After orchestration fixes, the smallest next check is fresh paired TEST-ONLY retention/result-record controls, followed by extraction from that actual run under the final independently reviewed clean source pin. This report supplies no route verdict, artifact decision, Wave 6 change, PREP_CEK qualification, or promotion.
