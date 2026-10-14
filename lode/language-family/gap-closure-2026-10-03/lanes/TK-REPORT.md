# T-K lane report — karda validity upper bound + strict fences

Gap-closure 2026-10-03, Stage W2 (P2). Worktree
`/Users/angerman/Projects/zw3rk/cabol-tk-gap01`, branch `family/tk-gap01`,
base `ac04a625e` (W1 wave-complete HEAD). ACL held: `src/karda/`,
`test/karda/`, this report. Nothing outside the ACL was written in any
worktree or the controller repo.

**Round 2 (revise, 2026-10-04).** The round-1 review
(`lode/critical-review/gap-closure-w2/tk/REVIEW.md`, GLM-5.3, REVISE)
found: (F1) the lane's `typed.mli` edit drifted the fl-w2 installed-API
baseline digest — a deterministic karda-scope failure this report's
round-1 §3 wrongly claimed absent; (F2) the NegInf-upper corner CEK-erred
in compiled code while every prose surface (this report, `typed.mli`,
the `value_view` header, the KRD-41 proposal) claimed FALSE; (F3,
minor) the sanctioned-domains diagnostic wording changed on a
pre-existing rejection — recorded, no action. Round 2 fixes F1
(digest reconciliation, commit `849929e8c`) and F2 in the CODE per the
controller ruling (NegInf routed to the same FALSE arm as PosInf for the
upper view, commit `7bcd84d`), re-runs every gate with `@install` built,
and corrects this report throughout. Sections below reflect the fixed
tree; round-1-only evidence is superseded by the round-2 tails recorded
in §3/§4.

## 1. Summary

The karda checked value-view idiom gains the validity interval's two
endpoints as zero-argument checked views plus the attested comparison set,
closing the karda half of the validity-upper-bound / strict-fences /
infinite-bound gap class:

- `tx[`validity;`from]` — the documented KRD-06/KRD-09 lower-bound view,
  now sanctioned on the value-view route (closed `t`→`t`, open `t`→`t+1`,
  infinite/malformed rejected on access).
- `tx[`validity;`to]` — the new upper-bound view (closed `t`→`t`
  "valid through t", open `t`→`t−1` "valid before t"), with the
  fail-closed infinite-upper corner: an infinite (PosInf) or degenerate
  (NegInf) upper bound has **no readable value**, so every fence over the
  view continues FALSE — never wall-clock, never a sentinel integer.
  (Round 2, review F2: BOTH infinite tags route to the same FALSE arm in
  `ext_tag_test`; round 1 erroneously TErrored the NegInf tag.)
- Fences take the attested `>=` / strict `>` (KRD-16) against an integer
  literal or a name bound to one, in both operand orders for the validity
  views: `view OP bound` (the WO-VK attested shape) and the upper-fence
  spelling `bound OP view` (vodka `valid_before(t)` is the strict
  `bound > view`; the inclusive fence is `bound >= view`). The WO-VK value
  views keep their view-on-the-left-only accepted surface — only programs
  using the new forms can newly compile (additive-only, pinned by test).

Files touched: `src/karda/typed.ml`, `src/karda/typed.mli` (view
resolution + checker arms), `src/karda/value_view.ml` (fence atoms, real
Interval CPS decode, emit), `src/karda/audit_plan.ml` (view fingerprints
for the two new constructors), `test/karda/dune` (registration),
`test/karda/test_karda_validity_upper.ml` (new; 19 tests after round 2),
`test/karda/installed_api_baseline.json` (round-2 digest
reconciliation, review F1).

Commits (branch `family/tk-gap01`):

1. `6db4c6482` — karda(T-K): validity endpoints as checked views with
   fail-closed infinite upper corner
2. `4691f0876` — karda(T-K): value-level tests for the validity endpoints
   — 18 cases green
3. `bd9cd7751` — karda(T-K): repair dune test registration (restores the
   two closing parens my probe-file removal sed had dropped; caught by
   the full build before any test ran)
4. `7cd2514c5` — karda(T-K): lane report (semantics table, test
   evidence, fixture pins, GAP retirement claim, KRD-41 register
   proposal)
5. `f1cabd7d1` — gap-closure(w2): T-K lane review — REVISE (the
   round-1 dossier, recorded on the branch)
6. `849929e8c` — gap-closure(w2/t-k rev): reconcile typed.mli digest in
   the installed-API baseline — review F1 (round 2)
7. `7bcd84d` — karda(T-K): NegInf upper bound takes the FALSE arm —
   review F2 (round 2)

## 2. Semantics table

| Surface form | Argument types | Return type | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `tx[`validity;`from]` | none | `Scalar Posix_time` | Walks `TxInfo.valid_range` (field 7), decodes the real V3 `Interval`/`Bound`/`Extended`/`Closure` shapes, and produces the effective lower endpoint: closed `t` → `t`, open `t` → `t+1` (PAdd), then fences as written. | NegInf/PosInf lower bound → `error` on access (documented KRD-06/09 reject); malformed interval (wrong tag/arity) → CEK failure; both reject the transaction. |
| `tx[`validity;`to]` | none | `Scalar Posix_time` | Same walk on field 1; effective upper endpoint: closed `t` → `t`, open `t` → `t−1` (PSub), then fences as written. | PosInf/NegInf upper bound → the fence continues **FALSE** (both infinite tags route to the FALSE arm in `ext_tag_test` — round-2 review F2 fix; fail-closed; no readable value, no sentinel) → require aborts; malformed interval or unknown Extended tag → CEK failure. |
| `bound >= view` / `view >= bound` (validity views) | integer literal (or name bound to one) vs `Posix_time` view | `Scalar Boolean` (require root) | Emits `lessThanEqualsInteger` with the operands exactly as written (never rewritten across the operator); composes with `&` / `|`. | Non-literal bound → located `KARD-E2704`; infinite upper → FALSE (above). |
| `bound > view` / `view > bound` (validity views) | same | `Scalar Boolean` | Emits `lessThanInteger`, operands as written — the strict tick discriminates at `t` vs `t±1` (pinned by tests). | Same as `>=`. |

Unit law is unchanged: two *projections* of different units still do not
compare (`KARD-E2013`), and a bare view is still not a Boolean predicate
(`KARD-E2206`).

## 3. Test evidence

All builds/tests serialized per the host-load law (`DUNE_CACHE=enabled`,
`-j 1`, sequential OUnit runner). Everything below was re-run on the
round-2 fixed tree (HEAD `7bcd84d`); the round-1 §3 claim "No new failing
signature. All karda executables are green" was FALSE in the merge-gate
configuration (review F1: `fl-w2-installed-client:8` failed there because
the plain runs self-skip without `_build/install` populated) — this §3
supersedes it.

- `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
- `DUNE_CACHE=enabled direnv exec . dune build @install -j 1` — exit 0
  (install tree populated on the fixed tree; the merge-gate
  configuration).
- **Review F1 gate** — the pre-existing drift detector, green after the
  `installed_api_baseline.json` digest reconciliation
  (`typed.mli`: `a1bb300b…` → `1dca9cdb…`, `Digest.to_hex` of the
  current bytes; all 29 other manifest entries verified unchanged by a
  sweep over the manifest):
  `dune exec test/karda/test_fl_w2_installed_client.exe` —
  `Ran: 10 tests in: 11.55 seconds. OK` (case 8 "public API delta" was
  the reviewer's deterministic failure).
  And at gate scale, with `@install` built:
  `DUNE_CACHE=enabled direnv exec . dune build @test/karda/runtest -j 1
  --force` — exit 0, **68 executables, all OK** (capture
  `/tmp/tk-r2-karda-scope.log`), including the installed client for real
  (`Ran: 10 tests in: 17.87 seconds. OK` — not skipped), the T-K suite
  (`Ran: 19 tests … OK`) and WO-VK's 12. Tail:

  ```
  ..........
  Ran: 10 tests in: 17.87 seconds.
  OK
  ```

- New value-level suite (the ask's named check):
  `DUNE_CACHE=enabled OUNIT_RUNNER=sequential direnv exec . dune exec
  test/karda/test_karda_validity_upper.exe` — tail on the fixed tree:

  ```
  ...................
  Ran: 19 tests in: 0.21 seconds.
  OK
  ```

  Coverage per the work order's definition of done: (a) check-positive
  matrix for every new form; (b) boundary-tick matrices — non-strict and
  strict upper fences over closed bounds (t−1 / t / t+1) and open bounds
  (t−2 / t−1 / t), view-on-left fences, bare literal bounds, the `from`
  mirror with pinned strictness, composed windows; the infinite-upper
  corner — PosInf (strict + non-strict, both closure flags) and NegInf
  (strict + non-strict, both operand orders, closed flag; extended in
  round 2), with a disjunction-reachability proof per tag that the
  corner takes the FALSE path rather than a CEK crash (the round-2-added
  NegInf proof is the discriminator the round-1 suite lacked:
  right leg true, NegInf must ACCEPT like PosInf — round 1's
  `is_failure` assertions could not distinguish the policy-false reject
  from the CEK error); the documented `from`-on-infinite
  reject-on-access asymmetry pinned on both tags; malformed intervals
  (integer range, 3-field Interval, wrong Bound tag) fail closed;
  (c) located diagnostics with exact codes/spans (`KARD-E2700` unknown
  key under `validity` with sanctioned-keys message at
  `line 2, column 19-line 2, column 25`, `KARD-E2701` arity for both
  endpoints, `KARD-E2704` view-vs-view fence, `KARD-E2013` unit
  mismatch, `KARD-E2206` bare view, `KARD-E2001` datum-bound
  unavailable on this route).
- Regression guard: the existing WO-VK suite
  (`dune exec test/karda/test_value_views.exe`) — `Ran: 12 tests ... OK`.
- Additive-only at campaign scale:
  `python3 scripts/test/family/route_sweep.py --langs karda` →
  `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0` — every karda corpus
  row keeps its recorded route state (identical to round 1).
- Full suite (the ask's named scale): `DUNE_CACHE=enabled direnv exec .
  dune test -j 1` (full capture at `/tmp/tk-r2-full-test.log`) — exit 1
  with exactly these 10 failing signatures: `constant provenance:6`,
  `constant provenance:7`, `CPS producer seams:0/1/10/11/12/13`,
  `flagship-envelope:5`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`. Every one is in the campaign's recorded pre-existing
  base set (`lode/language-family/gap-closure-2026-10-03/
  base-test-failures.txt`, 13 signatures, base-verified 2026-10-03); two
  base signatures (`a4g-fc05-residual:12`,
  `pascard-pc03-installed-api:0`) did not reproduce in this run (the
  same two that skipped reproduction in round 1). **No new failing
  signature.** All karda executables are green, including the T-K suite
  (19 dots, OK), WO-VK's 12, and — for the first time at this scale —
  the installed-API client (10 tests OK; round 1's configuration never
  ran it).
- `make test-golden-uplc` / `make compile-examples` — NOT run: the work
  order does not flag codegen impact, and the change is confined to a
  route that only new forms reach (the additive-only suite above plus the
  byte-identical fixture pins are the regression evidence). Reported as
  not run, per the honesty law.

## 4. Fixture pin check

Re-run for round 2, before (`/tmp/tk-r2-fixture-pins-before.txt`) and
after (`/tmp/tk-r2-fixture-pins-after.txt`) — `diff` empty,
**byte-identical** (and identical to the round-1 record):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits (all five, round-2 after-run — identical to round 1):

```
exit=1  dune exec cabol    -- parse  …family_vesting_claim.cabol
exit=1  dune exec pascard  -- parse  …family_vesting_claim.pascard
exit=1  dune exec adabasic -- parse  …family_vesting_claim.abas
exit=1  dune exec karda    -- check  …family_vesting_claim.karda
exit=1  dune exec cardalog -- check  …family_vesting_claim.clog
```

The karda diagnostic is byte-identical to the recorded baseline:
`karda syntax line 1, column 1-line 1, column 1: unexpected character`
(rejection of the locked surface is the pre-lock route state; this lane is
not the route-landing lane).

## 5. GAP-class retirement claim

Retires (for karda) the census classes in
`GAP-ANALYSIS-2026-10-02.md` §1/§9 P2 row "Validity upper bound / strict
fences — 208+143 gaps; removes the one-tick corner classes":

- **validity-interval upper bound (208)** — karda artifacts can now read
  and fence the upper endpoint; the KRD-15 expressibility register's
  validity row (KRD-15(5)/(6) "TxInfo views beyond the documented ones")
  no longer covers the validity endpoints. The LIMITATIONS-bullet shape
  this unblocks: "no validity upper bound" / "expires-before legs
  untranslatable" bullets flip to expressed fences.
- **strict/upper/infinite time fences (143)** — strict and non-strict
  upper fences exist with exact tick semantics, and the infinite-bound
  corner is fail-closed by law rather than recorded as an open corner
  (the CU-112 one-tick/interval corner class loses its karda validity
  member; the KRD-16 helper-mapping law gains its mirror-image ground).
- KRD-17 posture ladder: policies that demanded "valid before t" no
  longer need the fail-closed rung on this surface — the expressible
  rung (a) now covers them.

Not claimed: the cabol/cardalog/pascard/adabasic halves of the class
(their own T-* lanes), datum-bound upper fences (see §6), and the
route-landing sweep.

## 6. Uncertainties / findings

1. **Datum-bound upper fences are out of this lane's reach (admitted
   limitation, not hidden).** The WO's "fences against a datum/literal
   bound" lands fully for literal bounds (including names bound to
   integer literals — the attested KRD-09/GEN-3 policy-floor spelling).
   A datum-field bound (`datum`deadline >= tx[`validity;`to]`) needs a
   datum-schema product on the value-view route (its program has no datum
   binding; `default_schema` carries no datum projections → located
   `KARD-E2001`, pinned as the diagnostic evidence). The fragment-based
   routes that do read datums (script-argument, constr-case) lower
   through `src/backend/residual_sc_fragment.ml`, which has no
   upper-bound fragment, and `src/backend/` is outside this ACL. Extending
   either side is a design decision for the datum-schema lane (the
   campaign's own P1 "datum-schema products" item), recorded here for the
   controller.
2. **Infinite-upper semantics — reading pinned, and (round 2)
   implemented as documented.** For an infinite upper bound EVERY
   `to`-fence is FALSE (including `to >= t`, mathematically "true" for
   unbounded intervals). Ground: the WO's "a fence demanding a finite
   upper bound … is FALSE" plus "the upper bound as a readable value
   (finite case)" — no readable value exists, so no fence can consume
   one; treating +∞ as a giant integer (reading (a)) would be exactly
   the forbidden sentinel. The stricter direction is the fail-closed
   direction (KRD-17 rung (b)); the net acceptance relation vs the
   mathematical reading is "stronger (admits less)".
   **Round-1 defect (review F2), fixed in code:** round 1 dispatched
   only the Finite and PosInf tags — the NegInf tag fell through to
   TError, so compiled NegInf-upper fences CEK-errored while this
   report, `typed.mli`, the `value_view` header and the KRD-41
   proposal all claimed FALSE. Per the controller ruling the CODE was
   fixed (`ext_tag_test` routes `neg_inf_tag` to the same `infinite`
   arm when `upper`), and the discriminating disjunction-reachability
   proof pins NegInf → Success (accept) with a true right leg, like
   PosInf.
3. **`from` on the value-view route rejects infinite bounds on access**
   (TError), per the documented KRD-06/09 view — deliberately different
   from `to`'s FALSE, and pinned both ways by test on BOTH infinite
   tags (the NegInf discriminator pairs with
   `test_infinite_lower_rejects_on_access`). This mirrors the backend
   fragment's S1 interval decode exactly. Unknown Extended tags (≥ 3)
   still TError on both views.
4. **Operator set untouched.** The lexer still has no `<`/`<=`; upper
   fences are spelled bound-first. Adding `<`/`<=` would be a grammar
   change beyond this lane's minimum surface; both fence directions are
   already spellable.
5. **Process note:** a temporary scratch probe executable was created in
   `test/karda/` during debugging and deleted before merge; the dune
   registration it briefly required was repaired in commit `bd9cd7751`
   (the full build caught the dropped paren before any test ran). No
   probe remnants remain; no existing test was modified or weakened.
6. Pre-existing full-suite failures are the recorded base set's subset
   (round 2: 10 signatures of the 13 recorded; per COMMON-LAWS they were
   not touched).
7. **Round-2 review dispositions** (dossier
   `lode/critical-review/gap-closure-w2/tk/REVIEW.md`, verdict REVISE):
   F1 (blocking, digest drift) — FIXED, commit `849929e8c`:
   `typed.mli` reconciled in `installed_api_baseline.json`
   (`a1bb300b…` → `1dca9cdb…`), forced `@test/karda/runtest` green with
   `@install` built (§3); F2 (blocking, NegInf-upper semantics) —
   FIXED IN CODE per the controller ruling, commit `7bcd84d`, with the
   discriminating NegInf disjunction proof added and the NegInf
   fail-closed matrix extended; F3 (minor, sanctioned-domains diagnostic
   wording) — recorded, no action, per the ruling. The round-1 §3 claim
   "No new failing signature. All karda executables are green" was
   wrong in the merge-gate configuration (the installed-client test
   self-skips without `_build/install`); corrected throughout this
   revision, which ran the gate in that configuration.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(amends KRD-06/KRD-09/KRD-15/KRD-16; continues the v1.1 numbering with
KRD-41 — the controller owns the file and final numbering).

```markdown
**KRD-41 — Validity upper-bound view and fences (post gap-closure
2026-10-03).** The checked-view idiom covers both validity endpoints:
``tx[`validity;`to]`` reads the effective *finite* upper bound in POSIX ms
— closed ``t`` ("valid through ``t``") reads as ``t``, open ``t`` ("valid
before ``t``") reads as ``t−1`` — the mirror of ``tx[`validity;`from]``
(KRD-06/KRD-09: closed ``t``→``t``, open ``t``→``t+1``). DO: fence the
upper bound bound-first against a literal (or a name bound to one) —
``require["expired";deadline >= tx[`validity;`to]]`` (inclusive through-t)
or, for the vodka ``valid_before(t)`` mapping, STRICT:
``require["expired";deadline > tx[`validity;`to]]`` (KRD-16 mirror law:
the helper's pinned strictness carries over — opshin-contains stays
inclusive on the lower bound with ``tx[`validity;`from]``, vodka
``valid_after``/``valid_before`` stay strict). View-first spellings
(``tx[`validity;`to] >= d``) are sanctioned on the value-view route.
DON'T: read an unbounded interval's upper endpoint as a value — when the
interval's upper bound is infinite (``PosInf``) or degenerate (``NegInf``)
EVERY fence over ``tx[`validity;`to]`` is FALSE (fail-closed: never
substitute the current slot time, never a sentinel integer; a policy
demanding a readable expiry rejects unbounded intervals — net relation
"stronger than the mathematical reading"); DON'T expect ``from`` to
fail-closed the same way — an infinite *lower* bound still REJECTS ON
ACCESS (KRD-06), the asymmetry is pinned by test
(``test/karda/test_karda_validity_upper.ml``); DON'T bound an upper fence
with a datum field on the checked-view route — datum-bound fences still
need the datum-schema products (KRD-15), record the gap. This amends
KRD-15: the validity endpoints are no longer "views beyond the documented
set" (KRD-15(5)/(6) validity row closed for karda).
```
