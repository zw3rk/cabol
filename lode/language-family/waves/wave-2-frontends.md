# /goal — Wave 2: Rebuild All Four Frontends on `Cardano_ir` (4 Parallel Worktree Lanes)

Rebuild PasCard, AdaBasic, CardaLog, and Karda on top of `Cabol_backend.Cardano_ir`
(from Wave 1) in **four isolated git worktrees**, eliminating every remaining
closed-world policy recognizer and standardizing each frontend on 7–9 focused
modules (`lex`, `parse`, `ast`, `check`, `lower`, `midnight_*`, `main`).

Prerequisite: Wave 1 (`Cardano_ir` + `Cardano_ir_lower` + direct `CU-005`
`pluc` battery) landed and green.  
Specs:
- `lode/language-family/OPEN-WORLD-AUTHENTIC-LINEAGE.goal` (§2)
- `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md` (§1–§3)

---

## 1. Isolated Worktree Lanes (Concurrent Writers Never Share One Checkout)

Spawn four independent branches/worktrees from the Wave 1 commit:

| Lane | Prompt | Worktree Ownership | Exclusive Edit Surface |
|---|---|---|---|
| **2a — PasCard** | [`wave-2a-pascard.md`](wave-2a-pascard.md) | `wt-wave2-pascard` (`feat/wave2-pascard`) | `src/pascard/`, `examples/pascard/`, `test/pascard/` |
| **2b — AdaBasic** | [`wave-2b-adabasic.md`](wave-2b-adabasic.md) | `wt-wave2-adabasic` (`feat/wave2-adabasic`) | `src/adabasic/`, `examples/adabasic/`, `test/adabasic/` |
| **2c — CardaLog** | [`wave-2c-cardalog.md`](wave-2c-cardalog.md) | `wt-wave2-cardalog` (`feat/wave2-cardalog`) | `src/cardalog/`, `examples/cardalog/`, `test/cardalog/` |
| **2d — Karda** | [`wave-2d-karda.md`](wave-2d-karda.md) | `wt-wave2-karda` (`feat/wave2-karda`) | `src/karda/`, `examples/karda/`, `test/karda/` |

Shared `src/backend/cardano_ir.{mli,ml}` stays frozen during Wave 2 unless a
genuine missing primitive is coordinated and merged back into the base branch
first.

---

## 2. Shared Definition of Done Across All Four Lanes

Every lane MUST prove all five gates before merging:
1. **Golden `CU-005` English Auction (`OPEN-WORLD-GOLDEN-SPEC.md §2`)**:
   - Compiles from authentic source through `Cardano_ir.compile` at `-O3` and
     `-O1` with valid Source Map v3.
   - Passes the **exact same `pluc` accept/reject wire battery** built in Wave 1
     (every accept case accepts; every reject case fails closed; two identical
     UTXOs refunded to the previous bidder sum accurately).
2. **All Six Plutus V3 Purposes**:
   - `SPENDING`, `MINTING`, `CERTIFYING`, `REWARDING`, `VOTING`, `PROPOSING`
     compile and pass purpose-specific `pluc` accept + wrong-purpose reject checks.
3. **`FC00–FC07` + `SUB-PARAM-1` Sidecar Parameterization**:
   - Parameterized validators lower via `Cardano_ir.program.script_params` and
     apply deployment sidecars without bespoke recognizer code.
4. **Paradigm Guardrail Matrix (`OPEN-WORLD-GOLDEN-SPEC.md §3`)**:
   - All hard-refused drift tokens remain rejected with located diagnostics.
5. **Module Hygiene & Midnight Preservation**:
   - Target ~7–9 focused modules per frontend (zero dead `fc01`/`fc03`/`fc05`
     recognizers or `residual_sc_*` builders).
   - Existing Midnight offline check routes (`midnight_*`) stay green.

---

## 3. Post-Merge Integration Gate (After Merging All 4 Lanes)

1. Delete any last `DEPRECATED` `src/backend/residual_sc_fragment.{ml,mli}`
   once all four lanes emit `Cardano_ir.program`.
2. Run integrated verification:
   ```bash
   nix develop -c dune build -j 1
   nix develop -c dune runtest -j 1
   nix develop -c make test-golden-uplc
   nix develop -c make test-midnight-unlowered-guard test-midnight-cli-tokens
   nix develop -c bash scripts/smoke_static_release.sh <bin-dir>
   ```
3. Verify `nix build --override-input pluc path:./nix/no-pluc .#cabol-static`
   still builds all 5 standalone static binaries cleanly.
