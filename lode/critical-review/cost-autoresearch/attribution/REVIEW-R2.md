verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 2 (NARROW), 2026-10-17. Implementer: muse. Reviewed exactly
`git diff b4f065a78..c87c0b780` (`HEAD`, branch `family/cost-attribution`):
`f58f8a908`, `aa1e0b074`, `44ee8eeb7`, `43691d2af`, `c87c0b780`.
Accepted round-1 points remain closed. No new compiler qualification is
requested. The remaining changes are corrections to measurement descriptions;
the instrument fixes and the two remaining numerical components reproduce.

## Findings and exact required changes

### R2-A — P2: R4's signer inputs are still described incorrectly

`lode/language-family/cost-autoresearch-2026-10-13/ATTRIBUTION.md:181`
and the `adabasic-signatory-fixed` order in the supplied
`attribution-fix1/hypotheses.jsonl:3` say **all** signer keys are the
beneficiary while assigning different costs to beneficiary-first and
beneficiary-last inputs. Those are different experiments.

Fresh probes with the fixed evaluator give the following signatory-region
CPU. Here B is `VESTING_BENEFICIARY` (28 bytes of `b`) and X is
`VESTING_OTHER` (28 bytes of `x`):

| inputs for 1 / 2 / 3 signers | CPU for 1 / 2 / 3 signers |
|---|---|
| `[B]` / `[B,B]` / `[B,B,B]` | 15,245,637 / 17,037,980 / 18,830,323 |
| `[B]` / `[B,X]` / `[B,X,X]` | 15,245,637 / 17,037,980 / 18,830,323 |
| `[B]` / `[X,B]` / `[X,X,B]` | 15,245,637 / 18,166,521 / 21,087,405 |

Required: correct the input descriptions in **both** the report and that
order. Attribute slope 2,920,884 and fitted intercept 12,324,753 to the
last row, and slope 1,792,343 to the first/second rows. Keep the existing
continuation caveat, speculative status, absence of a saving ceiling,
no-limit/no-early-exit constraints, and verbatim restriction sentence.
No new measurement or lowering change is needed.

### R2-B — P2: R4's family-wide projection-repeat claim exceeds its evidence

`ATTRIBUTION.md:217–218` says that over **all 61 traces** the largest
`(sndPair, innermost scope)` group has one call. The independently
recomputed maximum is **11**, on `fc03-cabol-ref` at `WS_PRESENT_9885`.
The report itself correctly lists those eleven calls at lines 201–202.
Other family traces also have groups larger than one. The maximum of one
does hold for each of the five locked vesting fixtures.

Required: scope the one-call claim to the locked vesting fixtures and
report the family maximum of eleven separately if retaining a family-wide
claim. Keep pair/list argument identity unresolved: eleven executions at
one scope do not prove identical arguments or removable projections.
The original PasCard six-identical-call premise and its 0.9M bound remain
withdrawn; this correction does not reinstate that hypothesis.

### R2-C — P3: R1's Karda line/cost correspondence is reversed in one paragraph

`ATTRIBUTION.md:92–93` associates lines `100/102/109` with
`23.5M + 9.3M + 1.5M`. The corrected join measures:

| Karda line | CPU |
|---|---:|
| 100 | 1,527,367 |
| 102 | 9,301,894 |
| 109 | 23,537,579 |

Required: put the values in the same order as the line numbers, or name
each line/value explicitly. The later hot-site paragraph is correct.
Keep the mixed-coordinate provenance caveat.

These three text corrections are the complete required change list.

### Backlog finding — nonblocking: real-Git deadline test depends on host timing

The implementer's full `make test-cost-unit` log records 298 tests and one
failure at `test_loop.BudgetDeadlineTest.test_git_operations_use_the_remaining_deadline`
(`discard` instead of `keep`). That test performs real Git work under a
three-second wall-clock deadline and asserts `keep` as well as checking
the propagated timeouts. Exhausting that deadline correctly yields a discard;
host scheduling and Git latency can therefore fail the keep assertion.
Neither `scripts/test/cost/test_loop.py` nor `scripts/cost/loop.py` changes
in the reviewed diff. This belongs to the loop-test backlog, not this lane.

Independent evidence confirms that classification: the full 298-test run
passed, including this test; a subsequent standalone run failed at the same
assertion. An instrumented invocation of the unchanged test captured
`decision=discard`, reason **"total time budget exhausted during judging:
total time budget exhausted before git"**, after 3.003 seconds inside
`run_one`. A controlled 3.1-second worker pause produces the same reason;
all observed Git timeouts stay at or below three seconds. The budget
enforcement is working. Backlog action: make the timeout-propagation test
independent of real-Git completion within three seconds, preserving its
remaining-budget assertions and the separate exhaustion/cleanup checks.
Do not weaken product deadlines. No loop fix is required for this lane.

## What I checked

- R1: the source-map name index now accumulates across segments/lines;
  the regression covers repeated nonzero deltas, a negative delta, and a
  generated-line boundary. My original decoder probe now equals its
  independent canonical decoder on the synthetic map and all five locked
  O3 maps (zero differing names). Fresh O1 traces also reproduce the
  regenerated joins and coverage. The corrected O3 resolved counts are
  112/113, 98/99, 100/101, 96/97, 111/112; cost shares are 99.8052%,
  99.7922%, 99.7852%, 99.7887%, 99.7947%. AdaBasic direct `ctx_0` CPU is
  627,012; the false span-less-root explanation is withdrawn. R2-C is the
  remaining line/value transcription correction.
- R2: independently costed every builtin call in all 61 campaign traces,
  comparing **every** CPU/memory/count aggregate and both rankings to
  current `attribute_trace`. They match. The family CPU leaders are
  `tailList` 223,756,620; `ifThenElse` 137,572,641; `sndPair` 111,179,736;
  `headList` 81,320,700. Full aggregates reach CLI JSON and the table;
  individual-call rankings have a separate label. The discriminating
  aggregation regression is included in the unit run. R2 is met.
- R3: independently recomputed root CPU/memory: PasCard
  45,712,686/158,441; Karda 44,903,936/155,340; CardaLog
  46,277,850/163,119; AdaBasic 28,924,420/98,517. The report labels them
  unresolved attribution floors and gives their shares. It separates
  accounting completeness, span coverage, and semantic ownership.
  AdaBasic's largest `sig_done` decider is 12,758,812/43,764, correctly
  described as a post-walk continuation in `basic_ctx_decode.ml`. R3 is met.
- R4: on a fresh FC03 CABOL trace, full integer values establish exactly
  **2,917,279 CPU** exclusive of first calls in **13** same-scope groups.
  `WS_PRESENT_9885` walk/projection component is **6,737,333** CPU;
  the path component is **25,035,240**. These are measured components,
  not demonstrated total savings. Kind-test components independently
  reproduce **1,850,255 CPU** (17 `chooseData`, 10 `unConstrData`) for
  each non-CABOL fixture and **1,874,843** (17/11) for CABOL; 1.9M covers
  that builtin component. The other two current JSONL records claim no
  numerical ceiling. The old cross-workload, equal-pass, fitted-intercept,
  half-validity-share, and selected-projection saving ceilings are
  withdrawn. R2-A/R2-B are the remaining factual-description corrections.
- R5: all four current orders contain the required restriction sentence
  exactly once, verbatim. I read the orders against the relevant PLAN
  candidates/out-of-bounds/rulings: none requests a removed check, fault
  substitution, skipped validation of unread data, signer limit, or early
  exit. Kind fusion explicitly keeps the Data-kind guard. Row 5 has an
  unmeasurable disposition with no bound. R5 is met.
- Re-ran my own original `review_probes.py` and `evidence_probes.py`,
  copied **byte-for-byte unchanged** into the round-2 probe directory;
  both exit 0. The two selected prebuilt backend reference tests pass.
  All 13 sampled O3 paths return unit, fixed pluc accepts, and CPU/memory
  residuals are 0/0. The dispatch claim rerun is also exact. Additional
  O1 and mixed-signer probes use the same fixed evaluator, by full path:
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
  Existing compiled artifacts were reused; no Dune, Lake, build, commit,
  or push was run. Only this dossier and probe files were written.
- Ran the Python-only equivalent of `make test-cost-unit` (the target is
  `python3 -m unittest discover -s scripts/test/cost`): **298 tests pass**,
  exit 0, **113.910 seconds**. `run_unit.py` discovers the same suite and
  resolves real bare `pluc` subprocess launches to the fixed full path;
  test assertions are unchanged. The subsequent standalone deadline test
  fails in 3.737 seconds, as recorded above; it is not hidden by the green
  full-run result. `deadline_probe.py` exits 0 after recording both the
  natural exhaustion and the controlled-pause exhaustion. Intentional
  negative-test diagnostics in the full log are not suite failures.

Probe directory (all new evidence and reproduction scripts):
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/attribution-probes/r2/`.

From the worktree, with `PYTHONDONTWRITEBYTECODE=1`, run
`python3 <probe-directory>/review_probes.py`, then
`python3 <probe-directory>/evidence_probes.py`, then
`python3 <probe-directory>/r2_checks.py`. The assertion-bearing new
checks and detailed inputs/results are in `r2_checks.py`, `r2-checks.json`,
and `original-probe-checks.json`; the original probes' logs and outputs
are alongside them. For the suite run
`python3 <probe-directory>/run_unit.py`; for the standalone test append
`test_loop.BudgetDeadlineTest.test_git_operations_use_the_remaining_deadline`.
Run `python3 <probe-directory>/deadline_probe.py` to capture reasons and
the scheduling control. Logs: `unittest.log`, `deadline-alone.log`,
`deadline-probe.log`; detailed timing/reasons: `deadline-probe.json`.
Implementer evidence was read only.
