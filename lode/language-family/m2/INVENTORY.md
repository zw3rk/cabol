# M2 Slice 0 — Cardano type inventory → KERN-* owners

**Branch:** `family/m2-kernel`  
**Scope:** map existing Cardano-related types/helpers in `src/common` (and nearby CPS/copybook seams) to M2a KERN owners.  
**Policy:** inventory only — no Value algebra, no decoder extract, no type migration yet.

Action legend:

| Action | Meaning |
|--------|---------|
| **migrate** | Move ownership into `cabol.kernel`; CABOL becomes a consumer |
| **wrap** | Keep CABOL module/source; kernel exposes a typed facade that re-exports or thin-wraps |
| **leave** | Stays CABOL-specific (AST/parser/codegen); kernel does not absorb |
| **extract** | Logic today is embedded in CPS/codegen; later extract into kernel (post–slice 0) |

---

## 1. `src/common/` modules

| Existing type / module | Location | Proposed KERN-* owner | Action | Notes |
|------------------------|----------|----------------------|--------|-------|
| `Plutus_v3.ScriptContext` field indices | `src/common/plutus_v3.ml` | **KERN-003** | **wrap** → migrate later | Authoritative V3 layout constants; KERN-003 decoder must pin to these |
| `Plutus_v3.TxInfo` field indices + `txinfo_field_of_name` / `txinfo_field_is_map` | same | **KERN-003** (+ Tx view under **KERN-002**) | **wrap** | Map-typed field set is decoder contract |
| `Plutus_v3.ScriptInfo` tags + Spending/Minting sub-indices | same | **KERN-003**, **KERN-002a** | **wrap** | Purpose tags drive purpose views |
| `Plutus_v3.Interval` / `Bound` / `Extended` | same | **KERN-004** (layout), **KERN-003** (decode) | **wrap** | Named predicates are KERN-004; tags stay with decoder tables |
| `Plutus_v3.Maybe` | same | **KERN-003** | **wrap** | Plutus Just=0 / Nothing=1 |
| `Plutus_v3.TxOut` / `OutputDatum` | same | **KERN-003**, **KERN-006** | **wrap** | Address/value/datum layout for credential + Value extraction |
| `Ast.blockchain_usage` (`PKH`, `PolicyId`, `TxHash`, `ScriptHash`, `AssetName`, `DatumHash`, `Lovelace`, `TokenAmount`, `Timestamp`, `Slot`, `Epoch`, `Bps`, `StakeCredential`, `RewardAddress`) | `src/common/ast.mli` | **KERN-001** | **leave** (source) / **wrap** (semantics) | COBOL surface PIC usages; kernel gets **nominal host types**, not AST variants. Map: PKH→`PubKeyHash`, PolicyId→`PolicyId`/`CurrencySymbol`, AssetName→`TokenName`, Timestamp→`PosixTime`, Lovelace→`Lovelace`, TxHash→`TxId`, ScriptHash→`ScriptHash`, StakeCredential/RewardAddress→credential/address family |
| `Ast.script_purpose` | `ast.mli` | **KERN-002** | **leave** / **wrap** | Keep AST enum for CABOL IDENTIFICATION; kernel purpose views are host types |
| `Ast.compiler_target` | `ast.mli` | — | **leave** | Multi-ledger compile target, not kernel semantics |
| `Ast.map_type` / `map_decl` | `ast.mli` | **KERN-005** (value maps), **KERN-008a** (bounds) | **leave** | Plutus Map surface syntax; sparse Value is host algebra |
| `Ast.select_*` / `reference_input_filter` | `ast.mli` | **KERN-003**, **KERN-006** | **leave** | CABOL ENVIRONMENT sugar; lowering uses kernel later |
| `Ast.assert_type` / value/credential assertions | `ast.mli` | **KERN-005**, **KERN-006**, **KERN-009a** | **leave** | Frontend surface; outcomes map to rejection taxonomy |
| `Ast.RejectTransactionStmt` (`reject_code` / `reject_reason`) | `ast.mli` | **KERN-009a** | **leave** / **wrap** | Surface prose; kernel owns machine category codes |
| `Ast.blaster_*` ledger predicates | `ast.mli` | — | **leave** | Blaster verification surface (out of M2 rails) |
| `Type_expansion.expand_blockchain_type` | `src/common/type_expansion.ml` | **KERN-001** (sizes) | **leave** | PIC widths for CABOL; kernel types document byte widths, not PIC expansion |
| `Cip57` blueprint JSON / schema inference | `src/common/cip57.ml` | **KERN-007a** | **leave** for M2a stub / **wrap** later | Blueprint emission is product artifact; schema lock model is kernel |
| `Cip171` source-verification manifest | `src/common/cip171.ml` | — | **leave** | Metadata packaging, not ledger semantics |
| `Ast` / `Ast_pp` / `Ast_printer` (general) | `src/common/` | — | **leave** | CABOL AST |
| `Simple_source_map` / `Source_map` | `src/common/` | — | **leave** | Artifact/debug; not kernel |
| `Optimization_level` | `src/common/` | — | **leave** | Compiler flags |

---

## 2. Nearby CPS / lowering (not in common; extract later)

| Existing logic | Location | Proposed KERN-* owner | Action | Notes |
|----------------|----------|----------------------|--------|-------|
| `generate_v3_preamble` (ScriptContext → TxInfo / Redeemer / ScriptInfo) | `src/cps/transform.ml` | **KERN-003**, **KERN-002a** | **extract** (slice 4+) | Live decoder implementation; must not be duplicated by FEs |
| Purpose-specific ScriptInfo binds (`CURRENT-SPENDING-UTXO`, `CURRENT-POLICY-ID`, …) | same | **KERN-002a** | **extract** | Spending fully; other purposes stubs then full |
| `Transform_v3_helpers` field walk / UnConstr / UnMap chains | `src/cps/transform_v3_helpers.ml` | **KERN-003** | **extract** | Safe destructuring shared by validate/expr |
| `value_of_asset_lookup`, `lovelace_of_value_pairs_lookup`, mint/input/output value helpers | same | **KERN-005** | **extract** | On-chain Value ops today; host sparse algebra is separate API |
| `construct_script_credential` / `script_credential_equals` / paid-to lookups | same | **KERN-006** | **extract** | Payment vs stake must be explicit |
| `valid_from_lookup` / `valid_to_lookup` (+ validate interval ASSERT) | helpers + `transform_validate.ml` | **KERN-004** | **extract** | Named predicates, not overloaded compares |
| `txinfo_occurs_bound` / `*_value_map_bounds` / OCCURS limits | helpers | **KERN-008a** | **extract** | Static-bound declaration for C01 collections |
| CPS primops for Data (`PUnMapData`, `PConstrData`, …) | `src/cps/cps_ast.ml` | — | **leave** | IR surface; kernel may later emit/reference them |
| Backend `Diagnostic.t` | `src/backend/diagnostic.mli` | **KERN-009a** (category only) | **leave** / **wrap** | Compiler diagnostics ≠ on-chain rejection taxonomy; share *codes* carefully |

---

## 3. Copybooks (surface patterns, not OCaml types)

| Copybook | Path | KERN-* | Action |
|----------|------|--------|--------|
| Standard PIC usages (PKH, LOVELACE, POLICY-ID, …) | `copybooks/common/types.cpy` | **KERN-001** | **leave** — documents intended widths; host types align |
| Script context sketch | `copybooks/common/script_context.cpy` | **KERN-002**, **KERN-003** | **leave** — incomplete vs live V3; kernel views supersede |
| Value calculation WS | `copybooks/common/value-calculations.cpy` | **KERN-005**, **KERN-008a** | **leave** — OCCURS MAX-ASSETS is a static bound pattern |
| Time / signature helpers | `time-validation.cpy`, `signature-validation.cpy` | **KERN-004**, **KERN-006** | **leave** |

---

## 4. KERN-* coverage matrix (M2a)

| KERN ID | Existing seed in tree | Slice 0 package | Next slice |
|---------|----------------------|-----------------|------------|
| **KERN-001** Nominal host types | `Ast.blockchain_usage` + `Type_expansion` widths | facade only | slice 1 — distinct types in `cabol.kernel` |
| **KERN-002a** Spending purpose view | `script_purpose`, preamble Spending arm | facade | after 001/003 |
| **KERN-003** V3 decoder/wrapper | `Plutus_v3` + `generate_v3_preamble` + helpers | facade | slice 4 (Grok-led) |
| **KERN-004** Interval predicates | `Plutus_v3.Interval` + `valid_from/to_lookup` | facade | slice 6 / C01 gate |
| **KERN-005** Sparse Value algebra | asset/lovelace lookups in helpers; no host normalize | facade | slice 3 |
| **KERN-006** Address/credential | script-credential helpers; SELECT address kinds | facade | slice 6 / C01 |
| **KERN-007a** Schema declaration stub | `Cip57` linkage schema inference | facade | product-gated |
| **KERN-008a** Static-bound declaration | OCCURS + `txinfo_occurs_bound` | facade | C01 collections |
| **KERN-009a** Rejection taxonomy subset | `RejectTransactionStmt` codes; ad-hoc reject ordering | facade | slice 2 |

---

## 5. Package skeleton (this slice)

| Item | Status |
|------|--------|
| `src/kernel/` library `public_name cabol.kernel` | created |
| `Kernel` facade (`kernel.mli` / `kernel.ml`) | empty re-export stub |
| Wiring into `cabol` executable | **not yet** — avoid coupling until KERN-001 types exist |
| Migration of `Plutus_v3` into kernel | deferred; wrap first |

---

## 6. Explicit non-goals (rails)

- No Blaster / Midnight / sourcemap golden changes
- No full Value algebra (slice 3)
- No decoder extract (slice 4)
- No FE-facing API freeze beyond inventory ownership
