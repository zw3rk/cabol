# Multi-Language Cardano Compiler Build Guide

This guide records how the 2025 compiler comparison built Aiken, OpShin,
plu-ts, Scalus, Plutarch, and PlutusTx **outside** the CABOL flake.

Do **not** merge the experimental `flake.nix` / `flake-ghc96.nix` from
`cabol-comparison-compilation` into this repository. Keep compiler checkouts
under `comparison/compilers/` (gitignored) and run the scripts in
`comparison/scripts/`.

## Prerequisites

Use a throwaway Nix shell or the language-native toolchain for each compiler.
The CABOL flake does not vendor those compilers.

## Compiler Status

| Compiler | Language | Build Status | Compilation Script |
|----------|----------|--------------|-------------------|
| Aiken | Rust | ✅ Built | ✅ Created |
| OpShin | Python | ✅ Built | ✅ Created |
| plu-ts | TypeScript | ✅ Built | ✅ Created |
| Scalus | Scala | ✅ Built | ✅ Created |
| Plutarch | Haskell | ❌ Needs libblst | ❌ Pending |
| PlutusTx | Haskell | ❌ Needs build | ❌ Pending |

## Building Each Compiler

### 1. Aiken (Rust-based)

```bash
cd comparison/compilers/aiken
git clone https://github.com/aiken-lang/aiken.git
cd aiken
cargo build --release
```

**Binary location**: `target/release/aiken`

### 2. OpShin (Python-based)

```bash
cd comparison/compilers/opshin
git clone https://github.com/OpShin/opshin.git
cd opshin
python -m venv venv
source venv/bin/activate
pip install -e .
```

### 3. plu-ts (TypeScript-based)

```bash
cd comparison/compilers/pluts
git clone https://github.com/HarmonicLabs/plu-ts.git
cd plu-ts
npm install
npm run build
```

### 4. Scalus (Scala-based)

```bash
cd comparison/compilers/scalus
git clone https://github.com/nau/scalus.git
cd scalus
sbt compile
```

### 5. Plutarch (Haskell - Pending)

**Requirements**: pkg-config and libblst need to be added to flake.nix

```bash
cd comparison/compilers/plutarch
git clone https://github.com/Plutonomicon/plutarch-plutus.git
cd plutarch-plutus
# Create cabal.project with CHaP configuration
cabal build all
```

### 6. PlutusTx (Haskell - Pending)

```bash
cd comparison/compilers/plutustx
git clone https://github.com/IntersectMBO/plutus.git
cd plutus
# Requires CHaP configuration
cabal build plutus-tx plutus-tx-plugin
```

## Compiling Smart Contracts

### Individual Compilation

Each compiler has its own compilation script in `comparison/scripts/`:

```bash
# Aiken
./comparison/scripts/compile-aiken.sh

# OpShin
./comparison/scripts/compile-opshin.py

# plu-ts
./comparison/scripts/compile-pluts.sh

# Scalus
./comparison/scripts/compile-scalus.sh
```

### Compile All Languages

Run the master compilation script:

```bash
./comparison/scripts/compile-all.sh
```

This will:
1. Run all available compilers
2. Generate UPLC files in `comparison/output/uplc/<language>/`
3. Create a summary report
4. Log any errors

## Output Structure

```
comparison/output/uplc/
├── aiken/
│   ├── hello_world.uplc
│   └── ...
├── opshin/
│   ├── gift.uplc
│   ├── gift.json
│   └── ...
├── pluts/
│   ├── hello_pluts.uplc
│   ├── hello_pluts.json
│   └── ...
├── scalus/
│   ├── HelloValidator.uplc
│   ├── HelloValidator.json
│   └── ...
└── compilation-summary.json
```

## Troubleshooting

### Aiken Issues
- Ensure Rust toolchain is available: `rustc --version`
- Build logs: `comparison/compilers/aiken/aiken/build.log`

### OpShin Issues
- Activate virtual environment before running
- Check Python version: `python --version` (should be 3.11)

### plu-ts Issues
- Ensure Node.js 18+ is available: `node --version`
- Check npm installation: `npm --version`

### Scalus Issues
- Ensure JDK 17 is available: `java --version`
- SBT version: `sbt --version`

### Plutarch/PlutusTx Issues
- Missing dependencies: pkg-config, libblst
- CHaP configuration required
- Check GHC version: `ghc --version` (should be 9.6.x)

## Adding New Compilers

To add a new compiler:

1. Update `flake.nix` with required dependencies
2. Create directory: `comparison/compilers/<name>/`
3. Clone and build the compiler
4. Create compilation script: `comparison/scripts/compile-<name>.sh`
5. Update `compile-all.sh` to include the new compiler
6. Update this documentation

## Performance Notes

- Compilation times vary significantly between languages
- First-time builds download many dependencies
- Subsequent compilations are much faster
- UPLC output sizes vary based on optimization levels

## Next Steps

1. Fix Plutarch dependencies (add pkg-config and libblst to flake.nix)
2. Complete PlutusTx build process
3. Create compilation scripts for Plutarch and PlutusTx
4. Implement UPLC validation and comparison tools
5. Add benchmarking capabilities