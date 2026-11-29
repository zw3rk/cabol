# CABOL language-family examples

| Tree | Spirit | Modes | CLI |
|------|--------|-------|-----|
| `pascard/` | Pascal-ish product FE | host teaching + **fixture-residual** SC | `pascard compile/check` |
| `adabasic/` | BASIC/COBOL teaching | **host-fold** vs **residual** (see each README) | `adabasic compile` / `make examples-adabasic` |
| `karda/` | Table THRESHOLD residual | surface TABLE only; Constr-row/biloc = **package API** | `karda compile/eval` |
| `cardalog/` | Finite Datalog/Horn | host RelCore + residual fold; not Prolog | `cardalog compile/explain` |
| top-level `*.cabol` + `family/contracts/*/cabol/` | COBOL-ish business contracts | single lowering path to UPLC + `uplc.map` | `cabol compile` |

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
