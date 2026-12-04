verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 2, narrow. Fix author: muse. Reviewed HEAD
`e376ced83286bcb4ee32ffa55b39e7ea400b6d25` on
`family/cost-exp/pascard-vesting-redescent`.
Scope: `git diff e02fa9df9 e376ced83` for the two lowering files and
the new test/stanza; `git diff b8c0dec22 e376ced83 -- src` for the
remaining reuse and wider PasCard effect. No blocking finding remains.

Findings

**1. F1 is resolved: unchecked TxInfo projections stay in their policy legs.**
`src/pascard/ep_lower.ml:118` supplies no TxInfo holders when
`Ledger_context` is off. `proj_field_held` consequently falls back to the
original walking projection. `src/pascard/ep_decode.ml:384` restores
unchecked `with_txinfo` to constructor unwrapping followed directly by
`k fields`; the eager `bind_walk_aliases` helper is gone. Scanning an
unselected IF arm no longer causes a TxInfo walk before the policy.

Fresh compiles of all round-1 unchecked sources reproduce baseline behavior:

| Original probe | Baseline | Fixed | Executed `tailList`, baseline → fixed |
|---|---|---|---|
| Early reject, empty TxInfo | REJECT/check | REJECT/check | 7 → 6 |
| Branch accept, empty TxInfo | ACCEPT | ACCEPT | 7 → 6 |
| Frozen policy, empty signers | REJECT/check | REJECT/check | 14 → 14 |

The branch-accept costs reproduce **8,882,541 → 8,768,878 CPU** and
**31,375 → 31,143 memory**. Across all **357 unchecked pairs**, verdict
and rejection kind match, executed `tailList` never increases, and the
ordered non-tail builtin/error trace remains equal. Baseline evaluator
faults on other malformed unchecked inputs remain evaluator faults;
they are not counted as explicit check rejections.

**2. The retained datum reuse drops no baseline test, including under ruling 28.**
Disabling ledger-context does not disable the datum-record exact-length
proof (`ep_decode.ml:487`, `:316`, `:267`). Its Data-kind test, unwrap,
constructor-tag equality, every intermediate `nullList` and the terminal
exact-length test remain. The two-field datum still has all three null
tests. Short, long, wrong-kind and wrong-tag datums reject before the
successful continuation can bind or read holders.

On that successful continuation, the immutable suffix at field 1 is
already available from the proof walk. Replacing a later
`tailList fields` with that same suffix cannot fault or change its value.
The target `headList`, scalar kind/unwrap tests, key-length tests and
policy tests remain at their original uses. No later test is excused
because an earlier test decides the result. `datum_holders` and their
bindings use the same positive in-range indices (`ep_lower.ml:123`,
`:314`; `ep_decode.ml:123`, `:112`).

The independently generated binder-normalized frozen unchecked diff has
exactly two expression substitutions: `headList (tailList fields)` becomes
`headList proven_suffix`, at the deadline reads in the open/closed lower-bound
continuations. Static `tailList` occurrences fall 27 → 25 relative to
`b8c0dec22`; an executed path loses at most one of these two alternatives.
The early-reject and branch-accept sources likewise differ only by datum
suffix substitutions. This supports the source argument rather than
treating finite test results as a universal proof.

Each of the three sources was tested on 119 rows: the 84 round-1 arguments,
32 additional datum cases (16 shapes with full and empty TxInfo), and the
three original unchecked arguments. Added shapes include constructor field
counts 0–5, wrong tag, List/Map/bytes in place of the constructor, bad scalar
fields, negative/zero deadlines, and a bad extra field. All **357** original
evaluations and their instrumented counterparts preserve verdict/kind.
Trace alignment permits only deleted `tailList` calls, preserving every
other builtin/error name in order. Instrumentation does not compare argument
hashes; the same-suffix and retained-test claims also rely on the code above.

**3. Checked F2–F4 stand.**
The freshly compiled `locked-fc01-pascard` output is byte-for-byte identical
to the round-1 experiment artifact, with SHA-256
`ee5111768fc5a7435573702e1a0fb0969a71ef4f546fff68a48a4ba3b2386e11`.
The fresh baseline output also matches the stored baseline artifact.
All **84 checked pairs** match both fresh baseline evaluation and the
round-1 baseline verdict/kind: **15 ACCEPT, 69 REJECT/check**.
`vesting_claim` reproduces **46,240,786 → 43,853,863 CPU** and
**161,841 → 156,969 memory**. The fix therefore leaves the checked artifact
and its previously reviewed check-preservation/cost attribution unchanged.

**4. No additional PasCard manifest program changes.**
Compiled every PasCard source returned by `scripts/cost/manifest.py:cases()`
with both compilers at the default level. All 28 compiles succeed. Only
`locked-fc01-pascard` differs; the other 13 outputs are byte-identical.
All **42 stored accepting/rejecting context pairs** were also evaluated and
match in verdict/kind. There is no differing non-locked program requiring
an additional qualification.

| Manifest case | Baseline/fixed output | Context pairs matched |
|---|---|---:|
| `fc00-pascard-port` | identical | 2 |
| `fc01-pascard-claim` | identical | 4 |
| `fc01-pascard-port` | identical | 4 |
| `fc01-pascard-refund` | identical | 2 |
| `fc02-pascard-port` | identical | 3 |
| `fc03-pascard-port` | identical | 2 |
| `fc04-pascard-port` | identical | 3 |
| `fc05-pascard-cancel` | identical | 2 |
| `fc05-pascard-claim` | identical | 3 |
| `fc05-pascard-vault` | identical | 5 |
| `fc06-pascard-port` | identical | 4 |
| `fc07-pascard-port` | identical | 2 |
| `locked-fc01-pascard` | differs; checked artifact unchanged by fix | 3 |
| `rewarding-pascard` | identical | 3 |

**5. The new test discriminates, with a non-blocking correction to the report.**
The built `test_ep_unchecked_ledger.exe` passes **4/4**. Equivalent execution
of its final four assertions on the round-1 pre-fix UPLC produces **two**
failures, not three: early-reject becomes REJECT/evaluator and branch-accept
becomes REJECT/evaluator. Both empty-signer assertions pass before and after
the fix. In particular, the pre-fix experiment and fixed output both contain
25 static `tailList` occurrences.

The author's `red-run.log` pins **27**, whereas the committed final test
(`test_ep_unchecked_ledger.ml:242`) pins **25**. Its reported third failure
does not reproduce with the final assertion. The static count alone cannot
guard the empty-signer executed-work regression (21 pre-fix versus 14 fixed).
The two semantic regressions do discriminate F1, and the independent executed
counts above establish the requested no-added-work result. This discrepancy
does not block acceptance of the reviewed compiler fix.

What I checked

No Dune, Lake, build, commit, or compiler/evaluator source modification.
Only this dossier and the designated round-2 probe directory were written.
The supplied installed compiler was used; the reviewed source files match
their copies in `_build/default`. Recorded executable hashes:

- Baseline PasCard: `c65807740af625ea90e1781be96992d30355f37e1019d1e03f989793b2831ea8`.
- Fixed PasCard: `f8272c2047f059d6aca37f7d2c6c9179fce661370911826910f85291249aa7eb`.
- PluC: `83dfbc92344eb01df30a7c4c4446cb464626dde345d74b358d030986d5654ef8`.

Every evaluation used the full path
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
The built test hardcodes the name `pluc`, so its probe-local PATH wrapper
executes exactly that full path. Test logs/cache/temp settings keep its writes
inside the probe directory; no test/build artifacts in the worktree were edited.

Probe directory:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-r2-probes/`.

Commands and outcomes:

- `git diff e02fa9df9 e376ced83 -- src/pascard/ep_lower.ml src/pascard/ep_decode.ml test/pascard/test_ep_unchecked_ledger.ml test/pascard/dune`: reviewed the fix and test.
- `git diff b8c0dec22 e376ced83 -- src`: reviewed the net lowering change.
- `python3 -B -u <probe-dir>/review_r2.py`: fresh compiles, checked/unchecked
  pairs, PluC traces, and final-test controls. All compiler/runtime comparisons
  passed; its initial assertion of the author's three-failure claim exposed
  the two-failure result recorded above. The script now records that correction.
- `python3 -B -u <probe-dir>/review_r2.py --summarize`: exit 0; validates the
  saved comparisons and the actual two-failure/four-pass controls without
  repeating completed evaluations.
- `_build/default/test/pascard/test_ep_unchecked_ledger.exe -runner sequential -no-cache-filename -output-file <probe-dir>/built-test.log -no-output-junit-file -no-output-html-dir`:
  exit 0, 4 tests OK. Exact absolute argv, cwd, wrapper and environment overrides
  are in `built-test.command.json`.

Evidence in that directory: `summary.json`, `provenance.json`, `manifest.json`,
`checked.json`, `unchecked.json`, `test-controls.json`, `pre-fix-work-control.json`, `built-test.stdout`,
the three `*-normalized.diff` files, original and instrumented UPLC,
and per-invocation `.command.json`/`.stdout`/`.stderr` files.
Trace counts come from copies instrumented to trace immediately before each
saturated builtin and error, evaluated only by the pinned PluC. Costs and
verdicts come from the original uninstrumented outputs. Every instrumented
run is checked against its original verdict/kind. No other evaluator ran.

This is the requested narrow review, not a new full-suite or release claim.
