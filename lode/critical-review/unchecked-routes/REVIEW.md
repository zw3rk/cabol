Reviewer: codex gpt-6-astra, lane 78 review r1 (substituting for Claude Fable during its usage limit, by user decision 2026-11-12), 2026-11-11 UTC

Verdict: REVISE

Reviewed `af229f683..b3ed6d8f8` on `family/unchecked-routes-20261112`. The ledger-context threading and bounded-auth refusal work in the tested public paths. No checked-output regression was found. However, the lane leaves several silently ignored flags, including on its two changed dispatch routes, and the new route table overstates coverage.

Below, `W` is `/Users/angerman/Projects/zw3rk/cabol-unchecked`; `R` is this review directory, `T/unchecked/review-r1`; `H=$W/_build/install/default/bin`; `P=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`. Evidence files are relative to `R`. Source line references are at HEAD. No source edits were made.

## BLOCKING findings

### B1 — The survey missed policy-blind CardaLog routes; the lane does not close class (c)

The ordinary typed exact fragment ports and `constr_redeemer` accept `--unchecked=ledger-context` and `--unchecked=fault-guards`, but emit the same UPLC as checked compilation at **both default and -O1**. They print the generic “check class … is off” warning, with no route refusal or diagnostic explaining that the requested suppression is unsupported. That warning does not implement the flag.

Minimal program, saved as `constr.clog`:

```prolog
pred constr_redeemer(integer::in) is semidet.
pred claim() is semidet.
claim() :- constr_redeemer(1).
```

Reproducer (repeat with `-O 1`, and with `fault-guards`):

```sh
"$H/cardalog" compile "$R/constr.clog" -o "$R/repro-checked.uplc"
"$H/cardalog" compile "$R/constr.clog" -o "$R/repro-off.uplc" --unchecked=ledger-context
cmp "$R/repro-checked.uplc" "$R/repro-off.uplc"
```

**BASE and HEAD:** both compiles exit 0; `cmp` succeeds. `--unchecked=purpose` is correctly refused at both revisions. This is pre-existing behavior that the expressly requested route census and class-(c) repair missed, not a newly introduced codegen regression.

Independent measurements (text bytes, default / -O1):

| Route / program | Bytes | BASE → HEAD for ledger-context / fault-guards |
|---|---:|---|
| `constr_redeemer`, program above | 7,631 / 29,497 | SAME → SAME, both classes |
| validity-only, `examples/cardalog/shared_valid_from.clog` | 11,156 / 45,381 | SAME → SAME, both classes |
| mint-only, `mint.clog` below | 8,323 / 29,737 | SAME → SAME, both classes |
| FC05 exact claim, `examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog` | 31,787 / 139,505 | SAME → SAME, both classes |
| FC05 exact cancel, sibling `cancel.clog` | 9,545 / 33,753 | SAME → SAME, both classes |
| FC06 exact claim, `examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog` | 5,678 / 35,390 | SAME → SAME, both classes |
| FC06 exact refund, sibling `refund.clog` | 12,835 / 53,142 | SAME → SAME, both classes |

`mint.clog` is:

```prolog
pred mints_exactly_one() is semidet.
pred go() is semidet.
go() :- mints_exactly_one().
```

Cause: `src/cardalog/family_ports.ml:3908` selects `Constr_redeemer_head.try_compile_with` without policy; its fixed dispatch is built at `src/cardalog/constr_redeemer_head.ml:840`. The ordinary ports also lack policy plumbing: `family_ports.ml:633` (`compile_family_fragment_exact`) and, for example, `:1033` (validity-only's fixed context decoder). The typed product guard permits these two suppressions (`src/cardalog/cardalog_tooling.ml:2252`). The new dispatch and bounded checks do not cover these successful routes.

The same dispatcher also contains bound-hex, signer-count, signer-validity, signer-paid, signer-only, paid-sum, SHA256/signer, and custodian-cancel exact ports. Code inspection classifies their fixed fragment lowerings the same way; I am not claiming individual runtime probes for each of those additional shapes.

`USAGE.md:270–271` and `:295` incorrectly claim FC05 exact ports / typed exact ports honour ledger-context. The 65-program battery did not exercise these ports: `cardalog-signer` takes bounded-auth, and the unused-spending/rewarding cases are locked modules. Fix or refuse the remaining unsupported suppressions and correct the table. Existing genuine honours/refusals should stay unchanged.

Evidence: `battery.json`, `extra-battery.json`, `base.json`, `head.json`, `base-extra.json`, `head-extra.json`; these record exact commands, diagnostics, lengths, and full hashes.

### B2 — FC05/FC06 fault-guards is still ignored; “gate has nothing to drop” is false

Minimal command using either shipped dispatch source:

```sh
"$H/cardalog" compile "$W/examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog" -O 1 -o "$R/fg-checked.uplc"
"$H/cardalog" compile "$W/examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog" -O 1 --unchecked=fault-guards -o "$R/fg-off.uplc"
cmp "$R/fg-checked.uplc" "$R/fg-off.uplc"
"$P" --arg '(con data (I 0))' "$R/fg-off.uplc"
```

**BASE and HEAD:** `cmp` succeeds. The evaluator exits 6 with `Evaluation error: Encountered error term`. The result is also identical at default, and for FC05. Full context fixture construction is unnecessary for this counterexample.

| Dispatch | Checked = fault-guards-off bytes, default / -O1 |
|---|---:|
| FC05 | 74,446 / 394,359 |
| FC06 | 45,448 / 240,044 |

These gates have real D2-eligible named guards:

- `src/cardalog/purpose_shape_gate.ml:269–277`: `chooseData` tests constructor kind immediately before `PUnConstrData`.
- `:312–327`: null checks immediately guard `PHeadList` / `PTailList` on short lists.

Neither condition reads `Fault_guards`. The separate payload `expect_kind` checks must remain when there is no subsequent faulting operation; that does **not** make the constructor/short-list guards vacuous. With ledger-context off, the same `(I 0)` probe on HEAD demonstrably reaches `unConstrData` and reports `Type mismatch: unConstrData() failed: empty Data` instead. All these results are recorded in `misc.json`.

The new `without_d2` calls at `src/cardalog/fc05_dispatch_family.ml:1504` and `src/cardalog/fc06_dispatch_family.ml:824`, backed by `src/common/check_policy.ml:123`, preserve the old all-on gate. Consequently default dispatch compilation retains named guards too; this is not the ordinary default-D2 “already removed” no-op. At -O1 there is especially no such explanation. Threading a record into a gate that never reads this class does not honour that class.

The typed purpose-gated path's historical no-op documentation is not proof of absence of guards: I also measured that path independently (`purpose-gate.clog`, `purpose-gate.json`). It faults at default but retains named guards at -O1, where fault-guards still produces identical output. Its old “no builtin follows a kind test” explanation is stale after D2 changes.

Resolve the dispatch class-(c) behavior by implementing the supported suppression or issuing the allowed located refusal. Preserve checked bytes; do not repair this by changing no-flag compilation. Update the incorrect no-op explanation. Evidence: `head.json`, `base.json`, `misc.json`, `values.json`, and the gate source above.

## Nonblocking notes

1. **Checked D2 exception is inherited, not a new byte regression.** BASE dispatch always supplied `all_on`, whose `d2` is false. HEAD strips D2 from the effective policy to reproduce that exact gate. Thus the blanket “default structural faults, -O1 named checks” rule already had an exception here. The lane must disclose that exception accurately while preserving the explicitly required checked baseline; it cannot claim both universal default-D2 behavior and BASE byte identity.

2. **Dispatch and locked ledger-off semantics are not identical.** I reproduced the four envelope differences: `ctx:tag1`, `ctx:arity4`, `txinfo:tag1`, and `txinfo:17` reject by named check on FC05/FC06 but accept on locked vesting. There is also the reverse difference: surplus ScriptInfo fields accept on dispatch but reject on locked (`payload.root.2:extra_field`, `si:arity_plus1`, `si:arity_plus1_dup` are overlapping probes of that mutation). Both dispatches agree with each other. These are ledger-context rows, so they do not violate the class-isolation rule or demonstrate a user-data bypass. Fixed fragment reads still enforce some exact envelopes; the locked skeleton/gate uses its own skip policy (`src/cardalog/locked_lower.ml:1214`). Disclose the actual distinction instead of promising exact route equivalence. Context/TxInfo tag checks are not the purpose check merely because purpose remains on.

3. **The bounded prepare comment overstates timing.** The new refusal is before artifact publication, but not before lowering: `prepare_bounded_auth_structured_with` already invokes `Bounded_auth_cps.compile_with` at `src/cardalog/cardalog_tooling.ml:1469` before returning `Ok prepared`; the new refusal follows at `:2333`. This does not establish a correctness defect or justify unrelated optimization work.

4. **An existing refusal is unlocated.** AdaBasic `contract compile` / `compile-contract` is missing from the table. Its existing refusal is `error: route contract refuses unchecked check classes: …`, with no location (`src/adabasic/adabasic_contract_cli.ml:1462`). BASE and HEAD behave alike (`other-routes.json`). Correct “every refusal is located” at `USAGE.md:278–279`; this lane explicitly should not change existing refusal behavior.

## What I verified — answers to the seven questions

### 1. Byte identity

No no-flag/no-source-suppression byte regression found. I reran the author's survey script for 12 selected programs plus six missed cases, against HEAD and an existing clean exact-BASE checkout. All **34 successful no-flag UPLC comparisons** match at default and -O1; the remaining two no-flag cells are the same pre-existing compile failure. The separate typed-purpose sample adds two matching no-flag artifacts.

For every changed route's representative—FC05 dispatch, FC06 dispatch, bounded-auth, and shared-signer through bounded-auth—I also compiled with `--source-map`, using the exact same source and output paths for both revisions. All **eight UPLC and eight `.uplc.map` comparisons** match literally (`artifact_probe.py`, `artifacts.json`). These CLI runs exercise the product/tooling prepare path. I did not independently compare every internal prepared record field or claim an exhaustive proof over all programs.

Static check: `without_d2` changes only `d2`; default effective policy with no suppression becomes exactly `all_on`, including empty suppression metadata. Optional `?check_policy` defaults to that same `all_on`. Bounded refusal returns `None` on all-on. These changes leave the old default lowering intact.

I also compared the author's JSON evidence: 520 cells, exactly 12 exit/hash changes (four dispatch ledger-context artifacts and eight bounded/signer refusals); all 118 successful no-flag artifact hashes match between v1 and v2. This confirms the reported delta within that battery, not completeness of its route census. The v1 executable path points to the author's working checkout, so it alone is not independent BASE provenance.

**BASE-build limitation:** the prescribed `git worktree add --detach "$R/base-wt" af229f683` failed with `Operation not permitted` creating `/Users/angerman/Projects/zw3rk/cabol/.git/worktrees/base-wt10`. No new worktree was created, so none needed removal. I did not bypass the sandbox. I reused, without modifying or rebuilding, `T/datagroup/r3/base-wt/_build/install/default/bin`; its worktree is clean and HEAD is `af229f6837bc112259f0257159cc48f8fce26b92`. A fresh independent BASE rebuild was therefore not performed.

### 2. FC05/FC06 ledger-context soundness and purpose

The threaded class drops ledger-built shape checks. The shared gate's purpose-tag test remains; the arms' datum, redeemer, signature membership, hashlock, time, and payment predicates are unchanged. ScriptInfo **payload shape** checks intentionally disappear with ledger-context; that is distinct from dropping the declared purpose test.

`value_probe.py` ran **1,854 pinned-pluc evaluations** across FC05, FC06, and locked vesting, six configurations each. It includes the existing ledger-shape mutations, both dispatch arms, unsigned contexts, malformed datum/redeemer variants, program-level negative cases, and unused TxInfo-field-kind variants. All valid claim/cancel/refund contexts retained acceptance. Underpayment, early claim, wrong signer, unsigned contexts, wrong preimage, and refund-at-deadline retained rejection. No tested user-data verdict changed; the 18 accept/reject flips per dispatch/config were solely ledger-built outref/ScriptInfo-envelope mutations. Wrong-purpose rows still rejected. FC05 and FC06 agree on their common survey rows.

The TxInfo gate remains **envelope-only**. Unused fee-slot mutations to every Data kind still accept with otherwise valid contexts; I did not impose per-field kinds. The source law at `src/backend/purpose_gate.ml:348` and the common payload interface agrees with that result.

`--unchecked=purpose` on both dispatches is **refused**, not ignored or honoured: CLOG-E2840, route typed, located at the input's 1:1 for CLI origin. This is unchanged from BASE. See nonblocking note 2 for locked-route differences.

### 3. fault-guards and D2

The author's “nothing to drop” claim is false: see B2. Both levels retain named dispatch guards; both silently ignore fault-guards. `without_d2` preserves BASE behavior rather than introducing a new default regression. It deliberately prevents the newly threaded default policy from enabling D2. The historical typed-path documentation does not make the actual guarded builtin sites disappear.

### 4. Bounded-auth refusal and ownership

The CLI refusal is in the existing CLOG-E2840/route-typed style. I verified command-line origin at `bounded_auth.clog:1:1`, and source directives with leading whitespace at the actual `:2:3`, at both levels (`misc.json`). `--checked` policy resolution remains upstream.

Claim-then-refuse preserves ownership: `bounded_or_refusal` only substitutes a refusal after `try_bounded_with` returns the `Some` result that previously won. A miss still falls through. The product path likewise refuses only after successful bounded preparation; other failures retain the existing fallback/error selection. No new refusal of a previously selected different route was found. The fallback's remaining ignored exact-port flags are B1, not a new precedence change. No-flag bounded UPLC and maps are unchanged.

### 5. Survey completeness

**No.** In addition to B1, the battery omitted these paths:

| Omitted path | Classification / evidence |
|---|---|
| CardaLog typed purpose-gated nullary head | Ledger-context honoured; purpose refused; fault-guards identical. Independently measured BASE/HEAD, default/-O1, in `purpose-gate.json`; see B2 for the -O1 guard issue. |
| CardaLog public `compile --source … --out … --compact-out … --map … --fingerprint … --blueprint …` | All three classes refused with located CLOG-E2840; measured unchanged BASE/HEAD in `other-routes.json`. Distinct from product positional compile. |
| AdaBasic `contract compile` / `compile-contract` | All classes refused; unchanged, unlocated. Measured the guard via `contract compile --unchecked=CLASS`; it refuses before parsing the missing operands. |
| CABOL Midnight compile | Existing refusal, by source inspection at `src/cabol.ml:706`; not executed and no Midnight files modified. |

The primary PasCard route classifications (locked/canonical/menhir/legacy/nongoal), AdaBasic positional classifications, and Karda classifications are represented in the author's battery. I inspected their route selection and independently reran one locked example per language; I did not rerun every author refusal cell. CardaLog's many internal successful exact lowerers cannot be treated as covered merely by one top-level “typed” row.

### 6. USAGE.md

Removing the old **FC06 ledger-context ignored** disclosure is correct: output now changes at both levels and the evaluator confirms its effect. Its replacement is not fully accurate: exact ports still ignore the flag (B1); the fault-guards justification is false (B2); dispatch and locked envelope outcomes differ; and the table omits command paths and the existing unlocated AdaBasic contract refusal. The CardaLog locked route itself supports purpose suppression and changes fault-guards output at -O1; separate it clearly from the typed paths.

### 7. Other blocking defects and checks

No additional blocking security or compiler regression found in the diff beyond B1/B2 and their documentation consequences. Unknown class `bogus` was rejected with the known-class list by all five CLIs (`misc.json`).

Commands/checks run:

- `DUNE_CACHE=disabled timeout 600 direnv exec . dune build -j 1 @install` — exit 0.
- `DUNE_CACHE=disabled timeout 180 direnv exec . dune build -j 1 test/cardalog/test_check_policy.exe test/cardalog/test_fc06_datum_envelope.exe test/cardalog/test_purpose_shape_gate.exe test/cardalog/test_ledgershape_payload.exe` — exit 0.
- Those four executables ran directly, sequentially, through `run_tests.py`, with per-executable 240-second bounds, pinned pluc first on PATH, scratch directed here, and OUnit verbose/environment logs disabled: **10 / 5 / 8 / 74 tests passed**. Logs are the corresponding `test_*.log` files.
- The author's `survey.py` was invoked with `battery.json` and `extra-battery.json`, each against the two recorded compiler directories, bounded by 600 seconds. Output records preserve every exact invocation.
- `timeout 600 python3 value_probe.py`, `timeout 120 python3 artifact_probe.py`, and `timeout 180 python3 misc_probe.py` (absolute script paths used, bytecode writes disabled) — exit 0. All evaluation used the exact pinned pluc. The value results are evidence inspected by the reviewer, not a blanket assertion that every malformed row must reject under unchecked.
- No full `dune test`, alternate UPLC evaluator, source fix, commit, push, stash operation, or BASE rebuild elsewhere. Final worktree status is clean.

REVISE: complete the route census/repair and make fault-guards handling truthful while retaining the checked artifacts.
