# CABOL VSCode Extension Changelog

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