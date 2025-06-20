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

## Compiler Invocation (once implemented)

```bash
# Parse a CABOL file
cabol parse <file.cabol>

# Compile to UPLC
cabol compile <file.cabol> -o <output.uplc>

# Show AST
cabol ast <file.cabol>

# Show CPS-transformed AST
cabol cps <file.cabol>

# Validate CABOL syntax
cabol check <file.cabol>
```

## Development Commands

```bash
# Watch mode (auto-rebuild)
make watch

# Run parser tests
make parser-test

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