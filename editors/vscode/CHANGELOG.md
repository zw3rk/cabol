# CABOL VSCode Extension Changelog

## [0.9.3] - 2026-12-26

### Fixed
- Round-4 remediation release (`f66778459` → `4b8e96f74`): SPADA `Erase_proven` hardening (R1-A1..A8); uplC v2 typed folding (R1-B1..B7) with PureDOOM, Quake III, and Descent I game-engine milestones; Midnight v3/ledger-v9 reconciliation (R1-C1..C4) plus CIP-57/CIP-171 fixes; Obj-uplC (R1-D1..D6), LSP single document store, DAP, CardaLog, and Karda fixes; and `ctf-05` Option A `OCCURS 2` `[ada, NFT]` safety proof and replay.

### Added
- Direct-to-UPLC `uplcxx` C++17 frontend compiling to `uplcrane-v2` (Red Alert `ra_gap_01..23` differential pins).

## [0.9.2] - 2026-12-26

### Fixed
- Round-3 remediation release (`9c966cfd8` → `57f55d7d8`, seven merged lanes): R1-1 `EMapFold` forward ledger-map order (owner ruling 1A, `-25.8%` Flat / `-24.5%` CPU / `-28.7%` Mem on 3-entry fold, `blaster_theorem_occurs` green); R1-2/R1-3 Midnight OCCURS killed/unknown join + `SEARCH` snapshot/merge + exact `ADD`/`SUBTRACT`/`PERFORM` folding; R1-4 SPADA `Erase_proven` state-machine redesign (eliminating all 7 accept-divergences + corpus differential harness) and 13 SPADA R2 P1 fixes; R1-5/R1-6/R1-7 + R2 across Obj-uplC, AdaBasic, uplC v2/legacy (`test_uplc_c_v2_entry` 7/7), CardaLog (checker + lowering end-to-end), Karda, PasCard, Shared/CPS, PIC, DAP, Browser WASM, LSP (full UTF-16, verbatim client versions, stale-symbol clearing, string JSON-RPC IDs), Midnight R2 + owner ruling 2A (binding draft `blocked` refusal) + 2B backlog, Makefile exit codes, and tooling/deploy hygiene.

## [0.9.1] - 2026-12-25

### Fixed
- Correctness-release fixes from the Waves 1A–5B review (`df80e26f9` → `5aaa4f610`): shared UPLC/Cardano IR/PIC P0s; Midnight IR/ZKIR/transcript P0s plus 2A/3A; SPADA `Erase_proven` soundness P0s; the eight duplicated Midnight bounded-vector routes and privacy const widths; core-six and frontier frontend P0s with owner decisions 1A/4A/5A; browser/WASM `unchecked` handling and scratch/worker guards; and LSP/DAP/Blaster/Makefile/corpus P1s.

## [0.9.0] - 2026-12-19

### Added
- 7-Language Polyglot Hydra DOOM suite (`examples/hydra_doom/`): CABOL escrow settlement, PasCard match lobby, AdaBasic match orchestrator, CardaLog referee anti-cheat, Karda telemetry forensics, CardaQL treasury auditor, and uplC tic-batch codec, with `test/hydra_doom/` coverage.
- Native `uplcc` PureDOOM compilation: `--target uplcrane-v2` with `--cpp`, `-D`, and `-I` compiles `doom_guest.c` natively to a Flat module.

## [0.8.0] - 2026-12-19

### Added
- uplC (`.upc`, language id `uplc-c`): ISO C99/C11 grammar with
  `[[plutus::validator(...)]]` attributes, `#pragma` directives, and
  Plutus types/builtins, plus a C language configuration (`//` and
  `/* */` comments, brackets).
- All seven family languages now share LSP, DAP debugging
  (`uplc-c` in debugger and breakpoint languages), and menu
  when-clauses: CABOL (`.cabol`), PasCard (`.pascard`),
  AdaBasic (`.abas`), CardaLog (`.clog`), Karda (`.karda`),
  CardaQL (`.upql`), and uplC (`.upc`).

## [0.7.0] - 2026-12-18

### Added
- All five family languages: CABOL (`.cabol`), PasCard (`.pascard`),
  AdaBasic (`.abas`), CardaLog (`.clog`), and Karda (`.karda`), each with
  a TextMate grammar and language configuration.
- Midnight views and commands: `CABOL: Show Generated Midnight` and
  `CABOL: Show Generated Midnight Artifact…`, plus the
  `cabol.midnightView.sourceToMidnightSync` setting.
- `CABOL: Show Generated UPLC` side view with
  `cabol.uplcView.sourceToUplcSync`, PIC/encoding/field-index inlay hints,
  and the generated-UPLC code lens.
- LSP integration (`cabol.server.path`, `cabol.trace.server`) and DAP
  debugging for all five languages (`cabol.dap.path`, `type: cabol`
  launch configuration with datum/redeemer/context inputs).

## [0.2.0] - 2025-06-28

### Added
- Syntax highlighting for COPY statement keywords (COPY, REPLACING, BY)
- Syntax highlighting for blockchain usage types:
  - PKH, POLICY-ID, TX-HASH, SCRIPT-HASH
  - ASSET-NAME, DATUM-HASH
  - LOVELACE, TOKEN-AMOUNT
  - TIMESTAMP, SLOT, EPOCH
- Added blockchain types to the data types category with distinct coloring

### Changed
- Updated grammar to recognize new keywords in appropriate contexts

## [0.1.0] - Initial Release

### Added
- Basic CABOL syntax highlighting
- Language configuration for comments and brackets
- File association for .cabol and .cobal extensions
- Support for CABOL divisions and keywords
- Integration with CABOL Language Server