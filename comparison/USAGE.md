# CABOL Comparison Compilation - Usage Guide

The compile scripts expect local compiler checkouts under
`comparison/compilers/`. Those trees were not imported into master (too large
and they are not CABOL source). Historical UPLC output lives in
`comparison/output/uplc/`. See `COMPILER_BUILD_GUIDE.md` to rebuild compilers.

Do not apply the experimental `flake.nix` from the old comparison branch to
this repository.

## Quick Start

To compile all supported languages to UPLC:

```bash
nix develop -c bash -c "./comparison/scripts/compile-all.sh"
```

## Individual Compiler Usage

### Aiken
```bash
nix develop -c bash -c "./comparison/scripts/compile-aiken.sh"
# or for direct compilation:
nix develop -c bash -c "./comparison/scripts/compile-aiken-direct.sh"
```

### OpShin
```bash
nix develop -c bash -c "./comparison/scripts/compile-opshin.py"
```

### plu-ts
```bash
nix develop -c bash -c "./comparison/scripts/compile-pluts.sh"
```

### Scalus
```bash
nix develop -c bash -c "./comparison/scripts/compile-scalus.sh"
```

## Output Location

All compiled UPLC files are written to:
```
comparison/output/uplc/<language>/
```

## Troubleshooting

### Aiken Issues
- The Aiken compiler requires specific project structure
- Use compile-aiken-direct.sh if the main script fails
- Check build.log in the compiler directory

### OpShin Issues
- Requires Python virtual environment activation
- Examples must have proper imports from opshin.prelude

### Environment Issues
- Always use `nix develop -c` to ensure proper environment
- Run `direnv reload` after flake.nix changes

## Current Status

| Compiler | Build Status | Script Status | Notes |
|----------|--------------|---------------|-------|
| Aiken | ✅ Built | ⚠️ Issues | Project structure requirements |
| OpShin | ✅ Built | ⚠️ Fixed | API changes addressed |
| plu-ts | ✅ Built | ✅ Ready | Should work |
| Scalus | ✅ Built | ✅ Ready | Should work |
| Plutarch | ❌ Missing deps | ❌ | Needs libblst |
| PlutusTx | ❌ Not built | ❌ | Needs CHaP setup |