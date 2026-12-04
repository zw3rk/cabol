# WORK ORDER — EP-ADABASIC: checked purpose, one general lowering, modules as files

Read `LANE-RULES.md` in this directory first. It is binding.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-ep-adabasic`
- Branch: `family/ep-adabasic`
- Write list: `src/adabasic/`, `test/adabasic/`,
  `examples/adabasic/always_accept.abas`, the one line about that sample in
  `examples/adabasic/README.md`, and the report
  `lode/language-family/explicit-purpose-2026-10-12/lanes/EP-ADABASIC-REPORT.md`
- Test command:
  `OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/adabasic/runtest --force`
- Baseline commands: `adabasic check` and `adabasic compile` on the locked
  fixture and the 154 corpus files. Before the governance lane merged, 36
  checked and none compiled.

**AUTH** is the locked design,
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
lines 696 to 760 (the AdaBasic actions LD-A2 to LD-A4). Read those lines.

The line numbers below were taken at `9a1a4a52c`. The governance lane
(certifying, voting, proposing) has merged since and moved some of them, most
of all in `syntax_parser.ml` around the purpose line. Find the code by name.

## Goal

AdaBasic parses its locked surface and compiles almost none of it. There is
a typed IR, but no general lowering: `compile` tries a fixed list of
whole-program shapes. The locked fixture fails in the checker. No corpus file
compiles.

Make the locked surface a real language: the purpose is a checked property,
any well-typed program lowers, and modules are files.

## Where AdaBasic stands (reviewed 2026-10-12, at `9a1a4a52c`)

- **No separate locked surface.** The locked spellings are extra productions
  of the canonical parser: `TARGET PlutusV3`, `USES`, the two-token header
  with a purpose line, `DIM … = expr`. They build the same AST as the older
  header.
- **A typed IR exists** (`src/adabasic/basic_core.mli:147-324`). **No general
  lowering exists.** `compile_checked_contract`
  (`src/adabasic/adabasic_canonical_cli.ml:1460-1575`) runs a cascade of
  whole-body matchers, about 9,500 lines in 12 modules
  (`basic_core_residual`, `basic_value_residual`, `basic_datum_residual`,
  `basic_validity_end_residual`, `basic_rewarding_residual`,
  `basic_minting_residual`, `basic_context_residual`, and the structural
  case). Each returns `Not_applicable` for any other shape. The CPS helpers
  (`decode_script_context`, `decode_txinfo`, `list_field`, `lambda`, `fix`)
  are copied into five or six of them.
- **Trivial programs do not compile:** a lone `REJECT "no"`;
  `IF 1 < 2 THEN ACCEPT ELSE REJECT`; `REQUIRE Positive(3)` with a user
  FUNCTION.
- **The locked fixture** `test/family/locked_fc01/family_vesting_claim.abas`
  parses. `check` refuses it:
  `[ABAS-E2218] unknown ScriptContext field "Signers"`. The checker knows
  three context fields: `Script`, `Redeemer`, `ValidityEnd`
  (`src/adabasic/basic_check.ml:301-330`).
- **The purpose is mandatory** in both ASTs. `VALIDATOR Main` with no purpose
  is refused with `ABAS-E2101`.
- **A spending default reachable from `check`:** `check_items`, `check_item`
  and `check_statement` take `?(validator_purpose = Basic_core.Spending)`
  (`basic_check.ml:716`, `:759`, `:1388`), and the calls for FOR, IF and
  SELECT bodies omit the argument. So in a MINTING validator,
  `WITH Ctx.SCRIPT AS SPENDING` inside an IF arm passes `check`.
- **Reads are not checked against the purpose.** The intrinsics are
  "purpose-agnostic at check" (`basic_check_intrinsic.ml:1019`, `:1103`).
  `REWARD_WITHDRAWN_PRESENT()` checks in a SPENDING validator.
- **The library is OCaml tables:** 10 builtin types, 3 context fields, 28
  intrinsic names (`basic_check_intrinsic.ml:12-49`, `:251-271`), 31
  intrinsic IR nodes. `TARGET PlutusV3` is a string compare that selects
  nothing.
- **`USES <module>`** names a datum schema in the OCaml table
  `src/family_datums`. It is read only when the validator's first item is an
  initialised DIM. `USES NoSuchModuleXyz` checks and compiles. No name
  resolves to a file.
- **In source today:** `TYPE … AS ENUM | RECORD | CONSTR <tag> (…) | LIST OF T
  MAX n` and a single-expression `FUNCTION`, which is inlined. The
  constructor index is already written in source.
- **`format`** drops comments and rewrites a locked file into the older
  spelling (`src/adabasic/syntax_format.ml:284`, `:298`).
- **A reference evaluator for the IR exists,** test-only:
  `src/adabasic/basic_eval.mli`.

## What you test against

- **The six-purpose matrix** of `LANE-RULES.md`.
- **The older port of the same contract.**
  `examples/family/contracts/FC01-vesting/adabasic/claim.abas` compiles today.
  The locked fixture must give the same verdict on every context.
- **`Basic_eval`** for logic that reads no context.

## Milestones

### M1 — The purpose is a checked property

- **Optional purpose** in both ASTs.
- **No purpose (R1):**

  ```
  VALIDATOR Main
      ACCEPT
  END VALIDATOR
  ```

  Every context read in it is a located error. The compiled script ignores
  its argument and decodes nothing (`Cabol_backend.Cps_builder.c00_accept`
  has that shape).
- **Any purpose (R2):** a new purpose line, `ANY CONTEXT <name>`. The body
  may read the transaction and the redeemer. A purpose-specific read is a
  located error. The compiled script decodes the context and has no purpose
  check. The shared `Residual_sc_fragment` always adds a purpose check, so
  build this decode with `Cps_builder` in your own directory.
  R2 still requires the `ScriptInfo` to be a constructor (user decision
  2026-11-12); its tag, arity and payload stay raw, and
  `--unchecked=ledger-context` keeps the old raw bind.
- **One table classes every read:** the 28 intrinsics, the context fields,
  the `WITH` paths, a datum `DIM`, `PARAMETER`, bare `REDEEMER`. Each is one
  of: needs no context, reads the transaction, reads the redeemer, or needs
  one named purpose. The checker uses this table and nothing else for R1, R2
  and the named purposes.
- **The purpose reaches every nested block** and `check_expr`. Remove the
  three defaults. A purpose-specific read under the wrong named purpose is a
  located error.
- **Named purposes** keep their meaning. `ABAS-E2402` stays.
- **Migrate `examples/adabasic/always_accept.abas`** to the R1 form. The
  controller updates its digest pin
  (`test/family/family_contract_coverage.json`).
- `format` and `explain` print the new forms.

`test/adabasic/test_qr_route_landing.ml` pins the refusal of the R1 form, and
`test/adabasic/test_adabasic_installed_api.ml` pins a digest of every
interface file. Both change here on purpose; list each changed pin.

Check: the migrated sample compiles and accepts under all six purposes and a
malformed script info. Each kind of read is refused in R1 with its location.
The two defects above flip: the wrong narrowing in an IF arm is refused, and
`REWARD_WITHDRAWN_PRESENT()` in a SPENDING validator is refused.

### M2 — One general lowering; the locked fixture compiles

- **`Basic_core` to CPS, for any checked program:** literals, CONST, LET,
  COMPUTE, arithmetic, comparisons, AND, OR, NOT, IF, SELECT CASE, REQUIRE,
  ACCEPT, REJECT, inlined FUNCTION, record and CONSTR decode, `IN`, and the
  context reads `Datum`, `Signers`, `ValidityStart`, `ValidityEnd`.
- **One helper module** holds the context decoders. The purpose check is
  applied once, from the purpose.
- **The checker learns `Ctx.Signers` and `Ctx.ValidityStart`,** with the
  meaning AUTH:729-741 gives. `Signers` is a `LIST OF PaymentKeyHash`, and
  the whole list is validated before membership is evaluated. `ValidityStart`
  returns `t` for a finite closed lower bound and `t + 1` for a finite open
  one; an infinite or malformed bound rejects when the property is evaluated.
- **Wire it as the fallback** where the cascade ends today, so that every
  existing artifact stays byte-identical. Do not delete the shape matchers.
- LD-A2 (AUTH:702-711): a construct with no lowering is refused by the
  checker at its span, not later.

`test_qr_route_landing.ml` pins `ABAS-E2218` for the fixture. That changes
here on purpose.

Check: the locked fixture compiles through `adabasic compile`. Accept: signed
and at or after the deadline. Reject: unsigned, early, datum absent, wrong
constructor index, wrong arity, infinite lower bound, malformed script info,
and each of the five other purposes. Every verdict equals the older port's.
The time lock `ANY CONTEXT Ctx` / `REQUIRE Ctx.ValidityStart >= 1790000000`
accepts under all six purposes. A lone `REJECT`, the constant `IF` and the
user FUNCTION above compile.

### M3 — Modules as files

- **A library unit:** a file with TYPE and FUNCTION declarations and no
  VALIDATOR. Use the existing declaration syntax inside a
  `MODULE <name>` … `END MODULE` wrapper. The wrapper is *provisional*.
- **`USES name` resolves** to `name.abas` beside the importing file, then to
  a library embedded in the binary from `src/adabasic/lib/`, then to
  `Family_datums` as today. A name that resolves nowhere is a located check
  error (AUTH:719). If that changes a baseline row, list it.
- **Ship `VestingDatumV1.abas`.** It must equal the shape that
  `Family_datums` records for the fixture.
- **Redeemer labels** (`CASE Claim` under `SELECT CASE REDEEMER`) come from
  `CONSTR` declarations in a module. Today they are declared nowhere, and 48
  corpus files fail on the undefined name `REDEEMER`.

Check: the fixture takes `VestingDatum` from the file and keeps M2's
verdicts. A datum module in a temporary directory that `Family_datums` does
not hold works; a wrong constructor index and a wrong arity reject. One
corpus file with `SELECT CASE REDEEMER` compiles against a module you write
in your test directory, and is evaluated once per arm.

### M4 — `PlutusV3` as a source module

A shipped `PlutusV3.abas` declares the context fields and the intrinsics.
Each declaration names its types, the compiler primitive it is bound to, and
the purpose it requires. `TARGET PlutusV3` imports this module. The compiler
keeps one primitive table. The declaration form is new syntax and
*provisional*; keep it BASIC-shaped.

The read table of M1 and the name lists at `basic_check.ml:301-330` and
`basic_check_intrinsic.ml:251-271` then come from the module.

Check: those lists are gone from OCaml, and the fixture keeps its verdicts.

### M5 — `format` keeps what the author wrote (small)

`adabasic format` keeps comments and keeps the locked spelling of a locked
file.

Check: formatting the locked fixture gives back the fixture.

## Out of scope

- **The older surfaces:** the narrowing, record and legs text routes, the
  `contract …` identity ports, the retired `PROGRAM` form. They stay as they
  are.
- Writing intrinsic bodies in AdaBasic. The language has no sum type, option,
  raw data or map to express them. That is a language decision that is not
  made.
- Role branching under R2. Propose a form in the report;
  `WITH <ctx>.SCRIPT AS <PURPOSE>` is the nearest existing construct. Do not
  build it.
- The corpus files, and any other language.

## Hand back

The branch builds, the lane tests pass, and the report says how far you got,
with the corpus counts for `check` and `compile` before and after. M1 and M2
are the minimum useful result.
