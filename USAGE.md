# CABOL Compiler Usage

> **Deployment**: For the full compile → serialize → deploy-on-chain
> workflow, see [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md).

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
  parse       Parse and validate a CABOL source file
  ast         Parse and display the AST
  cps         Transform to CPS and display
  compile     Compile to UPLC
  run         Compile and evaluate with pluc
  batch       Compile multiple files matching a pattern
  watch       Watch directories and compile on changes
  preprocess  Show preprocessed source (after COPY expansion)

Options:
  -o FILE                  Output to FILE (use '-' for stdout)
  --output FILE            Output to FILE (use '-' for stdout)
  --stdout                 Output to stdout
  --source-map             Generate source map file
  --source-map-file FILE   Write source map to FILE
  -O LEVEL                 Set optimization level (0, 1, 2)
  --no-optimize            Disable optimizations (same as -O0)
  --compact                Use compact output format (no indentation)
  -I DIR                   Add DIR to copybook search path
  --copy-path DIR          Add DIR to copybook search path
  --validate               Run validation checks on the contract
  -v, --verbose            Enable verbose output
  --parallel               Run batch compilations in parallel
  --watch DIR              Watch directory for changes
  --output-dir DIR         Output directory for batch/watch modes
  -help                    Display this list of options
  --help                   Display this list of options
```

## Examples

### Typical validator compilation
```bash
cabol compile test/contracts/vesting.cabol
# Creates: test/contracts/vesting.uplc
```

### Serialize for cardano-cli
```bash
pluc --echo --output-format flat vesting.uplc > vesting.flat
scripts/make_envelope.sh vesting.flat "SIMPLE-VESTING" 3 > vesting.plutus
# See docs/DEPLOYMENT.md for the full on-chain workflow
```

### Development workflow
```bash
# Compile with source maps for debugging
cabol compile --source-map --no-optimize mycontract.cabol

# Test the output
cabol parse mycontract.cabol  # Validate syntax
cabol cps mycontract.cabol     # Check CPS transformation
```

### Integration with pluc
```bash
# Verify UPLC syntax
pluc --parse-only contract.uplc

# Test with mock ScriptContext
pluc contract.uplc --arg '(con data (Constr 0 [...]))'

# Estimate execution costs
pluc --costs-stdout contract.uplc --arg '(con data (...))'

# Run integration test suite
scripts/test_pluc_integration.sh
```

## Output Files

- `*.uplc` — Compiled UPLC code (textual)
- `*.uplc.map` — Source map for debugging (when `--source-map` is used)
- `*.flat` — Flat binary encoding (via `pluc --echo --output-format flat`)
- `*.plutus` — JSON text envelope for cardano-cli (via `scripts/make_envelope.sh`)

## Helper Scripts

| Script | Description |
|--------|-------------|
| `scripts/make_envelope.sh` | Convert `.flat` to cardano-cli JSON text envelope |
| `scripts/test_pluc_integration.sh` | Integration tests with mock ScriptContext |
| `scripts/compile_all_contracts.sh` | Batch compile all test contracts |
| `scripts/regression_test.sh` | Run regression test suite |

## Notes

- The compiler writes to files by default (like gcc, rustc, etc.)
- Use `--stdout` or `-o -` for stdout output
- Parent directories are created automatically if needed
- Source maps are a work in progress and currently contain minimal information
- See [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) for on-chain deployment