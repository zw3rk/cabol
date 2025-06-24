# CABOL Language Support for Visual Studio Code

This extension provides rich language support for CABOL (Cardano Business Oriented Language) in Visual Studio Code.

## Features

- **Syntax Highlighting**: Full syntax highlighting for CABOL keywords, data types, and built-in functions
- **IntelliSense**: Auto-completion for CABOL keywords, functions, and snippets
- **Diagnostics**: Real-time syntax error checking and validation
- **Hover Information**: Detailed documentation on hover for keywords and functions
- **Document Outline**: Navigate through contracts, divisions, and data structures
- **Code Snippets**: Quick insertion of common CABOL patterns

## Language Features

### Supported CABOL Constructs

- **Contracts**: Smart contract definitions with validation logic
- **Policies**: Minting policy definitions
- **Functions**: Reusable function definitions
- **Divisions**: IDENTIFICATION, ENVIRONMENT, DATA, and PROCEDURE divisions
- **Data Types**: Support for all CABOL data types including blockchain-specific types
- **Built-in Functions**: All Plutus built-in functions with documentation

### Syntax Highlighting

The extension provides comprehensive syntax highlighting for:
- Keywords (CONTRACT, POLICY, FUNCTION, VALIDATE, REJECT, etc.)
- Control structures (IF, PERFORM, LOOP, CASE, etc.)
- Data definitions (PIC clauses, OCCURS, etc.)
- Built-in functions (SHA2_256, BLAKE2B_256, VERIFY_ED25519_SIGNATURE, etc.)
- Comments (line comments with * or --, block comments with /* */)

## Installation

### From VSIX File

1. Download the .vsix file
2. In VSCode, open the Extensions view (Ctrl+Shift+X)
3. Click the "..." menu and select "Install from VSIX..."
4. Select the downloaded .vsix file

### From Source

1. Clone the repository
2. Navigate to the vscode-extension directory
3. Run `npm install` to install dependencies
4. Run `npm run compile` to build the extension
5. Press F5 in VSCode to launch a new window with the extension loaded

## Configuration

The extension provides the following configuration options:

- `cabol.trace.server`: Enable/disable tracing of communication between VSCode and the language server
- `cabol.serverPath`: Path to a custom CABOL language server (optional)
- `cabol.maxNumberOfProblems`: Maximum number of problems to report per file

## Development

### Building the Extension

```bash
# Install dependencies
npm install

# Compile TypeScript
npm run compile

# Watch mode
npm run watch

# Package the extension
vsce package
```

### Debugging

1. Open the vscode-extension folder in VSCode
2. Press F5 to launch a new VSCode window with the extension loaded
3. Open a .cabol file to test the features

To debug the language server:
1. Use the "Client + Server" launch configuration
2. Set breakpoints in the server code
3. The debugger will attach to the language server process

## Architecture

The extension consists of two main components:

1. **Language Client**: The VSCode extension that manages the UI integration
2. **Language Server**: Provides language intelligence features using the Language Server Protocol

The language server can optionally connect to the CABOL compiler for advanced features like type checking and contract validation.

## Contributing

Contributions are welcome! Please see the main CABOL project repository for contribution guidelines.

## License

This extension is part of the CABOL project and is licensed under the same terms as the main project.