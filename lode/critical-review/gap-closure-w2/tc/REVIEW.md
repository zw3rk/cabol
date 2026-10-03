# T-C lane review — gap-closure W2 (cabol validity upper bound + strict fences)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-tc-gap01`, branch `family/tc-gap01`
- Diff reviewed: `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (4 commits,
  8 files, 1232 insertions, **0 deletions**)
- Date: 2026-10-04

## Verdict: ACCEPT (3 minor findings, none blocking)

The lane delivers exactly its work order: the inclusive upper-bound fence
`VALIDATE TIME-RANGE IS AT OR BEFORE <operand>` with WO-fixed semantics
(effective inclusive upper endpoint `<=` bound via `lessThanEqualsInteger`,
Extended-tag gate fail-closed on NegInf/PosInf), desugared through the CALL
registry because the shared `validate_type` ADT (`src/common/ast.ml`) is
outside the ACL — a design consequence the report discloses and reasons
about (TC-REPORT §6.1). The strict mirror `IS BEFORE` and the readable
`tx-valid-to` are genuinely untouched/reused (single registry row at
`src/cps/transform.ml:3901`; the new row at `:3904` does not shadow it). I
verified additive-only at the strongest available level: **all 96 sourced
golden-corpus contracts compile byte-identically between the base commit and
this branch**, the menhir conflict profile is unchanged (11 = 11, state
numbering only), five pre-existing cabol corpus artifacts reject at exactly
their recorded baseline positions, and the five locked fixtures are
byte-identical base-vs-branch with all five route exits 1. The report is
honest to an unusual degree: it volunteers the pre-existing-red golden gate
with a quantified fail set (I reproduced both halves of its claim) and
documents rather than hides the strict fence's crash-style infinite-corner
diagnostic, with the ACL reason (golden regen is controller-owned) it cannot
clean up inside the lane. Value-level tests are real: full-pipeline
evaluation on hand-built ScriptContexts, boundary ticks t-1/t/t+1
discriminating strict vs inclusive, an infinite-corner test that witnesses
the Extended-tag gate by asserting the fence's *own* error term (vs the
gate-free `headList` crash), located-diagnostic tests at exact line:col, and
a misuse-refusal test for the direct CALL spelling. No hidden limitations
found: everything problematic I found in the diff is disclosed in the
report.

## Findings

1. **[minor] REGISTER PROPOSAL's strict-fence DO example does not parse.**
   TC-REPORT §7 (lines 367-371) proposes `VALIDATE TIME-RANGE IS BEFORE
   EXPIRY OF VESTING-DATUM.` as the strict DO example, but the pre-existing
   strict production takes only a bare identifier
   (`src/parser/parser.mly:1896-1897`, `VALIDATE TIME_RANGE IS BEFORE id =
   IDENTIFIER`). Probe: compiling that exact statement fails with
   `[CABOL-SYNTAX-ERROR] /tmp/tc_probe_strict_qual.cabol:23:47` (the `OF`),
   while the inclusive spelling with the same qualified operand compiles
   (`Wrote /tmp/tc_probe_qualified.uplc`, exit 0). The report's own §2 table
   is honest about this (`IS BEFORE <identifier>.`), so this is purely a
   register-text defect: the controller applies proposals (W1 precedent:
   verbatim), so fix the example at apply time (bare identifier, or mark the
   qualified strict subject as pending surface). Same root note: the strict
   spelling also accepts no integer literal — pre-existing, unchanged,
   disclosed; the literal/qualified bounds are the inclusive fence's new
   surface.

2. **[minor] Report e7 mischaracterizes the conflict token profile.**
   TC-REPORT §3 e7 (lines 203-209) says "conflicts: 11, token profile:
   11 x Token involved: NOT". Freshly generated `.conflicts` files at base
   vs branch have 11 = 11 conflicts whose profile is identical **modulo
   state numbering** (normalized `diff` empty), but the actual lookahead
   tokens are RPAREN (8 lookahead lines), NOT (6), ZK_FIELD_ELEMENT (4),
   VALIDATE (4) — not 11×NOT. The substantive claim (no new conflicts from
   the new production) is verified true; only the summary description is
   wrong.

3. **[minor] Qualified-LINKAGE-datum bound path has no value-level test.**
   The report claims the operand may be "a LINKAGE datum field — bare or
   `FIELD OF RECORD` qualified" (TC-REPORT §2, line 16); the qualified case
   exercises the `is_linkage_field_expr` branch
   (`src/cps/transform_validate.ml:557-565`) which none of the 11 new tests
   cover (they use a WORKING-STORAGE identifier and an integer literal). My
   compile probe passed (exit 0), the unwrap machinery is shared with the
   tested V-C probes, and a wrong wrap/unwrap decision on this path can only
   produce a runtime type error (reject — fail-closed), never a wrong
   accept. Suggest one value-level qualified-bound test in a follow-up round
   or at the controller's golden pass.

Non-findings I checked and cleared: the direct-`CALL` spelling of the fence
primitive becoming accepted surface is disclosed (TC-REPORT §6.1c) and
matches the V-C registry-probe precedent — a program using it "uses the new
forms" per COMMON-LAWS additive-only; the MIDNIGHT-target refusal of the new
spelling is disclosed (§6.1b) and both before/after are rejections; the
strict fence's infinite-corner `headList` crash is disclosed (§6.2) with an
in-ACL experiment showing why the clean rewire cannot land (changes
`test/golden/time_validation_test.uplc`, outside ACL), the fail-closed
*property* is test-pinned (`test_tc_strict_fence_infinite_corner_fail_closed`),
and the observable accept/reject outcome is unchanged — this is a diagnostic
quality gap correctly routed to the controller's golden regeneration; the
lower-bound (`IS AFTER`) corner is out of the WO's upper-bound scope (§6.3).

## Checks run (all by this reviewer, in the worktree unless noted)

**ACL / law compliance**

- `git diff --name-only ac04a625e..HEAD` → exactly 8 files:
  `TC-REPORT.md`, `src/cps/transform.ml`, `src/cps/transform_validate.ml`,
  `src/cps/transform_validate.mli`, `src/parser/parser.mly`,
  `test/test_call_cps.ml`, `test/test_call_statement.ml`,
  `test/test_features.ml` — all inside the WO ACL; no ledgers, no
  `corpus-idiomatic/`, no `examples/corpus-idiomatic/`, no
  `test/family/locked_fc01/`, no `flake.nix`, no register files.
- `git diff --numstat` → deletions = 0 in every file (pure additions; no
  weakened tests).
- `git log --format='%B' … | grep -i "co-authored\|generated-by\|assisted-by"`
  → no matches (no attribution trailers).
- `git branch -vv` / `git for-each-ref refs/remotes | grep -c tc-gap01` → no
  upstream, 0 remote refs (never pushed).
- ACL amendments: `git show integration/corpus-idiomatic-translation-20260917:lode/.../work-orders/WO-T-C.md`
  diffed against the worktree copy → **identical** (no mid-lane controller
  amendment exists; the report correctly carries no ACL-amendments entry).

**Fixture pin check (run myself, per COMMON-LAWS)**

```
$ shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
```

Byte-identical to the same hashes computed in a clean `git archive` export
of base `ac04a625e` (`diff` of the two captures: empty); the cabol digest
matches the LOCK pin at
`sections/cabol.md:7`. Route exits (branch binaries):
`cabol parse` → 1 (`[CABOL-SYNTAX-ERROR] …family_vesting_claim.cabol:10:36`,
`Error: Unknown keyword '0'` — the HARNESS baseline), `pascard parse` → 1,
`adabasic parse` → 1, `karda check` → 1, `cardalog check` → 1.

**Build + lane-scoped tests (serialized, DUNE_CACHE=enabled, -j 1)**

```
$ DUNE_CACHE=enabled direnv exec . dune build -j 1        → exit 0
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_call_cps.exe
Ran: 153 tests in 0.48 seconds.  OK      (all 11 test_tc_* present in the binary)
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_call_statement.exe
Ran: 5 tests in 0.12 seconds.   OK
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_features.exe
Ran: 20 tests in 0.13 seconds.  OK
$ DUNE_CACHE=enabled direnv exec . dune exec test/test_roundtrip.exe
Ran: 355 tests in 1.51 seconds. OK       (desugar's ast_pp consequence, §6.1a)
```

The report's full-tree `dune test -j 1` claim (e2) was **not** re-run by me —
per review instructions the controller runs the full serialized suite at
merge; the lane-scoped suites above are my verification.

**Additive-only, strongest form (base export in /tmp, built with the shared
dune cache; no repo mutation)**

```
$ make test-golden-uplc   # base export → FAIL always_accept - UPLC differs (exit 2)
$ make test-golden-uplc   # branch      → FAIL always_accept - UPLC differs (exit 2)
  (identical first mismatch; the gate aborts at first diff)
# every sourced golden compiled with base vs branch binary, outputs compared:
total=96 identical=96 differ=0 compile_errs=0
```

The report's e5 claim (gate pre-existing red at base; fail set and compiled
outputs byte-identical base-vs-branch) is **verified exactly**, including
the count 96.

**Parser conflicts (fresh menhir --explain --table, base vs branch grammar)**

```
$ diff <(sed -E 's/state [0-9]+/state N/g' base.conflicts branch.conflicts)
  → empty (CONFLICT-PROFILE-IDENTICAL, state numbers only)
$ grep -c '^\*\* Conflict' → 11 (base) = 11 (branch)
```

**Corpus spot-check (read-only; units whose language is cabol)**

`dune exec cabol -- parse` on CU-001, CU-005, CU-021, CU-111, CU-112
artifacts from `examples/corpus-idiomatic/cardano-2026-08-29/` → all exit 1
with `[CABOL-SYNTAX-ERROR]` at exactly the positions recorded in each unit's
VERIFICATION.md (CU-001 74:36, CU-005 75:36, CU-021 66:36, CU-111 109:36,
CU-112 32:36) — route behavior unchanged.

**Semantic probes (scratch contracts in /tmp, branch binaries)**

- `VALIDATE TIME-RANGE IS AT OR BEFORE EXPIRY OF VESTING-DATUM.` (qualified
  LINKAGE datum bound): compiles, exit 0 (`Wrote …uplc`).
- `VALIDATE TIME-RANGE IS BEFORE EXPIRY OF VESTING-DATUM.` (the register's
  strict DO example): `[CABOL-SYNTAX-ERROR] …:23:47` — finding 1.

## Implementation reading (correctness)

`src/parser/parser.mly:1900-1916` desugars the new spelling to
`CallStmt { CallLiteral "validate-time-at-or-before"; [bound]; None }`;
`src/cps/transform.ml:2758-2777` adapts arity (exactly one USING, no
RETURNING) with a Located refusal on misuse;
`src/cps/transform_validate.ml:507-611` lowers: txInfo field 7
(`Plutus_v3.TxInfo.valid_range = 7`) → Interval → UpperBound (tail+head) →
Extended, `PEq` on the constructor tag vs
`Plutus_v3.Interval.Extended.finite_tag = 1`
(`src/common/plutus_v3.ml:128`); finite ⇒ `PUnIData` the value, shared
`bound_effective_endpoint ~dir:(-1)` (closed ⇒ `v`, strict ⇒ `v-1`, the same
helper and direction as the untouched `ValidateTimeBefore` at
`src/cps/transform_validate.ml:401-443`), accept iff `eff <= bound` (`PLte`);
non-finite ⇒ `TError "Transaction expired"` — fail-closed, no wall clock, no
sentinel. String/bool literal bounds are refused at compile time with the
statement's located position. This matches the report's §2 semantics table
line for line, and the value-level tests pin it end-to-end.
