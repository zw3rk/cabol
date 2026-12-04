verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 2 (NARROW), 2026-10-17. Identity assigned by the
user on 2026-10-13. Implementer: muse, after grok's credits ran out.
Scope: exactly `git diff 46ba3fbea..efb008a7f9a68dcf304f02326e18ae7c4aa21076`
on `family/guard-flags`: the eleven specified fix commits and the USAGE
update. Accepted round-1 points are not reopened.

Findings

F2 — High, still open: CardaLog loses a recoverable failure in the caller's
continuation after a helper with alternatives. The original two-entry-clause
reproducer is fixed, but the required preservation of clause selection is
not complete.

In `src/cardalog/locked_lower.ml:691`, the fix marks a nonfinal helper
disjunct `terminal = false`. It still passes the same `k` into that
disjunct at line 693. That continuation closes over the caller's scope in
`lower_goals` at line 481. Subsequent goals therefore lower with the outer
`terminal = true`, even while their failure can select another solution of
the helper. `src/cardalog/locked_lower_common.ml:354` then removes their
kind guards, replacing a recoverable false with a script-wide builtin fault.

The public-CLI reproducer is `P/nested/probe.clog`, with its sibling schema
`P/nested/candidate_data.clog`. Its relevant logic is:

```prolog
pick(A, _B, A).
pick(_A, B, B).
valid(vesting_datum(_Beneficiary, Deadline)) :- Deadline >= 0.
claim(script_context(_TxInfo, _Redeemer,
                     spending_script(_Ref, just(pair(A, B))))) :-
    pick(A, B, X), valid(X).
```

The supplied accepting context is changed only to put a pair of user datums
inside Just. A is a valid vesting datum. B has a bytes deadline, or is
`I 9`. Under the existing clause order, B is tried first. The checked
program fails `valid(B)`, tries A, and accepts. Fault-guards off aborts in
`valid(B)` and never tries A.

| Build/profile | Bytes deadline in B | Integer datum B |
| --- | --- | --- |
| Base checked | accept | accept |
| HEAD checked | accept | accept |
| HEAD fault-guards off | reject/evaluator | reject/evaluator |
| HEAD ledger-context off | accept | accept |
| HEAD purpose off | accept | accept |
| HEAD all three off | reject/evaluator | reject/evaluator |

Every row reproduces at `-O LEVEL` 0, 1, 2, and 3. Base and HEAD checked
UPLC are byte-identical at every level. The bytes case exits 6 with:
`Type mismatch: unIData((B #626164)) failed: expected I (integer), got major type 2 (bytestring)`.
Both-valid pairs accept in every profile; both-invalid pairs reject; a
wrong constructor tag in B still falls through and accepts. These controls
exclude an unconditional fallback or a setup failure. Evidence:
`P/nested-contexts.json`, `P/nested-results.json`, `P/nested-levels.json`,
and `P/nested-*.compile.json`, with the emitted UPLC beside them.

Exact required change list:

1. Complete F2's failure classification across the continuation of a
   recoverable helper/alternative. Carry the branch's failure behavior into
   subsequent goals, or conservatively retain the affected kind tests.
   Changing the scope used only for a helper's own head/body is insufficient.
   Preserve clause order, shared fresh-name supply, and checked output.
2. Add evaluator regressions for the nested `pick(A, B, X), valid(X)` case
   above, covering a wrong-kind scalar and wrong-kind datum. Require the
   checked acceptance to remain with each class individually off and all
   classes off. Keep accepting and rejecting controls. The current
   `test/cardalog/test_guard_flags_eval.ml` exercises two entry clauses and
   does not cover this continuation case.

No additional changes are required for F1 or F3–F11 on the evidence below.
This is the remaining part of F2's original required change, not a new
language contract or a request to change historical clause order.

What I checked

P is the fresh round-2 evidence directory:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/guard-flags-probes/r2/`.
Round-1 files in its parent were preserved. Compilers came from the supplied
`takeover/bin-guard-flags-r2/`; base compilers came from
`takeover/grok/guard-flags/bin-base/`. `P/provenance.json` records SHA-256
values. Every evaluator invocation used the full path
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
For blueprint encoding inside the compiler, PATH was prefixed with that
same binary's directory. All subprocesses had finite timeouts.

Read the round-1 dossier, implementer report and relevant re-run evidence,
and the specified diff, including lowerers, parsers, route diagnostics,
artifact plumbing, API pins, new tests, Makefile, and USAGE.

| Finding | Independent result and evidence in P |
| --- | --- |
| F1 | Fixed. Unused and partly read deadline programs accept valid data and reject a bytes deadline with fault-guards on or off at levels 0–3. The partial read is behind an accepting short-circuit OR. Checked rejects/check becomes unchecked reject/evaluator, preserving verdict. `F1-expanded.json`, `karda-partly-read.karda`, and `findings-reproduced.json`. |
| F2 | Original entry-clause probe fixed: valid, wrong-kind scalar, datum, and Maybe inputs accept with checked, each class off, and all off. `F2-entry.json`. Nested continuation remains broken as detailed above. |
| F3 | Fixed. PasCard and AdaBasic reject readable spending payloads retagged 0, 2, 3, 4, 5, or 99 with only ledger-context off; purpose off accepts those same payloads. The five-language core also retains purpose with ledger-context alone off. `F3-expanded.json`, `core-results.json`. |
| F4 | Fixed. User requires with all six reserved-looking purpose messages reject/check with checked, purpose off, and all off. `F4-expanded.json`. Origin is carried in `CRequire`; suppression requires the trusted adapter origin. |
| F5 | Fixed for the requested user modules. User types named `TxInfo` and `SpendingScript` accept valid data and reject tag 99, missing fields, and a bytes deadline in checked and every off profile. `F5-expanded.json`. Read the trusted-library and ledger-value provenance restrictions; sibling adapters are untrusted. |
| F6 | Fixed. Unspaced, spaced, and multiline Karda headers emit identical fault-guards-off UPLC and one located warning. The multiline source's actual CLI map and blueprint both record `["fault-guards"]`. `F6-expanded.json`, `F6-public.map`, `F6-public.bp`. |
| F7 | Fixed. `{$NOPE ON}` fails at file:1:1 and lists all three switches. Each known ON switch preserves default UPLC. `F7-expanded.json`. |
| F8 | Fixed on the supported locked product route. Actual `compile FILE -o OUT --source-map --blueprint FILE` emits a nonempty compiled validator and matching map/blueprint policy. Checked default, purpose off, source suppression with a CLI partial override, and `--checked=all` all pass and evaluate to unit. An unchecked alternative route still refuses with CLOG-E2840 and emits no blueprint. `F8-expanded.json`, `F8-*.bp`, and command JSON. |
| F9 | Fixed. CABOL Midnight, PasCard canonical, and Karda canonical refuse each of the three classes separately, from both CLI and source origins. Each error is located and retains its language diagnostic code, route, class, and exactly one class warning. `F9-expanded.json` and the 18 command records. |
| F10 | Fixed. Fresh real matrices with fault-guards alone off and all three off each have 27 identical user-Data rows across all five languages. Both original missing-field rows now reject/check in CABOL and the other four. `F10-expanded.json`, `F10-user-*.command.json`, and `matrix-{fault-guards,all}.json`. Existing guard equality assertions remain unchanged. |
| F11 | The seven requested pin inputs match. AdaBasic :0/:1/:8 share an exact installed inventory/digest check, independently reproduced for every pinned .mli. FL-W2 :8 retains its inventory/digests and admits only the declared additive values. OX-H11 :1's existing strip pipeline produces the new exact tooling and locked-surface digests. PC03 :0's actual installed CMI CRCs match via read-only `ocamlobjinfo`. OX-E10 :0's complete compile_source annotation matches the public signature, including `?check_policy`. Source and installed interface bytes agree. The diff changes pin values, the explicit additive allowlist, and the client annotation; it removes no assertion or rejection check. `F11-pin-checks.json`, `F11-*-ocamlobjinfo.txt`. |

Default identity and context regression checks:

- All five locked fixtures compile to byte-identical base/HEAD default
  UPLC. Hashes and results are in `P/core-summary.json` and the actual
  `*-base.uplc` / `*-default.uplc` files.
- Re-ran the 184 round-1 contexts per language, extended to every profile
  for every context: base, fault-guards, ledger-context, purpose, and all
  off. There are zero evaluator/setup errors. Fault-guards alone has zero
  verdict flips against base in 920 comparisons.
- Compared all 184 contexts across five languages and four off profiles
  against preserved round-1 UPLC/results: 3,680 comparisons, zero new
  reject-to-accept flips in any profile. Missing round-1 cells were freshly
  evaluated with the fixed evaluator. The only verdict changes are the six
  wrong-purpose tags now rejecting in each of PasCard and AdaBasic with
  ledger-context off. `P/round1-comparison.json`, `round1-evals-*.json`.
  The permitted ledger/purpose suppressions are not described as zero
  checked-versus-unchecked flips.
- Re-ran the real five-language guard matrices: 118 rows per case per
  profile. All five matrix commands exit 0. Default equality exits 0.
  Ledger-context, purpose, and all-off equality under the unchecked profile
  exit 0; all four checked-versus-off comparisons exit 0 with empty flip
  lists. Fault-only cross-language equality exits 1 on the previously
  recorded ledger rejection-kind differences; this is not reported as
  passing equality. Its independent user-row equality exits 0. Command
  statuses/stdout/stderr are preserved in `P/{matrix,equal,compare}-*.command.json`.

Reproduction commands, run from the worktree root:

```sh
review_probe_dir='/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/guard-flags-probes/r2'
PYTHONDONTWRITEBYTECODE=1 timeout 900 python3 -B "$review_probe_dir/review_probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -B "$review_probe_dir/repro_findings.py"
PYTHONDONTWRITEBYTECODE=1 timeout 900 python3 -B "$review_probe_dir/guard_matrix.py"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$review_probe_dir/narrow_checks.py"
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 -B "$review_probe_dir/api_pin_checks.py"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$review_probe_dir/compare_round1.py"
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -B "$review_probe_dir/cardalog_nested_probe.py"
```

All seven driver commands exit 0. The nested driver deliberately asserts
and records the failing compiler behavior; its exit 0 is successful
reproduction, not a passing conformance result. The narrowed seam checks
replace obsolete/malformed round-1 experimental invocations and exercise
F6–F10 directly. `git diff --check 46ba3fbea..HEAD` also passes.

Limits: no dune, lake, build, full-suite run, commit, or push. Did not
recompile or rerun OCaml installed-client executables; independently checked
their pin inputs and unchanged assertions, and read the implementer's
passing re-run logs. No all-program proof is claimed. Only this dossier
and probe files were written. The round-1 dossier and implementation were
left unchanged.
