# CABOL Language Server Protocol (LSP) Implementation

This directory contains the Language Server Protocol implementation for CABOL, providing IDE support for the CABOL programming language.

## Features

The CABOL LSP server provides the following language features:

### Core Features
- **Syntax Diagnostics**: Real-time syntax error reporting as you type
- **Semantic Analysis**: Type checking and undefined variable detection
- **Go to Definition**: Jump to where symbols are defined
- **Find References**: Find all usages of a symbol
- **Hover Information**: Type information and documentation on hover
- **Document Symbols**: Outline view of document structure
- **Auto-completion**: Context-aware code completion (basic implementation)

### CABOL-Specific Features (Planned)
- Contract validation
- UPLC preview
- Gas estimation hints
- Blockchain-aware diagnostics

## Architecture

The LSP server is built using the `linol` library, which provides a convenient wrapper around OCaml's LSP libraries. The architecture consists of:

1. **Document Manager** (`document_manager.ml`): Manages open documents, tracking versions and content
2. **Analysis Engine** (`analysis_engine.ml`): Performs semantic analysis, builds symbol tables, and tracks references
3. **Diagnostics** (`diagnostics.ml`): Handles error and warning generation
4. **LSP Server** (`cabol_lsp.ml`): Main server implementation using Linol

## Building

To build the LSP server:

```bash
make build-lsp
```

## Running

To run the LSP server:

```bash
make lsp
# or directly:
dune exec cabol-lsp
```

The server communicates over stdio, as per the LSP specification.

## Editor Integration

### Visual Studio Code

A VSCode extension is provided in `editors/vscode/`. To use it:

1. Build the LSP server first
2. Navigate to `editors/vscode/`
3. Run `npm install`
4. Run `npm run compile`
5. Open the folder in VSCode and press F5 to launch a new VSCode instance with the extension

### Emacs

For Emacs users with `lsp-mode`:

```elisp
(lsp-register-client
 (make-lsp-client :new-connection (lsp-stdio-connection "cabol-lsp")
                  :major-modes '(cabol-mode)
                  :server-id 'cabol-lsp))
```

### Vim/Neovim

For Neovim with built-in LSP:

```lua
vim.lsp.start({
  name = 'cabol-lsp',
  cmd = {'cabol-lsp'},
  root_dir = vim.fs.dirname(vim.fs.find({'.git', 'dune-project'}, { upward = true })[1]),
  filetypes = {'cabol'},
})
```

## Development

### Adding New Features

1. **Request Handlers**: Override methods in `cabol_lsp.ml` (e.g., `on_req_hover`)
2. **Notifications**: Override notification methods (e.g., `on_notif_doc_did_change`)
3. **Analysis**: Extend `analysis_engine.ml` for new semantic features
4. **Diagnostics**: Add new diagnostic types in `diagnostics.ml`

### Testing

The LSP server can be tested using:
- LSP protocol test suites
- Integration tests with actual editors
- Unit tests for individual components

### Debugging

Enable logging by setting the log level:
- The server logs to stderr by default
- Use `CABOL_LSP_LOG=debug` environment variable for verbose logging

## Future Enhancements

1. **Incremental Parsing**: Implement tree-sitter or custom incremental parser
2. **Type Inference**: Integrate with type checker for better hover info
3. **Code Actions**: Quick fixes and refactoring support
4. **Formatting**: Integration with code formatter
5. **Rename Refactoring**: Safe symbol renaming across files
6. **Workspace Symbols**: Project-wide symbol search
7. **Code Lens**: Inline annotations (e.g., gas costs)
8. **Semantic Tokens**: Enhanced syntax highlighting