# Scratch phase9/10 driver: preservation repair

The successor is ready for independent scoped review. Local paired controls reproduce the original defects and pass on the successor. This is an author result, not an independent disposition or qualification verdict.

## Immutable scope

Original `/private/tmp/cabol-completion-20260908/final-qualification-run-prep/run-final-phases-9-10.py` remains byte-exact SHA256 `d7fed956bddc20e7fbe1c1da66ec7b46dde5e1d14bb8d6c87ba06c021cab4a7c`.

Successor `/private/tmp/cabol-completion-20260908/final-qualification-run-prep/run-final-phases-9-10-r2.py` is frozen at 23196 bytes, SHA256 `a56f48cdc80358b3dd1a600109aa03d21b291f0e7ba2228dbbcfaa4b415c9953`. A byte-exact copy is retained as `final-driver-preservation-repair/SEALED-SUCCESSOR.py`. `SUCCESSOR.patch` is SHA256 `3cdc3d9d054bd018f9733340d367d84e6fddae3eb7f7bdf9f3ccadfebd3e9af4`.

No repository file was edited. No compiler, evaluator, native test, Make target, build, install, full34/full40, provider, or push was run. Only local Python file/mock controls and six harmless Python children executed.

The full original independent report was read and copied verbatim to `final-driver-preservation-repair/ORIGINAL-INDEPENDENT-REVIEW.md`; the parent also preserved it in root `3f9eb8936`. The original independent controls and their hashes remain in `independent-controls-original/PRESERVED.json`. Original malformed inputs and failed controls remain untouched.

## P2 repairs

1. Raw retention now copies every runner, A/B publisher, root and install observation independently before parsing any copy. Missing, unreadable and malformed files produce separate diagnostics. An unreadable file does not prevent later files from being copied. Failure to persist the aggregate is separately reported to stderr and returned as a retention diagnostic. Phase9 failure still produces its explicit failure marker after retention. Both checker calls run before metadata validation; retention diagnostics prevent extraction even if both stubbed child exits are zero. They also prevent returning the valid-but-Uncertain exit 2: the driver returns 1 for incomplete capture, while preserving the exact checker child exits.

2. A command saves its actual terminal exit before further observations. Each stream is examined independently. `<phase>.terminal.json` persists exit and available stream facts before the post-run Git check. `<phase>.result.json` then adds the source check and separate capture errors. A post-Git exception does not change the child exit. Stream-read, launch/wait and persistence errors are explicit, and callers treat capture errors as failure. A failed pre-run source check prevents child execution. Existing exclusive start files still prevent reusing a phase label. A filesystem that refuses both terminal/result records cannot guarantee persistence; the known record is printed to caller stderr and capture fails explicitly.

The driver still has one phase9 execution and no path from inspect back to phase9. It still directly invokes both existing envelope checkers, preserves their 0/1/2 classifications, and requires complete byte identity, confirmed durability, the full34 summary and exact full40 census before extraction. It does not create accepted metadata or reviewer verdicts. Source pin, 53/52/40 census and existing proposed input bytes are unchanged.

## Commands and evidence

All paths below have prefix `/private/tmp/cabol-completion-20260908/`. `final-driver-preservation-repair/FINAL-ATTESTATION.json` binds exact argv, control source hashes, driver hashes and retained stdout/stderr hashes; its SHA256 is `41d15e8a67dab78b65f929e3769dc861dc005dc5ba8eeedbf73e32731e2be5c1`.

- `python3 -B final-driver-preservation-repair/test_preservation.py final-driver-preservation-repair/reviewed-d7fed956-driver.py`: exit 1, original defects reproduced. Exact streams are `CORRECTED-RED.stdout` and `.stderr`.
- `python3 -B final-driver-preservation-repair/test_preservation.py final-qualification-run-prep/run-final-phases-9-10-r2.py`: exit 0; five test methods, with subcases, pass. Exact streams are `CORRECTED-GREEN.stdout` and `.stderr`.
- `python3 -B final-driver-preservation-repair/run_terminal_controls.py final-qualification-run-prep/run-final-phases-9-10-r2.py`: exit 0; six actual harmless Python-child pairs pass. Child exits 0/1/2 each retain their exact exit and both stream hashes with successful source verification and with an injected post-run Git timeout. `TERMINAL-PAIRED-CORRECTED/` retains every child start, terminal, final result and raw stream, plus `RESULTS.json`.

The five test methods cover valid/truncated raw retention; independent missing/read-error retention; both checker attempts with malformed runner/publisher metadata and stubbed checker exits 0/1/2; phase9 failure with valid/truncated publisher plus failure marker; and exact child exit/raw streams under source or stream-read errors. The controls use explicit TEST-ONLY fixtures. They do not fabricate a valid full candidate. Python syntax compilation also passed without executing the driver.

Two harness corrections remain visible. The independent review's original `failure` expectation was wrong; actual frozen label is `validator-failure`, as its separate follow-up established. Separately, my initial added post-Git hook omitted the positional repo argument. The actual-child positive control exposed that test error. Both pre-correction control sources and failed output remain preserved. The hook was corrected, the positive assertion was strengthened to require no capture errors, and the final RED/GREEN controls were rerun. Use only the CORRECTED evidence named above for the final paired claim; earlier FINAL/SEALED outputs are historical.

## Execution handoff and proof limits

The previous `FINAL-PHASE9-10-DRIVER-HANDOFF.md` continues to define the run contract. Use the successor script in its exact next invocation, after the final independently reviewed source pin is supplied:

```sh
timeout --kill-after=30s 7200 python3 -B /private/tmp/cabol-completion-20260908/final-qualification-run-prep/run-final-phases-9-10-r2.py \
  --mode run \
  --repo /Users/angerman/Projects/zw3rk/cabol-final-qualified-composition-20260908 \
  --expected-commit "${FINAL_QUALIFICATION_COMMIT:?set final reviewed commit}" \
  --expected-tree "${FINAL_QUALIFICATION_TREE:?set matching final staged tree}" \
  --proposed-rows /private/tmp/cabol-completion-20260908/final-qualification-run-prep/PROPOSED-UNACCEPTED-40-LEVELS.json \
  --proposed-sha256 8f9c565fd28b605291ae1a384d50b39e6df7d7ecbd345950ac24097e34642c11 \
  --output "${FINAL_QUALIFICATION_DRIVER_OUTPUT:?new canonical private-tmp output}"
```

Do not execute against historical f7/ee source pins. Actual final full34/full40, envelope A/B classification, complete candidate identity, live-root association and real reviewer-input extraction remain unexecuted. Independent successor review is pending. All 40 current-root reviews and concrete artifact decisions remain required; no promotion, Wave 6 change or PREP_CEK qualification is implied.
