# CABOL Language Support for Visual Studio Code

This extension provides rich language support for CABOL (Cardano Business Oriented Language) in Visual Studio Code.

## Features

- **Syntax Highlighting**: Full syntax highlighting for CABOL files
- **IntelliSense**: Auto-completion for keywords, variables, and paragraphs
- **Diagnostics**: Real-time syntax and semantic error checking
- **Go to Definition**: Navigate to variable and paragraph definitions
- **Find References**: Find all usages of symbols
- **Hover Information**: View type information and documentation on hover
- **Document Symbols**: Outline view of contracts, divisions, and data items
- **Document Formatting**: Format CABOL code with proper indentation

## Requirements

- The CABOL Language Server (`cabol-lsp`) must be installed and available in your PATH
- Or build it from source in your CABOL project

## Installation

### From Source

1. Build the CABOL compiler and LSP server:
   ```bash
   cd /path/to/cabol
   make build-lsp
   ```

2. Install the VSCode extension:
   ```bash
   cd editors/vscode
   npm install
   npm run compile
   ```

3. Open the extension in VSCode:
   ```bash
   code .
   ```

4. Press F5 to run the extension in a new VSCode window

### From VSIX Package

1. Build the extension package:
   ```bash
   cd editors/vscode
   npm install
   npm run compile
   vsce package
   ```

2. Install the generated .vsix file in VSCode:
   - Open VSCode
   - Go to Extensions view (Ctrl+Shift+X)
   - Click "..." menu → "Install from VSIX..."
   - Select the generated cabol-vscode-*.vsix file

## Configuration

The extension provides the following configuration options:

- `cabol.server.path`: Path to the CABOL language server executable (default: `cabol-lsp`)
- `cabol.trace.server`: Enable tracing of communication between VSCode and the language server

## Usage

1. Open a `.cabol` file
2. The extension will automatically activate and start providing language features
3. Check the Output panel (View → Output → CABOL Language Server) for server logs

## Development

To work on the extension:

1. Clone the CABOL repository
2. Navigate to `editors/vscode`
3. Run `npm install` to install dependencies
4. Open in VSCode and press F5 to debug

## Known Issues

- Incremental document synchronization is not yet implemented (full document sync only)
- Cross-file references are not yet supported

## Contributing

Contributions are welcome! Please submit issues and pull requests to the CABOL repository.