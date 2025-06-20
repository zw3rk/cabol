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

The CABOL compiler currently supports:

```bash
# Parse and validate a CABOL file
cabol parse <file.cabol>
```

Commands in development:

```bash
# Compile to UPLC (not yet implemented)
cabol compile <file.cabol> -o <output.uplc>

# Show AST (not yet implemented)
cabol ast <file.cabol>

# Show CPS-transformed AST (not yet implemented)
cabol cps <file.cabol>
```

### Example Usage

```bash
# Parse a simple contract
$ cabol parse test/contracts/tiny.cabol
Successfully parsed: test/contracts/tiny.cabol
Contract: Tiny

# Test parser on all sample contracts
$ make test-parser
```

## Development Commands

```bash
# Watch mode (auto-rebuild)
make watch

# Run parser tests
make test-parser

# Run CPS transformation tests
make cps-test

# Run UPLC generation tests
make uplc-test
```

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