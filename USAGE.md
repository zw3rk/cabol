# CABOL Compiler Usage

## Build Commands

```bash
# Build the compiler
make build

# Run tests
make test

# Start REPL
make repl

# Format code
make fmt

# Generate documentation
make doc
```

## Compiler Commands

The CABOL compiler supports the following commands:

```bash
# Parse and validate a CABOL file
cabol parse <file.cabol>

# Display the AST (Abstract Syntax Tree)
cabol ast <file.cabol>

# Display the CPS (Continuation-Passing Style) transformation
cabol cps <file.cabol>

# Compile to UPLC (Untyped Plutus Core)
cabol compile <file.cabol>
```

### Example Usage

```bash
# Parse a simple contract
$ cabol parse test/contracts/tiny.cabol
Successfully parsed: test/contracts/tiny.cabol
Contract: Tiny

# Compile a contract to UPLC
$ cabol compile test/contracts/simple.cabol
(program 1.0.0 (lam datum_5_0 (lam redeemer_4_0 (lam scriptContext_3_0 ...))))

# View CPS transformation
$ cabol cps test/contracts/minimal.cabol
CPS Contract: MinimalReject
Parameters: datum, redeemer, scriptContext
Body:
let datum =
getDatum() -> datum_2 in
...
```

## Development Commands

```bash
# Watch mode (auto-rebuild)
make watch

# Test compilation of all sample contracts
make test-contracts

# Run unit tests only
make test-unit

# Run integration tests only
make test-integration
```

## Current Limitations

1. **Array Access**: The parser doesn't support array element access syntax like `FIELD(INDEX)`
2. **Time Validation**: Time-based validation primitives (`VALIDATE TIME-RANGE IS AFTER/BEFORE`) are not yet implemented in UPLC codegen
3. **Complex Primitives**: Some blockchain-specific operations (output assertions, minting checks) need UPLC implementation

## Working Contracts

The following sample contracts compile successfully:
- `minimal.cabol` - Always rejects transactions
- `simple.cabol` - Validates that amount is not greater than 1000
- `tiny.cabol` - Always accepts transactions

## Task Management

```bash
# List all tasks
make tasks
gtd list

# Add a new task
make task-add TASK="Implement lexer module"
gtd add "Implement lexer module"

# Mark task as done
make task-done ID=1
gtd done 1

# Show task details
gtd show 1
```

## Environment Management

```bash
# Allow direnv (after flake.nix changes)
direnv allow

# Reload environment
direnv reload

# Enter Nix shell manually
nix develop
```