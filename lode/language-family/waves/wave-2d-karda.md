# /goal — Wave 2d: Rebuild Karda (`.karda`) on `Cardano_ir` (Pure Arthur Whitney K3/K4)

Run in an isolated worktree (`feat/wave2-karda`). Edit ONLY `src/karda/`,
`examples/karda/`, and `test/karda/`.

Prerequisite: Wave 1 (`Cabol_backend.Cardano_ir`) landed.  
Reference golden: `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§2.4 & §3).

---

## 1. Pure APL / K3–K4 Surface & Lowering (Zero SQL, Zero `q`)

1. **Module structure (~7–9 focused modules in `src/karda/`)**:
   Consolidate onto `karda_lex`, `karda_parse`, `karda_ast`, `karda_check`
   (shapes, ranks, static vector fusion), `karda_lower` (emitting
   `Cabol_backend.Cardano_ir.program`), `midnight_*`, and `karda_main` (CLI).
   Delete remaining closed-world `fc01`/`fc03`/`fc05` and `q`/plan shims.
2. **User `Data` Codecs & Dictionaries**:
   - `PlutusV3.constr[K; keys ! types]` → `Cardano_ir.TRecord`
   - `PlutusV3.variant[tags ! codecs]` → `Cardano_ir.TVariant`
   - `Codec $ rawData` checked decode (`DecodeData`), dictionary update
     (`d , (\`top ! ...)`), deep match `~` (`EqualsData` on encoded records/variants).
3. **Struct-of-Arrays (SoA) Ledger View & Vector Fusion**:
   - Expose aligned ledger column vectors: `tx.out.pkh`, `tx.out.script`,
     `tx.out.lovelace`, `tx.out.datum`, `tx.out.asset . (pol;tok)`, `tx.sigs`,
     `tx.valid.from`, `tx.valid.before`, `tx.in.*`, `tx.mint.*`.
   - Core K verbs (`+ - * % & | < > = ~ ! @ . ? # _ , ^ $`), adverbs
     (`/` fold, `\` scan, `'` each), `$[cond; then; else]` conditional,
     and `{[x;y] ...}` pure lambdas (`Cardano_ir.fn_decl` / `ELet`).
   - **Static SoA Fusion into `Cardano_ir`**:
     - `+/ col * mask` → single-pass `Cardano_ir.EFold` (masked sum).
     - `(tx.sigs ? who) < #tx.sigs` → single-pass membership fold.
     - `cidx: & tx.out.script = own` + `1 = #cidx` + `*cidx` + `col @ ci` →
       single-pass `Cardano_ir.EFindUnique` (zero intermediate index-list
       materialization on UPLC!).
4. **Hard SQL & `q` Ban (`OPEN-WORLD-GOLDEN-SPEC.md §3`, `KARD-E1008`)**:
   - Reject `SELECT`, `FROM`, `WHERE` (including infix `xs where mask`, with a
     clear migration diagnostic pointing to `xs @ & mask` or `+/ xs * mask`),
     `BY`, `GROUP`, `ORDER`, `JOIN`, `TABLE`, `ROW`, `SCHEMA`, and `IN`.
   - Migrate any remaining `examples/karda/*.karda` files to pure K3/K4 syntax.

---

## 2. Verification Gates

1. Add `examples/karda/english_auction_cu005.karda` matching
   `OPEN-WORLD-GOLDEN-SPEC.md §2.4`.
2. Compile it through `karda compile` at `-O3` and `-O1` and execute the
   **full Wave 1 `CU-005` `pluc` accept/reject wire battery** against it.
3. Verify all 6 Plutus V3 purposes (`PlutusV3.spending`, `minting`,
   `certifying`, `rewarding`, `voting`, `proposing`) + `SUB-PARAM-1` sidecars
   + Midnight check.
4. Run:
   ```bash
   nix develop -c dune build -j 1 src/karda/karda_main.exe
   nix develop -c dune runtest -j 1 test/karda
   ```
