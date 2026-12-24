# CABOL - Cardano Business Oriented Language

CABOL is a COBOL-inspired domain-specific language designed for writing smart contracts on the Cardano blockchain. It compiles to UPLC (Untyped Plutus Core) and provides a familiar, business-oriented syntax for blockchain development.

> **v0.9.1.** Thirteen UPLC compilers — CABOL, PasCard, AdaBasic, CardaLog,
> Karda, CardaQL (`.upql`, SQL-92), uplC (`uplcc`, `.upc`), SPADA
> (`spada`, `.ada`), Forthano (`forthano`, `.4th`), LamAda (`lamada`,
> `.lama`), LinAda (`linada`, `.lina`), AdaTalk (`adatalk`, `.atalk`) and
> Obj-uplC (`objuplc`, `.m`) — plus the Midnight target (all thirteen
> languages), shipped as one unified `cabol` flake package. All thirteen lower through the shared kernel →
> CPS → `compile_from_cps` path; the old direct CABOL AST-to-CPS route
> is retired (`--backend=legacy-cps` now fails with
> `CABOL-BACKEND-RETIRED`).
> The frontends are open-world compositional compilers, not fixed-policy
> recognizers. By the recorded per-language corpus ledgers (labels, not fresh
> measurements; shown on the benchmark dashboard), 155 of 155 corpus units
> are `FAITHFUL` in at least one language; CABOL's own ledger reads 113 / 17 /
> 42 (FAITHFUL / PARTIAL / RECORDED GAP, see [`lode/STATE.md`](lode/STATE.md)).
> All 735 measured O3 deployments from 720 compiled units fit under 16,384
> Flat bytes (`lode/STATE.md`, "Corpus size limits").
> See [USAGE.md](USAGE.md) for compiler and Midnight commands and
> [RELEASE-NOTES.md](RELEASE-NOTES.md) for the v0.1.0 locked forward surface.

### Results and comparisons

- [12-language shootout](docs/language-shootout.html) — tabbed source and
  metrics for four contracts across the wave4e 12-compiler board
  (5 CABOL-family + 7 external compilers; offline page).
- [Benchmark dashboard](docs/benchmark-dashboard.html) — Wave progression of
  size, CPU, memory and fee, plus recorded corpus ledger labels.
- [v0.1.0 → v0.2.0 language changes](docs/v0.2.0-language-changes.html) —
  evolution report (a snapshot from mid-Wave 3; current counts are in
  `lode/STATE.md`).
- [Language family site](docs/family-site/index.html) — per-language pages,
  feature matrix and contract portfolio.
- [Wave 4e 12-compiler comparison](comparison/v3-bench/results/wave4e/COMPARISON.md)
  — 12 compilers × 4 contracts, all verdicts pinned to the same evaluator.

## Features

- **COBOL-like Syntax**: Familiar structure with divisions (IDENTIFICATION, ENVIRONMENT, DATA, PROCEDURE)
- **Smart Contract Focused**: Built-in support for Cardano concepts (datum, redeemer, script context)
- **Type Safety**: Picture clauses for data types, computational types for efficiency
- **Blockchain Type Shorthands**: Simplified USAGE types for common blockchain data (PKH, LOVELACE, etc.)
- **COPY Statement Support**: Include reusable code from copybooks with REPLACING support
- **Table Operations**: SEARCH and SEARCH ALL for efficient table lookups
- **SET Statement**: Standard COBOL SET for index variables and condition names
- **STRING/UNSTRING**: String manipulation for concatenation and parsing
- **Optimization**: Multiple optimization levels (O0–O3, O3 default) for contract size reduction
- **Language Server Protocol (LSP)**: Full IDE support with diagnostics, completion, and more
- **VSCode Extension**: First-class editor support with syntax highlighting

## Installation

### Prerequisites

- Nix package manager with flakes enabled
- direnv (recommended for automatic environment loading)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/zw3rk/cabol.git
cd cabol
```

2. Enter the development environment (recommended: Nix flake; direnv optional):
```bash
nix develop
# or: echo "use flake" > .envrc && direnv allow
```

3. Build the project (inside the environment):
```bash
dune build
```

The `./cabol` wrapper in the repository root execs
`_build/default/src/cabol.exe`, so it needs a prior `dune build`. Run
`nix develop -c make help` for the documented targets.

## Language Server Protocol (LSP)

CABOL includes a full-featured Language Server that provides IDE support.

### Features

- **Diagnostics**: Real-time syntax and semantic error checking
- **Code Completion**: Context-aware suggestions for keywords, variables, and paragraphs
- **Hover Information**: Type information and documentation on hover
- **Go to Definition**: Jump to where symbols are defined
- **Find References**: Find all uses of a symbol
- **Document Symbols**: Outline view of contracts
- **Formatting**: Automatic code formatting

### Running the LSP Server

The LSP server can be started with:

```bash
dune exec cabol-lsp
```

The server communicates via stdin/stdout using the Language Server Protocol.

### VSCode Extension

The CABOL VSCode extension provides the best development experience.

#### Installation

1. Navigate to the extension directory:
```bash
cd editors/vscode
```

2. Install dependencies:
```bash
npm install
```

3. Build the extension:
```bash
npm run compile
```

4. Install in VSCode:
   - Open VSCode
   - Press `Ctrl+Shift+P` (or `Cmd+Shift+P` on macOS)
   - Run "Developer: Install Extension from Location..."
   - Select the `editors/vscode` directory

#### Usage

Once installed, the extension automatically activates for `.cabol` files and provides:

- Syntax highlighting
- Real-time diagnostics
- Code completion with IntelliSense
- Hover information
- Go to definition (`F12`)
- Find references (`Shift+F12`)
- Document outline
- Code formatting (`Shift+Alt+F`)

## Documentation

- [MOVE vs SET Statements](docs/MOVE-vs-SET.md) - Understanding when to use MOVE vs SET
- [UPLC Builtins](docs/UPLC-BUILTINS.md) - Complete reference of available UPLC operations
- [Phase 6 Plan](docs/Phase6-Plan.md) - Parser improvements and feature additions

## Writing CABOL Contracts

### Basic Structure

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. MyContract.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 my-variable PIC X(32).
01 counter PIC 9(10) COMP-5.

LINKAGE SECTION.
01 SCRIPT-CONTEXT.
   05 SCRIPT-TRANSACTION.
   05 REDEEMER-RECORD.
      10 action PIC 9.
   05 SCRIPT-INFO.
      10 DATUM-RECORD.
         15 owner PIC X(28).

PROCEDURE DIVISION.
MAIN.
    IF action = 1
        VALIDATE TRANSACTION
    ELSE
        REJECT TRANSACTION
    END-IF.
    ACCEPT.

END CONTRACT MyContract.
```

### Blockchain Type Shorthands

CABOL provides convenient type shorthands for common blockchain data:

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WALLET-ADDRESS       USAGE IS PKH.           * Expands to PIC X(56)
01 TOKEN-BALANCE        USAGE IS LOVELACE.     * Expands to PIC S9(18) COMP-5  
01 LOCK-TIME           USAGE IS TIMESTAMP.     * Expands to PIC S9(18) COMP-5
01 TOKEN-POLICY        USAGE IS POLICY-ID.     * Expands to PIC X(56)
```

Available blockchain types:
- `PKH` - Public Key Hash (28 raw on-chain bytes; 56 characters only when represented as hex text)
- `POLICY-ID` - Currency Policy ID
- `TX-HASH` - Transaction Hash (32 bytes)
- `SCRIPT-HASH` - Script Hash
- `ASSET-NAME` - Asset Name within a policy
- `DATUM-HASH` - Datum Hash
- `LOVELACE` - ADA amount in lovelace
- `TOKEN-AMOUNT` - Native token amount

Hash fields are 28 or 32 raw bytes on chain. CABOL's blockchain shorthand
types use hex-text storage in source-level records: 28-byte hashes are written
as `PIC X(56)`, while 32-byte hashes are written as `PIC X(64)`. Use
`PIC X(28)` only for data that is already decoded into raw bytes.
- `TIMESTAMP` - POSIX timestamp
- `SLOT` - Slot number
- `EPOCH` - Epoch number

### COPY Statement Support

Include reusable code from copybooks:

```cobol
DATA DIVISION.
LINKAGE SECTION.
* Include standard types
COPY common/types.

* Include with replacements
COPY templates/datum
     REPLACING ==PREFIX== BY ==VESTING==
               ==MAX-SIZE== BY ==10==.
```

Use the `-I` flag to specify copybook directories:

```bash
dune exec cabol -- compile -I copybooks contract.cabol -o contract.uplc
```

### Compilation

Compile CABOL to UPLC:

```bash
dune exec cabol -- compile contract.cabol -o contract.uplc
```

With optimization:

```bash
dune exec cabol -- compile contract.cabol -o contract.uplc -O2
```

With copybook paths:

```bash
dune exec cabol -- compile -I copybooks -I lib contract.cabol -o contract.uplc
```

### Testing

Run the test suite:

```bash
dune test
```

Run LSP tests:

```bash
make test-lsp
```

## Project Structure

```
cabol/
├── src/
│   ├── cabol.ml        # Main compiler CLI (`dune exec cabol`)
│   ├── lsp/            # LSP server (`dune exec cabol-lsp`)
│   ├── parser/         # CABOL parser and lexer
│   ├── common/         # AST and common types
│   ├── cps/            # CPS transformation
│   └── uplc/           # UPLC code generation
├── editors/
│   └── vscode/         # VSCode extension
├── examples/           # Example CABOL contracts
└── test/              # Test suite
    └── lsp/           # LSP-specific tests
```

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests to our repository.

## License

Licensed under the [Apache License, Version 2.0](LICENSE) (`Apache-2.0`).

## Acknowledgments

This project is inspired by COBOL's business-oriented approach and adapted for the modern blockchain era on Cardano.
