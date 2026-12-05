# /goal — Wave 2c: Rebuild CardaLog (`.clog`) on `Cardano_ir` (Authentic Edinburgh/ISO Prolog)

Run in an isolated worktree (`feat/wave2-cardalog`). Edit ONLY `src/cardalog/`,
`examples/cardalog/`, and `test/cardalog/`.

Prerequisite: Wave 1 (`Cabol_backend.Cardano_ir`) landed.  
Reference golden: `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§2.3 & §3).

---

## 1. Authentic Edinburgh / ISO Prolog Surface & Lowering

1. **Lift `CLOG-LOCKED-ROUTE` & Consolidate (~7–9 focused modules in `src/cardalog/`)**:
   Consolidate onto `cardalog_lex`, `cardalog_parse`, `cardalog_ast`,
   `cardalog_check` (Mercury-style modes, determinism, Tarjan SCC stratification),
   `cardalog_lower` (emitting `Cabol_backend.Cardano_ir.program`), `midnight_*`,
   and `cardalog_main` (CLI). Delete remaining `fc01`/`fc03`/`fc05` bespoke
   planners and residual builders.
2. **Prolog Syntax & User Functors**:
   - `:- module(name, [entry/1]).`, `:- use_module(cardano_plutus_v3).`,
     `:- mode(pred(in, ...), semidet|det).`
   - User functor declarations:
     `:- data bid/2 = [bid(pkh, integer) -> constr(0)].`
     `:- data opt_bid/0 = [some_bid(bid) -> constr(0), no_bid -> constr(1)].`
     lowered to `Cardano_ir.TRecord` / `Cardano_ir.TVariant`.
   - Multi-clause Horn predicates (`head(...) :- body.`), facts, disjunction `;`,
     structural unification `=`, arithmetic `is` + `>=`, `=<`, `>`, `<`, `=:=`,
     `=\=`, and stratified negation `\+`.
3. **UTXO Multiplicity & Bounded Aggregates**:
   - Expose `tx_output(Tx, Idx, Out)` (0-based index `Idx` mapped to
     `Cardano_ir.EFold.index_var`) so two byte-identical outputs remain distinct
     facts and sum accurately.
   - Lower `sum_all(Val, Goal, Total)` and `count_all(Idx, Goal, Count)` to
     single-pass `Cardano_ir.EFold` (and unique existential `tx_output` lookups
     paired with `count_all(..., 1)` cleanly to `EFindUnique` / `EFold`).
4. **Safety & Hard-Refused Drift Tokens (`OPEN-WORLD-GOLDEN-SPEC.md §3`)**:
   - Reject unbound variables in `\+`, cyclic negation (Tarjan SCC),
     non-stratified recursion, and drift tokens (`FACT`, `RULE`, `THRESHOLD`,
     `!` cut, `assertz`, `retract`, `while`) with located `CLOG-E*` diagnostics.

---

## 2. Verification Gates

1. Add `examples/cardalog/english_auction_cu005.clog` matching
   `OPEN-WORLD-GOLDEN-SPEC.md §2.3`.
2. Compile it through `cardalog compile` at `-O3` and `-O1` and execute the
   **full Wave 1 `CU-005` `pluc` accept/reject wire battery** against it
   (explicitly verifying two identical refund UTXOs sum together!).
3. Verify all 6 Plutus V3 purposes + `SUB-PARAM-1` sidecars + Midnight check.
4. Run:
   ```bash
   nix develop -c dune build -j 1 src/cardalog/cardalog_main.exe
   nix develop -c dune runtest -j 1 test/cardalog
   ```
