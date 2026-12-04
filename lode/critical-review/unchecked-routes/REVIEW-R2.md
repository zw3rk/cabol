Reviewer: codex gpt-6-astra, lane 78 review r2 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11 UTC

Verdict: REVISE

Reviewed `f5792884b..da2c9cfdd` on `family/unchecked-routes-20261112`, against BASE `af229f683`. B1's fixed-port refusals and B2's structural-guard suppression work in the tested public routes. No checked UPLC/map regression or new acceptance of invalid user data was found. One blocker remains: the shared change alters the already-honouring locked route, contrary to the explicit round-2 compatibility instruction.

Notation: `W=/Users/angerman/Projects/zw3rk/cabol-unchecked`; `T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover`; `R=$T/unchecked/review-r2`; `H=$W/_build/install/default/bin`; `B=$T/datagroup/r3/base-wt/_build/install/default/bin`; `P=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. Evidence names below are relative to R. Source lines refer to HEAD.

## BLOCKING findings

### B3 — The shared gate changes the already-honouring locked route at -O1

**This is a compatibility/scope violation, not an observed accept/reject security regression.** Ruling 18 permits these check-to-fault transitions in isolation. It does not override the additional order to preserve routes that already honoured the flag. The round-2 order explicitly says:

> If honouring it in the shared gate would change any route that already honours or refuses the flag, refuse instead on the affected route and say why.

The new `not fault_guards` alternatives at `src/cardalog/purpose_shape_gate.ml:281` and `:330` apply to every caller. The locked caller passes its effective policy at `src/cardalog/locked_lower.ml:1218–1220`; it has no compatibility distinction. Thus the newly suppressed guards also disappear on locked programs, although this route already honoured `fault-guards` at -O1 before this lane.

Minimal public-route reproducer:

```sh
"$B/cardalog" compile "$W/test/family/locked_fc01/family_vesting_claim.clog" \
  -O 1 --unchecked=fault-guards -o "$R/base.uplc"
"$H/cardalog" compile "$W/test/family/locked_fc01/family_vesting_claim.clog" \
  -O 1 --unchecked=fault-guards -o "$R/head.uplc"
"$P" --arg '(con data (I 0))' "$R/base.uplc"
"$P" --arg '(con data (I 0))' "$R/head.uplc"
```

Both compilers exit 0. Both evaluations reject with exit 6, but:

| Configuration | BASE | HEAD |
|---|---|---|
| -O1, fault-guards off | 247,997 text bytes; `Evaluation error: Encountered error term` | 180,071 text bytes; `Type mismatch: unConstrData() failed: empty Data` |
| -O1, checked control | 244,939 bytes; named rejection | Identical bytes; named rejection |
| Default, checked or fault-guards off | 36,220 bytes; builtin fault | Identical bytes; builtin fault |

The principal value battery independently reproduces **35 additional named-check → evaluator-fault moves** on locked -O1, **zero verdict flips**. All 35 are among the 68 ledger-shape mutations; the battery also includes valid, unsigned, datum/redeemer and unused-TxInfo-field controls. Default behavior is unchanged. Evidence: `minimal.json`, `values.json`, `summary.json`, `value-compiles.json`; actual artifacts are under `values/`.

Calling this “more complete honouring” accurately describes its semantics, but does not satisfy the explicit preservation requirement. Preserve the existing locked behavior while resolving the previously ignored routes, follow the order's refusal alternative where necessary, or obtain an explicit change to that requirement. The author's report discloses the change; disclosure and zero verdict flips alone do not authorize it.

## Nonblocking notes

1. **Document the implicit Spending head explicitly.** The author’s 20-program ports battery omitted `try_user_head_always_accept_exact` (`family_ports.ml:3948`). I probed its fact, query and `always_accept` rule forms. They use the same policy-aware gate, with implicit Spending, and are sound under the tested classes. `USAGE.md:261–263` describes the typed path using an explicit `purpose(...)` fact; add that the plain nullary head also belongs to this path. This is a documentation/completeness clarification, not another ignored-flag defect.
2. **The new dispatch tests do not pin fault kind.** The additions in `test/cardalog/test_fc05_fc06_family.ml:588–664` assert different UPLC, valid acceptance and continued rejection, but the malformed outer-tag case still hits a retained tag check. Their Boolean rejection assertions do not establish check-to-builtin-fault behavior. The purpose-gate matrix and this review’s pinned-pluc probes supply that evidence; a direct non-Constr/short-list kind assertion would better protect dispatch plumbing.

## What I verified

### 1. B1: dispatcher census, refusals, ownership and checked artifacts

I enumerated the dispatcher itself (`family_ports.ml:3926–3982`). Its successful candidates are **15 wrapped fixed ports**, **two nullary-head ports**, and **two dispatch ports**. The final two candidates are refusal-only. The fixed ports are:

| Dispatcher port | Probe source (relative to W unless otherwise marked) | LC / FG at default and -O1 |
|---|---|---|
| `Constr_redeemer_head.try_compile_with` | `T/unchecked/review-r1/constr.clog` | Refuse / refuse |
| `try_bound_hex_pkh_policy` | `test/cardalog/fixtures/fc01_claim_bound.clog` and `fc02_bound.clog` | Refuse / refuse |
| `try_signer_count_exact` | `examples/cardalog/shared_signer_count.clog` | Refuse / refuse |
| `try_signer_validity_exact` | `T/unchecked/r2/ports/signer_validity.clog` | Refuse / refuse |
| `try_signer_paid_exact` | `T/unchecked/r2/ports/signer_paid.clog` | Refuse / refuse |
| `try_signer_only_exact` | `T/unchecked/r2/ports/signer_only.clog` | Refuse / refuse |
| `try_paid_sum_exact` | `examples/cardalog/shared_paid_to.clog` | Refuse / refuse |
| `try_validity_only_exact` | `examples/cardalog/shared_valid_from.clog` | Refuse / refuse |
| `try_mints_exactly_one_exact` | `T/unchecked/review-r1/mint.clog` | Refuse / refuse |
| `try_sha256_signer_exact` | `T/unchecked/r2/ports/sha256_signer.clog` | Refuse / refuse |
| `try_fc05_claim_exact` | `examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog` | Refuse / refuse |
| `try_fc05_cancel_exact` | Sibling `cancel.clog` | Refuse / refuse |
| `try_custodian_cancel_exact` | `T/unchecked/r2/ports/custodian_cancel.clog` | Refuse / refuse |
| `try_fc06_claim_exact` | `examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog` | Refuse / refuse |
| `try_fc06_refund_exact` | Sibling `refund.clog` | Refuse / refuse |

The 16 fixed-port programs give **64 LC/FG cells**. BASE succeeds in all; HEAD refuses all with **located CLOG-E2840, `route typed refuses`**, and writes no artifacts. All checked twins succeed. Purpose remains refused. A leading-whitespace source directive is located at its actual `2:3`, at both levels (`source-origin.clog`, `ports.json`).

The unwrapped successful candidates are `try_user_head_purpose_always_accept_exact`, `try_user_head_always_accept_exact`, `Fc06_dispatch_family.try_compile_with`, and `Fc05_dispatch_family.try_compile_with`. They honour LC and FG; the nullary paths have a legitimate FG no-op at default because D2 already removed these guards. They still refuse purpose. I added these omitted plain-head forms:

```prolog
pred go() is semidet.
go.
```

Also `?- go.` in place of the fact, and `go :- always_accept.` with the appropriate declaration. Public compilation and 54 pinned-pluc probes confirm valid acceptance, wrong-purpose rejection, LC-off payload suppression and FG-off continued rejection. Evidence: `plain-*.clog`, `plain-head-values.json`.

**Ownership is preserved.** `or_refuse_fixed` (`family_ports.ml:3909–3916`) maps `None` to `None` and preserves every `Some` position in the unchanged `first_some` order. It cannot turn an earlier miss into a claim or expose a later winner. It can replace an already-owned error as well as success, but does not steal a program formerly owned by another candidate. The helper-DAG retry runs the same wrapped dispatcher (`:3996–4001`). I added a two-rule helper-to-mint program (`helper-mint.clog`): checked succeeds and both classes refuse at both levels. Dispatch and nullary examples still compile with their supported suppressions. No fallback silently ignored a flag in these probes.

**All 48 successful no-flag/no-source-suppression UPLC twins and all 48 maps match BASE literally**, using identical source/output paths for both compiler revisions. This covers the author's 20 programs at two levels plus the three plain-head forms and helper fallback. The source-directive program is intentionally excluded from this checked count. Evidence: `ports_probe.py`, `ports.json`. This is measured coverage plus inspection of the unchanged all-on branch, not a claim to exhaust every source program.

### 2. B2: exact guard removal and value-level behavior

`purpose_shape_gate.ml:191` reads FG. Only `with_pair`'s kind test before `PUnConstrData` (`:281`) and the per-step null tests before `PHeadList`/`PTailList` (`:330`) acquire an FG-off condition. The following builtins still execute. `expect_kind` remains controlled by LC/field-kinds, tag tests stay, and the terminal surplus test at `:325–329` stays. No datum/redeemer reader, signature-membership predicate, clause-selection test or user predicate is removed by this diff. TxInfo remains envelope-only.

`value_probe.py` ran **3,996 pinned-pluc evaluations**: FC05, FC06 and locked programs at default/-O1, checked/FG-off/LC-off, BASE/HEAD; plus six typed purpose-gated heads with the 36-cell vectors at both levels, checked and FG-off, BASE/HEAD.

- FC05 and FC06 FG-off each move **35 rows** from check to evaluator fault at **each level**, with **zero verdict flips** versus checked HEAD. The `(I 0)` minimal probe moves from the error term to `unConstrData` failure. Valid claim/cancel/refund inputs retain acceptance. Unsigned, underpaid, early, wrong-signer, wrong-preimage and invalid-refund controls retain rejection; datum/redeemer mutations retain their verdicts.
- Typed heads retain valid acceptance and wrong-purpose rejection. At -O1 their structural faults move as intended; default already has these faults through D2. At both levels the 36 FG-off outcomes are **6 Accept, 21 Check, 9 Evaluator**. No malformed vector accepts. Surplus/tag checks and payload kinds without a following faulting builtin still reject by named check.
- Mutating the unused TxInfo fee slot to each Data kind preserves valid acceptance. No per-field TxInfo law was imposed.
- Dispatch LC-off UPLC hashes still equal the four r1 HEAD artifacts. Its r1 changes have not been accidentally broadened by B2.

Additional evidence: `minimal.json` (24 direct evaluations), `summary.json`, `value-compiles.json`.

### 3. Locked-route risk

B3 answers this separately from B2's local semantic correctness: **violation of the explicit compatibility order**. The checked locked output **and map are byte-identical to BASE at both levels**. Default FG-off is unchanged; only -O1 FG-off changes in this comparison. No security bypass was demonstrated.

### 4. Test changes

The rewritten `test_fault_off` (`test_purpose_shape_gate.ml:371–397`) retains all 36 cells and exact outcome equality. It changes nine former `Reject_check` expectations to exact `Reject_evaluator`; the other 21 rejections stay exact checks and the six valid cases stay Accept. Literally, the old test would fail on those new rejection kinds; **no former rejecting cell now permits transaction acceptance**, and it does not accept either rejection kind indiscriminately. These changes are justified for the newly honoured typed path and do not authorize B3's locked-route change.

`test_check_policy.ml` adds checked-success and exact-refusal assertions; it removes no old assertions. `test_fc05_fc06_family.ml` adds tests and removes no old assertions. Its new malformed controls are weaker evidence for rejection *kind* than the gate matrix (nonblocking note 2), but no existing assertion was weakened.

### 5. USAGE.md

The rewritten classifications agree with the measured fixed-port refusals, dispatch honours, locked/default-D2 distinction and public `compile --source` refusal. I independently reran all three classes on AdaBasic `contract compile` and CardaLog public `compile --source`, BASE and HEAD: all **12 cells** retain the r1 exit codes/diagnostics (`other-routes.json`). AdaBasic's contract error remains unlocated, correctly disclosed. CABOL Midnight's existing located refusal is present at `src/cabol.ml:706` onward; this round did not execute Midnight compilation or change its code.

At both levels I reproduced all documented dispatch-versus-locked LC-off differences: `ctx:tag1`, `ctx:arity4`, `txinfo:tag1`, `txinfo:17` reject by check on both dispatches and accept on locked; `payload.root.2:extra_field`, `si:arity_plus1`, `si:arity_plus1_dup` accept on dispatch and reject by check on locked. The checked-default dispatch D2 exception is accurately disclosed and measured. Clarify the implicit Spending path as noted above. The prose describes HEAD's locked FG behavior but cannot itself waive B3.

### 6. Other blocking defects, commands and limits

No further blocking compiler/security defect found in the round-2 diff. The bounded-prepare timing comments now correctly place refusal after lowering and before publication.

Commands completed:

- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install` — exit 0.
- `DUNE_CACHE=disabled timeout 240 direnv exec . dune build -j 1 test/cardalog/test_check_policy.exe test/cardalog/test_purpose_shape_gate.exe test/cardalog/test_fc05_fc06_family.exe test/cardalog/test_fc06_datum_envelope.exe test/cardalog/test_locked_purpose.exe test/cardalog/test_ledgershape_payload.exe` — exit 0.
- `PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 "$R/run_tests.py"` — direct sequential execution: check_policy **12**, fc06_datum_envelope **5**, purpose_shape_gate **8**, ledgershape_payload **74** tests passed. Pinned pluc first on PATH; temporary files and logs restricted to R. OUnit environment/output logs disabled.
- `PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 "$R/ports_probe.py"` — exit 0, 200 BASE/HEAD configuration pairs, including the source-origin controls.
- `PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 "$R/value_probe.py"` — exit 0, 3,996 evaluations. `minimal_probe.py` adds 24 evaluations; `plain-head-values.json` adds 54. All use P exclusively.

I inspected, but did not execute, `test_fc05_fc06_family` and `test_locked_purpose`: they use `Cabol_backend.Eval_reference`, which would violate this review's pinned-pluc-only rule. The CLI/pluc batteries above cover the consequential dispatch/locked changes instead. I did not rerun full `dune test` or the author's broad Make gates; their reported results are not presented as my execution evidence. Other-language unchanged routes retain the r1 review evidence; this review does not claim a fresh exhaustive five-language census.

The reused BASE checkout is clean at `af229f6837bc112259f0257159cc48f8fce26b92`; I neither modified nor rebuilt it. HEAD was rebuilt as required. The worktree remains clean. No source fixes, commits, push, stash operations, or alternate UPLC evaluators were used. All review scratch and this verdict are under R.

REVISE: preserve the already-honouring locked-route behavior or secure an explicit amendment to that compatibility requirement.
