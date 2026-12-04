# Lane M-A round-2 review — gap-closure W2 (adabasic mul/div/mod)

reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ma-gap01`, branch `family/ma-gap01`.
Round-1 dossier: `a49a5aef2` (`REVIEW.md`, this directory). Fix round =
`a49a5aef2..HEAD` = 3 commits (`c19f2c796` F1, `1474078eb` F2, `8eeeb151c`
report). Whole lane = `ac04a625e..HEAD`. Reviewed 2026-10-04. Every check
below was executed in this session unless marked "author-claimed, not run".

## Verdict

**REVISE** — one new blocking finding. Both round-1 findings were addressed
in good faith and both ruling-demanded probe behaviors are genuinely restored
(I re-derived P1/P2 base behavior myself in a detached worktree at
`ac04a625e`: P1 stays `ABAS-E2401`, P2's artifact is byte-identical
`4665940e…c7bd09`, 19052 bytes), F2 is fully fixed and tested, the gates are
green, and the report's honesty corrections are real. But the F1 guard —
"≥1 COMPUTE bind" — is implemented as "≥1 `Core.Bind` with Let kind"
(`adabasic_canonical_cli.ml:775-779`), and the **pre-lane `LET name = expr`
statement elaborates to exactly that same node** (`basic_check.ml:727-729` →
`bind_checked_declaration` → `Bind`, `kind = Let`). A body spelled entirely
with legacy surface (`LET X = A + 1` + `REQUIRE X >= A` + `ACCEPT`, no
COMPUTE, no MOD, no `*` or `/`) was `ABAS-E2401`-rejected at base and now
compiles through the lane's plan at HEAD. That is the identical
rejected-stays-rejected class round 1 ruled blocking
(`COMMON-LAWS.md:41-44`), and the report's post-fix claim "the plan lands
only bodies that use the new COMPUTE form" (`MA-REPORT.md:117-118`) is false
for it. Small, well-scoped fix; everything else can stand.

## Round-1 finding dispositions

### F1 (blocking, additive-only breach) — probes fixed and pinned; guard incomplete → new finding N1

Demanded by the controller ruling (verbatim,
`workflows/w2-revise.dwf.ts` M-A entry): "Fix: require >=1 COMPUTE bind in
the walk; pin tests for both reviewer probe shapes (P1 … stays
ABAS-E2401-rejected; P2 … keeps its base purpose-guarded artifact)."

- **P1 — fixed and verified.** `dune exec adabasic -- compile
  /tmp/ma-probe/p1.abas` at HEAD `8eeeb151c`: **exit 1**, diagnostic
  `/tmp/ma-probe/p1.abas:6:1: error: [ABAS-LOWER] [ABAS-E2401] checked
  validator body has no supported AdaBasic lowering`, no artifacts written.
  I re-ran the same compile in a detached worktree at base `ac04a625e`
  (built there myself): **exit 1, same E2401** — identical behavior.
- **P2 — fixed and verified byte-level.** At HEAD: **exit 0**, 19052 bytes,
  sha256 `4665940ea40a0452520f117425068f29277af2d766f481beca171cd784c7bd09`.
  `cmp` against the round-1 reviewer's preserved `/tmp/ma-probe/p2-base.uplc`:
  byte-identical; `cmp` against my own independently compiled base artifact
  (detached worktree at `ac04a625e`, same probe source): **byte-identical**
  (same sha256). The purpose guard is the legacy route's; the pin test also
  proves at runtime that a Spending context succeeds and a Minting context
  fails (`test_ma_arith_operators.ml:362-419`, green in my forced run).
- **Pin tests — present, as demanded.**
  `test/adabasic/test_ma_arith_operators.ml:362` (P2,
  `…accept_only_keeps_legacy_purpose_guard`: legacy route version marker,
  `ifThenElse` guard branch, >1000-byte artifact, Spending-accepts /
  Minting-rejects) and `:422` (P1, `…comparison_only_stays_e2401`: artifacts
  must be `None` with an `[ABAS-E2401]` diagnostic); registered at `:733-736`;
  ran green in `dune runtest test/adabasic --force -j 1` (`Ran: 24 tests …
  OK`). Report claims for these two probes (`MA-REPORT.md:19-23, 239-243`)
  re-derived true.
- **Guard — incomplete.** The walk's Bind arm
  (`adabasic_canonical_cli.ml:775-779`) accepts any `Core.Bind` with
  `kind = Let`, `typ = Integer`, arith value; `COMPUTE` elaborates to that
  (`basic_check.ml:1297-1327`, `kind = Basic_core.Let` at `:1316`) **and so
  does legacy `LET`** (`basic_check.ml:727-729`), whose statement form is
  pre-lane (`syntax_parser.ml:122` and `:458` at base `ac04a625e`;
  elaboration at base `basic_check.ml:695`). Result: finding N1 below. F1's
  own two probe shapes are fixed; the finding's law ("a program that was
  rejected stays rejected unless it uses the new forms") is still violated
  through the LET spelling, and the report asserts it is not
  (`MA-REPORT.md:117-118`).

### F2 (minor, negated-zero literal detection) — fixed, tested, verified

- Code: `basic_check.ml:427-433` — `literal_zero` looks through
  `Unary ((Negate | Positive), inner)` recursively (nested spellings
  included), matching the ruling's "extend if cheap" branch.
- Test: `test_ma_arith_operators.ml:522`
  (`check-negated-zero-divisor-located`): pins code `ABAS-E2262` at line 5
  column 24 (the `-` position), plus `MOD -(0)`, `MOD +(0)`, `/ -(-(0))`,
  `/ +(0)`, and the still-checking dynamic `A / -(B)`; registered at
  `:740`; green in my forced run.
- CLI probe (run by me): `A / -(0)` at HEAD →
  `f2neg.abas:5:24: error: [ABAS-E2262] / by the literal 0 can never
  succeed; use a non-zero divisor …`. Non-zero negated literals are
  untouched (guard fires only for `Divide`/`Mod` with `literal_zero`,
  `basic_check.ml:436-438`).

No round-1 finding was silently dropped; no waiver applies (the M-A ruling
demands both fixes; F2's "else disclose" branch was not needed).

## New findings (this round's diff: `a49a5aef2..HEAD`)

### N1 (blocking, additive-only) — the ≥1-bind floor admits legacy `LET` binds; a pure-legacy program flips rejected→accepted

Probe P3 (no new form anywhere — `PARAMETER`, `LET`, `+`, `>=`, `ACCEPT` are
all pre-lane surface):

```basic
CONTRACT P3
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER A AS INT
LET X = A + 1
REQUIRE X >= A
ACCEPT
END VALIDATOR
END CONTRACT
```

- At base `ac04a625e` (my detached build): **exit 1**, `p3.abas:5:1: error:
  [ABAS-LOWER] [ABAS-E2401] checked validator body has no supported AdaBasic
  lowering` — it checks clean and was rejected only at lowering, exactly the
  pre-lane state this lane's §1 describes.
- At HEAD `8eeeb151c`: **exit 0**, 415-byte artifact containing
  `addInteger` + `lessThanEqualsInteger`, binder `adabasic_computed_1_9`,
  the `ifThenElse … (error)` accept shape — i.e. the lane's
  parameterized-arithmetic plan, not a legacy route.

Mechanism: legacy `LET` elaborates to `Core.Bind({kind = Let; typ =
Integer; …}, Binary (Add, …))` (`basic_check.ml:727-729` →
`bind_checked_declaration` `:806-826`), which satisfies the walk's Bind arm
(`adabasic_canonical_cli.ml:775-779`) — `is_arith_expression` includes
`Add`/`Subtract` (`:741-749`). The plan therefore still lands programs that
use no new form, against `COMMON-LAWS.md:41-44` ("a program that was
rejected stays rejected unless it uses the new forms") — the same class and
the same law round-1 F1 was ruled blocking for. Scoping evidence: the
DIM+Assign spelling (`DIM X AS INT` / `X = A + 1` / same legs) elaborates to
`Declare`+`Assign` (no `Bind`) and stays `ABAS-E2401` at **both** base and
HEAD (probe P4, run both sides) — the hole is exactly the `LET` bind.

Not disclosed: `MA-REPORT.md:117-118` claims "the plan lands only bodies
that use the new COMPUTE form (≥1 bind, pinned by the round-2 P1/P2
tests)"; §6.2 (`:306-313`) repeats the corrected-level claim. Both are false
for LET bodies. (After a round-1 honesty finding on exactly this section,
an inaccurate restatement of the additive-only claim is why this is REVISE
rather than a waived edge.)

Fix direction (cheap, inside the ACL): make COMPUTE-distinguishable at
elaboration — e.g. a `Compute` binding kind (or a marker) set only by the
`Compute` arm (`basic_check.ml:1297-1327`; `basic_core.ml` is in the lane
ACL) — and require that marker in the plan's Bind arm; add the P3 pin test
(`LET`-arith body stays `ABAS-E2401` with no artifacts). Then re-run the
adabasic scope and correct §2/§6.2 again.

No other new findings: the rest of the fix diff is exactly F1+F2 plus the
report; nothing else changed behavior.

## Fix-round diff review (hygiene)

- **Paths / ACL**: `git diff --name-only a49a5aef2..HEAD` = exactly
  `lanes/MA-REPORT.md`, `src/adabasic/adabasic_canonical_cli.ml` (12+/8−),
  `src/adabasic/basic_check.ml` (7+/0−), `test/adabasic/
  test_ma_arith_operators.ml` (174+/0−) — all inside the WO-M-A ACL
  (`src/adabasic/`, `test/adabasic/`, the report). Per-commit: `c19f2c796`
  = code+tests, `1474078eb` = code+tests, `8eeeb151c` = report only. No
  ledger, corpus, `test/family/locked_fc01/`, register, or `flake.nix`
  paths. Whole-lane `ac04a625e..HEAD` adds only `src/adabasic/**`,
  `test/adabasic/**`, the report, and the round-1 dossier itself.
- **Additive-only / no weakened assertions**: test diff is additions-only
  (174/0). The 8 deleted code lines are the lane's own round-1 recognizer
  being replaced by the guarded walk (the fix itself). The report's 15
  deleted lines are all strengthen-and-replace (21→24 cases, "COMPUTE binds
  +…" → "at least one COMPUTE bind … (the ≥1-bind floor…)", parse-level →
  compile-level additive-only claim); no assertion was weakened.
- **Trailers**: `git log --format='%B' a49a5aef2..HEAD | grep -inE
  "co-authored|generated-by|assisted-by|signed-off|…-by:"` → no matches
  (grep exit 1). Configured identity only.
- **Not pushed**: `git status -sb` → `## family/ma-gap01`, no upstream;
  worktree porcelain clean; no stray files at the worktree root.
- **Fixture pins (COMMON-LAWS §"Fixture pin check", run myself)**:
  `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
  pascard,abas,karda,clog}` — base (detached `ac04a625e`) vs HEAD: `diff`
  empty; digests match the report table verbatim:
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  (.cabol), `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`
  (.pascard), `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`
  (.abas), `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
  (.karda), `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
  (.clog). Route exits at HEAD, in COMMON-LAWS order: **1 / 1 / 1 / 1 / 1**
  (`cabol parse`, `pascard parse`, `adabasic parse`, `karda check`,
  `cardalog check`) — the recorded pre-lock baseline holds.
- **Scope creep**: none. No files beyond the findings + report; no
  substrate, register, or harness edits; the extra `test/family` gate is a
  check the report ran, not an edit.

## Report accuracy spot-checks (three quantitative claims re-derived)

1. **§3 "24 cases after round 2 (21 round-1 + 3 round-2 pins)" and the gate
   tail `Ran: 24 tests … OK`** (`MA-REPORT.md:123-124, 214-215`) — TRUE:
   my forced run prints `Ran: 12 tests in: 0.21 seconds. OK` / `Ran: 24
   tests in: 0.17 seconds. OK` / `Ran: 10 tests in: 0.36 seconds. OK`,
   exit 0; the three new pins are in the suite (`:733-736`, `:740`).
2. **§3 round-2 gates: P2 artifact 19052 bytes, sha256 `4665940e…c7bd09`,
   byte-identical to base** (`MA-REPORT.md:240-243`) — TRUE, re-derived
   independently at both ends (detached base build vs HEAD build, `cmp`
   clean; also identical to the round-1 preserved artifact).
3. **§3 "154 recorded adabasic entries … HOLD=154, REGRESS=0"**
   (`MA-REPORT.md:244-246`) — TRUE: I replayed all 154
   `"language": "adabasic"` records of `sweep-stage0-baseline.jsonl`
   through `dune exec adabasic -- parse` at HEAD: **HOLD=154 REGRESS=0**
   (recorded exits are all 1; all 154 exited 1).

Additionally verified: the report's scoping claim that every suite linking
`cabol.adabasic` is `test/adabasic` + `test/family` (grep over `test/*/dune`:
only those two reference adabasic; the four out-of-scope `.ml` files
mentioning "adabasic" are comments/string literals —
`test/pascard/legacy_regression/residual_sc_surface.ml:1010`,
`test/reg_M56_canonical_hex_decode.ml:5,28`,
`test/backend/test_residual_sc_fragment.ml` scope-name strings,
`test/cardalog/test_cardalog.ml:8646`). The one report claim falsified is
the COMPUTE-only plan claim (N1 above).

## Checks run (commands + output tails)

1. `DUNE_CACHE=enabled direnv exec . dune build -j 1` (worktree) →
   **exit 0**.
2. `DUNE_CACHE=enabled direnv exec . dune runtest test/adabasic --force
   -j 1` → **exit 0**; tail: `Ran: 12 tests in: 0.21 seconds. OK` /
   `Ran: 24 tests in: 0.17 seconds. OK` / `Ran: 10 tests in: 0.36 seconds.
   OK`.
3. `DUNE_CACHE=enabled direnv exec . dune runtest test/family --force -j 1`
   → **exit 0**.
4. Ruling probes (see F1 dispositions): P1 HEAD exit 1 `ABAS-E2401`; P1
   base exit 1 `ABAS-E2401`; P2 HEAD exit 0 19052 bytes
   `4665940ea40a0452520f117425068f29277af2d766f481beca171cd784c7bd09`;
   P2 base (my detached build at `ac04a625e`) same sha, `cmp` byte-identical.
5. New-finding probes: P3 base exit 1 `ABAS-E2401` vs HEAD exit 0 (415-byte
   plan artifact, `addInteger`+`lessThanEqualsInteger`); P4 (DIM+Assign)
   exit 1 `ABAS-E2401` at both base and HEAD.
6. F2 CLI probe: `A / -(0)` → `ABAS-E2262` at `5:24`.
7. Fixture pin check (digests + five route exits) — quoted in the hygiene
   section: base==HEAD, exits 1/1/1/1/1.
8. 154-entry adabasic parse sweep at HEAD: `HOLD=154 REGRESS=0`.
9. Base re-derivation infrastructure: `git worktree add --detach
   /tmp/ma-r2-base ac04a625e`, build exit 0 there, probes run, worktree
   removed afterwards (`git worktree remove`); lane worktree porcelain
   clean after.

## Not run by reviewer (author-claimed)

- The report's intermediate-commit check (F1-only commit `c19f2c796`
  independently green with 23 tests, `MA-REPORT.md:216-219`) — not re-run;
  irrelevant to N1, which is present in that commit too.
- Full-repo `dune test -j 1 --force` — deliberately not re-run this round
  by the worker (disclosed, `MA-REPORT.md:225-233`); its scoping argument
  ("no suite outside test/adabasic + test/family can observe the diff") is
  verified by my grep above, so I accept the disclosure. The round-1
  full-suite accounting stands as round-1 left it.
- Golden-uplc / compile-examples targets — WO does not flag codegen impact
  beyond the adabasic scope; not demanded by the ruling.

## Disposition summary

| item | verdict |
|---|---|
| F1 probe P1 (stays `ABAS-E2401`) | verified fixed (base and HEAD re-derived) |
| F1 probe P2 (base purpose-guarded artifact) | verified fixed (byte-identical, sha-verified) |
| F1 pin tests | present and green |
| F1 guard ("≥1 COMPUTE bind") | **incomplete — legacy `LET` binds satisfy it → N1** |
| F2 (negated literal zero) | verified fixed (code + tests + CLI probe) |
| report honesty corrections | real, three quantitative claims re-derived true; the COMPUTE-only claim is false (N1) |

Fix N1 (COMPUTE-distinguishable bind + P3 pin test + §2/§6.2 correction),
re-run the adabasic scope — then this lane is merge-worthy; everything else
in the round is sound.
