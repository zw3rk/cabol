# CABOL Implementation Gaps

> Last updated: 2026-06-17 (deep code audit added a new findings
> section — see "## Code Audit (2026-06-17)" below. The pre-audit
> snapshot claim of "no open CRITICAL/HIGH items" no longer holds:
> AUDIT-C1 is a HIGH wrong-code bug.)

## Severity Levels

- **CRITICAL** — Produces incorrect UPLC; will fail on-chain
- **HIGH** — Feature compiles but behavior is wrong or incomplete
- **MEDIUM** — Missing feature or quality issue
- **LOW** — Improvement opportunity

## Snapshot

All previously identified CRITICAL and HIGH gaps are resolved.
A subset of MEDIUM/LOW items remain — see below. The
COMPUTE direct-assignment unwrap bug surfaced in QW3 was
**resolved at root** (commit `830e47d`); the bonding-curve
"nested arithmetic parser limit" turned out **not to exist**
on investigation (commit `42103e4`) and was a memory artifact.

Active open items (none currently CRITICAL or HIGH):

  - **LOW — GAP-L10B** — optional intra-statement/token-level
    source-map precision. The repeated-identifier-across-statements
    case is resolved by use-site queues; this remaining refinement
    would distinguish multiple uses of the same identifier inside
    one statement if an editor workflow needs it.
  - **LOW — DEBT-D2** — desugaring pass refactor.

Recently shipped (was MEDIUM):

  - **EXT2 threshold-sig helper CALL.** Shipped as
    `CALL "count-signatures-in" USING present signer ... RETURNING n`.
    `multisig_rotation` uses it, and
    `count_signatures_in_test.cabol` covers the focused behavior.
  - **Map iteration / Map lookup.** Shipped in commits 015042d,
    3d1fa94, 6b92777 as the MAP-OF declaration family plus
    PERFORM VARYING K, V IN MAP iteration. Conway treasury
    proposer demo lands the end-to-end story.
  - **Constr pattern match.** Shipped as EVALUATE MATCHING WHEN
    CONSTR N (binds) in commit ac674a9.
  - **Parser conflict audit.** Current Menhir output has 3
    shift/reduce states and 6 reduce/reduce states (162 total
    reduce/reduce conflicts), documented in `docs/PARSER-CONFLICTS.md`.

---

## Code Audit (2026-06-17)

Whole-codebase audit. Build clean, all dune tests green, no
`Obj.magic`, counter-reset complete across CLI+LSP. Correctness
findings below (structural / dead-code / maintainability findings
are in `DEBT.md`: AUDIT-C4, AUDIT-D1, AUDIT-D2, AUDIT-M1/M2/M3).

### AUDIT-C1 (HIGH) — `EVALUATE <expr> WHEN <identifier>` compiles to an unconditional match

Reachable wrong-code bug. `transform_evaluate.ml:65` lowers an
identifier WHEN-object to `PVar (fresh_var id)`; codegen
(`codegen_textual.ml:409-412`) compiles `PVar` to
`(Constant (Bool true))` — an always-true match — and never
compares the subject to the identifier's value (the binder is also
never bound; the "binds the value" comment is false). In a value
`EVALUATE`, the first identifier WHEN branch therefore wins
regardless of the subject. Reachable because `parser.mly:1419-1423`
declares `operand` before `condition` in `value_or_condition`, so a
bare identifier resolves to `ValueCond(OpIdentifier)` → `PVar`.
Not currently triggered by the corpus (everything uses
`EVALUATE TRUE` + level-88 names, or literal/integer WHEN values).
**Fix:** lower identifier WHEN-objects to an equality test against
the identifier's value, or reject with a located diagnostic.

### AUDIT-C2 (MEDIUM, latent; security-relevant if triggered) — strictness-changing optimizations on partial builtins

The optimizer moves partial builtins (`UnIData`, `UnConstrData`,
`headList`/`tailList`, `divideInteger`, …) across thunk boundaries
with no totality guard:
- `uplc/optimize.ml:352-375` (`float_lets_inward`) *deliberately*
  floats a let-bound `arg'` into a `Delay`'d if-branch with no
  purity check → an always-failing (reject) computation becomes
  conditionally-evaluated → can flip to **accept invalid**.
- `uplc/optimize.ml:84-104` (`beta_reduce`) inlines into `Delay`
  subterms with no purity guard (same risk).
- `uplc/cse.ml:91-97` (`is_pure`) only excludes `Error` nodes, so
  partial builtins are hoisted to the unconditional outermost scope
  → over-strict → can **reject valid**.

Mechanism observed: `arithmetic_proper` on `(con data (Constr 0 []))`
rejects at both O0 and O3 but via different failing builtins
(`headList` vs `tailList`). Accept/reject preserved on the tested
corpus; untested code shapes carry the risk. **Fix:** add an
`is_total` predicate (excludes partial builtins) and gate CSE
hoisting / float-inward / beta-into-`Delay` on it.

### AUDIT-C3 (MEDIUM, latent) — capture-unsafe substitution in both optimizer stages

`cps/optimize.ml:substitute` (O1 `:267`, O3 `:495`) and
`uplc/optimize.ml:uplc_subst` (used by `beta_reduce`) are naive
substitutions: they handle shadowing of the substituted name but
never alpha-rename to avoid capturing free variables of the
replacement. Correctness rests entirely on global name-freshness,
which holds for synthesized names but not for user/LINKAGE names —
those can appear bound in nested scopes after paragraph inlining
(GAP-N4) or loop-accumulator threading. No safety net catches an
introduced capture (see DEBT AUDIT-C4). **Fix:** capture-avoiding
substitution, or assert binder/replacement-FV disjointness.

### AUDIT-C5 (LOW) — `EVALUATE x WHEN TRUE/FALSE` Bool-comparison placeholder

`transform_evaluate.ml:74` emits `PValue (VBool b)`;
`codegen_textual.ml:429-436` compares booleans with
`EqualsByteString` (documented placeholder). A real Bool scrutinee
yields a runtime type mismatch / wrong result. **Fix:** lower Bool
equality via `IfThenElse`, or reject.

---

## CRITICAL — Correctness Issues

All previously identified CRITICAL gaps (C1–C4) are **RESOLVED**.

---

## HIGH — Behavioral Issues

All previously identified HIGH gaps (H1–H9) are **RESOLVED** as of 2026-05-14.

### GAP-H7: LINKAGE Positional Field Mapping for V3 Context (Resolved)

Multi-level hierarchical codegen chains UnConstrData destructuring
at each FIELD-INDEX group level. For `SCR-MINTED-QUANTITY(1)` within
`SCR-MINTED-VALUE FIELD-INDEX MINT`:
1. Group access: UnConstrData → SndPair → TailList^4 → HeadList (MINT)
2. Array index: HeadList (COBOL 1-based → 0-based)
3. Sub-field destructure: per Map-vs-Constr classification (GAP-N1).

### GAP-H8: INSPECT TALLYING Type Mismatch for TxInInfo (Resolved)

`InspectIdentifier` now uses `PEqualsData` (not the integer-only
`PEq`), projects field 0 of each `TxInInfo` head when `for_what` is a
SELECT UTXO-REFERENCE binding, and extracts the iterated list via
`with_iter_list` when the target carries a FIELD-INDEX clause. Fixing
this exposed three latent bugs (sequence preservation, loop
accumulator threading for LINKAGE-bound mutables, bytestring hex
rendering) which were resolved alongside.

### GAP-H9: Array Element Assignment (Resolved)

`ListUpdate.update_at_index` builds a fresh list via `headList` /
`tailList` / `mkCons` chains and binds it to the array's name for
`MOVE value TO arr(N)` plus the corresponding ADD / SUBTRACT forms.
The dynamic-index counterpart emits a fix-combinator that walks the
list with a counter, swapping the target element when the counter
reaches zero. Both static and dynamic writes round-trip end-to-end at
O1 and O3.

---

## MEDIUM — Missing Features

### GAP-M9: Named V3 TxInfo Field Access (Resolved)

Resolved by FIELD-INDEX clause. LINKAGE sub-fields specify their
txInfo field position by name (`FIELD-INDEX MINT`) or integer
(`FIELD-INDEX 4`). Names resolve at parse time via
`Plutus_v3.txinfo_field_of_name`.

### GAP-M11: LENGTH-OF operator (Resolved 2026-05-19)

Added `LENGTH OF <id>` (and the equivalent `LENGTH-OF <id>` single-
token form) as an arithmetic-expression atom. The operator lowers
via `Transform_v3_helpers.with_iter_list` + `PListLength`:

- For a FIELD-INDEX'd OCCURS group (e.g. `05 INPUTS FIELD-INDEX
  INPUTS OCCURS 10 TIMES.`) the lowering navigates into
  `txInfo.<idx>`, UnListData's it, then applies `PListLength`.
- For a non-FIELD-INDEX'd identifier the lowering falls back to
  `lookup_var` and applies `PListLength` directly.

Result is wrapped in an identity-cont so the CPS IR stays closed
under the cont-binding invariant. Test: `test/contracts/length_of_test`;
two GAP-L9 contracts unblocked (`plutarch/stake_validator` counts
inputs, `scalus/preimage_validator` counts signatories).

The V3-field helpers (`bind_primop`, `extract_txinfo_field`,
`find_field_index`, `with_iter_list`, etc.) moved from
`transform_validate.ml` to a new `transform_v3_helpers.ml` module
to break the import cycle that would otherwise prevent
`transform_expr.transform_arith_expr` from calling them.

### GAP-M10: SELECT SCRIPT-HASH (Resolved)

`SelectScript` binds the named identifier to a Data ByteString
(`B hash_bytes`) via `PBData`, mirroring `SelectUtxo`. The bound
value is directly comparable via `PEqualsData` against script hashes
pulled from `TxInInfo.outputs` / reference scripts. Tested via
`test/contracts/select_script_hash.cabol`.

---

## LOW — Quality Issues

### GAP-L3: No Property-Based Testing (Resolved 2026-05-19)

QCheck was already in flake.nix (the cross-language equivalence
suite imported it 2026-02). Added a dedicated property suite at
`test/property/test_compiler_properties.ml` that drives QCheck
over the existing `test/contracts/` corpus with three properties:

- **determinism** — `compile(x)` produces byte-for-byte identical
  UPLC across two consecutive runs. Catches mutable-state leaks
  (Hashtbl iteration ordering, fresh-var counters that fail to
  reset, etc.).
- **optimize idempotence** — Compiling at O1 / O2 / O3 twice in
  a row matches the single-shot output. Catches non-fixpoint
  optimizer rewrites.
- **totality** — every corpus contract reaches the end of the
  compilation pipeline at O1 without exception. Tripwire against
  global-state bugs the determinism property would notice first.

The suite runs via `dune build @runtest` (one entry: 5 OUnit
cases, each with 60–100 QCheck iterations). All pass on the
current 48-contract corpus.

### GAP-L6: Test Coverage Gaps (Partially Resolved)

Added since 2026-05-13:
- `string_unstring_test.cabol` — STRING DELIMITED BY SIZE + UNSTRING
  DELIMITED BY (runtime-passing).
- `perform_thru_test.cabol` — PERFORM ... THRU with shared accumulator.
- `move_corresponding_test.cabol` — MOVE CORRESPONDING across WS
  groups with overlapping subordinate names.
- `array_assign_test.cabol`, `array_assign_dynamic_test.cabol` —
  static and dynamic-index array writes + reads.
- `search_test.cabol`, `search_all_test.cabol` — SEARCH WHEN over an
  OCCURS table.
- `inspect_all_test.cabol` — INSPECT TALLYING FOR ALL.
- `inspect_replacing_test.cabol` — INSPECT REPLACING ALL with output
  verification.
- `call_test.cabol` — CALL "sha256" determinism check.
- `bytestring_eq_test.cabol` — bytestring equality dispatch.
- `assert_test.cabol` — ASSERT OUTPUT N HAS-DATUM (parse-only;
  fabricating a runtime ScriptContext for V3 assertions is its own
  scope).

**Resolved 2026-05-19.** All four ASSERT variants now have
runtime coverage through hand-crafted V3 ScriptContext fixtures:

- `assert_test.cabol` — `ASSERT OUTPUT N HAS-DATUM <id>` (was the
  existing one).
- `assert_matches_test.cabol` — `ASSERT OUTPUT N MATCHES <id>`.
- `assert_has_value_test.cabol` — `ASSERT OUTPUT N HAS-VALUE <id>`.
- `assert_minted_value_test.cabol` — `ASSERT MINTED-VALUE IS <id>`.

Each contract uses `D-REDEEMER` (a LINKAGE level-01 record) as the
expected-value source, letting the pluc fixture provide matching
and non-matching shapes through a redeemer override added to
`build_spending_ctx`. This required a fix in `lift_identifier_to_data`:
LINKAGE level-01 record names are now recognised as already-Data
sources, so `MATCHES D-REDEEMER` no longer tries to wrap the
redeemer Data through `PIData` and crash with "Type mismatch:
Expected integer".

All variants accept + reject at both O1 and O3 — pluc-integration
runs went from 28/28 to 34/34.

### GAP-L10: Source Maps Resolve Variables To Declaration, Not Use Site (Resolved for repeated statement uses)

**Resolved 2026-06-04: repeated source-level use-site queues.**
`Span_final_complete.generate_complete` now receives the split
procedure-division `use_locs` list in addition to the flattened
`loc_map`. For source-level `Var` spans, the printer advances a
per-name use-location queue, so the same identifier used in multiple
statements no longer resolves to whichever entry `List.assoc_opt`
found first forever. Declaration fallback remains for binder and
structural spans.

The remaining precision opportunity is narrower: multiple uses of
the same identifier inside one source statement can still collapse
to that statement-level loc. Fixing that cleanly would require
attaching locations directly to CPS `TVar` nodes or carrying operand
locations through codegen. That is now tracked as GAP-L10B and is
not blocking current source-map use.

**Resolved 2026-05-19: extended `collect_stmt_locs`.** The
`add_locations_enhanced` use-site collector previously covered only
COMPUTE / MOVE / IF / EVALUATE / PERFORM / DISPLAY / GOBACK. Every
other statement kind (ADD, SUBTRACT, INSPECT, INSPECT REPLACING,
VALIDATE, ASSERT, STRING, UNSTRING, SET, SEARCH, CALL) fell through
the catch-all `_ -> acc` and left identifier references attributing
to their level-01 declaration. Added explicit branches for every
remaining statement variant so identifiers referenced in those
positions get a use-site loc. Source-map shift across the golden
corpus: 12 maps updated, no UPLC change, no semantic regression.

Concrete example: `EXPIRY` referenced in `VALIDATE TIME-RANGE IS
BEFORE EXPIRY.` now maps to that VALIDATE statement (line 22:11
in `time_validation_test.cabol`) instead of the WS declaration.

**Resolved 2026-05-17 for source-level identifiers referenced
inside procedure-division statements.** The fix added a
provenance tag (`loc_kind = LocDecl | LocUseSite | LocStructural`)
to every span, populated from a split decl/use loc map and the
`fresh_var_locs` side-table. `propagate_locations` now promotes a
`LocUseSite` descendant over a `LocDecl` ancestor — turning
"every use of `TOTAL-PRICE` points at the level-05 decl" into
"the use in `IF PAYMENT IS LESS THAN TOTAL-PRICE` points at line
25 col 35". For `test/contracts/arithmetic_proper.cabol`, 189
segments shifted from declaration lines to actual use sites
across the regenerated golden.

**V3-preamble bindings now attribute to the entry paragraph
(Resolved 2026-05-18).** LINKAGE level-01 names (`FORTUNA-DATUM`,
`FORTUNA-REDEEMER`) that only the auto-generated preamble
destructures used to keep their level-01 declaration loc as the
fallback. `Transform.transform_program` now wraps
`generate_v3_preamble` in `with_stmt_loc preamble_loc` (where
`preamble_loc` is the entry paragraph header) AND directly
registers each linkage param name in `Transform_utils.fresh_var_locs`
at the same position. The source-map layer then tags those
Variable spans as `LocUseSite` at the entry paragraph, and
propagation prefers them over the LocDecl ancestors.

For the fortuna contract this collapses three anchors (lines 1,
21, 27) to two (lines 1, 36), with 258 segments now pointing at
`VALIDATE-MINING.` (the entry paragraph header) instead of the
LINKAGE record declarations. For arithmetic_proper, 116 segments
migrated from `CALCULATION-DATUM` / `CALCULATION-REDEEMER` decl
lines to `MAIN-LOGIC.`.

(Original analysis — kept for context.)

Today `span_final_complete.pp_term` resolves the source location of
a UPLC `Var (Name s)` by looking `s` up in `ctx.loc_map` — a
flat `(string * loc) list` indexed by name. The entry for every
ordinary identifier comes from its DECLARATION (data-description
entry or paragraph header). Consequence: every occurrence of
`FORTUNA-REDEEMER` in the procedure division — and there can be
many — maps to the same line/col, namely the level-01 declaration.
"Jump to source" from any UPLC token lands on the declaration, not
the using statement.

The 2026-05-15 fix moved the column from 7 (start of `01`) to the
start of the IDENTIFIER, which is the most useful single point if
you only have one location per name. But the underlying limitation
— one location per name, not per occurrence — remains.

**Target behavior.** Every CPS reference site (`TVar`, `TPrimApp`
operand, paragraph call, etc.) carries the source location of the
*using* statement, threaded into the UPLC term so codegen attaches
that loc to the corresponding `Var` / `Apply` span rather than
looking up by name.

**Fix sketch.** Two layers:

1. **CPS-side**: `add_locations_enhanced.ml` collects use-site locs
   in `collect_stmt_locs` (e.g. `(id, stmt.loc) :: acc`), but those
   entries duplicate the same key with different values — and the
   downstream `find_loc` is `List.assoc_opt` which returns the
   first match. So the use-site locs are *present* in the loc_map
   but masked by declaration locs that get prepended later.
   Either (a) attach loc directly to CPS variable nodes
   (`TVar of name * loc`) so codegen reads from the term, not a
   name table, or (b) change `find_loc` semantics so use-sites
   are looked up by `(name, occurrence_index)` not by `name`.

2. **UPLC-side**: `span_final_complete.pp_term` for `Var` reads
   from the term's attached loc (option a) or from a richer index
   (option b). Today it always calls `find_loc ctx s`.

Option (a) is the cleaner refactor — locs become first-class on
CPS terms — but touches every CPS construction site. Option (b)
is smaller but feels like patching around the real issue.

**Cost.** Medium. Maybe 1–2 days of focused work plus a sourcemap
golden refresh (which will be churn-heavy — every contract's map
will gain genuine use-site lines). Pluc integration unaffected.

### GAP-L9: Example Contracts Fail To Compile (Partially Resolved)

**Resolved 2026-05-19.** 0 of 46 example contracts fail. Six legacy
top-level orphans were modernized in-place; the remaining two
(`plutarch/stake_validator`, `scalus/preimage_validator`) used
`INSPECT FOR ALL <occurs-leaf>` semantics that don't exist in CABOL,
and have been rewritten to use the new `LENGTH OF <field-indexed-id>`
operator instead (see "LENGTH-OF" entry below).

---

#### Historical bucket (pre-2026-05-19 narrative)

Of the 46 `.cabol` files under `examples/`, 13 originally failed to
compile. The failures split into two buckets:

**Parser gaps (9 contracts).** Each hits a Syntax error on a single
line and never reaches CPS:

| File | Line | Construct |
|------|-----:|-----------|
| `examples/aiken/multisig.cabol` | 49 | `EXIT PERFORM` |
| `examples/opshin/oracle.cabol` | 41 | level-20 leaf under nested OCCURS |
| `examples/plutarch/multi_validator.cabol` | 29 | `88 SPENDING VALUE "SPEND"` (condition-name with string VALUE) |
| `examples/plutarch/nft_minting.cabol` | 38 | level-20 leaf under nested OCCURS |
| `examples/plutarch/vesting.cabol` | 31 | level-20 leaf with `COMP-5` usage |
| `examples/pluts/multisig.cabol` | 49 | `EXIT PERFORM` |
| `examples/pluts/nft_minting.cabol` | 68 | `CONTINUE` |
| `examples/pluts/oracle.cabol` | 41 | level-20 leaf under nested OCCURS |
| `examples/plutustx/oracle.cabol` | 56 | `CONTINUE` |

Three independent grammar holes:
1. `EXIT PERFORM` — **Resolved 2026-05-16.** Token + grammar rule
   added. AST gains `ExitPerformStmt`. CPS lowers to `VUnit` (no-op);
   the surrounding fix combinator continues iterating. Semantically
   benign for the multisig contracts that use it (blockchain signer
   uniqueness ensures over-counting doesn't change outcomes), but
   the full early-loop-termination semantics are not yet implemented.
2. `CONTINUE` — **Resolved 2026-05-16.** Token + grammar rule
   added. AST gains `ContinueStmt`. CPS lowers to `VUnit`. Now the
   two contracts that used it (pluts/nft_minting, plutustx/oracle)
   parse past CONTINUE but trip on a pre-existing
   `Free variable: case_scrut1_0` structural error in TCase
   codegen — folded into the free-variable bucket below.
3. Level-20 (and deeper) entries under an OCCURS parent —
   **Resolved 2026-05-16.** Not a grammar bug after all: the lexer
   was measuring the level number's END position (`lex_curr_p`)
   instead of its START position (`lex_start_p`) when deciding
   between LEVEL20 and INTEGER_LITERAL 20. A 2-char "20" at column
   19 (0-indexed) — exactly what doubly-nested OCCURS groups need
   for indentation — ended at column 21, failed the `< 20` cut-off,
   and fell through to INTEGER_LITERAL, leaving the parser
   complaining a few tokens later. Switched all level-number rules
   to `lex_start_p`. Same threshold (`< 20`), same intent.
   Side-effect: condition-name slot (88-level) now also accepts
   `CONTINUE` as a name, since the previous commit reserved it as
   a keyword and `opshin/oracle.cabol` uses it as a condition-name.

   Net result on the GAP-L9 nested-OCCURS bucket:
   - `plutarch/nft_minting.cabol` — now compiles.
   - `plutarch/vesting.cabol` — now compiles.
   - `pluts/oracle.cabol` — now parses + CPS-transforms; trips on
     the pre-existing `case_scrut1_0` TCase free-variable bug.
   - `opshin/oracle.cabol` — now parses past level-20 but hits a
     different issue: the contract uses `ASSET` as a record-field
     name, which is reserved for `INSPECT ANY ASSET`. Either
     rename in the example (one-line fix) or make `ASSET` a
     contextual keyword. Tracked separately below.

**Missing semantic — INSPECT TALLYING list-iteration count.**

`plutarch/stake_validator.cabol` and `scalus/preimage_validator.cabol`
both want to count iterations of an OCCURS list via
`INSPECT <ctx> TALLYING <counter> FOR ALL <leaf-field>`. COBOL's
TALLYING semantic compares against a scalar value; counting list
length needs a CABOL extension. Until that lands, both contracts
fail at CPS time with the diagnostic above.

**Reserved-keyword collisions (1 contract).**

- `examples/opshin/oracle.cabol` — uses `ASSET` as a record-field
  name. `ASSET` is reserved in CABOL for the `INSPECT ANY ASSET`
  construct. Fix would either be a one-line rename in the example
  or making `ASSET` a contextual keyword (only after `ANY`).

**Free-variable cohort — Resolved 2026-05-16.** Six contracts were
parsing but tripping the structural validator with opaque
"compiler bug: free variable" errors:

- `examples/pluts/nft_minting.cabol`, `examples/pluts/oracle.cabol`,
  `examples/plutustx/oracle.cabol` — `case_scrut1_0`. Fixed: the
  TCase codegen in `src/uplc/codegen_textual.ml` was calling
  `fresh_var "case_scrut"` twice (once for the binder, once for
  the inner reference); single shared `fresh_var` now bridges
  both sites. All three contracts compile end-to-end.
- `examples/plutustx/auction.cabol`,
  `examples/scalus/htlc_contract.cabol` — were unblocked as a
  side-effect of the level-20 + TCase fixes. Both compile.
- `examples/plutarch/stake_validator.cabol` (`INPUT_REF_0`) and
  `examples/scalus/preimage_validator.cabol` (`SIGNATORY_0`) — use
  `INSPECT SCRIPT-CONTEXT TALLYING <counter> FOR ALL <sub-field>`
  where the sub-field is a leaf inside an OCCURS group. COBOL's
  TALLYING expects a scalar comparison value; a leaf-of-OCCURS
  field has no scalar runtime binding, so the codegen silently
  emitted a free TVar. The `InspectIdentifier` and `InspectAll`
  branches in `transform_validate.ml` now check whether `id`
  resolves to a WS variable, a SELECT UTXO binding, or a LINKAGE
  sub-field whose path does **not** cross an OCCURS group; if
  none, they raise `UnsupportedPattern` with a message explaining
  the missing scalar and pointing at the unimplemented "count
  list iterations" CABOL extension. The two contracts now fail
  fast with an actionable diagnostic instead of an opaque
  "compiler bug".

Likely cause: each contract references a LINKAGE/role binding the
codegen didn't synthesize — probably a parameter naming or role-
assignment edge case in the V3 preamble (similar in shape to the
multisig_simple fix that introduced positional fallback). One should
be enough to characterize the class; the rest will likely fall to
the same fix.

**Why this matters but isn't urgent:** none of these contracts are
covered by `test/contracts/`, the pluc integration suite, or the
golden source-map set — so the 41-contract green-bar in `STATE.md`
isn't compromised. They're cross-language reference contracts in
`examples/` and represent real-world idioms we'd want to support
before declaring "any CABOL contract from the literature compiles."

### GAP-L7: Parser Error Accumulation (Resolved)

`Parse.validate_program_all` returns every diagnostic without
short-circuiting; the `parse_result` wrapper prints the trailing
errors via `Parse.print_errors` before surfacing the first.

### GAP-L8: LSP Analysis Engine Dead Code (Resolved)

`src/lsp/analysis_engine.ml` was deleted (no dune target referenced
it and it referenced non-existent AST type constructors). Four stale
test files (`debug_parse.ml`, `trace_parser.ml`, `test_paren_lexer.ml`,
`test_parser_fix.ml`) flagged in DEBT.md were also removed.

---

## "N-series" Gaps (2026-05 correctness rounds)

All resolved.

### GAP-N1: Map-Field Navigation (Resolved)

`Plutus_v3.txinfo_field_is_map` / `txinfo_field_is_nested_map`
classify TxInfo field positions; `Transform_expr.classify_occurs_group`
threads that into the OpArrayAccess OCCURS-subfield path, which
selects between three destructuring strategies (Constr list, flat
Map, nested Map for Value / votes). nft-mint accepts end-to-end at
both O1 and O3.

### GAP-N2: WS-OCCURS Initialization (Resolved)

`Transform_perf.build_data_list_init` emits a Plutus Data list of N
copies of the scalar default via `PMkNilData + PIData + PMkCons`.
`default_value_of_desc` routes OCCURS descriptors through it.
Companion changes (`PIData` wrap inside `ListUpdate`, and
`is_linkage_field_expr` reporting `OpArrayAccess` as Data-encoded)
make WS-array reads / writes / comparisons round-trip end-to-end.

### GAP-N3: COBOL 1-based Indexing in Flat-Array Path (Resolved)

Both flat-array READ and `ListUpdate.update_at_index` apply
`cobol_idx = max 0 (n - 1)`, aligning with the OCCURS-subfield path
and COBOL's 1-based convention. `arr(1)` resolves to UPLC list index
0 throughout.

### GAP-N4: PERFORM ... THRU paragraph binding (Resolved)

`transform_procedure` pre-transforms non-entry paragraphs in reverse
source order and stashes their CPS bodies in `ctx.paragraph_bodies`.
`PerformParagraph` and `PerformThru` splice those bodies inline at
the call site — not via lambda application — so TLet shadows from
ADD / MOVE flow forward through the sequence combinator.
`perform_thru_test.cabol` exercises a 3-step accumulator.

### GAP-N5: Qualified WS field access (Resolved)

`Transform_perf.build_var_init_list` emits a qualified
`<record>_q_<field>` binding alongside the bare one for every
level-01 subordinate. `OpQualified` resolution falls through to the
qualified WS binding when the LINKAGE path doesn't match, and
`transform_move_corresponding` reads / writes via the qualified
forms. Same-named subordinates across distinct WS groups
(`WS-SRC.ALPHA` and `WS-DST.ALPHA`) no longer shadow each other.
Tested by `move_corresponding_test.cabol`.

### GAP-N6: Dynamic-index Array READ (Resolved)

The flat-array READ path's non-OpInteger branch emits a fix-
combinator mirroring the WRITE side: walk the list while
decrementing a 0-based counter, return `headList lst` when zero,
recurse on `tailList` otherwise. COBOL 1-based-to-0-based conversion
happens once outside the loop.

### GAP-N7: SEARCH / SEARCH ALL semantic implementation (Resolved)

Both SearchBasic and SearchAll were stubs that tested the WHEN
clause once at the initial index. Reimplemented as a static unroll
over the table's OCCURS count: for each position `i`, the index
variable is bound to literal `i` via `local_overrides` and the WHEN
clauses are tested in order; a match short-circuits, otherwise the
next position is tested. After N positions without a match, the AT
END branch runs. Mutations propagate through the surrounding
sequence combinator. SearchAll is treated as a single-WHEN
SearchBasic since the CABOL grammar carries no sort key for binary
search.

### GAP-N8: UNSTRING split-chain terminator (Resolved)

UNSTRING used to leave the result chain dangling on a stray inner
continuation (`k_dp`) whose body was just `TVar dp_neg` — that
continuation never chained back to `k_neg`, so the entire UNSTRING
reduced to the bool from the internal PLt check and the trailing
ACCEPT got dropped. Fix: target `k_neg` directly from the PLt primop
and drop the redundant `k_dp` middleman. `string_unstring_test`
evaluates to `(con unit ())` end-to-end.

### GAP-N9: Bytestring equality dispatch in IF conditions (Resolved)

`transform_condition` now detects bytestring operands (PIC X
identifiers and `OpLiteral` literals — both lower to `VByteString`)
and dispatches `Equal` / `LessThan` / etc. to `PEqualsByteString` /
`PLessThanByteString` (and operand-flipped variants for `>` / `>=`).
The integer-Data `UnIData` unwrap is skipped on the bytestring path
to avoid double-corruption.

### GAP-N11: ASSERT identifier wrapping (Resolved)

`transform_assert` (all four AssertOutput* / AssertMintedValue
forms) used to compare an extracted TxOut field against the raw
runtime value of the COBOL identifier — for WS scalars (PIC X
bytestring or PIC 9 integer) that's NOT Plutus Data and the
subsequent `PEqualsData` failed with a type mismatch. New helper
`lift_identifier_to_data` wraps the identifier via `PBData` /
`PIData` per its PIC clause when it's a WS scalar; LINKAGE fields
and SELECT UTXO bindings pass through unwrapped (they're already
Data). All four ASSERT branches route through the helper.

### GAP-N12: ASSERT outputs iteration as Data (Resolved)

The three `AssertOutput*` branches indexed into `txinfo.outputs`
directly with `PHeadList` / `PTailList`, but `outputs` is a *Data*
value (list-typed Data) extracted from the TxInfo Constr — not a
native `(list a)`. PHeadList on a Data value fails with "Expected
list constant". Inserted `PUnListData` between the field extraction
and the index walk so the access proceeds against a real list of
TxOut Data values. `assert_test.cabol` now runtime-passes
(OUTPUT 0 HAS-DATUM accept vs reject scenarios both green).

### GAP-N10: INSPECT REPLACING mutation escape (Resolved)

INSPECT REPLACING bound `target_var` inside the fix-combinator body,
so the rebind was trapped in the loop's scope and never reached the
caller. The fix-combinator now returns the rebuilt bytestring; the
outer caller does the `TLet (target_var, replace_fn_result, VUnit)`
so the mutation propagates through the sequence combinator's
terminal-VUnit threading. Also fixed a pre-existing typo: the
"remaining < pat_len" check used `PLessThanByteString` on integer
length values; switched to `PLt`. `inspect_replacing_test` verifies
`REPLACING ALL 'A' BY 'X'` on `"ABCABCABCA"` yields `"XBCXBCXBCX"`.

---

## Resolved Gaps (Summary)

| Gap | Resolution |
|-----|------------|
| GAP-C1: Boolean encoding | Native UPLC Bool constants |
| GAP-C2: Comparison operators | Desugared in CPS |
| GAP-C3: Plutus context stubs | V3 ScriptContext destructuring |
| GAP-C4: Assertion primops | CPS-expanded via txInfo fields |
| GAP-H1: Hardcoded field indices | Compilation error on failure |
| GAP-H2: VALIDATE SIGNATURE bounds | NullList iteration |
| GAP-H3: SEARCH ALL | Fix combinator iteration |
| GAP-H4: UNSTRING | Byte-level scan |
| GAP-H5: INSPECT stubs | Full implementations |
| GAP-H6: Encoding ambiguity | Type-safe value_encoding |
| GAP-M1: Type system | Basic PIC-type checker |
| GAP-M2: No V3 script purpose | Purpose-specific preambles |
| GAP-M3: No PERFORM UNTIL | Fix combinator loops |
| GAP-M4: No qualified fields | Field resolver |
| GAP-M5: No ON SIZE ERROR | Scope terminators |
| GAP-M6: No EVALUATE ranges | THRU/THROUGH support |
| GAP-M7: Validation not in pipeline | Post-parse integration |
| GAP-M8: Dynamic CALL | Compile-time dispatch |
| GAP-L1: No negative tests | Parser + compiler error tests |
| GAP-L2: No roundtrip testing | 27 roundtrip tests |
| GAP-L4: No watch mode | find + entr |
| GAP-L5: Scattered test files | Consolidated to test/ + lode/ |
</content>
