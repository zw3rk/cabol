verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1. Author: muse, worker of `scripts/cost/loop.py` run 1.
Reviewed exactly `git diff b8c0dec22..e02fa9df9` in `src/pascard/ep_decode.ml`
and `src/pascard/ep_lower.ml`; checkout HEAD is
`e02fa9df93b95b48e1d5681e3d43e62b358d78ba`.
The frozen locked fixture source was not edited. The checked saving is real,
but this general lowering change needs the unchecked-path correction below.

**F1 — High: eager TxInfo walks add work and preempt a check or ACCEPT.**
`src/pascard/ep_decode.ml:413` invokes the new `bind_walk_aliases`
(`src/pascard/ep_decode.ml:137`) when `ledger-context` is off.
`src/pascard/ep_lower.ml:115` still creates holders in that configuration;
the scan at `src/pascard/ep_lower.ml:93` and
`src/pascard/ep_lower.ml:100` includes both Boolean operands and both IF arms.
All requested TxInfo suffixes are therefore walked before the policy runs,
rather than at the original projection inside its selected leg.
This is a supported configuration (`test/pascard/test_check_policy.ml:45`).

Authentic compiled-source evidence with `--unchecked=ledger-context`, using
the recorded baseline and changed compiler binaries:

- The unchanged frozen source with empty signatories rejects with kind `check`
  on both sides, but `tailList` rises **14 → 21**. The extra seven calls walk
  TxInfo to field 7 (validity), although the failed signer requirement prevents
  reaching the validity predicate. See
  [unchecked-empty-baseline-trace.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/unchecked-empty-baseline-trace.json) and
  [unchecked-empty-changed-trace.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/unchecked-empty-changed-trace.json).
- Inserting `require(ClaimDatum.deadline < 0);` before the frozen policy,
  with its positive deadline and TxInfo `Constr 0 []`, changes
  **REJECT/check → REJECT/evaluator**. Baseline reaches the explicit
  requirement rejection; changed execution faults in the eager `tailList`.
  The runtime datum comparison excludes constant-folding as an explanation.
  Source: [early-reject.pascard](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/early-reject.pascard); results:
  [unchecked-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/unchecked-probes.json); fixed-evaluator stderr:
  [early-reject-baseline-fixed.stderr](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/early-reject-baseline-fixed.stderr),
  [early-reject-changed-fixed.stderr](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/early-reject-changed-fixed.stderr).
- A runtime IF on `ClaimDatum.deadline >= 0`, with ACCEPT in the selected arm
  and `SignedBy` only in the other arm, on the same empty TxInfo changes
  **ACCEPT → REJECT/evaluator**. Source: [branch-accept.pascard](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/branch-accept.pascard);
  result: [branch-accept-probe.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/branch-accept-probe.json). This is an observable verdict
  flip outside the all-on fixture matrix.

These violate the requested no-added-work and rejection-kind rules. The new
fault also prevents a baseline explicit test from happening on that path.
This finding does not assert a removed test in the default checked fixture.

Exact required change list:

1. In `ep_lower.ml`, create/use `ti_holders` only when `Ledger_context` is on.
   When it is off, supply `[]` to `proj_field_held` so it uses the original
   per-leg `proj_field` walks.
2. In `ep_decode.ml`, restore unchecked `with_txinfo` to
   `un_constr b ~scrut:txinfo_d (fun _tag fields -> k fields)` and remove
   the unused eager `bind_walk_aliases` helper. Keep reuse backed by an
   existing exact-length proof.
3. Add focused regressions for both runtime early exits and the empty-signer
   unchecked path, including equal rejection kind and no seven-call increase.
   Re-run checked fixture probes and locked equality after that correction.
   No public source contract needs to change.

**F2 — Default checked lowering preserves the tests, including unread data.**
`src/pascard/ep_decode.ml:289` retains every `nullList`, its branch, and the
final exact-length test. The successful continuation receives the same
immutable suffixes those tests traversed.
`src/pascard/ep_decode.ml:100` and `src/pascard/ep_decode.ml:112` replace only
projection re-walks; each target `headList` remains.
`src/pascard/ep_decode.ml:340` preserves Data-kind discrimination, unwrapping,
constructor tag equality, and arity tests before the continuation.
`src/pascard/ep_decode.ml:455` still checks every declared scalar in
`expect_record`, including the spent OutputReference that the policy does
not read. The payload loop at `src/pascard/ep_lower.ml:347` is retained.

These seven sites account for all 21 removed accepting-path tails.
Positions are zero-based suffix starts: a projection to field `i` advances
from suffixes `0..i-1` and reaches suffix `i`. The replacement reuses that
already-proved suffix. Exact-length checks still visit positions
`0..arity`, including positions beyond the policy-read fields.

| List / projected field | Removed tails | Suffixes reached by removed re-walk | Checks retained |
|---|---:|---|---|
| ScriptContext → ScriptInfo, field 2 | 2 | 1, 2 | context kind/tag; four arity null tests; target head |
| SpendingScript → datum option, field 1 | 1 | 1 | purpose kind/tag; three null tests; option head/envelope |
| OutputReference → integer index, field 1 | 1 | 1 | unread record kind/tag/arity; both scalar kind tests/unwraps |
| TxInfo → signatories, field 8 | 8 | 1 through 8 | TxInfo kind/tag; all 17 null tests through suffix 16; list kind/membership |
| TxInfo → validity, field 7 | 7 | 1 through 7 | same full TxInfo proof; interval/lower-bound tests |
| Datum → deadline, field 1 | 1 | 1 | datum kind/tag/arity; integer kind/unwrap at original use |
| Lower bound → closure, field 1 | 1 | 1 | bound kind/tag/arity; finite point/closure tests |

No removed projection tail carried an explicit per-element Data test:
`proj_field` (`src/pascard/ep_decode.ml:81`) only advances and reads the target
head. No test at an intermediate position is eliminated. Full canonical-call
alignment removes exactly those 21 baseline tails and no other call; every
removed tail argument has an earlier same-value explicit null test on that
path. Call indices, structural hashes and spines are recorded in
[removed-tails.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/removed-tails.json) by [align_removed_tails.py](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/align_removed_tails.py).
Signatory scanning (`src/pascard/ep_decode.ml:525`) remains unchanged: every
element is kind/length checked and compared, even after a beneficiary match,
before final membership success. Non-bytes and bad-length elements after
a match still reject explicitly. Lower-bound/closure tests remain at
`src/pascard/ep_decode.ml:613` and `src/pascard/ep_decode.ml:660`.
This reasoning does not excuse a later test because an earlier test decides it.

All **84** checked fixed-evaluator probe pairs match (15 accept, 69
REJECT/check). On those same arguments, the ordered trace of every builtin
other than `tailList` matches in name, argument sizes, and structural argument
hashes. Null/head tests, tag/kind tests, unwraps, equality, comparisons and
branches therefore still consume equal values on every sampled path.
No explicit check becomes a builtin fault there, and traced CPU never
increases. See [probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/probes.json) and [trace-checks.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/trace-checks.json).
Hashes corroborate the source argument; finite traces alone are not a
universal proof. F1 is the supported unchecked-path exception.

**F3 — The checked saving is genuine tail reuse.**
`src/pascard/ep_decode.ml:289`, `src/pascard/ep_decode.ml:100`, and the holder
binding at `src/pascard/ep_lower.ml:286` explain the trace difference.
Independent `attribute.py` runs reproduce the controller totals and
cross-check the fixed evaluator with zero CPU and memory residual:

| Metric on `vesting_claim` | Baseline | Changed | Change |
|---|---:|---:|---:|
| CPU | 46,240,786 | 43,853,863 | −2,386,923 (−5.16%) |
| Memory | 161,841 | 156,969 | −4,872 |
| `tailList` calls | 53 | 32 | −21 |
| `tailList` builtin CPU | 4,328,139 | 2,613,216 | −1,714,923 |
| CEK variable steps | 379 | 358 | −21 |
| CEK application steps | 649 | 628 | −21 |
| Other CEK step counts | unchanged | unchanged | 0 |
| `unConstrData` calls / decoded objects | 10 | 10 | 0 |
| Exact repeated decodes / reprojections | 0 / 0 | 0 / 0 | 0 |

The remaining CPU saving is **42 × 16,000 = 672,000** from those variable
and application steps. This reconciles the full **2,386,923** reduction,
without treating labelled repeat-scope upper bounds as exact cost.
Memory reconciles as **21 × 32 + 42 × 100 = 4,872**.
`reuse.py` reports repeated-walk builtin CPU **1,714,923 → 0**, ten
identified lists on both sides, and zero repeated decodes on both sides.
Evidence: [attribute-baseline.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/attribute-baseline.json),
[attribute-changed.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/attribute-changed.json), [reuse-baseline.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/reuse-baseline.json),
[reuse-changed.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/reuse-changed.json), and canonical raw traces.

**F4 — General lowering scope; only one measured program changes.**
`src/pascard/ep_lower.ml:83` scans all checked policy expressions and
`src/pascard/ep_decode.ml:391` changes shared context decoding.
The change is not keyed to a fixture filename.
It can alter output for EP-lowered programs using typed ScriptContext
decoding; named purpose casts and scalar/record payload validation;
datum-envelope/record casts and datum field operands (integer, bounded
integer, or 28-byte key); `SignedBy`; `StartsAtOrAfter`; and these predicates
or operands inside REQUIRE, comparisons, IF, AND, OR, or NOT.
F1 applies to TxInfo projections when ledger checks are disabled.
R1 returns before these changes (`src/pascard/ep_lower.ml:56`); this finding
does not extend to unrelated compiler routes.

SHA-256 comparison of all **66** baseline/changed measured `.uplc` files
finds only `locked-fc01-pascard.uplc` different; the other 65 are identical.
The PasCard measure and matrix artifacts also match on each side.
See [artifact-comparison.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/artifact-comparison.json) and [provenance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/provenance.json).
Compiler hashes match the supplied rejudge row and baseline pins.

Probe table

All rows use the frozen checked artifact pair unless prefixed `unchecked-`.
`—` means acceptance has no rejection kind. The source leaves the redeemer
as unread opaque Data, so its shape variants correctly retain acceptance.
The upper interval payload is also unread here; its wrong-kind row records
baseline acceptance, not an eliminated check.

| Probe | Baseline verdict / kind | Changed verdict / kind | Equal |
|---|---|---|---|
| `vesting_claim` | ACCEPT / — | ACCEPT / — | yes |
| `signatories_empty` | REJECT / check | REJECT / check | yes |
| `beneficiary_missing` | REJECT / check | REJECT / check | yes |
| `beneficiary_last` | ACCEPT / — | ACCEPT / — | yes |
| `beneficiary_first_others_valid` | ACCEPT / — | ACCEPT / — | yes |
| `signatories_nonbytes_only` | REJECT / check | REJECT / check | yes |
| `signatories_nonbytes_before_match` | REJECT / check | REJECT / check | yes |
| `signatories_nonbytes_after_match` | REJECT / check | REJECT / check | yes |
| `signatories_short_hash_after_match` | REJECT / check | REJECT / check | yes |
| `signatories_long_hash_before_match` | REJECT / check | REJECT / check | yes |
| `signatories_wrong_kind` | REJECT / check | REJECT / check | yes |
| `lower_deadline_-2_closed` | REJECT / check | REJECT / check | yes |
| `lower_deadline_-2_open` | REJECT / check | REJECT / check | yes |
| `lower_deadline_-1_closed` | REJECT / check | REJECT / check | yes |
| `lower_deadline_-1_open` | ACCEPT / — | ACCEPT / — | yes |
| `lower_deadline_+0_closed` | ACCEPT / — | ACCEPT / — | yes |
| `lower_deadline_+0_open` | ACCEPT / — | ACCEPT / — | yes |
| `lower_deadline_+1_closed` | ACCEPT / — | ACCEPT / — | yes |
| `lower_deadline_+1_open` | ACCEPT / — | ACCEPT / — | yes |
| `lower_negative_infinity` | REJECT / check | REJECT / check | yes |
| `lower_positive_infinity` | REJECT / check | REJECT / check | yes |
| `lower_unknown_extended_tag` | REJECT / check | REJECT / check | yes |
| `lower_extended_wrong_kind` | REJECT / check | REJECT / check | yes |
| `lower_finite_empty` | REJECT / check | REJECT / check | yes |
| `lower_finite_extra` | REJECT / check | REJECT / check | yes |
| `lower_finite_nonint` | REJECT / check | REJECT / check | yes |
| `closure_wrong_tag` | REJECT / check | REJECT / check | yes |
| `closure_extra_field` | REJECT / check | REJECT / check | yes |
| `closure_wrong_kind` | REJECT / check | REJECT / check | yes |
| `interval_wrong_kind` | REJECT / check | REJECT / check | yes |
| `interval_wrong_tag` | REJECT / check | REJECT / check | yes |
| `interval_missing_upper` | REJECT / check | REJECT / check | yes |
| `interval_extra_field` | REJECT / check | REJECT / check | yes |
| `unread_upper_wrong_kind` | ACCEPT / — | ACCEPT / — | yes |
| `malformed_maybe_nothing` | REJECT / check | REJECT / check | yes |
| `malformed_maybe_nothing_extra` | REJECT / check | REJECT / check | yes |
| `malformed_maybe_tag_2` | REJECT / check | REJECT / check | yes |
| `malformed_maybe_just_extra` | REJECT / check | REJECT / check | yes |
| `malformed_maybe_just_empty` | REJECT / check | REJECT / check | yes |
| `malformed_maybe_integer` | REJECT / check | REJECT / check | yes |
| `malformed_datum_tag_1` | REJECT / check | REJECT / check | yes |
| `malformed_datum_extra_field` | REJECT / check | REJECT / check | yes |
| `malformed_datum_missing_field` | REJECT / check | REJECT / check | yes |
| `malformed_datum_integer` | REJECT / check | REJECT / check | yes |
| `malformed_reference_tag_1` | REJECT / check | REJECT / check | yes |
| `malformed_reference_extra_field` | REJECT / check | REJECT / check | yes |
| `malformed_reference_integer` | REJECT / check | REJECT / check | yes |
| `datum_beneficiary_nonbytes` | REJECT / check | REJECT / check | yes |
| `datum_beneficiary_short` | REJECT / check | REJECT / check | yes |
| `datum_deadline_nonint` | REJECT / check | REJECT / check | yes |
| `redeemer_bytes` | ACCEPT / — | ACCEPT / — | yes |
| `redeemer_list` | ACCEPT / — | ACCEPT / — | yes |
| `redeemer_map` | ACCEPT / — | ACCEPT / — | yes |
| `redeemer_constructor_empty` | ACCEPT / — | ACCEPT / — | yes |
| `redeemer_constructor_extra` | ACCEPT / — | ACCEPT / — | yes |
| `wrong_purpose_minting` | REJECT / check | REJECT / check | yes |
| `wrong_purpose_rewarding` | REJECT / check | REJECT / check | yes |
| `wrong_purpose_certifying` | REJECT / check | REJECT / check | yes |
| `wrong_purpose_voting` | REJECT / check | REJECT / check | yes |
| `wrong_purpose_proposing` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_0` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_1` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_2` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_3` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_4` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_5` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_6` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_7` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_8` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_9` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_10` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_11` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_12` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_13` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_14` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_15` | REJECT / check | REJECT / check | yes |
| `txinfo_field_count_16` | ACCEPT / — | ACCEPT / — | yes |
| `txinfo_field_count_17` | REJECT / check | REJECT / check | yes |
| `context_wrong_kind` | REJECT / check | REJECT / check | yes |
| `context_wrong_tag` | REJECT / check | REJECT / check | yes |
| `context_missing_field` | REJECT / check | REJECT / check | yes |
| `context_extra_field` | REJECT / check | REJECT / check | yes |
| `scriptinfo_missing_field` | REJECT / check | REJECT / check | yes |
| `scriptinfo_extra_field` | REJECT / check | REJECT / check | yes |
| `unchecked-empty-signatories` | REJECT / check | REJECT / check | yes |
| `unchecked-early-reject-short-txinfo` | REJECT / check | REJECT / evaluator | **NO** |
| `unchecked-branch-accept-short-txinfo` | ACCEPT / — | REJECT / evaluator | **NO** |

The equal verdict/kind for `unchecked-empty-signatories` still conceals
the **14 → 21** tail-call increase in F1.

| Supplied changed locked matrix | Rows | Accept | Reject / check | Differences from PasCard |
|---|---:|---:|---:|---:|
| `locked-fc01-pascard` | 118 | 48 | 70 | reference |
| `locked-fc01-cabol` | 118 | 48 | 70 | 0 |
| `locked-fc01-cardalog` | 118 | 48 | 70 | 0 |
| `locked-fc01-karda` | 118 | 48 | 70 | 0 |
| `locked-fc01-adabasic` | 118 | 48 | 70 | 0 |

`guard.py equal` on the supplied changed matrix exits **0**: all five matrices
stay one. `guard.py compare` on supplied baseline/changed matrices also exits
**0**, with `[]` differences. These check the supplied complete matrix
documents; the full matrix was not rebuilt or rerun.
The independent 84-pair run uses the exact frozen UPLC bytes in those matrices.
Supplied mutation rows `root.2.0.0:wrong_kind` and `root.2.0.1:wrong_kind`
explicitly reject unread reference fields in all five cases.
Evidence: [guard-equal.stdout](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/guard-equal.stdout), [guard-equal.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/guard-equal.json),
[guard-compare.stdout](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/guard-compare.stdout), [guard-compare.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/guard-compare.json).

What I checked

- Read applicable agent instructions, the experiment order, rejudge-log line
  7, both versions of the changed lowering, check-policy behavior and focused
  tests, and the frozen fixture. Reviewed continuation scopes, proof-to-alias
  indices, fallback projections, full membership scanning, and unread record
  checks. A delegated read-only Codex source pass corroborated F1 and the
  seven-site accounting; the named reviewer verified concrete behavior.
- Used existing binaries only. Full paths, SHA-256 pins, and artifact parity:
  [provenance.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/provenance.json). Baseline compiler:
  `c65807740af625ea90e1781be96992d30355f37e1019d1e03f989793b2831ea8`;
  changed compiler:
  `6038aaed5bf1b7b15ec37af965374c19cf751c678fadbcb9353975c8e3724440`.
  Every verdict uses the full fixed evaluator path
  `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
- Exact orchestration commands:

  ```sh
  direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/run_review.py
  direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/run_trace_checks.py
  direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/run_trace_checks.py --branch-only
  ```

  `run_review.py` exits **0**. The trace run completed all 84 pairs with zero
  non-tail sequence/value mismatches and zero CPU increases, then its extra
  IF sample needed a required semicolon and trailing ACCEPT; those compiler
  failures were experiment errors, not verdicts. After correcting the sample,
  the branch-only run exits **0**, reusing unchanged trace evidence. The corrected script
  contains the full rerunnable path. All subprocesses have explicit timeouts.
  Complete tool argv, return codes and stdout/stderr are retained alongside
  the probe scripts.
- `attribute.py` and `reuse.py` receive `--context vesting_claim` and
  `--tracer /Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/default/src/tools/cost_trace/cost_trace_main.exe`.
  Attribution receives the fixed `--pluc` path. `guard.py equal` names all
  five `locked-fc01-*` cases with PasCard as reference; `guard.py compare`
  uses the supplied baseline and changed matrix files. Their exact invocations
  are in [guard-equal.command.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/guard-equal.command.json) and
  [guard-compare.command.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/guard-compare.command.json).
- Ran **84** checked baseline/candidate evaluator pairs and their trace pairs,
  plus three unchecked differential examples. Direct verdict probes use
  `evaluate_arg` with a 30-second bound. Fixed-evaluator outcomes establish
  verdict/kind; the OCaml tracer supplies instrumentation evidence.
  Custom source, arguments, outputs and logs remain in the designated probes
  directory. No optimized UPLC was synthesized by patching an artifact.
- Read controller `ctl-verify-keep7` attribution/reuse data and reproduced the
  accepting totals. No new optimization was attempted.
- Ran `python3 -B /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-pascard-vesting-probes/align_removed_tails.py`: exit **0**, all candidate
  canonical calls align after removing only 21 baseline tails, each preceded
  by an explicit same-value null test.
- No dune, lake, Lean, build, commit, push, fixture edit, or product edit.
  Only this dossier and designated probe files were written. `direnv` used
  the cached shell; sandbox-denied cache-touch warnings were retained while
  the required tools completed. This review is bounded to the diff; finite
  probes do not certify all source programs or all malformed Data.
