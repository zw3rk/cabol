# WORK ORDER — EP-PASCARD: checked casts, a compiler for the locked surface, units in source

Read `LANE-RULES.md` in this directory first. It is binding.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-ep-pascard`
- Branch: `family/ep-pascard`
- Write list: `src/pascard/`, `test/pascard/`, and the report
  `lode/language-family/explicit-purpose-2026-10-12/lanes/EP-PASCARD-REPORT.md`
- Test command:
  `OUNIT_RUNNER=sequential timeout 3600 dune build -j 1 @test/pascard/runtest --force`
- Baseline commands: `pascard check` and `pascard compile` on the locked
  fixture and the 154 corpus files (116 pass and 38 are refused today).

**AUTH** is the locked design,
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
lines 302 to 330 (the locked fixture and the meaning of its casts) and 641 to
696 (actions LD-P2 to LD-P4). Read those lines.

## Goal

In PasCard the cast states the purpose:
`ctx.ScriptInfo as PlutusV3.SpendingScript`. The design says that
`value as Type` is a checked narrowing expression that "returns the named
type or rejects the validator at that source expression" (AUTH:321-327,
645-650).

Today the cast is erased. The locked surface is a parse-time state machine
that knows one program shape, `uses` resolves to nothing, and the locked
fixture does not compile.

Make the locked surface a real language: a small compiler in which the cast
is checked, the three purpose forms follow from what the program casts, and
units are source files.

## Where PasCard stands (reviewed 2026-10-12)

- **One selector, two parsers** (`src/pascard/product_compile.ml:575-618`,
  `:693-700`). Sources with `plutus vN`, `with … as … do` or
  `params … : ScriptContext` go to the Menhir parser (`parser.mly`, 3,846
  lines, about 2,300 of them an OCaml prelude with global `ref` state).
  Everything else goes to `Canonical_v2`.
- **The locked surface** is a state machine inside the Menhir prelude
  (`parser.mly:432-656`, grammar `:2472-2507`, `:2698-2718`, `:3748-3759`):
  exactly two variables, two assignments (`.ScriptInfo`, then `.Datum`), and
  two `require` calls whose operands must be dotted names. It yields the
  `Datum_bound` plan with a fixed spending check (`datum_bound_core.ml:214-219`).
- **The cast is erased.** The variable section and the assignments have "no
  runtime presence" (`parser.mly:2457-2466`); the type name in the cast is
  never checked. `ctx.ScriptInfo as PlutusV3.MintingScript; accept` compiles
  to `(lam ctx_0 (con unit ()))`: no check, any role.
- **The locked fixture** `test/family/locked_fc01/family_vesting_claim.pascard`
  parses. `check` and `compile` refuse it, without a location: `[PC-LOWER] …
  record VestingDatum is imported through the uses clause … no positional
  index` (`lower.ml:978-990`). `test/pascard/test_qr_locked_route.ml:442` pins
  that refusal. With the record declared in the file it compiles
  (`test_qr_locked_route.ml:205-251`).
- **`uses` resolves to nothing.** Names are parsed, checked for duplicates and
  dropped (`parser.mly:2705-2718`). `uses Bogus, Nope;` gives byte-identical
  output. No file is opened except the source.
- **Two type vocabularies.** The Menhir route wants `PubKeyHash`; the design
  and the corpus write `PaymentKeyHash`, which it refuses with `PASC-E2504`.
- **Both routes are shape-matched.** Menhir sorts the `require` list into one
  of 7 plan shapes (`lower.ml:894-1103`, `:1512-1546`). The canonical route
  picks one whole-program lane from a scan cascade
  (`canonical_v2.ml:2187-2371`) over a closed set of 28 predicates, with no
  `if`, no locals and no functions.
- **Refused today, all well-typed:** the fixture; a time lock with a literal
  bound; a Pascal `function`; `if SignedBy(..) then accept else reject`; the
  design's own type section (LD-P2) and typed constant (LD-P3) on the locked
  surface.
- **A written purpose is not enforced on one branch.** `plutus v3` +
  `purpose spending` + `params Context` + `accept` compiles to a script that
  ignores its argument (`product_compile.ml:367-378`). 14 corpus files are in
  this state.
- **Building blocks that exist:** five lanes hand-build context-decoding CPS
  on `Cps_builder` (`value_predicates.ml:59-207`, `:543-630`) and call
  `Purpose_gate.gate_program`. The six-purpose test helpers are in
  `test/pascard/test_gen10_context_purpose.ml:99-171`.

## What you test against

- **The six-purpose matrix** of `LANE-RULES.md`.
- **Two artifacts that compile today:** the fixture body with the record
  declared in the file (`test_qr_locked_route.ml:205-251`), and the older port
  `examples/family/contracts/FC01-vesting/pascard/claim.pascard`. The locked
  fixture must give their verdicts on every well-formed context.

## Milestones

### M1 — The locked fixture compiles, with real casts

- **A small compiler for the locked surface,** in new modules of at most
  about 1,000 lines each: syntax, a parser with no global state, a checker,
  and a lowering to CPS. Move the decode helpers you need out of
  `value_predicates.ml` into one helper module. Route the locked surface to
  the new compiler; every other source keeps its route.
- **`x as T` is a checked expression** (AUTH:321-327). The `ScriptInfo` cast
  emits the constructor check and so states the purpose. The `Datum` cast
  requires `Just` and decodes the record; `Nothing` and malformed data reject,
  with distinct diagnostics. The checker requires the entry casts to dominate
  every policy statement and every successful exit.
- **`uses VestingDatumV1` resolves to a source unit** that holds one Pascal
  type section in the form of LD-P2 (AUTH:654-673). Embed it in the binary
  from `src/pascard/lib/`. The unit wrapper is *provisional*: the design gives
  no unit text. `PlutusV3` may stay an OCaml table in this milestone.
- **One type vocabulary:** `PaymentKeyHash` and `PosixTime`, as the design
  writes them.

`test_qr_locked_route.ml:442` and `:376-378` pin today's refusal. They change
here on purpose.

The design is stricter than today's `datum_bound_core`: every signatory is
validated, an open lower bound is `t + 1`, and malformed contexts reject.
Follow the design. List every verdict that differs from the two older
artifacts on a malformed context.

Check: the exact fixture gives `check` 0 and `compile` 0. Accept: signed, at
or after the deadline. Reject: unsigned, early, datum absent, malformed
datum, malformed script info, and each of the five other purposes.

### M2 — The three purpose forms, and expressions

- **No purpose (R1):** a program with no `params`. A context read in it is a
  located error. Today `Context.Tx.SignedBy(alice)` with no `params`
  compiles; refuse it on the locked surface.

  ```
  program AlwaysAccept;
  plutus v3;
  begin
    accept
  end.
  ```
- **Any purpose (R2):** `params ctx: PlutusV3.ScriptContext` and no
  `ScriptInfo` cast. The script decodes the context and has no purpose check.
  A read below `ctx.ScriptInfo`, such as `.Datum`, needs the cast.
  R2 still requires the `ScriptInfo` to be a constructor (user decision
  2026-11-12); its tag, arity and payload stay raw, and
  `--unchecked=ledger-context` keeps the old raw bind.

  ```
  program TimeLock;
  uses PlutusV3;
  plutus v3;
  params ctx: PlutusV3.ScriptContext;
  begin
    require(StartsAtOrAfter(ctx.TxInfo.Validity, 1790000000));
    accept
  end.
  ```
- **Named purpose:** a cast to one of `SpendingScript`, `MintingScript`,
  `RewardingScript`, `CertifyingScript`, `VotingScript`, `ProposingScript`.
  The type name is checked. Two different casts in one program are refused.
  There is no mandatory `purpose` line. Where a program writes one, it must
  agree with the cast.
- **Expressions:** integer and typed-constant operands (LD-P3), `if`, `and`,
  `or`, `not`, comparisons, and subranges (LD-P4).
- **Enforce a written purpose** on the older Menhir branch that ignores it
  today (`product_compile.ml:367-378`). The 14 corpus artifacts then check
  the purpose they state. This is the one change to an older route in this
  order; list the 14 files.

Check: the time lock accepts under all six purposes at 1790000000 and rejects
below it. A `MintingScript` cast accepts only a minting context. R1 accepts
under all six and a malformed script info.

### M3 — Functions, procedures and units in source

- Pascal `function` and `procedure` with typed parameters. Lower them by
  inlining; no recursion.
- **Units:** `uses X` resolves to a unit file beside the source, then to the
  embedded library. An unknown unit is a located error on the locked surface.

Check: a copy of the fixture with both `require` calls inside a procedure
keeps the M1 verdicts. A datum unit in a temporary directory works; a wrong
field type rejects at check, and a wrong constructor index rejects at run
time.

### M4 — `PlutusV3` as a PasCard unit

- The script context, the transaction with its 16 fields and the six
  script-info shapes are declared as types in a shipped `PlutusV3` unit.
- `SignedBy` and `StartsAtOrAfter` are functions in that unit over one small
  primitive table in OCaml.
- Delete the state machine at `parser.mly:325-656` and the locked use of
  `datum_bound*`.

This is the largest step, and the design has no library text to copy. It
needs payload variants, `case` and list traversal in the new grammar. Every
form you add for the library is *provisional*.

Check: the fixture compiles with no Plutus V3 schema knowledge in OCaml on
this route, beyond the primitive table. Verdicts equal M1's. Record the UPLC
text size before and after.

## Out of scope

- **The older routes and the corpus.** No corpus file uses the locked
  surface: 134 use the canonical route and 20 the older Menhir shells. They
  keep their route and their spending default, except for the one fix in M2.
  Making them any-role needs a change in shared code and breaks frozen family
  tests; that is a later, separate batch.
- Moving corpus files to the locked surface.
- Any other language.

## Hand back

The branch builds, the lane tests pass, and the report says how far you got.
M1 and M2 are the minimum useful result.
