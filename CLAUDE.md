# CLAUDE.md - CABOL Implementation Project

## Project Overview

This document provides comprehensive instructions for implementing CABOL (Cardano Business Oriented Language), a domain-specific language designed for the Cardano blockchain ecosystem. The implementation will compile CABOL source code into UPLC (Untyped Plutus Core) using OCaml.

## Project Goals

1. **Implement a complete CABOL-to-UPLC compiler** with cleanly separated compilation stages
2. **Create a robust parser** for the CABOL language
3. **Develop sample contracts** for testing and validation
4. **Apply CPS transformation** to the CABOL AST
5. **Build a compiler** from CPS-transformed CABOL to UPLC
6. **Maintain extensibility** for future optimization passes

## Technical Architecture

### Compilation Pipeline

The CABOL compiler will follow this staged architecture:

```
CABOL Source → Parser → AST → CPS Transformation → CPS AST → UPLC Compiler → UPLC
```

Each stage is designed to be modular and independently testable, facilitating future optimizations and enhancements.

### Key Components

1. **Parser Module**: Transforms CABOL source code into an Abstract Syntax Tree (AST)
2. **CPS Transformer**: Converts the AST into Continuation-Passing Style form
3. **UPLC Compiler**: Generates UPLC code from the CPS-transformed AST
4. **Test Suite**: Sample CABOL contracts for validation

## Environment Setup

### Prerequisites

- Nix package manager with flakes enabled
- direnv for automatic environment loading

### Initial Setup

1. Create a `.envrc` file with the following content:
   ```bash
   use flake
   ```

2. Set up the `flake.nix` using flake-parts for modular configuration

3. Include the task management tool:
   ```nix
   # Add github:zw3rk/gtd to the flake inputs and development shell
   ```

### Environment Management Protocol

**IMPORTANT**: When modifications are made to `flake.nix` that require environment reloading:

1. I will provide a comprehensive summary of:
   - Current implementation state
   - Changes made to the environment
   - Next steps in the development process

2. You will need to:
   - Run `direnv reload` or `direnv allow`
   - Restart the session with the provided summary to continue

This ensures environment consistency and prevents development disruptions.

## Task Management

We utilize the GTD (Getting Things Done) task management system from `github:zw3rk/gtd`.

### GTD Integration

- The tool is integrated into our development environment via `flake.nix`
- Usage instructions: [GTD LLM Agent Usage Guide](https://github.com/zw3rk/gtd/blob/master/LLM_AGENT_USAGE.md)

### Task Organization

Tasks are organized into the following categories:
- **Parser Development**: Lexing, parsing, AST construction
- **CPS Transformation**: AST transformation logic
- **UPLC Compilation**: Code generation and target integration
- **Testing**: Contract examples and test suite development
- **Documentation**: Code documentation and usage guides

## Implementation Stages

### Stage 1: Environment Setup
- Configure `flake.nix` with OCaml development dependencies
- Set up GTD task management
- Establish project structure

### Stage 2: Parser Development
- Design CABOL grammar specification
- Implement lexer using OCaml's lexing tools
- Build recursive descent parser or use parser generator
- Create AST data structures

### Stage 3: Sample Contracts
- Write simple CABOL contracts for testing
- Cover basic language features
- Create more complex examples progressively

### Stage 4: CPS Transformation
- Implement AST traversal mechanisms
- Apply CPS transformation rules
- Maintain semantic equivalence
- Generate CPS-form AST

### Stage 5: UPLC Compilation
- Map CPS constructs to UPLC primitives
- Implement code generation logic
- Ensure correct UPLC output format
- Validate generated code

### Stage 6: Testing & Validation
- Unit tests for each component
- Integration tests for full pipeline
- Validate sample contracts compile correctly
- Performance benchmarking (see Performance Measurement section)

## Development Guidelines

### Code Organization

```
cabol/
├── flake.nix
├── .envrc
├── src/
│   ├── parser/
│   ├── cps/
│   ├── uplc/
│   └── common/
├── test/
│   ├── contracts/
│   └── unit/
└── docs/
```

### Coding Standards

- Use OCaml best practices and idioms
- Maintain clear separation between compilation stages
- Document all public interfaces
- Write tests alongside implementation

### Future Considerations

While optimization passes are not the initial focus, the architecture should support:
- Dead code elimination
- Constant folding
- Inlining optimizations
- Size reduction techniques

## Performance Measurement

**IMPORTANT**: Performance optimization for CABOL is measured differently than typical compilers:

1. **Metrics**: Performance is measured in Cardano execution units (CPU and memory consumption) as reported by `pluc`, not wall-clock compilation time.

2. **Tool**: We use `pluc` (Plutus Core interpreter) to execute the generated UPLC and measure resource consumption.
   - Note: `pluc` is not fully ready yet, so performance optimization tasks are deferred.

3. **Goal**: The optimization target is to generate UPLC code that consumes fewer on-chain resources when executed, not to make the compiler itself faster.

4. **Benchmarking**: When `pluc` becomes available:
   - Execute compiled contracts with `pluc`
   - Measure CPU steps and memory units consumed
   - Compare different optimization strategies based on these metrics
   - Profile hot spots in the generated UPLC code

This approach ensures our optimizations directly benefit the on-chain execution costs for smart contract users.

## Detailed Documentation (lode/)

The `lode/` directory contains living documentation maintained alongside the code:

- **`lode/ARCHITECTURE.md`** — Full compilation pipeline, module inventory, data flow
- **`lode/STATE.md`** — Feature status matrix: what works, what's partial, what's stubbed
- **`lode/GAPS.md`** — Missing features and correctness issues, ordered by severity
- **`lode/DEBT.md`** — Dead code, mutable state audit, design issues
- **`lode/ROADMAP.md`** — Prioritized continuation plan

Consult these before starting work on any feature or fix. Update them when the state changes.

## Additional Resources

- **CABOL Documentation**: Available in the `docs/` directory
- **UPLC Specification**: Plutus Core documentation
- **OCaml Resources**: Relevant compiler construction materials

## Getting Started

1. Clone the repository
2. Ensure Nix flakes and direnv are installed
3. Run `direnv allow` in the project directory
4. Follow the implementation stages sequentially
5. Use GTD for task tracking and management

---

*This document serves as the primary guide for Claude AI assistance in implementing the CABOL compiler. It should be updated as the project evolves and new requirements emerge.*

## Memories
1. Regularly create high quality commits to track our progress.
2. Do not create unnecesssary markdown files.
3. Ensure to use the `gtd` program exclusively for task tracking after initial project setup.
4. This is a Cardano Blockchain Language. We want to follow COBOL in spirit, but we MUST compile down to UPLC. Always keep this in mind. If there are UPLC builtins, we must expose them somehow in CABOL.
5. Our parser should always produce high quality error messages that are easy to understand, and point to the exact location of the issue.
6. Our compiler must always produce good code (uplc), and the sourcemap (uplc.map) alongside. Compilation errors must be easy to understand, and act upon.
7. This project is not public yet, we can make breaking changes, if necessary. For breaking changes ask the user for review and confirmation. Then note them down.