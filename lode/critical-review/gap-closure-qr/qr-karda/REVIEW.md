# Lane review — QR-karda (gap-closure 2026-10-03, W3-QR route landing)

reviewer: GLM-5.3 (gap-closure qr lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-qr-karda-gap01`, branch
`family/qr-karda-gap01`, range `b85d0864..HEAD` (4 commits, 6 files:
`src/karda/locked_surface.ml` new 2380 lines, `src/karda/surface.ml` +11,
`src/karda/dune`, `test/karda/test_karda_locked_route.ml` new 763 lines,
`test/karda/dune`, the lane report).

## VERDICT: REVISE

The lane's law compliance, its gate/test discipline, and every attested
locked-surface form are solid — the fixture flips 1→0 with bytes pinned,
the per-form gate never reroutes canonical programs, the route sweep is
IMPROVE 101 / HOLD 53 / REGRESS 0 exactly as reported, and the value-level
CEK tests are genuinely semantic. But the new checker accepts three
shapes (unattested by the corpus, but accepted, not refused) whose
lowering is wrong or crashes unlocated; one of them silently produces a
residual that fails on EVERY context while `check` reports `ok`, which
contradicts the report's own semantics table. All three fixes are small
and inside the ACL — this is a revise round, not a rejection.

## Findings

### 1. BLOCKING — an integer-family datum field bound to a name loses its `unIData` decode: `check` is green, the residual fails on every context

`d:datum`deadline; require["m";d>=100];` checks clean (CLI `karda check`
exit 0, `ok:`), but the emitted UPLC feeds the RAW datum field (a Data
value) straight into the integer comparison — no `unIData`:

- probe `/tmp/qrk/bound_field.karda` compiled via the public profile:
  `/tmp/qrk/bf.pretty` line 34 is
  `[(builtin lessThanEqualsInteger) (con integer 100) lk_field_46_526]`
  where `lk_field_46_526` is bound at line 31/35 from
  `(force (builtin headList)) tl_51_525` — the datum fields list cell,
  i.e. Data. `grep -c unIData /tmp/qrk/bf.pretty` = **0**.
- control: the same field used directly (`datum`deadline>=100`, the
  fixture's own shape) decodes correctly — `/tmp/qrk/fixture.pretty` has
  **2** `unIData` (lines 112 and 145, the latter `[(builtin unIData)
  lk_field_67_4540]` on the datum field).
- Cause: `preferred_repr` types an int-family datum field `RInt`
  (`src/karda/locked_surface.ml:1058-1061`) while `emit_expr` for
  `LDatumField` binds the raw Data cell (`locked_surface.ml:1934-1936`);
  `emit_stmts`' `CBind` stores that raw value under the `RInt` repr
  (`locked_surface.ml:2161-2176`), and `emit_as_int` passes `RInt` names
  through WITHOUT `unIData` (`locked_surface.ml:2040-2044`) — unlike the
  direct `LDatumField` path which decodes (`locked_surface.ml:2045-2047`).
  In the CEK, `lessThanEqualsInteger` on (Integer, Data) is an
  evaluation error: the script fails for every context (an
  always-rejects validator) even though the route accepted it.
- This contradicts the report's semantics table row for `datum`field`
  ("`access_field_at datum_flds index` (UnIData at integer uses)",
  `QRkarda-REPORT.md:60`) — the UnIData is skipped exactly when the field
  is bound to a name first.
- Not attested anywhere: I grepped all 154 corpus karda artifacts for
  bare-view bindings — zero (the only `name:datum\`…`/`name:tx[…` shapes
  are full expressions: `signed:(datum`signers) in tx`signatories` at
  CU-061:115, CU-144:87 and `after:tx[`validity;`from]>expiration` at
  CU-166:105). The fixture does not bind fields; the lane's tests do not
  cover it. So no IMPROVE row is currently wrong — but the grammar the
  checker accepts is wider than the attestation, and on that accepted
  region the lowering is silently wrong.
- Fix directions (lane's choice): materialize int-family datum-field
  bindings decoded (`unIData` at bind time), or type their repr `RData`
  so `emit_as_int` decodes at the use site; then add a value-level test
  (bind → compare → accept/reject matrix).

### 2. MINOR (fix in the same round) — Boolean/unrecorded datum field equality crashes at compile time with NO code and NO position

`require["sealed";datum`isSealed=1b];` (ReferenceNftDatumV1 has a
`T_bool` field `isSealed`, `src/family_datums/family_datums_data.ml:924`)
exits 1 with the bare internal message
`locked_surface: emit_as_int on a non-integer operand` — no `KARD-E28xx`,
no `line/col`. Probe: `/tmp/qrk/bool_field.karda` →
`karda check` exit 1, message verbatim above.

- Path: `ty_of_ftype` maps `T_bool`/`T_data`/`T_value` to `TUnknown`
  with the header claim "every use validates at runtime instead of
  guessing a shape" (`locked_surface.ml:1035-1047`); but `TUnknown ×
  TBool` equality falls through `ECmp`'s Eq branches to the integer
  comparison (`locked_surface.ml:1204-1209`), and `emit_as_int` on
  `LBool` hits the catch-all `invalid_arg` (`locked_surface.ml:2048`).
  That is a compile-time crash, not runtime validation, and it is
  unlocated — violating the WO's located-diagnostic law (method
  constraint 4c / COMMON-LAWS "Value-level tests" positions clause) and
  the module's own documented intent.
- Not attested (the census's 53 rejections contain no such class; all
  are E2832/E2830/E2826/unchanged), fail-closed in effect — but it must
  either refuse located (`KARD-E2823`-class) or lower to a real runtime
  validation.

### 3. MINOR (same round) — a doubly-aliased membership vector crashes unlocated: `locked_surface: unbound name b`

`a:(datum`signatories) in tx`signatories; b:a; count:+/b;` (MultiSigDatumV1)
exits 1 with the bare `locked_surface: unbound name b` (probe
`/tmp/qrk/alias_vec.karda`). The vector fusion in `EReduce` follows only
ONE alias level (`locked_surface.ml:1260-1274`); the second-level `LName`
is never materialized (`CBind` on `TBoolVec` skips emission,
`locked_surface.ml:2162-2166`), so `env_var` raises
(`locked_surface.ml:1872-1875`). Fail-closed, unattested (the corpus
reduces the directly-bound vector, as the lane's green CU-144 test does),
but again an internal unlocated crash on a shape the checker accepted.
Single-level aliasing (`b:a; require["m";b]`) refuses located with
`KARD-E2822` as it should; the checker+lowering pair should either fuse
transitively or refuse `b:a` located when `a` is a vector.

### 4. MINOR (report accuracy) — test-evidence prose says "69 executables"; the dune file registers 73

`QRkarda-REPORT.md:74` claims `dune test -j 1 test/karda/` = "69
executables OK". My static count of `test/karda/dune` is 73 test actions
(48 in the `(tests (names …))` stanza + 25 individual `(test …)` stanzas).
All load-bearing claims verify (scope exit 0; the new suite `Ran: 34
tests … OK`), so this is prose drift only — but the controller's
failure-set reconciliation should use the real number.

### 5. INFORMATIONAL — the `owns` gate is textual, not string-literal-aware

`Locked_surface.owns` (`locked_surface.ml:932-984`) scans raw text
(slash-comment aware only). A pre-lock program that merely CONTAINS
`PlutusV3.spendingValidator[` inside a string literal would be claimed by
the locked route and then rejected by its parser — a theoretical
additive-only violation. No attested instance exists: the sweep shows
REGRESS 0 over all 154 karda rows, the FC00–FC07 regression test is
green, and my CLI A/B of FC03 `port.karda` (worktree vs the un-merged
controller checkout) is identical (`ok:` exit 0 both sides). Recording it
so a future lane doesn't widen the gate without token-awareness.

### 6. NOTED, admitted and accurate — `output_file` is ignored on the locked route

`Locked_surface.compile` does `ignore output_file`
(`locked_surface.ml:2353-2355`); the report admits it (uncertainty 5,
`QRkarda-REPORT.md:241-246`). I verified the practical impact: the public
five-artifact profile on the locked fixture compiles with exit 0 and the
CLI itself writes all five artifacts (`.uplc` 8687 B, `.pretty`, `.map`
8698 B, fingerprint, blueprint) — only the source-map `file` stamping
convention differs. Honest, scoped, acceptable for this round.

## Checks I ran (all in the worktree unless stated)

1. **Diff/ACL**: `git diff --stat b85d0864..HEAD` → 6 files, all inside
   the WO ACL (`src/karda/`, `test/karda/`,
   `lanes/QRkarda-REPORT.md`); `git diff` over `src/family_datums/`,
   `src/parser/`, `src/cps/`, `src/kernel/`, `src/backend/` → empty;
   `cabol.family_datums` pre-exists at base (`git ls-tree b85d0864
   src/family_datums/`). No ACL amendment was needed; none is claimed;
   the cabol-lane amendment `dwfq-2d399863-1` is N/A for karda (this
   lane touches no substrate).
2. **Fixture pins** (COMMON-LAWS commands, run myself): the five sha256
   digests match the report's pins AND the integration branch bytes
   byte-for-byte (`ad279f33…d0b6153` for the karda fixture). Route
   exits: `cabol parse` 1 (`CABOL-SYNTAX-ERROR …:10:36`), `pascard
   parse` 1 (`PASC-E2001`), `adabasic parse` 1 (`ABAS-E2101`), **`karda
   check` 0 (`ok: …`)** — the controller-ruled flip, `cardalog check` 1
   (`CLOG-LC2-E-PARSE`). Pre-merge control: the controller checkout
   (which does not contain this lane — `git merge-base --is-ancestor`
   exit 1) still rejects the fixture with the recorded baseline
   verbatim (`karda syntax line 1, column 1-line 1, column 1: unexpected
   character`), proving the flip is this lane's doing.
3. **Git hygiene**: `git log --format='%H%n%B'` over the range greps
   clean for `co-authored|generated-by|assisted-by|signed-off` (no
   trailers); `git branch -r --contains HEAD` → empty (never pushed);
   `git status --porcelain` → clean.
4. **Tests (D)**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` →
   exit 0; `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/`
   → exit 0; `dune exec test/karda/test_karda_locked_route.exe` →
   `Ran: 34 tests in: 0.97 seconds. OK`. The suite is genuinely
   value-level: compile → `Eval_reference.evaluate_validator_with_data`
   accept/reject matrices on real spending ScriptContexts (signer
   in/out/empty/none; closed/open lower-bound ticks 1999/1998/2000;
   strict-vs-inclusive fence discrimination; datum absent/wrong
   tag/wrong arity/non-spending ScriptInfo fail-closed; 2-of-3 threshold
   count), located-diagnostic asserts on code AND `line N,`, fixture
   sha256 pin asserted in-test, FC00–FC07 regression over all 13
   canonical karda examples. Test-file diff is extension-only (names
   list extended, new file added; no existing test modified). The full
   serialized repo suite and the `base-test-failures.txt` reconciliation
   were NOT run by me (controller's merge step, per the review charter);
   the report's `a4g-fc05-residual:12` non-reproduction is therefore
   recorded but unverified.
5. **Per-form gate (B)**: `owns` keys on three concrete spellings only
   (`imports:` at line head, the two `PlutusV3.*Validator[` combinators,
   a line-head `name:{[` lambda) with slash-comment skipping
   (`locked_surface.ml:964-984`); no mode flag; `compile_body` exempts
   `Expected` (flagship) control (`src/karda/surface.ml:3029-3035`).
   Malformed probes (my own, not the tests'): a canonical COBOL-ish
   program rejects on the PRE-LOCK route with the pre-lock diagnostic
   (`karda syntax line 1, column 16 … expected ':' after binding name`,
   no E-code) — the canonical route is untouched; a locked program with
   a `%` comment rejects `KARD-E2800 line 1, column 1-…`; a locked
   program with an unknown name rejects `KARD-E2821 line 3, column
   15-26`.
6. **Corpus spot-checks (B)**: 6 units against their VERIFICATION.md
   baselines (all record `exit: 1, parse-rejected-route-prelock`):
   CU-001 (comments-only) exit 1 with the baseline diagnostic
   `karda vector: empty` verbatim — route behavior unchanged; CU-005,
   CU-039, CU-144 exit 0 (`ok:`) — the expected IMPROVE direction,
   including the CU-039 `waitTime+lockTime` addition artifact and the
   CU-144 threshold artifact; CU-043 exit 1 `KARD-E2826 line 300, column
   54-… unknown datum key 'marketOpen'` and CU-052 exit 1 `KARD-E2832
   … applies none` — matching the report's census classes verbatim.
7. **Route sweep (B)**: `python3 scripts/test/family/route_sweep.py
   --langs karda` → exit 0, `154 rows  HOLD 53  IMPROVE 101  REGRESS 0`
   — exactly the report's numbers.
8. **Validity walk (C)**: compared `locked_surface.ml:1578-1717` against
   `value_view.ml:1195-1310` line by line — a faithful mirror: same
   field indices (`P.Interval.lower/upper_bound_idx`,
   `Bound.constr_idx`), same closure decode (Bool data, tag 1 = closed),
   same open adjustment (lower +1/upper −1), same Extended dispatch
   with upper-NegInf → infinite and lower reject-on-access; wire
   constants verified against `src/common/plutus_v3.ml:109-134`. The
   boundary-tick CEK tests empirically confirm the walk.
9. **Probes for findings 1-3** (sources under `/tmp/qrk/`, outputs
   cited in the findings): bound int datum field, bool-field `=1b`,
   double-aliased vector; plus the fixture/bound-field `unIData` counts
   in the emitted pretty UPLC.

## Honesty of the report

The report is candid and its claims reproduce: the flip, the pins, the
sweep numbers, the census classes (E2832/E2830/E2826/unchanged), the
admitted `output_file` gap, the no-export posture ruling request, and
the base-failure reconciliation note are all accurate where I could
verify them. The one inaccuracy is the semantics-table claim refuted by
finding 1 (`UnIData at integer uses` — false through a binding) and the
"69 executables" prose (finding 4). Findings 1-3 are NOT hidden — they
are outside the attested corpus, so the author's census could not see
them — but finding 1's shape is accepted surface, and the report's table
claims it works, so it must be fixed or refused before merge.
