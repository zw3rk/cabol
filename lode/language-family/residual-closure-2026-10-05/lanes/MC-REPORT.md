# MC lane report — cabol minting purpose boundary (R3 wave 1)

Lane: MC · worktree `cabol-mc-res01` · branch `family/mc-res01` · branch
point `b23ed9314` (the R3 gate-fix commit, ≥ the R2-exit `5fde2b05d`;
includes WO-R3-MC.md). WO:
`work-orders/WO-R3-MC.md`; laws: `work-orders/COMMON-LAWS.md`. Status at
submission: **done** — the census record ("cabol has the MINTING-INFO
boundary already") verified live on every surface it names, with ONE
purpose-law gap found and closed (the per-purpose compile gate on the
ScriptInfo identity names), and the value-level accept/reject evidence
the register previously lacked shipped for the minting boundary. Zero
regressions: all 683 test/example/corpus compile exits unchanged,
happy-path mint-policy UPLC byte-identical, 0 sweep REGRESS, and the
clean-tree failing test signature set is exactly the 17 recorded base
signatures (§5 — one measurement incident caused by this lane's own
compile-matrix probe is diagnosed and resolved there).

## 0. Scope finding (no coverage rows owned; dispositions N/A)

WO-R3-MC.md owns no corpus rows — the minting wave closes cabol's
MINTING purpose boundary to a terminal posture, not an artifact set.
Per COMMON-LAWS the dispositions file is N/A for this lane; the
terminal posture lives in the REGISTER PROPOSAL (§7).

## 1. Verify-live: what the minting surface carries at the base (mission item 1)

The X-R census record (XRcabol-REPORT.md §1 "Minting second half")
claimed: `SCRIPT-PURPOSE. MINTING.` parses; the preamble validates
`MintingScript = Constr 0 [CurrencySymbol]` with a roundtrip gate and
binds `CURRENT-POLICY-ID`; the I-C identity forms work under MINTING;
the V-C mint probes (`value-of-mint-asset`, `count-mint-assets`)
exist. Every claim verified live:

- Purpose declaration parses (src/parser/parser.mly:466-469,
  `script_purpose_paragraph` MINTING arm) and the canonical minting
  header accepts both CBL-04 paragraphs
  (`MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` + `SCRIPT-PURPOSE.
  MINTING.`, parser.mly:463-464, 433).
- Preamble Minting arm (src/cps/transform.ml:5466-5489): tag-0 gate
  (`S-02A: invalid Minting ScriptInfo tag`), exact-arity-1 gate
  (`S-02A: invalid Minting ScriptInfo arity`), UnBData+PBData
  byte-roundtrip gate (`S-02A: invalid Minting currency symbol
  payload`), then binds `CURRENT-POLICY-ID`.
- Minted-value views: `value-of-mint-asset(policy, name)`
  (transform.ml:2715-2730 CALL + transform_expr.ml:1765-1791
  FUNCTION; signed integer — negative for burns, 0 when absent) and
  `count-mint-assets` (transform.ml:4009-4018) over `txInfo.mint`
  (transform_v3_helpers.ml:967-992).
- Identity forms under MINTING (FAM-2):
  `own-script-credential` reconstructs
  `ScriptCredential (CURRENT-POLICY-ID)`
  (transform_v3_helpers.ml:5716), `own-script-hash` yields the
  currency symbol (transform_v3_helpers.ml:5757) — both sanctioned by
  the I-C purpose gate (transform.ml:3160-3169) which admits
  SPENDING/MINTING/REWARDING and located-rejects the other three.
- The mint probes read txInfo and are deliberately purpose-agnostic
  (like every V-C output probe).

Live route run (all exit 0): a concrete one-shot minting policy
(`/tmp/mc-live/mint_policy.cabol`: `SCRIPT-PURPOSE. MINTING.`,
`CALL "value-of-mint-asset" USING CURRENT-POLICY-ID
EXPECTED-ASSET-NAME RETURNING WS-MINTED.`, quantity floor, `CALL
"count-mint-assets"`, ACCEPT) through `dune exec cabol -- parse` →
`Successfully parsed`, `check` → `Check passed (source)`, `cps` → exit
0, `compile` → `Wrote mint_policy.uplc`.

## 2. The gap: wrong-purpose identity spellings refused with a mislabeled diagnostic (mission item 2's missing leg)

The purpose law's fail-closed leg held in *behavior* but not in
*diagnostic*. Live probes at the base commit:

```
$ cabol compile policyid_under_spending.cabol        # CURRENT-POLICY-ID under SCRIPT-PURPOSE. SPENDING.
error: [BE-CPS-WF] Free variable in CPS (compiler bug): CURRENT-POLICY-ID
note: CPS well-formedness failed after optimize; this is a frontend/compiler bug, not a user program error.

$ cabol compile rewardcred_under_minting.cabol       # (unchanged, correct)
CPS transformation error: …:21:8: reward-credential requires SCRIPT-PURPOSE. REWARDING. (the stake credential exists only in Rewarding ScriptInfo); MINTING ScriptInfo carries no reward credential
```

Root cause (quoted path): the bare identity names resolve through
`transform_identifier` (src/cps/transform_expr.ml:217 pre-lane), which
falls through `lookup_var`'s identity fallback
(src/cps/transform_context.ml:210-217: unknown name → the name itself)
into a free CPS variable; the purpose-gated helpers
(`ic_require_own_identity_purpose` transform.ml:3160,
`xr_require_rewarding` transform.ml:3285) gate the CALL forms but
never the bare-identifier funnel, so the wrong-purpose spelling sailed
through CPS construction and died in the backend validator
(src/cps/cps_validator.ml:134) as a "compiler bug". A minting program
misusing a *sibling* purpose's name hit the same wall (all live-probed
at base: `CURRENT-STAKE-CRED`, `CURRENT-VOTER`, `CURRENT-CERTIFICATE`,
`CURRENT-PROPOSAL`, `CURRENT-SPENDING-UTXO` under MINTING → identical
`[BE-CPS-WF]` notes). One dead-code variant is worth recording: a
wrong-purpose name in a statement whose result is never read compiled
exit 0 at base (DCE dropped the free variable) — a fail-closed refusal
that *silently vanishes* for dead uses.

This is exactly the class CBL-35's rewarding row made a located
compile-time reject, and it is the one leg of the four-part purpose
law the minting boundary was missing.

## 3. The shipped fix: per-purpose compile gate on the ScriptInfo identity names

`require_scriptinfo_name_purpose` (src/cps/transform_expr.ml, called
first thing in `transform_identifier`): a bare reference to one of the
eight preamble-bound identity names under a declared purpose that does
not bind it raises a located error at the referencing statement,
naming the owning purpose — the XR diagnostic idiom verbatim:

```
CURRENT-POLICY-ID requires SCRIPT-PURPOSE. MINTING. (the policy id
exists only in Minting ScriptInfo); SPENDING ScriptInfo carries no
policy id        [file:line:col at the referencing statement]
```

Family covered (the preamble's binding set, transform.ml
with_scriptinfo arms): `CURRENT-POLICY-ID`→MINTING,
`CURRENT-SPENDING-UTXO`→SPENDING, `CURRENT-STAKE-CRED`→REWARDING,
`CURRENT-CERTIFICATE`/`CURRENT-CERT-INDEX`→CERTIFYING,
`CURRENT-VOTER`→VOTING, `CURRENT-PROPOSAL`/`CURRENT-PROPOSAL-INDEX`→
PROPOSING. The gate lives in the single identifier funnel, so every
surface reaches it: CALL USING operands, FUNCTION arguments
(`FUNCTION VALUE-OF-MINT-ASSET(CURRENT-POLICY-ID, …)`), IF/COMPUTE
operands, and dead-code MOVEs (the transform-time refusal closes the
silent dead-code acceptance above; liveness is irrelevant — the
spelling is the violation). CPS-internal `TVar` references (the
preamble's own plumbing) never pass through `transform_identifier` and
are untouched. The Blaster theorem mint forms
(`MINT CONTAINS … CURRENT-POLICY-ID`, parser.mly:1097-1137) lower in
`src/blaster_*` (theorem layer, outside this lane's ACL and outside
the CPS funnel) — untouched.

Semantics table (the changed refusal):

| Surface spelling | Before (base) | After (this lane) |
|---|---|---|
| `CURRENT-POLICY-ID` under non-MINTING, live use | exit 1, `[BE-CPS-WF] Free variable in CPS (compiler bug): CURRENT-POLICY-ID` + "not a user program error" note | exit 1, located `file:line:col`, names MINTING as owner and the declared purpose as carrier of no policy id |
| any sibling identity name under non-owning purpose | same `[BE-CPS-WF]` mislabel | same located purpose-naming reject, per-name owner |
| identity name under its OWN purpose | compiles (unchanged) | compiles (unchanged — gate falls through) |
| identity name in dead code under wrong purpose | exit 0 — silently dropped by DCE | located compile-time reject (spelling refused at transform) |

Additive-only proof:

- Compile-exit matrix, `dune exec cabol -- compile <f>` over **all 529
  test/example `.cabol` contracts + all 154 corpus `.cabol` artifacts**
  (683 files), recorded before the change at `b23ed9314` and after at
  the lane head: **diff empty — no exit code changed** (the two corpus
  rows that reach CPS with `CURRENT-POLICY-ID`, CU-043 and CU-104,
  already failed at base with the same `[BE-CPS-WF]` mislabel; the
  gate only sharpens their diagnostic).
- Byte-compare: the live mint policy's UPLC at base vs head —
  identical sha256 `9702fd9a2e6ae1eee7099e226c2b99d05417aa89e4c379c1a4b40321d1526c16`
  (git stash → compile → stash pop → compile).
- No parser change at all: `src/parser/` untouched; a wrong-purpose
  artifact still *parses* (the route/compile boundary CBL-33 pins) and
  still passes `cabol check` — only the compile refuses, now
  truthfully.

## 4. Value-level tests (WO DoD a/b; no structural smoke)

The register previously carried NO CEK-level evidence for the minting
boundary (the existing mint tests pinned CPS shape only). Shipped:

- `test/test_call_cps.ml` — 18 new `test_mcm_*` tests, all through the
  full pipeline (parse → CPS → backend → reference CEK) on hand-built
  concrete V3 fixtures (`MintingScript = Constr 0 [B policy]`, mint =
  `Map CurrencySymbol (Map TokenName Integer)`):
  - *policy accept/reject*: the exact one-asset mint accepts; wrong
    quantity (999 ≠ 1000), un-minted redeemer asset (absent key → 0),
    a second asset class (count = 2), and a burn (−1000 — the signed
    quantity read) each reject on a distinct leg.
  - *FAM-2 identity*: `own-script-hash`, bare `CURRENT-POLICY-ID`, and
    `own-script-credential` vs the redeemer-declared policy id /
    ScriptCredential — accepts the fixture's own policy, rejects a
    declared other policy.
  - *wrong-purpose runtime*: the minting program on a SPENDING
    ScriptInfo rejects at the S-02A tag gate; spending program on the
    minting fixture rejects (mirror); malformed Minting ScriptInfo —
    arity 0, arity 2, non-bytestring payload, wrong tag — all reject.
  - *located diagnostics*: `CURRENT-POLICY-ID` under each of the five
    other purposes → exact message pinned at raw `23:8` (0-based, the
    F4 convention); the whole sibling family under wrong purposes →
    exact per-name messages at `16:8`; S-02A TError strings pinned at
    CPS level (`vc_contains_terror` — the backend lowers TError to
    bare UPLC `error`, so CEK rejections read `error term`; the XR
    message-surface convention, not a weakening: the fail-closed
    behavior is asserted on every path).
  - *over-gate guard*: the own-purpose policy still compiles through
    the full backend (`vc_expect_compiles`).
- `test/test_features.ml` — 2 new tests: the whole minting surface
  (CBL-04 canonical header + both mint-view spellings + identity
  forms) compiles through codegen; a `FUNCTION
  VALUE-OF-MINT-ASSET(CURRENT-POLICY-ID, …)` under CERTIFYING is a
  located reject at the MOVE (`17:8`), message pinned.
- `test/test_call_statement.ml` — no change needed: the parse surface
  did not change (the gate is compile-level); the existing statement
  pins cover the mint CALL arities, and the features test pins that
  the wrong-purpose spelling still parses into AST before transform
  refuses it.

Test evidence (real tails, serialized `DUNE_CACHE=enabled … -j 1`):

```
$ dune exec test/test_call_cps.exe      → Ran: 215 tests … OK      (18 new MC)
$ dune exec test/test_features.exe      → Ran: 44 tests … OK       (2 new MC)
$ dune exec test/test_call_statement.exe→ Ran: 17 tests … OK       (unchanged)
```

## 5. Full-suite failure-set gate (WO DoD c)

`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` at the lane
head **on the restored clean tree** (exit 1 — the recorded base
failures fail the suite, as at base). The failing-signature set,
extracted from the complete log, is **exactly the 17 recorded base
signatures** (`base-test-failures.txt`) — nothing else:

```
a4g-fc05-residual:12 · adabasic-installed-api:{0,1,8} ·
constant provenance:{6,7} · CPS producer seams:{0,1,10,11,12,13} ·
flagship-envelope:5 · lsp_compile_helper:5 ·
pascard-pc03-installed-api:0 · test_blaster_theorem_keywords:2 ·
threshold-v2:15
```

`reg-c07-lexer-columns:15` did not reproduce in the final clean run
(the order-dependent shared-temp-file case the QR-cabol and XR-cabol
lanes documented; intermittent — it appeared in my first head run and
in a scratch-worktree base run at `b23ed9314`, both reported here for
the record; the base RECORD itself does not list it).

**Measurement incident, diagnosed and resolved in-lane (recorded
because the reviewer will see it in the transcript).** The FIRST head
`--force` run showed two extra signatures (`constant provenance:9`,
`CPS producer seams:2`) reproducing across reruns, while a
scratch-worktree base run at `b23ed9314` did not show them — an
apparent NEW-signature failure. Root cause was this lane's own
additive-only probe, not the diff: the 683-file compile-exit matrix
ran `cabol compile <f>` over every `.cabol` under `test/` and
`examples/` **including the `test/golden/sourcemaps/**` fixture
units**, and the CLI writes `<f>.uplc` next to `<f>.cabol` —
overwriting the checked-in sourcemap goldens that
`test_constant_provenance`/`test_cps_producer_seams` pin (exact
UPLC-text baselines carrying absolute var-counter numbers). The proof
chain: the pinned fixture's fresh compile is byte-identical at base
and head (sha256 `48c6bd24…` both) and differs from the golden the
same way in both trees; standalone executable runs after the matrix
fail `:8`/`:9` at head while a pristine base scratch passes `:6`/`:7`
only; after `git checkout --` of all 145 generated-artifact
modifications (zero source files touched — verified `git status`
clean, lane commits intact), the clean-tree head run's failing set is
the 17-record exactly. Lesson recorded for future lanes: a compile
matrix must exclude `test/golden/` (or restore its outputs) — the
exit-code metric itself was unaffected (compiles are deterministic;
the exits matched base everywhere), but the tree state leaked into
text-baseline tests.

## 6. Fixture pin check + route sweep

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (first lane step) and after (final gate step): **byte-identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits — before and after, identical (at this post-QR base all
five locked fixtures are accepted — the XR report §4 finding 8 baseline):

| fixture route | before | after |
|---|---|---|
| `cabol parse …claim.cabol` | 0 | 0 |
| `pascard parse …claim.pascard` | 0 | 0 |
| `adabasic parse …claim.abas` | 0 | 0 |
| `karda check …claim.karda` | 0 | 0 |
| `cardalog check …claim.clog` | 0 (locked manifest JSON) | 0 |

Sweep (WO DoD d), on the restored clean tree:
`python3 scripts/test/family/route_sweep.py --langs cabol --out
/tmp/mc-live/sweep-mc-final.jsonl` → exit 0, 154 cabol rows: HOLD 154,
IMPROVE 0, REGRESS 0; per-row `current_exit` compared against
`sweep-r2-final.jsonl` (154 cabol rows): **0 mismatches** — the banked
flips all HOLD.

No lake/Lean commands (none needed).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned file; numbering continues after CBL-38 — CBL-36/37/38
are taken by the R1 lanes CD/C2/C1, same-stage minting-wave siblings
may race, controller owns the final number). Amends the CBL-04 purpose
rows by adding the minting row.

---

**CBL-39 — The minting purpose boundary: the policy id from the
context, the mint view through the mint probes.** A minting policy
declares `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5) and
`SCRIPT-PURPOSE. MINTING.` (FC04:6; CBL-04); the preamble validates
MintingScript = `Constr 0 [CurrencySymbol]` (tag, exact arity, and a
UnBData+PBData byte-roundtrip — the same fail-closed S-02A gates the
spending boundary uses) and binds `CURRENT-POLICY-ID` (the currency
symbol, the minting script's own hash). The minted value is read with
`CALL "value-of-mint-asset" USING CURRENT-POLICY-ID name` (signed
integer quantity — negative for burns, 0 when the key is absent — pair
with the count probe to separate absent from zero, CBL-32's
presence-before-amount law) and `CALL "count-mint-assets"` (distinct
asset classes; the value view also spells as `FUNCTION
VALUE-OF-MINT-ASSET(policy, name)`). Identity is context-derived only
(FAM-2): `own-script-hash` yields the currency symbol,
`own-script-credential` reconstructs `ScriptCredential
(CURRENT-POLICY-ID)`, declared-id equality composes with the I-C forms
(the expected policy id rides a `USAGE DATA` / `PIC X(56) USAGE
POLICY-ID` redeemer field into `script-credential-equals` or a plain
bytestring IF-compare). The bare identity names are per-purpose
compile-time gated: `CURRENT-POLICY-ID` spelled under any other
declared purpose — and likewise CURRENT-SPENDING-UTXO, CURRENT-STAKE-CRED,
CURRENT-CERTIFICATE, CURRENT-CERT-INDEX, CURRENT-VOTER,
CURRENT-PROPOSAL, CURRENT-PROPOSAL-INDEX under a purpose that does not
bind them — is a located compile-time reject naming the owning purpose
(the R3 minting wave closed the class; before it, such a spelling fell
through to a free CPS variable and died as `[BE-CPS-WF] Free variable
in CPS (compiler bug)` — fail-closed, but mislabeled as a compiler bug
and silent when the dead use was DCE'd away).

DO (one-shot mint policy, the value-level oracle shape):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. MC-MINT-POLICY.
       SCRIPT-PURPOSE. MINTING.
      * (DATA/LINKAGE: WS-MINTED S9(18) TOKEN-AMOUNT; counters COMP-5;
      *  05 MINT-REDEEMER. 10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.)
       PROCEDURE DIVISION.
           MAIN.
               CALL "value-of-mint-asset"
                    USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
                    RETURNING WS-MINTED.
               IF WS-MINTED IS NOT EQUAL TO 1000
                  REJECT BECAUSE "mint quantity deviates from policy"
               END-IF.
               CALL "count-mint-assets" RETURNING WS-ASSET-COUNT.
               IF WS-ASSET-COUNT IS NOT EQUAL TO 1
                  REJECT BECAUSE "policy mints exactly one asset class"
               END-IF.
               ACCEPT.
```

DON'T: spell `CURRENT-POLICY-ID` in a SPENDING/CERTIFYING/REWARDING/
VOTING/PROPOSING artifact (located compile-time reject — the currency
symbol exists only in Minting ScriptInfo; a spending contract auditing
a mint names the policy id literally or from a datum field, never via
the minting identity name); read the mint view with hand-rolled
DATA-FIELD walks over `TX-INFO FIELD-INDEX MINT` (a two-level Map, not
a list — the probes own the UnMapData folds; the positional walk
faults); treat a 0 from `value-of-mint-asset` as "burned nothing"
(absent and explicit-zero read the same); accept the old
"[BE-CPS-WF] Free variable" note as a compiler-bug report (it was the
wrong-purpose refusal wearing the wrong label), or rely on DCE to drop
a wrong-purpose spelling in dead code (the spelling itself is now the
refusal).

---

## 8. Uncertainties / findings

1. **The gate's message convention.** The located message mirrors
   `xr_require_rewarding` (title-case owner in the parenthetical,
   uppercase violating purpose in the tail clause). Positions are the
   statement's raw 0-based column (F4 convention) — the pin `23:8`
   prints as `…cabol:23:9` in CLI output, same as the XR/IC pins.
2. **Default-purpose interaction.** Without a `SCRIPT-PURPOSE.`
   paragraph the parser defaults to Spending (parser.mly:436), so a
   tagged-LINKAGE artifact (the CBL-04 spending exception) has purpose
   Spending for gating purposes. That is correct for the identity
   names: a minting artifact declares its purpose (FC04:6; the locked
   spending fixture's LINKAGE exception is spending-shaped), and the
   two corpus rows that spell `CURRENT-POLICY-ID` without a purpose
   (CU-043, CU-104) already failed compile at base with the mislabeled
   diagnostic — the gate changes their message, not their posture
   (matrix diff empty).
3. **Sibling-purpose lanes.** The family-wide gate means the
   certifying/voting/proposing lanes (if queued) inherit per-purpose
   gating for their identity names for free; their remaining boundary
   work is the *value* legs (certificates/votes/proposals views), not
   the identity gate.
4. **Pre-existing FUNCTION-composition bug (not fixed — outside this
   lane's mission).** `MOVE FUNCTION CONSTR-DATA(tag, FUNCTION
   LIST-DATA(bytes)) TO …` faults at runtime (`lift_data_arg`
   already-Data blindness) — XR report §6.1 recorded it with a repro;
   `transform_expr.ml` is in this lane's ACL but the fix touches the
   FUNCTION-argument lift, not the purpose boundary, so it is recorded
   and left for the controller to book.
5. **Golden drift is base-inherited.** The `always_accept` golden
   drift class (XR §6.3) is unaffected by this lane: the byte-compare
   proof (§3) shows the gate emits identical UPLC for every passing
   program, and the full-suite signature set is base-identical (§5).
6. **Test-authoring note.** Two of the new pins needed position
   corrections during authoring (a miscounted template line, an
   uppercase-owner message); the committed pins are the compiler's
   actual behavior, not the reverse.
7. **Compile-matrix hygiene (the §5 incident, generalized).** The
   `cabol compile <f>` CLI writes `<f>.uplc` next to `<f>.cabol`; any
   lane probing compiles over `test/` must exclude `test/golden/` or
   restore afterwards, because the sourcemap goldens are inputs to
   text-baseline backend tests. This lane's matrix exits were
   unaffected (deterministic compiles) and the tree was fully
   restored (`git status` clean) before the final gates; the committed
   tree carries only the lane's ACL changes and the report.
8. **`test_call_statement.ml` untouched.** The parse surface did not
   change; adding a statement test for a compile-level gate would pin
   nothing the two shipped suites don't already pin.

## 9. Commit list (all on `family/mc-res01`, no trailers, not pushed)

- `0e64e62fd` — per-purpose compile gate on the ScriptInfo identity
  names (transform_expr.ml; the mislabeled `[BE-CPS-WF]` class closed;
  additive-only proofs in §3).
- `38ec76604` — value-level + located-diagnostic tests (test_call_cps.ml
  ×18, test_features.ml ×2; §4).
- (this commit) the lane report.

*Checks run for this report: §1's live route commands, §2's base
probes, §3's 683-file compile matrices (both commits) and the
stash/compile byte-compare, §4's three test executables, §5's two
full `--force` suite runs (lane head + scratch-worktree base with
signature extraction), §6's pin shasums, five route exits (before and
after) and the sweep with its per-row record comparison. Every number
above was produced by a command in this lane session.*
