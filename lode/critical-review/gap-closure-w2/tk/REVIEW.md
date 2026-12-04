# Lane T-K review — karda validity upper bound + strict fences (gap-closure W2)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-tk-gap01`, branch `family/tk-gap01`,
range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (4 commits, 7 files,
+1225/−11). Reviewed against `work-orders/COMMON-LAWS.md`, `work-orders/WO-T-K.md`,
the author's `lanes/TK-REPORT.md`, and the karda style-guide register.

## Verdict: REVISE

The implementation itself is sound — the fence lowering, the real V3 interval
decode, the fail-closed corners and the boundary-tick tests all check out, and
additive-only holds at the campaign's own definition (route sweep 154 rows,
0 REGRESS). But two findings must be resolved before merge: a deterministic
merge-gate test failure that the report explicitly claims absent, and a
semantics-table/register claim (NegInf-upper → FALSE) that the compiled code
contradicts (it errors), proven empirically below.

## Findings

### 1. BLOCKING — fl-w2 installed-API baseline digest drift: a new, deterministic karda test failure the report claims does not exist

The lane edited `src/karda/typed.mli` (added `View_validity_from`/
`View_validity_to`, typed.mli:126-137 in the new file). The pre-existing
drift detector `test/karda/test_fl_w2_installed_client.ml` case 8 (`public API
delta`, test_fl_w2_installed_client.ml:517-615) pins every karda `.mli` digest
in `test/karda/installed_api_baseline.json:64`:
`"typed.mli": "a1bb300bf801d46067fb74224e667e33"` — which is exactly the BASE
digest (`git show ac04a625e:src/karda/typed.mli | md5` → `a1bb300b…`), while
the current file is `1dca9cdb0a35d40f7a7625eec5041d18`.

I ran the karda-scoped suite with the install tree present
(`dune build @test/karda/runtest -j 1 --force`):

```
Error: fl-w2-installed-client:8:public API delta.
typed.mli digest matches manifest
expected: a1bb300bf801d46067fb74224e667e33
but got: 1dca9cdb0a35d40f7a7625eec5041d18
FAILED: Cases: 10 Tried: 10 Errors: 0 Failures: 1
```

`fl-w2-installed-client:8` is NOT in the recorded base set
(`lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`, 13
signatures) — it is a NEW failing signature caused by this lane. The failure
mode at the merge gate is proven precedent: the W1-vk lane's identical
typed.mli change was caught by exactly this gate and reconciled in controller
commit `cdafa229d` ("merge-gate finding"), one commit below this lane's base.

The report's §3 claim — "**No new failing signature.** All karda executables
are green" — is therefore false in the configuration the merge gate uses. The
test self-skips without `_build/install` populated
(test_fl_w2_installed_client.ml:519
`skip_if (not (install_ready ())) "dune build @install missing cabol.karda"`),
which is presumably why the author's plain `dune test -j 1` did not surface it;
but the claim is unqualified, and the W1 precedent was in the repo history.

Fix (inside the lane's ACL, `test/karda/`): reconcile the `typed.mli` digest in
`installed_api_baseline.json` (same mechanism as cdafa229d — `Digest.to_hex` of
the current bytes; only `typed.mli` drifted — the other lane-touched files are
`.ml` only), then re-run `@test/karda/runtest` with `dune build @install`
populated. Alternatively record the drift explicitly as a finding for the
controller to reconcile at merge, as W1 did — but then §3's wording must say so.

### 2. BLOCKING — NegInf-upper corner: the code TErrors; the report, the .mli doc and the paste-ready register proposal all say FALSE

Every prose surface of this lane claims that an infinite upper bound makes
every `to`-fence FALSE, explicitly including the degenerate NegInf case:

- report §1: "an infinite (PosInf) or degenerate (NegInf) upper bound … every
  fence over the view continues FALSE"; §2 table: "PosInf/NegInf upper bound →
  the fence continues **FALSE**";
- `src/karda/typed.mli` (View_validity_to doc): "When the interval's upper
  bound is infinite there is no readable value: every fence over the view is
  FALSE";
- `src/karda/value_view.ml:37-41` (header): "…is FALSE when the interval's
  upper bound is infinite … The same holds for the degenerate NegInf upper
  bound";
- the KRD-41 REGISTER PROPOSAL (§7): "when the interval's upper bound is
  infinite (PosInf) or degenerate (NegInf) EVERY fence … is FALSE".

The code does not do this. `value_view.ml:533-545` (`ext_tag_test`) dispatches
only `finite_tag` (→ decode) and `pos_inf_tag` (→ the `infinite` arm, i.e.
FALSE for `to`); tag 0 — **NegInf** — falls to `C.TError endpoint_msg`.

I verified this empirically (probe compiled read-only against the worktree's
install tree; the disjunction `(1700000000000 >= tx[`validity;`to]) |
(tx[`outputs;`count_at("bb…")] >= 1)` with the right leg true):

```
PosInf-upper disjunction (right leg true): Success(unit)   <- FALSE path, short-circuits
NegInf-upper disjunction (right leg true): Failure("error term")  <- CEK error, NOT FALSE
```

The lane's own NegInf test (`test_karda_validity_upper.ml:433-440`) asserts
only `is_failure`, which cannot discriminate — `Eval_reference.is_failure =
function Failure _ -> true | _ -> false` (src/backend/eval_reference.ml:978)
covers both the policy-false reject and the CEK error. So the suite passes
while contradicting the documented semantics. The WO's constraint 2 bullet 3
demands FALSE "when the interval's upper bound is infinite"; NegInf is an
infinite upper bound of the `Extended` type.

Severity rationale: no on-chain safety impact — an empty validity interval can
never contain a validated transaction, and both outcomes fail closed — but the
controller applies REGISTER PROPOSALs verbatim (W1 precedent), which would
paste a semantic claim into the five-language register that the compiler does
not implement, and the report's semantics table (a mandatory deliverable) is
wrong on a WO-named corner.

Fix, either side (one is enough, but report/table/register/docs and code must
agree): route the `neg_inf_tag` branch to the `infinite` arm when `upper`
(one-branch change in `ext_tag_test`, making the docs true), or amend the
report/table/mli-doc/KRD-41 text to state the NegInf-upper corner errors
(fail-closed) — and in both cases extend the disjunction-reachability proof
(`test_infinite_upper_is_false_not_error` pattern) to pin whichever behavior
is chosen.

### 3. MINOR — diagnostic-text change on a pre-existing rejection (verified acceptable, recorded for completeness)

The unknown-domain refusal message now lists `validity` among the sanctioned
domains (`src/karda/typed.ml:305-310`). Previously-rejected programs (e.g.
`tx[`fees;`…]`) still reject with the same code `KARD-E2700` and exit; only
the message text changed. No pre-existing test pins the old text (grep over
`test/` and `src/` found none) and the karda scope is green apart from finding
1. Not a defect; noted because COMMON-LAWS additive-only asks for unchanged
meaning, and message wording is the only observable delta for old programs.

## Checks run (commands and output tails)

- Fixture pin check (COMMON-LAWS), run by me in the worktree:
  `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → all five digests identical to the report §4 record
  (`e04afa5e…`, `3a8ae2ce…`, `964b9604…`, `ad279f33…`, `a806be07…`);
  all five route commands exit 1 (`cabol parse`, `pascard parse`,
  `adabasic parse`, `karda check`, `cardalog check`), and the karda
  diagnostic is byte-identical to the recorded baseline:
  `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- ACL / protected paths: `git diff ac04a625e..HEAD --stat` touches only
  `src/karda/{typed.ml,typed.mli,value_view.ml,audit_plan.ml}`,
  `test/karda/{dune,test_karda_validity_upper.ml}`, and the report file;
  empty diff on `corpus-idiomatic/`, `examples/`, the migration ledger,
  `flake.nix`, `test/family/`. No ACL amendments claimed, none needed.
- Commits: 4 commits, plain messages, no attribution trailers
  (`git log --format='%B'` inspected); branch has no upstream
  (`git rev-parse --abbrev-ref family/tk-gap01@{u}` → fatal) — not pushed.
- Build: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- New suite: `dune exec test/karda/test_karda_validity_upper.exe` →
  `Ran: 18 tests in 0.18 seconds. OK`.
- WO-VK regression suite: `dune exec test/karda/test_value_views.exe` →
  `Ran: 12 tests in 0.19 seconds. OK`, exit 0.
- Karda language scope: `dune build @test/karda/runtest -j 1 --force` →
  68 executables; the ONLY failure is finding 1 (everything else green,
  including the new 18 and WO-VK's 12). A plain `dune test -j 1 test/karda`
  was also run (exit 0) but runs nothing without `--force`/install tree —
  reported as such, it is not the gate-scale check.
- Additive-only at campaign scale:
  `python3 scripts/test/family/route_sweep.py --langs karda` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`
  (`karda HOLD 154 IMPROVE 0 REGRESS 0`) — every karda corpus row keeps its
  recorded route state; spot-checked CU-005/017/019 VERIFICATION.md baselines
  (`exit: 1`, `parse-rejected-route-prelock`) against live runs.
- Empirical NegInf/PosInf discrimination: standalone probe compiled against
  `_build/install` (ocamlfind, read-only; no worktree file added) — output
  quoted in finding 2.
- NOT run: `make test-golden-uplc` / `make compile-examples` (WO flags no
  codegen impact; the author also honestly reported them not run); the full
  repo `dune test -j 1` (the controller's serialized merge job — I ran the
  karda language scope per the review instructions).

## Assessment of the implementation (dimension C, verified by reading and running)

- Fence lowering is correct in all four operand/strictness shapes
  (`fence_compare`, value_view.ml:705-715: `view>=b` ⇔ `PLte(b,view)`,
  `view>b` ⇔ `PLt(b,view)`, `b>=view` ⇔ `PLte(view,b)`, `b>view` ⇔
  `PLt(view,b)` — never rewritten across the operator, as the report claims).
- The interval walk uses the real Plutus V3 shapes via pre-existing constants
  (src/common/plutus_v3.ml:28 `valid_range = 7`, :115-131 Interval/Bound/
  Extended tags, indices; verified untouched by the lane and matching the
  on-chain encoding incl. Bool-as-Constr-0/1 closure).
- Boundary-tick expectations in the tests were hand-traced against the
  effective-endpoint law (closed t→t, open t→t±1) — all correct; the
  PosInf FALSE-not-error disjunction proof is genuine.
- Malformed shapes (non-constr range, 3-field interval, wrong Bound tag)
  fail closed, several with explicit located TError, the rest at the CEK —
  matches the report's failure-mode column (except finding 2's corner).
- `view_amount` guards the new constructors with `invalid_arg`
  (value_view.ml:666-667) — unreachable from the emit site; `audit_plan.ml`
  arms are additive; no existing test was weakened (the only test-file edits
  are the new file and the additive dune registration; the paren "repair"
  commit bd9cd7751 restores syntax only).

## Honesty judgment

The report is detailed and mostly honest: the datum-bound limitation is
admitted and evidenced (§6.1, with the KARD-E2001 diagnostic pinned), the
infinite-reading design choice is argued (§6.2), the probe/repair episode is
disclosed (§6.5) and checks out. But §3's "No new failing signature. All
karda executables are green" is false in the merge-gate configuration
(finding 1), and §1/§2 + the KRD-41 proposal misstate the implemented
NegInf-upper behavior (finding 2). Under COMMON-LAWS' honesty law these are
inaccurate mandatory deliverables rather than a concealed capability gap —
not REJECT-grade — but both must be fixed (code-or-text) and the report
re-issued before merge.

REVISE: fix findings 1 and 2 (either side of each, code or documentation,
with the report updated to match), re-run the karda scope with
`dune build @install` populated, and update the register proposal text to
whatever semantics is shipped.
