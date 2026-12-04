# CABOL Compiler Infrastructure — Engineer Handoff Overview

> **Audience:** Engineers who need to understand CABOL end-to-end and,
> especially, reuse the **backend substrate** for a separate language
> frontend (not necessarily the COBOL-like surface).
>
> **Last surveyed:** 2026-08-05 (primary checkout
> `audit/2026-06-17-findings` @ `685a2959`; parallel worktrees noted
> below). Re-check git tips, `STATE.md`, and `BLASTER_STATUS.*` before
> treating corpus counts as current.
>
> **Related living docs:** `ARCHITECTURE.md` (pipeline map), `STATE.md`
> (feature matrix), `GAPS.md` / `DEBT.md` / `ROADMAP.md`,
> `BLASTER_STATUS.{json,md}`, root `USAGE.md`. Prefer those over stale
> plans under `docs/` when they disagree.

---

## 1. What CABOL is

**CABOL (Cardano Business Oriented Language)** is a COBOL-inspired DSL
for Cardano (and experimentally Midnight) smart contracts. It is
deliberately COBOL-shaped in surface syntax (divisions, PIC,
MOVE/PERFORM/EVALUATE, COPY books) while compiling to **UPLC** for
on-chain execution.

| Property | Reality |
|----------|---------|
| Source language | COBOL-like, Plutus V3-aware |
| Cardano target | `COMPILER-TARGET. CARDANO-UPLC-V3` → textual UPLC (+ optional Source Map V3, CIP-57, CIP-171, Blaster Lean scaffolds) |
| Midnight target | `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` → Compact / Midnight IR / ZKIR artifacts (parallel backend, **not** via CPS→UPLC) |
| Implementation | OCaml 5, Dune, Menhir, Nix flake |
| Performance metric | On-chain CPU/mem via **pluc**, not compiler wall-clock |
| Project maturity | Cardano UPLC path is product-usable; Midnight and Blaster formal paths are active R&D with large corpora |

Script purposes wired for Cardano: **SPENDING, MINTING, CERTIFYING,
REWARDING, VOTING, PROPOSING**. Validators are always **single-argument**
Plutus V3 programs (`λ ctx → …` over `ScriptContext` Data).

---

## 2. Repository layout (mental model)

```
cabol/
├── src/
│   ├── common/        # AST, loc, opt levels, plutus_v3 indices, CIP helpers
│   ├── preprocessor/  # COPY / REPLACE
│   ├── parser/        # lexer.mll, parser.mly, hierarchy, parse API
│   ├── validation/    # semantic validator + soft type checker
│   ├── cps/           # CPS IR, transform (CABOL→CPS), opt, field analysis
│   ├── uplc/          # UPLC IR, codegen, opt, structural checks, source maps
│   ├── midnight/      # Midnight IR / Compact / direct-ZKIR (AST→ZKIR)
│   ├── lsp/           # language server
│   ├── blaster_gen.ml # Lean project generator (large monolith)
│   ├── cabol.ml       # main CLI orchestration
│   └── cli_args.ml
├── test/              # contracts, golden UPLC, OUnit, property, blaster pins
├── examples/          # ship samples incl. complex DeFi-style corpus
├── copybooks/         # reusable .cpy fragments
├── scripts/           # pluc, bench, blaster, sourcemaps, CTF audit
├── editors/vscode/    # VS Code extension
├── comparison/        # cross-language reference sources
├── lode/              # living engineering docs (this file lives here)
├── docs/              # language/spec docs (some historical)
├── flake.nix          # OCaml + pluc + Lean/Blaster toolchain
└── Makefile           # self-documenting driver
```

### Dune libraries (linkable)

| Public name | Role |
|-------------|------|
| `cabol.common` | Shared types, AST, opt levels, Plutus V3 tables |
| `cabol.preprocessor` | COPY expansion |
| `cabol.parser` | Frontend parse |
| `cabol.validation` | Semantic checks on CABOL AST |
| `cabol.cps` | CPS IR + CABOL→CPS + CPS opt |
| `cabol.uplc` | UPLC IR + codegen + UPLC opt + maps |
| `cabol.midnight` | Midnight backend |
| `cabol.blaster` | Formal scaffold generator |
| `cabol.lsp` | LSP |

Executables: `cabol`, `cabol-lsp`, tools under `src/tools/`.

---

## 3. Compilation pipeline (Cardano)

```
.cabol source
  → Preprocessor (COPY / REPLACE / SUPPRESSING)
  → Lexer (ocamllex) + Parser (Menhir)
  → Hierarchy builder (level-number nesting)
  → Type expansion (blockchain USAGE → PIC)
  → Semantic validator (hard errors)
  → Type checker (warnings only; never blocks)
  → COMPILER-TARGET dispatch
        │
        ├─ CARDANO-UPLC-V3
        │    Desugar conditions (NNF)
        │    CPS transform + V3 ScriptContext preamble
        │    CPS optimize (O0–O3)
        │    CPS well-formedness (free var/cont)
        │    Field analysis (for TSelect / record paths)
        │    UPLC codegen (version 1.1.0)
        │    Structural validate (pre-opt)
        │    UPLC optimize (O0–O3)
        │    Structural validate (post-opt)  ← compile path; compiler-bug gate
        │    Optional UPLC semantic --validate
        │    .uplc ± .uplc.map  [optional --blaster Lean project]
        │
        └─ MIDNIGHT-ZKIR-V1
             Midnight_ir.lower + Backend.compile_to_directory
             → Compact / IR JSON / proof-plan / direct-ZKIR sidecars
             (no CPS, no UPLC)
```

**Authoritative Cardano glue:** `src/cabol.ml` → `compile_command`.
**Determinism:** each compile calls `reset_all_counters()`
(`Transform_utils`, span counter, UPLC name counter) so batch/LSP don’t
leak fresh names.

### 3.1 Plutus V3 entry model

Generated CPS programs always use `params = ["ctx"]`. The transform
inserts a preamble that treats:

```
ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
```

LINKAGE is destructuring of that one argument: one `01` names
ScriptContext; its immediate `05`s are Constr fields 0 TxInfo, 1
Redeemer, 2 ScriptInfo. A named child of ScriptInfo is the purpose
payload (spending datum, certifying certificate, …). Extra top-level
`01`s are SELECT REFERENCE-INPUT records, not script arguments. Names
do not claim roles. Purpose-specific synthetic names include
`CURRENT-POLICY-ID`, `CURRENT-SPENDING-UTXO`, etc. Field index tables
live in `src/common/plutus_v3.ml` (single source of truth for TxInfo /
ScriptInfo layouts).

**Encoding dualism:**

- LINKAGE / chain Data → `PlutusData` (UnConstrData + list walk)
- WORKING-STORAGE → `ChurchEncoded` (Church pairs); in practice WS often
  uses flat qualified bindings rather than `TSelect` on church pairs

### 3.2 Optimization levels (live truth)

Source: `src/common/optimization_level.ml`. **Default = O3.** CLI:
`-O 0..3`, `--no-optimize` ≡ O0.

| Level | CPS | UPLC |
|-------|-----|------|
| O0 | identity | identity |
| O1 | dead bind / const prop style | identity apps + dead bindings |
| O2 | + field/array opts, fixpoint | + beta + constant fold |
| O3 | aggressive shrink / NOT elim | + force/delay, eta, CSE, hoist forced builtins |

**Docs drift:** `ARCHITECTURE.md` may still describe O0–O2 only. Trust
code + `make test-opt-differential` / `test-o3-correctness`.

### 3.3 Source maps

On `--source-map`:

1. Build name→loc map from AST + CPS `fresh_var_locs` (`Add_locations_enhanced`)
2. Pretty or compact print with span tree (`Span_final_complete`)
3. Serialize **Source Map V3** JSON (`Source_map_v3` + VLQ)

Midnight uses spans in IR JSON; `--source-map` is Cardano-only (warns
and skips).

---

## 4. IR surfaces

### 4.1 CABOL AST (`cabol.common` / `src/common/ast.ml`)

COBOL divisions: identification, environment (incl. **required**
`compiler_target`), data (WS / linkage / Midnight ledger+witness),
verification (Blaster theorems — **metadata only**, no UPLC effect),
procedure.

Statements cover MOVE/ADD/COMPUTE/IF/EVALUATE/PERFORM/SEARCH/
STRING/UNSTRING/CALL/VALIDATE/ASSERT/INSPECT/ACCEPT/REJECT/GOBACK/SET/
DISPLAY, plus Midnight-specific disclosure and entry-points.

**Not a good reuse target** for a second language: it is CABOL surface
in tree form.

### 4.2 CPS IR (`cabol.cps` / `src/cps/cps_ast.mli`) — handoff for a second frontend

```ocaml
type program = {
  name : string;
  params : var list;           (* typically ["ctx"] *)
  body : term;
  var_encodings : (var * value_encoding) list;  (* PlutusData | ChurchEncoded *)
}

type term =
  | TValue | TVar | TLet | TLetCont | TApp | TContApp
  | TPrimApp of primop * term list * cont
  | TIf | TSelect | THalt | TError
```

- **Primops:** full Plutus-oriented set — arithmetic, compare, lists,
  Data, crypto (SHA2/3, Blake2b, Keccak, ed25519, secp256k1, BLS12-381),
  bytestring bitops, Trace/Error.
- **Removed (2026-06 audit):** `TCase` / `TRecord` — EVALUATE desugars
  to if-chains.
- **`TSelect`:** needs `field_info` from COBOL-shaped field analysis;
  second frontends should **prefer primops** and avoid `TSelect`.

CABOL→CPS: `Transform.transform_program : Ast.program → Cps_ast.program`
(large, CABOL-specific: preamble, SELECT, MOVE, INSPECT, etc.). Source-map
callers use `transform_program_with_locations`, which returns an owned
synthetic-location snapshot. The CABOL transform and `compile_from_cps` share
one process-wide lock because their name supplies remain mutable; public
source compilation is Domain-safe by serialization, not parallel execution.

### 4.3 UPLC IR (`cabol.uplc` / `src/uplc/uplc_ast.mli`)

Standard untyped Plutus Core shape: `Var | Lambda | Apply | Force |
Delay | Constant | Builtin | Error`, program version **(1,1,0)** for V3.

Codegen entry (historically no curated `.mli` — treat the module surface
as public):

- `Codegen_textual.generate_validator_program_with_field_info field_info params body`
- Primop→builtin mapping in `convert_primop`; list helpers expand
  contains/nth/length.

---

## 5. Reusing the substrate for a second frontend

### 5.1 Layer map

| Layer | Reuse for alt language? |
|-------|-------------------------|
| Preprocessor / Menhir / hierarchy / CABOL AST / validator | **No** |
| CPS transform (`Transform.*`) | **No** (implements CABOL semantics + V3 preamble) |
| **CPS AST + CPS optimize + CPS validator** | **Yes** |
| **UPLC AST + codegen + UPLC opt + structural/semantic validators + pretty-print** | **Yes** (with caveats) |
| Source maps | **Mostly yes** if you supply `(name * Ast.loc)` maps |
| `plutus_v3` index tables | **Yes** (layout constants only) |
| Blaster | **No** (walks CABOL AST + UPLC) |
| Midnight | **No** as UPLC substrate; it is a **second backend for CABOL AST**, not for CPS |

> **Release boundary (2026-11-29, ADDENDUM 15):** the reuse table above
> is in-tree engineering guidance, not a release guarantee. The OCaml
> libraries are internal; the release surface is the CLI plus the UPLC
> artifacts it writes.

### 5.2 What is not clean today

> **Correction (2026-11-29):** the backend extraction this section
> presumed missing has since landed. `cabol.backend`
> (`src/backend/compile.ml`) `Compile.compile_from_cps` is the single
> lowering path shared by `src/cabol.ml`, `src/batch_compile.ml`,
> `src/lsp/compile_helper.ml`, and the family FEs. The "no library
> module / CLI-orchestrated / duplicated" account below is the
> pre-extraction state; the remaining friction list (un-curated
> `.mli`s, `cabol.common` split, `Ast.program`-shaped field analysis,
> global fresh-name counters, no in-tree CEK) still stands. See
> [`ARCHITECTURE.md`](./ARCHITECTURE.md).

There is **no** `compile_cps_to_uplc : Cps_ast.program → string` library
module. The pipeline is **library-shaped but CLI-orchestrated**,
duplicated across:

- `src/cabol.ml`
- `src/batch_compile.ml`
- `src/lsp/compile_helper.ml`

Also:

- `codegen_textual`, both optimizers, structural validator may lack
  curated `.mli`s
- `cabol.uplc` depends on `cabol.cps` **and** `cabol.common` (full AST
  sits in common)
- `Field_analysis.collect_field_info` takes `Ast.program`
- V3 preamble lives inside CABOL transform, not a shared helper
- Global fresh-name counters require caller `reset_*`
- No in-tree CEK for UPLC; evaluation is **external pluc**

### 5.3 Practical recipe

1. Depend on Dune libs: `cabol.cps`, `cabol.uplc`, `cabol.common` (for
   `Optimization_level` / `loc` / `Plutus_v3`).
2. Lower **your** language to `Cps_ast.program` with `params = ["ctx"]`
   (or your own convention).
3. Implement ScriptContext destructuring yourself with `PUnConstrData` /
   pair-list primops + `Plutus_v3` indices (or emit multi-param terms if
   you control application).
4. Map language ops → `primop` / `TPrimApp` (see `docs/UPLC-BUILTINS.md`
   for CABOL names; **you skip FUNCTION/CALL**).
5. Call the substrate (mirror of `compile_command`):

```ocaml
reset counters
→ Optimize.optimize_at_level (CPS)
→ Cps_validator.validate_program
→ empty_field_info  (* if no TSelect *)
→ Codegen_textual.generate_validator_program_with_field_info
→ Structural_validator (pre)
→ Uplc.Optimize.optimize_at_level
→ Structural_validator (post)
→ Uplc_pp.string_of_program[_compact]
```

6. Optional: `Span_final_complete` + `Source_map_v3` with your loc map.
7. Execute with pluc the same way Cardano validators do (single Data
   ScriptContext).

### 5.4 Recommended refactors if this becomes a product surface

1. ~~Extract `cabol.backend` / `compile_from_cps` shared by CLI/LSP/alt FE.~~ **Done** (2026-11-29; see the §5.2 correction).
2. Language-neutral `field_info` (or document “no TSelect” contract).
3. Split `cabol.common`: `loc` + opt levels + plutus_v3 vs COBOL `Ast`.
4. Optional reusable `wrap_v3_script_context : purpose → term → term` helper.
5. Stable `.mli`s for codegen and optimizers.

---

## 6. Tooling ecosystem

### 6.1 CLI (`cabol`)

| Command | Purpose |
|---------|---------|
| `parse` / `ast` / `cps` / `preprocess` | Frontend inspection |
| `compile` | Main path (UPLC or Midnight) |
| `run` | Compile + `pluc` with args after `--` |
| `batch` / `watch` | Directory workflows |
| `blueprint` | CIP-57 Plutus blueprint JSON |
| `cip171` / `manifest` | CIP-0171 source verification |
| `replay` | Midnight replay artifact validation |

Notable flags: `-O 0..3`, `--source-map`, `--pretty`, `--validate`,
`-I` copy paths, `--blaster DIR`, Midnight backend modes.

LSP is **not** a subcommand: separate binary `cabol-lsp` (`make lsp`).

### 6.2 Makefile / Nix

- **Driver:** `make help` / `make build` / `make test` (dune +
  `compile-examples`).
- **pluc:** `test-pluc-parse|eval|costs|integration`, `bench*`, opt
  differential.
- **Blaster:** large matrix of `test-blaster-*`, product integrity,
  status registry.
- **Property:** `test-property{,-pluc,-midnight,-long}`.
- **Flake:** OCaml stack, private **pluc** input, Lean 4.24 +
  Blaster/PlutusCore/CardanoLedgerApi pins, Z3 ≥ 4.15.2.

Without SSH access to `pluc-private`, set `PLUC=` or skip pluc targets.

### 6.3 Tests & corpus

| Area | Location / notes |
|------|------------------|
| Contracts | `test/contracts/` (hundreds of `.cabol`) |
| Golden UPLC | `test/golden/` |
| OUnit | `test/*.ml`, `test/unit`, `test/lsp`, `test/integration` |
| Property (QCheck) | `test/property/` |
| Examples gate | `examples/` + `make compile-examples` at `-O 1` |
| Blaster evidence | `test/blaster_*`, `lode/BLASTER_STATUS.*` |

### 6.4 IDE

- LSP: diagnostics, hover, definition/refs, rename, semantic tokens,
  code actions, `cabol.compileToUplc` / Midnight preview commands.
- VS Code: `editors/vscode/` — UPLC side view with source-map sync.
- Diagnostics are **not full parity** with `cabol compile` (type checker
  soft; some structural gates differ).

### 6.5 Blaster (formal methods)

Optional path: `cabol compile --blaster DIR` → Lake project proving
properties of **compiled UPLC**, not of CABOL source.

| Term | Meaning |
|------|---------|
| **product-closed** | Generated product theorems Valid under anti-fake-close gates |
| **pattern-closed** | Hand deep-pin residual↔model; **not** product-closed without lift |

Regenerate status: `make blaster-status` / `make test-blaster-status`.
Do not hand-edit `BLASTER_STATUS.*`. Snapshot at survey time: 24
fixtures, ~17 product-closed; residual banks pattern-only / Mode B CEK
work. **Update (2026-11-29, ADDENDUM 13(3)):** the live registry
(`lode/BLASTER_STATUS.json`, generated 2026-09-30) reads **0/24
product-closed** — `formal proofs: none current`; all prior receipts
are stale historical evidence. Generator `blaster_gen.ml` is isolated
from the deploy UPLC path.

### 6.6 Comparison harness

- Slim living tree: `comparison/examples/{aiken,opshin,…}`
- Full six-compiler farm may exist on branch
  `cabol-comparison-compilation`
- Selective: `make test-equivalence`, CTF-06 Aiken compare

### 6.7 Copybooks

`copybooks/common/` and `copybooks/domain/` — include with `-I`.
Preprocessor supports SUPPRESSING; REPLACING historically more fragile.

---

## 7. Worktrees, branches, parallel workstreams

Survey snapshot (2026-08-05). **No remotes** were configured in the
surveyed clone; re-check `git worktree list` and remotes locally.

### 7.1 Worktrees (as of survey)

| Path | Branch | Role |
|------|--------|------|
| `…/cabol` | `audit/2026-06-17-findings` | **Primary active** Cardano + Blaster residual |
| `…/cabol-blaster-master` | `master` | Frozen older baseline |
| `…/cabol-midnight-zkir-current` | `feature/midnight-zkir-field-vector-index` | **Active Midnight** proof-adapter line |
| `…/cabol-midnight-zkir-direct-replay` | `feature/midnight-zkir-integrated-next` | IrSource/map/vector replay fork (often stale vs field-vector tip) |
| `…/cabol-midnight-zkir` | `feature/midnight-zkir-support` | Early Midnight base |
| `…/cabol-property-zkir-docs` | `docs/property-midnight-zkir-design` | Design docs only |
| `…/cabol-comparison-compilation` | `cabol-comparison-compilation` | Multi-compiler UPLC extraction archive |
| `/private/tmp/cabol-*` | detached | Prunable proof probes |

### 7.2 Divergence notes (survey-time metrics)

Relative to `master` tip of that day:

| Branch | Qualitative |
|--------|-------------|
| `audit/2026-06-17-findings` | Far ahead of `master` (~1500+ commits); **not** behind |
| `feature/midnight-zkir-field-vector-index` | Even longer divergent Midnight line |
| `feature/midnight-zkir-integrated-next` | Fork of Midnight line; often behind field-vector tip |
| `cabol-comparison-compilation` | Small unique tip, far **behind** master |
| `docs/property-midnight-zkir-design` / `feature/midnight-zkir-support` | Small unique tips, behind master |

**Critical:** `master` is **not** the integration tip.

**Also critical:** audit and Midnight field-vector have **diverged** from
each other (they share ancestry but are not fast-forwards of one
another). They are parallel product lines.

### 7.3 Parallel workstreams

```
Stream A — Cardano UPLC product (mature)
  Home: audit/2026-06-17-findings (also present on Midnight trees as base technology)
  parse → CPS → UPLC → maps → LSP → pluc

Stream B — Blaster formal verification (active R&D)
  Home: primary audit worktree
  product-closed matrix + residual Mode B CEK work

Stream C — Midnight / ZKIR (active experimental)
  Home: cabol-midnight-zkir-current / field-vector-index
  adapter, certified public boundaries, Rust proof tools
  (do not mix with Stream B in one dirty worktree)

Stream D — Property testing
  Design on docs branch; execution on A + C

Stream E — Cross-language comparison
  Archive worktree; slim residue under comparison/
```

**Operational rule:** keep Blaster residual work and Midnight
proof-adapter work on **separate worktrees** (`_build` locks + different
goals).

---

## 8. Design choices, invariants, known debt

**Choices**

1. COBOL surface, UPLC (or Midnight) semantics.
2. Single-arg V3 validators; multi-name LINKAGE is fiction over ScriptContext.
3. CPS as control IR (ACCEPT/REJECT → `THalt`/`TError`).
4. Builtins exposed as FUNCTION/CALL → primops → UPLC.
5. Target declared in source (`COMPILER-TARGET`), not only CLI.
6. Verification DIVISION does not affect UPLC.
7. Name-based UPLC IR until print (sourcemap-friendly).
8. Free vars in CPS/UPLC = **compiler bug**, not user error.

**Debt / caveats**

| Item | Note |
|------|------|
| Soft type checker | Never blocks compile |
| ChurchEncoded `TSelect` | Dead-ish branch still present |
| Pipeline glue | Not extracted as library |
| Docs drift | Opt levels, some architecture tables |
| `blaster_gen.ml` | Monolith; off deploy path |
| pluc private | Blocks some CI without access |
| License metadata | Check `dune-project` / org defaults before shipping |
| Branch name `audit/…` | Historical; tip may be far past the original 2026-06 audit |

---

## 9. Caveats for readers of this note

1. **Corpus counts** in `STATE.md` / Blaster status age quickly; re-run
   `make test` / `make blaster-status` for demos.
2. **Midnight detail** on the primary audit tree may be a mid-size
   `src/midnight/`; the richest Midnight stack (proof adapter, Rust
   tools, certified boundaries) may live on
   `feature/midnight-zkir-field-vector-index` — do not assume audit HEAD
   has the same Midnight surface.
3. **Blaster residual status** moves; treat product-closed counts as
   snapshots.
4. **`ARCHITECTURE.md`** is a good orientation doc but can lag on O-level
   tables and which module owns the V3 preamble (`transform.ml` more
   than `transform_context.ml`).
5. **Post-opt structural validation** is intentional on the deploy
   `compile` path; re-read `run_command` / `batch_compile` before
   assuming every entry point re-validates after UPLC opt.
6. **Second frontend is feasible but not productized** — friction is
   real (`field_info`, common AST package; the backend library itself
   now exists as `cabol.backend`, see the §5.2 correction).
   Expect a thin adapter layer, not “link and go.”
7. **Performance / cost optimization** is instrumented (bench baselines,
   pluc costs) but may not be the primary recent focus when formal +
   Midnight dominate HEAD.

### If you only read three things

1. This document’s **§5 recipe** (CPS substrate).
2. `src/cabol.ml` `compile_command` + `src/cps/cps_ast.mli` +
   `src/uplc/codegen_textual.ml`.
3. Branch topology: **audit for Cardano/Blaster**, **field-vector for
   Midnight**, **master is lagging**.

---

## 10. Suggested onboarding path for a second-frontend engineer

```bash
direnv allow   # or nix develop
make build
make test      # baseline green?
# Read:
#   USAGE.md
#   lode/SUBSTRATE_OVERVIEW.md  (this file)
#   src/cps/cps_ast.mli
#   src/uplc/uplc_ast.mli
#   src/cabol.ml (compile_command)
#   src/common/plutus_v3.ml
# Spike:
#   hand-build a Cps_ast.program (THalt / TIf / TPrimApp)
#   call optimize → codegen → Uplc_pp
#   pluc-eval a trivial always-accept with mock ScriptContext
```

**Do not** start from the Menhir grammar unless you want CABOL itself.  
**Do not** assume Midnight or Blaster come for free with the UPLC substrate.  
**Do** treat CPS as the stable semantic hinge and call the extracted
`Cabol_backend.Compile.compile_from_cps` (see the §5.2 correction)
rather than re-mirroring `compile_command`.

---

## Bottom line

CABOL is a multi-backend OCaml compiler: a rich COBOL-like **frontend**
lowers to either (1) a well-developed **CPS → UPLC** Cardano path with
optimizers, sourcemaps, LSP, pluc integration, and formal Blaster
scaffolding, or (2) a **CABOL-AST-native Midnight** path. For a separate
language, the reusable core is **`cabol.cps` + `cabol.uplc`**, not the
parser or AST. The monorepo often runs **two active HEADs** (Blaster
residual on `audit/…`, Midnight proofs on `field-vector-index`) far ahead
of a stale `master`; pick the workstream that matches your goals before
deep work.

## Related programme materials

- [`language-family/`](./language-family/) — Cardano language-family dossier and multi-model consensus **programme plan** for additional frontends on this substrate.
