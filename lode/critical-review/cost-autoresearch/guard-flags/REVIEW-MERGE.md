verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent narrow merge review, 2026-10-17. Identity assigned by the user
on 2026-10-13; merge author: muse. Reviewed merge `5e2a97dfb` and follow-up
`bcb57a29a`, combining accepted guard-flags parent `bb0525390` with
integration `9f8841658`. This does not reopen either lane's standalone review.
Read the controller's `eq/guard-flags-merge-order.txt`, the earlier dossiers,
the combined diff, both parents' relevant code, the follow-up, and the
implementer's report, register proposal and evidence.

Findings

M1 — High: entry terminality still follows the old reverse source order.
`src/cardalog/locked_lower.ml:891` marks `idx = 0` terminal, while the merged
assembly at line 911 now executes entries in source order. The first entry
can miss into a later entry, so its kind checks cannot become builtin faults.
The adjacent comment still describes the guard parent’s old order.

`P/entry-data-first/probe.clog` puts the datum-dependent vesting clause first
and the validity-only alternative second. A bytes deadline, integer datum,
or integer Maybe wrapper accepts with checked, ledger-context off, and
purpose off. With fault-guards off or all classes off, each instead rejects
with an evaluator fault, at O0–O3: 24 wrong verdicts. For the bytes deadline,
the diagnostic is `Type mismatch: unIData((B #646561646c696e65)) failed:
expected I (integer), got major type 2 (bytestring)`. Valid input accepts
everywhere; when both clauses miss, every profile rejects. Evidence:
`P/entry-data-first-results.json`, `P/entry-data-first-differences.json`,
the Data arguments and emitted UPLC beside them. The preserved original F2
probe has its validity-only entry first, so after the source-order merge it
accepts before reaching the datum read; its passing result misses this seam.

M2 — High: safe user-data folds/counts now enter Bool-only check suppression.
Integration's safe `(Fold _ | Count _) when user_data` path joins the Bool
arm at `src/cardalog/locked_lower_common.ml:761`. The merged call to
`constr_skips` at line 775 does not pass the mode. Its line 708 tests the
outer terminal cell directly, despite its comment saying it runs only in
Bool mode. It consequently removes a constructor kind check whose miss
means a zero count or sum, or successful negation.

The exact `test_user_data.ml` parcel schema and reader, with the single entry
`count(read_parcel(D, V), N), N <= 0`, accept integer datum `I 42` and bytes
datum in checked, ledger-context off and purpose off. Fault-guards off and
all off instead fault in `unConstrData`. The same occurs for a zero sum and
ground `not(read_parcel(D, 7))`, at O0–O3: 16 wrong verdicts per mode.
Short records and wrong scalar fields still miss safely; a valid parcel
produces the opposite, rejecting control. This is independent of M1:
there is only one entry, so it legitimately has terminal Bool failure.
Evidence: `P/fold-mode-{count,sum,not}/probe.clog`, their schemas, contexts,
`*-results.json`, and `P/fold-modes-summary.json`. Related map/list/parcel
fallback failures are recorded in `P/user-data-summary.json`.

M3 — Medium: the follow-up also restores the owned closure empty-field
check when ledger-context is off.
`src/cardalog/locked_lower.ml:482` and line 504 emit and enforce `nullList`
unconditionally. The controller required dropping that shape check for the
owned closure Bool with ledger-context off, while keeping its tag tests.
The register's general ledger-context definition includes the validity
range and its closure Bool; its CardaLog DON'T example specifically keeps
an unknown tag from becoming a closed bound. That exception does not require
an empty-field shape check on a recognized tag.

`P/closure-outvar-positive/probe.clog` calls
`tx_validity_start(Tx, From), From >= 1000`. Its finite lower instant is 2000.
Both `Constr 0 []` and `Constr 1 []` accept. Adding a field to either still
rejects/check with ledger-context off and all off at O0 and O3, instead of
dropping the owned closure's empty-field check: eight policy failures.
The generated shared-fork path retains exactly that check. Evidence:
`P/closure-outvar-positive-results.json`, `P/closure-outvar-policy.json`, and
the emitted UPLC. The paired fallback probe demonstrates that an off-profile
fork miss can select the next entry, rather than being the fatal closure
error (`P/closure-outvar-fallback-results.json`).

Exact required change list

1. In entry assembly, give terminality only to the last entry in source
   order; earlier entries and their continuations remain recoverable.
   Correct the obsolete order comment. Preserve integration's source order
   and checked UPLC. Add evaluator regressions with the datum-dependent entry
   first and a genuinely useful later alternative, using M1's three malformed
   inputs and accepting/rejecting controls across profiles and O0–O3.
2. Keep the safe user-data Fold/Count constructor path out of Bool-only
   `constr_skips` suppression. Its wrong-kind and short-record failures must
   retain the mode's ordinary miss under every class. Add policy-enabled
   regressions for the single-entry parcel zero-count, zero-sum and ground
   negation cases above. Fixing entry order alone does not fix this path.
3. Keep the original owned-closure indicator separately from policy-enabled
   fatality in `branch_zero_ctor`. Omit its empty-field check only for that
   owned closure with ledger-context off. Preserve the field check before
   tag selection with ledger-context on, and preserve the check for ordinary
   user forks. Keep closure tag selection and the required unknown-tag miss.
   Add recognized-tag/nonempty-field regressions for on/off profiles, plus
   the locked `Constr 2 []` rejection control. Preserve checked byte identity.

What I checked

P is the independent evidence directory:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/guard-flags-merge-probes/`.
A is the implementer's `takeover/muse/guard-flags-merge/` directory.
Used the supplied `takeover/bin-guard-flags-merge/` compilers, whose bytes
match this worktree's installed compilers. `P/provenance.json` records their
SHA-256 values. Every evaluation used the full path
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
All subprocesses had finite wall-clock limits.

- Default output: independently compiled all five locked fixtures and
  `examples/cardalog/shared_valid_from.clog`, FC05 CardaLog `claim.clog`, and
  FC06 CardaLog `refund.clog`. All eight match the successful output sizes
  recorded in A's identity run. All five locked outputs are byte-identical
  to A's saved merged defaults. For CardaLog, AdaBasic and PasCard, surviving
  saved integration UPLC also permits direct byte comparison, and all three
  match. The original F2 source also compiles byte-identically to A's
  preserved integration UPLC (`P/original-F2-identity.json`).
  No qualified integration binary was available: A removed its scratch
  build, and the main integration checkout's existing binaries have stale
  copied build sources and mismatching outputs. That attempted comparison
  was excluded, not reported as a compiler regression. For CABOL, Karda and
  the three extra CardaLog sources, A did not retain per-source integration
  UPLC; their integration byte-identity claim remains dependent on A's
  recorded comparison. A's actual count is **67 byte-identical successes
  and 16 same-status failures**, not 83 successful UPLC comparisons.
  `P/identity-saved.json` makes these evidence levels explicit.
- Re-ran all 184 preserved CardaLog contexts against checked, each class
  off, all off, and A's saved integration fixture UPLC: 1,104 evaluations.
  Default UPLC matches the saved integration bytes. Every verdict/kind
  matches A's merged results; no evaluator/setup errors. No new
  reject-to-accept changes appear in this corpus. The previously accepted
  checked-versus-off ledger/purpose changes remain: 14 ledger-only, six
  purpose-only, 20 all-off. Fault-only has zero verdict changes.
  `P/core-results.json`, `P/core-summary.json`.
- Re-ran the six nested pick/valid contexts at O0–O3, with all five candidate
  profiles and A's saved integration programs: 144 evaluations. Checked UPLC
  matches integration at each level. All expected verdicts hold, including
  wrong-kind scalar/datum fallback, both-valid acceptance and both-invalid
  rejection; every verdict/kind matches A. `P/nested-results.json` and
  `P/nested-summary.json`.
- Re-ran the five `order_safe` source programs through the CLI under all
  five profiles at O0/O3; all 150 verdicts hold. Reproduced the `user_data`
  scalar, output-datum, map, list and parcel cases with policies. Scalar and
  output-datum cases pass; M1/M2 expose the remaining fallback and aggregate
  failures. Initial exploratory parcel fixtures incorrectly labeled an
  integer field as wrong-kind; those fixtures were corrected to bytes and
  their four cases re-evaluated. The final summary uses the corrected data.
- Both optionals survive `decode_constr`, both are passed at `P_constr`, and
  safe user-data provenance survives the merge. The mode interaction is M2.
  The helper disjunct wrappers retain `~owned_reader` and continuation
  terminality. The original nested probe passes; entry terminality is M1.
- The six closure-rest lower/upper positive, fallback and negated sources
  retain checked fatal behavior at O0/O3 under checked, purpose off and
  fault-guards off: wrong kind, recognized tags carrying fields, and unknown
  tags reject; valid open/closed endpoint controls behave correctly. Read the
  boolean kind test before unwrap and the empty-field check before tag
  selection. Additional output-variable probes exercise the shared fork and
  show the permitted kind/unknown-tag suppression with ledger-context off;
  its retained empty-field check is M3. The locked fixture's `Constr 2 []`
  is reject/check in every profile, including saved integration. The owned
  `decode_closure_endpoint` path is flag-independent. **That unknown-tag
  behavior is consistent with the reviewed CardaLog DON'T line and is not
  a finding.** No endpoint-reader policy redesign is requested.
- Independently re-derived all 26 AdaBasic installed `.mli` digests and the
  complete inventory; source and installed bytes match. The merged
  `syntax_ast.mli` digest is exactly `0fe6b0139e43a83c69f9a0e09103b39a`.
  Read the pin diff and unchanged exact-inventory/digest assertions: no
  assertion is loosened. Did not execute installed-client compilation.
- `test/cardalog/dune` has exactly the union of both parents' registrations:
  73 guard-parent tests, 74 integration-parent tests, 77 merged tests; no
  missing or extra names. `P/pins-tests.json`.

Reproduction commands from the worktree root (P as defined above):

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$P/review_merge.py" identity core nested pins
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 -B "$P/review_merge.py" saved_f2
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$P/interactions.py" entry_order order_safe closure user_data
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 -B "$P/interactions.py" fold_modes
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -B "$P/interactions.py" closure_shared closure_shared_positive closure_policy
```

The first two driver runs completed with exit 0; their JSON records compiler
failures rather than treating driver success as conformance. The count/sum
run completed those probes before an exploratory unground negation source
was refused (CLOG-E3009). It was corrected to `not(read_parcel(D, 7))` and
rerun with `interactions.py fold_not` (exit 0); all three modes' final results
are retained. `saved_f2`, `closure_shared`, `closure_shared_positive`, `closure_policy`,
and the parcel fixture correction run completed with exit 0.
`git diff --check 9f8841658 bcb57a29a -- src/cardalog test/cardalog/dune test/adabasic/test_adabasic_installed_api.ml`
also passes.

No dune, lake, compiler build, full-suite run, commit, push, or implementation
edit. Only this dossier and independent probe files were written. The accepted
lane dossiers and the implementer's evidence remain unchanged.
