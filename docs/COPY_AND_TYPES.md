# COPY Statement and Blockchain Types Documentation

This document provides detailed information about CABOL's COPY statement support and blockchain type shorthands.

## COPY Statement Support

### Overview

The COPY statement allows you to include text from external files (copybooks) into your CABOL source code during compilation. This feature promotes code reuse and maintainability by centralizing common definitions.

### Basic Syntax

```cobol
COPY copybook-name.
```

The `.cpy` extension is automatically appended if not specified. No quotes are needed around the filename.

### COPY with REPLACING

The REPLACING clause allows text substitution during copy expansion:

```cobol
COPY copybook-name
     REPLACING ==pattern1== BY ==replacement1==
               ==pattern2== BY ==replacement2==.
```

Patterns and replacements must be enclosed in double equals signs (`==`).

### Copybook Search Path

Copybooks are searched for in the following order:
1. Current directory
2. Directories specified with `-I` command-line option (in order)

File extensions tried (in order):
- `.cpy` (default)
- `.copy`
- `.cabol`
- No extension

### Example Copybook

**copybooks/common/standard_datum.cpy:**
```cobol
      * Standard datum structure
       01 ==PREFIX==-DATUM.
          05 ==PREFIX==-OWNER        USAGE IS PKH.
          05 ==PREFIX==-BENEFICIARY  USAGE IS PKH.
          05 ==PREFIX==-AMOUNT       USAGE IS LOVELACE.
          05 ==PREFIX==-DEADLINE     USAGE IS TIMESTAMP.
```

**Usage in main program:**
```cobol
       DATA DIVISION.
       LINKAGE SECTION.
       COPY common/standard_datum
            REPLACING ==PREFIX== BY ==VESTING==.
```

This expands to:
```cobol
       DATA DIVISION.
       LINKAGE SECTION.
      * Standard datum structure
       01 VESTING-DATUM.
          05 VESTING-OWNER        USAGE IS PKH.
          05 VESTING-BENEFICIARY  USAGE IS PKH.
          05 VESTING-AMOUNT       USAGE IS LOVELACE.
          05 VESTING-DEADLINE     USAGE IS TIMESTAMP.
```

### Best Practices

1. **Organize copybooks by purpose:**
   ```
   copybooks/
   ├── common/          # General-purpose definitions
   ├── types/           # Type definitions
   ├── validation/      # Common validation routines
   └── templates/       # Parameterized templates
   ```

2. **Use meaningful replacement markers:**
   - `==PREFIX==` for name prefixes
   - `==MAX-SIZE==` for array bounds
   - `==DEFAULT-VALUE==` for initial values

3. **Document copybooks:**
   - Include comments explaining purpose and parameters
   - List required REPLACING parameters

4. **Avoid circular dependencies:**
   - CABOL detects and reports circular COPY references

## Blockchain Type Shorthands

### Overview

CABOL provides USAGE clause extensions for common blockchain data types. These shorthands expand to appropriate PIC clauses during compilation.

### Available Types

| Usage Type | Expands To | Description |
|------------|------------|-------------|
| `PKH` | `PIC X(56)` | Public Key Hash as source-level hex text (28 raw bytes = 56 hex chars) |
| `POLICY-ID` | `PIC X(56)` | Currency/Token Policy ID as source-level hex text |
| `TX-HASH` | `PIC X(64)` | Transaction Hash (32 bytes = 64 hex chars) |
| `SCRIPT-HASH` | `PIC X(56)` | Script Hash |
| `ASSET-NAME` | `PIC X(64)` | Asset Name within a policy |
| `DATUM-HASH` | `PIC X(64)` | Datum Hash |
| `LOVELACE` | `PIC S9(18) COMP-5` | ADA amount in lovelace |
| `TOKEN-AMOUNT` | `PIC S9(18) COMP-5` | Native token amount |
| `TIMESTAMP` | `PIC S9(18) COMP-5` | POSIX timestamp in milliseconds |
| `SLOT` | `PIC 9(10) COMP-5` | Blockchain slot number |
| `EPOCH` | `PIC 9(5) COMP-5` | Epoch number |

On-chain hashes are bytestrings. These shorthand types use hex-text storage in
CABOL records so they can be written and inspected directly in source and test
data. Use explicit `PIC X(28)` or `PIC X(32)` only for fields that are already
decoded into raw bytes.

### Usage Examples

```cobol
DATA DIVISION.
WORKING-STORAGE SECTION.
* Simple declarations
01 SELLER-ADDRESS          USAGE IS PKH.
01 PAYMENT-AMOUNT          USAGE IS LOVELACE.
01 SALE-END-TIME          USAGE IS TIMESTAMP.

* In group items
01 TOKEN-INFO.
   05 TOKEN-POLICY         USAGE IS POLICY-ID.
   05 TOKEN-NAME           USAGE IS ASSET-NAME.
   05 TOKEN-QUANTITY       USAGE IS TOKEN-AMOUNT.

* With initial values
01 MIN-ADA                 USAGE IS LOVELACE VALUE 2000000.
01 MAX-SLOT                USAGE IS SLOT VALUE 999999999.

LINKAGE SECTION.
01 VESTING-DATUM.
   05 OWNER-PKH            USAGE IS PKH.
   05 BENEFICIARY-PKH      USAGE IS PKH.
   05 UNLOCK-TIME          USAGE IS TIMESTAMP.
   05 VESTED-AMOUNT        USAGE IS LOVELACE.
```

### Integration with COPY

Blockchain types work seamlessly with COPY statements:

**copybook:**
```cobol
       01 ==CONTRACT==-PARTICIPANTS.
          05 ==CONTRACT==-SELLER     USAGE IS PKH.
          05 ==CONTRACT==-BUYER      USAGE IS PKH.
          05 ==CONTRACT==-ARBITER    USAGE IS PKH.
```

**Usage:**
```cobol
       COPY participants
            REPLACING ==CONTRACT== BY ==ESCROW==.
```

### Type Safety

The blockchain types maintain COBOL's type safety:
- Numeric types (`LOVELACE`, `TIMESTAMP`, etc.) can be used in arithmetic
- String types (`PKH`, `TX-HASH`, etc.) can be compared and moved
- COMP-5 usage ensures efficient storage and computation

### Compiler Behavior

1. **Expansion Phase**: Blockchain usage types are expanded early in compilation
2. **Validation**: The compiler validates that usage types are used appropriately
3. **Optimization**: Expanded types participate in normal optimization passes

## Command-Line Options

### Copy-Related Options

- `-I <directory>` or `--copy-path <directory>`: Add directory to copybook search path
- Multiple `-I` options can be specified
- Directories are searched in the order specified

### Example Commands

```bash
# Single copy directory
dune exec bin/cabol -- compile -I copybooks contract.cabol -o contract.uplc

# Multiple copy directories
dune exec bin/cabol -- compile -I copybooks -I lib -I vendor contract.cabol -o contract.uplc

# With optimization and copy paths
dune exec bin/cabol -- compile -O2 -I copybooks contract.cabol -o contract.uplc
```

## Migration Guide

### Converting Existing Contracts

1. **Extract common patterns to copybooks:**
   - Linkage section definitions
   - Working storage templates
   - Standard validation routines

2. **Replace verbose type definitions:**
   ```cobol
   * Old:
   05 BENEFICIARY    PIC X(56).
   
   * New:
   05 BENEFICIARY    USAGE IS PKH.
   ```

3. **Use COPY for standard structures:**
   ```cobol
   * Old: Inline datum definition
   01 DATUM.
      05 OWNER       PIC X(56).
      05 AMOUNT      PIC S9(18) COMP-5.
   
   * New: Use copybook
   COPY standard/datum.
   ```

### Backward Compatibility

- Traditional PIC clauses remain fully supported
- Blockchain types are optional enhancements
- COPY statements are preprocessed, so output remains standard CABOL

## Troubleshooting

### Common Issues

1. **Copybook not found:**
   - Check file exists with .cpy extension
   - Verify -I paths are correct
   - Use relative paths from current directory

2. **REPLACING pattern not working:**
   - Ensure patterns use `==pattern==` format
   - Check for typos in pattern names
   - Patterns are case-sensitive

3. **Type expansion errors:**
   - Verify blockchain type name is correct
   - Check for typos (e.g., `LOVLACE` vs `LOVELACE`)
   - Ensure USAGE IS syntax is complete

### Debug Tips

- Use `--verbose` flag to see preprocessing steps
- Check generated .uplc file to verify expansions
- Test copybooks independently first
