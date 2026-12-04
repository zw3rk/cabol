# QR-pascard lane report — route landing: accept the locked FC01 surface

Lane QR-pascard (W3-QR, P2). Worktree
`/Users/angerman/Projects/zw3rk/cabol-qr-pascard-gap01`, branch
`family/qr-pascard-gap01` (branch point = W2-final HEAD `b85d08649`).
Work order: `work-orders/WO-QR-pascard.md`; laws:
`work-orders/COMMON-LAWS.md` **as amended by the WO's SUCCESS CRITERION**
(route behavior changes by design — fixture + pending-route corpus rows are
supposed to flip from route-rejected to parsed-clean).

## 1. Summary

The base `pascard parse` route now accepts the locked FC01 surface. The
byte-frozen fixture `test/family/locked_fc01/family_vesting_claim.pascard`
parses with **exit 0** at this branch head, its bytes unchanged (pins in
§4), and each locked form is accepted by its own gated grammar production
(never a blanket mode flag).

Files touched (all in-ACL):

- `src/pascard/parser.mly` — the locked-surface productions + state
  (detail in §2).
- `src/pascard/ast.ml`, `src/pascard/ast.mli`, `src/pascard/pascard.mli` —
  two additive `cardano_predicate` variants
  (`Cardano_signed_by_datum_ref`, `Cardano_validity_datum_ref`).
- `src/pascard/lower.ml` — fail-closed refusal arms for the new variants
  (two `collect` sites, `cardano_plan_of_predicates` and
  `script_record_plan`).
- `src/pascard/pretty.ml` — display/refusal arms for the new variants.
- `test/pascard/test_qr_locked_route.ml` (+ stanza in
  `test/pascard/dune`) — 11 OUnit tests, sequential.
- This report.

Commits (this branch, in order):

1. `230dceedb` — gap-closure(qr): locked FC01 surface parses — uses/plutus-semi/locked-params headers, typed var section, downcast assignments, parenthesized two-operand requires
2. `5069e47e5` — gap-closure(qr): locked-route test — fixture parse exit 0, per-form acceptance, value-level eval, located spots, FC00-FC07 regression
3. `3c6f9f987` — gap-closure(qr): resolve locked-route test paths through the workspace root under dune test

## 2. Semantics table (forms accepted)

All forms are gated on the locked `params` form
(`params ctx: <Module>.ScriptContext;`) except F1/F2, which are per-form
header spellings; no existing surface sets the locked state
(`current_locked`), so programs that parsed before parse identically.

| # | Surface spelling (fixture line) | Accepted form | Parse action / lowering | Failure mode |
|---|---|---|---|---|
| F1 | `uses PlutusV3, VestingDatumV1;` (:2) | `uses <Module>, …;` header — IDENT-led (no new reserved word; `uses` stays a legal identifier in expression position), trailing `;` baked into the production, nonempty + duplicate-checked | Provenance only (`HUses`); module names carried no further — the ledger ABIs they denote are not compiled in | duplicate module → located `PASC-E2320`; a non-`uses` IDENT-led header → located `PASC-E2320` naming the locked form |
| F2 | `plutus v3;` (:3) | era clause with trailing `;` (new production alongside the plain newline form, which is untouched) | `HPlutus` as before (`Ast.target_version`, `Parse_type_meta.plutus_loc`) | unchanged (`PASC-E2301` unknown version) |
| F3 | `params ctx: PlutusV3.ScriptContext;` (:4) | dotted typed context binding with trailing `;`; its own surface — never the narrowing or script-argument-record machinery | sets `current_locked`; validates: lone item on the line (`PASC-E2311`), last segment canonically `scriptcontext` (`PASC-E2321`), era clause present (`PASC-E2321`), declared purpose (if any) = Spending (`PASC-E2303`) | rejects located; the plain `ctx: ScriptContext` without `;` keeps its exact prior behavior |
| F4 | `var` alone on its line + one `name: Mod.Type;` per line (:6-8) | locked typed var section (inline `var x: integer; …` untouched) | parse-time registration only — zero runtime presence, no `Bind` items | dotted var type without the locked params line → located `PASC-E2321`; duplicate binding → located `PASC-E2321`; a var line without its `;`, or a blank line inside the block, stays rejected |
| F5 | `SpendScript := ctx.ScriptInfo as PlutusV3.SpendingScript;` (:11-12) and `ClaimDatum := SpendScript.Datum as VestingDatumV1.VestingDatum;` (:14-15) | downcast assignment, optionally broken after `:=` (exactly one NEWLINE); shape-gated, no general dotted-expression grammar added | 1st assignment binds the spending script (subject must be the locked ctx, selector `ScriptInfo`); 2nd binds the datum (subject must be the spending var, selector `Datum`) and names the datum record (last segment of the `as` type); `as` type must equal the declared var type. Emitted as a let-bound always-true Cardano placeholder that `rewrite_cardano_bools` substitutes away in `post_resolve` — the lowered body is the clean require sequence | wrong subject/selector/order/third binding/wrong `as` type → located `PASC-E2321` |
| F6 | `require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));` (:17) | parenthesized two-operand require, free-function `SignedBy(<ctx>.TxInfo, <datum>.<field>)` | field index resolved against an in-file declared record → the existing `Cardano_signed_by_datum_record` (full residual lowering, identical plan to the route-register twin); record NOT declared in-file → the new `Cardano_signed_by_datum_ref` (parse-accepted, compile fail-closed — see F8) | wrong fn name / wrong context operand / non-datum root / field of wrong element type → located `PASC-E2321` (reusing the `PASC-E2201`/`PASC-E2202` field checks when a record is declared) |
| F7 | `require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));` (:18) | validity twin: `StartsAtOrAfter(<ctx>.TxInfo.Validity, <datum>.<field>)` | as F6 with `Datum_field_int` → `Cardano_validity_datum_record` (declared) / `Cardano_validity_datum_ref` (module-imported) | same located families; inclusive `>=` semantics identical to `Context.Validity.StartsAtOrAfter` |
| F8 | (F6/F7 against a module-imported record — the exact fixture) | parse-accepted; `Lower` refuses with a stable `PC-LOWER` message naming the read, the record, and the remedy ("declare 'type <record> record …' in-file to compile") | fail-closed: the positional index is ledger ABI the source does not carry; the parser never guesses one | `pascard check` / `compile` exit 1 with the located-class refusal (no crash, no silent default) |

Effective compile semantics for a locked program whose datum record IS
declared in-file (F4-F7 composed): `Lower.lower_program` yields
`Datum_bound { beneficiary = Some (field, index); deadline = Some (field,
index) }` with Spending purpose and the declared `plutus v3` target — the
same residual plan the legacy datum surface produces, verified by
evaluation in §3.

Deliberate non-goals (stays rejected): `purpose spending;` with a trailing
semicolon (per-form gating evidence: `plutus v3;` parses, `purpose …;`
does not — the locked fixture has no purpose clause); semicolon-spelled
shell-4 without the dotted params (`plutus v3; purpose spending; params
Context;` → `PASC-E2001` at the `purpose` semicolon, i.e. no blanket
semicolon mode).

## 3. Test evidence

All runs serialized (`-j 1`, `DUNE_CACHE=enabled`, direnv), on this
worktree.

**Build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1` → green.
Menhir conflict count is **unchanged from the pre-lane baseline**:
`menhir --explain` on the base grammar vs this grammar both report
"16 states have shift/reduce conflicts / 26 shift/reduce conflicts were
arbitrarily resolved"; the conflict-file diff is state renumbering only.
(An intermediate `VAR_KW nl …` form was replaced by the conflict-free
`locked_var_line` production after it briefly moved the count to 17/28.)

**New lane test** — `dune test -j 1 test/pascard/test_qr_locked_route.exe`
(11 cases, sequential stanza) → **OK 11/11**:

```
Ran: 11 tests in: 1.12 seconds.
OK
```

covering: the exact byte-frozen fixture parsed through the shipped CLI
route (`PASCARD_PUBLIC_CLI`), stdout pinned to
`name: FamilyVestingClaim / params: [ctx] / body: [require-cardano;
require-cardano; accept]`; the header trio alone; the var section +
downcast assignments; **value-level** semantics of the declared-record
locked program (compile + `Eval_reference.evaluate_validator_with_data`
against concrete script contexts):

- datum beneficiary signs + validity lower = datum deadline (1000) →
  **accept** (inclusive `StartsAtOrAfter`);
- unrelated signer, same window → **reject fail-closed**;
- datum beneficiary signs, validity lower = deadline − 1 → **reject**
  (one-tick boundary);

the exact fixture is fail-closed at compile (`PC-LOWER`, message names
`VestingDatum.beneficiary` + "fail-closed"); four located spot checks with
asserted exact `line:col` (`PASC-E2320` unknown IDENT header at 2:1;
`PASC-E2321` params-type at 3:8, bad context operand at 14:20, `as`-type
mismatch at 8:3); the FC00–FC07 route register (12 files) still parses
exit 0; FC01-claim still compiles to a residual artifact.

**Language test dir** — `DUNE_CACHE=enabled direnv exec . dune test -j 1
test/pascard/` → the only failures are the three recorded base signatures
`flagship-envelope:5`, `threshold-v2:15`,
`pascard-pc03-installed-api:0` (CMI-digest class: this lane touched
`lower.ml`/`ast.mli`, so the PC-03 pin mismatch is the documented
pre-merge state — re-pinning is the controller's merge job, exactly as
recorded for R-P in the register's integration section). One additional
transient `flagship-envelope:12` "validator timeout" during a contended
run passed on the isolated rerun of that runner (scheduling law: rerun the
smallest affected gate; assertion untouched).

**Full suite + failure-set check** — `DUNE_CACHE=enabled direnv exec .
dune test -j 1` (fresh run, stale `oUnit-*.log` deleted first) →
failure signatures extracted from the log and the fresh oUnit logs:

```
NEW vs base: []
base not failing now: ['a4g-fc05-residual:12']
```

12 of the 13 recorded base signatures reproduce identically (constant
provenance:6/7, CPS producer seams:0/1/10/11/12/13, flagship-envelope:5,
pascard-pc03-installed-api:0, test_blaster_theorem_keywords:2,
threshold-v2:15); `a4g-fc05-residual:12` passes on this tree (it also
passed on the DA lane's tree per DA-REPORT §110). **Zero new failing
signatures.**

**Route sweep** — `python3 scripts/test/family/route_sweep.py --langs
pascard --out /tmp/qr_route_sweep_pascard.jsonl` →

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  pascard   HOLD 154  IMPROVE   0  REGRESS   0
```

exit 0 (the gate fails on REGRESS only). IMPROVE 0 is the honest
pascard-side prediction, see §5.

**Grammar sanity** — `PAS-17 shell 4` (era+purpose, bare params, no
semicolons) already parsed at base and still parses (`program ShellFour;
plutus v3 / purpose spending / params Context / begin accept end.` →
exit 0); the semicolon-spelled variant stays rejected (per-form gating,
§2).

## 4. Fixture pin check

Five locked fixtures, sha256 before (branch point) and after (branch
head) — identical:

| fixture | sha256 (before = after) |
|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (matches plan §5's `3a8ae2ce…`) |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |

Route exits (before → after):

| route | before | after | expected |
|---|---|---|---|
| `cabol parse …cabol` | 1 (`CABOL-SYNTAX-ERROR` 10:36) | 1 | unchanged ✓ |
| `pascard parse …pascard` | 1 (`PASC-E2001` 2:5 — the recorded HARNESS.md baseline diagnostic) | **0** | **the lane's purpose** ✓ |
| `adabasic parse …abas` | 1 (`ABAS-E2101` 2:1) | 1 | unchanged ✓ |
| `karda check …karda` | 1 (syntax 1:1) | 1 | unchanged ✓ |
| `cardalog check …clog` | 1 (`CLOG-LC2-E-PARSE` 1:33) | 1 | unchanged ✓ |

## 5. GAP-class retirement claim + corpus sample

**Retired:** GAP-ANALYSIS-2026-10-02 §9 "Route landing + 618-row
re-verification" — the pascard route-landing half. Goal §2's "merge late;
depends on V/R/I/D/T/M forms being final" precondition is satisfied (W1+W2
landed; this branch point is W2-final). The locked register's PAS-01
header, PAS-05 var/`as` binding, PAS-07 parenthesized `require(…);`,
PAS-08 locked `SignedBy`, and PAS-10 `StartsAtOrAfter` spellings are now
route-accepted; the `accepted-pending-route` posture's parse-gate
exception (style-guide "Parse-gate note", plan §8 A5/A6) no longer applies
to the locked fixture itself.

**Corpus sample (WO item 5)** — the sweep above covered **all 154 pascard
corpus rows** (≥20 exceeded): 152 recorded `parsed-clean` stay clean
(HOLD), 152/152 unchanged. The 2 rows recorded
`parse-rejected-route-prelock` / `accepted-pending-route` **still reject —
their recorded diagnostics are accurate and their failures are NOT
locked-surface forms**, so this lane correctly does not flip them:

- `CU-201-nft-mint.pascard` — still `36:39 [PASC-E2001]`: the file carries
  `plutus v3`, routing it to the Menhir owner, whose grammar has no
  zero-arg `Context.Tx.MintsExactlyOne()` and no string-literal
  `AuthoritySpent("<hex>", n)` leg (the canonical route accepts FC04's
  spellings; the Menhir route does not). First-error class: Menhir-route
  mint-leg gap, not a locked form.
- `CU-012-…crowdfund-sc.pascard` — still `123:13 [PASC-P5-E010] unknown v2
  requirement "Datum"`: `require Datum.totalSum >= Datum.goal;` under
  `case` on the canonical route. First-error class: canonical-route
  datum-comparison form (PAS-15(11) family), not a locked form.

Prediction for the post-merge 618-row sweep: pascard contributes
152 HOLD + 2 still-rejected; the fixture-level IMPROVE this lane lands is
the locked fixture itself (verified by the pinned test).

## 6. Uncertainties / findings

1. **Module-imported datum records are fail-closed at compile.** The
   fixture's `VestingDatumV1.VestingDatum` has no in-file layout, so no
   honest positional index exists at parse time. The read parses into
   `Cardano_{signed_by,validity}_datum_ref` and lowering refuses with a
   stable `PC-LOWER` message naming the remedy. Admitted limitation (not
   hidden): `pascard check`/`compile` on the exact fixture exit 1. The
   alternative — assigning indexes by first-use order or inventing a
   module ABI — would be a fabricated semantics and was rejected. If the
   campaign later pins the `uses` modules' ABIs, the `_ref` predicates are
   the seam where resolution lands.
2. **Typing-lattice spelling for in-file records.** My value-level test
   declares the record Menhir-route style (`beneficiary:PubKeyHash`).
   Spelling `PaymentKeyHash` (the canonical-route twin's spelling, and
   presumably the real `VestingDatumV1` ABI's) hits the existing
   `PASC-E2504` Typing refusal on the Menhir route (its builtin lattice
   knows `PubKeyHash`). I did not widen the lattice — that would be a
   semantic change outside the WO's forms. Consequence: a locked program
   with an in-file record must spell field types in the Menhir-route
   vocabulary today.
3. **`pascard-pc03-installed-api:0`** fails as the documented CMI-digest
   class (this lane changed `lower.ml`/`ast.mli`/`pascard.mli`). Same
   posture R-P recorded: the pin is not touched in-lane; the controller
   re-pins at merge.
4. **Additive-only scope notes.** (a) `uses` is deliberately NOT a new
   reserved word (IDENT-led header), so no existing identifier named
   `uses` can break. (b) The locked var-section layout (`var` on its own
   line) is accepted for scalar `integer`/`boolean` bindings too — the
   layout is the locked surface's spelling (fixture:6-8); such programs
   were previously unparseable at all. (c) The locked assignment
   desugars to a let-bound always-true Cardano placeholder that
   `post_resolve` substitutes away, so locked vars have provably zero
   runtime presence; a program that somehow reads a locked var as a scalar
   sees the substituted value, never a stale binding (reads outside the
   locked shapes are not added by this lane).
5. **Menhir conflicts** stayed at the recorded 16/26 baseline
   (`--explain` diff = renumbering only); `parser.conflicts` needed no
   update.
6. The route sweep's `IMPROVE 0` for pascard is not a miss: see §5 — both
   pending rows fail for non-locked reasons, with their first-error
   classes recorded for the post-merge 618-row sweep.

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
(controller applies; the register currently ends at PAS-23). Insert after
PAS-05.

---

### PAS-05 (amended — locked register DO block, route-landed 2026-10-03)

The locked-register binding spellings now **parse on the shipped route**
(gap-closure QR lane); the parse-gate exception no longer applies to them.
Spell the context/datum bindings exactly:

```pascard
program FamilyVestingClaim;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;

var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;

begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
```

Form law (route-landed surface): the `uses` clause names modules and is
provenance — the route does not compile their ABIs in, so a datum record
imported through `uses` **must also be declared in-file to compile**
(`type VestingDatum record beneficiary:PubKeyHash deadline:Integer`);
against the undeclared module import the parse accepts and the compile
refuses fail-closed (`PC-LOWER`, never a guessed field index). Field
spellings in an in-file declaration follow the route's builtin lattice
(`PubKeyHash`/`Integer`). The two assignments bind the spending script
from `ctx.ScriptInfo`, then the datum from `<spending>.Datum` — in that
order, exactly two bindings, `as` types matching the `var` section; the
vars have no runtime presence (parse-time bindings only). The parenthesized
predicates are the locked twins of PAS-07/PAS-08/PAS-10:
`require(SignedBy(ctx.TxInfo, <datum>.<field>));` and
`require(StartsAtOrAfter(ctx.TxInfo.Validity, <datum>.<field>));` — same
inclusive `>=` validity semantics, same fail-closed missing-data posture
as their route-register spellings.

**DON'T** — a trailing `;` on any header other than `uses` / `plutus vN` /
the dotted locked `params` line (`purpose spending;` and the plain
`params Context;` stay rejected — the semicolon spellings are the locked
register's, not a general mode); a dotted expression anywhere except the
locked assignment/require shapes; a second ScriptContext binding or extra
`params` items on the locked line; reading `ClaimDatum.<field>` before the
two assignments bound it; inventing `uses` module names (PAS-05's original
DON'T stands: the sanctioned modules are the fixture's
`PlutusV3, VestingDatumV1`).

---
