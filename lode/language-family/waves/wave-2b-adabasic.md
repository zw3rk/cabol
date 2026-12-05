# /goal — Wave 2b: Rebuild AdaBasic (`.abas`) on `Cardano_ir` (Authentic Structured BASIC)

Run in an isolated worktree (`feat/wave2-adabasic`). Edit ONLY `src/adabasic/`,
`examples/adabasic/`, and `test/adabasic/`.

Prerequisite: Wave 1 (`Cabol_backend.Cardano_ir`) landed.  
Reference golden: `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§2.2 & §3).

---

## 1. Authentic Structured BASIC Surface & Lowering

1. **Module structure (~7–9 focused modules in `src/adabasic/`)**:
   Consolidate onto `basic_lex`, `basic_parse`, `basic_ast`, `basic_check`,
   `basic_lower` (emitting `Cabol_backend.Cardano_ir.program`), `midnight_*`,
   and `adabasic_main` (CLI). Remove `ABAS-E2401` refusals on valid checked
   `BasicCore` programs and delete any remaining closed-world residual modules.
2. **Case-Insensitive QuickBASIC / Classic VB Surface**:
   - `CONTRACT ... END CONTRACT`, `TARGET Cardano.PlutusV3`, `CONST`,
     `TYPE Name CONSTR K ... END TYPE` (`TRecord`), `ENUM ... END ENUM`,
     `CHOICE Name ... CASE Ctor(...) CONSTR K ... END CHOICE` (`TVariant`),
     `FUNCTION ... AS T ... END FUNCTION`, `SUB ... END SUB`, line continuation `_`,
     single-quote `'` comments.
   - `VALIDATOR Name <PURPOSE> CONTEXT Ctx ... END VALIDATOR` across all 6
     Plutus V3 purposes.
3. **Body-Lowering Control & Loops**:
   - `DIM x AS T = expr`, optional `LET`, SSA local assignment across
     `IF ... THEN ... ELSEIF ... ELSE ... END IF` and
     `SELECT CASE ... CASE ... CASE ELSE ... END SELECT` (over integers, enums,
     and `CHOICE` constructors).
   - `FOR i = a TO b [STEP s] ... NEXT i` (statically bounded) and
     `FOR EACH Out IN Outputs ... NEXT Out` lowering the **actual loop body**
     into state-threading `Cardano_ir.EFold` accumulators (tuple accumulator
     when multiple `DIM` variables like `ContCount` and `ContOk` are mutated in
     one loop!).
   - `REQUIRE`, `ACCEPT`, `REJECT`, `IN` membership (`NewBidder IN Ctx.Signers`).
4. **Hard-Refused Drift Tokens (`OPEN-WORLD-GOLDEN-SPEC.md §3`)**:
   - Permanently refuse VB.NET LINQ / SQL (`FROM`, `WHERE`, `SELECT` outside
     `SELECT CASE`, `JOIN`), `GOTO`, `GOSUB`, and implicit `Variant` coercions
     with located diagnostics.

---

## 2. Verification Gates

1. Add `examples/adabasic/english_auction_cu005.abas` matching
   `OPEN-WORLD-GOLDEN-SPEC.md §2.2`.
2. Compile it through `adabasic compile` at `-O3` and `-O1` and execute the
   **full Wave 1 `CU-005` `pluc` accept/reject wire battery** against it.
3. Verify all 6 Plutus V3 purposes + `SUB-PARAM-1` sidecars + Midnight check.
4. Run:
   ```bash
   nix develop -c dune build -j 1 src/adabasic/adabasic_main.exe
   nix develop -c dune runtest -j 1 test/adabasic
   ```
