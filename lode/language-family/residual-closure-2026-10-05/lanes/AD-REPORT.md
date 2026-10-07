# Lane AD report — adabasic initialized `DIM` compile gate (ABAS-E2279, datum modules)

RESIDUAL-CLOSURE-2026-10-05, stage R2. Worktree
`/Users/angerman/Projects/zw3rk/cabol-ad-res01`, branch `family/ad-res01`,
branch point = the R1-exit HEAD `fc599bb93`. Worker: GLM-5.3-Flash
implementation lane per the campaign's provider directives. Independent
GLM-5.3 review expected per COMMON-LAWS. All commands below were executed
in this worktree during this lane.

## Summary

**Mission option 1 — the gate is SHIPPED (closed), not recorded.** The
initialized datum-module `DIM` — the locked ABA-27 skeleton's datum decode
— now checks and compiles: `DIM ClaimDatum AS VestingDatum = Ctx.Datum`
resolves its record against the mined datum-module set (Family_datums, the
lane D-S library; K3 extended nothing in R1, so this lane re-provisioned
nothing — the installed set is still the 135 mined schemas, verified by
count at this HEAD) and lowers through the substrate's EXISTING WITH-DATUM
routes unchanged. Corpus evidence at the check/compile level: CU-133
(`DIM BountyState AS MathBountyDatum = Ctx.Datum`) now compiles end-to-end
(`adabasic check` exit 0, route-verified in this worktree).

## Corrections (R2 fix round — review wave 1; recorded, not rewritten)

The independent review (REVISE,
`lode/critical-review/residual-closure-r2/ad/REVIEW.md`) found one
report-honesty defect (F1) and one code defect (F2), plus three
informational notes. Per the L2A precedent (`lanes/L2A-REPORT.md`,
"Correction (R1 fix, mandatory)"): the original text stands as written and
is corrected HERE — history is not rewritten.

**F1 (HIGH — the "CU-133 compiles end-to-end" claims above are FALSE;
CU-133 is checks-clean only).** Three sentences claimed it: this
Summary's "CU-133 … now compiles end-to-end (`adabasic check` exit 0
…)", the corpus-evidence line "**1 compiles clean end-to-end (exit 0)**",
and Proposal 1's DO clause "(the locked skeleton; CU-133 compiles
end-to-end)". The runs behind them were real, but the LABEL was wrong:
the `check` route is parse + `Basic_check.check` only — `check_source`
never lowers (`src/adabasic/adabasic_canonical_cli.ml:1176-1180`), so a
check-route exit 0 is not compile evidence. The refusing code
(`ABAS-CTX-CORE`, `src/adabasic/basic_context_residual.ml:100-102`) is
compile-route code the check route never reaches. Mechanism: unlike
L2A's cached-green masking, nothing was masked here — the lane ran the
check route and misread its exit as an end-to-end witness. Corrected
claims (re-run in this fix-round worktree, exit codes observed directly):

- CU-133 `check` → **exit 0, `ok:` — checks clean** (parse + check).
- CU-133 `compile` → **exit 1**: `61:1: error: [ABAS-LOWER]
  [ABAS-CTX-CORE] CONTEXT validator body must be WITH … SCRIPT, WITH
  DATUM, MATCH REDEEMER`; `contract compile` and the lowering
  `contract check` refuse identically. CU-133's decoded body is
  REJECT-only and is owned by no residual route.
- The boundary is PRE-EXISTING and AD-independent: the in-source
  `WITH DATUM` spelling of the same un-owned shape refuses identically
  (the pass is a no-op for programs without `Dim_init`).

What STANDS: the capability compiles end-to-end for residual-owned
bodies — the DIM signer+fence policy compiles through the real CLI to
67,115 bytes of UPLC + `.uplc.map` (`mode=residual stamp=[RESIDUAL-SC]
ok`), and all value-level CEK evidence is unaffected. The 90-refusal
tally stands as CHECK-level evidence (its section header already said
so); only the CU-133 line's "compiles" wording was false. Proposal 1's DO
clause is corrected in the fix-round addendum below; Proposal 2's DO
("route-verified `check` exit 0") was accurate as written and stands.
The boundary itself is now uncertainty 7 (an admitted, scoped
limitation).

**F2 (LOW — resolved in CODE, not by amending the proposal text).**
`merge_injections` compared synthesized records structurally; spans made
two validators DIMming the SAME spelling to the SAME mined shape always
unequal, so the second was refused E2213 with a false "different mined
shapes" message. Fixed in commit `9b60f9910`: `same_shape` compares the
record name spelling and the ordered field spellings/types — never
spans — with a fail-closed structural fallback for non-record pairs.
Why code, not text: (a) the E2213 message lied in its only real firing
class, and this surface's law is exact located diagnostics; (b) the
pass's own intent (same-shape merge, different-shape refusal — which the
drafted ABA-30 DON'T already described) was defeated by the span leak,
so the fix makes the code match both the intent and the proposed law;
(c) additive-law clean — every initialized-DIM program was refused at
base (E2279), so same-shape acceptance lives entirely inside the new
form's space, the same class of flip the mission ordered. Honest
sharpening discovered by the fix: with first-hit USES resolution, two
colliding injections always carry IDENTICAL fields (one spelling-key
resolves to one module+constructor), so the only reachable merge refusal
is the case-colliding spelling pair — the E2213 parenthetical now states
that law, and a genuinely different shape under one spelling-key is
unreachable (still refused structurally should the resolution law ever
change; no mined module records a same-named constructor to test it
with). Tests (A/B-verified this round: both FAIL against the pre-fix
pass, PASS with it): same-shape same-spelling second DIM accepted (one
merged record, both validators WITH-DATUM); case-colliding spelling
refuses E2213 at 11:21 naming the collision law. Lane suite 10/10 OK.

**F3 (INFO — recorded; not trivially removable).** The arm after the
`Dim_init` binding is UNREACHABLE (`first_dim_init` only yields
`Dim_init`) but NOT removable: `declaration_node` also carries
`Dim`/`Let`/`Const`/`Typed_const`, so the arm completes exhaustiveness
and plain deletion fails the build. It now enumerates the remaining
constructors explicitly — a future constructor fails the build there
instead of silently passing through a wildcard (commit `9b60f9910`).

**F4 (INFO — register text).** `rewrite_scope` rewrites `<Name>.<Field>`
across the body without shadowing tracking: a local rebinding of the DIM
name after the DIM, followed by a qualified read, reads the datum field,
not the local. Added to ABA-30's DON'T in the addendum below.

**F5 (INFO — no action).** The lazy USES validation stands as disclosed
in the semantics table ("and the type unresolved").

**Root cause (at the base commit).** Two stacked refusals:

1. `src/adabasic/basic_type_check.ml:87-123`
   (`resolve_type_from_registry`): a declared type resolves against the
   program's SOURCE type declarations only — a USES-module type has no
   registry entry, so the locked fixture's `AS VestingDatum` reported
   `ABAS-E2201 unknown type "VestingDatum"` at 7:23 (the recorded
   fixture-check state).
2. `src/adabasic/basic_check.ml:782-794` (the `Dim_init` case of
   `check_item`, at base): even a resolvable type then hit the
   unconditional gate — `error_at declaration.span dim_initializer_lowering
   "DIM with an initializer has no checked lowering yet …"` (ABAS-E2279).

**Design (additive; no patched-around lock).** A new check-entry pass,
`src/adabasic/basic_datum_module.ml` (529 lines, private module), lowers
the SANCTIONED form by rewriting it into the surface's existing datum
decode — `WITH DATUM AS <record>` — with the record SYNTHESIZED from the
mined module schema. After the rewrite the checked core is exactly the
shape the WITH-DATUM routes already own, so the lowering reuses the
substrate unchanged:

- the lane T-A validity-end route (signer + `Ctx.ValidityEnd` fences —
  the campaign's FC01 shape), the lane D-A continuation reads, the lane
  V-A value predicates, and the CONTEXT residual all see an ordinary
  WITH-DATUM body;
- the own-datum decode's fail-closed semantics are inherited as-is
  (Constr tag 0 pinned, positional field decodes, exact-arity field
  lists).

**Fail-closed laws** (all located; new codes E2285–E2289; verified each
through the CLI route, exact positions in the test file):

| refusal | law | location |
|---|---|---|
| `ABAS-E2285` | a USES line names a module the mined set does not carry | the USES spelling |
| `ABAS-E2286` | the module is mined but shape-unrecorded (the D-S mined-never-invented law) | the USES spelling |
| `ABAS-E2287` | no USES module records a constructor of the declared name | the DIM's type position |
| `ABAS-E2289` | the declared constructor's recorded Constr tag ≠ 0 (the own-datum decode has no tag spelling) | the DIM's type position |
| `ABAS-E2288` | a recorded field type is outside the decode surface (byte/integer-typed fields only: Integer, ByteString, PaymentKeyHash, PosixTime); message names the module, field, and recorded type | the DIM's type position |
| `ABAS-E2218` | an unknown field of the synthesized record (the record checker's own code) | the field spelling |
| `ABAS-E2279` | the sharpened gate: every initialized-DIM shape the lane does not lower (builtin-typed init, source-RECORD type, non-datum initializer, datum DIM after a leg, no-CONTEXT purpose line) | the DIM declaration |
| `ABAS-E2201` | unchanged: a non-builtin type with NO USES lines at all | the DIM's type position |

`Basic_check.check` now expands through the pass (`basic_check.ml:1944`,
`check`/`check_expanded`); programs without the form pass through
unchanged (the pass only ever looks at a validator's FIRST initialized
DIM). The adabasic library gains the `cabol.family_datums` dependency
(`src/adabasic/dune`).

## Coordination with R1 (per WO method constraint 3)

- **K3** (`lanes/K3-REPORT.md`): the module set state is reused as-is —
  K3 flipped karda rows via checker resolution + artifact retargets and
  extended `Family_datums` by nothing (its CU-019/CU-033 gaps record that
  provisioning is controller-owned). Verified at this HEAD:
  `grep -c "module_name = " src/family_datums/family_datums_data.ml` →
  **135** (the mined base). K3's exact-canonical-first law is karda-side
  (`src/karda/locked_surface.ml`); adabasic's USES-order law below is this
  lane's own, stated in the register proposal.
- **A1** (`lanes/A1-REPORT.md`): its uncertainty (3) named exactly this
  lane — "the checked-route gates (ABAS-E2201 stand-in module resolution,
  ABAS-E2279 initialized-DIM) stand per ABA-27 and are not discharged by
  this lane". This lane discharges the DIM gate; the E2201 half is
  discharged only for USES-resolvable types (the no-USES case keeps
  E2201, verified by test).

## Semantics table (the one new surface behavior)

| form | before (base) | after |
|---|---|---|
| `DIM X AS T = <Ctx>.Datum`, first body item of a SPENDING CONTEXT validator, `T` declared by a USES module, all mined field types on the decode surface, tag 0 | `ABAS-E2201` (module type) or `ABAS-E2279` | checks; qualified reads `X.f` lower as positional own-datum field decodes; body lowers through the WITH-DATUM routes (T-A/D-A/V-A/CONTEXT) with fail-closed decode semantics |
| same shape, any field typed outside the decode surface | E2201/E2279 | `ABAS-E2288` naming module/field/recorded type |
| same shape, recorded tag ≠ 0 | E2201/E2279 | `ABAS-E2289` |
| `T` not declared by any USES module (mined modules present) | E2201 "unknown type" | `ABAS-E2287` (the type IS resolvable-vocabulary; the diagnostic names the law) |
| a USES module not in the mined set (and the type unresolved) | E2201/E2279 | `ABAS-E2285` at the USES line |
| all candidate USES modules shape-unrecorded | E2201/E2279 | `ABAS-E2286` at the USES line |
| `T` source-declared, or builtin (`INT`), or initializer ≠ context-datum, or datum DIM not first, or no CONTEXT line | E2201/E2279 | the sharpened `ABAS-E2279` gate naming the sanctioned shape (builtin/none-of-the-above without USES: E2201 unchanged) |
| `X.Nosuch` (unknown field) | E2201/E2279 | `ABAS-E2218` at the field ("unknown field \"Nosuch\" in datum record \"VestingDatum\"") |

Additive-only: every previously-refused program stays refused (only the
diagnostic sharpens), except programs using the NEW sanctioned form —
exactly the flip the mission orders. Parse trees, format round trips, and
the corpus parse sweep are untouched (the pass lives inside check; no
parse or format route sees the rewrite).

## Value-level evidence (test/adabasic/test_ad_datum_module_dim.ml, 8 cases at round 1 — 10 after the fix round's two merge-law cases; all run in this session)

`./_build/default/test/adabasic/test_ad_datum_module_dim.exe` →
`Ran: 8 tests in: 0.15 seconds. OK`

1. **Signer leg (field 0, bytes decode)**: the module-DIM policy
   (`REQUIRE TRANSACTION_SIGNED_BY(ClaimDatum.Beneficiary)` + fence)
   accepts owner-signed / rejects other-signed / rejects empty-signers on
   concrete ScriptContext Data (datum `Constr 0 [pkh; posix]`).
2. **Fence leg (field 1, integer decode)**: `Ctx.ValidityEnd <= 
   ClaimDatum.Deadline` boundary ticks — closed upper t → effective t:
   accept at deadline−1 and AT the deadline, reject at deadline+1;
   PosInf bound rejects (fail closed, never wall-clock); a later datum
   deadline moves the boundary (the read is a real field decode).
3. **Positional shape**: wrong constructor tag rejects; fields swapped
   (integer at 0, bytes at 1) reject — reads are positional, never
   name-guided.
4. **Equivalence pin**: the module-DIM program and the same policy
   spelled with an in-source TYPE RECORD + WITH DATUM decide every
   concrete case identically (accept/accept, reject/reject ×3), and the
   strict `<` fence rejects the boundary tick in BOTH spellings — the
   rewrite lands on the WITH shape, so the semantics ARE the WITH
   semantics.
5. **Check-positive**: the checked contract carries the synthesized
   `VestingDatum` record and the validator body is the WITH-DATUM shape
   (`With_as` over a `Record` reference wrapping the two REQUIRE legs).
6–8. **Located diagnostics**: exact code + 1-based line/column for
   E2285 (3:6), E2286 (3:6), E2287 (7:21), E2288 (7:21, message names
   `wallets`), E2289 (7:21), E2201-no-uses (5:21), E2218 (8:44), and the
   sharpened E2279 gate for five unlowered shapes (builtin init 7:3,
   source-record type 9:3, non-datum init 7:3, datum DIM after a leg
   8:3, no-CONTEXT purpose line 5:3).

**QR route-landing flips** (`test/adabasic/test_qr_route_landing.ml`,
11/11 OK): the two pins that asserted the gate now assert the capability,
never weakened:

- the locked fixture's check-route pin moved WITH the diagnostic: the
  fixture's DIM resolves (asserted negatively — no E2201 at line 7, no
  E2279 anywhere) and the honest refusal is the unsanctioned
  `Ctx.Signers` read at 10:43 (`[ABAS-E2218] unknown ScriptContext field
  "Signers"` — the sanctioned spelling is TRANSACTION_SIGNED_BY over the
  datum field). The five PROTECTED route exits are parse exits and are
  unchanged (see fixture section).
- the datum-module DIM program QR gated now checks (Ok); new located
  negatives pin E2287 (line 6) and E2285 (line 3). The unlowered-shape
  E2279 pin (`DIM Fee AS INT = 3` at 4:3) is unchanged.

## Corpus evidence (check/compile level — capability evidence, no row flips)

The adabasic corpus route is parse-level (HARNESS.md), so no row flips
and no artifacts were touched. For honesty about what the closed gate
does and does not discharge, all **91** corpus `.abas` artifacts spelling
`DIM … AS … = …` were run through the check route in this worktree
(serialized; full per-row record `/tmp/ad_corpus_final.tsv`):

- **1 compiles clean end-to-end (exit 0)**: CU-133-plutus-cardano-samples
  (`DIM BountyState AS MathBountyDatum = Ctx.Datum` + sanctioned legs) —
  `dune exec adabasic -- check examples/…/CU-133-….abas` → exit 0, `ok:`.
- 90 still refuse, each PAST the DIM at its next honest boundary:
  28 × E2288 (mined field types outside the decode surface — lists,
  maps, strings, unrecorded), 20 × E2204 (unsanctioned context reads
  like `REDEEMER` — the CU-005 class), 19 × E2287 (artifact type name
  not among the USES module's recorded constructors), 16 × E2218
  (unsanctioned `Ctx.Signers`/`Ctx.ValidityStart` reads — the locked
  fixture's class), 6 × E2286 (shape-unrecorded modules — K3's
  CU-019/CU-033 class), 1 × E2279 (an initialized DIM shape the lane
  does not lower).

The classes beyond the DIM (E2204/E2218 context reads; E2288 rich field
types) are the NEXT boundaries — recorded here so no later stage treats
them as hidden. Unblocking is a separate surface decision (sanctioned
context-read spellings) and a datum-route extension (rich field types);
both outside this WO's ACL.

## Gates (all run in this session)

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
- **Full serialized suite**: `DUNE_CACHE=enabled direnv exec . dune test
  -j 1` (log `/tmp/ad_fulltest.log`) → exit 1 with EXACTLY the 17
  recorded base signatures. Signature diff over the log vs
  `base-test-failures.txt`: `BASE: 17 | LOG: 17`,
  `NEW (in log, not in base): []`, `BASE not in log: []` — no new
  failing signature, none masked (all 17 are recorded deterministic
  assertions; the one-to-one match leaves no flake to rerun). The
  failing set contains no adabasic executable from this lane (the 17:
  a4g-fc05-residual:12; adabasic-installed-api:{0,1,8} — the recorded
  syntax_ast.mli digest pins, UNTOUCHED by this lane (no syntax_ast.mli
  change); constant provenance:{6,7}; CPS producer seams:{0,1,10,11,12,13};
  flagship-envelope:5; lsp_compile_helper:5; pascard-pc03-installed-api:0;
  test_blaster_theorem_keywords:2; threshold-v2:15).
- **Sweep**: `python3 scripts/test/family/route_sweep.py --langs adabasic
  --out /tmp/ad-sweep-adabasic.jsonl` → exit 0, **154 rows: HOLD 154,
  IMPROVE 0, REGRESS 0** (all-hold is the expected post-A1-merge state;
  this lane touched no artifacts and the corpus route is parse-level).

**Fix-round gates (all run in the fix-round session, after commits
`9b60f9910`):** build `DUNE_CACHE=enabled direnv exec . dune build -j 1`
→ exit 0; lane suites `test_ad_datum_module_dim.exe` → **Ran: 10 tests
… OK** (8 round-1 + 2 merge-law; the two new cases were A/B-verified to
FAIL against the pre-fix pass), `test_qr_route_landing.exe` → **Ran: 11
tests … OK**; **forced** full suite `DUNE_CACHE=enabled direnv exec .
dune test -j 1 --force` (log `/tmp/ad-fix-fulltest.log`, exit 1) → the
9 failing OUnit blocks carry EXACTLY the 17 base signatures (2+6+3+1+1+
1+1+1+1 = 17 failing cases; distinct `suite:case` extraction = the 17
recorded lines; NEW: none, missing: none) — the seeded
`GENERATED-PROPERTY-FAILED … generated-model-invalid-renderers seed=51888`
line is present exactly once here AND in both round-1 logs
(`/tmp/ad_fulltest.log`, `/tmp/ad-review-fulltest.log`), its suite's
OUnit summary reports OK, so it is a tolerated constant, not a failure;
no flake observed (no rerun needed); sweep → **154 rows: HOLD 154,
IMPROVE 0, REGRESS 0**, exit 0; fixture pins byte-identical before and
after; the five protected route exits 0 before and after (cabol parse,
pascard parse, adabasic parse, karda check, cardalog check). CU-133
re-run this round: `check` → exit 0 `ok:`; `compile` → exit 1
CTX-CORE at 61:1 (the F1 relabel's grounding).

## Fixture pin check (before AND after — identical)

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, both runs: cabol parse 0, pascard parse 0, adabasic parse 0,
karda check 0, cardalog check 0. The abas pin matches the register's
§Evidence-tiers pin. The fixture's BYTES and its five protected route
exits are unchanged; the fixture's `check`-route diagnostic moving past
the DIM is this lane's mission (the QR pin records it, above).

## Commits on `family/ad-res01`

1. `19f416551` — the lowering: `basic_datum_module.ml` (new pass),
   `basic_check.check` expansion, sharpened E2279, dune
   `cabol.family_datums` dependency.
2. `7f78df1a0` — value-level + located-diagnostic tests
   (`test_ad_datum_module_dim.ml`, 8 cases) + the builtin-type bypass in
   `resolve_type`.
3. `bbc47376d` — QR route-landing pins flip with the closed gate.
4. (this commit) — report + dispositions.
5. `9b60f9910` — (fix round) F2: `merge_injections` compares
   shape-relevant fields only + the two merge-law tests (A/B-verified);
   F3: the exhaustiveness arm enumerates the dead constructors.
6. (this commit) — (fix round) report corrections section (F1 relabels
   CU-133 checks-clean, records the CTX-CORE boundary as uncertainty 7),
   proposal addendum (corrected Proposal 1 DO; amended ABA-30 DON'T with
   the F4 shadowing line).

## Uncertainties / findings for the reviewer

1. **The locked fixture still refuses its CHECK route — by recorded
   design, not by omission.** Its signer/fence legs spell
   `ClaimDatum.Beneficiary IN Ctx.Signers` and
   `Ctx.ValidityStart >= ClaimDatum.Deadline`; `Ctx.Signers` and
   `Ctx.ValidityStart` are not sanctioned ScriptContext reads on this
   surface (the corpus record — e.g. CU-146's artifact banner — and the
   ABA-27 DON'T both treat the intrinsics
   TRANSACTION_SIGNED_BY/TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER as the
   sanctioned spellings). Lifting them is a surface decision outside this
   WO; the QR pin now records the honest post-DIM state. The five
   PROTECTED fixture route exits (parse) are untouched.
2. **Resolution law: USES order is the shadowing law.** The declared type
   resolves against the first USES module whose mined schema records a
   constructor of that name (case-insensitive). No mined-module
   case-collision exists today (K3's two CamelCase collision pairs are
   karda-side names; neither pair is an adabasic USES spelling — and
   even if it were, first-hit-wins is deterministic). Proposed as
   register text below.
3. **The desugar scope is the rest of the block** — the DIM's decoded
   fields stay in scope to the end of the enclosing body (WITH parity).
   A datum-module DIM not at the first body item keeps the sharpened
   gate (the sanctioned skeleton has it first); nested initialized DIMs
   inside the scope keep the gate.
4. **Rich mined field types refuse (E2288).** 28 of the 91 corpus
   initialized-DIM artifacts carry list/map/string/unrecorded field
   types in their mined shapes; the datum routes decode byte- and
   integer-typed fields only. This is the honest boundary of "lowered
   through the substrate" — extending the decode surface is a
   substrate-route change, not a checker rewrite, and is recorded (not
   patched around with a lossy coercion).
5. **Whole-record values are not sanctioned** (the DIM name itself binds
   no core value; only qualified field reads lower) — WITH parity. A
   bare `ClaimDatum` use reports `ABAS-E2204` at the name.
6. **No goldens to regenerate**: the lane touched no corpus artifacts
   and the new tests assert live compile+eval outcomes (no golden
   files); the QR/AD test updates are in-lane and assertion-preserving.
7. **(fix round) The compile-route context-residual boundary is an
   admitted, scoped limitation.** A decoded validator body that no
   residual route owns — concretely a REJECT-only body, as CU-133's —
   refuses on every compile route with `ABAS-CTX-CORE`
   (`basic_context_residual.ml:100-102`), identically for the DIM
   spelling and the pre-existing WITH DATUM spelling (the boundary
   predates this lane and is unchanged by it). DIM programs whose legs
   are residual-owned (signer/fence/value-predicate shapes) compile
   end-to-end; checks-clean-but-unowned bodies stop at this boundary
   until a residual route owns their shape. Unblocking is a residual
   surface decision outside this WO's ACL.

## REGISTER PROPOSAL

(You propose, controller applies. Drafted as an amendment to ABA-27's DIM
note plus a new rule; numbering assumes same-stage siblings may race.)

**Proposal 1 — amend ABA-27's initialized-DIM note (gate closed
2026-10-08, residual-closure R2 lane AD).** Replace ABA-27's
"check/compile-gated (ABAS-E2279) until datum modules land" sentence and
the matching DON'T clause with:

> The initialized datum-module DIM now checks and compiles (residual-
> closure R2 lane AD): `DIM <name> AS <Type> = <Ctx>.Datum` as the FIRST
> body item of a `SPENDING CONTEXT` validator lowers as the own-datum
> decode — `<Type>` resolves through the program's `USES` lines against
> the mined module set (Family_datums), and each qualified read
> `<name>.<Field>` lowers as a positional field decode with fail-closed
> shape semantics (wrong tag, wrong arity, wrong field type ⇒ reject).
> DO (the locked skeleton; CU-133 compiles end-to-end):
>
> ```basic
> USES VestingDatumV1
> VALIDATOR Claim
>     SPENDING CONTEXT Ctx
>     DIM ClaimDatum AS VestingDatum = Ctx.Datum
>     REQUIRE TRANSACTION_SIGNED_BY(ClaimDatum.Beneficiary)
>     REQUIRE Ctx.ValidityEnd <= ClaimDatum.Deadline
>     ACCEPT
> ```
>
> DON'T: a `USES` module the mined set does not carry (ABAS-E2285, at the
> USES line); a type no USES module records (ABAS-E2287, at the DIM) or a
> shape-unrecorded module (ABAS-E2286); a datum field typed outside the
> decode surface (ABAS-E2288 — Integer, ByteString, PaymentKeyHash,
> PosixTime lower; lists/maps/strings do not); a recorded constructor
> whose tag is not 0 (ABAS-E2289); the initialized DIM anywhere but the
> first body item, under a non-SPENDING purpose, without the CONTEXT
> line, or with a non-`<Ctx>.Datum` initializer (the sharpened ABAS-E2279
> gate); or reading `Ctx.Signers`/`Ctx.ValidityStart` on the decoded
> fields' policy (not sanctioned — spell
> TRANSACTION_SIGNED_BY / the Ctx.ValidityEnd fence over the datum
> fields; the locked fixture's own legs record this boundary).

**Proposal 2 — new rule ABA-30 (datum-module DIM resolution law).**

> **ABA-30 — A datum-module DIM resolves one spelling through USES order;
> the mined shape is the whole truth.** The declared type of
> `DIM <name> AS <Type> = <Ctx>.Datum` resolves against the FIRST `USES`
> line whose mined module records a constructor of `<Type>`
> (case-insensitive; either CamelCase or snake spelling names a module).
> The synthesized record carries the mined field spellings and order —
> reads are positional at runtime, so the artifact spells
> `<name>.<Field>` case-insensitively but never reorders or invents
> fields; an unknown field refuses located (ABAS-E2218). DO
> (CU-133, route-verified `check` exit 0):
>
> ```basic
> USES MathBountyDatumV1
> DIM BountyState AS MathBountyDatum = Ctx.Datum
> ```
>
> DON'T: two USES lines relied on to merge shapes (first hit wins — one
> spelling carries one mined shape; a second validator DIMming the same
> spelling to a different module's shape is a duplicate-type refusal);
> renaming mined fields in the artifact (the mined spelling is the
> diagnostic vocabulary); or shadowing a decoded field name with a local
> (the decoded names bind like WITH-DATUM fields; a duplicate binds as
> ABAS-E2202).

### Fix-round addendum (R2 review wave 1 — the controller applies THESE versions where they differ)

**Corrected Proposal 1 DO clause (F1).** Replace Proposal 1's DO line
"(the locked skeleton; CU-133 compiles end-to-end)" with:

> DO (the locked skeleton; the residual-owned policy compiles end-to-end
> — 67,115 bytes of UPLC + `.uplc.map` through the real CLI; CU-133
> checks clean, `check` exit 0, and still refuses at the pre-existing
> ABAS-CTX-CORE boundary on the compile routes because its REJECT-only
> body is owned by no residual — see the report's uncertainty 7):

The DON'T clause of Proposal 1 stands as drafted.

**Amended Proposal 2 / ABA-30 (F2 fixed in code; F4 DON'T line).** With
`merge_injections` now comparing shape-relevant fields only (commit
`9b60f9910`), ABA-30's first DON'T clause is TRUE as drafted for the
same-shape case; the DON'T is restated precisely and extended (the
controller applies this version of ABA-30's DON'T):

> DON'T: two USES lines relied on to merge shapes (first hit wins — one
> spelling carries one mined shape); two validators DIMming the same
> spelling to the same mined shape merge as one declaration, and a
> case-colliding second spelling of the type refuses ABAS-E2213 (one
> case-folded name carries one declaration — spell the type identically
> in every validator to share the mined shape); renaming mined fields in
> the artifact (the mined spelling is the diagnostic vocabulary);
> shadowing a decoded field name with a local (the decoded names bind
> like WITH-DATUM fields; a duplicate binds as ABAS-E2202); or rebinding
> the DIM name locally after the DIM and then reading `<Name>.<Field>`
> (the qualified read lowers as a datum field decode regardless of the
> local — the rewrite does not track shadowing; never rebind the DIM
> name).

## Dispositions

`lanes/AD-dispositions.json` — an empty row set: the WO names no corpus
rows (the R1 terminal-state law applies to capability rows only when
named), the corpus route is parse-level, and no artifact was touched.
The capability gate itself is SHIPPED (goal §0.2 item 2, third bullet):
adabasic initialized `DIM` compiles.
