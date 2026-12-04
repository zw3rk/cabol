# WORK ORDER — EP-KARDA: purpose forms, real lambdas, and `PlutusV3` as a Karda library

Read `LANE-RULES.md` in this directory first. It is binding.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-ep-karda`
- Branch: `family/ep-karda`
- Write list: `src/karda/`, `test/karda/`, and the report
  `lode/language-family/explicit-purpose-2026-10-12/lanes/EP-KARDA-REPORT.md`
- Test command:
  `OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/karda/runtest --force`
- Baseline commands: `karda check` and `karda compile` on the locked fixture
  and the 154 corpus files (117 pass and 37 are refused today).

Short names in this order: **LS** is `src/karda/locked_surface.ml`. **AUTH**
is the locked design,
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
lines 860 to 990 (actions LD-K1 to LD-K3). Read those lines; they contain the
source text of the library you will make real.

## Goal

Karda's locked surface compiles today, but its library is fiction. `PlutusV3`
is a parser keyword that resolves to nothing. The six validator combinators,
the context decode and four context views are hand-written OCaml. Helper
lambdas cannot be called.

The locked design already contains the library's source: a `PlutusV3` module
and a `VestingDatumV1` module, written in Karda (AUTH:905-955). Make that
text real: a small compiler for the locked grammar, and a library written in
Karda that holds the Plutus V3 schema and the combinators.

## Where Karda stands (reviewed 2026-10-12, at `9a1a4a52c`)

- **One module does everything.** LS has 3,364 lines: lexer 251-414, AST
  420-525, parser 570-1113, checker 1190-1939, CPS emission 1952-2767, six
  purpose decoders 2800-3223, assembly 3224-3364. Lowering is general inside
  a small grammar (`emit_expr`, LS:2300-2418).
- **The locked fixture** `test/family/locked_fc01/family_vesting_claim.karda`
  checks and compiles (30,412 bytes of UPLC text).
- **Limits of the grammar:** exactly one combinator and one export
  (LS:1724-1742, 1902-1913); a policy lambda has exactly two parameters
  (LS:1794-1806); a helper lambda is name-checked only and a call is refused
  with `KARD-E2829` (LS:1592-1598, 1646-1675); `* / mod` are lexed but have no
  parser rule; an index at depth takes exactly two keys (LS:645-731).
- **`PlutusV3` resolves to nothing** (LS:973, 1036, 1706). A program that does
  not import it still compiles. Other imports resolve through the OCaml table
  `Family_datums` (LS:1692-1717), not through files.
- **Hard-coded:** six combinators and `exportValidator` (LS:482-496,
  1041-1048, 1173-1180); the six decoders; four context views recognised by
  their text (LS:1328, 1383-1384, 652-700, 1401-1446).
- **Not implemented at all:** `module`, `constrType`, `cast`, `constrTag`,
  `constrFields`, `count`, `first`, projection, prefix application.
- **Two diagnostics name the wrong item:** in `| second :: _` the name binds
  the first element (LS:1736-1742, 1910-1913). Fix both in M1, with tests.

## What you test against

- **The six-purpose matrix** of `LANE-RULES.md`. Build it in M1; the later
  milestones reuse it.
- **Your own M1 artifacts.** M2 to M4 replace how the compiler works, not
  what a program means. Keep the M1 verdicts for the fixture and for every
  context in the seven `test/karda/test_karda_*_route.ml` files, and compare
  after each milestone.
- Compare verdicts, not UPLC bytes. Fresh-name counters make bytes brittle.

## Milestones

### M1 — The two missing purpose forms

Add them in today's tables. M4 moves them into the library; the tests stay.

- **No purpose (R1).** `PlutusV3.validator[f]`, where `f` has no parameters:

  ```
  imports:`PlutusV3;
  alwaysAccept:{[] 1b};
  compiledValidator:PlutusV3.validator[alwaysAccept];
  PlutusV3.exportValidator[`compiledValidator;compiledValidator];
  ```

  The combinator takes one argument and no datum type. The compiled script
  ignores its argument and decodes nothing
  (`Cabol_backend.Cps_builder.c00_accept` has that shape).
- **Any purpose (R2).** `PlutusV3.anyValidator[f]`, where `f` takes the raw
  context:

  ```
  imports:`PlutusV3;
  timeLock:{[ctx]
    require["too early";ctx[`tx;`validity;`from]>=1790000000];
    1b
   };
  compiledValidator:PlutusV3.anyValidator[timeLock];
  PlutusV3.exportValidator[`compiledValidator;compiledValidator];
  ```

  The context has three keys: `tx`, `redeemer` and `scriptInfo` (the spelling
  of AUTH:918). The body reads the transaction through ``ctx`tx`` and may read
  ``ctx`redeemer`` as raw data. A read below ``ctx`scriptInfo`` is a located
  error: it is unnarrowed. The compiled script decodes the context and has no
  purpose check. This needs an index at depth with more than two keys.
  R2 still requires the `scriptInfo` to be a constructor (user decision
  2026-11-12); its tag, arity and payload stay raw, and
  `--unchecked=ledger-context` keeps the old raw bind.
- **Named purposes** stay as they are. One combinator per file stays the
  rule (`KARD-E2831`).
- `karda eval` and `karda cost` refuse every locked file today. Make them
  work for locked files where the artifact gives it for free. Otherwise leave
  them and say so.

Check: R1 accepts under all six script-info shapes and a malformed one. R2
accepts under all six when the lower bound is at least 1790000000, and
rejects below it and on an infinite lower bound. A lambda with parameters in
`validator` is refused. The baseline list is unchanged.

### M2 — Lambdas that can be called, and smaller modules

- **Calls.** A user lambda can be applied with brackets. Lower it by static
  inlining: no recursion, no closures (AUTH:929-932). A lambda is typed where
  it is applied (AUTH:897-899). A helper that is never applied stays
  name-checked only, so the baseline does not move.
- **What the library needs:** a lambda or a type as a static argument; a
  projection with an elided argument, as in
  `spendingValidatorApply[datumType;userFunc;]`; prefix application, as in
  `constrTag maybeData`; local bindings inside a lambda.
- **Split LS** into modules of at most about 1,000 lines: lexer, AST, parser,
  checker, lowering, purpose decoding.

Rule KRD-22 of the style guide forbids helper calls, and
`test/karda/test_karda_locked_route.ml:523` pins `KARD-E2829`. Both change
here on purpose. List them in the report.

Check: a copy of the fixture whose two `require` lines live in helper lambdas
called from `claimLogic` gives the fixture's verdict on every context.

### M3 — Modules in source and `constrType`

- **`module X;`** at the top of a library file.
- **`imports:` resolves to a file:** first `X.karda` beside the importing
  file, then a library embedded in the binary from `src/karda/lib/`, then
  `Family_datums` as today. The extension `.karda` is *provisional*: the
  design names the files `PlutusV3.q` and `VestingDatumV1.q`, and every Karda
  source in this repository ends in `.karda`.
- **`constrType`** creates a nominal checked data type with a written
  constructor index and a field dictionary (AUTH:943-960). The scalar types
  `PlutusV3.PubKeyHash` and `PlutusV3.POSIXTime` exist.
- **Ship `VestingDatumV1`** exactly as AUTH:943-955 writes it. It must equal
  the `Family_datums` shape it shadows; 7 corpus files import it.

Check: the fixture compiles with its datum type read from the source module,
and keeps its verdicts. A second test compiles against a datum module in a
temporary directory that `Family_datums` does not hold; a wrong constructor
index and a wrong arity reject.

### M4 — The `PlutusV3` adapter in Karda

- **One primitive table in OCaml:** `cast`, `constrTag`, `constrFields`,
  `count`, `first`, `require`, and what else the library text cannot express.
- **`PlutusV3` written in Karda,** as AUTH:905-928: `unwrapJust`,
  `spendingValidatorApply`, `spendingValidator`. Then the five other named
  combinators and the two of M1 as library lambdas in the same style. The
  design gives no text for those seven; yours is *provisional*.
- **The context types and views declared in the library.** AUTH:973-977 says
  views are "declared generically by the resolved type interface", and that
  lowering "never recognizes the text of ``tx[`validity;`from]`` as a compiler
  trigger". LS:1383 does exactly that today. The design gives no syntax for
  declaring a view; choose the smallest form, mark it *provisional*.
- **Delete** the combinator table, the six decoders and the text-matched
  views.

Follow the design where it is stricter than today's code. AUTH:932-936
demands three context fields, TxInfo with tag 0 and 16 fields, a spending
script info with exactly 2 fields, and `Just` with exactly one field. Today's
code checks none of these. So some malformed contexts that are accepted today
will reject. That is intended. List every verdict that changes, and record
the UPLC text size of the fixture before and after. Measure only; do not
tune.

Check: the fixture compiles with no Plutus V3 schema knowledge in OCaml
beyond the primitive table. Verdicts equal the M1 artifacts on every
well-formed context.

## Out of scope

- **The older surfaces** (narrowing header, script-argument header, canonical
  array syntax, vector legs). They stay as they are. Their spending default
  needs a change in shared code and in frozen family tests; that is a later,
  separate batch.
- Moving the 135 mined `Family_datums` schemas into source.
- Role branching under R2. Propose a form in the report; do not build it.
- The corpus files, and any other language.

## Hand back

The branch builds, the lane tests pass, and the report says how far you got.
M1 and M2 are the minimum useful result.
