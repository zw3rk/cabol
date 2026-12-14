# corpus-idiomatic (ledger and battery metadata root)

`cardano-2026-08-29/` here is the **canonical ledger and value-battery metadata
root** for the idiomatic Cardano corpus (155 translated units):

- `*-ledger.jsonl` — per-language classification (`FAITHFUL` / `PARTIAL` /
  `RECORDED GAP`) for PasCard, AdaBasic and Karda; `coverage.jsonl`,
  `units.jsonl`, `dispositions.jsonl`, `catalogue-map.jsonl`, `review-log.jsonl`;
- `r*-batteries/` — the value batteries behind the verdicts;
- `STATUS.md` — dated campaign status (historical blocks are marked).

The **unit sources** (`CU-NNN-*/` with `.cabol`, `.pascard`, `.abas`, `.clog`,
`.karda`, `SOURCE.md`, `LIMITATIONS.md`) and the CABOL ledger
(`cabol-ledger/`) live in the sibling tree
`examples/corpus-idiomatic/cardano-2026-08-29/`. CardaLog's ledger is
`test/cardalog/corpus_ledger_r29.jsonl`. See `examples/README.md`.
