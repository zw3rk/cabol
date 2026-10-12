# PasCard frontend review (read-only), 2026-10-12

HEAD `a5d058f8c`; `src/pascard` and `test/pascard` are unchanged since `9a1a4a52c` (`git diff --stat` empty). "CLI" is
`_build/default/src/pascard/pascard_main.exe`, modified 2026-10-08 09:37:46 +0900 (older than HEAD; every cited source line agrees
with what it does). Probes: `pascard-out/` (`rerun/`, `p2/`, `corpus/sweep.tsv`). Sections 1 to 4 merge the notes of a second
reviewer who wrote into this file in parallel; the unmerged 242-line text is `pascard-out/pascard-long-242-lines.md`.

## 1. Surfaces and routes
- **One selector, two parsers, no fallback.** `select_current_route` (`src/pascard/product_compile.ml:693-700`) picks by tokens
  (`:575-618`): `plutus vN`, `with … as … do` or `params … : ScriptContext` go to Menhir (`parser.mly`); everything else to
  `Canonical_v2`. A third test (`:657-679`) refuses retired sources, and also `program X; begin accept end.`, with `PASC-CLI-LEGACY-RETIRE`.
- **Commands** (`pascard_main.ml:664-716`): `parse`, `check`, `compile` (plain and the `--family-diagnostic` profile), `eval`,
  `cost`. All use the selector (`product_compile.ml:702-728`, `:822-828`, `:843-858`). `eval` runs one fixed spending context (`pascard_main.ml:503-511`).
- **Surfaces:**
  1. *Locked Phase-8* (`uses`, `plutus v3;`, `params ctx: PlutusV3.ScriptContext;`, typed `var`, `x := y.Sel as M.T;`,
     `require(Name(a, b));`): Menhir, `parser.mly:325-656`, grammar `:2472-2507`, `:2698-2718`, `:2846-2849`, `:3748-3759`.
     **Used by one file, the fixture. 0 of the 154 corpus files** contain `uses`, a `var` section or `as PlutusV3.`.
  2. *Route-register shells:* `params Context` + `Context.Tx.SignedBy(Datum.x)` + `case Context.Redeemer of` (Canonical_v2, 134
     corpus files); era shells with `plutus v3` (Menhir, 20 corpus files; 5 are the record form `params Context: ScriptContext of D`).
  3. *m8 narrowing* `with ctx.script as Spending do …` (Menhir, `parser.mly:658ff`, `:3699-3732`; no corpus file).
  4. *Host scalar programs* (functions, `const`, `if`, payload `case`): Menhir, no context. 5. *Retired surface:* refused.
- **The locked fixture does not check and does not compile.** `parse` exit 0; `check` and `compile` exit 1 with, unlocated:
  `[PC-LOWER] PasCard lower: locked-surface datum read VestingDatum.beneficiary is fail-closed: record VestingDatum is imported
  through the uses clause, not declared in this program, so the field has no positional index here`. Source `lower.ml:978-990`
  (twin `:1327-1337`); the parser emits a refusing `_ref` predicate (`parser.mly:622-630`). A test pins the refusal
  (`test/pascard/test_qr_locked_route.ml:442`).
- With `type VestingDatum record beneficiary:PubKeyHash deadline:Integer` added, the program compiles (`RESIDUAL-SC`, 34,757
  bytes; tested at `test_qr_locked_route.ml:205-251`). With `PaymentKeyHash`, the name the design and the corpus use, it is refused
  `PASC-E2504`: the two parsers have different type vocabularies.
- The locked header without `plutus v3;` goes to the canonical parser: `PASC-P5-E010 expected params` (`product_compile.ml:609-611`).

## 2. Lowering: shape-matched on both routes (no path lowers an arbitrary well-typed program that reads the context)
- **Menhir.** `parser.mly` (3,846 lines; about 2,300 are an OCaml prelude with global `ref` state) → `Ast.program` (`ast.mli`,
  381) → `Lower.lower_program` (`lower.ml:1512-1546`; 1,554). Three branches: record surface → `script_record_plan` (`:1243-1419`);
  any Cardano predicate → `cardano_plan_of_predicates` (`:894-1103`), one of **7 plan shapes** (`lower.mli:45-91`) handed to
  backend residual builders (`product_compile.ml:188-265`); otherwise `lower_scalar_program` (`lower.ml:793`), a real expression
  lowering for Integer and Boolean only. A context program must be "requires ending in accept" (`:1105-1130`) and has no functions (`:1517-1535`).
- **The locked surface** is a parse-time state machine (`parser.mly:432-656`): exactly two vars, two assignments (`.ScriptInfo`,
  then `.Datum`) and two require names whose operands must be dotted names (`:3748-3759`). It yields the `Datum_bound` plan
  (`datum_bound.ml` 127, `datum_bound_core.ml` 276) with a fixed spending gate (`datum_bound_core.ml:214-219`).
- **The cast is erased.** Var section and assignments have "no runtime presence" (`parser.mly:2457-2466`); the cast's type name
  is never checked (`:432-473`). Probes: `ctx.ScriptInfo as PlutusV3.MintingScript; accept`, and the same with `SpendingScript`,
  check and compile to `(program 1.1.0 (lam ctx_0 (con unit ())))`: no gate, any role.
- **Canonical.** `surface_bridge.ml` (1,548) → `surface_resolve.ml` (2,252) → `Pascore.v2_program` (`pascore.mli:431-460`): a body
  is `accept`, `require <predicate>` or `case` over the redeemer. **28 predicate constructors** (`:215-399`), 6 bytes and 7
  integer operand forms (`:166-213`). No locals, no boolean operators, no `if`, no functions.
- `canonical_v2.ml` (2,381) picks **one** whole-program lowering (`:2187-2371`): `Validity_upper` (645) → `Gov_boundary` (888) →
  `Reward_cred` (871) → `Output_datum` (863) → `Value_predicates` (1,945) → `v2_teaching_core.ml` (1,002) → admitted family
  shapes (`:1744-1976`). Mixing two lanes is refused `PASC-P5-E025`. Total `src/pascard`: 32,043 lines in 63 files.
- **Well-typed, refused today** (`pascard-out/`, `p2/`): the fixture; `r2_timelock` (locked, literal bound) `PASC-E2001`;
  `locked_userfn` (Pascal `function`) `PASC-E2001`; `i_canon_if` (`if SignedBy(..) then accept else reject`) `PASC-P5-E012`;
  `fn_menhir_ctx` (a helper function beside a context read) `PC-LOWER`; the design's own LD-P2 type section and LD-P3 constant
  on the locked surface (`c_pascal_type`, `d_const_pkh`) `PASC-E2001`.

## 3. Library: there is none
- **`uses PlutusV3;` resolves to nothing.** Names are parsed, checked for duplicates and dropped (`parser.mly:2705-2718`,
  `:1192-1199`). The prefix in `PlutusV3.ScriptContext` is not checked, only the last segment (`:1276-1278`, `:366-369`). Probe:
  `uses Bogus, Nope;` with `Bogus.ScriptContext` and `Nope.VestingDatum` gives the same 34,757 bytes. `VestingDatumV1` likewise.
- **No unit system:** no file is opened except the source (`product_compile.ml:862`, `:875`). **Hard-coded knowledge:**
  - Schema, shared OCaml: `src/common/ledger_v3.mli:72-79` and layout constants `src/common/plutus_v3.ml:11-158`, read in 8 PasCard files.
  - Type names: 6 scalars on the canonical route (`surface_bridge.ml:101-109`, `pascore.mli:7-13`); 4 element names on the
    Menhir route (`parser.mly:695-698`); `ScriptContext` (`:278`).
  - Canonical context operations: 17 `Context.<Tx|Validity|Redeemer>.<Name>(…)` forms (`surface_bridge.ml:569-747`), 9
    `Ctx.<Name>(…)` forms (`:782-957`), typed reads `Datum.f`, `Context.Redeemer.Tag/IntField/BytesField`, `Context.Tx.OutputDatum(n)`.
  - Menhir: `SignedBy`, `StartsAtOrAfter`, `MintsExactlyOne`, `AuthoritySpent` (`parser.mly:1608-1705`, `:1814`, `:1838`);
    locked selectors `ScriptInfo`, `Datum`, `TxInfo`, `Validity` (`:456-498`, `:538-547`, `:633-647`).
  - Casts: the 2 locked `as` forms (parse-time only); `with … as` with 6 purpose words (`:3724-3731`).
  - IR that carries the meanings: 22 `Ast.cardano_predicate` (`ast.mli:56-173`), 28 `Pascore.v2_predicate`.
- **User definitions today (probes):** *function* `function f(a, b) = expr;` only (`parser.mly:2538-2553`): untyped, inlined,
  Menhir scalar programs only (`HOST-FOLD`); refused beside a context read. *Procedure:* no token. *Record:* both routes, flat
  scalar fields, always Constr 0. *Enum:* both. *Variant with payload:* Menhir scalar programs only.

## 4. Script purpose
- **Menhir.** The `purpose` line sets `prog.purpose` (`parser.mly:2719-2725`). Spending default: `product_compile.ml:102-104`,
  `:176-186`; `lower.ml:1401-1408`. The locked surface admits only spending when a line exists (`parser.mly:1290-1297`,
  `PASC-E2303`); its gate is the fixed one in `datum_bound_core.ml`. Narrowing: the `with` claim.
- **A written purpose is not enforced on the scalar branch.** `plutus v3` + `purpose spending` + `params Context` + `accept`
  compiles to a 48-byte script that ignores its argument; the purpose is metadata only (`product_compile.ml:367-378`).
- **Canonical.** Default `None, None -> Spending` at `canonical_v2.ml:1748-1753`, then spending-only admission `:1771-1775`
  (`PASC-P5-E013`); `use_teaching_route` `:1717-1731`. The default again at `value_predicates.ml:1748-1754` (re-exported by
  `validity_upper.ml:189`, `reward_cred.ml:289`, `gov_boundary.ml:330`; used by `output_datum.ml:774`) and
  `v2_teaching_core.ml:328-332`. Fixed spending gates: `value_predicates.ml:1880-1887`, `output_datum.ml:804-809`,
  `validity_upper.ml:579-584`, and 14 `Guard_spending` sites (11 in `canonical_v2.ml`, 3 in `family_fc_residual.ml`). A written
  non-spending purpose with `accept` gives a gated residual (probe `purpose voting`: 1,080 bytes, tag test against 4).
- **`WO-EP-PASCARD.md` at this HEAD:** `canonical_v2.ml:1722-1729` for the default is stale (now inside `use_teaching_route`);
  use `:1717-1776`. `route_capability.ml:37-61`, `product_compile.ml:575-618`, `parser.mly:1784-1802` (`PASC-E2330`): correct.
  - "52 files": reproduced (corpus 34, `examples/family` 10, `examples/pascard` top level 7, the fixture 1). The 25/19/8 split
    is not reproduced; by regexp the 34 corpus files are about 20 datum, 7 context only, 7 nothing.
  - Missing: the five other default sites above and the fixed gates. Wrong premise: "gates on the inferred purpose, as today" (the cast gates nothing).
    Item 5 keeps `PASC-E2330`, whose `None` arm (`parser.mly:1794-1802`) refuses a mint view with no purpose line: against item 2.
- **`DECISION.md` samples:** the R2 TimeLock sample does not parse (`PASC-E2001`: the second operand must be a dotted name). The
  R1 sample, marked "new", already compiles to `(lam ctx_0 (con unit ()))`.
- **Needs.** *No purpose, no context:* exists when `plutus v3;` is present; missing is the located error for a context read
  without `params` (probe: `Context.Tx.SignedBy(alice)` with no `params` compiles, 2,963 bytes). *Any purpose, raw context:* an
  expression grammar for the locked surface and a lowering that decodes TxInfo with no gate; every fragment builder takes a guard.

## 5. Corpus status (measured; `pascard-out/corpus/sweep.tsv`)
- 154 files (purpose lines: spending 104, minting 16, none 34). The route sweep runs **`pascard parse`** only (`scripts/test/family/route_sweep.py:32-35`).
- `parse`: 152 pass, 2 fail. **`check`: 116 pass, 38 fail. `compile`: 116 pass, 38 fail** (the same files).
- Refusals: `PASC-P5-E022` 31 ("unsupported teaching lowering: this checked require combination has no correct residual
  lowerer"); `PASC-E2504` 5 (the five record-form files write `PaymentKeyHash`, Menhir wants `PubKeyHash`); `PASC-P5-E010` 2.
- Of the 116: 102 `RESIDUAL-SC`, 14 `HOST-FOLD`. **Each of the 14 is `(program 1.1.0 (lam Context_0 (con unit ())))`**, from
  sources that write `purpose spending` (13) or `purpose minting` (1), e.g. `CU-001-…-anonymous-da.pascard`, whose comment says
  "The purpose clause pins spending". The same body without `plutus v3` gets a spending-gated script (18,839 bytes).

## 6. Shared substrate
- **A new locked-surface compiler needs no shared change.** Five lanes already build context-decoding CPS on `Cps_builder` (toolkit
  `value_predicates.ml:59-207`, `:543-630`) and gate with `B.Purpose_gate.gate_program` (`value_predicates.ml:1881`,
  `output_datum.ml:804`, `validity_upper.ml:579`, `reward_cred.ml:804`, `gov_boundary.ml:813`). Named: gate. R2: no gate. R1: `halt unit`.
- **The fragment API limits the old routes.** `Residual_sc_fragment.term` always gates, so `datum_bound_core.ml`,
  `script_record.ml`, `v2_teaching_core.ml`, `family_fc_residual.ml` and the admitted shapes cannot become any-role without a
  shared function or a re-lowering. Keep them out of this order.
- So `src/pascard` + `test/pascard` suffice, if the old surfaces keep their behaviour. `ledger_v3.mli`, `plutus_v3.ml` and
  `src/family_datums` stay untouched. UNVERIFIED: whether blueprint and cost output accept `Backend_input.purpose = None`.

## 7. Recommendation
In PasCard the cast *is* the purpose, and the cast is erased today. Purpose and compiler cannot be split as in Karda. One order,
four milestones, locked surface only. **Already done:** gating of a written purpose on the canonical route; the R1 artifact shape;
the matrix helpers (`test/pascard/test_gen10_context_purpose.ml:99-171`); a CPS decode toolkit; a value test of the fixture body
with an in-file record (`test_qr_locked_route.ml:205-251`).
1. **M1, the fixture compiles with real casts.** New modules of about 1,000 lines at most: syntax, a parser without global
   state, checker, CPS lowering (decode helpers moved out of `value_predicates.ml`). `x as T` is a checked expression: the
   `ScriptInfo` cast emits the constructor check, the `Datum` cast emits `Just` + record decode. `uses VestingDatumV1` resolves to
   a source unit with one LD-P2 type section, embedded from `src/pascard/lib/`. `PlutusV3` stays an OCaml table. *Proof:* the
   exact fixture gives `check` 0 and `compile` 0, and is evaluated on the contexts of `test_qr_locked_route.ml:205-251`, the six
   shapes and a malformed script info; compare verdicts with today's in-file-record artifact and with
   `examples/family/contracts/FC01-vesting/pascard/claim.pascard` on the frozen `abi-vesting-claim-*` cases. *Own pins that
   change:* `test_qr_locked_route.ml:442`, `:376-378`. *Risk:* the design profile (TxInfo arity 16, every signatory checked,
   open bound `t + 1`) is stricter than `datum_bound_core`; verdicts on malformed contexts will differ. List them.
2. **M2, three purpose forms and expressions.** R1: no `params`; a context read is a located error. R2: `params ctx` and no
   `ScriptInfo` cast decodes with no gate; `.Datum` needs the cast. Named: six `…Script` casts, the type name checked, two
   different casts refused. Operands: literals, LD-P3 constants, `if`, `and`/`or`/`not`, comparisons, LD-P4 subranges. Also gate
   the Menhir scalar branch when the source writes a `purpose` line; 14 corpus artifacts then enforce what they state. *Proof:*
   the `DECISION.md` TimeLock sample accepts under all six shapes at 1790000000 and rejects below, and agrees under spending
   with the canonical `canon_txonly` artifact; a `MintingScript` cast accepts only minting. *Risk:* grammar growth.
3. **M3, functions, procedures and units in source.** Pascal `function` and `procedure` with typed parameters, inlined, no
   recursion. `unit X; interface … end.` (*provisional*: the design gives no PasCard unit text), resolved beside the source,
   then from the embedded library; an unknown unit is a located error. *Proof:* a fixture copy with both requires in a
   procedure keeps the M1 verdicts; a datum unit in a temporary directory with a wrong field type rejects.
4. **M4, `PlutusV3` as a PasCard unit.** ScriptContext, the 16-field TxInfo and the six ScriptInfo constructors as types;
   `SignedBy` and `StartsAtOrAfter` as functions over a small primitive table. Delete `parser.mly:325-656` and the locked use of
   `datum_bound*`. *Proof:* the fixture compiles with no V3 schema in OCaml on this route; verdicts equal M1; record the UPLC
   size. *Risk:* the largest step: payload variants, `case` and list traversal in the new grammar, and no design text to copy.

**Not worth doing here:** moving the 154 corpus files or the old routes (about 27,000 lines) to the new compiler; making the old
surfaces any-role ("19 files"). That needs the shared fragment API and breaks shared pins: the `*-wrong-known-purpose` cases in
`test/family/frozen_semantic_cases.json` (read by 4 PasCard tests) and `test/family/live_d123_composition_seam.ml:105-274` for
the ports with no purpose line and no datum read (FC00, FC01-refund, FC02, FC03), plus `route_capability.ml:37-61` and
`test/pascard/test_fc00_public_abi.ml:91-110`. **M1 to M4 change no `test/family` pin:** no `.ml` there names `locked_fc01` or
the corpus (grep). UNVERIFIED: whether any evidence file records the 14 artifacts that the M2 purpose fix changes.
