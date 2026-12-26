# CABOL Implementation State

> **Living snapshot — 2026-08-22 re-trim (DEBT AUDIT-M2 relapse fixed).**
> This file carries the feature/status matrix, the corpus/suite snapshot,
> conventions, and recently-shipped highlights only. It had regrown to
> ~10,000 lines of dated Blaster/Midnight narrative since the 2026-06-17
> AUDIT-M2 trim; that narrative duplicates `git log` and buries the status,
> so it was removed again. For per-commit detail use `git log` and the
> `lode/SESSION-*.md` handoff docs; `lode/ROADMAP.md` tracks deferred work;
> `lode/GAPS.md` / `lode/DEBT.md` track open items; family readiness lives
> in `lode/language-family/LANGUAGE-READINESS.md`.

## v0.9.3 — round-4 remediation release (2026-12-26)

- **Lanes A–D + ctf-05 (`f66778459`..`4b8e96f74`):** Lane A SPADA
  `Erase_proven` hardening R1-A1..A8 (bound swap, no vacuous-proof
  erasure, binder capture, field-path invalidation, opaque-decode
  checks, differential fuzzer); Lane B uplC v2 typed-folding R1-B1..B7
  + Quake III / Descent I milestones (GAP-07..09, D2 #16/#17/#18);
  Lane C Midnight R1-C1..C4 (Noop preflight, upstream v3 IrType
  vocabulary, ruling-2A inventory, OCCURS deferral) + R2/R3
  Midnight/CIP-57/CIP-171; Lane D Obj-uplC R1-D1..D6 + R2
  LSP/DAP/CardaLog/Karda/tooling + R3 hygiene. Plus the new
  direct-to-UPLC `uplcxx` C++17 compiler (Red Alert `ra_gap_01..23`,
  OpenTTD tiers bit-identical on uplcrane) and `ctf-05` Option A
  `OCCURS 2` (below).
- **ctf-05 `OCCURS 2` [ada, NFT] safety proof:** fresh 24/24 safety
  falsification (standard axioms only) with `pluc`/`Eval_reference`
  `[ada, NFT]` replay pinned in `blaster_theorem_occurs`; fixed
  safety 7/7; generator identity 24/24 (ctf-05 pin only). The
  universal-proof attempt timed out at 3600 s and the row remains
  open — shipped Blaster product closure stays **15/24**, unchanged.
- **Tooling/packaging at `0.9.3`:** VS Code extension `0.9.3`,
  Homebrew formula `0.9.3`, release tarball
  `cabol-0.9.3-<os>-<arch>.tar.gz`, nix `cabol`/`cabol-static`
  `0.9.3`, and every CLI `--version` banner + LSP server version and
  the CIP-171 `cabol-0.9.3` compiler version bumped to `0.9.3`. The
  browser WASM bundle was rebuilt for verification
  (`_build/default/src/wasm/cabol_browser_worker.bc.js` via
  `nix develop .#wasm -c dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js`;
  `src/wasm/test_worker.mjs` PASS), and `verify_site.py` reports
  `122/122` PASS (exact count observed with the bundle built).
- **v0.9.3 fold-in fixes (R1-D2/R1-D3):** GNU/BSD `stat` detection in
  `src/wasm/crypto_wasm/build.sh` (`emcache_dir_uid` never concatenates
  GNU `--file-system` output with the uid; pinned by
  `test_emcache_stat.sh` mocking both flavours); `frontend_cli`
  compile failures preserve the `Direct_lifecycle` error code/detail
  (no bare generic `ENVIRONMENT`) and carry collected diagnostics in
  JSON `warnings` on the error branch; `test_product_sigalrm`
  exercises a real `--timeout 1` SIGALRM deadline, the post-commit
  publication seam, and the preserved-detail negative case;
  `blaster_theorem_occurs` ctf-05 `pluc` parity is skip-if-absent
  outside nix (`Eval_reference` runs unconditionally).

## v0.9.2 — round-3 remediation release (2026-12-26)

- **Seven merged lanes (`9c966cfd8`..`57f55d7d8`):** Lane C uplC
  v2/legacy (`test_uplc_c_v2_entry` 7/7); Lane B SPADA R1-4
  `Erase_proven` state-machine redesign (eliminating all 7
  accept-divergences + corpus differential harness) and 13 SPADA R2
  P1 fixes; Lane A R1-2/R1-3 Midnight OCCURS killed/unknown join +
  `SEARCH` snapshot/merge + exact `ADD`/`SUBTRACT`/`PERFORM` folding,
  R1-5 Obj-uplC, R1-6 AdaBasic, R1-7 small fixes, R3 hygiene; Lane D
  R2 Shared/CPS, CardaLog checker, PasCard, PIC, DAP, Browser WASM,
  tooling; Lane R1-1 `EMapFold` forward ledger-map order (owner
  ruling 1A, `-25.8%` Flat / `-24.5%` CPU / `-28.7%` Mem on 3-entry
  fold, `blaster_theorem_occurs` green); Lane F LSP R2 (full UTF-16,
  verbatim client versions, stale-symbol clearing, string JSON-RPC
  IDs), Makefile exit codes, CardaLog lowering end-to-end; Lane E
  Midnight R2, owner ruling 2A (binding draft `blocked` refusal) +
  2B backlog, PIC, Karda membership fusion.
- **Tooling/packaging at `0.9.2`:** VS Code extension `0.9.2`,
  Homebrew formula `0.9.2`, release tarball
  `cabol-0.9.2-<os>-<arch>.tar.gz`, nix `cabol`/`cabol-static`
  `0.9.2`, browser WASM bundle rebuilt
  (`_build/default/src/wasm/cabol_browser_worker.bc.js`, untracked
  build output — rebuild via `make verify-site` or
  `nix develop .#wasm -c dune build --profile=browser -j 1 src/wasm/cabol_browser_worker.bc.js`),
  and every CLI `--version` banner + LSP server version bumped to
  `0.9.2`. Blaster generator identity `24/24` byte-for-byte;
  `verify_site.py` `122/122` PASS (verified with the bundle built;
  correcting the stale `118/118` miscount).

## v0.9.1 — correctness release: Waves 1A–5B review fixes (2026-12-25)

- **Shared UPLC/Cardano IR/PIC P0s (Wave 1A, `df80e26f9`):** compact-printer
  paren, case-case fusion, `EMapFold` order, `MkNilPairData` map, and PIC
  widths fixed in the single `compile_from_cps` lowering path.
- **Midnight IR/ZKIR/transcript P0s + 2A/3A (Waves 1B–2A/3A):** branch
  snapshot/merge, exact folding, VALUE versioning, `Bytes<32>`
  canonicalization, Noop encoding, and the eight duplicated Midnight
  bounded-vector routes with privacy const widths; SPADA `Erase_proven`
  soundness closed (nine Wave 2 P0s).
- **Core & frontier frontend P0s + 1A/4A/5A (Waves 4A/4B):** core-six P0s
  with owner decisions 1A/4A/5A, then frontier P0s across LinAda, uplC,
  Obj-uplC, Forthano (incl. the Midnight map-read operand-order restore,
  `5aaa4f610`), and AdaTalk.
- **Browser/WASM + tooling P1s (Waves 5A/5B):** WASM `unchecked` handling
  with scratch/worker guards; ZKIR replay/executor, LSP/DAP, Blaster,
  Makefile, and corpus gate fixes.
- **Tooling/packaging at `0.9.1`:** VS Code extension `0.9.1`, Homebrew
  formula `0.9.1`, release tarball `cabol-0.9.1-<os>-<arch>.tar.gz`,
  browser WASM bundle rebuilt, and every CLI `--version` banner bumped to
  `0.9.1` (per-language `language_version` spec strings unchanged).
  Blaster generator identity stays `24/24` byte-for-byte; shipped safety
  status remains `15/24` closed.

## v0.9.0 — 7-Language Polyglot Hydra DOOM + native `uplcc` PureDOOM (2026-12-19)

- **Merged M3 Hydra DOOM suite** (`examples/hydra_doom/`, `test/hydra_doom/`):
  CABOL escrow settlement, PasCard match lobby, AdaBasic match
  orchestrator, CardaLog referee anti-cheat, Karda telemetry forensics,
  CardaQL treasury auditor, and uplC tic-batch codec over one match.
- **Native `uplcc` PureDOOM (`uplcrane-v2`):** tag-127 substrate + 31
  extended builtins; `--cpp` bridge with `-D`/`-I` compiles `PureDOOM.h`
  in `1.24 s` to a `1,814,141 B` `.flat`. Single-player `DEMO1` runs
  `171.86 FPS` (2,000 tics) and `270.45 FPS` (10,000-tic soak),
  bit-identical to `clang -O2`, at `-249.6 MiB` RSS delta; the clang
  differential suite is `50/50` plus 6 extras and `--cpp` cases.
- **2-player native Hydra DOOM proof (6300 tics, 2026-12-19):**
  `212.92 / 212.10 FPS` per player (wall `64.26 s`), checkpoints
  `180/180` snapshots confirmed with `0` desyncs, live CardaLog
  `forwardmove=127` tamper `REJECTED`, live CABOL / CardaQL / PasCard
  L1 settlement `ACCEPT` (plus uplC tic-batch live `ACCEPT`), and the
  off-chain uplcrane module session (uplC + Karda telemetry + AdaBasic
  orchestrator). Verdict: `M4 GATE: PASS`.
- **Tooling/packaging at `0.9.0`:** VS Code extension `0.9.0`, Homebrew
  formula `0.9.0`, release tarball `cabol-0.9.0-<os>-<arch>.tar.gz`
  (8 binaries). Blaster generator identity stays `24/24`
  byte-for-byte; shipped safety status remains `15/24` closed.

## v0.8.0 — unified seven-language family (2026-12-19)

- **Seven languages, one substrate:** CABOL (`.cabol`), PasCard
  (`.pascard`), AdaBasic (`.abas`), CardaLog (`.clog`), Karda
  (`.karda`), CardaQL (`.upql`), and uplC (`.upc`, language id
  `uplc-c`) all lower through the shared `cabol.kernel` +
  `compile_from_cps` substrate to UPLC with `uplc.map`. SQL syntax
  exists only in CardaQL; every other frontend keeps its historical
  lineage (uplC is ISO C99/C11 with `[[plutus::validator(...)]]`
  attributes and `#pragma` directives).
- **uplcrane native-JIT C FFI target:** `--target uplcrane-v1` /
  `uplcrane-v1-ext` (and `--flat`) lower `extern "lib"` declarations
  and memory intrinsics through the shared `Foreign_ffi` /
  `Ffi_program` substrate on FFI builtin tags `101..126`. Live
  end-to-end suites execute on the uplcrane companion binary across
  all six FFI-capable languages including uplC
  (`test/backend/test_uplcrane_live.ml`,
  `test/backend/test_cross_family_ffi.ml`,
  `test/uplc_c/test_uplc_c_uplcrane.ml`), covering `FuncKind::Loop`
  recognition at `-O3` and `-O0` vs `-O3` agreement. Cardano targets
  reject externs/intrinsics with `FFI-E4001`; live tests key off
  `UPLCRANE_BIN` and skip when it is unset.
- **Shared tooling at seven languages:** LSP (`uplc-c` frontend kind
  with C99/C11 keywords/builtins, `//`/`/* */` comments, string
  semantic tokens, folding, diagnostics via `Uplc_c.check_source`),
  DAP (`.upc` dispatch in `dap_compile`, full transcript entry),
  browser worker (compile/check/eval/test/dapStep for `uplc-c`,
  `#pragma test` inline tests), VS Code extension `0.8.0` (`.upc`
  language/grammar/configuration, DAP + breakpoints + menu
  when-clauses for all seven), and release packaging with eight
  binaries (`cabol pascard adabasic cardalog karda cardaql uplcc
  cabol-dap`, tarball `cabol-0.8.0-<os>-<arch>.tar.gz`).
- **Blaster:** generator identity stays `24/24` byte-for-byte against
  the closed-world corpus; the shipped safety status remains
  `15/24` closed. No proof obligations changed by the tooling
  integration.

## v0.8.0 Wave 1C — CardaQL SQL frontend (2026-12-19)

- `cardaql` / `.upql` implements the dedicated SQL dialect over the shared
  `Cardano_ir` → CPS → UPLC path, with located diagnostics and source maps.
  The charter permits SQL only in CardaQL; the retired CardaSQL backlog is
  preserved in Git history.
- All six Plutus V3 purposes expose read-only ledger relations. Structural
  folds preserve list multiplicity, asset joins retain parent UTXO identity,
  and nullable fields use guarded projections. CTE scope, scalar cardinality,
  variant matching, and aggregate defaults have runtime regression coverage.
- The four CardaQL shootout contracts use the existing 62 transaction vectors
  unchanged. Checked and unchecked artifacts agree with their expected
  verdicts under both `pluc` and `Eval_reference`; vesting also runs O0–O3.
  `sell_nft.upql` separately checks payment, hash attribution, NFT delivery,
  and input uniqueness. This is functional parity evidence, not a performance
  result or completed formal proof.
- Uniform CLI includes `compile`, `check`, `run`/`eval`, `cost`, `test`,
  `blaster`, and `version`. SQL-comment tests use the shared runner. Blaster
  emits separately compiled invariant predicates and acceptance implications;
  its manifest explicitly records `emitted-not-proved`.
- Passing gates: `nix develop -c dune build -j 1 @install`,
  `nix develop -c dune runtest -j 1 test/cardaql/` (41 tests), and
  `nix develop -c dune runtest -j 1 test/testing/` (34 tests).
  See USAGE for commands and examples. Lean proof execution is not part of
  this frontend qualification.

## v0.8.0 Wave 2 — uplC frontend (2026-12-19)

- `uplcc` / `.upc`: C preprocessing and located AST → type checking and SSA
  statement lowering → shared `Cardano_ir` → `compile_from_cps`. Includes
  records, nested tagged unions, const views, static helpers, bounded loops,
  six V3 purposes, C99 quotient/remainder, unsigned/bytes bitwise operations,
  interval fences, source maps, and `-O0` through `-O3` / `--unchecked`.
- CLI: `compile`, `check`, `run`/`eval`, `cost`, `test`, `blaster`, `version`.
  Uplcrane targets lower `int main(void)` through the shared
  `Foreign_ffi`/`Ffi_program` substrate (externs, struct-by-value
  returns, memory intrinsics; live-verified in `test/uplc_c/`).
  On Cardano externs fail with
  `FFI-E4001`. Blaster emits safety-proof projects; proof execution is not
  claimed by this wave. Syntax and representation rules are in `USAGE.md`.
- Verification: all 62 canonical shootout vectors, checked and unchecked,
  agree with their expected verdicts under both `pluc` and `Eval_reference`.
  The 39 serial uplC tests also cover six-purpose dispatch/ScriptInfo,
  arithmetic, scope, tag guards, preprocessing, diagnostics, and CLI routes.
  `nix develop -c dune build -j 1 @install`,
  `nix develop -c dune runtest -j 1 test/uplc_c/`, and the 34 existing shared
  testing cases (`dune runtest -j 1 test/testing/`) pass. The 190 existing
  family CLI cases also pass (`dune exec -j 1 ./test/test_uniform_cli.exe
  -- -runner sequential`).
- The shared CLI's explicit `--datum` fixture now uses canonical Plutus
  `Just=0` / `Nothing=1` tags, fixing its previously reversed encoding.

## v0.7.0 exact Plutus V3 ExBudget — DAP + browser cost parity with `pluc` (2026-12-18)

- **New module** `src/backend/plutus_v3_cost_model.{ml,mli}` (in
  `cabol.backend`): Cardano-exact Plutus V3 (Conway/Chang + PV11)
  pricing pinned to the 350-int `PlutusV3` array in
  `comparison/v3-bench/protocol-parameters.json` (same derivation as
  `scripts/cost/costmodel.py`). Exact CEK steps (startup 100/100;
  16,000/100 per entered node), exact per-builtin @(cpu, mem)@ for
  all 101 pinned builtins, and exact machine sizes (`Integer` limbs,
  `ByteString` words, `String` units, `Data` 4+content with
  CBOR-magnitude integer atoms, `unValueData` node count,
  `lookupCoin` ValueMaxDepth, BLS G1/G2/MlResult encodings). All
  arithmetic is saturating `Int64.t`, so native and js_of_ocaml
  browser builds agree (no 32-bit `int` overflow). Size roles beyond
  the Python table were probed asymmetrically against
  `pluc --costs-stdout`: `writeBits` (bytestring words + index-list
  length), verification builtins (message words), Chang unary hashes,
  and `expModInteger` — whose base-limbs > modulus-limbs case carries
  pluc's extra half-charge (`py + py/2`, fitted over a 75-point grid).
- **`Dap_engine` charges exact costs:** startup + per-CEK-step +
  per-saturation builtin pricing; `budget.{cpu,mem,delta_cpu,
  delta_mem}` are `Int64.t`, `steps` counts entered CEK nodes,
  breakpoints/stepping semantics unchanged. Failures accrue to the
  failing transition; pluc prints no cost line for failing runs, so
  error-case budgets are recorded but not cross-compared.
- **Browser worker** (`src/wasm/cabol_browser_core.ml`): `eval` and
  `dapStep` return the exact @(cpu, mem)@ as Yojson `` `Intlit ``
  literals (exact JSON numbers in JS at any magnitude; `steps` and
  every other field unchanged).
- **Differential cost parity (0-delta):** `test_uplc_eval_diff_fuzz`
  now asserts exact @(cpu, mem)@ equality between `Dap_engine` and
  `pluc --costs-stdout` on every value-agreeing terminating case in
  both the targeted battery (381 cases: 257 cost-checked exact,
  124 failing cases with no pluc cost line, 0 failures) and the
  seeded random generator. One `pluc` run per case now yields both
  the value key and the cost (first stdout line + cost line).
- **Contract calibration:** the real `comparison/v3-bench` CABOL
  contracts run through both engines on the bench ScriptContext
  vectors (62 vectors: accepting vectors must match @(cpu, mem)@
  exactly, rejecting vectors must agree on verdict):

  | contract | accept vectors wire-checked @(cpu, mem)@ (examples) |
  | --- | --- |
  | vesting (3 accept / 6 reject) | V1 = (33509139, 140440) |
  | escrow (4 accept / 9 reject) | E1 = (38099479, 162291) |
  | minting (2 accept / 8 reject) | M1 = (22159369, 99565) |
  | auction (5 accept / 25 reject) | A1 = (132159032, 571758) |

  All 14 accepting vectors match pluc with delta 0; all 48 rejecting
  vectors agree on rejection (pluc prints no cost line there).

## v0.7.0 Wave 2B — Midnight live ZK prover + release packaging (2026-12-18)

- **Part 1 — live generic ZK proving enrolled** (`comparison/midnight-bench/shootout.rs`):
  93/93 executed parity checks across `01-counter`, `02-witness-auth`,
  `03-map-vault`, `04-shielded-escrow` × 5 languages — 46 verified accepts
  with real 2,933/4,501-byte proofs and 47 sound refusals, against live
  `compactc 0.31.1`; `minocrab`/`damp`/`moriarty` honestly unavailable.
- **Part 2 — release packaging automation**:
  `make package-release` / `package-release-check`
  (`scripts/package_release.sh`) build the portable static `.#cabol-static`
  binaries into `dist/cabol-0.7.0-<os>-<arch>.tar.gz` + `SHA256SUMS.txt`
  (gitignored `dist/`), verify Darwin `/usr/lib`-only / Linux fully-static
  linkage, and `--check` extracts clean and runs every binary's version.
  `make package-vscode` (`scripts/verify_vscode_ext.py`) validates the
  VS Code extension at `0.7.0` (5 languages, Midnight views/commands,
  LSP/DAP, `tsc --noEmit`) and packages a `.vsix` into `dist/`.
  `packaging/homebrew/cabol.rb` is the Homebrew formula template
  (version `0.7.0`, Apache-2.0; per-platform url/sha256 placeholders filled
  from `SHA256SUMS.txt` at publish time).


## v0.7.0 Blaster 5-language safety + fixed contracts, and stealth deploy (2026-12-18)

- **120/120 5-language Invariant0 safety-invariant falsifications**
  (24 contracts x 5 languages) verified on real `pluc` +
  `Eval_reference` (`lode/BLASTER_FAMILY_SAFETY_STATUS.{json,md}`,
  `scripts/verify_blaster_family_safety.py`), plus **7 repaired
  Invariant0 contracts** with universal Lean `safety_holds` QED proofs
  and `pluc` exploit-rejection receipts
  (`lode/BLASTER_FIXED_SAFETY_STATUS.{json,md}`,
  `scripts/verify_blaster_fixed_safety.py`); Makefile targets
  `test-blaster-safety-decoders` / `test-blaster-fixed-vesting`.
- **Cloudflare Workers stealth deploy scaffold** (`site/deploy/`):
  Basic Auth for `cabol.dev` and `turbo.cabol.dev`, verified by
  `site/deploy/test_worker_auth.mjs`.

## v0.6.0 master integration — 24/24 Safety Falsification + Hardened cabol.dev (2026-12-18)

- **24/24 Blaster safety-invariant falsifications** (10 CTF + 14 Bank):
  each defective contract's intended safety invariant
  (`∀ ctx, Accepts(ctx) → Safe(ctx)`) is falsified in Lean 4 by a concrete
  counterexample transaction (`Accepts(ctx*) ∧ ¬Safe(ctx*)`), using only the
  standard axioms (`Classical.choice`, `Quot.sound`, `propext`), and replayed
  on Haskell `pluc` + `Eval_reference`. Receipts under
  `test/blaster_safety/receipts/`; summary in
  `lode/BLASTER_SAFETY_STATUS.{json,md}` (`scripts/verify_blaster_safety.py
  --summary` reports `24/24 falsified`).
- **15/24 universal product closures** (`make test-blaster-status`,
  `lode/BLASTER_STATUS.json`): distinct from the safety lane above — a
  falsification proves a contract defect, a product closure proves the
  universal obligation.
- **120 5-language Invariant0 contracts** (24 × 5 languages: CABOL, PasCard,
  AdaBasic, CardaLog, Karda).
- **Hardened `site/`** (`cabol.dev`): strict CSP with SHA-256-pinned inline
  scripts, verified by `scripts/verify_site.py`; the Blaster section keeps
  `data-blaster-closed` at `15/24` and highlights the `24/24` safety
  falsifications alongside `120/120` Invariant0 contracts.
- Midnight 9-language shootout (`compactc 0.31.1` live + Moriarty and other
  reference cells), differential UPLC fuzz (0 failures, 7 evaluator fixes),
  and standalone `cabol_crypto.wasm` ship with this integration.

## Current Blaster qualification (2026-12-18)

The registry records **15/24 product-closed** at clean proof revision
`a83ba3f52` (9 direct proofs and 6 refinements). All were rebuilt and resealed
under the cache-safe runner, with only the three standard Lean axioms.
The approved twin-bank and lending bounds have inhabited-domain controls;
twin-bank remains fuel-blocked and lending's product attempt is inconclusive.
Nine rows remain open. Fresh-checkout status, fast and 24/24 identity gates
passed at `05ebb984b`. See `lode/BLASTER_NEXT.md` for evidence and limits.

## v0.6.0 Final Integration (2026-12-18)

- Astra's v0.6.0 Blaster milestone `9a2205d06` merged `--no-ff -S` into
  `feat/v0.6.0-midnight-family` (merge `2e5220499`); auto-merge was clean
  (`Makefile`, `USAGE.md` combined without conflicts). All sealed Blaster
  evidence preserved verbatim (`test/blaster_evidence/` incl.
  `campaign-v03`, `lode/BLASTER_STATUS.{json,md}`, `lode/BLASTER_NEXT.md`,
  `lode/blaster/ledger.json`, `test/blaster_generator_identity.sha256`).
- **15/24** verified Lean 4 Blaster product closures (supersedes the
  pre-`9a2205d06` 7/24 recorded-registry note below): 480/480 generator
  tests (`test_blaster_theorem.exe`), 24/24 generator-identity checks.
- **120** 5-language Invariant0 contracts: 24 CABOL fixtures ×
  PasCard + AdaBasic + CardaLog + Karda transcriptions
  (`test/blaster_family/invariant0/` = 96 family + 24 CABOL), with full
  `Eval_reference`/`pluc` parity suites (120 + 48 cases). Astra's fixture
  qualifications (`bank_05/07/08/10`, `ctf_03` OCCURS/linkage widenings)
  aligned honestly in the family suites: `bank-10` divergence special
  case removed (full parity now), `ctf-03` vectors carry the treasury
  spending input + forged multisig companion its OCCURS 2 linkage
  requires. No assertion weakened.
- Full 5-language Midnight CLI/LSP/VSCode plus exec-IR copy elimination
  and the 9-language Midnight shootout (live `compactc 0.31.1` + Moriarty
  enrolled) retained from the merged v0.6.0 lanes.
- Differential UPLC evaluator fuzz suite (`test_uplc_eval_diff_fuzz.exe`,
  0 failures) and its 7 evaluator fixes vs `pluc`/`aiken` retained.
- Standalone `cabol_crypto.wasm` via `Crypto_provider` (browser +
  native seam, 69 browser PV11 crypto cases) retained.
- Release gate: serial `-j 1` integrated run recorded in
  `v06_final_gate_report.md` (coordinator scratch): `dune build @install`,
  `test-blaster-status`, Blaster theorem/status/identity checks, full
  `blaster_family`/`dap`/`lsp`/Midnight runtest set, uniform CLI,
  UPLC diff fuzz, wasm browser worker, shootout self-tests, and
  `.#cabol-static` linkage inspection. Local signed commits only; no
  tag, no push, no `master` fast-forward.

## Invariant0: all 24 Blaster contracts in PasCard + AdaBasic (2026-12-17)

- All 24 CABOL Invariant0 fixtures (`ctf-01`..`ctf-10`, `bank-00`..`bank-13`)
  transcribed into authentic PasCard (`.pascard`) and AdaBasic (`.abas`):
  `test/blaster_family/invariant0/{pascard,adabasic}/` (48 files), each with
  its family theorem annotation (`theorem ... for spending|minting` /
  `THEOREM ... END THEOREM`) stating the CABOL defect scenario and a body
  checking only what the CABOL procedure checks.
- `Blaster_family` english surface extended compositionally (no per-contract
  recognizers): function-call operands, parenthesized arithmetic,
  `field of group of datum|redeemer` chains, constr-tag predicates (record
  and data-field), `current spending utxo is input <n>`, `function <call> is
  true|false`, indexed `input/output <n> at script|address` with lovelace /
  datum-field / asset suffixes, plural `with lovelace at least ... count`,
  `with datum field ... count`, `with datum from datum replacing ... count`,
  `containing asset ... total quantity|count`, `... contain ... count`, and
  `mint containing asset (current policy|current_policy_id) ...`. Field-kind
  inference in `referenced_fields` now propagates bytes contexts through
  nested calls (serialise/verify/blake/length/data-access) and records
  datum-from replacement fields. CABOL Blaster generation unchanged
  (`test_blaster_theorem.exe` green).
- Suite `test/blaster_family/test_invariant0_pascard_adabasic.ml` (120 tests):
  per contract and language — annotation strips to byte-identical UPLC,
  compiles at `-O1` and `-O3`, theorem surface non-empty with expected
  purpose, real `<lang> blaster` CLI emits a complete Lean project
  (lakefile, manifest, `CabolBlaster/*.lean`, uplc/flat/cbor artifacts);
  plus `Eval_reference` value parity (CABOL = PasCard = AdaBasic) on
  legitimate / defect-accept / invalid-reject `ScriptContext` vectors.
  (Historical note, superseded at v0.6.0 final integration: `bank-10`'s
  CABOL linkage then capped inputs/outputs at `OCCURS 0 TO 2`, forcing a
  documented linkage-bound divergence special case. Astra's fixture
  widening to `OCCURS 0 TO 3` removed it — full parity now; see the
  v0.6.0 Final Integration section above.) Several vectors use
  lovelace-0 token outputs / script-address borrowers to stay inside
  CABOL bounded-fold and OCCURS limits (body semantics unchanged).
- Bounded Lean 4 smoke (`run_lake_timeout.sh`, 300s windows, `/tmp` projects):
  PasCard `ctf-02-vesting` `CabolBlaster.Spec` + `Obligations` completed
  (302 jobs, exit 0; cold first window reached 247/302 inside the Blaster
  library build, second window finished). AdaBasic `ctf-02-vesting`
  `Spec` + `Obligations` completed in one window (302 jobs, exit 0).
  `CabolBlaster.Theorems` for PasCard `ctf-02` did not finish within two
  consecutive 300s windows (window 1 reached 303/305 jobs; window 2
  replayed to 212/305 and timed out during the remaining elaboration,
  no `Theorems.olean`) — recorded honestly, not a pass. Additional contract
  PasCard `ctf-01-sell-nft` `Spec` + `Obligations` completed (302 jobs,
  exit 0, second 300s window; first reached 246/302, exit 124). Gate
  details in the lane report.

## v0.6.0 integrated Lane A + Lane C: Midnight shootout refresh (2026-12-17)

- Lane C `1244c8c08` (Moriarty 9th shootout language) merged `--no-ff -S`
  onto Lane A `920a3a906`; zero overlapping files, clean merge.
- Shootout re-run (`--runs 3`, fresh `_build` binaries): parity 25/25
  executed passed (75 not executed), unchanged. Exec-IR copy elimination
  shows in the 20 ours-language cells: wires 975→815, steps 677→517
  (−160 each), bundle bytes −135,081. `docs/midnight-shootout.html`
  regenerated (generator self-test OK, embedded JS `node --check` OK).
- Tools live in this run: 5 compilers, `zkir` 2.1.0 (nix midnight-tools
  store path), `compactc` 0.31.1 (`.scratch/midnight-tools/compactc/compactc`,
  all 4 Compact workloads live `compiled_bundle`), and `cabol-midnight-proof-adapter`
  (built `--release` locally; `cargo test` 133+2 OK after re-enrolling exec
  digests to the blessed post-optimization goldens — `920a3a906` had left them
  stale). Reference-only/unavailable here: `damp`, `minocrab`, `moriarty` (no
  runnable CLI). Adapter probe still `request-boundary-unsupported` for shootout
  circuits; proving stays boundary-only, no live proof claim added.
- Gate (serial `-j 1`): `git diff --check` 0; `dune build -j 2 @install` 0;
  uniform CLI 190/190 OK; `test/lsp/` 0; midnight family/product/map
  suites 0; ZKIR v3 ledger v9 45 OK; `test_midnight -runner sequential`
  timed out at 600s (157 progress chars, no FAIL observed); static
  `.#cabol-static` binaries link only `libSystem`.

## v0.6.0 Lane A Part 2: 5-language Midnight LSP/VS Code + exec-IR optimization (2026-12-17)

- LSP (`src/lsp/`): `cabol.compileToMidnight` now dispatches all five
  languages. CABOL keeps its byte-for-byte route; PasCard/AdaBasic/
  CardaLog/Karda Midnight sources are admitted through their own
  family checker in `Frontend_cli` order (bounded-vector →
  MapPrivacy composition → Map → Privacy → Checked) via
  `Frontend_adapter.prepare_midnight` + `Product_service`, rendered by
  the shared `midnight_ok_of_ir`, so the preview JSON schema (backend
  mode/policy, Compact, Midnight IR/ABI, preview summary with
  backendReadiness/proof-adapter status, proof plan, all `directZkir*`,
  diagnostics) is identical across languages. No-claim and
  checker-failure sources return `Midnight_diagnostics_error` with
  located spans in the CABOL error envelope. Live diagnostics route
  claimed Midnight sources through the Midnight checkers, and the
  server emits the `"$(zap) Show generated Midnight"` code lens for
  sibling Midnight documents (UPLC lens otherwise).
- VS Code: `showGeneratedMidnight`/`showGeneratedMidnightArtifact`
  when-clauses cover all five languages in editor/title and palette;
  `midnightView.ts` uses the shared `SOURCE_LANGUAGE_IDS` pattern
  (active editor, refresh-on-save, close cleanup, hover
  `sourceLanguage`, `sourceToMidnightSync`).
- Optimization (measured before/after, 34 measured cells):
  reference-copy elimination in `Exec_ir_emit` — wires 1386→1149,
  steps 983→746, exec bytes 641807→563307 (−12.2%), Compact unchanged.
  Three exec goldens regenerated; map-admission mutation tests and
  the vector-boundary shape test adapted to the optimized binding
  (same refusal/binding intent). Official direct-ZKIR bytes unchanged.
- Tests: Midnight parity suites added in `test_sibling_lsp.ml`
  (claims, diagnostics, code lens, full preview schema, structured
  errors, VS Code wiring), `test_compile_helper.ml` (PasCard dispatch
  + error envelopes), and `test_vscode_extension.ml` (wiring check).
  Gate: full `midnight_family`/`midnight_product`/map/LSP/unit/per-language
  runtest exit 0; uniform CLI 190 OK; ZKIR v3 ledger v9 45 OK;
  `test_midnight` parallel run 790 tests (1 package-golden failure,
  since blessed and re-verified) with the required sequential
  `-runner sequential` invocation timing out at 900s with no failures
  observed in the tests it reached; static binaries link only
  `libSystem`. Host `cargo` is unavailable (not in PATH or the nix
  devshell), so the Rust proof-adapter suite could not run here.

## v0.6.0 Lane A Part 1: uniform 5-language Midnight CLI (2026-12-17)

- Uniform `<lang> midnight [FLAGS] FILE` across `cabol`, `pascard`,
  `adabasic`, `cardalog`, and `karda`: shared grammar in
  `src/midnight_product_cli.{ml,mli}` (`parse_midnight_direct`), executed by
  `Frontend_cli`/`Frontend_bundle` for the four family frontends and by
  `Midnight_product_commands.midnight_direct` for CABOL. Direct form takes a
  bundle directory (offline check / `--abi` / `--prove`) or a source file
  (admit + lower; `--format compact|zkir|abi|json` artifact emission,
  `--format bundle|all`/`compile`/`--prove` bundle compile through the
  pinned ZKIR toolchain). Existing `cabol compile --target
  MIDNIGHT-ZKIR-V1`, `cabol check|deploy|contract|transaction`,
  `<lang> check|compile` Midnight auto-detection, and `<lang> midnight
  check|compile` forms are preserved. Also fixed: explicit `midnight`
  routing in `pascard`/`adabasic`/`karda` mains (previously usage-only) and
  Karda's auto-detection missing map/privacy composition claims.
- Parity: lowering was already shared (`src/midnight/` + `Product_service`);
  all boolean/privacy/map/composition fixtures admit in their own lineage
  syntax (map cases behind the pre-existing `CABOL_MIDNIGHT_MAP_READS=1`
  opt-in, uniformly). No SQL/C drift, no closed-world recognizers added.
- Tests: `test/test_uniform_cli.ml` midnight + midnight-bundle groups
  (190 tests OK: direct/check formats and flags before/after `FILE` on all
  five binaries; bundle compile with the lifecycle-style fake ZKIR tool and
  `--prove` through a stub bridge runner, plus honest `ENVIRONMENT`
  failures without profile/runner) and direct-grammar tests in
  `test/midnight_family/frontend_cli/`. Real `cabol-midnight-proof-adapter`
  (Rust) has no cargo/`compactc` inside `nix develop`; host-toolchain
  `cargo test --locked` result is recorded in the Part 1 report.

## v0.5.0 Integrated Tree (2026-12-17)

- Lane C (`dacfbfbb4`, wasm-proptest) merged with the Lane A2 uniform
  `<lang> blaster` CLI preserved: all five binaries now expose both
  `<lang> blaster [FLAGS] FILE -o OUT_DIR` and `<lang> test FILE`
  (`src/testing/`, `src/cli_args.*`), plus the browser worker bundle
  (`src/wasm/`, `devShells.wasm`). `test/test_uniform_cli.ml` covers
  both subcommands (flags before/after `FILE`) across all five CLIs.
- Lane B (`b8775ef8a`, v04-blaster-v03-repair) merged preserving
  Astra's Blaster evidence verbatim (`lode/BLASTER_STATUS.{json,md}`,
  `lode/BLASTER_NEXT.md`, `lode/blaster/ledger.json`,
  `test/blaster_evidence/`, `scripts/blaster_prep_cek.patch`,
  `test/blaster_generator_identity.sha256`): **7/24 product-closed** at
  that time — superseded by Astra's `9a2205d06` milestone at v0.6.0
  final integration, which sealed **15/24** product closures (see the
  v0.6.0 Final Integration section above). Honest provenance note: those
  receipts are campaign-v03 records from 2026-12-16, pinned before
  `77643d8f9` (the checked `-O3` tightening); they were not re-sealed
  against the integrated tree, so freshness/provenance checks may report
  a commit delta. No receipt or hash was rewritten.
- `cabol_blaster` carries both module sets after the merge: the Lane A2
  family substrate (`blaster_family`) and Lane B internals
  (`blaster_indexed_scan_internal`, `blaster_output_proof_internal`,
  `blaster_signed_scan_internal`, `blaster_theorem_internal`).

## v0.5.0 Lane A2: 5-Language Blaster Surface (2026-12-17)

- Added shared Blaster family substrate `src/blaster_family.{ml,mli}` inside `cabol.blaster` and uniform `<lang> blaster [FLAGS] FILE -o OUT_DIR` across `cabol`, `pascard`, `adabasic`, `cardalog`, and `karda` (`25f8a26e2`), keeping existing CABOL Blaster generator modules unchanged and preserving 100% byte-identical UPLC when compiling contracts with stripped authentic-lineage theorem specs.
- Added the 5-language pilot suite in `test/blaster_family/` (`vesting_accept` and `vesting_defect` across all 5 languages) alongside `test/unit/test_blaster_family.ml` and documented CLI flags and theorem surfaces in `USAGE.md`.
- Verified `git diff --check`, `nix develop -c dune build -j 2 @install`, `test/blaster_family/`, `test/pascard/`, `test/adabasic/`, `test/cardalog/`, `test/karda/`, `test/unit/` (`75` OK), `test/test_uniform_cli.exe`, `test/test_blaster_theorem.exe` (`479` OK), `test/blaster_theorem_{occurs,keywords,partial}.exe` (`8`, `7`, `16` OK), `.#cabol-static` Nix build, and bounded `300s` Lake builds of `CabolBlaster.Spec` and `CabolBlaster.Obligations` passing across all 5 pilot languages (`Prepared`/`Theorems` hit the `300s` timeout during `#prep_uplc`).

## Lane F2: Invariant0 in CardaLog and Karda — 48 contracts (2026-12-17)

- Authored all 24 Invariant0 contracts (CTF 01–10, Bank 00–13) in authentic Edinburgh/ISO Prolog CardaLog under `test/blaster_family/invariant0/cardalog/`, each mirroring its CABOL fixture's procedure logic and defect, with Prolog Blaster theorem surfaces (`theorem(Name, purpose) :- ... accepts.`).
- Added `test/blaster_family/test_invariant0_cardalog_karda.ml`: per fixture it extracts a non-empty theorem surface, compiles at `-O1`/`-O3`, evaluates legitimate/defect/invalid contexts via `Eval_reference`, checks accept/reject parity against the CABOL fixture under `pluc`, and emits a complete Blaster Lean project via `cardalog blaster`. Three fixtures (`ctf-08`, `ctf-10`, `bank-08`) declare CABOL OCCURS bounds that their theorem contexts exceed, so CABOL parity there is asserted on reject contexts (the CABOL corpus harness injects sizes); `bank-10`'s bounds widened to 3 at the v0.6.0 merge and it now carries full parity, and `ctf-03` vectors carry the treasury spending input its OCCURS 2 linkage requires.
- No `src/` changes were needed: stratified `\+` covers the missing `validity_ends_after` fence compositionally.
- Wave 2 authored all 24 Invariant0 contracts (CTF 01–10, Bank 00–13) in authentic pure APL/K Karda under `test/blaster_family/invariant0/karda/`: terse SoA column algebra (`+/` masked sums over `tx.out`/`tx.in`/`tx.mint` columns, `tx.sigs ? who` membership, validity fences with the end-after check as a negated at-or-before fence, guarded datum folds masked via `hasdatum`, `@ 0` first-output datum checks, `PlutusV3.verifyEd25519`/`blake2b224` cheque checks), each mirroring its CABOL fixture's logic and defect with a `/theorem[...]` Blaster surface. No SQL/q English words appear in any contract.
- Expanded `test/blaster_family/test_invariant0_cardalog_karda.ml` to all 48 contracts (`karda_cases` shares the Wave 1 case records and contexts): every contract extracts a non-empty theorem surface, compiles at `-O1`/`-O3`, evaluates legitimate/defect/invalid contexts via `Eval_reference` with CABOL `pluc` parity, and emits a complete Blaster Lean project via `karda blaster`.
- No `src/` changes were needed for Wave 2 either: the existing Karda surface (guarded folds, first-output indexing, fence negation, mint scalar) covers all 24 contracts compositionally.
- Verified serially (`-j 1`): `dune build @install`, `dune runtest --force test/blaster_family/` passing all 48 Invariant0 contracts plus the 5-language pilot, `test/unit/test_blaster_family.exe` sequential, and bounded `300s` Lake builds of `CabolBlaster.Spec` and `CabolBlaster.Obligations` passing on the emitted `ctf-02-vesting` CardaLog and Karda projects (301/302 jobs; `Prepared`/`Theorems` not part of this smoke).

## v0.5.0 Top-30 Batches 2 and 3 (2026-12-17)

- `comparison/v3-bench-top30` is at **15/30** contracts (Batches 1–3),
  **150/150** cells. Every cell compiles at `-O3` checked and
  `-O3 --unchecked`, Flat stays under 16,384 B (largest 2,184 B), and
  business-vector verdicts match across all five languages in both
  modes (`run_top30.py` PASS, `failures: []`).
- Batch 3 pins `scalus3/scalus` `fe73cb07da` (Apache-2.0) for
  `usdcx_mint`, `amm_pool`, `vault_v3`, and `pricebet`, and
  `Anastasia-Labs/midgard` `41284d897456` (Apache-2.0) for
  `midgard_sig` (invalid-signature step 02). Swap is the only AMM arm.
- `docs/language-shootout.html` and `docs/benchmark-dashboard.html`
  include the Top-30 Next-Gen Shootout (15/30) summary. Embedded
  script checks are clean, and `gen_benchmark_dashboard.py --self-test`
  passes.

## v0.7.0 Wave 2A Batch 1: Top-30 contracts 16-20 (2026-12-18)

- `comparison/v3-bench-top30` is at **20/30** contracts,
  **200/200** cells. Every cell compiles at `-O3` checked and
  `-O3 --unchecked`, Flat stays under 16,384 B (largest 2,184 B),
  and business-vector verdicts match across all five languages in
  both modes (`run_top30.py` PASS, `failures: []`, 2,510/2,510
  business verdicts).
- Wave 2A Batch 1 adds five original SPENDING translations of
  classic real-world Cardano protocol shapes, each in all five
  languages with accept/reject `ScriptContext` batteries in
  `vectors.py`: `lend_liquid` (#16, collateralized
  borrow/repay/liquidate), `order_fill` (#17, limit-order
  fill/cancel), `auction_bid` (#18, English auction
  bid/settle/cancel), `stream_pay` (#19, linear payment-stream
  claim/close), and `subs_pay` (#20, subscription pay/cancel).
  No pinned upstream files exist for these five shapes; the
  per-contract wire ABIs in `manifest.json` are normative.
- No `src/` changes were needed: the existing surfaces (guarded
  validity lower/upper-bound reads, paid-to-key sums, token
  asset checks, continuation datum binding) cover all five
  contracts compositionally in every language.
- Eval_reference parity evidence: `run_evalref_parity.py`
  re-evaluates all 2,610 verdicts (2,510 business vectors in both
  modes across the 200 cells, plus 100 structural probes in
  checked mode) through the in-tree reference evaluator
  (`<lang> run --context <CBOR>`) with **0 mismatches**, matching
  the pinned-`pluc` PASS above.

## v0.7.0 Wave 2A Batch 3: Top-30 COMPLETE, contracts 26-30 (2026-12-18)

- `comparison/v3-bench-top30` is COMPLETE at **30/30** contracts,
  **300/300** cells (30 contracts x 5 languages x 2 modes).
  Every cell compiles at `-O3` checked and `-O3 --unchecked`,
  Flat stays under 16,384 B (largest 2,184 B), and business-vector
  verdicts match across all five languages in both modes
  (`run_top30.py` PASS, `failures: []`, 3,640/3,640 business
  verdicts). Eval_reference parity (`run_evalref_parity.py`,
  3,790 verdicts including structural probes in checked mode)
  reports **0 mismatches**, matching the pinned-`pluc` PASS.
- Batch 3 adds five original translations in all five languages
  with accept/reject batteries in `vectors.py`: `bridge_mint`
  (#26, MINTING guardian-quorum mint / burn conservation),
  `royalty_mkt` (#27, SPENDING seller/royalty split buy or
  seller cancel), `dao_treasury` (#28, SPENDING time-locked
  council-quorum execute or cancel), `thread_nft` (#29,
  MINTING one-shot genesis-seed mint / owner burn), and
  `batch_order` (#30, SPENDING batcher fill under a fee cap
  or owner cancel). No pinned upstream files exist for these
  shapes; the per-contract wire ABIs in `manifest.json` are
  normative.
- No `src/` changes were needed: the existing surfaces cover
  all five contracts compositionally in every language.

## v0.5.0 Lane A Part 1: Vesting & Minting shootout sweep (2026-12-16)

- General UPLC / `Cardano_ir` optimizations (`expose_lambda` under
  `TLocated` and flat-size-guarded `case_scrutinee_fusion` in `O3`, plus
  `--unchecked` singleton-map minting lowering, ledger-arity elision,
  cached bytes-cell `equalsData` comparisons, and `-O3` projected
  record split deduplication in `src/backend/cardano_ir_lower.ml`)
  close the Vesting and Minting fee gaps against Scalus while preserving
  all checked `-O1` and `-O3` invariants:
  - **Shootout (`comparison/v3-bench/results/wave4e/COMPARISON.md`):**
    all 62 verdicts pass at O1, O3 checked, and O3 `--unchecked`
    (`check_wave4e_guards.py` clean). In `--unchecked -O3`:
    - **Auction:** #1 CardaLog `56,336` (AdaBasic `57,120`, PasCard
      `57,500`, Karda `59,845`, CABOL `68,291` vs Pebble `59,686`,
      Scalus `93,691`).
    - **Vesting:** #1–#5 across all five languages (`PasCard 9,447`,
      `AdaBasic/CardaLog/Karda 9,688`, `CABOL 9,705` vs `Scalus 9,729`,
      `Moist 10,772`).
    - **Escrow:** #1–#5 across all five languages (`PasCard 14,738` ..
      `CABOL 16,122` vs `Pebble 19,441`, `Scalus 64,556`).
    - **Minting:** #1–#4 beat Scalus (`PasCard 11,613`, `AdaBasic 11,745`,
      `Karda 11,994`, `CABOL 12,053` vs `Scalus 12,131`; `CardaLog 12,887`).
  - **735-deployment corpus (`CORPUS-735-UNCHECKED.md`):** `735/735`
    compile in both modes (`1,471,652 B` checked -> `1,192,764 B`
    `--unchecked`, `278,888 B` / `18.95%` saved, `0` growers, `0`
    compile errors, `1,397/1,397` / `100.00%` value-level parity), plus
    `test-golden-uplc`, `test-golden-sourcemaps`, `test-example-sourcemaps`,
    and `comparison/v3-bench-top30/run_top30.py` (`5/5`) passing.

## v0.4.0 Wave 3 Parts 1–3: uniform CLI, unified LSP, shared DAP (2026-12-15)

- **Part 1:** all five binaries share `compile`/`check`/`run`(+`eval`
  alias)/`cost`/`version` with flags accepted before or after `FILE`
  (`test/test_uniform_cli.ml`).
- **Part 2:** `cabol-lsp` dispatches all five frontends through
  `Frontend_adapter` (CABOL path unchanged; 22 existing `test/lsp/`
  suites plus sibling parity), and the VS Code extension registers
  all five languages with grammars, language configs and the UPLC
  side-view.
- **Part 3:** shared `cabol-dap` (`src/dap/`, no Lwt/Linol) compiles
  any of the five languages in memory at `-O1` by default (richer
  `.uplc.map` entries), exposes `Eval_reference` CEK primitives for a
  steppable machine (breakpoints resolved via term `Loc`s + Source
  Map V3, `continue`/`next`/`stepIn`/`stepOut`, `Locals` + `ExBudget`
  scopes with per-step CPU/Mem deltas at CEK step prices), and speaks
  standard stdio DAP. VS Code registers the `cabol` debugger +
  breakpoints for all five languages (`cabol.dap.path`, default
  `cabol-dap`). `nix/cabol.nix` and `nix/cabol-static.nix` install
  `cabol-dap` (static gate covers it). `test/dap/test_dap.ml` drives
  the real executable through full transcripts for all five
  languages (entry stop, breakpoint hit, stack/scopes/variables/
  evaluate with positive step deltas, clean termination).

## v0.4.0 integration: Blaster OCCURS/PV11 repair merged (2026-12-16)

- `feat/v04-blaster-v03-repair` (`09e1a4165`) merged into
  `feat/v0.4.0-scale` with no conflicts: fixed and variable
  `OCCURS DEPENDING ON` now enforce physical cardinality across all
  11 `TxInfo` collections (58 migrated sources, refreshed UPLC
  goldens and source maps), PV11 `Int128`/32-byte value checks are
  enforced at the `TxInfo` boundary and in the Blaster Lean/CEK
  preparation, and `lode/blaster/ledger.json` plus
  `lode/BLASTER_STATUS.{json,md}` / `lode/BLASTER_NEXT.md` record the
  bounded verification state. Wave 1–3 work (decoder sharing and
  `--unchecked` size rescue, 200/200 frontend crypto/bitwise parity
  with established libraries, uniform five-language CLI, unified
  `cabol-lsp`/`cabol-dap` and the VS Code extension) is preserved
  unchanged alongside it.

## v0.3.0 Round 2 ledger scans (2026-12-14)

Policy filters reduced mint costs. The strict `equalsData` signer scan
raised costs on every accepting sibling benchmark case. Both are enabled
in `117f661d8`. The [dashboard](../docs/benchmark-dashboard.html) separates
the two changes. The [12-compiler comparison](../comparison/v3-bench/results/wave4e/COMPARISON.md)
and [shootout](../docs/language-shootout.html) show the final build.
CABOL leads Escrow at 19,049 lovelace and places second on Minting at
16,330. Its Minting script fell from 353 to 318 bytes.

### Controlled comparison

Each build uses the same 62 vectors and pinned `pluc`. Size sums the 20
family scripts at each level. Execution deltas and fee counts cover all
70 accepting cases per level relative to Round 1. Each fee includes the
script witness. The dashboard ranks the first acceptance per workload.

| Dashboard snapshot | Compiler | Level | Flat bytes | CPU change | Memory change | Fees lower / equal / higher |
|---|---|---|---:|---:|---:|---:|
| v0.3 optimizer | `4d9e4bd0a` | O3 | 12,041 | — | — | — |
| Policy filters | `1bb777c10` | O3 | 11,976 | −4,515,849 | −23,948 | 39 / 28 / 3 |
| Data signers | `117f661d8` | O3 | 12,609 | +84,438,468 | +59,855 | 14 / 0 / 56 |
| v0.3 optimizer | `4d9e4bd0a` | O1 | 31,990 | — | — | — |
| Policy filters | `1bb777c10` | O1 | 31,731 | −7,428,543 | −40,069 | 8 / 60 / 2 |
| Data signers | `117f661d8` | O1 | 32,452 | +92,381,351 | +82,727 | 2 / 12 / 56 |

The intermediate build also reuses a previously decoded byte key's
original Data cell. The final build adds strict signer membership via
`equalsData` and retains captured encodings across beta reduction. Its
FAM-2 target check stays on the original decode path. A projected key
remains unread for an empty list. Strict folds check every signer kind,
including the suffix after a hit. A malformed cell still reaches the
faulting byte decoder. Raw `EListMem` stops on a hit and keeps its original
Data equality semantics. Declared CABOL LINKAGE checks remain separate.

For a single matching 28-byte key, isolated `pluc` applications measured
209,297 CPU and 1,133 memory for `unBData` plus `equalsByteString`, versus
1,244,480 CPU and 901 memory for `equalsData`. The complete strict scan
also needs the kind check. AdaBasic Vesting rose from 4,597,493 to
5,919,051 CPU for one signer and from 13,261,433 to 41,014,151 with
the match last among 21. For performance, prefer the byte comparison
on strict folds under this cost model.

### Minting with 20 foreign tokens

The table shows O3 CPU when the own policy comes first. CABOL reuses the
first matching token map for a count and subsequent quantity reads on
the same key. It skips later policies. With 20 foreign policies preceding
the match, CABOL used 21,414,275 CPU.

| Compiler | One policy, Round 1 | One policy, Round 2 | 20 policies, Round 1 | 20 policies, Round 2 |
|---|---:|---:|---:|---:|
| CABOL | 7,194,147 | 6,702,835 | 7,194,147 | 6,702,835 |
| PasCard | 32,380,810 | 8,660,473 | 42,880,647 | 35,466,205 |
| AdaBasic | 28,281,310 | 8,437,898 | 38,781,147 | 29,494,705 |
| CardaLog | 55,580,095 | 31,451,315 | 66,079,932 | 60,412,122 |
| Karda | 41,017,207 | 9,736,825 | 51,517,044 | 43,478,602 |

The four sibling sources fold over mint. Each still validates every
inner map and counts duplicate policies. For a leading policy comparison
where a miss preserves the accumulator, the compiler skips the foreign
token loop. Empty maps leave the key unread. Full folds retain reverse
order and strict field reads. CardaLog's first fold can skip foreign
tokens. Its second binds the token and quantity before the policy test,
so both are still decoded. Indexed consumers keep the original traversal.

### Round 2 qualification

Each release build in the paired comparison matched all 620 V3 verdicts,
the 214 family, Aiken and Pebble probes, and 140 additional [scan probes](../comparison/v3-bench/profile_scans.py)
across O1 and O3. The final build passed all 86 source-map goldens and
97 applicable UPLC goldens. The runner skipped 18 entries without a
matching source. All 40 mapped builds reproduced the scored Flat bytes.
Source and generated positions were in range for 57,213 benchmark,
100,507 large-script and 21,926 golden segments. Auction attribution
matched `pluc` exactly on CPU and memory (238 of 239 scopes mapped,
with only the unnamed top scope lacking a span).

All 735 O3 deployments across 720 compiled units fit below 16,384 Flat
bytes. The 55 recorded gaps are separate. The largest was CardaLog CU-176
at 15,051 bytes, leaving 1,333 bytes before transaction overhead.
The remaining maxima were Karda CU-128 (15,039), PasCard CU-059 (13,505),
CABOL CU-229 (12,192) and AdaBasic CU-062 (4,757). All 432 verdicts on
the seven previously oversized scripts were unchanged, including the
existing Karda CU-165 oracle difference. Karda CU-165 grew by 154 bytes
and used 3.45% more CPU on its costed cases.

All 356 contract fixtures lowered and validated. The 286 CALL tests,
four cost checks, 9 context-boundary tests, 20 LINKAGE membership tests
and the backend, CPS, unit, family datum and sibling Dune suites passed.
The 9,310-case CABOL replay below belongs to Round 1.

## v0.3.0 Round 4 dual-track checked / --unchecked (2026-12-15)

`run_bench.py --check-mode unchecked` (or `--unchecked`) compiles all five
CABOL-family languages with the full nine-class list
`ledger-context,fault-guards,purpose,payload-shape,purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds`;
checked is the default and passes no flag. External compilers are unchanged.
All three tracks were re-measured in `comparison/v3-bench` with the pinned
`pluc` at `--runs 3` from `782a46773`: checked `-O3` (`after-o3.json`),
checked `-O1` (`after-o1.json`), and `-O3 --unchecked`
(`after-o3-unchecked.json`). Every family language matched 62/62 vectors in
both modes (310/310 per track); the seven external builds keep their saved
62/62 rows in `external.json`. The checked O3 and O1 UPLC hashes are
identical to the Round 3 committed builds (40/40 cells: 20 at O3 and 20 at
O1), so the checked track is unchanged.

Round 4 (`782a46773`) makes `--unchecked` pay. The signer fast path is now
a short-circuiting `unBData` + `equalsByteString` loop (no `bData` target
encoding, no `equalsData`, no `chooseData` guard, stop on first match).
Envelope elision is now actually taken when its class is off: with
`ledger-context`/`txinfo-arity` off the TxInfo arity probe and forced
split are gone (`unConstrData` → `sndPair` → direct fields); with
`scriptinfo-payload` off the nested ScriptInfo walks are gone; with
`txoutref_walk` off the TxOutRef walk is gone; with `field-kinds` off the
Data-kind probes ahead of unwraps are gone; and with
`fault-guards`/`payload-shape` off the FAM-2 byte-width assertions
(`== 28` / `== 32` / `<= 32`) and exact-arity datum/redeemer tail-nil
checks are gone, while constructor tag dispatch for multi-arm variants
stays intact. Default checked mode is untouched.

Total family Flat falls from 11,976 B (checked O3) and 12,501 B (Round 3
`--unchecked`) to 10,329 B (Round 4 `--unchecked`). `--unchecked` now beats
checked on Flat bytes and first-accept fee in all 20 cells, with no cell
worse on CPU or memory. Checked remains the default track in the
[comparison](../comparison/v3-bench/results/wave4e/COMPARISON.md),
[report](../comparison/v3-bench/results/wave4e/REPORT.md),
[dashboard](../docs/benchmark-dashboard.html) and
[shootout](../docs/language-shootout.html); each shows both tracks.

| Workload | Compiler | Checked O3 Flat / Fee | O3 --unchecked Flat / Fee | Fee change |
|---|---|---:|---:|---:|
| Auction | CABOL | 1,608 / 79,929 | 1,383 / 68,947 | -10,982 |
| Auction | PasCard | 1,446 / 70,194 | 1,244 / 60,930 | -9,264 |
| Auction | AdaBasic | 1,412 / 68,635 | 1,208 / 59,092 | -9,543 |
| Auction | CardaLog | 1,349 / 66,546 | 1,199 / 59,446 | -7,100 |
| Auction | Karda | 1,448 / 70,898 | 1,280 / 63,054 | -7,844 |
| Vesting | CABOL | 266 / 13,894 | 218 / 11,405 | -2,489 |
| Vesting | PasCard | 252 / 13,030 | 220 / 11,432 | -1,598 |
| Vesting | AdaBasic | 252 / 13,030 | 220 / 11,432 | -1,598 |
| Vesting | CardaLog | 252 / 13,030 | 220 / 11,432 | -1,598 |
| Vesting | Karda | 252 / 13,030 | 220 / 11,432 | -1,598 |
| Escrow | CABOL | 365 / 19,049 | 317 / 16,648 | -2,401 |
| Escrow | PasCard | 347 / 18,080 | 305 / 15,812 | -2,268 |
| Escrow | AdaBasic | 346 / 18,064 | 304 / 15,810 | -2,254 |
| Escrow | CardaLog | 385 / 19,869 | 327 / 17,070 | -2,799 |
| Escrow | Karda | 348 / 18,103 | 300 / 15,744 | -2,359 |
| Minting | CABOL | 318 / 16,330 | 283 / 14,534 | -1,796 |
| Minting | PasCard | 322 / 16,636 | 264 / 13,694 | -2,942 |
| Minting | AdaBasic | 329 / 16,957 | 270 / 13,979 | -2,978 |
| Minting | CardaLog | 341 / 17,777 | 276 / 14,473 | -3,304 |
| Minting | Karda | 338 / 17,624 | 271 / 14,225 | -3,399 |

Fees are first-accept lovelace scores from `after-o3.json` and
`after-o3-unchecked.json`; CPU and memory move the same way (for example
AdaBasic Vesting 4,597,493 / 24,867 checked → 4,504,186 / 21,684 unchecked,
and CABOL Auction 31,930,669 / 114,573 → 29,177,782 / 99,261).
Checked O1 totals 31,731 Flat B in `after-o1.json`, also 62/62 per language.

## v0.4.0 Wave 2: 200/200 crypto & bitwise parity + eval_reference (2026-12-15)

- **Wave A (`6aabfa28d`):** Completed **200/200** crypto and bitwise frontend
  surface parity across all five CABOL-family languages (`40` Plutus V3 / PV11
  builtins each): wired `replicateByte` in PasCard (`ReplicateByte`), AdaBasic
  (`REPLICATE_BYTE`), CardaLog (`replicate_byte/3`), and Karda
  (`PlutusV3.replicateByte[count; byte]`), plus CABOL `FUNCTION` forms for
  `COUNT-SET-BITS`, `FIND-FIRST-SET-BIT`, `EXP-MOD-INTEGER`, and `RIPEMD-160`
  (with canonical `CALL` names and `RIPEMD-160` source width `20`).
- **Wave B (`src/backend/eval_reference.ml`, `src/backend/secp256k1_stubs.c`):**
  Replaced all crypto refusal stubs except `SerialiseData` with established
  libraries: `Digestif.RMD160` (`ripemd_160`), `ocamlPackages.bls12-381` /
  `blst` (all `17` BLS12-381 builtins), static Bitcoin Core `libsecp256k1`
  `0.6.0` (`verifyEcdsaSecp256k1Signature` and BIP-340
  `verifySchnorrSecp256k1Signature`), and `ocamlPackages.hacl-star` `0.7.2`
  (`verifyEd25519Signature` via `Hacl.Ed25519`), plus `List Integer` alignment
  for `writeBits`. [test_eval_crypto_parity.ml](../test/backend/test_eval_crypto_parity.ml)
  passes **10/10** test groups differentially against pinned `pluc` (positive,
  negative verify, and malformed-input errors), alongside `test/backend/`,
  `test/unit/`, `test/pascard/`, `test/adabasic/`, `test/cardalog/`,
  `test/karda/`, `test_v04_crypto_bitwise.exe`, `97/97` `test-golden-uplc`,
  and `86/86` `test-golden-sourcemaps`.

## Lane D: differential UPLC evaluator fuzz suite (2026-12-17)

- **New suite `test/test_uplc_eval_diff_fuzz.ml`** (`make test-uplc-diff-fuzz`):
  compares `Eval_reference` and `Dap_engine` against pinned `pluc` 0.2.0
  (per-case contained subprocess, ~25 ms/case) and `aiken uplc eval` 1.1.17
  where supported, on **exact normalized values** (ints, bytestrings, strings
  via codepoint-canonical keys, Data trees, lists/pairs, partial-builtin and
  closure/delay/constr classifications, bare BLS points by compressed bytes;
  bare `MlResult` by class — tower-basis encodings differ across
  implementations, exactness is pinned through `finalVerify`). Coverage:
  **375 targeted battery cases** (lambda/shadowing/capture, `Delay`/`Force`,
  `Constr`/`Case` over all scrutinee shapes and branch counts, integer
  division sign matrix + div-by-zero + `expModInteger` edges, ByteString/
  String/UTF-8 edges, PV11 bitwise incl. 64-bit amount bounds, Data/Value
  builtins, hashes, Ed25519/ECDSA/Schnorr malformed inputs, all 17 BLS
  builtins, partial/over-application and wrong-type arguments) plus a
  **seeded random generator** (default **500** cases; `UPLC_FUZZ_CASES` /
  `UPLC_FUZZ_SEED` overrides, default seed 20261217) producing well-typed and
  adversarial terms over every builtin, and a **structural shrinker**
  (unit-tested in-suite) that minimizes every counterexample before reporting.
  Deep verification: 2000 cases (default seed), 1500 (seed 1337), 800 (seed
  777) — all passing. `UPLC_FUZZ_NO_EXTERNAL=1` runs internal-only.
- **`Dap_engine` vs budget:** historically `Dap_engine` charged a flat
  per-step ExBudget (16 000 CPU / 100 mem per entered node, startup
  100/100) and comparisons asserted verdicts only. Superseded by the
  v0.7.0 exact cost model above: budgets now match `pluc` with delta 0
  on all terminating cases (error cases accrue to the failing
  transition; pluc prints no cost line for them).
- **Evaluator bugs found and fixed** (each pinned by labelled regression
  cases): (1) apply-time force-count check for polymorphic builtins in both
  evaluators (DEBT-DEFECTS-2; `pluc` message wording); (2) `serialiseData`
  implemented (ledger CBOR: indefinite lists/64-byte chunks, definite maps,
  constr tags 121+/1280+/102, RFC bignums) replacing `Unsupported`, incl. a
  `Z.Overflow` in the header writer for values ≥ 2^32; (3) `trace` requires a
  String message; (4) `shiftByteString`/`rotateByteString` reject amounts
  outside signed 64-bit; (5) `constrData` rejects tags < 0 or > 2^64−1;
  (6) `mkCons` checks the head constant against the list element type;
  (7) `Dap_engine` made strict like legacy `Eval_reference`/CEK for
  `ifThenElse` arguments (compiled code delay-wraps branches, so compiled
  semantics are unchanged; the observed cost mode keeps its delay-carry
  accounting for compiled terms).
- **Known oracle divergences (not evaluator bugs):** pinned `pluc` returns
  infinity for `G1_add(P,P)`/`G2_add(P,P)` instead of `2P` (bucketed by
  pattern; canonical via blst); `pluc` segfaults on `mkCons` with a closure
  head (both internal evaluators fail cleanly); `aiken uplc eval` rejects
  `Case` on constants, panics on `dropList`/`expModInteger`, fails to unlift
  bare `Value`/`MlResult` finals, and wraps out-of-i64 slice/shift/rotate
  amounts (all bucketed as aiken-unsupported).

## v0.4.0 Wave 1: M1/M2 --unchecked fixes & 735-deployment reclamation (2026-12-15)

Two `--unchecked` size-regression causes identified in the post-v0.3.0 corpus
study were fixed on `feat/v0.4.0-scale` without altering default checked output
(40/40 `v3-bench` checked `-O3` and `-O1` cells keep identical UPLC hashes,
97/97 golden UPLC tests and `test-golden-sourcemaps` pass):

1. **M1 (`src/backend/cardano_ir_lower.ml`):** Under `--unchecked`,
   `cabol_checks` passed `Some policy` with `d2 = false`, clearing
   `compact_guards` and dropping decoder sharing that default (`None`)
   compiles always enabled. Restoring `p.d2 || p.suppressed <> []` keeps
   compact shared lowering under `--unchecked` (`karda CU-040` `-O3` drops
   `2,303 → 2,123 B`, `CU-011` `-O3` `3,660 → 2,075 B`).
2. **M2 (`src/uplc/size_rescue.ml`, `src/uplc/optimize.ml`, `src/backend/compile.ml`):**
   `Size_rescue.shrink` now accepts `?threshold` and qualifies `--unchecked`
   terms from `4,096 B` (instead of `16,384 B`) so sub-16 KiB terms recover
   outlining (`cardalog CU-176` `15,051 → 13,015 B`), backed by a
   best-of-checked fallback in `Cardano_ir_lower.compile` whenever residual
   lowering/optimizer jitter leaves `--unchecked` larger than checked.

Re-running the full 735-deployment `-O3` sweep confirms **735/735** below
16,384 B, **0 growers** (`unchecked > checked`), **1,397/1,397** parity vectors
agree (`0` disagreements), **704/735** shrinking organically and **31/735**
returning the checked artifact via the fallback (`cabol 3`, `pascard 5`,
`adabasic 3`, `cardalog 2`, `karda 18`). Total Flat drops `1,474,829 B →
1,229,536 B` (**245,293 B / 16.63% saved**, up from `52,049 B / 3.53%`), and
**Karda** reverses `+5,999 B` net growth into **`123,863 B` saved (29.34%)**;
per-language totals are updated in
[CORPUS-735-UNCHECKED.md](../comparison/v3-bench/results/wave4e/CORPUS-735-UNCHECKED.md)
and [corpus-735-unchecked.json](../comparison/v3-bench/results/wave4e/corpus-735-unchecked.json).

## v0.3.0 corpus 735 checked vs --unchecked -O3 (2026-12-15)

`scripts/test/family/sweep_corpus_unchecked.py` compiled all 735 corpus
deployments (155 CABOL + PasCard 144, AdaBasic 130, CardaLog 151, Karda
155) at `-O3` in both modes (checked default; `--unchecked` with the full
nine-class list from `run_bench.py`), measuring Flat bytes with the pinned
`pluc`. Slow units (`CU-132`, `CU-012`, `CU-043`, `CU-059`, `CU-128`,
`CU-162`, `CU-176`, `CU-229`) were scheduled first across 4 workers
(1,800 s per-compile timeout). Results:
[CORPUS-735-UNCHECKED.md](../comparison/v3-bench/results/wave4e/CORPUS-735-UNCHECKED.md),
[corpus-735-unchecked.json](../comparison/v3-bench/results/wave4e/corpus-735-unchecked.json).

All 735 deployments exit 0 and stay below 16,384 Flat bytes in **both**
modes (735/735 checked, 735/735 `--unchecked`). Overall Flat falls from
1,474,829 B to 1,422,780 B (saved 52,049 B, 3.53%); the median deployment
falls from 1,325 B to 1,203 B (means 2,007 B → 1,936 B). The checked
maximum is CardaLog CU-176 at 15,051 B; the `--unchecked` maximum is the
same deployment at 15,184 B (it grew, see below).

| Language | Deployments | Checked total | --unchecked total | Saved | Checked median | --unchecked median | Checked max | --unchecked max |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| CABOL | 155 | 344,447 | 331,562 | 12,885 (3.74%) | 1,711 | 1,670 | 12,192 | 12,123 |
| PasCard | 144 | 258,906 | 245,307 | 13,599 (5.25%) | 1,176 | 1,136 | 13,505 | 13,369 |
| AdaBasic | 130 | 165,231 | 151,613 | 13,618 (8.24%) | 1,092 | 986 | 4,757 | 4,479 |
| CardaLog | 151 | 284,026 | 266,080 | 17,946 (6.32%) | 1,311 | 1,093 | 15,051 | 15,184 |
| Karda | 155 | 422,219 | 428,218 | −5,999 (−1.42%) | 1,528 | 1,495 | 15,019 | 14,756 |
| **All** | **735** | **1,474,829** | **1,422,780** | **52,049 (3.53%)** | **1,325** | **1,203** | **15,051** | **15,184** |

The biggest reductions are Karda CU-175 (9,112 → 7,600, saved 1,512),
PasCard CU-043 (11,498 → 10,405, saved 1,093) and Karda CU-170
(3,971 → 2,971, saved 1,000). No flagship unit reaches the top 15: the
closest are Karda CU-176 (rank 16, saved 570) and Karda CU-128 (rank 35,
saved 369); PasCard CU-059 saves 136 (rank 190), CABOL CU-229 saves 69
(rank 393), and CardaLog CU-176 grew by 133 (rank 713).

Honest non-shrink disclosure: 41 of 735 deployments grew under
`--unchecked` and none was byte-identical (0 zero-delta; every growing
deployment's UPLC differs, so elision changed optimizer sharing/layout
adversely there). Karda grew net (+5,999 B) despite its median falling,
driven by CU-040 (2,303 → 14,756, +12,453, independently rechecked),
CU-011 (3,660 → 9,250) and CU-053 (4,412 → 6,617). The largest CABOL
growth is CU-044 (7,590 → 8,782). The full 41-row list with per-deployment
reasons is in the report above. Checked remains the default track.

Representative value-level parity: 1,397/1,397 business-logic vectors
agree between checked `-O3` and `--unchecked -O3` (431 accept, 966
reject, 0 disagreements against the recorded verdicts in either mode)
across 26 selections — every flagship deployment (`CU-059`, `CU-128`,
`CU-162`, `CU-176`, `CU-229`) in each language where it is compiled
(FAITHFUL/PARTIAL), plus samples (CU-001, CU-005, CU-012, CU-062) across
all five compilers. Purpose and envelope-malformed probes are excluded
by the sweep's documented filter (original==artifact verdicts, CABOL
`kind=wire` only, no `non_wire` rows); the two sparsest selections are
CABOL CU-176 (2 vectors; its battery has only 5 rows) and CardaLog
CU-229 (2 reject vectors; a disclosed reject-all PARTIAL).

The sweep initially exposed one genuine compiler bug: CABOL CU-055
failed `--unchecked` with `BE-CPS-WF` (free `cir_txinfo_fields`) because
a layout-only TxInfo field kept the preamble field walk while the
unchecked TxInfo split was elided. `425e3ec90` binds the fields variable
whenever that walk runs; CU-055 checked UPLC is unchanged (sha256
`84ee871f…59eb4` before and after), and the deployment now measures
278 B checked → 226 B `--unchecked`.

## v0.3.0 optimizer (2026-12-14)

This section records Round 1. The linked reports now show Round 2.

The signed compiler revision `4d9e4bd0a` was measured against v0.2.0
(`161fd983e`). [TODO §6](../TODO.md#6-post-v020-performance) records
the passes, Round 1 fee ranks and remaining gaps. The
[comparison](../comparison/v3-bench/results/wave4e/COMPARISON.md)
uses Pebble 0.7.1 and Aiken 1.1.24. Both passed 62/62 vectors under the
same pinned `pluc`. The other five external builds are unchanged.
The older Wave 4e section below uses the previous reference versions.

All 620 family verdicts matched in two runs. The 20 O1 scripts were
byte-identical to v0.2.0. The table covers every O3 build with a change
in Flat size or first-accept execution cost. The other 11 were unchanged
on these metrics. Negative deltas mean savings.

| Workload | Compiler | Flat bytes | CPU change | Memory change | Fee in lovelace |
|---|---|---:|---:|---:|---:|
| Auction | CABOL | 1,628 → 1,615 | −27,183 | −132 | 80,868 → 80,287 |
| Auction | AdaBasic | 1,420 → 1,419 | +48,000 | +300 | 69,053 → 69,029 |
| Auction | CardaLog | 1,356 → 1,356 | −86,151 | −432 | 66,951 → 66,920 |
| Auction | Karda | 1,456 → 1,456 | −86,151 | −432 | 71,347 → 71,316 |
| Escrow | CABOL | 368 → 367 | −80,000 | −500 | 19,232 → 19,153 |
| Escrow | AdaBasic | 347 → 346 | −80,000 | −500 | 18,142 → 18,064 |
| Escrow | Karda | 348 → 348 | −96,000 | −600 | 18,145 → 18,103 |
| Minting | CABOL | 353 → 353 | −43,183 | −232 | 18,081 → 18,065 |
| Minting | AdaBasic | 368 → 332 | −170,433 | −611 | 18,735 → 17,103 |

For all 70 O3 acceptances together, CPU fell from 927,886,533 to
926,308,331 and memory from 4,169,400 to 4,161,022. Eight Auction
acceptances cost more execution units. Across all 70, the fee score fell
on 30 and stayed equal on 40. CABOL Auction A1 used 32,060,218 CPU and
115,269 memory. The profiler agreed with the evaluator to the unit and
resolved 238 of 239 scopes. Only the unnamed top scope lacked a span.

The baseline had one de Bruijn index ≥128 among 3,209 references in the
20 benchmark scripts, compared with 5,819 among 30,374 references in
the seven formerly oversized scripts. Constant sharing before size
rescue made CU-171 and CU-176 larger by changing what could be outlined.
Sharing after rescue retained the smaller helpers. Folding a closed
call *after* factoring also left a helper in a 32-element loop and
raised its paired fee. Folding now runs before factoring.

All 432 verdicts on those seven scripts stayed unchanged, including the
existing Karda CU-165 difference on `ms-over-bound-nesting-diff`. The
source oracle accepts it and both compiled versions reject it.
The table sums execution costs for the same 134 costed acceptances,
grouped by unit. The extra bindings increased each unit’s totals. Under
the benchmark witness formula, each accepting case saved 28,444–94,279
lovelace.

| Compiler | Unit | O3 Flat bytes | CPU change | Memory change |
|---|---|---:|---:|---:|
| PasCard | CU-059 | 15,651 → 13,509 | +0.27% | +0.44% |
| Karda | CU-128 | 15,876 → 15,019 | +0.98% | +1.67% |
| Karda | CU-165 | 14,479 → 13,258 | +1.35% | +2.71% |
| CardaLog | CU-171 | 14,608 → 13,950 | +0.45% | +0.82% |
| CardaLog | CU-174 | 13,692 → 12,357 | +0.81% | +1.35% |
| CardaLog | CU-175 | 13,225 → 11,749 | +1.42% | +2.23% |
| CardaLog | CU-176 | 15,762 → 15,051 | +0.89% | +1.38% |

All 214 additional probe expectations matched across the family at
both levels and the two refreshed compilers. The 40 mapped benchmark
builds reproduced their scored Flat bytes. Source and generated positions
were in range for 56,209 benchmark segments, 100,375 segments in the seven
large scripts and 21,934 segments in 86 source-map goldens. The UPLC
runner passed 97 goldens and skipped 18 entries without matching sources.

All 735 O3 deployments from 720 units fit below 16,384 Flat bytes using
their battery parameters. CardaLog CU-176 left 1,333 bytes of script
headroom. Transaction overhead is additional. The 55 recorded gaps
remain outside the deployment count.

| Compiler | Compiled units | Deployments | Recorded gaps | Largest | Flat bytes |
|---|---:|---:|---:|---|---:|
| CABOL | 155 | 155 | 0 | CU-229 | 12,202 |
| PasCard | 144 | 144 | 11 | CU-059 | 13,509 |
| AdaBasic | 130 | 130 | 25 | CU-062 | 4,751 |
| CardaLog | 144 | 151 | 11 | CU-176 | 15,051 |
| Karda | 147 | 155 | 8 | CU-128 | 15,019 |

The sequential CABOL replay matched all 9,310 O1 and O3 outcomes
against the archived `9865d8420` executable across all 155 units.
There were no missing batteries, fallbacks or failures. The replay
compiler SHA-256 matched both V3 benchmark runs.

All 356 contract fixtures passed the lowering and validation checks.
The 286 CALL tests, four CALL budget checks and the Dune suites for
the backend, CPS, unit tests, family datums and four sibling languages
passed. The applied parameter guard now folds the comparison against
42 to a Boolean. The pinned evaluator returned unit for both versions
and the parameter suite still checks rejection for 43.

## Open-world integration (2026-12-13)

CABOL uses Cardano IR for all Cardano CLI commands and language-server
previews. The shared IR-to-CPS lowering and `compile_from_cps` remain.
The direct CABOL AST-to-CPS compiler was removed in `579612b60`.
The old backend selection now stops with `CABOL-BACKEND-RETIRED`.
For comparison tests, use an independent archived executable from
`9865d8420`. See [USAGE](../USAGE.md#cabol-compilation-through-cardano-ir).

The compiler now handles ROUNDED arithmetic, EXIT PERFORM, EXIT PERFORM
CYCLE, TEST AFTER VARYING, fixed SEARCH over indexed and LINKAGE tables,
selected reference inputs and nested OCCURS through the same IR. The
PERFORM UNTIL guard rejects after 4,096 trips if another iteration is
required. A local name such as CURRENT-SLOT cannot supply a clock.

The V3 entry checks validate the declared LINKAGE layout, including
ignored fields and all elements of declared payment-key-hash lists. The
compiler reuses validated ledger fields and preserves source locations
on the generated guards. The O1 range fixture tracks the bounds of each
WHEN clause independently of the compact and pretty O3 goldens.

### Validation scope

The regression suites exercise the Cardano IR compiler through the CLI,
the shared CPS backend and the evaluator. Archived byte output and IR
output have separate pins. Tests for shared paragraphs check results at
both normal and zero debug inlining budgets. Loop probes check live values
such as the UNSTRING pointer, including after a delimiter. Source-map
snapshots check reproducibility. Targeted provenance tests also check
the source of equal-valued constants.

VALIDATE TIME-RANGE always uses the ledger interval. A datum named
TX-INFO cannot change it. Tests cover both directions of the time
comparison and retain the LINKAGE write refusals.

CALL performance checks use the evaluator's CPU and memory counters
and the encoded Flat script size. The checked workloads measured the
following values with the Round 2 optimizer and pinned cost model.

| O3 workload | CPU | Memory | Flat bytes |
| --- | ---: | ---: | ---: |
| Signature | 7,120,208 | 24,465 | 205 |
| Asset guard | 18,387,649 | 91,419 | 616 |
| Mint lookup | 10,079,548 | 45,829 | 300 |
| Repeated asset lookups | 16,843,348 | 79,640 | 629 |

The regression limits and out-of-range probes live in
`scripts/test/test_call_cir_budget.py`. Declared prefixes limit which
entries contribute to a result. The folds can still traverse later
entries, so cost can grow with the ledger collection. The IR does not
yet reproduce every fused guard, unrolled map scan or cached lookup
from the retired compiler. A trial using indexed access for small maps
increased CPU and Flat size on all three asset workloads and was removed.

The 172 source ledger records still classify 113 as faithful, 17 as
partial and 42 as recorded gaps. Evaluator agreement applies only to
the registered contexts and parameters.

- CU-085 checks the V3 redeemers map and deployment-bound staking hash.
  Its 29 spending cases cover the pinned library's `delegated_validation`
  with integer input and identity coercion.
- CU-229 uses the deployed `FORESTRY-ROOT` parameter. Each level checks
  26 cases on the empty tree. A separate two-leaf deployment passes 17
  cases per level, including successful membership, delete and update.
  The spending verdict does not expose returned state roots.
- The compiler can outline closed terms at their evaluation sites to
  keep CU-229 within the evaluator's 1,024-level limit. A PERFORM under
  EVALUATE MATCHING can share a paragraph when all pattern fields use
  declared scalar storage. Lexical bindings and script-purpose guards
  remain local to the arm. The D9 test limits each pretty O1 compilation
  to 2,000,000 text bytes to catch renewed expansion. The checked fixture
  measured 1,348,578 bytes and the unchecked fixture 1,334,038 bytes.

### Retirement checks

All 356 contract fixtures and 155 corpus sources lowered and validated
through Cardano IR without fallback. The earlier integrated comparison against
`9865d8420` agreed on 9,434 registered outcomes (9,310 corpus and 124 V3
benchmark cases). The separate two-leaf CU-229 comparison agreed on 34
outcomes. The release debug-environment audit passed.

The folds and widths build passed the checks in `make test-cabol-cir`
in stages. The archive differential sweep hit its 600-second limit
on the first run. With `CABOL_CIR_ARCHIVE_JOBS=5 CABOL_PHASE_TIMINGS=1`
the same sweep passed in 562.34 seconds, with zero fallbacks, invalid
outputs or archive failures. The remaining runtime and budget checks
then passed. Host load varied across runs. The default remains four
archive workers.

All 155 O3 corpus scripts passed the 16,384-byte Flat size check.
Transaction overhead is additional. O1 scripts have separate runtime
comparisons and no such size limit.

The V3 benchmark auction is separate from CU-005. On A1-first-bid at
O3, the archived build used 2,798 Flat bytes, 57,041,045 CPU and
169,336 memory. Unified Cardano IR initially used 2,190 bytes,
42,693,276 CPU and 171,746 memory. Wave 4e uses 1,628 bytes,
32,087,401 CPU and 115,401 memory, within the 2,798-byte and 45M CPU
limits. The profiler and pinned evaluator agreed exactly. The profiler
resolved 237 of 238 scopes through the map. Only the unnamed
`<top>` scope had no source span.

All 86 source-map checks and 97 UPLC goldens passed. The golden runner
skipped 18 entries without matching source files. The targeted
`test_constant_provenance` and `test_cps_producer_seams` suites pass.
These checks cover the CABOL retirement scope. They do not establish a
green run of the full multi-language test tree.

### Wave 4e benchmark at v0.2.0

This section records the v0.2.0 results. The live
[before and after tables](../comparison/v3-bench/results/wave4e/REPORT.md)
and [12-compiler comparison](../comparison/v3-bench/results/wave4e/COMPARISON.md)
now use the v0.3.0 optimizer.

At v0.2.0, each of the five compilers matched all 62
verdicts at O1 and O3 (620/620). Across the 20 O3 builds, Flat size fell 25.7–52.7%,
CPU fell 20.9–59.6%, memory fell 20.4–52.0% and fee scores fell
25.2–51.3% against the unified baseline. CPU, memory and fee use the
first accepting scenario for each workload. At O1, CABOL vesting
grew from 1,299 to 1,309 bytes and its fee score rose
from 68,092 to 68,379 lovelace. Its execution costs fell. O1 keeps the
source-map pipeline and the existing depth rescue.

The seven external compilers matched all 434 verdicts on the same
vectors. Counts below show how many of the 20 O3 builds matched or beat
both Pebble and Moist on each metric.

| Round | Flat | CPU | Memory | Fee |
|---|---:|---:|---:|---:|
| Mint folds | 2 | 19 | 3 | 3 |
| Strict decoders | 6 | 19 | 9 | 8 |
| Folds and widths | 6 | 19 | 9 | 8 |
| Calls and reductions | 7 | 19 | 12 | 8 |

CABOL auction remains the CPU exception. A1 used
32,087,401 CPU versus Pebble’s 35,236,434 and Moist’s 30,614,725. Its four
`equalsData` calls consumed 6,129,539 CPU and its two `unValueData` calls
consumed 1,728,956 CPU on A1. At O1 no build matched both references
on any metric. The comparison keeps exact constructor, byte-width and
rejection checks.

#### Calls and reductions

The [dashboard](../docs/benchmark-dashboard.html) compares the previous
folds and widths run (`058da51c8`) with calls and reductions
(`d0cb7ab64`, compiler `b2de85c69`). Flat bytes, first-accept CPU,
memory and fee all fell on 18 of 20 O3 builds and eight O1 builds.
The others were unchanged on these metrics. None of the 140 accepting
cases across both levels used more CPU or memory.

| O3 Flat bytes | Auction | Vesting | Escrow | Minting | Auction fee in lovelace |
|---|---:|---:|---:|---:|---:|
| CABOL | 1,829 → 1,628 | 270 → 268 | 368 → 368 | 353 → 353 | 90,355 → 80,868 |
| PasCard | 1,516 → 1,454 | 256 → 252 | 350 → 347 | 337 → 321 | 73,503 → 70,591 |
| AdaBasic | 1,501 → 1,420 | 256 → 252 | 358 → 347 | 379 → 368 | 72,896 → 69,053 |
| CardaLog | 1,418 → 1,356 | 256 → 252 | 401 → 385 | 353 → 345 | 69,795 → 66,951 |
| Karda | 1,688 → 1,456 | 256 → 252 | 364 → 348 | 324 → 321 | 81,992 → 71,347 |

The O3 Auction diff shows fewer integer literals and lambdas.
The number of `unBData` and `unIData` sites stayed the same.
These are static counts in the emitted UPLC. A loop can execute
one site many times.

| Auction | Integer literals | Lambdas | Cases | `unConstrData` | `unBData` | `unIData` |
|---|---:|---:|---:|---:|---:|---:|
| CABOL | 80 → 48 | 357 → 339 | 216 → 216 | 36 → 33 | 22 | 12 |
| Karda | 48 → 27 | 325 → 296 | 212 → 202 | 31 → 29 | 18 | 10 |
| CardaLog | 44 → 30 | 280 → 278 | 193 → 195 | 29 → 29 | 12 | 9 |

CABOL often took both projections of a decoded pair separately, then
passed values through curried calls behind a strict first argument.
A pair match now binds both fields. Later variables and single-use
literals can inline without moving an earlier argument. Karda repeated
numeric output reductions and carried unused positions through unique
searches. O3 shares scalar-parameterized transaction sums and products.
Unique searches keep the index when needed and still count every match.

The Auction gap to CardaLog fell from 411 to 272 bytes for CABOL and
from 270 to 100 for Karda. CABOL still validates its declared linkage,
bounds dynamic traversals and locates outputs by index. CardaLog remains
150 bytes and 5,348 lovelace above Pebble. Pebble’s Auction program
uses 87 cases and no `lengthOfByteString` tests. The current CardaLog
build has 195 cases and ten length tests. These counts describe
different validation and traversal strategies. They do not measure the
cost of any single check.

The CardaLog Vesting program went from 49 to 50 cases and from 64
to 62 lambdas. Moist uses 14 cases and Scalus uses eight.
The family checks exact field
spines and normalizes open, closed and infinite interval endpoints.
A strict constructor now returns the finite flag and adjusted time
together. The smaller family builds remain 53 bytes above Moist and
71 above Scalus, and just 22 lovelace above Pebble. PasCard retains
the lowest escrow fee at 18,080 lovelace.

Other O3 changes share partial integer builtins, reuse proven byte
length bounds, and remove redundant calls in Boolean branches.
Sharing Boolean reductions as Karda helpers increased execution costs
on two Auction settlements. Moving every fold exit outside its loop
regressed 19 accepting cases. Neither trial shipped. O1 retains inline
numeric reductions because sharing them raised costs on seven cases.

#### Earlier round from mint folds to strict decoders

The following comparison uses mint folds (`76016699d`) and strict
decoders (`8efdf9a25`).
All 40 builds got smaller at lower execution cost. None of the 140
accepting cases increased CPU or memory. The ranges below compare the
two rounds directly over 20 builds per level. The largest percentage
savings at O3 were in PasCard escrow on all four metrics. Its escrow
fee was the lowest among all 12 compilers.

| Level | Flat reduction | CPU reduction | Memory reduction | Fee reduction |
|---|---:|---:|---:|---:|
| O3 | 0.37–10.61% | 1.85–17.20% | 0.87–12.29% | 0.46–10.87% |
| O1 | 0.13–4.04% | 0.34–4.84% | 0.16–4.20% | 0.15–4.03% |

##### Escrow at O3 in the strict decoder round

| Compiler | Flat bytes | CPU | Memory | Fee in lovelace |
|---|---:|---:|---:|---:|
| CABOL | 390 → 368 | 9,853,841 → 8,966,659 | 39,641 → 36,908 | 20,422 → 19,232 |
| PasCard | 396 → 354 | 8,903,834 → 7,372,275 | 40,663 → 35,665 | 20,676 → 18,429 |
| AdaBasic | 400 → 362 | 9,095,834 → 7,752,324 | 41,863 → 37,566 | 20,935 → 18,919 |
| CardaLog | 443 → 406 | 9,353,091 → 8,009,581 | 42,366 → 38,069 | 22,875 → 20,902 |
| Karda | 406 → 369 | 9,095,834 → 7,752,324 | 41,863 → 37,566 | 21,199 → 19,227 |

The O3 cost traces reconciled with the evaluator in all 20 cases
in both rounds. For PasCard E1, context decoding fell from 2,224,297 to
1,944,040 CPU and from 10,424 to 9,660 memory. The profiler attributed
the remaining reduction to value handling (6,535,437 to 5,284,135 CPU
and 29,239 to 25,005 memory). The profiler classifies scopes by name,
so the region split is an estimate.

#### Shared lowering and validation

Transaction field selection uses a single cons match to obtain each
field and suffix. A single immediately unwrapped list keeps its direct
head projection, saving one byte and 68 memory units on the signature
and output guard probes. An adjacent variant dispatch can reuse the
tag and exact spine from a strict guard. Its payload decoder runs only
after validation. Proven Boolean decoder results can branch directly.
The prelude groups independent closed definitions, including partial
builtin applications, in evaluation order. Empty Data lists are literals.

Map counts and matched byte-key lookups now avoid intermediate lists
or option constructors. Mint folds capture each policy once and pass
raw fields to the step while preserving duplicates, reverse traversal,
indexes and eager inner-map validation. Debug labels and unique searches
retain the list representation. A single loop saved 2–3 more bytes but
increased cost on a 20-token map. The selected nested walks reduced
PasCard CPU on that probe from 70,336,576 to 32,380,810. Four programs
still visit all foreign entries. See the [larger map probes](../comparison/v3-bench/README.md#validation-outside-the-scored-vectors).

All five O3 auctions group independent builtin bindings in a single
CIP-85 constructor. O3 uses direct self-application when every use of a
shared fixpoint is a guarded step. This includes a fixpoint passed as
the first argument of a helper when every call and use can be checked.
That extension saved 8–10 more bytes on CABOL, AdaBasic, PasCard and
Karda escrow. CardaLog already used direct recursion. A repeated tag
check can reuse a successful check, but an explicit rejection must still
reach its error term.

Output and resolved-input quantity reads use PV11 `unValueData` and
`lookupCoin`. Noncanonical maps fail closed on these reads. User maps
and scoped mint lookups retain first-match semantics. For the benchmark, the context
builder omits zero balances in TxOut values. The before and after
rows and the seven reference rows use this same encoding. The archived
ecosystem snapshot retains its original inputs. In CU-167 the source
oracle accepts duplicate currency keys on a resolved input by taking
the first entry. AdaBasic, PasCard and Karda record the difference
when PV11 rejects that value. Separate user-map probes check both
orders of duplicate keys.

#### Regression and corpus checks

The [unscored probes](../comparison/v3-bench/README.md#validation-outside-the-scored-vectors)
show why the rankings need context. All five compilers at both levels
rejected wrong tags and extra fields in the vesting context and datum.
Both references accepted all four mutations. These probes do not
quantify the cost of the extra checks. All 214 probe expectations
matched, including the different behavior on malformed mint entries.

The current build matched 356 archived compilation outcomes without
fallback. All 286 CALL tests passed, including both new interval CPS
digests with the independent strict and inclusive comparisons intact.
The separate CALL execution and budget checks passed. The 31 changed
UPLC fixtures and 14 changed mapped programs all shrank. All 40 mapped
benchmark builds matched their scored Flat bytes. The source and
generated positions of all 56,215 mapped benchmark segments and 12,816
segments in changed map goldens were in range.

The integrated `dune runtest -j1` passed for backend, Karda, CardaLog,
AdaBasic, PasCard, CPS, unit and family datum suites. The Karda corpus
checker verified the 155-unit inventory and reran 22 selected batteries
covering numeric reductions, Auction and the large scripts.

The final Wave 4e replay at `ccf720a50` matched all 9,310 CABOL corpus
verdicts at default O3 and O1 against both the registered expectations
and the archived `9865d8420` compiler. All 155 units had batteries,
none fell back, and all 155 O3 scripts were below 16,384 Flat bytes.
The release binary matched the Wave 4e benchmark binary byte for byte.
With the [archived CLI configured](../USAGE.md), the sequential run used

```sh
CABOL_CIR_CLI="$PWD/_build_verify_release/default/src/cabol.exe" \
  timeout 10800 python3 -Bu scripts/test/test_cabol_cir_parity.py \
  --section corpus --require-lowered --require-batteries \
  --max-cir-flat-bytes 16383 --jobs 1
```

#### Corpus size limits at v0.2.0

All 735 measured O3 deployments from 720 compiled units were below
16,384 Flat bytes. The live corpus checks account for the other 55
units separately as recorded gaps. The CABOL parity check and
`make test-sibling-corpus-flat` measure raw script bytes using
`pluc --echo --output-format flat` and the battery parameters.
CardaLog CU-111 has eight deployments. Karda has eight additional
deployments from per-row overrides. Karda CU-128 has 508 bytes
of script headroom. Transaction overhead is additional.

| Compiler | Compiled units | Deployments | Recorded gaps | Largest | Flat bytes |
|---|---:|---:|---:|---|---:|
| CABOL | 155 | 155 | 0 | CU-062 | 13,630 |
| PasCard | 144 | 144 | 11 | CU-045 | 15,734 |
| AdaBasic | 130 | 130 | 25 | CU-062 | 4,772 |
| CardaLog | 144 | 151 | 11 | CU-176 | 15,762 |
| Karda | 147 | 155 | 8 | CU-128 | 15,876 |

All 432 verdicts on the seven formerly oversized scripts matched the
previous build. Karda CU-165 still rejects `ms-over-bound-nesting-diff`
where the source oracle accepts it. Across the 134 costed acceptances,
each used less CPU and memory. The percentages compare cost totals
per unit. All 99,487 mapped segments had valid source and generated
positions.

| Compiler | Unit | Strict decoders | Folds and widths | Calls and reductions | CPU change | Memory change |
|---|---|---:|---:|---:|---:|---:|
| PasCard | CU-059 Charli3 pull oracle | 16,426 | 15,125 | 15,651 | −7.13% | −7.86% |
| Karda | CU-128 MuesliSwap pools | 21,477 | 15,555 | 15,876 | −5.45% | −7.65% |
| Karda | CU-165 SundaeSwap | 17,215 | 11,300 | 14,479 | −5.91% | −9.49% |
| CardaLog | CU-171 Contract for difference | 42,073 | 14,921 | 14,608 | −3.56% | −3.19% |
| CardaLog | CU-174 Escrow with collateral | 17,258 | 14,240 | 13,692 | −4.02% | −3.65% |
| CardaLog | CU-175 Guaranteed coupon bond | 17,354 | 13,707 | 13,225 | −4.22% | −3.58% |
| CardaLog | CU-176 Contract for difference with oracle | 53,975 | 16,200 | 15,762 | −3.58% | −3.16% |

Three scripts grew in this round. The largest increase was CU-165
at 3,179 bytes. O3 tries local helpers when the normal result is at
least 16,384 bytes. It shares repeated code within a common scope,
keeps potentially failing computations at the original call sites,
checks exact encoded size and depth and stops once a script fits.

## Earlier snapshot (2026-08-23)

- **Compiler pipeline:** CABOL source → parser → AST → CPS transformation →
  `compile_from_cps` → UPLC + `uplc.map` sourcemap. **Single lowering path**
  (the `CABOL_LEGACY_COMPILE=1` parallel pipeline was removed 2026-08-21);
  backend diagnostics run on every compile.
- **All six Plutus V3 script purposes** are wired end-to-end: SPENDING,
  MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING.
- **Language surface:** MAP-OF declarations / MAP-NAME(KEY) lookup /
  PERFORM VARYING K,V IN MAP iteration, Constr pattern matching
  (`EVALUATE MATCHING WHEN CONSTR N … WHEN OTHER`), the generic Data
  destructuring CALL family (`data-constr-tag`,
  `data-constr-field-{int,bytes,data}`), and BLS12-381 / ed25519 / secp256k1
  signature primitives via FUNCTION syntax. See the matrix below for the
  full feature inventory.
- **Default optimization level O3 (2026-10-17):** all five compilers (CABOL,
  PasCard, AdaBasic, Karda, CardaLog) compile at O3 when no `-O` is given
  (ruling 6 of `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`);
  `-O0`..`-O3` and `--no-optimize` stay. At O3 a source map keeps about half
  its names; compile with `-O1` for full maps (ruling 25). Compile time at O3
  is a recorded follow-up (`lode/DEBT.md`, ruling 26).
- **Check classes (2026-10-17):** `--unchecked=ledger-context|fault-guards|purpose`
  and `--checked=CLASS|all`, plus one in-source form per language, turn
  classes of run-time checks off on the locked route (rulings 17 to 20;
  registers CBL-56, PAS-35, ABA-48, KRD-43, CLG-39). Default: every check on.
- **Protocol version 11 (2026-10-19):** all five compilers target Plutus V3
  at PV11 by default (user decision in
  `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`, Open
  decisions). The UPLC AST carries the 1.1.0 `case` term and the
  `dropList` builtin (CIP-132); at O3 only, `ifThenElse` with a
  Bool-known condition becomes `case` and 3+ nested `tailList` become
  `dropList` plus the failure-preserving final `tailList`. Measured
  against the run-3 baseline: verdicts unchanged on all 201 rows, total
  CPU -22% (-20% to -25% per language). PV11b-r2 (2026-10-20): pair
  destructuring at the binder (2+ total projections, 1+ unconditional;
  lone projections stay builtins) plus the unblocked list-case rewrite;
  measured against pv11/final-r2 on all 201 rows with identical
  verdicts: accepting fees -3.5% to -13.2% per language, no program
  rises, tracer exact on 84/84 accepting rows.
- **Interval semantics are Plutus-correct (2026-08-21):** upper bounds are
  exclusive in `before`, and the Interval closure booleans are honored
  end-to-end (kernel, CPS, residual walks).
- **Reference evaluator (`eval_reference`):** full builtin arity table plus
  the division family with Haskell `div`/`mod` semantics
  (floor + sign-of-divisor, matching UPLC `DivideInteger`/`ModInteger`) and
  bitwise/bytes/hash builtins; unsupported crypto builtins are named, not
  silent `-1`.
- **Purpose gating:** `Backend_input.purpose` is load-bearing — `residual_c01`
  is gated and `purpose_gate` fails closed (2026-08-21).
- **Source maps:** unambiguous module names after the 2026-08-21 rename
  (writer in `uplc/`, reader in `backend/`); the dead `common/` map systems
  and the orphan `named_debruijn.mli` were deleted (binder-discipline gap
  recorded as DEBT-SUB1).
- **Scratch dirs:** `SCRATCH/` is gitignored (2026-08-21); no product receipt
  in `lode/` depends on untracked scratch paths.
- **Language family:** PasCard / AdaBasic / Karda / CardaLog all lower
  through the same substrate (`cabol.kernel` + `cabol.backend`); current
  readiness, claim boundaries, and suite counts live in
  `lode/language-family/LANGUAGE-READINESS.md`.
- **Blaster formal corpus:** 0/24 currently product-closed. All 24 prior proof
  receipts bind older CABOL source hashes and predate the sealed v2 proof-log
  provenance boundary. The machine registry classifies them as stale historical
  evidence. Editing a legacy top-level `cabolHash` cannot make one current; only
  a fresh stamped proof run can create a current receipt. A current v2 receipt
  also requires a fresh Theorems object and the eligible runner's terminal
  completion record from the same bounded log. It seals every manifest proof
  input and each post-patch dependency source tree. Failed attempts are archived
  separately and never overwrite the canonical Valid receipt. Evidence accepts
  only the exact current-flake Nix proof-tools output. Nix vendor path locks are
  sealed as final source trees bound to the manifest-declared pins.
- **Midnight/ZKIR:** second compiler target. The 2026-09-30 R12/R13 S7
  readiness inventory is a historical snapshot; current deployment, product
  qualification and map-emission continuation are recorded below and in
  `lode/MIDNIGHT_NEXT.md`.
- **Midnight docs-state refresh (2026-11-14, verified at HEAD):** ZKIR v3
  is opt-in behind `--ir-major 3` / `--zkir-version 3.0.0|3.1.0` /
  `--ledger-version 9.1.0.x` (`CABOL_MIDNIGHT_IR_MAJOR`,
  `CABOL_MIDNIGHT_ZKIR_VERSION`, `CABOL_MIDNIGHT_LEDGER_VERSION`,
  `CABOL_MIDNIGHT_IR_MINOR`); default stays v2 (`2.1.0` / `8.0.3`).
  v3 JSON (`{"version":{"major":3,"minor":0}}`, typed `%in`/`%v` inputs,
  `copy` immediates) is rendered by
  `Direct_zkir_emit.official_text_json ~ir_major:3` and serialized by
  `Zkir_binary_emit.serialize_json_text` (`midnight:ir-source[v3-generic]:`);
  v9 line pins `@midnightntwrk/ledger-v9` `9.1.0.1` with fixture
  `test/midnight_product/fixtures/profile-v9-zkir-v3.json` and coverage
  in `test/test_midnight_zkir_v3_ledger_v9.ml`. Bounded
  `PERFORM VARYING` / `UNTIL` loops with disclosed ledger effects are
  covered by [r7_ledger_loop.cabol](examples/midnight/r7_ledger_loop.cabol)
  and `test/test_midnight_ledger_loop.ml` (no `src/midnight/loop_unroll.ml`
  exists; lowering lives in `src/midnight/direct_zkir_emit.ml` plus the
  exec-IR path). Map coverage: `MAP-READ-JS` (`insert_and_read`,
  `read_balance`), `MAP-INSERT-ABI` (`update_balance`),
  `MAP-DATA-INSERT` (`update_registry`, `USAGE DATA` `Field` value
  transcript-bound via `src/midnight/direct_zkir_emit.ml` with goldens
  under `test/golden/midnight/map_*`), and `MAP-DATA-READ`
  (`insert_and_read_registry`, `read_registry`); the M4 replay bundle is
  `test_midnight_map_insert_positive_bundle`. The Rust proof adapter
  (`src/midnight_audit/proof_adapter/src/map_registry.rs`
  `enrolled_map_boundaries`, `lookup_enrollment`, `map_request.rs`,
  `map_adapter.rs`) enrolls six boundaries: `MAP-READ-JS`
  (`insert_and_read`, `read_balance` under `c1-bytes32-uint64-v1`),
  `MAP-INSERT-ABI` (`update_balance`, `insert5`, `[]` under
  `c1-bytes32-uint64-v1`), `MAP-DATA-INSERT` (`update_registry`,
  `insert5`, `[]` under `c1-bytes32-field-v1`), and `MAP-DATA-READ`
  (`insert_and_read_registry`, `insert5-read4`, `Field`; `read_registry`,
  `read4`, `Field`; both under `c1-bytes32-field-v1`), with
  `test/golden/midnight/map_insert_abi/zkir.update_balance.zkir.golden`,
  `test/golden/midnight/map_data_insert/zkir.update_registry.zkir.golden`,
  and `test/golden/midnight/map_data_insert/zkir.update_registry.bzkir.golden`
  committed as repository goldens whose SHA-256 digests are pinned in
  `UPDATE_BALANCE_ENROLLMENT` and `UPDATE_REGISTRY_ENROLLMENT` in
  `src/midnight_audit/proof_adapter/src/map_registry.rs`, leaving only the
  `prover-key` and `verifier-key` slots on deterministic
  pending-certificate placeholders
  (`cabol-midnight-map-adapter:v1:pending-controller-certificate-digest:<contract>:<circuit>:<slot>`
  with `<slot>` in `{prover-key, verifier-key}`, plus `bzkir`/`zkir-text`
  documented for the helper) for the two standalone insert rows so
  uncertified runtime bundles fail closed (other triples fail
  `map-enrollment-missing`). Both native `Field` (`ZK-FIELD-ELEMENT`) and
  scalar `USAGE DATA` (`Field`: public input, `identity<Field>`,
  `GOBACK RETURNING` for `Field` exports, `=` / `<>`, conditional
  selection, `MOVE`, disclosed scalar ledger writes, disclosed map value
  inserts, `includes` needles on `Vector<Field>`, branch-selected disclosed
  `Field` ledger writes, and branch-return-reject on `Field`) lower on the
  direct-ZKIR path, with `official-irsource-assign-type-mismatch` and
  `official-irsource-return-type-mismatch` guarding all wires at the IR
  emitter boundary; `Expr_data_constr_call` / `WHEN CONSTR` /
  `data_constr_*` extraction stays fail-closed with
  `official-irsource-data-constr-semantics-not-lowered`. Rejection layers: a
  CABOL source author hitting arithmetic/ordering on `USAGE DATA` fails at
  the lowering/plan stage with `unsupported-binary-numeric-operand-type`;
  cross-type assignments and `IDENTITY` operations between `USAGE DATA`
  (`Field`) and numeric `PIC 9(...)` items (`Uint<64>`) fail at the
  frontend with `MIDNIGHT-TYPE-001` / `MIDNIGHT-TYPE-002`, while
  cross-type `GOBACK RETURNING` (returning a `USAGE DATA` item from a
  `Uint<64>` entry or vice versa) fails at the frontend with
  `MIDNIGHT-GOBACK-001` (`Midnight_ir.return_type_for_body` via
  `goback_return_type_diagnostic` validates `GOBACK RETURNING` against the
  entry's inferred return type and emits `MIDNIGHT-GOBACK-001`); the
  emitter codes `official-irsource-data-boundary-semantics-not-lowered`
  and `official-irsource-{assign,return}-type-mismatch` defend direct IR-level
  inputs. `Map<Bytes<32>, Field>` (capability `c1-map-bytes32-field-v1`, `MAP-DATA-INSERT`,
  audited via `Direct_executor_template.validate_field_map_audit` and
  `Midnight_map_policy`) now has full C1 query-shape parity (`insert-unit`,
  `present-read` returning `Field`, `insert-present-read` returning `Field`,
  including multi-entry contracts combining all three shapes on one cell)
  supported end-to-end across all five languages
  (`CABOL`, `AdaBasic`, `PasCard`, `Karda`, `CardaLog`) for source checking,
  `prepare_map` / bundle compilation, ZKIR v2 (`--ir-major 2`) and ZKIR v3
  (`--ir-major 3`) `.zkir` / `.bzkir` artifact emission, Rust audit
  proof-adapter enrollment for standalone `insert-unit` (`c1-bytes32-field-v1`;
  `Field` reads prove via Direct ZKIR transcript + JS/product runtime), product
  CLI runtime argument encoding
  (`Midnight_product_values.encode_arguments`), and the JS runtime
  (`runtime/midnight/values.mjs` public-argument codec,
  `map-capability.mjs` derivation, `abi.mjs` loading, `call` checkedCall,
  `read` map readback, `describe`). Witness-guarded private ownership
  (`c3-map-guarded-bytes32-field-v1`: `GET-LOCAL-WITNESS` + `bboard:pk:`
  `persistent_hash` + key equality guard) covers `Map<Bytes<32>, Field>`
  (`guarded-insert-unit`, `guarded-present-read`,
  `guarded-insert-present-read`, plus unguarded cell-0 helpers) across all five
  frontends, the JS runtime (`abi.mjs`, `map-capability.mjs`), and ZKIR v2 and
  v3, pinned end to end by `Frontend_cli` composition bundles. The scalar value
  codec stays closed on
  `raw-data` (only public `Field` arguments for the enrolled field map decode
  via the sanitized scalar; `valueFieldByteWidths: [32]` pinned by
  `test_midnight_field_map_three_entry_end_to_end` with `ir_source_ready` and
  `[]` blockers on v2 minor 0/1 and v3). Arithmetic credit/debit RMW
  (`c2`/`c3` `Uint<64>`) and multi-key/cross-cell value transfers
  (`c4`/`c5`/`c7`/`c8` `Uint<64>`) remain `Uint<64>`-specific (`Field` has no
  ordered non-negative balance subtraction); arbitrary `member()` / nested maps
  stay out of scope. Both `c1-map-bytes32-field-v1` and
  `c1-map-bytes32-uint64-v1` admit `insert-unit`/`present-read`/`insert-present-read`,
  including multi-entry contracts combining all three shapes on one cell,
  supported standalone and
  multi-entry across all five frontends for ZKIR v2 and ZKIR v3; the product
  CLI hardens the `Map<Bytes<32>, Field>` storage-row invariant
  (`Midnight_product_values.encode_arguments`) and the JS runtime checks the
  enrolled capability on load (`abi.mjs`), with `Frontend_cli` bundle
  compilation covering both capabilities end to end. `Mzkr_readiness_inventory`
  is synced with October MRE map capabilities, scalar `USAGE DATA` (`Field`), and
  opt-in ZKIR v3 / `ledger-v9`. The 4 sibling frontends
  (`AdaBasic`, `PasCard`, `Karda`, `CardaLog`) and `Frontend_cli` now have
  ZKIR v3 (`--ir-major 3` / `~ir_major:3`) test coverage under
  `test/midnight_family/`.

## Midnight product integration and qualification record

The core product workflow is implemented and integrated into
`integration/corpus-idiomatic-translation-20260917`.
The default backend is `direct-zkir`; the previous selector and serializer flag
are deprecated input aliases. Ordinary compilation publishes a checked immutable
bundle with `proofVerified: not-requested`. Explicit replay keeps proof verification
separate. Source/bundle check, deploy, contract call/read/describe and transaction
status/resume are implemented. Local cancellation uses exit4; actual chain failure
uses exit6. Accepted fixes retain the approved existing-test corrections.

The qualification checkout is `midnight/product-final-composition-20261004`
at `0658ea07d09765223710ef8566ba1141732f1408`. Its production source tree is
`dddb6be00e45ccb201c99f15bad6c17c835eb429`. The composed source checks passed:
61 OUnit cases and native/bytecode digest consumers; affected product, CLI,
compatibility, property, schema and walkthrough checks; and the installed shared
library's native/bytecode consumers plus missing-provider rejection. Counts
retain their individual execution scopes. The unchanged 900-second legacy guard
passed all 21 source invocations in 498.811813 seconds. Its intended compile
exits remain 1; this guard does not make the legacy proof trust gate green.

The final native compiler is
`/nix/store/1bgvirg8x4k4hzcndj6j7rb54k9lq8bk-ocaml5.3.0-cabol-0.1.0-midnight-product`.
Fresh installed acceptance passed 11 runtime checks, 12 offline steps, six SDK
composition checks, and 18 replay steps with three verified local proofs.
Fresh local devnet acceptance passed 42 steps: five distinct confirmed
transactions, nine public reads and three later status/resume observations.
The board and scalar bundles bind that exact compiler, source and toolchain.
Historical `wq1vhb4khiwjgfbx2nlpz190a74hf6rk` receipts retain their older scope.

The existing Digestif C provider is now selected for common digest APIs.
Paired native/bytecode, linking and artifact checks passed. All 33 measured
artifacts are byte-identical. The matched local SHA measurement fell from
46.946529 to 4.891237 seconds; summary time fell from 49.228467 to 7.697591.
The separate compile-time reduction remains unattributed. This one local pair
does not establish a general platform speed claim.

Runtime `vi0hnwcn3amisxh8lz8cb2yzhp98qw1k-cabol-midnight-runtime-1.0.0`
and its closure/test inputs are unchanged. Independent audit
`REVIEW-CURRENT-MINIMAL-REMAINING-GATES-1.json` accepts scoped carry-forward of
its195 Node tests and installed11/singleton checks with exact closure binding.
It does not require repeated runtime rebuilds or unchanged suites for controller
documentation changes. Fresh affected compiler checks passed at their recorded
source pins; earlier acceptance results retain their original identities.

Preprod all-three wallet readiness and spendable funding remain unverified.
The latest260-row four-stream observation ended incomplete with a native OOM
signature; it establishes neither cause nor readiness. The allocation mock helper
passed independent19 tests. Its separate PUBLIC synthetic native capability test
passed2 tests on Node24.1.0/V8 13.6.233.10-node.16. Fresh review accepts only
the callback API and numeric schema facts. It does not establish wallet readiness. Allocation
profiling remains an optional investigation. Full-plan preprod smoke still needs
its separate live scope and prerequisites. Mainnet is rejected and unqualified.
Authorized visual QA was unavailable; 17 walkthrough/source checks retain their
scoped acceptance. Static checks do not establish rendered layout quality.

The detailed current schedule and immutable evidence references are in
`lode/MIDNIGHT-PRODUCT-WORKFLOW-STATUS.json` and
`lode/midnight-product-work-orders/H-remaining-gates-current.json`.
Archived raw reports, external reviews and earlier results are preserved under
`lode/critical-review/midnight-product-implementation-2026-10-03/` and Git history.
Final source/evidence/documentation reviews are accepted. The original checkout
was safely fast-forwarded to `953bf4984`. Controller merge `3ffb48abb` preserves
original `72038faa` and all 14 outstanding path updates with exact protected inputs.
Tracked files and the index are clean; all four unknown untracked files remain.
No required core implementation work remains. Preprod/mainnet/visual qualification
remains conditional. Nothing was pushed.

The direct native route also has earlier deployed-source records: G4 completed
a compactc-free local-devnet cycle on 2026-10-01, and G5 completed a
compactc-free public-preprod cycle on 2026-10-02 (blocks 2796106, 2796110 and
2796114). The installed-product candidate `0658ea07d` passed its recorded
local-devnet workflow; its later installed-product preprod wallet sync/funding
gate remains incomplete. These scopes are distinct. G4/G5 evidence and the
exact deployed G5 source are preserved in their dossiers.

Map status reflects the October MRE: the claimed upstream named membership
binding fields were absent; reads use public transcript operations and
verify-mode replay. The October 14 native batch binds the complete ledger cell
and byte encoding, executes the pinned independent VM, and verifies both exact
C1 map circuits against captured SDK final statements. The public ordinary
runtime path now accepts the exact opt-in C1 subset. All five installed
language routes pass native SDK qualification against the observed official
proof-server 8.0.3 (20 proofs), with a renamed PasCard source adding two proofs.
The installed CABOL C1 map completes a fresh local-devnet cycle with three
confirmed transactions and actual indexer readback. Current installed
Boolean checks and board/scalar offline/SDK/replay compatibility gates pass.
Generic DATA, member source syntax and unrestricted multiple-cell promotion remain future
slices. The separate persistent self-hosted public-Preprod stack on
`midnight/preprod-selfhost-20261014` passed startup/authenticated SQL and
node/indexer genesis plus HTTP/WebSocket checks. On October 15 the user stopped
all eight services and Docker Desktop to reclaim memory; persistent data remains.
Before shutdown Cardano reported 82.55% sync, db-sync block 3751009 dated
August 4, 2025, and Midnight best 0. The latest public-Preprod map run still needs
current provider/SDK qualification, recovered-wallet readiness and a chain cycle.
The Kalxas–Midnight adapter spec received independent and Astra acceptance;
implementation work continues separately in Kalxas. On return, check its current
implementation/evidence before choosing the provider or restarting Docker.
For resumed work, start at the
[current pickup](MIDNIGHT_NEXT.md#current-pickup-2026-10-28).
The October 28 check retains the qualified compiler/runtime identities and
passes all 35 installed source checks again; the current Kalxas funded wallet
and reference-readiness failures still prevent the required live CABOL cycle.
On October 15, C2 full-Uint64 accounting passed 65 real native contract proof
verifications across all five frontends, including swapped-proof refusal.
The SDK WASM strictness flag alone does not verify contract proofs in the
pinned build; these new results use the separately built official native
ledger verifier with `proof-verifying` enabled. Independent historical Rust
`vk.verify` results retain their original scope. The public `--prove` route
also passes a four-call C2 cycle on the unmodified installed runtime, with
encrypted evidence and actual native verification. C3 privacy/map passes
fifteen native verifications across all five languages. C4 atomic transfer passes
fifty-five, including actual SDK preflight overflow probes with zero writes.
C5 transfer between two ledger maps passes seventy-five and the same zero-write
overflow controls. The first bounded-vector CABOL slice passes nine native proofs, with
fixed two-element Uint64 public inputs, static indexes and scalar state/results;
malformed and sparse inputs refuse before proving. Astra's final bounded review
accepts the integrated batch with F1–F5 closed. Family and affected runtime/backend
checks pass. The two loop-wire assertions recorded at that handoff were resolved
on October 16 with corrected unique-wire predictions and actual executor value
checks; see GAPS.md. That checkpoint stopped its owned proof server.

On October 16, the new immutable installed compiler/runtime packages qualify
all 35 C2–C8/language combinations through public source check, compile and
`check BUNDLE --prove`: 205 actual native call verifications and 90 local ledger
readbacks. C7/C8 are separately derived privately guarded transfer capabilities;
the existing C1–C5 meanings and map opt-in remain. All five languages support
the bounded pair input, direct element returns and direct Uint64 scalar ledger
read-after-write returns. Post-write guards, captures, computed returns and
Boolean returns retain the native ordering refusal. General collections and
vector storage/witness/results remain outside this slice. The canonical reports
preserve the two incomplete driver runs and the focused runs that complete
their missing cells; no incomplete report was relabeled complete.
The installed source-only smoke target now checks all 35 C2–C8 routes without
a profile or prover. Current usage docs link each frontend's C6–C8 examples
and preserve its indexing convention. Offline Kalxas admission controls now
reject an unready indexer and mismatched owner receipts before contract work;
these controls remain separate from live integration qualification.
The final handoff, remaining Kalxas lifecycle gate, limits, replay commands and
owned-service state live at the top of MIDNIGHT_NEXT.md. Docker stays off.
The local qualification indexer remains a distinct local-devnet service.
All five Boolean and approved privacy references pass public native
compilation, SDK state cycles and two local proofs per reference. Current scope,
commands, public evidence and remaining gates live in `lode/MIDNIGHT_NEXT.md`.
The section retains historical 2026-10-04 installed-product results alongside
the current 2026-10-14 map qualification; those records use distinct sources
and tool qualifications.
Historical deployment and readiness records above remain tied to their original
sources and tool pins. `SCRATCH/` is disposable; durable captures are tracked in
`lode/critical-review/`.

## Blaster dual-path vocabulary and registry

> - **product-closed** — Make/product gates prove generated
>   `CabolBlaster.Theorems` (or an emitted deep path wired into those gates)
>   from the CABOL `VERIFICATION DIVISION` obligation path.
> - **pattern-closed** — hand deep-pin under `test/blaster_*_deep_pin/`
>   proves residual ↔ model + pattern TheoremsDeep; **not** the generated
>   product obligation unless a refinement theorem is wired.

**Honest registry: productClosedCount = 0/24** (2026-08-23). The former
24/24 result remains valid only for the source hashes named by its 2026-08-06
legacy receipts. Later source edits changed every corpus fixture, and those
receipts have no sealed post-generation provenance, so none can close the
current sources. The seven residual-bank deep proofs
remain pattern evidence, but their product rows are stale too. The status
registry is **machine-derived** — `lode/BLASTER_STATUS.{json,md}` via
`make blaster-status`; `make test-blaster-status` checks it without rewriting
tracked files. Do not hand-edit status tables. Anti-fake-close rules remain:
residual without `universal_lift` cannot product-close; pure-ACCEPT bank
residuals cannot product-close; vacuous models cannot close. Rebuild fresh
proof receipts before restoring any product-closed row.

## Recently shipped

### 2026-11-25 — CardaLog review-r25 REVISE B1-B5 (lane 94 r27, shipped)

Closes the r25 corpus findings. B1 purpose-gates `bounded_auth`,
`shared_paid_to`, `shared_signer_count` on Spending (the r25 rewrites
accepted Minting/Rewarding the originals reject; Minting/Rewarding
reject cells in `test_locked_retired_examples.ml`, 31/31 with the N3
distinctness rows). B2 re-ports the FC06 claim faithfully
(Spending-only, raw-bytes redeemer, enrolled buyer, deployed hashlock
from `claim.params.json`; `test_fc06_claim_faithful.ml`, 25/25 on the
original's data). B3 restores the `--flagship fc01|fc03|fc05` success
pins on a locked module (exit 0, GEN-8 warning, byte-identical .uplc
and .map; unknown value refused). B4 moves the K-04 leg-order cell to
the locked FC02 port in both orders and removes the false WO-K:8 gap
(`redeemer_as_bytes/2` ships) and its DEBT row. B5 decides R1/R2
per entry clause on the artifact at every -O level (erased-head single
probes reusing the classifier): multi-clause programs with an
unconditional clause warn anywhere, and purpose-agnostic R2 programs
with unconditional bodies warn too (controller ruling); USAGE and
CLG-40 corrected. Nonblocking N3 re-ports `shared_signer_count` to the
natural declarative count (N2 old-line-syntax dead facts left to the
controller backlog). Evidence: purpose-evidence 14/14; tracked-source
sweep 556 cells (278 sources x default/-O1) with 8 byte-moves confined
to the 4 intended files; route sweep 775/775 HOLD, 0 REGRESS; suites
`@test/cardalog/runtest --force` 103/103 OK and `@test/family/runtest
--force` 4/4 OK; native-identity, parity-audit, coverage self-test +
audit all exit 0; whole-tree `dune build @install -j 1` exit 0. Census
re-pinned for the 4 changed sources (cell evidence regenerated; 8
policy_roots re-pinned after the r26 SPEC-count re-pin).

### 2026-11-25 — CardaLog CLI spelling, governance audit, purpose evidence (lane 94 r26)

Attached `-O0`/`-O1`/`-O2`/`-O3` restored in shared
`extract_optimization_flags` (all four hand-rolled CLIs accept them
byte-identical to the split twins; CABOL unchanged). Field-index audit
of every CardaLog purpose/governance read vs Plutus V3: no
deposit/index confusion; one declaration-only fix (`tx_info` pos1
reference inputs are `tx_in_info`). Seven new locked-library
governance readers and seven `examples/cardalog/` per-purpose evidence
programs (real conditions on authentic V3 encodings, pluc exit-6
rejects, mutants fail, R1 `CLOG-W3105`), pinned by
`test_purpose_evidence.ml` (`make test-cardalog-purpose-evidence`).
`test/cardalog` (102 suites) and `test/family` green uncached; 271-source
default/`-O1` sweep 542 cells 0 moves vs r25 HEAD; ledgershape route
sweep 212 programs / 12256 rows 0 head-vs-base mismatches; census
re-pinned at 160 sources (CardaLog frontend 22).

### 2026-11-24 — CardaLog older-route retirement (lane 94 r25)

Only the locked surface ships: locked modules (`:- module …`) through
the `cardalog` executable (`check`, `compile`, `cost`, `map`). Every
older route refuses with located `CLOG-SURFACE-RETIRED` (no artifact);
the OCaml library is internal (ADDENDUM 15). Six tracked examples
rewritten to locked modules with value proofs (accept/reject at default
and `-O 1` on original-shaped data through the pinned pluc; corrected
in r27 — see the 2026-11-25 r27 section: the B1 purpose gates and the
B2 faithful FC06 parameterised port); three recorded gaps (GEN-9:2
locked `plan`, WO-K:8 bare redeemer bytes — removed as false in r27
B4, B05:8/11 narrowing source-map attribution — `lode/GAPS.md`).
`test/cardalog` (101 suites) and `test/family` green; 271-source
default/`-O 1` sweep: 210 byte-identical, 12 rewritten-example diffs,
14 retired-fixture flips, 102 refusals now carrying the single code.

### 2026-11-29 — Phase 3 docs & release-notes prep (verified base `53da77f9c`)

Status table for the v0.1.0 release prep. "Verified" means present in
the tree at `53da77f9c` (lane 94 r17 merge HEAD); "awaiting" means
newer lane revisions on unmerged branches, not yet landed.

| Area | Verified on `53da77f9c` | Awaits final landing |
|------|-------------------------|----------------------|
| CABOL (lane 86) | Single lowering path, all six Plutus V3 purposes wired, O3 default / PV11 / check classes (see Current state) | **Whole lane unmerged**: r31 CABOL per-purpose evidence (`examples/cabol-purpose-evidence/`, `make test-cabol-purpose-evidence`) + governance field audit, red-pin re-pins; r32–r33 linearizations, integer/subscript order, B8 docs |
| PasCard (lane 88) | r19 route-sweep baseline: 775 HOLD; CU-201/CU-012/CU-125 now parse + compile (value-checked, sha re-pinned) | r35 bite evidence, coverage repins, record cite-fix batches |
| AdaBasic (lane 99) | r13–r14a D2 residue closed at `-O1`, FC05 Claim ceilings re-pinned, other languages byte-identical | r33 PARTIAL rewrites (CU-136/CU-146/CU-089 et al.), STATUS + RELEASE-NOTES regen |
| Karda (lane 90) | r17–r21 FAM-1 retirement flip ON; 15 corpus-idiomatic units rewritten (13 recorded-gap refusals; CU-129 39/40; CU-201 KARD-E2800 gap) | r39–r40 reviewer-probe regression suite, battery fixes, STATUS + RELEASE-NOTES regen |
| CardaLog (lanes 94/91) | r17 count/sum aggregates (value-exact, ~16k pluc evals), E3103 range restriction, G_equal producer fixpoint | r25 older-route CLI retirement (`CLOG-SURFACE-RETIRED`), retired sources rewritten to locked modules, tests moved to locked surface |
| Blaster formal corpus | `formal proofs: none current` (0/24 product-closed; registry machine-derived via `make blaster-status`) | Fresh stamped proof runs (only they can create current receipts) |
| Corpus tallies / integrated gates | Interim: 775-row sweep HOLD (lane 88 r19) | Final 3-class tallies ("fidelity on source-shaped data") and final integrated gate results — `[PENDING FINAL LANDING]` in `RELEASE-NOTES.md` |

### 2026-11-29 — docs-prep r5: verified milestones recorded (all `[PENDING PHASE 3/3.5 LANDING]`)

Lane-branch results verified 2026-11-29 and recorded in
`RELEASE-NOTES.md` / `lode/GAPS.md`; none are landed on the integration
head, so every tally below stays `[PENDING PHASE 3/3.5 LANDING]`.

- **`main-red` 253/253 examples** (`fix/main-red-cbl38-examples`,
  `76eb415ff`): 251/253 direct `cabol compile -O 1` plus the 2
  slow-file recompiles (CU-044 76 s, CU-132 821 s), all
  `pluc --parse-only` clean; worktree clean before/after.
- **xlang `-O1` depth sweep 465/465** (155 corpus units ×
  pascard/abas/karda, all level `O1`): 373 OK, 92 named refusals
  (compile exit≠0, `NO_ARTIFACT`), 0 flat FAIL, 0 timeouts; per-language
  coverage 155/155/155.
- **PasCard lane 88 r36 senior ACCEPT** (HEAD `931fb1307`): both r35
  blockers closed (zero non-PasCard drift across 153 LIMITATIONS files;
  all 11 false rows true against sha-pinned originals); static checker
  PASS incl. 29-battery keeper re-run; 80/87 corruptions bite.
  Non-blocking pre-landing items recorded in the review (stale
  bite-evidence file, 9 ambiguous bare-basename cites, a01 wrong-reason
  bite, hard-coded lane base in the main-match gate).
- **AdaBasic lane 99 r35 senior ACCEPT** (Claude Fable 5.1, HEAD
  `62b9d43c6`): release gate `make
  test-adabasic-corpus-records-reverify --check --reverify` exit 0,
  `PASS: 155 units, 15 batteries`; all 925 non-AdaBasic sections across
  158 corpus `.md` files byte-identical to base `53da77f9cf`.
- **Option B 5-compiler Midnight wrapper alignment audited**
  (flake-release R2, release `65af709de` vs Midnight `bccf368fc`): all
  five compilers build and run, but the Midnight wrapper env lands on
  `cabol` only — one `nix/cabol.nix` wrap-loop restoration (+ one
  `flake.nix` comment correction) lands with the release lane. No
  worktree file changed by the audit.

### 2026-11-29 — Phase 3 docs & release-notes prep (verified base `53da77f9c`)

Status table for the v0.1.0 release prep. "Verified" means present in
the tree at `53da77f9c` (lane 94 r17 merge HEAD); "awaiting" means
newer lane revisions on unmerged branches, not yet landed.

| Area | Verified on `53da77f9c` | Awaits final landing |
|------|-------------------------|----------------------|
| CABOL (lane 86) | Single lowering path, all six Plutus V3 purposes wired, O3 default / PV11 / check classes (see Current state) | **Whole lane unmerged**: r31 CABOL per-purpose evidence (`examples/cabol-purpose-evidence/`, `make test-cabol-purpose-evidence`) + governance field audit, red-pin re-pins; r32–r33 linearizations, integer/subscript order, B8 docs |
| PasCard (lane 88) | r19 route-sweep baseline: 775 HOLD; CU-201/CU-012/CU-125 now parse + compile (value-checked, sha re-pinned) | r35 bite evidence, coverage repins, record cite-fix batches |
| AdaBasic (lane 99) | r13–r14a D2 residue closed at `-O1`, FC05 Claim ceilings re-pinned, other languages byte-identical | r33 PARTIAL rewrites (CU-136/CU-146/CU-089 et al.), STATUS + RELEASE-NOTES regen |
| Karda (lane 90) | r17–r21 FAM-1 retirement flip ON; 15 corpus-idiomatic units rewritten (13 recorded-gap refusals; CU-129 39/40; CU-201 KARD-E2800 gap) | r39–r40 reviewer-probe regression suite, battery fixes, STATUS + RELEASE-NOTES regen |
| CardaLog (lanes 94/91) | r17 count/sum aggregates (value-exact, ~16k pluc evals), E3103 range restriction, G_equal producer fixpoint | r25 older-route CLI retirement (`CLOG-SURFACE-RETIRED`), retired sources rewritten to locked modules, tests moved to locked surface |
| Blaster formal corpus | `formal proofs: none current` (0/24 product-closed; registry machine-derived via `make blaster-status`) | Fresh stamped proof runs (only they can create current receipts) |
| Corpus tallies / integrated gates | Interim: 775-row sweep HOLD (lane 88 r19) | Final 3-class tallies ("fidelity on source-shaped data") and final integrated gate results — `[PENDING FINAL LANDING]` in `RELEASE-NOTES.md` |

### 2026-11-24 — AdaBasic non-txid dead-width gate (lane l99 r26)

ADDENDUM 12(1) on non-txid fixed-width ledger fields: the only live
class is the `ByteString` policy (28 bytes) and token-name (at most 32
bytes) operands of the value legs. `ABAS-E2318` refuses
compile-time-known values of other widths at check time (default and
`-O1`, `check` and `compile` alike), located, with no artifact; quoted
literals keep `ABAS-E2255`/`E2256`, right-width known values and
ledger/datum reads are unchanged. Everything else is closed by
construction (nominal `PaymentKeyHash` slots, `ABAS-E2317` txids,
literal-free credentials, strict `SHA2_256_EQ` digest) or has no surface
read (datum hashes, pool ids, script hashes, stake-key bytes; no length
view). Matrix: 122 cells x default/`-O1`/`check` x BASE/HEAD = 732
rows, 0 failures; all 227 tracked `.abas` byte-identical or
same-refusal vs r25 HEAD (0 moves). `test_r26_width_slots.ml` (20
cells, incl. Eval + pluc value proofs of the sanctioned spelling).

### 2026-11-24 — AdaBasic docs true under ADDENDUM 15 + R2 warning (lane l99 r25)

Closes the Opus review r22 REVISE: B1 is not a release blocker (the
`cabol.adabasic` library is internal), but the docs now say so
plainly — README, USAGE and these rows state the release surface is
the `adabasic` executable only, the library is internal/unsupported,
and the CLI refuses every older surface
(`ABAS-SURFACE-RETIRED`/`ABAS-CLI-LEGACY-RETIRE`); the teaching
builders stay for tests. R2 (`ANY CONTEXT`) scripts whose body accepts
unconditionally warn `ABAS-W2406` like R1 (pluc-proved
accept-everything on every well-formed ledger transaction; purposeful
scripts silent; artifacts unchanged). N2 (generic retirement text),
N3 (facade filename) and N5 (stale `compile_program` comments) fixed.

### 2026-11-24 — AdaBasic older route retired from the CLI (lane l99 r22)

Controller ruling B1 option (a), ADDENDUM 12(3): no older route ships in
the `adabasic` CLI. The `Surface` Legacy_program arm retires every
older `PROGRAM` source with located `ABAS-SURFACE-RETIRED` (facade
locations where the facade recognizes the route, `Surface` head
otherwise), no artifact; lane r22 removed the retired-route compile
entries behind it (cardano-policy lowering with its `ben`/`abc123`
hole, the FC03 count/signer lowering, the teaching `Basic_ir`
compile/eval entries and the C01 wrappers). Facade legs retirements
name the older PROGRAM surface generically (N2); a BOM/control
character before `CONTRACT` routes canonical so the parser reports it
located (N3). Teaching cells in `test/adabasic` converted to
retirement pins or kept-entry pins; installed API baselines re-pinned.
Older-only capabilities without a forward twin (MAP/TX_OUTPUTS/
SC.OUTPUTS walks, `FOR EACH` aliases, byte-identical-UPLC sugar
equivalence, teaching host-fold eval) are recorded gaps
(`lode/GAPS.md`). (Lane l99 r25, ADDENDUM 15: the `cabol.adabasic`
library is internal and unsupported — only the CLI is the release
surface — and the teaching builders stay as internal test-support.)

### 2026-11-23 — AdaBasic older-route deletion (lane l99 r19)

ADDENDUM 12(7): the narrowing/record/legs lowering is deleted
(`residual_sc_narrowing.ml`, `residual_sc_record.ml`,
`residual_sc_datum_binds.ml`, the legs compilers); the refusal shells
and the teaching readout (parser, `to_cps` fold) remain as internal
test-support (ADDENDUM 15: only the CLI is the release surface). The
CLI refuses every older route unconditionally, located, with no
artifact — narrowing/record `ABAS-SURFACE-RETIRED` naming the forward
model (`examples/adabasic/identity/vesting_fc01.abas`), legs/bare
`PROGRAM` `ABAS-CLI-LEGACY-RETIRE` on the CLI
(`ABAS-SURFACE-RETIRED` through the installed facade). No switch: no
env var, flag or test hook re-enables an older route (ADDENDUM
13(5)). Fee cap and twin parity are no longer
gates (ADDENDUM 12(5)(6)): r17 residues (deadline -O1 +15.3%,
redeemer-msg +35.9%/+52.2%, paid -O1 +1.74996%) move to the FAM-1 final
optimisation run; narrow REF.ID view is a recorded gap (forward refuses
`ABAS-E2207`, `IN` is PaymentKeyHash-only). `test/adabasic` +
`test/family` green (100 exes, 1456 tests).

### 2026-11-23 — PasCard older-route deletion (lane 88 r22, DO(2) DONE)

Lane 88 r22 deletes the older-route cluster (`src/pascard` loses
`canonical_v2.{ml,mli}`, `surface_bridge.{ml,mli}`,
`surface_resolve.{ml,mli}`, `recovery_vault.{ml,mli}`,
`v2_teaching.{ml,mli}` plus the `v2_teaching` example client; commit
`608edcfb2`). Only the locked `ep_*` surface ships: every older source
refuses on the product route with ONE located `[PASC-SURFACE-RETIRED]`
diagnostic, exit 1, no artifact (14-cell injected-fault matrix
`T/l88-pascard/r22/faults.md`: every older fault refuses 1:1; locked
faults fail located `PASC-EP-E001`; N1/N2 boundary dispositions
recorded). Kept: `surface_ast`/`pascore` (locked route reaches them
through `validity_upper`, called from `ep_lower`), product entry points;
`surface_bridge` / `surface_resolve` survive byte-identical vendored into
`test/pascard/legacy_regression` (sealed FC05 snapshot only). Lane 88 r26
removed the retired host-IR surface from the installed library itself
(Menhir chain, Ast/Lower, Pretty, host eval/codec, Bound_coll, Assign,
Script_record, Datum_bound — the "reachable from locked
`product_compile`" claim was false: only the retired dispatch reached
them); the retired units live on in the test-only
`pascard_legacy_regression` library, which is not installed.
Flagship-envelope Fc01/Fc03 canonical measurement is now
`Error "native artifact retired"`; dead `residual_route` removed.
DONE-state numbers: 430-sweep BASE-vs-HEAD (`matrix-base.tsv` /
`matrix-head.tsv`) — 336 locked artifact cells byte-identical, 92
refuse→`[PASC-SURFACE-RETIRED]` transitions (72 legacy-code cells, 20
precise-code cells; 2 CU-201 same-code EP-E015 cells make 94
refuse→refuse total); 5 rewritten CU units (019/022/024/141/142)
value-proven 47/47 `pluc` cells (`corpus5-cells.log`); 94/94 OUnit
suites green post-deletion (`suite-postdel-force.log`). Per ADDENDUM
12(3)(5)(7) the fee cap and twin parity are NO LONGER gates (rulings
already recorded in `lode/GAPS.md` and `lode/DEBT.md`). Gap rows for the
retired-only capabilities live in `lode/GAPS.md` (2026-11-23 lane 88
r22 section); deletion rows in `lode/DEBT.md`.

### 2026-11-15 — AdaBasic follow-ups (lane l98, Fable r3 N1-N7)

Lane l98 (branch `family/adabasic-followups-20261115`, from lane-96
head `ea5d55904`, merged with main `f15e8565b` in r2): ledger-context
opt-out refused with located `ABAS-CHECK-ROUTE` on the core IF/enrolled
shapes instead of the misleading E2401/CTX-CORE (the CONTEXT
purpose-gated ACCEPT shape falls through to the context route, which
honours the opt-out — r2 B1); the fused spent-TxOutRef check extended to
the structural accept/Signer_present/Validity arms, the FC05
Cancel/Claim and FC06 Refund plans, the core IF arm, and the novel
no-CONTEXT enrolled Spending shapes (GEN-6/GEN-11, FC02 port — r2 item
(a)) (all six malformed-TxOutRef mutants now named-reject at default and
-O1, the check dropped with the class off); bare `check` refuses unowned
legs-shaped bodies under every validator name (name-uniform,
check==compile on all 144 q2 cells); `explain` retires narrowing/record
sources with `ABAS-SURFACE-RETIRED`; the dead flat-route arm text
removed; the D2 evaluator-fault rows listed (DEBT-ABAS-D2-FAULTS).
Ruling-18 ON deltas default/-O1: accept +3389.73/+9448.77, deadline
+3463.89/+9492.77, sharedsigner +3412.97/+9448.77, sharedvalid
+3463.89/+9492.77, cancel +3345.73/+9448.77, claim +2880.05/+9492.77
(vs lane-96 head; +2836.05/+9492.77 vs main `f15e8565b`),
refund +3450.03/+9492.77, ifbody +3389.74/+9492.77, enrolled
+3382.81/+9448.76; FC01 `refund.abas`
rise confirmed as the lane-96 item-3 cost only (+3389.74/+9492.77 over
BASE 10877.86/25009.72); FC05 Claim plan replaces the stale combo pin
(ON 32754.93/68057.32, OFF 28154.91/57641.68 at l96 HEAD; lane-98 ON
35634.98/77550.09; merged tree ON 33041.55/71779.11, OFF
25545.18/51914.69). Whole `test/adabasic` green (including
`test_adabasic_installed_api`, 34/34 — the l96-r4 stale-`mli`-digest
exception closed with the main merge, gate r93); whole `test/family`
green; q4 sweep 0 BASE-ok→HEAD-fail with
14 explained DIFFs (fee rises all listed ruling-18 costs).

### 2026-11-14 — AdaBasic FAM-1 parity flip (lane l96)

Retirement armed at parity: `Residual_sc_surface.retirement_enabled`
is an immutable constant `true`, so `ABAS-SURFACE-RETIRED` fires,
located, on every older route (CLI, both installed facades, legs).
Item-1 parity audit (`T/l96-adabasic/parity-table.md`): 25 of 221
tracked files reach an older route, each with a forward twin and
agreeing verdicts/fees (paid-only legs with a constant key have no
twin — language decision pending). R3-N3 option (a), r3 ownership
rule (Fable review r1 B1): the factory-hint and row-5 check refusals
fire only where no plan or route owns the body, so `adabasic check`
never passes a program `compile` refuses for those shapes
(factory-hint code/text/span parity; DEBT-ABAS-LD-A2-RESIDUAL row 5
closed); the FC05 `Claim`/`Cancel` stems check and compile bare,
byte-identically to BASE. The residual check-pass/compile-refuse
splits outside the hint/row-5 shapes are listed in
DEBT-ABAS-LD-A2-RESIDUAL. Full `test/adabasic` (95 runners) and
`test/family` green; q4 sweep 268 byte-identical, 0 BASE-ok ->
HEAD-fail.
Lane l96 r4 (2026-11-14, branch `family/adabasic-parity-flip-20261114`):
ledger-context opt-out honoured on structural/core/context/parameterized
routes (item 1); spent-ref check nested then fused into the gate walk on
the flat context route (item 2, paid twin default 28740.02 -> 27477.40);
spent-ref check added on the structural signer route (item 3, signer
twin default 10877.86 -> 14267.60, all six malformed-ref contexts now
named-reject); cap table per row (OFF <= old, ON = old + measured cost;
count -O1 under old even checks-on). Final examples sweep (186 tracked
`.abas`, HEAD vs main): 122 byte-identical, 63 fail-identical on both,
1 intended diff (FC01 `refund.abas`, the signer route). Sibling gap
(deadline/accept arms skip the ref check) in DEBT-ABAS-SPENT-SIBLING.

### 2026-08-21/22 — adversarial-review fix wave (branch `fix/adv0821`)

Six-agent adversarial review (`lode/critical-review/adversarial-deep-review-2026-08-21.md`,
baseline `44348396`); all S1–S8 findings fixed:

- **S1 (CRITICAL) — real Plutus V3 residual walks.** Residual ScriptContext
  fragment walks (outputs/Address/Credential/Value, inputs/TxInInfo/TxOutRef,
  valid_range with closure booleans) migrated from the teaching ABI to real
  ledger shapes; `src/kernel/sc_fixture.ml` emits ledger-shaped fixtures
  built from canonical `Plutus_v3` tags; all walks fail closed; signatories
  derived via canonical `Plutus_v3.TxInfo` indices everywhere (no raw
  `~n:8/7/2`).
- **S2 (CRITICAL) — no silent signer drop.** PasCard fixture/residual route
  refuses signer+require-mints-one with a located error naming both
  requirements (comment/directive/neither variants pinned); the
  `Invalid_argument` crash on always-accept+signer became a located
  diagnostic.
- **S3 — route honesty.** PasCard general compiler gets first refusal
  (fixture-value dispatch deleted, ~270 lines); vault route only after
  general refusal. Karda live FC01/FC05 residuals read the deadline from
  the datum (CLI baked values cross-validated + loud warnings). AdaBasic
  FC01 sources can state Beneficiary/Deadline literals which must agree
  with CLI (mismatch = located refusal). CardaLog canonical-source refusal
  located+explanatory; `tx_output` multiplicity resolved per-output-row
  (one row per output index; both the reference model and the residual
  walk sum every output; limitation stays `supported` in plan JSON with a
  truthful reason — user decision 2026-11-14, lane 97 r2).
- **S4 — comments inert everywhere.** All comment-substring mode sniffing
  removed: Karda MODE directive + `--mode` flag; CardaLog `MODE HOST-FOLD.`
  pragma + dispatch by parsed state; AdaBasic/PasCard MODE directives via
  the shared `src/backend/residual_line_dsl.ml`.
- **S5 — dedup.** Residual line-DSL core deduplicated into
  `src/backend/residual_line_dsl.ml` (3 forks → thin wrappers); AdaBasic
  pluc harness deduplicated in-FE (765→584 lines). Deferred with migration
  sketches in `lode/DEBT.md`: DEBT-SURF1 (flagship envelope pascard↔karda),
  DEBT-SURF2 (cross-FE pluc harness), DEBT-ABAS-1 (AdaBasic dead teaching
  wedges ~2,072 lines; deletion is a user-approval breaking change).
- **S6 — all reproduced crashes fixed:** Karda hex `Failure` + missing-file
  `Sys_error`; PasCard `compile_program` hex raise + E999 collapse;
  CardaLog `Option.get` + int overflow + legacy missing-file; AdaBasic
  `invalid_arg` routes wrapped.
- **S7 — honest exit codes/CI signals.** `cabol batch` exits 1 on any
  failure; `karda eval` exits 3 on Unsupported (documented); PasCard 5.0s
  timeout clamp retired (20s default flows); `CABOL_REQUIRE_PLUC=1` on
  pascard+adabasic cost tests makes pluc skips FAIL (CI-enforceable);
  residual O3 forcing disclosed (BE-OPT-FORCE info +
  `effective_optimization` stamp).
- **Substrate follow-ups:** `CABOL_LEGACY_COMPILE` removed; interval
  semantics Plutus-correct; `eval_reference` division family + full arity
  table; `Backend_input.purpose` load-bearing; source-map modules renamed
  unambiguously; `named_debruijn.mli` deleted (DEBT-SUB1 records the
  binder-discipline gap); `adabasic eval` routes through the compiled
  artifact; AdaBasic explain honest (cannot-determine, no fabricated
  ACCEPT); AdaBasic keyhashes hex-decode on every route; `SCRATCH/`
  gitignored.

### Earlier 2026-08 highlights (condensed; detail in git log / SESSION-*)

- 2026-08-16: Karda R5 tabular-dialect removal landed (`d184243a`;
  user-authorized controller exception after both GLM offload routes were
  dead — evidence `lode/critical-review/karda-no-table-r5-controller-2026-08-16/`).
- 2026-08-07: `STATE_OF_PLAY-2026-08-07.md` snapshot (since removed from the tree; see tag `archive/v0.1.0-closed-world`) (24/24 product-closed
  claim boundary, Qwen 3.8-max review, next moves); `BLASTER_NEXT.md` /
  `BLASTER_CORPUS_WRITEUP.md` / `BLASTER_STATUS.{json,md}` landed.
- 2026-08-06: ambitious four-language MVP closed; 2026-08-06 regression
  (in-controller PasCard DIY) recorded and fenced in `Agents.md`.

## Midnight/ZKIR implementation status (condensed 2026-08-22; historical snapshot)

In-progress second compiler target, unchanged in shape since the 2026-06/07
work (per-commit MZK-* history in git log):

- Required `COMPILER-TARGET` dispatch; canonical target names
  (`CARDANO-UPLC-V3`, `MIDNIGHT-ZKIR-V1`; `PLUTUS-UPLC-V3` is not an alias).
- CABOL-owned Midnight IR, Compact source generation, machine-readable
  artifact manifest, optional Compact toolchain invocation.
- Supported Midnight contract shape: `LEDGER-STORAGE`, `WITNESS-STORAGE`,
  `ENTRY-POINT`, structured `REJECT-TRANSACTION CODE`,
  `FUNCTION PERSISTENT-HASH(...)`, `MOVE … WITH DISCLOSURE` /
  `DISCLOSE source TO target`, byte-vector vs field-element type families,
  `LOW-VALUES` init, local `COMPUTE`/`ADD`/`SUBTRACT`/`SET`, `EVALUATE`/
  `WHEN` control flow with explicit disclosure.
- `MAP-OF` lowers to Compact `Map<K,V>` for BYTESTRING/INTEGER/DATA keys and
  values; `MAP-NAME(KEY)` → `map.lookup`; disclosed map insert and integer
  read-modify-write; ledger maps are the only mutable map storage; linkage
  maps are read-only entry inputs. Map/`OCCURS` reads lower through
  range-checked finite selection (no raw Compact array access).
- Loops: static `PERFORM VARYING` fully unrolled when bounds are
  compile-time; public-runtime bounds lower as bounded dynamic unrolls with
  snapshot `FROM`/`BY`, `BY = 0` rejection, and active guards; witness-
  tainted `DISPLAY` is a privacy diagnostic.
- Working-storage and witness `MAP-OF` declarations remain diagnostics until
  local/default map values and private map ABI semantics are specified.

## Midnight/ZKIR S7 readiness record (transcribed 2026-09-29; historical snapshot)

User-facing residual summary with exact blockers + unblock conditions:
`lode/CURRENT-LIMITATIONS.md`.

Machine-checkable source: `src/midnight/mzkr_readiness_inventory.ml`
(`state_data`; pinned in-suite, zero unknowns). Readiness matrix at R13
close: **11 GREEN / 0 BLOCKED / 1 CONTROLLER** (all S2–S6 slices GREEN with
commit/gate evidence; S7 gates `g-baseline-guard`, `g-tool-suites`,
`g-comparison-fixtures` GREEN; `g-state-transcription` is controller-owned
and closes with this transcription + the inventory flip). R12 (2026-09-29)
resolved the last BLOCKED gates: `g-tool-suites` — zkir 2.1.0 rebuilt from
the pinned ledger-8 rev `b3551952…` (binary sha256 `ad0ab522…`), official
audit re-run clean at HEAD with artifacts byte-identical to 2026-08-26
(dossier `zkir-real-tool-audit-2026-09-29`); serializer/proof-tool/
proof-runner evidence rows all audited-executed with digests (R12 Items
1/2/4); the proof-runner leg executes for real via the Route A in-process
adapter 0.7.0 (binary sha256 `4cca6d37…`; full audit exit 0,
`officialZkir:true` promotion-decided — dossier
`zkir-proof-runner-adapter-2026-09-29`); `g-comparison-fixtures` —
compactc 0.31.1 managed reference fixtures landed (Item 3, dossier
`zkir-compact-toolchain-2026-09-29`), comparison executes advisory
`byte-mismatch-present` (managed IR v2.0 vs CABOL direct v2.1 — structural
divergence recorded, not massaged). R13 (2026-09-29/30) repaired the
coupled replay goldens the R12 evidence flips invalidated (controller
bisect: `cfabc0eae` PASS → `849d7e95b` FAIL via
`propertyReplay.stableFields` binding; fixes `1eda51d4e`, `0f5984cd1`).
Gate: full suite 709/709 (group-31 lifecycle 600s in-suite timeout =
conventional INCONCLUSIVE; solo rerun GREEN, exit 0, 1183s);
`midnight_cli_machine_tokens.sh` 6/6 PASS; `midnight_unlowered_guard.sh`
PASS (39 sources); property exit codes proven both directions
(green→0, tampered→1, empty→1).

Post-S7 deployment spike (2026-09-30, dossier
`midnight-devnet-deploy-2026-09-30`): `privacy_bulletin_board.cabol`
taken end-to-end through the Compact-managed route to a live local
devnet — CABOL compile with `CABOL_MIDNIGHT_COMPACTC` handoff →
compactc 0.31.1 → midnight-js 4.0.4 + wallet-sdk 3.0.0 → docker devnet
(node 0.22.3 / indexer 4.0.1 / proof-server 8.0.3). Deploy block 107,
POST-MESSAGE positive (block 111) + negative (`BB-POST-001`, state
unchanged), CLEAR-MESSAGE (block 115), full state readbacks. Documented
deviations: compact-runtime 0.16.0 hard requirement, wallet-sdk-hd
addition. Details: `lode/CURRENT-LIMITATIONS.md` §0.

Preprod testnet spike (2026-09-30, dossier
`midnight-testnet-deploy-2026-09-30`, all 6 AC GREEN): the same
bulletin board (byte-identical compact artifacts) deployed to the
public Preprod network — fresh HD wallet synced to strict completion
(chunked sync + documented dust `batchSize` perf patch), 5000 tNIGHT
faucet drip `001585fd…`, dust registration in block 2772749, deploy tx
`003ac3f9…` block 2772845 (contract `24aa6df2…13f`), POST
`HELLO FROM CABOL` block 2772849 (author key identical to devnet —
deterministic cross-network), BB-POST-001 negative client-side, CLEAR
block 2772853, indexer readbacks after each step. Proofs via local
proof-server 8.0.3 container; faucet is Cloudflare-Turnstile human-gated
(5000 tNIGHT/address/day). Educational walkthrough: `REPORT.html` in
the same dossier.

Direct-deploy (compactc-free) programme Lane K (2026-09-30, dossier
`zkir-ir20-compat-2026-09-30`, gates G0+G1 GREEN): the direct-ZKIR
backend now emits IR 2.0 behind `CABOL_MIDNIGHT_IR_MINOR=0`
(default 1 unchanged); V0 op-set equivalence proven (no delta for
CABOL's op inventory); proof-server 8.0.3 accepts the direct minor-0
artifacts on both `/check` and `/prove` (real 4508-byte proofs,
twice, reproducible with recorded secret); digest-recorded
compactc-free `zkir/`+`keys/` layout for bulletin-board + commit
(`build/midnight-direct/layout/`). Deviation recorded: single distinct
zkir binary on host (planned second binary absent); compensated by the
stronger proof-server acceptance. Lane D (2026-09-30, dossier
`midnight-direct-deploy-2026-09-30`, gate G2 GREEN): first compactc-free
**deployment** — 182-line hand-written Contract-class shim (initialState
+ VK embedding, no executors) + G1 artifacts → devnet block 84,
contract `be85e3e7…cdcbb`, indexer readback verified, VK bytes
byte-identical 4/4 on-chain. Lane R (2026-09-30, dossier
`midnight-exec-ir-2026-09-30`): backend exec-IR emitter shipped —
`src/midnight/exec_ir_emit.ml` emits `contract.midnight-exec.json`
(schema v1: descriptor tables, cell layout, per-circuit op programs,
witness points, transcript ordering, queryLedgerState-only cost model)
from the same AST/wire program as the ZKIR emitter; 13 golden families
ready (map_insert_abi honestly partial); soundness fix for shared
ledger-reference rows (per-encounter duplication). Suite 711/712 (1
known pre-existing timeout). Lane E (2026-09-30, dossier
`midnight-direct-executor-2026-09-30`, gate G3 GREEN): generic JS
executor `cabol-compact-executor` shipped — 7/7 conformance cases match
the compactc oracle (transcripts + gasCost, negatives included);
controller independently re-ran the differential GREEN. Lane P
(2026-09-30, dossier `midnight-direct-proving-2026-09-30`): proof
plumbing fully proven through wired providers (real 4508-B
`midnight:proof-versioned:` proof in 4.0s; Lane E preimages
server-valid; BB-POST-001 negative short-circuits client-side with zero
server contact) — and found G1's bboard key material unprovable
(circuit-shape mismatch vs compactc; recorded as CURRENT-LIMITATIONS
§7). Lane S (2026-10-01, dossier
`midnight-circuit-shape-2026-09-30`, §7 RESOLVED): direct emitter
reshaped to compactc's transcript-binding discipline (source-cited:
`ir_vm.rs:221`, `ir.rs:430/439/194`, `ops.rs:427-430`, `fab.rs`); the
transcript skeleton now matches compactc 0.31.1 exactly and all three
circuits (`post_message`, `clear_message`, `commit`) prove PER CIRCUIT
against real proof-server 8.0.3 (/check 200 with all-null pi_skip
vectors + /prove 200 4508-B versioned proofs, verbatim bytes on disk).
Fresh `layout-v2/` key material delivered (SHA256SUMS 9/9). Suite
712/712 (test-31 WO-excepted timeout, solo-green); Lane R cross-check
green. **Gate G4 GREEN** (2026-10-01, dossier
`midnight-direct-fullcycle-2026-10-01`): the first on-chain acceptance
test of direct-produced keys/proofs — a contract produced entirely by
the CABOL direct backend (exec-IR + Lane E executor + layout-v2 keys,
zero compactc anywhere; producer chain CABOL exec-IR → executor +
layout-v2 → zkir CLI keys) deployed to fresh docker devnet (contract
`e3861e61…0ca0`, block 75) and exercised end-to-end in 107s: POST
`HELLO G4` with real 4508-B proof (block 79, sha `6deebe6c…5b62238`),
BB-POST-001 negative short-circuiting client-side with server counters
unchanged (check 1→1, prove 5→5, no tx submitted), CLEAR with real
proof (block 83, sha `ee86ac26…4a3fb3ac`); indexer readbacks verified
at every step; VK bytes byte-identical to layout-v2 from both
deploy-side and indexer-side. Controller hard-verified proof bytes,
run-log rows, digests, and docker cleanup. Lane X (2026-10-01, dossier
`midnight-direct-packaging-2026-10-01/`): OCaml bzkir serializer
byte-equal to `jsonIrToBinary`; honest serializer/tool output split;
backend emits the midnight-js-consumable package (generated
`contract/index.js` + `zkir/` + `keys/` + CABOL-valued
`compiler/contract-info.json`), smoke-loaded through real compact-js
machinery GREEN A–D against the package's own real keys; and
`official-direct-zkir` promoted to selectable (controller-approved;
default stays `compact-managed-zkir`; fail-closed per-compile gate
unchanged; supported subset = transcript-path circuits proven through
proof-server 8.0.3, legacy carve-outs per CURRENT-LIMITATIONS §7, MZK-K
+ R7 loops open). Suite 718/718 OK under both default (1472 s) and
`CABOL_MIDNIGHT_IR_MINOR=0` (1628 s), test-31 green in-run. Lane V
(2026-10-01, dossier `midnight-direct-parity-2026-10-01/`): PARITY
HOLDS on every equivalence-basis row — same source through both routes
on one devnet (direct leg via the backend-emitted Lane X package,
managed leg via compactc 0.31.1), 6/6 txs SucceedEntirely with
readbacks, identical state transitions and reject shape, byte-identical
derived author key, proofs accepted on-chain both routes, fees exact-
match on deploy+post with a 0.012% clear delta analyzed and dwarfed by
demonstrated same-route noise (3.3%). Advisory-gate flip proposal:
DO NOT flip the default yet — gated on the R7 loop fix and a second
parity-proven family (decision: controller + user). Lane R7 (2026-10-01,
dossier `midnight-r7-unroller-2026-10-01/`): RESOLVED exec-side — two
midnight-local defects (D1 `direct_zkir_plan.ml` expression identity now
per-generation via a program-point clock for expressions mentioning
multi-assigned names; D2 `exec_ir_emit.ml` `emitted_exprs` reuse now
gated on assignment-point staleness), unroller and shared CPS/wire
substrate exonerated. Convergence matrix 9/9 across all three loop
families (zero-iteration, normal, guard-as-guard, UNTIL/IF-defer
equivalents, trap cases); fix also cured a second miscompile in
`r7_inspect_replacing`. Only the 4 `r7_*` exec goldens changed; suite
725/725 both configs; controller independently re-ran the R7 group
19/19. Follow-ups OPEN (CURRENT-LIMITATIONS §8): R7-FOLLOWUP
(direct-path value wires collapse for reassigned names — blocks
R7-on-direct) and R7-FOLLOWUP-2 (compact emitter `Uint<64>`
over-ascription — blocks ZKIR-side convergence evidence and ZKIR-side
closure of flip gate a). Lane FU2 (2026-10-01, dossier
`midnight-r7-followup2-compact-typing-2026-10-01/`): R7-FOLLOWUP-2
RESOLVED — parallel `compact_checked` rendering carries upstream-cited
checked `as Uint<64>` casts on Uint `+`/`*` (exact-or-abort, matched to
UPLC exactness and MIDNIGHT-ARITH-001/TYPE-007); plan/exec/ABI/bzkir
byte-identical by construction (zero golden churn); 10/10 non-loop
corpus families now compactc-accept (previously exit 255 on any Uint
arithmetic). Honest negative: pinned compactc 0.31.1 hits an
exponential depth wall on 512-deep unrolled const chains (N=10 → 0.3 s,
N=20 → timeout; cast-free control spins identically — controller
re-confirmed), so R7 ZKIR-side evidence is blocked symmetrically on
BOTH routes — not a differential parity risk for the flip; M4 ladder
doubly inapplicable (no layouts + `proof:false` for stateless
circuits). Suite 731/731 both configs (mus) + controller re-ran full
suite 731/731 (2489 s) and targeted FU2/R7 groups 25/25; controller
integration fix: `test/property/test_generated_properties.ml` record
literals (WO boundary hid it from mus's per-exe runs). Controller
control run proved the `generated-model-positive-renderers` property
failure pre-existing at HEAD (recorded in GAPS.md, root cause
unassigned). Also recorded: lexer `*`-before-column-20 comment quirk
(GAPS.md, shared substrate), emitter `Divide → /` unparseable in
Compact 0.23 (CURRENT-LIMITATIONS §8). Lane FU1 (2026-10-01, dossier
`midnight-r7-followup-value-wires-2026-10-01/`): R7-FOLLOWUP RESOLVED —
direct-ZKIR candidate value wires are SSA-versioned for reassigned
Working names (`<name>@v<N>`, v0 seed; straight-line writes only;
branch/public/map-handle/non-working/undeclared fail-closed with
explicit reasons; single-assignment invariant stated + tested;
non-reassigning circuits byte-identical at plan/draft/wire/exec).
M3 decision: refusal KEPT for all three R7 loop families — wires no
longer among the reasons; refusal rests on exactly {guard-trap has no
IrSource lowering, Uint-add range policy unpinned}. Side-effect catch:
a pre-fix silent miscompile (observed-pointer returned constant 6 for
every input, Ready=true, zero blockers — controller re-confirmed via
stash-isolated control compile) now refuses loudly. Suite 745/745 both
configs (mus, load-gated); controller re-ran FU1 14/14 + R7 19/19 and
audited the re-blessed until golden structurally (+512 wires exact,
5130 steps identical). Lane G5 (2026-10-02, dossier
`midnight-g5-preprod-direct-2026-10-02/`): PASS — direct-route
(`official-direct-zkir`) full cycle on PREPROD, compactc-free:
funding gate passed (5000 tNIGHT + dust, read-only balance check),
deploy + post + BB-POST-001 negative (client-side assert, zero
server contact) + clear all `SucceedEntirely`; controller
independently verified all three legs on the preprod indexer at
blocks 2796106 (ContractDeploy), 2796110 (`post_message`), 2796114
(`clear_message`) for contract `6b7b1b6d…46cf`, VK shas match
deploy-side/indexer-side/zkconfig, 2× 4508-B real
`midnight:proof-versioned` proofs persisted, proof-server container
stopped+removed. Caveats recorded: SDK txId ≠ indexer tx-hash
representation (explorer links keyed on SDK ids 404 — verify by
block height + contract address instead); dust accrual makes fee
deltas upper-bound-only. R7-on-direct lane (guard-trap IrSource
lowering + Uint exact-or-abort range policy, dossier
`midnight-r7-irsource-guard-range-2026-10-02/`) RESOLVED 2026-10-02:
the guard trap promotes to genuine `Assert(!cond)` (upstream-cited
idiom, ledger-8 `b355195` / zkir 2.1.0 — no Abort opcode exists) via a
promotion predicate that keeps the FU1 blockers fail-closed unless the
assert actually emitted; Uint `+`/`*` pinned exact-or-abort (field
arith + adjacent `constrain_bits`, add w≤252/mul w≤126;
subtract/divide/mixed-width stay refused honestly); all three loop
families now IrSource Ready with zero blockers, guard asserts present
with inverted conditions + guard-branch map provenance (never elided),
every add's 64-bit abort mechanically adjacent (1024/511/1022
controller-audited); declaration seeds bound at init (never-blocking);
official `jsonIrToBinary` + `zkir compile` accept all three (two
serializer implementations byte-agree; controller re-ran `zkir
compile` → byte-identical keys); exec-IR byte-identical ×3 (9/9
convergence authority stands); `r7_inspect_tally` flipped Ready as a
bonus; suite 750/750 both configs (mus) + controller re-ran the
GR/FU1/FU2/R7 groups green and audited probe artifacts independently.
(Superseded the same day by Lane A: the stateless R7 families are
platform-unprovable, so the backend now reports them
`ir_source_ready=false` + blocker instead of Ready — the R7 lowering
work itself stands; only the Ready verdict changed.)
FLIP (2026-10-02, user-directed "Flip; then verify/confirm!", dossier
`midnight-flip-default-direct-2026-10-02/`): default Midnight backend
is now `official-direct-zkir` (`backend.ml:87`); `compact-managed-zkir`
stays selectable and unchanged as the reference route; fail-closed
per-compile gate unchanged. Second-family parity (flip gate b) ran
post-flip as the verify/confirm leg (dossier
`midnight-gateb-parity2-2026-10-02/`, controller-verified): PARITY
HOLDS on `disclosed_scalar_ledger_write` through the full devnet
protocol, direct leg compiled with no flag (flipped default exercised
end-to-end); 0.092% set-42 fee delta fully reduced to tx-size variance
(exact size→fee mapping, stronger than Lane V's bound); reject/witness
rows honestly N/A (family admits none, Lane V coverage cited).
R7-on-preprod native leg (dossier `midnight-onchain-r7-native-2026-10-02/`,
controller-verified incl. indexer re-query): honest STOP — deploy of
the 512-unrolled `r7_dyn_until` package SUCCEEDED on preprod (contract
`d5e2efe6…9106`, block 2800696, VKs 3-way match) but the call can
never prove: stateless circuits are platform-unprovable (zkir public
inputs require transcript entries that only ledger ops produce;
compactc 0.31.1 agrees — `"pure": true, "proof": false`, no keys).
Recorded as a current limitation; the controller-owned backend
soundness gap (emit proving artifacts only for provable circuits)
was RESOLVED 2026-10-02 by Lane A (fail-closed at compile time:
`ir_source_ready=false` + stable blocker, compactc-parity package
partition; dossier `midnight-pure-circuit-fail-closed-2026-10-02/`).

- **Supported source shapes** (golden families):
  `disclosed_scalar_ledger_write`, `field_public_return`,
  `ledger_group_leaf_read`, `ledger_read_abi`, `map_insert_abi`,
  `map_insert_twice`, `map_data_insert`, `map_read_js`,
  `privacy_bulletin_board`, `pure_hash_commitment`, `scalar_public_return`,
  `vector_boundary`, `zkir_v3`, `zkir_serializer_vectors`.
  Stateful loop example (2026-11-14):
  `examples/midnight/r7_ledger_loop.cabol` (with
  `test/test_midnight_ledger_loop.ml`). R7 loop-temp families (2026-09-29):
  `r7_dyn_if_defer` (named deferral witness), `r7_dyn_until`,
  `r7_dyn_varying`, `r7_inspect_replacing`, `r7_inspect_tally`.
  Map transcript implementation remains incomplete; the named upstream
  membership-binding premise was disproved by the October MRE. DATA identity
  and map read-modify output promotion remain gated. Deferred: S5-undeclared
  `LENGTH OF` (DEFER-NAMED); S2 `__dynamic_*_condition_*` subshape
  (parenthesized-atom + IrSource retry-loop convergence — needs
  topological lowering, controller-owned follow-up).
- **Commands:** `cabol compile [--midnight-summary-json] FILE`
  (`COMPILER-TARGET MIDNIGHT-ZKIR-V1`); `cabol replay [--replay-json] PATH`
  (invalid-profile / proof-runner / direct-comparison artifacts).
- **Artifact names:** `contract.midnight-ir.json`,
  `contract.midnight-abi.json`, `contract.compact`,
  `contract.direct-zkir-plan.json`, `contract.direct-zkir-draft.json`,
  `contract.direct-zkir-wire-program.json`,
  `contract.direct-zkir-encoder-input.json`,
  `contract.direct-zkir-official-emitter.json`,
  `contract.direct-zkir-official-emitter.map.json`,
  `contract.direct-zkir-official-text.json`,
  `contract.direct-zkir-raw-preview.json`,
  `contract.direct-zkir-raw-encoder.json`,
  `contract.direct-zkir-raw-text.json`,
  `contract.direct-zkir-comparison.json`, `contract.proof-artifacts.json`,
  `contract.midnight-artifacts.json`. Lane X package emission adds
  `contract/index.js`, `compiler/contract-info.json`,
  `zkir/<circuit>.bzkir`, `keys/<circuit>.{prover,verifier}` (emitted per
  compile by the Lane X packager; key/zkir rows honestly absent when the
  lifecycle did not produce them).
- **Tool versions:** `@midnight-ntwrk/ledger-v8@8.0.3` (ref
  `ledger-8:b3551952593f44e82308ca4802bfb849453ea199`);
  `midnight-zkir@2.1.0`; serializer contract `midnight-zkir-ir-json-v2`
  (`midnight-zkir-2.1.0-ledger-8-b355195`); proof-tool contract
  `midnight-zkir-proof-artifact-compile-v1`; proof-runner contract
  `midnight-zkir-proof-runner-replay-v1` (`ledger-v8-8.0.3-zkir-2.1.0`);
  binaries `zkir` (serializer + proof tool) and `midnight-proof-runner`;
  IrSource format `serde-json-ir-source-v2-generic`; instruction set
  `ir-source-v2.1`. Audited tool instances (R12): zkir 2.1.0 binary sha256
  `ad0ab522…` (nix-built from pinned rev `b3551952…`); proof-runner adapter
  `cabol-midnight-proof-adapter@0.7.0` in-process Route A (binary sha256
  `4cca6d37…`, source + `Cargo.lock` committed at
  `src/midnight_audit/proof_adapter/`); `compactc@0.31.1` (language 0.23.0,
  ledger-8.0.2, runtime 0.16.0; managed reference fixtures); proof-server
  container `midnightntwrk/proof-server:8.0.3` digest-verified as
  provenance (arm64 `sha256:0ba5c3fe…`), not used at prove time.
- **Verification commands:** `dune build --build-dir=_build_midnight -j 1
  test/test_midnight.exe src/cabol.exe`;
  `_build_midnight/default/test/test_midnight.exe` (sequential OUnit; the
  lifecycle group needs ~1300s, no shorter timeout — positional group
  index: 22 at R5, 26 at R6, 27 at R7; matrix string tracks the current
  index, name-based reference is a follow-up); `bash
  scripts/test/midnight_unlowered_guard.sh`;
  `_build_midnight/default/src/cabol.exe replay
  test/golden/midnight/mzk_p_replay/<family>.json`;
  `make test-midnight-unlowered-guard`; `make test-midnight-cli-tokens`.
- **Known gaps (historical MZK matrix):** map transcript implementation and
  DATA identity remain incomplete. The earlier named membership-binding
  premise was disproved by the October MRE; do not treat it as an upstream
  blocker. See the current continuation above.
  S6 target-evolution buffer deferred (needs IR v3 / ledger evolution;
  MZK-Q CLI/LSP fully closed R8 + `aa838abc9`); the Compact/direct
  comparison gate stays advisory — the required-flip is controller-owned;
  ledger-v9 / ZKIR 2.2 retarget remains policy-frozen
  (observed-not-selected, `official_external_contract.ml:32-37`); MZK-P
  read-modify scenarios + shrink integration shipped R11 (`a3af3e423`,
  `4c0e3dd9a`) — the residual is the 6 identity payload families deferred
  as beyond the minimal contract (enumerated in `MIDNIGHT_NEXT.md` S6).

## Feature Status Legend

- **DONE** — Fully implemented and tested
- **PARTIAL** — Implemented but incomplete or simplified
- **STUB** — Placeholder that compiles but produces wrong results
- **MISSING** — Not implemented

## Parser & Frontend

| Feature | Status | Notes |
|---------|--------|-------|
| IDENTIFICATION DIVISION | DONE | Contract name, author, script purpose |
| ENVIRONMENT DIVISION | DONE | SELECT UTXO-REFERENCE, SCRIPT-HASH (parse only) |
| DATA DIVISION | DONE | WORKING-STORAGE section with level hierarchy |
| LINKAGE SECTION | DONE | Multiple 01-level records for Plutus parameters |
| PROCEDURE DIVISION | DONE | Paragraph-based structure |
| Level numbers 01–49 | DONE | Hierarchical data grouping |
| Level 77 | DONE | Independent items |
| Level 88 | DONE | Condition names |
| PIC clauses | DONE | Numeric (9, S9, V), alphanumeric (X, A), edit chars (Z, *, $, +, -, comma, period, /, B, 0, P) — edit chars are documentation-only at runtime (UPLC has no formatted output); V/`.` scales drive 17(1) decimal alignment and decimal literals (`1.5`) carry their written scale. |
| OCCURS | DONE | Fixed-size arrays with INDEXED BY |
| REDEFINES | DONE | Alternate interpretation of same storage |
| FIELD-INDEX | DONE | Explicit txInfo field position override (named or integer) |
| Blockchain types | DONE | PKH, PolicyId, Lovelace, Timestamp, TxHash, ScriptHash, etc. |
| COPY directive | DONE | Via preprocessor with -I search paths |
| REPLACE directive | DONE | Preprocessor text substitution |
| Error reporting | DONE | Location-aware with fuzzy keyword suggestions |

## Statements

| Statement | Status | Notes |
|-----------|--------|-------|
| MOVE | DONE | Simple and CORRESPONDING; scalar numeric MOVEs align on the decimal point (ADDENDUM 17(1): truncate right, abs into unsigned; array-element MOVE keeps the raw store — GAPS r29) |
| MOVE CORRESPONDING | DONE | Group-to-group field transfer by matching leaf field names |
| ADD | DONE | TO form, ON SIZE ERROR / NOT ON SIZE ERROR / END-ADD, per-receiver `ROUNDED`, decimal alignment on V/`.` receivers (ADDENDUM 17(1): align, truncate/`ROUNDED` at receiver scale, SIZE ERROR on the aligned value; CBL-86 boundaries: edited receivers, unresolvable-bound refusals — see the CBL-86 register entry) |
| SUBTRACT | DONE | FROM form, ON SIZE ERROR / NOT ON SIZE ERROR / END-SUBTRACT, per-receiver `ROUNDED` (same 17(1) alignment + CBL-86 boundaries) |
| COMPUTE | DONE | Arithmetic expressions, ON SIZE ERROR / END-COMPUTE, per-receiver `ROUNDED` (same 17(1) alignment + CBL-86 boundaries) |
| IF / ELSE | DONE | Nested conditionals; numeric comparisons are scale-aware (same 17(1) alignment) |
| EVALUATE / WHEN | DONE | Multi-way branching, WHEN OTHER, WHEN THRU ranges |
| PERFORM paragraph | DONE | Simple paragraph invocation; recursive PERFORM (direct/mutual cycles) lowers to bounded shared call/return with WORKING-STORAGE threaded as state |
| PERFORM VARYING | DONE | Static loop unrolling plus bounded public-runtime FROM / BY / UNTIL unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM UNTIL | DONE | Static loop unrolling plus bounded public-runtime condition unrolling with active guards, deterministic data-constr CALL, fixed-width STRING, and fixed-byte INSPECT TALLYING/REPLACING body effects, and public runtime IF/EVALUATE/MATCHING body branches |
| PERFORM THRU | DONE | Execute range of paragraphs in declaration order; ranges reaching recursive paragraphs run with the same call/return edges |
| SEARCH (basic) | DONE | Sequential search through table |
| SEARCH ALL | DONE | Iterative list scan via fix combinator (linear — lists don't support random access) |
| SET | DONE | Variable assignment, index manipulation |
| STRING | DONE | Concatenation with DELIMITED BY |
| UNSTRING | DONE | Delimiter splitting via byte-level scan with SliceByteString |
| CALL literal | DONE | Maps to builtins: SHA256, Blake2b, get-current-time |
| CALL identifier | DONE | Compile-time dispatch via equalsByteString comparison chain |
| DISPLAY | DONE | Debug output |
| ACCEPT | DONE | Transaction acceptance (preferred idiom for validator success) |
| REJECT | DONE | Transaction rejection |
| GOBACK | DONE | Return to caller; supports RETURNING clause for explicit values |
| VALIDATE SIGNATURE | DONE | Bounded NullList/HeadList/EqualsData scan when txInfo.signatories is declared with `FIELD-INDEX SIGNATORIES OCCURS n TIMES`; recursive `PListContains` fallback otherwise; V3 txInfo field 8 |
| VALIDATE TIME | DONE | V3 POSIXTimeRange destructuring from txInfo field 7 |
| ASSERT | DONE | OUTPUT HAS VALUE/DATUM, OUTPUT MATCHES, MINTED VALUE |
| INSPECT (TALLYING) | DONE | Occurrence counting via recursive list traversal |
| INSPECT REPLACING | DONE | Byte-level replacement via fix combinator (ALL/FIRST/LEADING modes) |
| INSPECT ALL | DONE | Recursive occurrence counting via fix combinator with EqualsData |
| INSPECT ANY ASSET | DONE | Inspects txInfo.mint (V3 field 4) via recursive list scan |

## Environment Division

| Feature | Status | Notes |
|---------|--------|-------|
| SELECT UTXO-REFERENCE | DONE | Creates TxOutRef Data constant (Constr 0 [B hash, I index]); Blaster selected-UTxO helpers use the same decoded binary hash bytes. |
| SELECT SCRIPT-HASH | DONE | Binds the named identifier to `B hash_bytes` Data; comparable via PEqualsData against script hashes (GAP-M10) |
| LENGTH OF / LENGTH-OF | DONE | Arithmetic atom; lowers to PListLength on a list-valued identifier via `transform_v3_helpers.with_iter_list` (GAP-M11) |
| CALL "value-of-output-asset" | DONE | Indexed output Value lookup: N, policy, name → Integer amount. Literal `"" ""` uses the direct lovelace lookup; other assets use declared output `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index (GAP-M12, AMM Stage-2). |
| CALL "value-of-input-asset" | DONE | Indexed resolved-input Value lookup: N, policy, name → Integer amount over `txInfo.inputs[N].resolved.value`. Literal `"" ""` uses the direct lovelace lookup; other assets use declared input `Value` map bounds when present and fall back to recursive map walkers otherwise; returns 0 on absent key or missing index. |
| ASSERT OUTPUT N AT SCRIPT-HASH | DONE | Verifies output's payment credential is a ScriptCredential hashing to the SELECT SCRIPT-HASH binding (GAP-M13, AMM Stage-2). |
| ASSERT OUTPUT N HAS-DATUM FROM record REPLACING ... | DONE | Expands record leaves, applies explicit replacements, builds the corresponding Constr inline, and compares against the output's inline datum (GAP-M14 follow-up, AMM Stage-2). Syntax decision recorded 2026-06-05: this is the settled datum-replacement spelling. Update 2026-06-14: bare `REPLACING FIELD` is accepted as shorthand for `REPLACING FIELD BY FIELD` across assertions and Blaster theorem datum-from predicates. |

## CPS Transformation

| Feature | Status | Notes |
|---------|--------|-------|
| Core transform | DONE | All DONE statements above transform correctly |
| Field position tracking | DONE | Via field_analysis.ml |
| REDEFINES support | DONE | Numeric extraction from PIC X |
| Location tracking | DONE | Via `add_locations_enhanced.ml`. `build_split_loc_map` returns (decl, use) maps so the source-map layer can prefer use-site positions over declarations (GAP-L10, 2026-05-17/18) |
| CPS well-formedness validator | DONE | `cps_validator.ml` runs between optimize and codegen. Catches free TVars (with the original CABOL identifier still in scope) AND free continuations (default-on as of 2026-05-19, after CondCompare / CondContains / CondIn / CondIdentifier / PERFORM VARYING transforms were closed under the cont-binding invariant). Codegen TPrimApp fallback removed — unbound conts now fail loudly. |
| Transform error handling | DONE | Descriptive error messages |
| Loop accumulator threading | DONE | Mutated vars threaded through fix combinator |
| Array element assignment | DONE | Static + dynamic index via ListUpdate / fix combinator (GAP-H9) |

## UPLC Code Generation

| Feature | Status | Notes |
|---------|--------|-------|
| Integer constants | DONE | Via Zarith |
| Boolean constants | DONE | Native UPLC Bool constants |
| String/ByteString constants | DONE | Including VByteString for raw bytes |
| Arithmetic builtins | DONE | AddInteger, SubtractInteger, MultiplyInteger, DivideInteger, ModInteger |
| Comparison builtins | DONE | EqualsInteger, LessThanInteger, LessThanEqualsInteger |
| PNeq / PGt / PGte | DONE | Removed from primop type — desugared in CPS transform |
| String builtins | DONE | AppendByteString, LengthOfByteString, EqualsByteString |
| List builtins | DONE | HeadList, TailList, NullList, MkCons, MkNilData |
| Data builtins | DONE | ConstrData, UnConstrData, FstPair, SndPair, ListData, IData, BData |
| Crypto builtins | DONE | Sha2_256, Blake2b_256, VerifyEd25519Signature |
| IfThenElse | DONE | Force/Delay pattern |
| Lambda / Apply | DONE | — |
| Let bindings | DONE | — |
| Continuations | DONE | Compiled as lambda + apply |
| Record field access | DONE | Via HeadList/TailList chains |
| Linkage data access | DONE | Via UnConstrData + SndPair + positional access |
| List operations | DONE | Contains, Length, Nth — special-cased in generate_term |
| V3 ScriptContext destructuring | DONE | Single-param validator with positional role fallback |
| Spending validator preamble | DONE | Extracts datum, redeemer, txInfo from V3 ScriptContext |
| Minting policy preamble | DONE | Extracts CurrencySymbol from V3 ScriptInfo |

## Optimization

| Feature | Status | Notes |
|---------|--------|-------|
| CPS dead code elimination | DONE | O1+ |
| CPS constant folding | DONE | O1+ |
| CPS field access optimization | DONE | O2 |
| CPS array access optimization | DONE | O2 |
| UPLC Force-Delay reduction | DONE | O1+ |
| UPLC beta reduction | DONE | O2 |
| UPLC unused binding removal | DONE | O2 |
| Default level | DONE | O3 in all five compilers since 2026-10-17 (ruling 6); fee on the locked vesting fixture -18.6% to -23.8%, verdicts unchanged |
| CPS shrink soundness at O3 | DONE | four capture/scope defects fixed 2026-10-17; `test/cps/test_shrink_differential.ml` compares shrink on/off over generated terms |

## Source Maps

| Feature | Status | Notes |
|---------|--------|-------|
| V3 format generation | DONE | VLQ encoded |
| Span tracking | DONE | Via span_final_complete.ml |
| Position tracking | DONE | Line/column for UPLC output |
| Golden tests | DONE | 43 test cases with reference maps |
| Coverage at O3 | PARTIAL | At the default O3 a map keeps about half its names (locked fixtures: CABOL 120, AdaBasic 108, Karda 104, PasCard 108, CardaLog 119; pinned by `test/family/test_o3_sourcemap_coverage.ml`); `-O1` gives full maps (ruling 25) |
| Use-site precision | DONE | Procedure-level identifier uses resolve to use-site (GAP-L10, 2026-05-17). V3-preamble-only LINKAGE bindings now attribute to the entry paragraph (2026-05-18 follow-up). |

## Tooling

| Tool | Status | Notes |
|------|--------|-------|
| LSP server | DONE | Diagnostics, folding, hover, symbols |
| Diagnostics (Wave P0) | DONE | Canonical 0-based stored columns (1-based display) for all 12 languages; `help:`/`related:` + source-excerpt carets in CLI/LSP/browser; `Diagnostic_suggest`; col-0-safe family emit; located `@test` errors with line-preserving stripping |
| VSCode extension | DONE | Syntax highlighting, LSP integration |
| Source map visualizer | DONE | Single consolidated variant |
| Watch mode | DONE | `cabol watch` via find + entr for auto-recompilation |
| `cabol run` | DONE | Compile + evaluate via pluc with `--` arg forwarding |
| `cabol batch` | DONE | Batch compilation; exits 1 when any file fails (2026-08-21, S7) |
| `cabol cip171` | DONE | Emits CIP-0171 source-verification manifest JSON for uplx metadata encoding |
| Type checker | DONE | PIC-type classification, MOVE/arithmetic type warnings |
| Makefile | DONE | Self-documenting with build/test/dev targets |
| Cost harness | DONE | `scripts/cost/` measure, fee score, verdict guard (matrix/compare/equal/expect, unchecked profile); `loop.py` run/judge/status for cost experiments (USAGE.md) |

## Test Coverage

Corpus file counts refreshed 2026-08-22 (filesystem count, no build needed);
test-case rows are from their last measured run (not re-run this session).

| Category | Count | Type |
|----------|-------|------|
| Contract samples | 355 | .cabol source files in test/contracts/ (all compile) |
| Golden UPLC | 114 | Reference output files in test/golden/ |
| Golden source maps | 390 files | Per-contract reference .uplc.map trees in test/golden/sourcemaps/ |
| Example contracts | 93 | examples/*/*.cabol — all compile |
| Integration tests | 3 | Compilation pipeline tests |
| Roundtrip tests | 27 | Parse → pretty-print → reparse |
| pluc integration tests | 49 | End-to-end UPLC evaluation via pluc (ASSERTs, AMM Stage-1/2 swap math, multi-asset value lookup, script-hash address check) |
| O3 correctness tests | 49 | Optimized contracts accept/reject parity (includes overflow-safe fold check) |
| CIP-57 blueprint tests | 53 | Blueprint generation + CBOR round-trip per contract |
| CIP-0171 manifest test | 1 | Manifest JSON validation + optional uplx encode/inspect compatibility |
| Cross-language equivalence | 15 | CABOL-vs-Aiken via QCheck + `aiken uplc eval` (non-blocking in CI), including targeted vesting, multisig, and NFT minting accept/reject regimes |
| Property-based tests | 5 | QCheck over the corpus: determinism, optimized-compilation determinism (O1/O2/O3), totality |
| Cost-profile baseline | 28 | bench/baseline.txt scenarios |
| LSP tests | 22 | 12 build-only smoke + 10 OUnit2 assertion-based regression suites |
| Unit tests | 55 | OUnit2 test cases across modules |
| Family FE suites | see LANGUAGE-READINESS | test/{kernel,backend,pascard,adabasic,karda,cardalog,family}; counts and readiness in `lode/language-family/LANGUAGE-READINESS.md` |
