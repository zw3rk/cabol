# Lane QR-adabasic REPORT — route landing: the base parse route accepts the locked FC01 surface

Worktree `/Users/angerman/Projects/zw3rk/cabol-qr-adabasic-gap01`, branch
`family/qr-adabasic-gap01`, branch point (base) `b85d08649` (the W2-final
controller HEAD). Laws: `work-orders/COMMON-LAWS.md`; work order:
`work-orders/WO-QR-adabasic.md` (read from the controller repo, read-only).
This lane is governed by the WO's **controller-ruled success criterion**:
route behavior changes by design — the locked fixture and the
accepted-pending-route corpus rows are SUPPOSED to flip from route-rejected
to parsed-clean; the fixture BYTES and every previously-clean behavior must
not change.

## 1. Summary

The adabasic `parse` route (`dune exec adabasic -- parse <file>`,
`cmd_parse` → `Syntax_parser.parse`) accepted the locked FC01 surface at
HEAD. The frozen fixture
`test/family/locked_fc01/family_vesting_claim.abas` now parses with
**exit 0** (before: exit 1, `[ABAS-E2101] TARGET requires a dotted target
name` at 2:1); its sha256 is byte-identical before and after. All four
sibling languages' locked-fixture routes kept their exact before-state
exits and diagnostics. Full-corpus route sweep over the adabasic campaign
ledger: **154 rows — IMPROVE 151, HOLD 3, REGRESS 0** (the sweep's hard
gate).

The four locked forms landed, per-form additive (each gated on the locked
spelling, no mode flag):

1. **`TARGET PlutusV3`** (undotted) — `src/adabasic/syntax_parser.ml`
   `parse_target_line` gains a 2-token arm; the pre-lock dotted
   `TARGET Cardano.PlutusV3` arm is untouched, and `Basic_check.check`
   (basic_check.ml) now accepts lowercase `plutusv3` as the same
   `Basic_core.PlutusV3` target (purely additive: the undotted spelling was
   unparseable before, so no previously-checkable program is affected).
2. **`USES <module>`** — one module per line (ABA-03), soft-keyword-gated
   to the exact 2-token shape `USES <identifier>`; collected in source
   order into a new additive `Syntax_ast.program.uses : identifier list`
   field (empty for every pre-lock program) and rendered by `format`.
3. **`VALIDATOR <name>` + `SPENDING CONTEXT <name>`** — the locked
   purpose-on-next-line form. Only the SPENDING purpose line is sanctioned
   (ABA-20): `MINTING CONTEXT` & co. reject with the new located
   **ABAS-E2280**. The pre-lock 3-token header and
   `CONTEXT <name> AS SCRIPTCONTEXT` forms are untouched; a second CONTEXT
   line is a located duplicate error; PARAMETER lines after the purpose
   line hit the existing CONTEXT/PARAMETER mutual-exclusion law.
4. **`DIM <name> AS <Type> = <expr>`** — the locked typed local with an
   initializer, as a new `Syntax_ast.declaration_node.Dim_init`
   constructor (the pre-lock `Dim (name, type_name)` constructor and every
   match on it are intact). Parse route accepts; the checked routes gate
   the form with located **ABAS-E2279** (declared type resolved first, so
   an unresolved datum-module type reports the real problem ABAS-E2201) —
   datum modules remain an ABA-20 gap, and this lane does not fake a
   lowering for them.

The fixture's REQUIRE legs (`ClaimDatum.Beneficiary IN Ctx.Signers`
membership; `Ctx.ValidityStart >= ClaimDatum.Deadline` fence) already
parsed through the existing expression grammar (`Syntax_expression_parser`
`Membership` / field projections / comparisons) — no change needed; the
tests pin them in the parse tree.

Files touched (all inside the ACL):

- `src/adabasic/syntax_ast.ml|.mli` — `Dim_init`, `program.uses`.
- `src/adabasic/syntax_parser.ml` — undotted TARGET arm; DIM-init arm;
  USES soft-keyword + collection in the contract declaration loop;
  purpose-line form (new `validator_purpose_word` /
  `parse_purpose_context_line` / `finish_canonical_validator` shared tail).
- `src/adabasic/basic_check.ml` — ABAS-E2279 DIM-init gate; `plutusv3`
  target alias.
- `src/adabasic/syntax_validation.ml` — `Dim_init` carried in the PROGRAM
  envelope's static pass (name collection + initializer validation).
- `src/adabasic/syntax_format.ml` — `Dim_init` and USES rendering
  (round-trippable).
- `test/adabasic/test_qr_route_landing.ml` (new) + `test/adabasic/dune`
  (registration only).

Commits (this lane branch, in order):

- `0c1809708` — gap-closure(qr/adabasic): route landing — accept the
  locked FC01 surface
- `3515cb8bd` — gap-closure(qr/adabasic): route-landing tests — fixture
  route flip, per-form pins, gates
- this commit — the lane report (this file)

## 2. Semantics table — forms accepted

| Surface spelling | Where | Parse route | Checked routes | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `TARGET PlutusV3` (undotted) | after `CONTRACT <name>` | accepted; AST target spelling `PlutusV3` | same `Basic_core.PlutusV3` target as the dotted spelling | non-identifier target (e.g. `TARGET 123`) rejects located ABAS-E2101 at the token; any non-PlutusV3 spelling still rejects at check (ABAS-E2210 unchanged) |
| `USES <module>` | between TARGET and the validators, one per line | accepted; collected into `program.uses` in order | ignored (no module resolution exists); types from a module reject at their use site | `USES` alone, two names, or a non-identifier name reject located ABAS-E2101; a stray USES line after the validators started keeps its pre-lock rejection |
| `VALIDATOR <name>` + `SPENDING CONTEXT <name>` | purpose line as the first line after the 2-token header | accepted; AST `purpose = Spending`, `context = Some <name>` (same AST as the pre-lock 3-token + CONTEXT AS SCRIPTCONTEXT forms) | unchanged (the shape the checker already handled) | `MINTING/VOTING/… CONTEXT` reject located ABAS-E2280 (SPENDING-only, ABA-20); missing purpose line rejects located ABAS-E2101 at the offending line; second CONTEXT line rejects located duplicate; PARAMETER after the purpose line rejects under the existing mutual-exclusion law |
| `DIM <name> AS <Type> = <expr>` | validator body / PROGRAM items | accepted; `Dim_init (name, type_name, expr)` | gated located **ABAS-E2279** ("no checked lowering yet — datum modules pending"); if `<Type>` is unresolved, ABAS-E2201 unknown-type reports first | dangling initializer (`DIM x AS INT =`) rejects located ABAS-E2101 at the `=`; the pre-lock 4-token DIM keeps its `Dim` constructor and its exact check/lowering behavior |

The fixture's two REQUIRE legs lower through the already-sanctioned
expression forms (`IN` membership → the W1 signer law; `Ctx.ValidityStart
>=` fence → the ABA-14 validity law); this lane changed nothing about
their checking or lowering.

## 3. Test evidence

New suite `test/adabasic/test_qr_route_landing.ml` — 11 OUnit2 cases,
real routes and parse-tree value assertions (no structural smoke):
the frozen fixture parsed through the real CLI binary invoked on its repo
path; the fixture's full parse tree (target, uses, purpose, context,
Dim_init payload, membership leg, fence leg, ACCEPT); route classification
(RT-A1 Canonical); per-form minimal programs; located diagnostics
(ABAS-E2280 / ABAS-E2101 shapes for MINTING CONTEXT, missing purpose line,
malformed USES, dangling DIM initializer, non-identifier TARGET);
checked-route gates (ABAS-E2279 after the type resolves; ABAS-E2201 for
the datum-module type; undotted target checks to PlutusV3); format
round-trip; FC00–FC07 regression through the real route.

Commands run (serialized, `DUNE_CACHE=enabled`, this worktree):

- `dune build -j 1` → green.
- `dune test -j 1 test/adabasic/` → all suites OK (tail):
  `Ran: 26 tests in: 8.51 seconds. OK` / `Ran: 1 tests in: 7.98 seconds.
  OK` … final blocks all OK.
- `dune test -j 1` (full repo, log `/tmp/qr-fulltest.log`) — failing
  signatures extracted and compared with
  `lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`:
  12 signatures this run (`CPS producer seams:{0,1,10,11,12,13}`,
  `constant provenance:{6,7}`, `flagship-envelope:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`) — **NEW vs base: NONE** (the base signature
  `a4g-fc05-residual:12` did not reproduce this run — a known-flaky base
  row recovering, not a new failure). One rerun was not needed: the set
  matched the base record on the first run.
- `test/adabasic/test_qr_route_landing.exe` inside the full run:
  `Ran: 11 tests in: 0.85 seconds. OK`.
- `python3 scripts/test/family/route_sweep.py --langs adabasic` →
  `sweep: 154 rows  HOLD 3  IMPROVE 151  REGRESS 0`, exit 0.
- The five route checks + pins: see §4.

Pre-lock regression (WO constraint 4d), run explicitly in this lane:

- All 13 FC00–FC07 canonical examples parse **exit 0 at the base commit
  `b85d08649`** (base tree extracted read-only via `git archive` into a
  scratch dir, built with the shared dune cache, base binary invoked on
  the worktree's example files) and **exit 0 at HEAD** (same files, HEAD
  binary) — 13/13 identical outcomes.
- `test/adabasic/` full suite green at HEAD (the suite pins the FC
  surfaces' compile/check/format behavior, including the a4n
  exact-source evidence route).

Codegen impact: none flagged by the WO, and none exists — every changed
route either accepts a previously-unparseable spelling (TARGET/USES/
purpose-line/DIM-init) or rejects at check time before any lowering
(ABAS-E2279). Programs that parsed clean at base compile to the same
artifacts (the full-suite goldens are green). `make test-golden-uplc` /
`make compile-examples` therefore not run: the WO does not flag codegen
impact for this lane.

## 4. Fixture pin check

sha256 before (`/tmp/qr-adabasic-pins-before.txt`) and after
(`/tmp/qr-adabasic-pins-after.txt`) — **identical, byte for byte**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

(The `.abas` digest matches the style guide's pinned
`964b9604…f649d9`.)

Route exits (COMMON-LAWS five, run with
`DUNE_CACHE=enabled direnv exec . dune exec …`):

| Route | Before (base `b85d08649`) | After (HEAD) |
|---|---|---|
| `cabol -- parse …cabol` | exit 1 | exit 1 (unchanged) |
| `pascard -- parse …pascard` | exit 1 (`[PASC-E2001] …2:5`) | exit 1 (unchanged) |
| `adabasic -- parse …abas` | exit 1 — `[ABAS-E2101] TARGET requires a dotted target name` at `…abas:2:1` | **exit 0** — `contract: FamilyVestingClaim / target: PlutusV3 / validators: 1 / validator 1: Claim (purpose: SPENDING, body items: 4)` (the lane's designed flip) |
| `karda -- check …karda` | exit 1 (`unexpected character 1:1`) | exit 1 (unchanged) |
| `cardalog -- check …clog` | exit 1 (`CLOG-LC2-E-PARSE …1:33`) | exit 1 (unchanged) |

The adabasic fixture's checked routes still honestly reject (not weakened,
out of this lane's scope): `check` →
`…abas:7:23: [ABAS-E2201] unknown type "VestingDatum"` — pinned by the new
test so the state is recorded, not hidden.

## 5. Corpus sample — accepted-pending-route re-verification (WO constraint 5)

The WO asks for ≥20 sampled rows; this lane ran **all 154** adabasic rows
of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (every one is
recorded `parse_state = parse-rejected-route-prelock`,
`state = accepted-pending-route`) through the HEAD parse route, plus the
campaign sweep itself:

- **151 / 154 now parse clean** (route sweep classes: IMPROVE 151, HOLD 3,
  REGRESS 0; the sweep's first-20 prefix sample — 20/20 clean — is a
  subset of this).
- The 3 still-rejecting rows, with their first-error classes (all
  pre-existing grammar boundaries, **none** of them one of the WO's locked
  forms; deliberately not widened — see §6):

| Row | First error | Class |
|---|---|---|
| CU-212 (pebble two-party escrow) `.abas:112:14` | `[ABAS-E2101] CASE expects an integer, boolean, or string literal` | CASE label `Accept` lexes as the ACCEPT keyword — the CASE-literal grammar (pre-existing, pre-lock) accepts identifier literals only; keyword-collision labels are a lexer-boundary class |
| CU-132 (options catalyst milestone) `.abas:160:56` | `[ABAS-E2101] expected an identifier` | datum field name `End` lexes as the END keyword — same keyword-collision class, in postfix field position |
| CU-028 (price-bet scoreboard) `.abas:150:13` | `[ABAS-E2101] IF requires ELSE before END IF` | multi-line `IF … THEN … END IF` without ELSE — the current parser requires ELSE (ABA-11 records the authority's optional-ELSE law, but that is a pre-lock control-flow grammar change outside this lane's per-form gate) |

Prediction for the post-merge 618-row sweep: the adabasic third flips
151/154 to parsed-clean with the three classes above; the other four
languages' route behavior is untouched by this lane.

**GAP-class retirement (GAP-ANALYSIS-2026-10-02 §9):** this lane lands the
P2 item **"Route landing + 618-row re-verification sweep"** for the
adabasic language — it closes the adabasic portion of the
`accepted-pending-route` class (154 recorded gaps become 3, and those 3
are re-classified under the pre-existing keyword-collision / optional-ELSE
grammar classes, not route acceptance). It unblocks the W7
"full re-verification at final HEAD" LIMITATIONS-bullet shape: artifacts
whose LIMITATIONS recorded `accepted-pending-route` reproduction can now
record the parse-clean state once the controller re-verifies at the merged
HEAD (the sweep's IMPROVE direction).

## 6. Uncertainties / findings

1. **The checked routes do not accept the fixture** (ABAS-E2201 unknown
   type `VestingDatum` at the DIM). This is honest and deliberate: datum
   modules (`USES` type provisioning) are an open ABA-20 gap; this lane is
   the ROUTE lane, and the WO's success criterion is the parse route. The
   state is pinned by a test so the next lane starts from a recorded
   truth.
2. **ABAS-E2279 gates every initialized DIM**, including builtin-typed
   ones (`DIM Fee AS INT = 3`). Design alternative rejected: partial
   lowering for builtin-typed inits would split the form's behavior by
   type before datum modules exist; one located gate keeps the law
   uniform and honestly reports the missing lowering. The declared type is
   resolved first so corpus rows report the real blocker
   (`unknown type "VestingDatum"`).
3. **Deliberately not widened (per-form additive gate):** (a) CASE labels
   / field names that collide with keywords (CU-212/CU-132 classes) — the
   lexer predates the locked surface and the locked fixture's spellings do
   not collide; widening is a separate grammar decision; (b) IF-without-
   ELSE (CU-028) — ABA-11 records the authority's optional-ELSE law, but
   changing the control-flow grammar is not one of the WO's locked forms.
4. **Two already-rejecting shapes changed diagnostic text/position**
   (verified no test pins either): `TARGET <malformed>` now says
   "TARGET requires a target name (PlutusV3 or Cardano.PlutusV3)" instead
   of "TARGET requires a dotted target name" (grep over `test/` and
   `test/family`: no pin on the old text); a 2-token `VALIDATOR <name>`
   header without a purpose line now errors at the offending next line
   (still ABAS-E2101, still rejecting — previously "VALIDATOR requires a
   name and purpose" at the header). Both shapes still reject with located
   diagnostics; no accepted program's parse tree changed.
5. **`USES` resolution is intentionally absent** from the checker: a USES
   module name is recorded (and formatted) but no type table is built, so
   a datum-module-typed DIM reports the unknown type at its use site —
   the LD-A3 law that unresolved names fail checking is preserved.
6. The full-suite gate note: the shell pipeline's exit code reflects
   `tail`, so the failure-set comparison was done by extracting OUnit
   failure signatures from the captured log (`/tmp/qr-fulltest.log`)
   against `base-test-failures.txt` — the authoritative comparison is in
   §3. Also: the adabasic parse summary (`parse_summary`) was NOT changed,
   so no stdout-shape change exists for pre-lock programs.
7. **Additive AST:** `Syntax_ast.program` gained a `uses` field and
   `declaration_node` gained `Dim_init`. No existing test file needed
   modification (tests annotate parse results; they never construct
   `program` records, and `Dim_init` is a new constructor so every
   `Dim (name, type_name)` match stays valid). The installed-API baseline
   inventories pin `Basic_ir`/`Surface`/`Residual_sc` signatures, none of
   which changed.

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md`
(controller owns the register; next number after ABA-26 — renumber if the
controller prefers).

---

**ABA-27 — Route-landing spellings: the locked FC01 skeleton is accepted
surface.** The base `parse` route (`dune exec adabasic -- parse <file>`)
accepts the locked fixture's forms: undotted `TARGET PlutusV3` (the dotted
`TARGET Cardano.PlutusV3` spelling remains accepted and means the same
target), `USES <module>` one module per line, the two-token
`VALIDATOR <name>` header followed by the indented purpose line
`SPENDING CONTEXT <name>` (the line fixes both the purpose and the context
name; only SPENDING is sanctioned — a `MINTING CONTEXT …` line by analogy
is an ABAS-E2280 rejection and a recorded purpose gap, ABA-20), and the
initialized typed local `DIM <name> AS <Type> = <expr>`. The initialized
DIM is parse-accepted but **check/compile-gated (ABAS-E2279)** until datum
modules land: the sanctioned use decodes `Ctx.Datum` through a USES module,
and the checked routes still report the unresolved module type (ABAS-E2201)
at the DIM. A second CONTEXT line after the purpose line is a duplicate;
PARAMETER after the purpose line hits the existing CONTEXT/PARAMETER law.
DO (the locked skeleton):

```basic
CONTRACT FamilyVestingClaim
TARGET PlutusV3
USES VestingDatumV1

VALIDATOR Claim
    SPENDING CONTEXT Ctx
    DIM ClaimDatum AS VestingDatum = Ctx.Datum

    REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline

    ACCEPT
END VALIDATOR
END CONTRACT
```

DON'T: a non-SPENDING purpose line (`MINTING CONTEXT Ctx` — ABAS-E2280);
a `USES` comma/semicolon list or two names on one line (ABA-03); a
`VALIDATOR Claim` header with no purpose line; inventing context fields by
analogy with the now-accepted `SPENDING CONTEXT Ctx` line (ABA-08), or
treating the parse-route acceptance of `DIM … = Ctx.Datum` as a checking
or lowering capability (the checked-route gate ABAS-E2279 stands until a
datum-modules lane lands).

---

Report authored 2026-10-04 by the lane QR-adabasic worker (GLM-5.3-Flash
implementation agent) from WO-QR-adabasic, COMMON-LAWS, the adabasic
register (`corpus-translation-2026-09-17/sections/adabasic.md`), the
byte-frozen fixture, and the base/HEAD route runs recorded in §3–§5. All
gates were executed in this worktree during this lane.
