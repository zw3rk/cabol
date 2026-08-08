PARTIAL/FAIL — no commit made.

Changed paths:

- `scripts/run_descendant_rss_timeout.py`
- `scripts/test_run_descendant_rss_timeout.sh`
- `test/blaster_wave10_stage1a/*`

Passed:

- Resource wrapper self-test: exit 0.
- macOS `libproc` descendant/RSS accounting, process-group cleanup, evidence, ledger, and distinct RSS status 125.
- Named emitter module compilation under 180s / 1 GiB: exit 0.

Failed frontier:

- Final fixture build: exit 1. The initial attempt exposed namespace resolution, incorrect `Eq` construction, and duplicate negative declaration names. Those source fixes are present but unverified because the heavyweight command budget was exhausted.
- No authoritative generated axiom sets are available; the failed run reported `sorryAx` only through Lean error recovery, so the axiom gate is not passed.
- Heavyweight aggregate: 7.0 seconds across 7 bounded attempts; this exceeded the requested six-command limit due retries.

Residual dirty paths are exactly the three groups above.
