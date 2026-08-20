CABOL Compiler Infrastructure — Engineer Handoff Overview

Audience: Someone who wants to understand CABOL end-to-end and, especially, reuse its backend substrate for a separate language frontend.
Survey method: Direct tree inspection + four parallel explore agents (pipeline, substrate, tooling, branch topology), then cross-checks against live source and git metrics.
Primary checkout surveyed: /Users/angerman/Projects/zw3rk/cabol on audit/2026-06-17-findings @ 685a2959.

───

1. What CABOL is

CABOL (Cardano Business Oriented Language) is a COBOL-inspired DSL for Cardano (and experimentally Midnight) smart contracts. It is deliberately COBOL-shaped in surface syntax (divisions, PIC, MOVE/PERFORM/EVALUATE, COPY books) while compiling to UPLC for on-chain execution.

┌────────────────────┬─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┐
│ Property           │ Reality                                                                                                             │
├────────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ Source language    │ COBOL-like, Plutus V3-aware                                                                                         │
├────────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ Cardano target     │ COMPILER-TARGET. CARDANO-UPLC-V3 → textual UPLC (+ optional Source Map V3, CIP-57, CIP-171, Blaster Lean scaffolds) │
├────────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ Midnight target    │ COMPILER-TARGET. MIDNIGHT-ZKIR-V1 → Compact / Midnight IR / ZKIR artifacts (parallel backend, not via CPS→UPLC)     │
├────────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ Implementation     │ OCaml 5, Dune, Menhir, Nix flake                                                                                    │
├────────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ Performance metric │ On-chain CPU/mem via pluc, not compiler wall-clock                                                                  │
├────────────────────┼─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┤
│ Project maturity   │ Cardano UPLC path is product-usable; Midnight and Blaster formal paths are active R&D with large corpora            │
└────────────────────┴─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────┘

Script purposes wired for Cardano: SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING. Validators are always single-argument Plutus V3 programs (λ ctx → … over ScriptContext Data).

Living state docs (prefer these over older docs/ plans):

• lode/STATE.md — feature matrix / corpus snapshot
• lode/ARCHITECTURE.md — pipeline map (partially stale on opt levels)
• lode/GAPS.md, lode/DEBT.md, lode/ROADMAP.md
• lode/BLASTER_STATUS.{json,md} — machine-derived formal status
• USAGE.md — CLI

───

2. Repository layout (mental model)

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
│   ├── blaster_gen.ml # Lean project generator (~15k lines)
│   ├── cabol.ml       # main CLI orchestration
│   └── cli_args.ml
├── test/              # contracts, golden UPLC, OUnit, property, blaster pins
├── examples/          # ship samples incl. complex DeFi-style corpus
├── copybooks/         # reusable .cpy fragments
├── scripts/           # pluc, bench, blaster, sourcemaps, CTF audit
├── editors/vscode/    # VS Code extension
├── comparison/        # cross-language reference sources
├── lode/              # living engineering docs
├── docs/              # language/spec docs (some historical)
├── flake.nix          # OCaml + pluc + Lean/Blaster toolchain
└── Makefile           # self-documenting driver

Dune libraries (linkable):

┌────────────────────┬─────────────────────────────────────────────────┐
│ Public name        │ Role                                            │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.common       │ Shared types, AST, opt levels, Plutus V3 tables │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.preprocessor │ COPY expansion                                  │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.parser       │ Frontend parse                                  │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.validation   │ Semantic checks on CABOL AST                    │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.cps          │ CPS IR + CABOL→CPS + CPS opt                    │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.uplc         │ UPLC IR + codegen + UPLC opt + maps             │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.midnight     │ Midnight backend                                │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.blaster      │ Formal scaffold generator                       │
├────────────────────┼─────────────────────────────────────────────────┤
│ cabol.lsp          │ LSP                                             │
└────────────────────┴─────────────────────────────────────────────────┘

Executables: cabol, cabol-lsp, tools under src/tools/.

───

3. Compilation pipeline (Cardano)

.caboI source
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

Authoritative Cardano glue: src/cabol.ml → compile_command (~212–439).
Determinism: each compile calls reset_all_counters() (Transform_utils, span counter, UPLC name counter) so batch/LSP don’t leak fresh names.

3.1 Plutus V3 entry model

Generated CPS programs always use params = ["ctx"]. The transform inserts a preamble that treats:

ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]

LINKAGE is destructuring of that one argument: one 01 names ScriptContext; its immediate 05s are Constr fields 0 TxInfo, 1 Redeemer, 2 ScriptInfo. A named child of ScriptInfo is the purpose payload (spending datum, certifying certificate, …). Extra top-level 01s are SELECT REFERENCE-INPUT records, not script arguments. Names do not claim roles. Purpose-specific synthetic names include CURRENT-POLICY-ID, CURRENT-SPENDING-UTXO, etc. Field index tables live in src/common/plutus_v3.ml (single source of truth for TxInfo / ScriptInfo layouts).

Encoding dualism:

• LINKAGE / chain Data → PlutusData (UnConstrData + list walk)
• WORKING-STORAGE → ChurchEncoded (Church pairs); in practice WS often uses flat qualified bindings rather than TSelect on church pairs

3.2 Optimization levels (live truth)

Source: src/common/optimization_level.ml. Default = O1. CLI: -O 0..3, --no-optimize ≡ O0.

┌───────┬──────────────────────────────┬────────────────────────────────────────────────┐
│ Level │ CPS                          │ UPLC                                           │
├───────┼──────────────────────────────┼────────────────────────────────────────────────┤
│ O0    │ identity                     │ identity                                       │
├───────┼──────────────────────────────┼────────────────────────────────────────────────┤
│ O1    │ dead bind / const prop style │ identity apps + dead bindings                  │
├───────┼──────────────────────────────┼────────────────────────────────────────────────┤
│ O2    │ + field/array opts, fixpoint │ + beta + constant fold                         │
├───────┼──────────────────────────────┼────────────────────────────────────────────────┤
│ O3    │ aggressive shrink / NOT elim │ + force/delay, eta, CSE, hoist forced builtins │
└───────┴──────────────────────────────┴────────────────────────────────────────────────┘

Docs drift: lode/ARCHITECTURE.md still describes O0–O2 only. Trust code + make test-opt-differential / test-o3-correctness.

3.3 Source maps

On --source-map:

1. Build name→loc map from AST + CPS fresh_var_locs (Add_locations_enhanced)
2. Pretty or compact print with span tree (Span_final_complete)
3. Serialize Source Map V3 JSON (Source_map_v3 + VLQ)

Midnight uses spans in IR JSON; --source-map is Cardano-only (warns and skips).

───

4. IR surfaces (what each layer looks like)

4.1 CABOL AST (cabol.common / src/common/ast.ml)

COBOL divisions: identification, environment (incl. required compiler_target), data (WS / linkage / Midnight ledger+witness), verification (Blaster theorems — metadata only, no UPLC effect), procedure.

Statements cover MOVE/ADD/COMPUTE/IF/EVALUATE/PERFORM/SEARCH/STRING/UNSTRING/CALL/VALIDATE/ASSERT/INSPECT/ACCEPT/REJECT/GOBACK/SET/DISPLAY, plus Midnight-specific disclosure and entry-points.

Not a good reuse target for a second language: it is CABOL surface in tree form.

4.2 CPS IR (cabol.cps / src/cps/cps_ast.mli) — the handoff for a second frontend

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

• Primops: full Plutus-oriented set — arithmetic, compare, lists, Data, crypto (SHA2/3, Blake2b, Keccak, ed25519, secp256k1, BLS12-381), bytestring bitops, Trace/Error.
• Removed (2026-06 audit): TCase / TRecord — EVALUATE desugars to if-chains.
• TSelect: needs field_info from COBOL-shaped field analysis; second frontends should prefer primops and avoid TSelect.

CABOL→CPS: Transform.transform_program : Ast.program → Cps_ast.program (large, CABOL-specific: preamble, SELECT, MOVE, INSPECT, etc.).

4.3 UPLC IR (cabol.uplc / src/uplc/uplc_ast.mli)

Standard untyped Plutus Core shape: Var | Lambda | Apply | Force | Delay | Constant | Builtin | Error, program version (1,1,0) for V3.

Codegen entry (no .mli today — entire module is public):

• Codegen_textual.generate_validator_program_with_field_info field_info params body
• Primop→builtin mapping in convert_primop; list helpers expand contains/nth/length.

───

5. Reusing the substrate for a second frontend

5.1 Layer map

┌───────────────────────────────────────────────────────────────────────────────┬─────────────────────────────────────────────────────────────────────────┐
│ Layer                                                                         │ Reuse for alt language?                                                 │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ Preprocessor / Menhir / hierarchy / CABOL AST / validator                     │ No                                                                      │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ CPS transform (Transform.*)                                                   │ No (implements CABOL semantics + V3 preamble)                           │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ CPS AST + CPS optimize + CPS validator                                        │ Yes                                                                     │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ UPLC AST + codegen + UPLC opt + structural/semantic validators + pretty-print │ Yes (with caveats)                                                      │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ Source maps                                                                   │ Mostly yes if you supply (name * Ast.loc) maps                          │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ plutus_v3 index tables                                                        │ Yes (layout constants only)                                             │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ Blaster                                                                       │ No (walks CABOL AST + UPLC)                                             │
├───────────────────────────────────────────────────────────────────────────────┼─────────────────────────────────────────────────────────────────────────┤
│ Midnight                                                                      │ No as UPLC substrate; it is a second backend for CABOL AST, not for CPS │
└───────────────────────────────────────────────────────────────────────────────┴─────────────────────────────────────────────────────────────────────────┘

5.2 What is not clean today

There is no compile_cps_to_uplc : Cps_ast.program → string library module. The pipeline is library-shaped but CLI-orchestrated, duplicated across:

• src/cabol.ml
• src/batch_compile.ml
• src/lsp/compile_helper.ml

Also:

• codegen_textual, both optimizers, structural validator lack curated .mlis
• cabol.uplc depends on cabol.cps and cabol.common (full AST sits in common)
• Field_analysis.collect_field_info takes Ast.program
• V3 preamble lives inside CABOL transform, not a shared helper
• Global fresh-name counters require caller reset_*
• No in-tree CEK for UPLC; evaluation is external pluc

5.3 Practical recipe

1. Depend on Dune libs: cabol.cps, cabol.uplc, cabol.common (for Optimization_level / loc / Plutus_v3).
2. Lower your language to Cps_ast.program with params = ["ctx"] (or your own convention).
3. Implement ScriptContext destructuring yourself with PUnConstrData / pair-list primops + Plutus_v3 indices (or emit multi-param terms if you control application).
4. Map language ops → primop / TPrimApp (see docs/UPLC-BUILTINS.md for CABOL names; you skip FUNCTION/CALL).
5. Call the substrate (mirror of compile_command):

reset counters
→ Optimize.optimize_at_level (CPS)
→ Cps_validator.validate_program
→ empty_field_info  (* if no TSelect *)
→ Codegen_textual.generate_validator_program_with_field_info
→ Structural_validator (pre)
→ Uplc.Optimize.optimize_at_level
→ Structural_validator (post)
→ Uplc_pp.string_of_program[_compact]

6. Optional: Span_final_complete + Source_map_v3 with your loc map.
7. Execute with pluc the same way Cardano validators do (single Data ScriptContext).

5.4 Recommended refactors if this becomes a product surface

1. Extract cabol.backend / compile_from_cps shared by CLI/LSP/alt FE.
2. Language-neutral field_info (or document “no TSelect” contract).
3. Split cabol.common: loc + opt levels + plutus_v3 vs COBOL Ast.
4. Optional reusable wrap_v3_script_context : purpose → term → term helper.
5. Stable .mlis for codegen and optimizers.

───

6. Tooling ecosystem

6.1 CLI (cabol)

┌────────────────────────────────┬─────────────────────────────────────┐
│ Command                        │ Purpose                             │
├────────────────────────────────┼─────────────────────────────────────┤
│ parse / ast / cps / preprocess │ Frontend inspection                 │
├────────────────────────────────┼─────────────────────────────────────┤
│ compile                        │ Main path (UPLC or Midnight)        │
├────────────────────────────────┼─────────────────────────────────────┤
│ run                            │ Compile + pluc with args after --   │
├────────────────────────────────┼─────────────────────────────────────┤
│ batch / watch                  │ Directory workflows                 │
├────────────────────────────────┼─────────────────────────────────────┤
│ blueprint                      │ CIP-57 Plutus blueprint JSON        │
├────────────────────────────────┼─────────────────────────────────────┤
│ cip171 / manifest              │ CIP-0171 source verification        │
├────────────────────────────────┼─────────────────────────────────────┤
│ replay                         │ Midnight replay artifact validation │
└────────────────────────────────┴─────────────────────────────────────┘

Notable flags: -O 0..3, --source-map, --pretty, --validate, -I copy paths, --blaster DIR, Midnight backend modes.

LSP is not a subcommand: separate binary cabol-lsp (make lsp).

6.2 Makefile / Nix

• Driver: make help / make build / make test (dune + compile-examples).
• pluc: test-pluc-parse|eval|costs|integration, bench*, opt differential.
• Blaster: large matrix of test-blaster-*, product integrity, status registry.
• Property: test-property{,-pluc,-midnight,-long}.
• Flake: OCaml stack, private pluc input, Lean 4.24 + Blaster/PlutusCore/CardanoLedgerApi pins, Z3 ≥ 4.15.2.

Without SSH access to pluc-private, set PLUC= or skip pluc targets.

6.3 Tests & corpus

┌───────────────────┬──────────────────────────────────────────────────┐
│ Area              │ Location / notes                                 │
├───────────────────┼──────────────────────────────────────────────────┤
│ Contracts         │ test/contracts/ (hundreds of .cabol)             │
├───────────────────┼──────────────────────────────────────────────────┤
│ Golden UPLC       │ test/golden/                                     │
├───────────────────┼──────────────────────────────────────────────────┤
│ OUnit             │ test/*.ml, test/unit, test/lsp, test/integration │
├───────────────────┼──────────────────────────────────────────────────┤
│ Property (QCheck) │ test/property/                                   │
├───────────────────┼──────────────────────────────────────────────────┤
│ Examples gate     │ examples/ + make compile-examples at -O 1        │
├───────────────────┼──────────────────────────────────────────────────┤
│ Blaster evidence  │ test/blaster_*, lode/BLASTER_STATUS.*            │
└───────────────────┴──────────────────────────────────────────────────┘

6.4 IDE

• LSP: diagnostics, hover, definition/refs, rename, semantic tokens, code actions, cabol.compileToUplc / Midnight preview commands.
• VS Code: editors/vscode/ — UPLC side view with source-map sync.
• Diagnostics are not full parity with cabol compile (type checker soft; some structural gates differ).

6.5 Blaster (formal methods)

Optional path: cabol compile --blaster DIR → Lake project proving properties of compiled UPLC, not of CABOL source.

┌────────────────┬───────────────────────────────────────────────────────────────┐
│ Term           │ Meaning                                                       │
├────────────────┼───────────────────────────────────────────────────────────────┤
│ product-closed │ Generated product theorems Valid under anti-fake-close gates  │
├────────────────┼───────────────────────────────────────────────────────────────┤
│ pattern-closed │ Hand deep-pin residual↔model; not product-closed without lift │
└────────────────┴───────────────────────────────────────────────────────────────┘

Snapshot (HEAD formal line): 24 fixtures, 17 product-closed (CTF-01..10 + bank-00,02,03,06,11,12,13). Residual banks 01,04,05,07,08,09,10 pattern-only / Mode B CEK work. Generator monolith blaster_gen.ml is isolated from the deploy UPLC path.

6.6 Comparison harness

• Slim living tree: comparison/examples/{aiken,opshin,…}
• Full six-compiler farm archived on branch cabol-comparison-compilation
• Selective: make test-equivalence, CTF-06 Aiken compare

6.7 Copybooks

copybooks/common/ and copybooks/domain/ — include with -I. Preprocessor supports SUPPRESSING; REPLACING historically more fragile.

───

7. Worktrees, branches, parallel workstreams

No remotes configured in this clone; work is local and largely unpushed.

7.1 Worktrees

┌─────────────────────────────────────┬──────────────────────────────────────────┬──────────┬───────────────────────────────────────────┐
│ Path                                │ Branch                                   │ Tip      │ Role                                      │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol                             │ audit/2026-06-17-findings                │ 685a2959 │ Primary active Cardano + Blaster residual │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol-blaster-master              │ master                                   │ b7a243a9 │ Frozen older baseline                     │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol-midnight-zkir-current       │ feature/midnight-zkir-field-vector-index │ 20932761 │ Active Midnight proof-adapter line        │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol-midnight-zkir-direct-replay │ feature/midnight-zkir-integrated-next    │ dfc32506 │ Stale-ish IrSource/map/vector replay fork │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol-midnight-zkir               │ feature/midnight-zkir-support            │ 742fd742 │ Early Midnight base                       │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol-property-zkir-docs          │ docs/property-midnight-zkir-design       │ 87b65ea9 │ Design docs only                          │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ …/cabol-comparison-compilation      │ cabol-comparison-compilation             │ 8b12c89e │ Multi-compiler UPLC extraction archive    │
├─────────────────────────────────────┼──────────────────────────────────────────┼──────────┼───────────────────────────────────────────┤
│ /private/tmp/cabol-* (×4)           │ detached                                 │ various  │ Prunable proof probes                     │
└─────────────────────────────────────┴──────────────────────────────────────────┴──────────┴───────────────────────────────────────────┘

7.2 Divergence from master (exact, from primary repo)

┌─────────────────────────────────────────────┬─────────────────┬───────────────┐
│ Branch                                      │ Ahead of master │ Behind master │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ audit/2026-06-17-findings                   │ 1533            │ 0             │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ feature/midnight-zkir-field-vector-index    │ 1710            │ 0             │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ feature/midnight-zkir-integrated-next       │ 1300            │ 0             │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ feature/midnight-zkir-direct-handoff-replay │ 1278            │ 0             │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ cabol-comparison-compilation                │ 21              │ 858           │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ docs/property-midnight-zkir-design          │ 2               │ 103           │
├─────────────────────────────────────────────┼─────────────────┼───────────────┤
│ feature/midnight-zkir-support               │ 1               │ 103           │
└─────────────────────────────────────────────┴─────────────────┴───────────────┘

Critical: master is not the integration tip.
Also critical: audit and Midnight field-vector have diverged from each other (merge-base 87766e09: audit has 329 unique commits, field-vector 506). They are parallel product lines, not FF of one another.

7.3 Parallel workstreams

Stream A — Cardano UPLC product (mature)
  Home: audit/2026-06-17-findings (also present on Midnight trees as base technology)
  parse → CPS → UPLC → maps → LSP → pluc

Stream B — Blaster formal verification (active R&D)
  Home: primary audit worktree
  product-closed 17/24; residual Mode B CEK (ForceFrame / ifBound / …)

Stream C — Midnight / ZKIR (active experimental)
  Home: cabol-midnight-zkir-current / field-vector-index
  adapter v2, certified public boundaries, Rust proof tools
  (do not mix with Stream B in one dirty worktree)

Stream D — Property testing
  Design on docs branch; execution on A + C

Stream E — Cross-language comparison
  Archive worktree; slim residue under comparison/

Operational rule from sessions: keep Blaster residual work and Midnight proof-adapter work on separate worktrees (_build locks + different goals).

───

8. Design choices, invariants, known debt

Choices

1. COBOL surface, UPLC (or Midnight) semantics.
2. Single-arg V3 validators; multi-name LINKAGE is fiction over ScriptContext.
3. CPS as control IR (ACCEPT/REJECT → THalt/TError).
4. Builtins exposed as FUNCTION/CALL → primops → UPLC.
5. Target declared in source (COMPILER-TARGET), not only CLI.
6. Verification DIVISION does not affect UPLC.
7. Name-based UPLC IR until print (sourcemap-friendly).
8. Free vars in CPS/UPLC = compiler bug, not user error.

Debt / caveats

┌───────────────────────┬─────────────────────────────────────────────────────────────────────┐
│ Item                  │ Note                                                                │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ Soft type checker     │ Never blocks compile                                                │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ ChurchEncoded TSelect │ Dead-ish branch still present                                       │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ Pipeline glue         │ Not extracted as library                                            │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ Docs drift            │ Opt levels, some architecture tables                                │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ blaster_gen.ml        │ Monolith; off deploy path                                           │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ pluc private          │ Blocks some CI without access                                       │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ License metadata      │ dune-project says MIT; org default Apache-2.0 — clarify if shipping │
├───────────────────────┼─────────────────────────────────────────────────────────────────────┤
│ Branch name audit/…   │ Historical; tip is far past 2026-06 audit into Blaster Mode B       │
└───────────────────────┴─────────────────────────────────────────────────────────────────────┘

───

9. Critical review of this report

What is solid

• Pipeline shape, module inventory, and CLI call chain verified against live cabol.ml / dune libraries.
• CPS and UPLC public types read from .mli files (post-audit, no TCase/TRecord).
• Second-frontend handoff recommendation (CPS + avoid TSelect + copy 30–50 lines of glue) matches actual dependencies.
• Branch metrics from git rev-list / merge-base supersede qualitative-only topology claims.
• Tooling matrix matches Makefile + USAGE + flake structure.

What to treat carefully

1. Corpus counts in STATE.md (suite pass/fail, example counts) age quickly; re-run make test / make blaster-status for demos.
2. Midnight detail on the primary audit tree is a mid-size src/midnight/; the richest Midnight stack (proof adapter, Rust tools, six certified boundaries) lives on feature/midnight-zkir-field-vector-index — do not assume audit HEAD has the same Midnight surface.
3. Blaster residual status moves daily on audit; 17/24 is snapshot, not a frozen product claim.
4. ARCHITECTURE.md is a good orientation doc but wrong on O0–O2-only and slightly imprecise on where the V3 preamble lives (transform.ml more than transform_context.ml).
5. Subagent claim that “run/batch also post-opt structural validate” was partially true in current sources but DEBT historically noted only compile; if you depend on it, re-read run_command / batch_compile before assuming.
6. No remote survey — there may be private remotes elsewhere; this clone has none.
7. Second frontend is feasible but not productized — friction is real (field_info, common AST package, missing backend library). Expect a small adapter layer, not “link and go.”
8. Performance / cost optimization is instrumented (bench baselines, pluc costs) but not the project’s primary recent focus (formal + Midnight dominate HEAD).

If you only read three things

1. This document’s §5 recipe (CPS substrate).
2. src/cabol.ml compile_command + src/cps/cps_ast.mli + src/uplc/codegen_textual.ml.
3. Branch topology: audit for Cardano/Blaster, field-vector for Midnight, master is lagging.

───

10. Suggested onboarding path for a second-frontend engineer

direnv allow   # or nix develop
make build
make test      # baseline green?
# Read:
#   USAGE.md
#   src/cps/cps_ast.mli
#   src/uplc/uplc_ast.mli
#   src/cabol.ml (compile_command)
#   src/common/plutus_v3.ml
# Spike:
#   hand-build a Cps_ast.program (THalt / TIf / TPrimApp)
#   call optimize → codegen → Uplc_pp
#   pluc-eval a trivial always-accept with mock ScriptContext

Do not start from the Menhir grammar unless you want CABOL itself.
Do not assume Midnight or Blaster come for free with the UPLC substrate.
Do treat CPS as the stable semantic hinge and plan a thin extracted compile_from_cps if this becomes multi-frontend for real.

───

Bottom line

CABOL is a multi-backend OCaml compiler: a rich COBOL-like frontend lowers to either (1) a well-developed CPS → UPLC Cardano path with optimizers, sourcemaps, LSP, pluc integration, and formal Blaster scaffolding, or (2) a CABOL-AST-native Midnight path. For a separate language, the reusable core is cabol.cps + cabol.uplc, not the parser or AST. The repository currently runs two active HEADs (Blaster residual on audit/…, Midnight proofs on field-vector-index) far ahead of a stale master; pick the workstream that matches your goals before deep work.