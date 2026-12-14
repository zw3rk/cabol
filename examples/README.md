# CABOL language-family examples

| Tree | Spirit | Modes | CLI |
|------|--------|-------|-----|
| `pascard/` | Pascal-ish product FE | host teaching + **fixture-residual** SC | `pascard compile/check` |
| `adabasic/` | BASIC/COBOL teaching | **host-fold** vs **residual** (see each README) | `adabasic compile` / `make examples-adabasic` |
| `karda/` | Table THRESHOLD residual | surface TABLE only; Constr-row/biloc = **package API** | `karda compile/eval` |
| `cardalog/` | Finite Datalog/Horn | host RelCore + residual fold; not Prolog | `cardalog compile/explain` |
| top-level `*.cabol` + `family/contracts/*/cabol/` | COBOL-ish business contracts | single lowering path to UPLC + `uplc.map` | `cabol compile` |

> The family rows above are the v0.1.0 locked-surface descriptions. At v0.2.0
> all five compilers lower through the shared `Cardano_ir` pipeline; current
> status is in `lode/STATE.md` and the language contracts in
> `lode/language-family/`.

## Sibling example directories

Besides the family trees, `examples/` holds these directories. Each
`aiken/`, `opshin/`, `plutarch/`, `scalus/`, `pluts/` and `plutustx/` holds
CABOL (`.cabol`) ports, with generated `.uplc`/`.uplc.map`, of that
ecosystem's reference contracts; the original sources are under
`comparison/examples/<language>/`.

- `aiken/` — CABOL ports of Aiken examples (Hello World, Vesting, MultiSig, Fortuna, ...).
- `opshin/` — CABOL ports of OpShin (Python) examples (Gift, MultiSig, NFT minting, ...).
- `plutarch/` — CABOL ports of Plutarch (Haskell eDSL) examples (Gift, NFT minting, Multi-Validator, ...).
- `scalus/` — CABOL ports of Scalus (Scala) examples (Hello Validator, Preimage, HTLC, ...).
- `pluts/` — CABOL ports of plu-ts (TypeScript) examples; the `.cabol` files live here because the directory is named for the source ecosystem being ported, not the implementation language.
- `plutustx/` — CABOL ports of PlutusTx (Haskell) examples (Auction, MultiSig, Oracle, ...).
- `midnight/` — CABOL sources for the Midnight target (not Cardano UPLC; goldens live under `test/golden`).
- `cabol-purpose-evidence/` — one small contract per Plutus V3 script purpose (see its README).
- `complex/` — larger CABOL contracts (AMM pool, Dutch auction, ...).
- `family/` — the FC00–FC07 family contract portfolio and its coverage docs.

## Corpus: `corpus-idiomatic/` vs `examples/corpus-idiomatic/`

The idiomatic corpus (155 translated units from `cardano-2026-08-29`) is split
across two trees, both with a `cardano-2026-08-29/` directory:

- `examples/corpus-idiomatic/cardano-2026-08-29/` — the **unit sources**: one
  `CU-NNN-*/` directory per unit with the five-language sources (`.cabol`,
  `.pascard`, `.abas`, `.clog`, `.karda`), `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md`, plus the CABOL ledger in `cabol-ledger/`
  (`records.jsonl`, `ABOUT.md`).
- `corpus-idiomatic/cardano-2026-08-29/` (repo root) — the **canonical ledger
  and battery metadata root**: per-language ledgers (`pascard-r27-ledger.jsonl`,
  `adabasic-r24-ledger.jsonl`, `karda-r31-ledger.jsonl`), `coverage.jsonl`,
  `units.jsonl`, `dispositions.jsonl`, `STATUS.md` and the `r*-batteries/` value
  batteries. CardaLog's ledger is `test/cardalog/corpus_ledger_r29.jsonl`.

Neither tree duplicates the other; read unit code in the first and verdict
ledgers in the second. `scripts/gen_benchmark_dashboard.py` reads both.

## CABOL

Top-level `*.cabol` sources (`nft-minting-example.cabol`,
`defi-staking-example.cabol`) plus the per-unit CABOL ports under
`family/contracts/*/cabol/` (FC00–FC07). CABOL compiles through the
single lowering path (source → parser/AST → CPS → `compile_from_cps`
→ UPLC + `uplc.map` sourcemap) to all six Plutus V3 script purposes.
Full command reference: `USAGE.md`.

```bash
cabol compile examples/nft-minting-example.cabol
# Creates: examples/nft-minting-example.uplc

cabol compile -o /tmp/staking.uplc examples/defi-staking-example.cabol
cabol compile --source-map examples/nft-minting-example.cabol
# Creates: <name>.uplc and <name>.uplc.map
```

Residual vocabulary: `lode/language-family/residual/vocabulary.md`  
Capability matrix: `lode/language-family/residual/capability-matrix.md`

**Anti-claims:** no full SQL for Karda surface; no unbounded Prolog for CardaLog; no FE LSP.
