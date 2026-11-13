# WORK ORDER — EP-CABOL: explicit purpose, and the declared LINKAGE as the schema

Read `LANE-RULES.md` in this directory first. It is binding.

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-ep-cabol`
- Branch: `family/ep-cabol`
- Report: `lode/language-family/explicit-purpose-2026-10-12/lanes/EP-CABOL-REPORT.md`
- Applies to `COMPILER-TARGET. CARDANO-UPLC-V3.` only. The Midnight target has
  no script purpose and refuses the paragraph (`TARGET009`). Do not change
  Midnight behaviour.
- Baseline commands: `cabol parse` and `cabol compile` on the locked fixture
  and the 154 corpus files (154 parse, 7 compile today).

**AUTH** is the locked design,
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
lines 440 to 660 (the CABOL actions LD-C1 to LD-C7).

## Write list

CABOL is the lead language, so this lane owns more than one directory:

- `src/common/` except `plutus_v3.ml`; `src/parser/`; `src/cps/`;
  `src/validation/`; `src/preprocessor/`; `src/uplc/` only if a milestone
  needs it; `src/cabol.ml`, `src/batch_compile.ml`, `src/lsp/`.
- `src/blaster_*_internal.ml`: only what the type change forces (pattern
  matches). No change to what Blaster proves. Do not touch Blaster evidence
  or anything under `test/blaster_*`.
- CABOL tests: the files directly in `test/`, and `test/contracts`,
  `test/golden`, `test/integration`, `test/unit`, `test/lsp`, `test/property`,
  `test/fixtures`, `test/cps`.
- `.cabol` sources: `examples/**/*.cabol` including the corpus, and the six
  files in `test/family/cabol/`. In those six, add the paragraph and nothing
  else.
- Not yours: `test/family/locked_fc01/`, every Midnight source, and the three
  historical `.cabol` files under `lode/`.

The other four languages link `src/common` and `src/cps` (for example
`Transform_v3_helpers` and `Cps_builder` users in `src/karda` and
`src/adabasic`). They are changed in other worktrees at the same time. Before
you change the signature of a function, `grep` for its users in `src/pascard`,
`src/adabasic`, `src/karda` and `src/cardalog`. If one of them uses it, keep
the signature and add a new function instead.

## Goal

CABOL states a script purpose in two places and uses neither well. The
`SCRIPT-PURPOSE.` paragraph is optional and a missing one means spending. The
tagged LINKAGE record, which describes the whole script context, is parsed
and then ignored.

Make the purpose explicit, and make the declared LINKAGE record the schema
that the compiler follows.

## Where CABOL stands (reviewed 2026-10-12, at `9a1a4a52c`)

- **One grammar, one general route:** parse, validate, type-check,
  `Transform.transform_program`, `Compile.compile_from_cps`
  (`src/cabol.ml:366-407`). The locked spellings are extra productions that
  desugar to the older AST. No program-shape matching.
- **The locked fixture does not compile.**
  `test/family/locked_fc01/family_vesting_claim.cabol` parses. `cabol compile`
  fails with `36:19 [TARGET007]`: `USAGE BYTE-STRING` maps to `OctetVector`
  (`src/parser/parser.mly:920`), which the Cardano validator refuses
  (`src/validation/validator.ml:472-474`). With that usage removed in a
  scratch copy it compiles. 128 of the 154 corpus files fail the same way.
- **Tags are dropped.** `TAG n` and `OPTIONAL` are checked for spelling and
  discarded (`src/parser/parser.mly:667-676`, `:938-954`). `data_description`
  has no field for either (`src/common/ast.mli:152-163`). Changing `TAG 1` to
  `TAG 5` gives byte-identical UPLC. The `USING` name is discarded too
  (`parser.mly:1928`).
- **Three spending defaults:** `src/parser/parser.mly:434-437`,
  `src/cps/transform_context.ml:176`, `src/common/ast_pp.ml:1609`.
- **Wrong purpose today.** 26 corpus files declare a non-spending script info
  by tag (21 minting, 2 rewarding, 1 certifying, 1 voting, 1 proposing). The
  six of them that compile are compiled with the spending check. CU-161 has
  an untagged script-info item: it is an R2 program.
- **The preamble is always emitted,** with one fixed script-info shape per
  purpose (`with_scriptinfo`, `src/cps/transform.ml:5444-5570`). Spending
  requires `Just` before the body, so `IF <datum> IS NOT OMITTED` is always
  true and the fixture's `ELSE REJECT` cannot run. Declared children are
  bound only for the spending datum; the other purposes bind eight fixed
  `CURRENT-*` names (`src/cps/transform_expr.ml:260-268`).
- **No agreement check.** `SCRIPT-PURPOSE. MINTING.` over a spending linkage
  ends in `[BE-CPS-WF] Free variable in CPS (compiler bug)`.
- **The purpose type** (`src/common/ast.mli:437-459`) is matched only by
  CABOL code and by five `src/blaster_*_internal.ml` files. No other language
  uses it. CABOL builds its own purpose check in the preamble and passes
  `purpose = None` to the backend, so nothing in `src/kernel` or
  `src/backend` needs a change.
- **COPY** searches the working directory and then `-I` directories
  (`src/preprocessor/preprocessor.ml:47-63`). AUTH:631-638 (LD-C7) says: the
  containing file's directory first, the working directory never.

## The four forms

```
      * R1: no paragraph, no LINKAGE context, no USING.
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT.
```

```
      * R2: SCRIPT-PURPOSE. ANY. and an untagged script-info item.
       SCRIPT-PURPOSE. ANY.
       ...
          02 REDEEMER          USAGE DATA.
          02 SCRIPT-INFO       USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
```

```
      * Named, locked text: the paragraph, and the tag as a purpose word.
       SCRIPT-PURPOSE. SPENDING.
       ...
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
```

```
      * Named, older text: the paragraph, and no LINKAGE record. The program
      * reads the ledger through CALL, FUNCTION and VALIDATE, as today.
       SCRIPT-PURPOSE. SPENDING.
```

A program with a context (a LINKAGE context record or `USING`) and no
paragraph is a located error. So is a number on the script-info tag. Report
both at the validation step, not in the parser: `cabol parse` must still
accept the locked fixture, which has neither the paragraph nor the tag word
and which you cannot edit.

## Milestones

### M1 — Named purpose on the locked text, through the CLI seam

- **The type.** Make the purpose a wrapper, for example
  `No_context | Any_purpose | Named of script_purpose`, so that the matches on
  the six purposes stay valid. Give `data_description` carriers for `TAG` and
  `OPTIONAL`. Fix the Blaster matches; for a program that is not `Named`,
  Blaster reports that it models named purposes only.
- **No default.** Remove the three defaults.
- **The tag is kept and checked.** On the script-info group the tag is a
  purpose word: `SPENDING`, `MINTING`, `REWARDING`, `CERTIFYING`, `VOTING`,
  `PROPOSING`. It must agree with the paragraph; a mismatch is a located
  error at the tag. A number there is refused with a message that names the
  word to write. Tags on every other group stay numbers.
- **The `USING` name** must be the LINKAGE 01 record.
- **`USAGE BYTE-STRING` is legal in a Cardano LINKAGE.** Give it a Cardano
  meaning in the parser. Do not relax `TARGET007` for `OCTET-VECTOR`.
- **Blueprint.** `src/common/cip57.ml:227-272` writes the purpose into the
  CIP-57 title and field. For R1 and R2 use the title suffix `any` and list
  all six purposes with `oneOf`. *Provisional.*

Check: take the fixture text with `SCRIPT-PURPOSE. SPENDING.` and
`TAG SPENDING` as a copy in your test directory. Compile it by the same steps
as the `compile` command; the helper at `test/test_qr_route_landing.ml:430-466`
skips the validator and must not be the proof. Accept: signed, at or after
the deadline. Reject: unsigned, early, each of the five other purposes, a
malformed script info. Same verdicts as
`examples/family/contracts/FC01-vesting/cabol/ref.cabol`. Then
`CU-201-nft-mint.cabol` with `SCRIPT-PURPOSE. MINTING.` and `TAG MINTING`:
it accepts a mint of quantity 1 and rejects a spending context. Put the exact
new fixture text in the report for the controller.

### M2 — No purpose (R1) and any purpose (R2)

- **R1.** No paragraph and no context: the compiled script is
  `lam ctx. body` with no preamble. Any ledger read is a located error
  (`VALIDATE SIGNATURE`, a ledger `CALL` or `FUNCTION`, a `CURRENT-*` name, a
  LINKAGE field). One choke point covers most reads: `find_txinfo_var`
  (`src/cps/transform_v3_helpers.ml:78-81`, 66 uses).
- **R2.** `SCRIPT-PURPOSE. ANY.`: the preamble checks the context and the
  transaction, binds the redeemer, and binds the script-info item raw. A
  purpose-specific name is a located error unless it sits inside an
  `EVALUATE MATCHING <script-info item> WHEN CONSTR n (…)` arm
  (`src/common/ast.mli:188-196`). "Raw" keeps the S-02A rule: the item must
  still be a constructor (user decision 2026-11-12 extends this family-wide);
  only tag, arity and payload stay unchecked.

Check: always-accept and the time lock of the decision record on all six
purposes; R1 also on an argument that is not a constructor. CU-161 compiles
as `ANY`, and its arm that checks `data-constr-tag` (`:339-342`) accepts only
a rewarding context.

### M3 — Migration

244 tracked `.cabol` files have no paragraph. 215 of them are live Cardano
sources: 154 corpus, 26 `test/contracts`, 26 copies under
`test/golden/sourcemaps`, 7 `test/family` (one is the locked fixture), 2
`test/fixtures/source_origin`. The 26 Midnight files and the 3 under `lode/`
stay as they are.

- Add the paragraph to the 214 files you may edit. Take the purpose from the
  script-info tag where the file has one. CU-161 gets `ANY`.
- Write the purpose word on every script-info tag, in files and in the
  programs embedded in tests (18 tagged groups in `test/test_call_cps.ml`,
  `test/test_features.ml`, `test/test_qr_route_landing.ml`).
- Tests embed about 190 Cardano programs without a paragraph. One that reads
  the ledger gets the paragraph. One that reads nothing becomes an R1
  program; its output changes.
- `SCRIPT-PURPOSE. SPENDING.` leaves the UPLC of a spending program
  byte-identical, so most `test/golden/*.uplc` files stay. One added line
  shifts the source map: regenerate the map goldens with the project's update
  target (`make update-golden-sourcemaps`), never by hand. List each golden
  that changes and why.
- One commit per directory.

Check: `cabol parse` exits 0 on all 154 corpus files. The golden UPLC diff is
empty except for the files you list. CU-167 (voting), CU-166 (certifying),
CU-162 and CU-115 each reject a spending context and reach their body under
their own purpose. Today it is the reverse.

### M4 — The declared LINKAGE record is the schema

This is CABOL's form of "library, not compiler": the schema is already in
the source, and the compiler must follow it.

- One walker over the declared record replaces the six fixed
  `with_scriptinfo` arms.
- `TAG n` becomes a constructor check. `OPTIONAL` becomes a real optional
  value with a real `IS OMITTED` test. `FILLER` skips a position.
- Declared children are bound by position for every purpose, so
  `03 POLICY-SYMBOL` works in a minting program. The `CURRENT-*` names stay
  as aliases.
- A program without a tagged LINKAGE record behaves as today.

Check: the fixture copy on a context with no datum reaches its `ELSE` and
rejects with its own message. A wrong datum constructor index rejects. A
minting program that reads `POLICY-SYMBOL` gives the verdicts of its
`CURRENT-POLICY-ID` twin. Measure CPU and memory units with `pluc` on FC01
and FC04 before and after, and record them. Measure only; do not tune.

### M5 — COPY as the design says (small)

Search the containing file's directory first, then the `-I` directories,
never the working directory (AUTH:631-638). Rewrite or delete
`copybooks/common/script_context.cpy`, which describes a pre-V3 shape.

Check: `test/fixtures/source_origin/collision.cabol` parses from the
repository root with no `-I`.

## Test commands

Build first, with one job: `timeout 3600 dune build -j 1 src/cabol.exe`, and
once per milestone `timeout 3600 dune build -j 1 @check` to see that every
match on the changed types compiles. Then, each under `timeout`:

- `OUNIT_RUNNER=sequential dune build -j 1 @@test/runtest --force` (the tests
  directly in `test/`; `@@` keeps it out of the other languages' directories)
- `make test-unit`, `make test-integration`, `make test-lsp`
- `make test-golden-uplc`, `make test-golden-sourcemaps`
- `make test-pluc-integration`

`make compile-examples` is red before you start, because most corpus files do
not compile. Record its pass count before and after; do not chase the rest.

## Out of scope

- A procedure library in CABOL source. Nothing is callable in CABOL source
  today, and subprogram syntax is a language decision that is not made.
- Moving the UPLC builtin wrappers, the verbs or the CALL and FUNCTION tables.
- A schema copybook for the locked surface: LD-C3 rules it out.
- The corpus files that still fail to compile after M1 and M3.
- The locked fixture, its pins, and the design authority.
- Blaster proofs and evidence.

## Hand back

The branch builds, the test commands pass, and the report says how far you
got. M1 and M2 are the minimum useful result.
