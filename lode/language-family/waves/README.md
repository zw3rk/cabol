# Open-World & Authentic-Lineage Execution Waves (`/goal` Prompts)

Master charter: [`../OPEN-WORLD-AUTHENTIC-LINEAGE.goal`](../OPEN-WORLD-AUTHENTIC-LINEAGE.goal)  
Golden specification & guardrail matrix: [`../OPEN-WORLD-GOLDEN-SPEC.md`](../OPEN-WORLD-GOLDEN-SPEC.md)

Execute in strict wave order (Wave 2's four frontend lanes run in parallel in isolated git worktrees once Wave 1 lands):

| Wave | Prompt File | Scope | Primary Gate |
|---|---|---|---|
| **Wave -1** | [`wave-minus-1-consolidate.md`](wave-minus-1-consolidate.md) | Tag `archive/v0.1.0-closed-world`, amend `CLAUDE.md` living-tree hygiene, purge ~85% historical bloat & retired compatibility routes | CABOL proper (`test-unit`, `test-cps`, `test-contracts`, `test-golden-uplc`) + Midnight + Blaster status green |
| **Wave 0** | [`wave-0-charter-and-guardrails.md`](wave-0-charter-and-guardrails.md) | Update charter/policy docs (repeal `LD-P1`/`LD-K1`, mark `ADABASIC-LINQ-W8.md` `REJECTED`) + add §3 Paradigm Guardrail Matrix negative/positive lexer/parser tests | All 4 frontend guardrail suites pass; zero SQL/`q`/LINQ/C drift accepted |
| **Wave 1** | [`wave-1-cardano-ir.md`](wave-1-cardano-ir.md) | Implement `src/backend/cardano_ir.{mli,ml}` + `cardano_ir_lower.{mli,ml}` (decode-once `ScriptContext`, user `Data` codecs + `EqualsData`, single-pass `EFold`/`EFindUnique`) | Direct OCaml `CU-005` English Auction passes full `pluc` accept/reject wire battery + `-O3` / `Flat_encode` size check |
| **Wave 2** | [`wave-2-frontends.md`](wave-2-frontends.md) | Coordinator prompt + 4 isolated-worktree lanes: [`wave-2a-pascard.md`](wave-2a-pascard.md), [`wave-2b-adabasic.md`](wave-2b-adabasic.md), [`wave-2c-cardalog.md`](wave-2c-cardalog.md), [`wave-2d-karda.md`](wave-2d-karda.md) | Every frontend compiles `CU-005` golden + `FC00–FC07` + 6 Plutus V3 purposes through `Cardano_ir.compile` and passes identical `pluc` batteries |
| **Wave 3** | [`wave-3-corpus-and-benchmark.md`](wave-3-corpus-and-benchmark.md) | Corpus re-expression (`examples/corpus-idiomatic/cardano-2026-08-29/`) + 7-language benchmark (`comparison/v3-bench/`) | `ADDENDUM 13(3)` value-level `pluc` proof (`-O3` and `-O1`) + comparable CPU/memory/Flat-size table vs Aiken & Plinth |
