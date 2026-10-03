# Lane T-A review — gap-closure W2 (adabasic validity upper bound + strict fences)

Verdict: **REVISE** (one blocking, fixable finding; the core lane work is
correct, well-tested, and honestly reported on every point except the one
below).

- Range reviewed: `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD`
  (3 commits: `f66922b84`, `6de29358c`, `b57254bd9`), branch `family/ta-gap01`,
  worktree `/Users/angerman/Projects/zw3rk/cabol-ta-gap01`.
- reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

## Findings

### F1 (blocking, fixable) — recognition overreach breaks additive-only: signer-only bodies with no lane form are captured by the new route

`Basic_validity_end_residual`'s recognition treats the **pre-existing**
`REQUIRE TRANSACTION_SIGNED_BY(…)` leg as a lane leg
(`src/adabasic/basic_validity_end_residual.ml:762-766`, `is_leg_expression`),
and `datum_narrow_body` additionally accepts the **bare** single-level
`WITH DATUM AS <record>` body (`src/adabasic/basic_validity_end_residual.ml:790-791`).
Two consequences, both demonstrated by running the base and HEAD compilers on
identical sources:

1. **A program that was rejected at base now compiles, using no new form.**
   Probe `/tmp/ta-probe/signer_only_bare.abas` — `CONTEXT Ctx AS
   SCRIPTCONTEXT` + bare `WITH DATUM AS VEDatum` + `REQUIRE
   TRANSACTION_SIGNED_BY(Owner)` + `ACCEPT`; no `Ctx.ValidityEnd`, no fence:

   - base `ac04a625e` (scratch checkout, `git archive | tar -x`): `dune exec
     adabasic -- compile …` → **exit 1**, `…:1:1: error: [ABAS-LOWER]
     [ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH
     DATUM, MATCH REDEEMER` (the CONTEXT residual's `parse_nest`
     two-level-shape restriction, `src/adabasic/basic_context_residual.ml:81-101`).
   - HEAD (lane worktree): **exit 0**, 28637-byte artifact produced.

   COMMON-LAWS §Additive-only: "a program that was rejected stays rejected
   **unless it uses the new forms**". This program uses none. The same holds
   for a keyhash-literal signer in a datum-with body (base: the CONTEXT
   residual's `lower_require` refuses non-Name signers,
   `src/adabasic/basic_context_residual.ml:129-133`; HEAD: accepted).

2. **A previously-compiling program changes its compile result.** Probe
   `/tmp/ta-probe/signer_only.abas` (the same body under `WITH Ctx.SCRIPT AS
   SPENDING`): compiled at base via the CONTEXT residual (82658-byte
   artifact) and at HEAD via the lane route (28637-byte artifact; internal
   reject strings drift, e.g. "AdaBasic CONTEXT signer REQUIRE failed" →
   "AdaBasic signer REQUIRE failed"). I verified behavioral equivalence on
   the discriminating cases by evaluating the identical source through both
   compilers' own routes (scratch-checkout probes, reference CEK, real
   16-field TxInfo Interval Data): owner-present(2 sigs) → ACCEPT,
   wrong-signer → REJECT, nine-signatories-first-matches → REJECT —
   identical on both sides. But `examples/family/contracts/FC07-gift-simple/adabasic/port.abas`
   is exactly this shape, so an existing example's artifact bytes silently
   change route. COMMON-LAWS: "Existing programs must keep
   parsing/checking/compiling to the same result."

The report does not disclose either effect: §1 asserts "the change is
additive-only by construction (spellings that were rejected stay rejected…)",
which is true at the spelling level but false at the body-shape level. I read
this as an analysis gap (the recognition helper is pattern-copied from the
merged V-A lane, `src/adabasic/basic_value_residual.ml:1035-1046`, where the
bare case was harmless because every V-A leg is a new node), not concealment —
hence REVISE, not REJECT.

**Fix (small, local):** require at least one fence leg in the recognition —
a body is lane-T-A only if some REQUIRE leg is `Validity_ends_before` /
`Validity_ends_at_or_before` (signer legs ride along, per the WO's "mixed
bodies" surface). That restores both properties exactly: every intercepted
body then contains a new form, and signer-only bodies keep their base
routes. The one lane test that uses a signer-only body
(`test_signer_list_bound_before_membership`) then needs its source to carry a
fence (the MAX-8 semantics it pins are route-identical). The report must
record the correction.

### F2 (minor) — TxInfo exact-field-count validation dropped relative to the established routes

`decode_txinfo` (`src/adabasic/basic_validity_end_residual.ml:202-206`)
checks only the Conway constructor tag; the signatories/valid_range walks
(`list_field`, index 7/8) fail closed on *short* lists via TailList, but a
malformed TxInfo with **surplus** fields is tolerated. The CONTEXT residual
route validates the exact 16-field shape
(`src/backend/residual_sc_fragment.ml:1038-1041`,
`validate_exact_list_with_field ~expected:(P.TxInfo.treasury_donation + 1)`),
so the two routes now disagree on that malformed input. Not a security issue
(real TxInfo is always exactly 16 fields; acceptance here still requires
every decoded shape to be well-formed), but it diverges from the route
discipline this lane otherwise mirrors. Recommend an `exact_list ~expected:16`
on the TxInfo fields, same as ScriptContext/Interval/UpperBound already do
in this module.

### Non-findings verified clean

- The check-side fence routing is sound: operands are checked before the
  ordering branch; only a checked `Context_validity_end` node routes to the
  fence (`src/adabasic/basic_check.ml:465-482`), so a user record field that
  merely shares the `ValidityEnd` spelling keeps the ordinary comparison, and
  `Ctx.ValidityStart` stays unknown-field-rejected (ABAS-E2218, pinned by
  test). Mirrored spellings (`bound > Ctx.ValidityEnd`) are located
  ABAS-E2262 rejections; non-PosixTime bounds located ABAS-E2263
  (`src/adabasic/basic_check_intrinsic.ml:573-613`).
- The upper-bound decode is the correct mirror image of the shared
  lower-bound decode (`src/backend/residual_sc_fragment.ml:4636-4681`:
  lower closed t→t / open t→t+1): upper closed t→t ("valid through"),
  open t→t−1, pinned empirically at t−1/t/t+1 on both closure arms by the
  lane suite. The "deliberate tightening" claim is accurate — the shared
  decode reads any closure tag ≠ 1 as open (line 4681), this lane rejects
  tags outside 0/1 (`basic_validity_end_residual.ml:277-296`), and the
  garbage-closure test pins it.
- Fail-closed posture holds on every error path I exercised: PosInf/NegInf/
  garbage Extended → fence FALSE; wrong Interval/UpperBound tags, wrong
  arity, missing datum, purpose mismatch → named rejects; malformed datum
  elements fail the builtins. Route-family mixing (fence +
  TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER) is refused with the CONTEXT
  route's located diagnostic (probe: exit 1, `[ABAS-LOWER] [ABAS-CTX-CORE]
  unsupported REQUIRE in CONTEXT validator … :12:13`), and a non-fence
  arithmetic use of the projection is refused at check (ABAS-E2207) — both
  matching report §6.2.
- Layout indices are consistent: kernel `Layout.TxInfo.valid_range/signatories`
  alias `P.TxInfo` (7/8) (`src/kernel/script_context.ml:102-103`), the same
  indices the tests patch.
- No existing test was modified or weakened: the test diff is one new stanza
  plus one new file (`git diff` on `test/adabasic/dune`,
  `test/adabasic/test_ta_validity_end.ml`).

## Checks run (commands and results)

- ACL / paths: `git -C …/cabol-ta-gap01 diff --stat ac04a625e..HEAD` → 17
  files, all inside `src/adabasic/`, `test/adabasic/`,
  `lanes/TA-REPORT.md` — exactly the WO ACL; no ledger/corpus/flake paths.
  No ACL amendments claimed; worktree WO copy is byte-identical to the
  integration-branch WO (`git show integration/…:WO-T-A.md | diff -` →
  WO-IDENTICAL), so no amendment ruling needed verifying.
- Commits/push: `git log --format=%B` → no attribution trailers (grep exit 1);
  `git branch -r --contains HEAD` → empty (not pushed); `git status --short`
  → clean.
- Fixture pin check (ran it myself, HEAD): `shasum -a 256
  test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → `e04afa5e…/3a8ae2ce…/964b9604…/ad279f33…/a806be07…`, byte-identical to
  the controller repo's copies and to report §4; the five route commands
  (`cabol parse`, `pascard parse`, `adabasic parse`, `karda check`,
  `cardalog check`) → exits **1, 1, 1, 1, 1** (the recorded baseline).
- Lane tests (ran myself): `DUNE_CACHE=enabled direnv exec . dune test -j 1
  test/adabasic` → exit 0; forced rerun `dune test --force -j 1
  test/adabasic` → `Ran: 19 tests … OK` / `Ran: 12 tests … OK` / `Ran: 10
  tests … OK` (matches report §3).
- Corpus spot-check (dimension B, 5 adabasic units: CU-001, CU-005, CU-011,
  CU-021, CU-111): `dune exec adabasic -- parse <artifact>` → exit 1 for
  all five, matching each unit's VERIFICATION.md recorded exit; CU-001 and
  CU-111 diagnostics diffed byte-identical to the recorded text (modulo the
  absolute path prefix).
- Base-vs-HEAD additive-only probes (scratch checkouts of `ac04a625e` and
  HEAD via `git archive`, probe sources in `/tmp/ta-probe/`): results in F1.
- Register citations: current register ends at ABA-24
  (`sections/adabasic.md:398`), so the proposed ABA-25 is the next free id;
  the ABA-20 amendment target text matches the live row
  (`sections/adabasic.md:299`).
- Not run (and reported as such): the full workspace `dune test -j 1` (the
  controller runs the serialized suite at merge, per the review charter) and
  `make test-golden-uplc` / `make compile-examples` (WO-T-A does not flag
  codegen impact; no adabasic golden corpus exists — the author's
  insurance-run claim of one pre-existing `always_accept` golden failure is
  recorded in report §3 and not re-verified here). The report's five
  pre-existing full-suite failures were not re-verified either.

## Report honesty

Strong. The return contract's seven sections are all present and ordered;
the mid-lane decode-order bug, the route-family-mixing limitation, the
ValidityStart non-unlock, and the Basic_eval refusal are all disclosed and
all verified true in the diff. The one undisclosed item is F1's body-shape
overreach, which the report's "additive-only by construction" sentence
actively (but, I judge, unintentionally) misstates. With F1 fixed and
disclosed, this lane lands.

## Test-quality assessment (dimension D)

The 19-case suite is genuine value-level testing: concrete-case CEK
evaluation of compiled artifacts over hand-built real Plutus V3 Interval
Data; boundary ticks t−1/t/t+1 on both closure arms with the strictness
discriminator pinned at the one tick that separates `<` from `<=`
(open-arm eff = bound); the infinite corner (PosInf, NegInf, garbage
Extended) fail-closed on both strictnesses; malformed Interval/UpperBound/
Closure/arity shapes; lower-bound closure noninterference; signer semantics
(MAX-8 complete-list bound before membership, keyhash literals, mixed
bodies); and five located-diagnostic cases asserting exact code + 1-based
line/column. This meets the WO's definition of done (a)–(d). One test
(`test_signer_list_bound_before_membership`) exercises a signer-only body
and must move to a signer+fence body under the F1 fix.
