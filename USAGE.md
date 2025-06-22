# CABOL Compiler Usage

## Basic Commands

### Compile to file (default)
```bash
cabol compile contract.cabol
# Creates: contract.uplc
```

### Compile with custom output name
```bash
cabol compile -o myvalidator.uplc contract.cabol
# Creates: myvalidator.uplc
```

### Compile to stdout (old behavior)
```bash
cabol compile --stdout contract.cabol
# or
cabol compile -o - contract.cabol
```

### Generate source maps
```bash
cabol compile --source-map contract.cabol
# Creates: contract.uplc and contract.uplc.map
```

### Disable optimizations
```bash
cabol compile --no-optimize contract.cabol
```

## Other Commands

### Parse and validate
```bash
cabol parse contract.cabol
```

### Show AST
```bash
cabol ast contract.cabol
```

### Show CPS transformation
```bash
cabol cps contract.cabol
```

## Full Command Line Options

```
Usage: cabol <command> [options] <file>
Commands:
  parse    Parse and validate a CABOL source file
  ast      Parse and display the AST
  cps      Transform to CPS and display
  compile  Compile to UPLC

Options:
  -o FILE                  Output to FILE (use '-' for stdout)
  --output FILE            Output to FILE (use '-' for stdout)
  --stdout                 Output to stdout
  --source-map             Generate source map file
  --source-map-file FILE   Write source map to FILE
  --no-optimize            Disable optimizations
  -help                    Display this list of options
  --help                   Display this list of options
```

## Examples

### Typical validator compilation
```bash
# Compile time-lock.cabol to time-lock.uplc
cabol compile time-lock.cabol

# Deploy the validator
cardano-cli transaction build-script \
  --script-file time-lock.uplc \
  --out-file time-lock.script
```

### Development workflow
```bash
# Compile with source maps for debugging
cabol compile --source-map --no-optimize mycontract.cabol

# Test the output
cabol parse mycontract.cabol  # Validate syntax
cabol cps mycontract.cabol     # Check CPS transformation
```

### Integration with other tools
```bash
# Pipe to UPLC simulator
cabol compile --stdout contract.cabol | uplc-sim

# Generate and analyze
cabol compile contract.cabol
uplc-size contract.uplc
```

## Output Files

- `*.uplc` - The compiled UPLC code
- `*.uplc.map` - Source map for debugging (when --source-map is used)

## Notes

- The compiler now writes to files by default (like gcc, rustc, etc.)
- Use `--stdout` or `-o -` for the old behavior of outputting to stdout
- Parent directories are created automatically if needed
- Source maps are a work in progress and currently contain minimal information