# CABOL - Cardano Business Oriented Language

CABOL is a COBOL-inspired domain-specific language designed for writing smart contracts on the Cardano blockchain. It compiles to UPLC (Untyped Plutus Core) and provides a familiar, business-oriented syntax for blockchain development.

> Release scope (v0.1.0 draft): five UPLC compilers — CABOL, PasCard,
> AdaBasic, Karda, CardaLog — plus the Midnight target, shipped as one
> unified `cabol` flake package. See [RELEASE-NOTES.md](RELEASE-NOTES.md)
> for the locked forward surface and [USAGE.md](USAGE.md) for compiler
> and Midnight product commands.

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
git clone https://github.com/your-org/cabol.git
cd cabol
```

2. Set up the development environment:
```bash
echo "use flake" > .envrc
direnv allow
```

3. Build the project:
```bash
dune build
```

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
dune exec bin/cabol-lsp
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
dune exec bin/cabol -- compile -I copybooks contract.cabol -o contract.uplc
```

### Compilation

Compile CABOL to UPLC:

```bash
dune exec bin/cabol -- compile contract.cabol -o contract.uplc
```

With optimization:

```bash
dune exec bin/cabol -- compile contract.cabol -o contract.uplc -O2
```

With copybook paths:

```bash
dune exec bin/cabol -- compile -I copybooks -I lib contract.cabol -o contract.uplc
```

### Testing

Run the test suite:

```bash
dune test
```

Run LSP tests:

```bash
dune exec test/lsp/test_lsp_basic.exe
```

## Project Structure

```
cabol/
├── bin/                 # Executable entry points
│   ├── cabol.ml        # Main compiler CLI
│   └── cabol-lsp/      # LSP server executable
├── src/
│   ├── parser/         # CABOL parser and lexer
│   ├── common/         # AST and common types
│   ├── cps/            # CPS transformation
│   ├── uplc/           # UPLC code generation
│   └── lsp/            # Language Server implementation
├── editors/
│   └── vscode/         # VSCode extension
├── examples/           # Example CABOL contracts
└── test/              # Test suite
    └── lsp/           # LSP-specific tests
```

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests to our repository.

## License

[Insert License Here]

## Acknowledgments

This project is inspired by COBOL's business-oriented approach and adapted for the modern blockchain era on Cardano.
