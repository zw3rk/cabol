# Compiler Output Conventions

## How Other Compilers Work

### GCC/Clang (C/C++)
```bash
gcc file.c              # Produces a.out (executable)
gcc -o myprogram file.c # Produces myprogram
gcc -c file.c           # Produces file.o (object file)
gcc -S file.c           # Produces file.s (assembly)
gcc -E file.c           # Outputs preprocessed source to stdout
```

### Rust (rustc)
```bash
rustc main.rs           # Produces main (executable)
rustc -o myapp main.rs  # Produces myapp
rustc --emit=llvm-ir    # Produces main.ll
```

### TypeScript (tsc)
```bash
tsc file.ts             # Produces file.js
tsc file.ts --outFile out.js  # Produces out.js
tsc file.ts --sourceMap # Produces file.js and file.js.map
```

### Java (javac)
```bash
javac File.java         # Produces File.class
javac -d out/ File.java # Produces out/File.class
```

### Go
```bash
go build file.go        # Produces file (executable)
go build -o myapp       # Produces myapp
```

## Common Patterns

1. **Default behavior**: Write to file with predictable name
2. **-o flag**: Specify output filename
3. **stdout**: Only when explicitly requested (usually with `-` or special flag)
4. **Multiple outputs**: Main file + auxiliary files (maps, debug info)
5. **Directory handling**: Create directories if needed

## Proposed CABOL Compiler Behavior

```bash
# Default: produce .uplc file
cabol compile contract.cabol        # Produces contract.uplc

# Custom output name
cabol compile -o validator.uplc contract.cabol

# Output to stdout
cabol compile --stdout contract.cabol
cabol compile -o - contract.cabol    # "-" means stdout

# With source maps
cabol compile --source-map contract.cabol  # Produces contract.uplc + contract.uplc.map

# Specify both outputs
cabol compile -o validator.uplc --source-map-file validator.map contract.cabol

# Other useful flags
cabol compile --no-optimize contract.cabol
cabol compile --target-version 1.0.0 contract.cabol
```

## Implementation Plan

1. Add command-line parsing for:
   - `-o, --output`: Output filename
   - `--stdout`: Force stdout output
   - `--source-map`: Generate source map
   - `--source-map-file`: Custom source map filename

2. Update compile command to:
   - Default to writing `basename.uplc`
   - Support `-` as stdout indicator
   - Generate `.uplc.map` when requested

3. Error handling:
   - Check write permissions
   - Handle existing files (overwrite with warning?)
   - Create parent directories if needed