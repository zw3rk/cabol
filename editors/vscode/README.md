# CABOL Language Support for Visual Studio Code

This extension provides comprehensive language support for the CABOL language family in Visual Studio Code, enabling a modern IDE experience for blockchain smart contract development.

## Supported languages (13)

All thirteen CABOL-family languages are registered with syntax highlighting, snippets and LSP/DAP wiring:

| Language | File extension | Language id |
| --- | --- | --- |
| CABOL | `.cabol` | `cabol` |
| PasCard | `.pascard` | `pascard` |
| AdaBasic | `.abas` | `adabasic` |
| CardaLog | `.clog` | `cardalog` |
| Karda | `.karda` | `karda` |
| CardaQL | `.upql` | `cardaql` |
| uplC | `.upc` | `uplc-c` |
| SPADA | `.ada` | `spada` |
| Forthano | `.4th` | `forthano` |
| LamAda | `.lama` | `lamada` |
| LinAda | `.lina` | `linada` |
| AdaTalk | `.atalk` | `adatalk` |
| Obj-uplC | `.m` (first line `// Obj-uplC` or `@validator`/`@record`/...) | `obj-uplc` |

The `.m` extension collides globally with stock Objective-C/MATLAB; the Obj-uplC contribution therefore registers **no** `.m` extension and matches by `firstLine` only: `^\s*(//\s*Obj-uplC\b|@(validator|record|variant|opaque|params|target)\b)`. Plain `.m` files without an Obj-uplC marker on the first line stay with the stock grammars. To force Obj-uplC for a file, set the language to `obj-uplc` explicitly.

The language server is the single `cabol-lsp` binary for all thirteen languages; the step-through debugger is `cabol-dap` over the compiled UPLC source maps.

## Features

### Syntax Highlighting
- Full COBOL-style syntax highlighting with TextMate grammar
- Support for all CABOL keywords, divisions, and constructs
- Special highlighting for:
  - Picture clauses (`PIC X(32)`, `PIC 9(10)`)
  - Computational types (`COMP-5`, `BINARY`)
  - Blockchain-specific keywords (`DATUM-RECORD`, `REDEEMER-RECORD`, `SCRIPT-CONTEXT-RECORD`)
  - Transaction operations (`VALIDATE`, `REJECT TRANSACTION`)

### IntelliSense & Code Completion
- **Context-aware completions**:
  - Paragraph names after `PERFORM`
  - Variable names after `MOVE`, `ADD`, `SUBTRACT`, etc.
  - Condition names after `IF`
  - Picture clause templates after `PIC`/`PICTURE`
- **Smart keyword suggestions** based on cursor position
- **Variable and paragraph completion** from the current document
- **Snippet support** for common patterns

### Diagnostics & Error Checking
- **Real-time syntax checking** as you type
- **Semantic validation**:
  - Undefined variable detection
  - Duplicate symbol detection
  - Contract name validation (END CONTRACT must match CONTRACT-ID)
  - Missing required MAIN paragraph
- **Clear error messages** with line and column information

### Code Navigation
- **Go to Definition** (`F12`): Jump to where variables and paragraphs are defined
- **Find References** (`Shift+F12`): Find all occurrences of a symbol
- **Peek Definition** (`Alt+F12`): View definitions inline
- **Document Symbols** (`Ctrl+Shift+O`): Quick navigation within file

### Code Intelligence
- **Hover Information**:
  - Variable types and picture clauses
  - Usage information (DISPLAY, COMP-5, etc.)
  - Condition values for 88-level items
  - Keyword documentation
- **Document outline** in Explorer sidebar
- **Breadcrumb navigation** support

### Code Formatting
- **Document formatting** (`Shift+Alt+F`): Proper COBOL-style indentation
- **Format on save** support (when enabled in VSCode settings)
- Configurable indentation rules

## Requirements

- The CABOL Language Server (`cabol-lsp`) must be installed and available in your PATH
- Or build it from source in your CABOL project

## Installation

### Prerequisites

1. **CABOL Language Server**: Build and install the LSP server first:
   ```bash
   cd /path/to/cabol
   dune build bin/cabol-lsp
   # Optionally, install to PATH:
   dune install
   ```

### Installing the Extension

#### Method 1: Development Mode (Recommended for testing)

1. Clone the CABOL repository:
   ```bash
   git clone https://github.com/your-org/cabol.git
   cd cabol/editors/vscode
   ```

2. Install dependencies and compile:
   ```bash
   npm install
   npm run compile
   ```

3. Open in VSCode and test:
   ```bash
   code .
   # Press F5 to launch a new VSCode window with the extension
   ```

#### Method 2: Install from VSIX

1. Build the extension package:
   ```bash
   cd editors/vscode
   npm install
   npm run compile
   npm run package  # or: vsce package
   ```

2. Install the generated .vsix file:
   - Open VSCode
   - Press `Ctrl+Shift+P` (or `Cmd+Shift+P` on macOS)
   - Run "Extensions: Install from VSIX..."
   - Select the generated `cabol-*.vsix` file

## Configuration

### Extension Settings

Configure the extension through VSCode settings (`File > Preferences > Settings` or `Ctrl+,`):

- **`cabol.serverPath`**: Path to the CABOL language server executable
  - Default: `cabol-lsp` (searches in PATH)
  - Example: `/usr/local/bin/cabol-lsp`
- **`cabol.trace.server`**: Enable LSP communication tracing for debugging
  - Options: `off`, `messages`, `verbose`
  - Default: `off`

### Example Configuration

```json
{
  "cabol.serverPath": "/path/to/cabol/bin/cabol-lsp",
  "cabol.trace.server": "messages",
  "[cabol]": {
    "editor.formatOnSave": true,
    "editor.tabSize": 4,
    "editor.insertSpaces": true
  }
}
```

## Usage

### Getting Started

1. **Create a new CABOL file**: Save a file with `.cabol` extension
2. **Extension activates automatically** when you open a CABOL file
3. **Status bar** shows "CABOL LSP" when the server is running
4. **Check server status**: View → Output → Select "CABOL Language Server"

### Writing CABOL Code

#### Basic Structure Template
```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. MyContract.

ENVIRONMENT DIVISION.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 my-data PIC X(32).

LINKAGE SECTION.
01 DATUM-RECORD.
01 REDEEMER-RECORD.
01 SCRIPT-TRANSACTION.

PROCEDURE DIVISION.
MAIN.
    -- Your contract logic here
    ACCEPT.

END CONTRACT MyContract.
```

### Keyboard Shortcuts

| Command | Shortcut | Description |
|---------|----------|-------------|
| Go to Definition | `F12` | Jump to symbol definition |
| Peek Definition | `Alt+F12` | View definition inline |
| Find All References | `Shift+F12` | Find all symbol usages |
| Rename Symbol | `F2` | Rename across file |
| Quick Fix | `Ctrl+.` | Show available fixes |
| Format Document | `Shift+Alt+F` | Format entire file |
| Go to Symbol | `Ctrl+Shift+O` | Navigate by symbol |
| Show Hover | `Ctrl+K Ctrl+I` | Show hover info |

### Tips & Tricks

1. **Auto-completion**: Type slowly to see context-aware suggestions
2. **Quick Info**: Hover over any symbol to see its type and documentation
3. **Error Navigation**: Use `F8` to jump between errors
4. **Outline View**: Use the Outline panel to navigate large contracts
5. **Breadcrumbs**: Enable breadcrumbs for easy navigation

## Troubleshooting

### Common Issues

#### Extension Not Working
- **Check file extension**: Must be one of the thirteen supported extensions above (`.cabol`, `.pascard`, `.abas`, `.clog`, `.karda`, `.upql`, `.upc`, `.ada`, `.4th`, `.lama`, `.lina`, `.atalk`, `.m`)
- **Verify LSP server**: Run `cabol-lsp --version` in terminal
- **Check output**: View → Output → "CABOL Language Server"
- **Reload window**: `Ctrl+Shift+P` → "Developer: Reload Window"

#### No IntelliSense
- **Wait for initialization**: First file open takes a moment
- **Check for syntax errors**: Fix any red squiggles first
- **Manual trigger**: Press `Ctrl+Space` for completions

#### Server Crashes
- **Check server path**: Ensure `cabol.serverPath` is correct
- **View logs**: Check Output panel for error details
- **Report issue**: Include logs when reporting bugs

### Debug Mode

To debug extension issues:

1. Set `"cabol.trace.server": "verbose"` in settings
2. Open Output panel → "CABOL Language Server"
3. Reproduce the issue
4. Copy relevant logs for bug reports

## Development

### Building from Source

```bash
# Clone repository
git clone https://github.com/your-org/cabol.git
cd cabol/editors/vscode

# Install dependencies
npm install

# Compile TypeScript
npm run compile

# Watch mode (auto-recompile)
npm run watch

# Run tests
npm test

# Package extension
npm run package
```

### Project Structure

```
editors/vscode/
├── src/
│   └── extension.ts    # Main extension code
├── syntaxes/
│   └── cabol.tmLanguage.json  # TextMate grammar
├── package.json        # Extension manifest
└── tsconfig.json      # TypeScript config
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add/update tests
5. Submit a pull request

Please follow the existing code style and add tests for new features.

## Known Limitations

- **Single-file analysis only**: Cross-file references not yet supported
- **No rename refactoring**: Symbol renaming is limited to current file
- **No code actions**: Quick fixes and refactorings coming soon
- **Limited snippets**: More snippets planned for common patterns

## Changelog

### 0.1.0 (Current)
- Initial release
- Full syntax highlighting
- LSP integration with all basic features
- Context-aware code completion
- Real-time diagnostics
- Document formatting

## License

This extension is part of the CABOL project and shares its license.

## Support

- **Bug Reports**: [GitHub Issues](https://github.com/your-org/cabol/issues)
- **Feature Requests**: [GitHub Discussions](https://github.com/your-org/cabol/discussions)
- **Documentation**: [CABOL Docs](https://github.com/your-org/cabol/wiki)