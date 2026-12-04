# Lane review, round 2 — QR-karda (gap-closure 2026-10-03, fix round)

reviewer: GLM-5.3 (gap-closure qr round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-qr-karda-gap01`, branch
`family/qr-karda-gap01`. Round-1 dossier commit `11f563690` (REVISE, six
findings). Fix round under review: `e3d892286` (code fixes),
`1eb012bc6` (tests), `88c09cb60` (report). Controller rulings read
verbatim in the controller repo:
`lode/language-family/gap-closure-2026-10-03/workflows/qr-revise.dwf.ts`
(the `LANES` array's QR-karda `rulings` string).

## VERDICT: ACCEPT

Every round-1 finding is fixed with the test its ruling demanded, and I
ran those tests and probes myself: the bound integer datum field now
decodes (`unIData` at the use, accept on a satisfying context at the
value level, through the alias chain), the Boolean×unchecked-field
equality refuses located `KARD-E2823` with code and span, and the
doubly-aliased vector fuses transitively and evaluates as the threshold
(the ruling's first arm — "fuse transitively or refuse the alias
located" — the fix took fusion, the stronger endpoint, with a value-level
test). The fix-round diff is three files, all inside the WO ACL,
extension-only in the tests, no trailers, never pushed, fixture pins
byte-identical, sweep REGRESS 0. The report's corrected quantitative
claims re-derive exactly (73 test actions, 154 rows HOLD 53 / IMPROVE
101 / REGRESS 0, 37/37 suite green, and §8's `lk_field_46_558` emission
claim reproduces verbatim). One NEW minor defect was discovered by the
fix worker and DISCLOSED honestly (uncertainty 9: a bound
`tx`signatories` view used as membership's right side double-untags and
would fail every context while check says `ok:`); I reproduced it
exactly as disclosed. It is fail-closed, unattested (0/154 artifacts),
and the report claims nothing false about it — per this campaign's own
round-1 rubric (honest + unattested + no false report claim = MINOR,
cf. round-1 findings 2–3) it is merge-compatible, recorded below as
NF1 for a controller ruling at merge, not a second revise round.

## Per-finding dispositions (round-1 dossier §Findings)

### F1 (BLOCKING — bound int datum field loses unIData): FIXED, verified at code, emission, and value level

- Code: `preferred_repr` now types every `LDatumField` `RData`
  (`src/karda/locked_surface.ml:1059-1066`, with a comment recording
  why), so `CBind` stores the raw Data cell and `emit_as_int`'s `LName`
  branch decodes `RData` names at the use
  (`locked_surface.ml:2062-2066`, unchanged from round 1 — the fix is
  exactly the ruling's "repr RData" arm, one repr row). `preferred_repr`
  has exactly one call site (`locked_surface.ml:2190`, the `CBind` repr
  choice), and direct-use emission pattern-matches `LDatumField`
  directly and is untouched — no previously-green lowering can change.
  The alias chain works because the bind repr inherits through
  `LName n -> env_repr env n` (`locked_surface.ml:2188-2190`).
- Emission (my probe `/tmp/qrk2r2/bound_field.karda`, `d:datum`deadline;
  e:d; require["too early";e>=1000];`, public five-artifact profile):
  `karda check` exit 0 `ok:`; the pretty UPLC has exactly **1**
  `unIData` — line 36 `[(builtin unIData) lk_field_46_558]` — whose
  result feeds line 35
  `[(builtin lessThanEqualsInteger) (con integer 1000) lk_prim_48_559]`.
  This is verbatim the report's §8 F1 post-fix claim (`lk_field_46_558`
  included); round 1 measured 0.
- Value level (the ruling's demanded test, run by me):
  `bound-datum-field-decodes` in the lane suite — accept at deadline
  2000 / reject at 999, plus the `e:d` alias arm — and `assert_accept`
  demands `Eval.is_unit_success`
  (`test/karda/test_karda_locked_route.ml:217-222`), so the accept arm
  genuinely discriminates (the pre-fix raw-Data compare CEK-errors
  rather than accepting). Suite: `Ran: 37 tests in: 2.59 seconds. OK`.

### F2 (MINOR — Boolean×unchecked-field equality crashed unlocated): FIXED by located refusal

- Code: new `ECmp` Eq/Ne arm `(TBool, TUnknown) | (TUnknown, TBool)`
  refuses with `KARD-E2823`, placed after the vector arms and BEFORE
  the bytes arm (`locked_surface.ml:1209-1215`); `known_mismatch`
  returns false for TUnknown pairs so the arm is reachable, and the
  ordering-op path already refused non-int-family operands. Chose
  refusal over runtime validation (no pinned Boolean wire encoding) —
  within the ruling's disjunction.
- Probe (`/tmp/qrk2r2/bool_field.karda`, `require["sealed";
  datum`isSealed=1b];` on ReferenceNftDatumV1): `karda check` exit 1
  with `KARD-E2823 line 4, column 34-line 4, column 35: this comparison
  joins a Boolean with an unchecked datum field; no Boolean wire
  encoding is pinned …` — code AND position (was the bare
  `emit_as_int on a non-integer operand` crash).
- Test run by me: `bool-datum-field-equality` asserts code + `line 4,`
  (`assert_refusal_at`, `test_karda_locked_route.ml:253-260`), green in
  the 37.

### F3 (MINOR — doubly-aliased vector crashed unlocated): FIXED by transitive fusion (the ruling's first arm)

- Code: `EReduce`'s `vector_of` walks `LName` chains through the check
  env to the underlying `LInVec` (`locked_surface.ml:1271-1284`);
  termination is sound because `check_body` builds the env sequentially
  (a binding only sees earlier names, `locked_surface.ml:1494-1498`).
  Note on the probe demand as phrased in my charter ("must refuse
  located KARD-E2823 et al"): the controller ruling's verbatim text is
  "fuse transitively **or** refuse the alias located" — the fix took the
  fusion arm, which is the stronger endpoint and carries a value-level
  threshold test; I verified against the ruling.
- Probe (`/tmp/qrk2r2/alias_vec.karda`, `a:(datum`signatories) in
  tx`signatories; b:a; count:+/b;` on MultiSigDatumV1): `karda check`
  exit 0 `ok:` (was the bare `unbound name b` crash); pretty UPLC
  carries the fused fold (unListData 2 = the two legitimate list
  extractions, unBData 1 = the walk's element validation, unIData 1 =
  the threshold compare).
- Test run by me: `doubly-aliased-vector-fuses` — 2-of-3 accept /
  1-of-3 reject at the value level, green in the 37.

### F4 (MINOR, report accuracy — "69 executables"): FIXED

- Recounted statically at the round-2 head: the `(tests (names …))`
  stanza lists **48** executables, individual `(test …)` stanzas **25**,
  total **73** test actions — exactly the report's corrected §3 (which
  also corrects the suite count to 37 and notes the numbering repair;
  headings §4–§9 confirmed in order). The suite count 37 is what my
  direct run printed.

### F5 (INFORMATIONAL — textual `owns` gate): waived per controller ruling, recorded

- Ruling: "INFORMATIONAL (record only) … note in the report". Recorded
  as uncertainty 8 in §7 (with the round-1 evidence recap). No code
  change — matches the ruling. Present and accurate.

### F6 (NOTED — `output_file` ignored): admission stands per ruling

- Recorded as uncertainty 5 in §7; ruling: "output_file admission
  stands". Unchanged, honest.

## New findings (round-2 diff scope)

### NF1 (MINOR — disclosed by the lane as uncertainty 9, verified by me): a bound `tx`signatories` view double-untags at membership's right side — check green, residual fails every context

`emit_as_list`'s `LName` branch applies `PUnListData` unconditionally
(`locked_surface.ml:2084-2085`) while the `LTxSignatories` binding it
aliases already emits the UNTAGGED list — `RData` covers both tagged
(datum fields) and untagged (tx views) values, so the unconditional
untag is wrong for the latter. My probe
(`/tmp/qrk2r2/alias_sigs.karda`: `s:tx`signatories;
require["unauthorized";(datum`beneficiary) in s];`): `karda check`
exit 0 `ok:`, and the pretty UPLC carries TWO nested `unListData` at
lines 71/73 — exactly the report's disclosed reproduction, line numbers
included (`QRkarda-REPORT.md` §7.9). `unListData` on a list value is a
CEK evaluation error, so the residual rejects every context (never
accepts a bad spend — fail-closed). Same disease class as round-1 F1
but WITHOUT its aggravator: the report's semantics table makes no claim
that the bound-view shape works — §7.9 states plainly that it does not,
and my corpus grep confirms unattested (0/154 artifacts bind
`:tx`signatories`; 0 bind `:datum` views). Per the campaign's own
round-1 rubric this is MINOR. The fix worker stayed inside the round-2
mandate ("the dossier's findings only") and recorded it for a controller
ruling, as the revise workflow's honesty law prescribes. Disposition I
recommend to the controller at merge: a one-line-class fix inside the
ACL (`emit_as_list`'s `LName` branch consulting the repr lattice the way
`emit_as_int` does, or a located refusal for bound-view list operands);
note the `+/s` reduce path shares `emit_as_list` and the disease.

### NF2 (NIT): duplicated prose in §7.8 — "…a future widening of the
gate" appears twice in succession (`QRkarda-REPORT.md:297-299`).
Cosmetic.

### NF3 (NIT): the test-file header diff re-indents the (d) comment
block with tabs and orders the new (f) block before (e) — comment-only,
no assertion touched.

## Checks I ran (worktree, round-2 head 88c09cb60)

1. **Scoped gates**: `DUNE_CACHE=enabled direnv exec . dune build -j 1`
   → exit 0. `DUNE_CACHE=enabled direnv exec . dune test -j 1
   test/karda/` → exit 0 (silent, cache-clean); forced rerun
   `dune test -j 1 --force test/karda/` → exit 0, every suite `OK`
   (tails: `Ran: 130 tests … OK`, `Ran: 22 tests … OK`, `Ran: 10 tests
   in: 8.31 seconds. OK`, …). Direct lane suite
   `dune exec test/karda/test_karda_locked_route.exe` → exit 0, tail
   `Ran: 37 tests in: 2.59 seconds. OK`. The full-repo suite and the
   `base-test-failures.txt` reconciliation remain the controller's
   merge step per the round-1 charter — the report's "zero NEW
   signatures" claim is recorded, not re-verified by me.
2. **Ruling-demanded probes** (sources and logs under `/tmp/qrk2r2/`):
   bound-field check `ok:` + `unIData`=1 at the use feeding
   `lessThanEqualsInteger`; bool-field exit 1 `KARD-E2823 line 4, column
   34-line 4, column 35`; alias-vector check `ok:` with the fused fold;
   value-level accept/reject matrices green in the 37-case suite (run
   above).
3. **COMMON-LAWS fixture pin check** (quoted): the five sha256 digests
   are byte-identical to the report's pins —
   `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
   family_vesting_claim.cabol`, `3a8ae2ce…36196 …pascard`,
   `964b9604…49d9 …abas`,
   `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
   …karda`, `a806be07…2ff5 …clog`. Route exits: `cabol parse` 1
   (`error: [CABOL-SYNTAX-ERROR] …:10:36`), `pascard parse` 1
   (`PASC-E2001`), `adabasic parse` 1 (`ABAS-E2101`), **`karda check`
   0 (`ok: …`)** — the WO's controller-ruled flip, confirmed against
   `WO-QR-karda.md` §"SUCCESS CRITERION — DIFFERENT FROM COMMON-LAWS"
   read in the controller repo — and `cardalog check` 1
   (`CLOG-LC2-E-PARSE`). Recorded route rejections unchanged.
4. **Route sweep**: `DUNE_CACHE=enabled direnv exec . python3
   scripts/test/family/route_sweep.py --langs karda` → exit 0, tail
   `sweep: 154 rows  HOLD 53  IMPROVE 101  REGRESS 0` — the report's
   numbers exactly.
5. **Report accuracy spot-checks** (re-derived, all match): 73 = 48 + 25
   test actions (static recount of `test/karda/dune`); sweep
   154/53/101/0; lane suite 37/37 OK; §8's `unIData count: 1` +
   `[(builtin unIData) lk_field_46_558]` reproduced verbatim; §7.9's
   double-untag (unListData ×2 at pretty lines 71/73, check `ok:`)
   reproduced verbatim; §7.9's unattested claim (0/154 corpus bindings
   of `:tx`signatories`) reproduced.
6. **Fix-round diff hygiene**: `git diff --name-only 11f563690..HEAD` →
   exactly `src/karda/locked_surface.ml`,
   `test/karda/test_karda_locked_route.ml`, and the lane report — all
   inside the WO ACL (`WO-QR-karda.md:52`: `src/karda/`, `test/karda/`,
   the report path); no ACL amendment claimed or needed. Test diff is
   extension-only: three new test functions + suite-list additions; the
   only existing lines touched are header-comment re-indentation (NF3);
   no assertion modified or weakened. Lane-wide
   `git diff --stat b85d08649..HEAD` → 7 files (round-1's 6 + the
   round-1 review dossier), insertions-only apart from the round-1
   verified dune/surface hooks. (The charter's
   `integration/corpus-idiomatic-translation-20260917..HEAD` range is
   not the lane diff: that ref has advanced past the lane branch point
   with other lanes' merges, so the diff reverses their content;
   `b85d08649..HEAD` is the lane range, `b85d08649` confirmed an
   ancestor of the integration branch.)
7. **Git hygiene**: `git log --format='%H%n%B' 11f563690..HEAD | grep
   -iE "co-authored|generated-by|assisted-by|signed-off"` → no matches;
   `git branch -r --contains HEAD` → empty (never pushed);
   `git status --porcelain` → clean.
8. **Corpus untouched**: the 154 karda artifacts under
   `examples/corpus-idiomatic/cardano-2026-08-29/` only read/grepped.

## Honesty of the report

The round-2 report is accurate everywhere I re-derived it, including the
four quantitative corrections and the emission-level claims (F1's
`lk_field_46_558`, §7.9's lines 71/73). The one new defect it contains
is self-reported with an exact reproduction before I found it — the
opposite of a hidden limitation. The controller should rule on NF1 at
merge; nothing in this lane blocks the merge.
