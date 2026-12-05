# /goal — Wave 2a: Rebuild PasCard (`.pascard`) on `Cardano_ir` (Authentic Wirthian Pascal)

Run in an isolated worktree (`feat/wave2-pascard`). Edit ONLY `src/pascard/`,
`examples/pascard/`, and `test/pascard/`.

Prerequisite: Wave 1 (`Cabol_backend.Cardano_ir`) landed.  
Reference golden: `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§2.1 & §3).

---

## 1. Authentic Wirthian Pascal Surface & Lowering

1. **Module structure (~7–9 focused modules in `src/pascard/`)**:
   Consolidate onto `pascard_lex`, `pascard_parse`, `pascard_ast`,
   `pascard_check` (types + SSA), `pascard_lower` (emitting
   `Cabol_backend.Cardano_ir.program`), `midnight_*`, and `pascard_main` (CLI).
   Delete remaining closed-world recognizers and bespoke fragment builders.
2. **Types & Plutus Data**:
   - `program` / `unit`, `uses PlutusV3;`, `plutus v3;`, `const`, `type`, `var`,
     `params`.
   - User `record [constr K] ... end` → `Cardano_ir.TRecord`.
   - User variant/sum types (`SomeBid [constr 0] (Current : TBid), NoBid [constr 1]`)
     → `Cardano_ir.TVariant`.
   - `as T` checked Data decoding (`DecodeData`), record field projection
     (`d.TopBid`, `out.Lovelace`), record copy/update (`Expected := Datum; Expected.TopBid := ...`),
     structural equality (`=` / `<>`).
3. **Pure Helpers & SSA Control Flow**:
   - `function` / `procedure` declarations (acyclic call graph) →
     `Cardano_ir.fn_decl`.
   - SSA lowering of local `var` reassignments (`:=`) across `if ... then ... else`
     and `case ... of` branches.
   - Bounded `for Out in Tx.Outputs do ...` lowered to `Cardano_ir.EFold`
     (fusing `if` guards into `filter` and accumulator `:=` updates into `step`).
   - `require(...)`, `accept`, `reject`.
4. **Hard-Refused Drift Tokens (`OPEN-WORLD-GOLDEN-SPEC.md §3`)**:
   - Reject `==`, `!=`, `&&`, `||`, `{`, `}`, and legacy `require-tx-*` with
     located diagnostics.

---

## 2. Verification Gates

1. Add `examples/pascard/english_auction_cu005.pascard` matching
   `OPEN-WORLD-GOLDEN-SPEC.md §2.1`.
2. Compile it through `pascard compile` at `-O3` and `-O1` and execute the
   **full Wave 1 `CU-005` `pluc` accept/reject wire battery** against it.
3. Verify all 6 Plutus V3 purposes (`SPENDING`, `MINTING`, `CERTIFYING`,
   `REWARDING`, `VOTING`, `PROPOSING`) + `SUB-PARAM-1` sidecars + Midnight check.
4. Run:
   ```bash
   nix develop -c dune build -j 1 src/pascard/pascard_main.exe
   nix develop -c dune runtest -j 1 test/pascard
   ```
