# /goal — Wave 3: Corpus Re-Expression, `pluc` Value Proof & 7-Language Benchmark

With all four sibling frontends compiling through `Cardano_ir` (Wave 2),
re-express `RECORDED-GAP` and `PARTIAL` units in
`examples/corpus-idiomatic/cardano-2026-08-29/` across PasCard, AdaBasic,
CardaLog, and Karda, measure the jump in `FAITHFUL` rate strictly via
value-level `pluc` batteries, and build the self-contained 7-language Plutus V3
benchmark suite (`comparison/v3-bench/`).

Prerequisite: Wave 2 (all 4 lanes merged & green).  
Specs:
- `lode/language-family/OPEN-WORLD-AUTHENTIC-LINEAGE.goal` (§3 Wave 3)
- `lode/language-family/OPEN-WORLD-GOLDEN-SPEC.md`

---

## 1. Corpus Re-Expression & Value-Level `pluc` Proof (`ADDENDUM 13(3)`)

1. **Re-express corpus units**:
   Prioritize high-value `RECORDED-GAP` and `PARTIAL` units across PasCard,
   AdaBasic, CardaLog, and Karda (starting with `CU-005` English Auction,
   escrow, vesting, crowdfunding, HTLC, lottery, payment splitter, token
   transfer, and multi-validator units).
2. **Strict `ADDENDUM 13(3)` Fidelity Rules**:
   - Every claimed `FAITHFUL` unit MUST pass its full accept **and** reject
     wire battery on original-shaped `ScriptContext` data through pinned `pluc`
     at both default (`-O3`) and `-O1`.
   - Exit-0 compilation alone NEVER counts as `FAITHFUL`.
   - Keep `HOLD` / `RECORDED-GAP` / `PARTIAL` honest wherever a battery fails
     or a schema/builtin remains unimplemented.
3. **Update Corpus Ledger & Generated `STATUS.md`**:
   - Regenerate per-language corpus tallies (`FAITHFUL / PARTIAL / RECORDED-GAP`)
     and compare directly against the `v0.1.0` closed-world baseline:
     - PasCard `v0.1.0` baseline: `6 FAITHFUL / 23 PARTIAL / 126 RECORDED-GAP`
     - AdaBasic `v0.1.0` baseline: `2 FAITHFUL / 13 PARTIAL / 140 RECORDED-GAP`
     - Karda `v0.1.0` baseline: `4 FAITHFUL / 17 PARTIAL / 134 RECORDED-GAP`
     - CardaLog `v0.1.0` baseline: `2 FAITHFUL / 7 PARTIAL / 146 RECORDED-GAP`

---

## 2. Self-Contained 7-Language Plutus V3 Benchmark (`comparison/v3-bench/`)

Build a self-contained sub-flake `comparison/v3-bench/flake.nix` (kept cleanly
separate from the root OCaml/Blaster `flake.nix`) comparing all 7 compilers on
identical Plutus V3 wire ABIs (`CU-005` English Auction + Vesting + Escrow +
Minting):

1. **Aiken**
2. **Plinth** (SOP + `asData`)
3. **CABOL** (COBOL-85)
4. **PasCard** (Wirthian Pascal)
5. **AdaBasic** (Structured BASIC)
6. **Karda** (Pure APL/K3–K4)
7. **CardaLog** (Edinburgh Prolog)

Measure and publish comparable results in `comparison/v3-bench/RESULTS.md`
(following `CLAUDE.md`'s measure-before-optimization policy):
- **On-chain execution CPU units** (pinned `pluc` cost model, per accept/reject scenario)
- **On-chain execution Memory units** (pinned `pluc` cost model)
- **Flat-encoded script size (bytes)** (and CBOR double-encoded size)
- **Compiler wall-time latency** (reported separately from on-chain metrics)

---

## 3. Verification Gates

```bash
nix develop -c dune build -j 1
nix develop -c make test-cabol-corpus-records
nix develop -c make test-golden-uplc
nix develop -c make test-o3-correctness
nix develop -c make test-blaster-status
```

Plus clean-room static-release verification (`scripts/check_static_release.sh`
and `scripts/smoke_static_release.sh`) confirming all 5 static release binaries
compile `CU-005` cleanly across Linux and macOS.
